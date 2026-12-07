"""
Backend Smart Home Energy Intelligence (v2: banyak perangkat + database Supabase).
Alur: ESP32 / Wokwi -> MQTT -> backend (validasi + AI) -> Supabase -> aplikasi Android.
Jalankan:  python app.py
"""
import os, re, json, time, threading, collections
import requests, joblib, pandas as pd
import paho.mqtt.client as mqtt
from flask import Flask, request, jsonify
from flask_cors import CORS
from sklearn.ensemble import IsolationForest

try:  # kunci disimpan di rahasia.py (JANGAN ikut dilampirkan ke pendaftaran HKI / repository publik)
    from rahasia import SUPABASE_URL, SUPABASE_SECRET_KEY
except ImportError:
    SUPABASE_URL = os.environ.get("SUPABASE_URL", "")
    SUPABASE_SECRET_KEY = os.environ.get("SUPABASE_SECRET_KEY", "")
DB_AKTIF = bool(SUPABASE_URL and SUPABASE_SECRET_KEY)

BASE = os.path.dirname(os.path.abspath(__file__))
FEATURES = ["arus_A", "tegangan_V", "daya_W"]
API_KEY = os.environ.get("API_KEY", "ganti-kunci-rahasia")
MQTT_HOST = os.environ.get("MQTT_HOST", "broker.hivemq.com")
MQTT_PORT = int(os.environ.get("MQTT_PORT", "1883"))
TOPIC = os.environ.get("MQTT_TOPIC", "smarthome-wisnu-482106")   # harus sama dengan BASE_TOPIC di kode ESP32
ID_WOKWI = "WOKWI-001"
ID_POLA = re.compile(r"^[A-Za-z0-9_-]{4,32}$")
MAX_HISTORY = 500
MIN_LATIH = 200        # alat 'real': jumlah data awal sebelum mulai dinilai (status "belajar")
LATIH_ULANG = 300      # alat 'real': latih ulang tiap sekian data baru
KONTAMINASI = 0.01     # perkiraan porsi data tidak biasa pada model alat 'real'

# Batas nilai yang masuk akal per jenis perangkat; di luar batas ditolak (termasuk NaN)
RENTANG = {
    "wokwi": {"arus_A": (0, 1.5), "tegangan_V": (3, 6.5), "daya_W": (0, 10)},
    "real":  {"arus_A": (0, 40),  "tegangan_V": (0, 300), "daya_W": (0, 10000)},
}

model_wokwi = joblib.load(os.path.join(BASE, "model.joblib"))   # dilatih pada data sintetis (train_model.py)
history = collections.defaultdict(list)       # riwayat lokal per perangkat (untuk dashboard web)
buf = collections.defaultdict(lambda: collections.deque(maxlen=2000))   # data belajar per alat 'real'
model_real, baru, dimuat = {}, collections.Counter(), set()
perangkat = {} if DB_AKTIF else {ID_WOKWI: "wokwi"}   # daftar ID terdaftar -> jenis
antrian = collections.deque(maxlen=1000)      # data menunggu dikirim ke database
t_muat, tunda_sampai = 0.0, 0.0
lock = threading.Lock()

app = Flask(__name__)
CORS(app)

# ---------- Database (Supabase REST) ----------
def _hdr():
    h = {"apikey": SUPABASE_SECRET_KEY, "Content-Type": "application/json"}
    if SUPABASE_SECRET_KEY.startswith("eyJ"):      # kunci format JWT lama
        h["Authorization"] = "Bearer " + SUPABASE_SECRET_KEY
    return h

def db_get(tabel, params):
    r = requests.get(f"{SUPABASE_URL}/rest/v1/{tabel}", headers=_hdr(), params=params, timeout=8)
    r.raise_for_status()
    return r.json()

def db_insert(rows):
    r = requests.post(f"{SUPABASE_URL}/rest/v1/pembacaan", data=json.dumps(rows), timeout=8,
                      headers={**_hdr(), "Prefer": "return=minimal"})
    r.raise_for_status()

def kirim_antrian():
    """Kirim data yang menunggu. Jika database tidak terjangkau, data tetap di antrian dan dicoba lagi."""
    global tunda_sampai
    if not DB_AKTIF or time.time() < tunda_sampai:
        return
    with lock:
        rows = list(antrian)
    if not rows:
        return
    try:
        db_insert(rows)
    except requests.HTTPError as e:
        kode = e.response.status_code if e.response is not None else 0
        if kode in (400, 409, 422):                # data ditolak database: buang, jangan menyumbat antrian
            print("Data ditolak database, dibuang:", e.response.text[:200])
        else:
            tunda_sampai = time.time() + 15
            print("Gagal menyimpan ke database (dicoba lagi):", e)
            return
    except Exception as e:
        tunda_sampai = time.time() + 15
        print("Database tidak terjangkau (data ditahan, dicoba lagi):", e)
        return
    with lock:
        for _ in rows:
            if antrian:
                antrian.popleft()

def isi_buffer(id_):
    try:
        rows = db_get("pembacaan", {"device_id": f"eq.{id_}", "select": "arus_a,tegangan_v,daya_w",
                                    "order": "created_at.desc", "limit": 1000})
    except Exception as e:
        print("Gagal memuat riwayat", id_, ":", e)
        return
    for r in reversed(rows):
        buf[id_].append((r["arus_a"], r["tegangan_v"], r["daya_w"]))
    dimuat.add(id_)

def segarkan_perangkat(device_id=None):
    """Muat daftar ID terdaftar dari database: tiap 60 detik, atau 10 detik jika ada ID yang belum dikenal."""
    global perangkat, t_muat
    if not DB_AKTIF:
        return
    umur = time.time() - t_muat
    if umur < 10 or (device_id in perangkat and umur < 60):
        return
    t_muat = time.time()
    try:
        daftar = {p["device_id"]: p["jenis"] for p in db_get("perangkat", {"select": "device_id,jenis"})}
    except Exception as e:
        print("Gagal memuat daftar perangkat:", e)
        return
    perangkat = daftar
    for id_, jenis in daftar.items():
        if jenis == "real" and id_ not in dimuat:
            isi_buffer(id_)

# ---------- AI ----------
def _hasil(m, x):
    X = pd.DataFrame([x], columns=FEATURES)
    return ("anomali" if int(m.predict(X)[0]) == -1 else "normal"), round(float(m.decision_function(X)[0]), 4)

def nilai(device_id, jenis, arus, teg, daya):
    """Wokwi: model sintetis. Alat nyata: model dilatih dari data alat itu sendiri (belajar kebiasaan)."""
    x = [arus, teg, daya]
    if jenis == "wokwi":
        return _hasil(model_wokwi, x)
    b = buf[device_id]
    b.append(tuple(x))
    baru[device_id] += 1
    if len(b) < MIN_LATIH:
        return "belajar", None
    m = model_real.get(device_id)
    if m is None or baru[device_id] >= LATIH_ULANG:
        m = IsolationForest(n_estimators=200, contamination=KONTAMINASI, random_state=42)
        m.fit(pd.DataFrame(list(b), columns=FEATURES))
        model_real[device_id], baru[device_id] = m, 0
    return _hasil(m, x)

def proses(device_id, d):
    """Validasi -> nilai AI -> simpan. Mengembalikan baris hasil, atau None jika ID tidak terdaftar."""
    if not ID_POLA.match(device_id):
        return None
    segarkan_perangkat(device_id)
    jenis = perangkat.get(device_id)
    if jenis is None:
        return None
    arus, teg = float(d["arus_A"]), float(d["tegangan_V"])
    daya = float(d["daya_W"]) if d.get("daya_W") is not None else arus * teg
    for nama, v in (("arus_A", arus), ("tegangan_V", teg), ("daya_W", daya)):
        lo, hi = RENTANG[jenis][nama]
        if not (lo <= v <= hi):                    # juga menolak NaN
            raise ValueError(f"{nama}={v} di luar rentang {lo}..{hi}")
    with lock:
        status, skor = nilai(device_id, jenis, arus, teg, daya)
        row = {"timestamp": time.strftime("%Y-%m-%d %H:%M:%S"), "epoch": time.time(),
               "arus_A": round(arus, 3), "tegangan_V": round(teg, 3), "daya_W": round(daya, 3),
               "status": status, "skor": skor}
        h = history[device_id]
        h.append(row)
        del h[:-MAX_HISTORY]
        antrian.append({"device_id": device_id, "arus_a": row["arus_A"], "tegangan_v": row["tegangan_V"],
                        "daya_w": row["daya_W"], "status": status, "skor": skor})
    kirim_antrian()
    return row

# ---------- MQTT ----------
def on_connect(client, userdata, flags, reason_code, properties=None):
    print("MQTT terhubung ke", MQTT_HOST, "| kode:", reason_code)
    client.subscribe(f"{TOPIC}/+/data")

def on_message(client, userdata, msg):
    try:
        bagian = msg.topic.split("/")
        if len(bagian) != 3 or bagian[0] != TOPIC or bagian[2] != "data":
            return
        id_ = bagian[1]
        row = proses(id_, json.loads(msg.payload.decode()))
        if row is None:
            print("ID tidak terdaftar, diabaikan:", id_)
            return
        client.publish(f"{TOPIC}/{id_}/hasil", row["status"])     # balasan untuk LED di perangkat
        print(f"[{id_}] {row['arus_A']} A, {row['tegangan_V']} V -> {row['status']}")
    except Exception as e:
        print("Pesan MQTT tidak valid:", e)

def start_mqtt():
    try:
        c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    except AttributeError:          # paho-mqtt versi lama
        c = mqtt.Client()
    c.on_connect, c.on_message = on_connect, on_message
    c.connect_async(MQTT_HOST, MQTT_PORT, keepalive=30)
    c.loop_start()                  # thread latar belakang, otomatis menyambung ulang

# ---------- HTTP (dashboard web lama + cadangan; default perangkat WOKWI-001) ----------
@app.post("/api/data")
def receive():
    if request.headers.get("X-API-Key") != API_KEY:
        return jsonify(error="unauthorized"), 401
    d = request.get_json(silent=True) or {}
    try:
        row = proses(str(d.get("device_id", ID_WOKWI)), d)
    except (KeyError, ValueError, TypeError) as e:
        return jsonify(error="data tidak lengkap/tidak valid: " + str(e)), 400
    if row is None:
        return jsonify(error="ID perangkat tidak terdaftar"), 404
    return jsonify(row), 201

@app.get("/api/latest")
def latest():
    h = history.get(request.args.get("id", ID_WOKWI), [])
    if not h:
        return jsonify(status="tidak_ada_data", online=False)
    row = dict(h[-1])
    row["online"] = (time.time() - row["epoch"]) < 15
    return jsonify(row)

@app.get("/api/history")
def get_history():
    try:
        n = max(1, min(int(request.args.get("n", 50)), MAX_HISTORY))
    except ValueError:
        return jsonify(error="n harus berupa angka"), 400
    return jsonify(history.get(request.args.get("id", ID_WOKWI), [])[-n:])

if not DB_AKTIF:
    print("PERINGATAN: Supabase belum diatur (rahasia.py). Data hanya disimpan di memori dan tidak tampil di aplikasi.")
segarkan_perangkat()
start_mqtt()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5050)
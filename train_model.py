"""
Latih model Isolation Forest untuk deteksi anomali konsumsi energi.
Jalankan:  python train_model.py
Hasil   :  dataset.csv, model.joblib, dan metrik evaluasi di terminal.
CATATAN : data ini SINTETIS (simulasi). Jelaskan itu jujur di laporan.
"""
import numpy as np, pandas as pd, joblib
from sklearn.ensemble import IsolationForest
from sklearn.model_selection import train_test_split
from sklearn.metrics import classification_report, confusion_matrix

rng = np.random.default_rng(42)
FEATURES = ["arus_A", "tegangan_V", "daya_W"]

def make_normal(n):
    # dua kondisi normal: standby (~0.2 A) dan aktif (~0.4 A)
    state = rng.choice([0, 1], size=n, p=[0.6, 0.4])
    arus = np.where(state == 0, rng.normal(0.20, 0.02, n), rng.normal(0.40, 0.04, n))
    teg = rng.normal(5.0, 0.05, n)
    return pd.DataFrame({"arus_A": arus, "tegangan_V": teg, "daya_W": arus * teg, "label": 0})

def make_anomaly(n):
    kind = rng.choice(["lonjakan", "drop", "campuran"], size=n)
    arus = np.empty(n); teg = np.empty(n)
    for i, k in enumerate(kind):
        if k == "lonjakan":   arus[i], teg[i] = rng.uniform(0.7, 1.0), rng.normal(5.0, 0.05)
        elif k == "drop":     arus[i], teg[i] = rng.normal(0.3, 0.05), rng.uniform(4.0, 4.5)
        else:                 arus[i], teg[i] = rng.uniform(0.6, 0.9), rng.uniform(4.2, 4.6)
    return pd.DataFrame({"arus_A": arus, "tegangan_V": teg, "daya_W": arus * teg, "label": 1})

normal = make_normal(1000)
anom = make_anomaly(60)
df = pd.concat([normal, anom]).sample(frac=1, random_state=1).reset_index(drop=True)
df.round(4).to_csv("dataset.csv", index=False)

# Latih HANYA pada data normal (80%), uji pada sisa normal + semua anomali
norm_train, norm_test = train_test_split(normal, test_size=0.2, random_state=1)
test = pd.concat([norm_test, anom])

model = IsolationForest(n_estimators=200, contamination=0.01, random_state=42)
model.fit(norm_train[FEATURES])

pred = (model.predict(test[FEATURES]) == -1).astype(int)   # -1 = anomali
print("Confusion matrix (baris=asli, kolom=prediksi) [normal, anomali]:")
print(confusion_matrix(test["label"], pred))
print(classification_report(test["label"], pred, target_names=["normal", "anomali"], digits=3))

joblib.dump(model, "model.joblib")
print("Model disimpan: model.joblib")

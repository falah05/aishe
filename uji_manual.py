import joblib, pandas as pd

m = joblib.load("model.joblib")
F = ["arus_A", "tegangan_V", "daya_W"]
kasus = [(0.20, 5.0), (0.40, 5.0), (0.50, 5.0), (0.90, 5.0), (0.90, 4.4), (0.20, 4.0)]

for a, t in kasus:
    X = pd.DataFrame([[a, t, a * t]], columns=F)
    hasil = "ANOMALI" if m.predict(X)[0] == -1 else "normal"
    print(f"arus={a} A, tegangan={t} V -> {hasil} (skor {m.decision_function(X)[0]:.3f})")
"""Synthesises the v0.6 sounds (project-original, numpy + ffmpeg/libvorbis; CC0):
assets/audio/sfx/rummage.ogg (searching a drawer / chest), puzzle_wrong.ogg (dull clank), door_bar.ogg (plank dropped across a door), door_creak.ogg (0.6 s hinge creak).
Run from the repo root."""
import subprocess, tempfile, os, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(606)
def lp(x, a):
    y = np.zeros(len(x))
    for i in range(1, len(x)): y[i] = y[i-1] + a * (x[i] - y[i-1])
    return y
def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1.0) * np.exp(-t / d)
def rummage():
    n = int(SR * 0.9); out = np.zeros(n)
    for k, t0 in enumerate([0.0, 0.18, 0.37, 0.55, 0.7]):
        m = int(SR * 0.16); x = lp(rng.standard_normal(m), 0.22 + 0.05 * (k % 3))
        i0 = int(t0 * SR); out[i0:i0 + m] += x * env(m, 0.01, 0.05) * (0.6 + 0.4 * rng.random())
    t = np.arange(n) / SR
    out += 0.15 * np.sin(2 * np.pi * 95 * t) * env(n, 0.05, 0.25)
    return out
def wrong():
    n = int(SR * 0.7); t = np.arange(n) / SR
    y = sum(np.sin(2 * np.pi * f * t) * a for f, a in [(78, 1.0), (111, 0.7), (167, 0.5)]) * env(n, 0.003, 0.18)
    y += 0.5 * lp(rng.standard_normal(n), 0.3) * env(n, 0.001, 0.04)
    return y
def bar():
    n = int(SR * 0.6); t = np.arange(n) / SR
    y = 0.8 * np.sin(2 * np.pi * 70 * t) * env(n, 0.002, 0.12) + lp(rng.standard_normal(n), 0.15) * env(n, 0.001, 0.06)
    y[int(SR * 0.22):] += (0.5 * np.sin(2 * np.pi * 110 * t) * env(n, 0.002, 0.1))[:n - int(SR * 0.22)]
    return y
def creak():
    n = int(SR * 0.62); t = np.arange(n) / SR
    f = 150 + 90 * np.sin(2 * np.pi * 2.2 * t) + 60 * t
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = (np.sign(np.sin(ph)) * 0.5 + np.sin(ph * 2) * 0.3) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 7 * t)))
    y = lp(y, 0.18) * np.minimum(t / 0.06, 1.0) * np.minimum((0.62 - t) / 0.15, 1.0)
    return y + 0.25 * lp(rng.standard_normal(n), 0.1) * env(n, 0.02, 0.3)
for name, y in {"door_creak": creak(), "rummage": rummage(), "puzzle_wrong": wrong(), "door_bar": bar()}.items():
    y = y / max(1e-6, np.max(np.abs(y))) * 0.6
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "a.wav")
        with wave.open(w, "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
            f.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4", f"assets/audio/sfx/{name}.ogg"], check=True)
print("ok")

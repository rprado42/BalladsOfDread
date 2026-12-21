"""Synthesises the menu sounds (project-original, numpy + ffmpeg/libvorbis):
assets/audio/sfx/ui_move.ogg, ui_confirm.ogg, ui_back.ogg, ui_denied.ogg. Run from the repo root."""
import subprocess, tempfile, os, wave
import numpy as np
SR = 44100
def env(n, a=0.002, d=0.05):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1.0) * np.exp(-t / d)
def tone(f, dur, d, amp=1.0, harm=(1.0, 0.4, 0.2)):
    n = int(SR * dur); t = np.arange(n) / SR
    y = sum(h * np.sin(2 * np.pi * f * (i + 1) * t) for i, h in enumerate(harm))
    return amp * y * env(n, 0.002, d)
def noise_tick(dur, d, amp, lp=0.35):
    n = int(SR * dur); rng = np.random.default_rng(7)
    x = rng.standard_normal(n)
    y = np.zeros(n); a = lp
    for i in range(1, n): y[i] = y[i-1] + a * (x[i] - y[i-1])
    return amp * y * env(n, 0.001, d)
def pad(y, n): return np.pad(y, (0, max(0, n - len(y))))[:n]
sounds = {}
sounds["ui_move"] = 0.5 * tone(540, 0.09, 0.02, harm=(1.0, 0.3)) + noise_tick(0.09, 0.012, 0.35)
sounds["ui_confirm"] = pad(tone(196, 0.3, 0.09, 0.8), int(SR*0.3)) + pad(np.concatenate([np.zeros(int(SR*0.04)), tone(392, 0.26, 0.07, 0.45, harm=(1.0, 0.25))]), int(SR*0.3)) + pad(noise_tick(0.05, 0.01, 0.4), int(SR*0.3))
sounds["ui_back"] = pad(tone(150, 0.2, 0.05, 0.9, harm=(1.0, 0.5)), int(SR*0.2)) + pad(noise_tick(0.06, 0.012, 0.4, 0.2), int(SR*0.2))
sounds["ui_denied"] = pad(tone(98, 0.22, 0.08, 0.8, harm=(1.0, 0.8, 0.6)) , int(SR*0.22)) * (0.6 + 0.4 * np.sign(np.sin(2*np.pi*34*np.arange(int(SR*0.22))/SR)))
for name, y in sounds.items():
    y = y / max(1e-6, np.max(np.abs(y))) * 0.6
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "a.wav")
        with wave.open(w, "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
            f.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4", f"assets/audio/sfx/{name}.ogg"], check=True)
print("ok")

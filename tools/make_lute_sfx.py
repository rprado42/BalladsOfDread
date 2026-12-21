"""Synthesises the Bard's lute cues (project-original: Karplus-Strong plucked strings + a soft body resonance, numpy + ffmpeg/libvorbis):
assets/audio/sfx/lute_pluck_1..3.ogg (single notes) and lute_strum.ogg (a D-minor chord strummed down). Run from the repo root."""
import subprocess, tempfile, os, wave
import numpy as np
SR = 44100
def pluck(freq, dur, bright=0.5, damp=0.996, seed=1):
    n = int(SR * dur); rng = np.random.default_rng(seed)
    p = int(SR / freq)
    buf = rng.uniform(-1, 1, p)
    buf = np.convolve(buf, [0.5, 0.5], mode="same") if bright < 0.5 else buf  # softer attack for mellow notes
    out = np.zeros(n); idx = 0
    for i in range(n):
        out[i] = buf[idx]
        nxt = (idx + 1) % p
        buf[idx] = damp * (0.5 * buf[idx] + 0.5 * buf[nxt])
        idx = nxt
    t = np.arange(n) / SR
    return out * np.minimum(t / 0.002, 1.0)
def delay_tail(y, t=0.11, g=0.28):
    d = int(SR * t); out = np.concatenate([y, np.zeros(d * 3)])
    for k in range(1, 4):
        out[d * k: d * k + len(y)] += y * (g ** k)
    return out
sounds = {}
sounds["lute_pluck_1"] = pluck(146.83, 1.6, 0.4, 0.9965, 3)   # D3
sounds["lute_pluck_2"] = pluck(220.0, 1.4, 0.4, 0.9962, 4)    # A3
sounds["lute_pluck_3"] = pluck(174.61, 1.5, 0.5, 0.9964, 5)   # F3
strum = np.zeros(int(SR * 2.6))
for k, f in enumerate([73.42, 110.0, 146.83, 174.61, 220.0, 293.66]):  # D minor, low to high, 35 ms apart
    note = pluck(f, 2.2, 0.45, 0.9967, 10 + k) * (0.9 - 0.05 * k)
    o = int(SR * 0.035 * k)
    strum[o: o + len(note)] += note[: len(strum) - o]
sounds["lute_strum"] = strum
for name, y in sounds.items():
    y = delay_tail(y, 0.09, 0.18)
    fade = np.minimum(1.0, np.linspace(1, 0, len(y)) * 6)  # tail fade
    y = y * fade
    y = y / max(1e-6, np.max(np.abs(y))) * (0.55 if name == "lute_strum" else 0.5)
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "a.wav")
        with wave.open(w, "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
            f.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4", f"assets/audio/sfx/{name}.ogg"], check=True)
print("ok")

"""Erzeugt den Hintergrund-Loop der Claude-Variante synthetisch (keine fremden Samples).

Entspannter Casual-Loop: 96 BPM, C-Dur, 16 Takte (40 s), nahtlos loopbar.
Aufruf: python3 tools/make_music.py  (schreibt audio/music_loop.wav, 22,05 kHz mono 16 bit)
"""
import math, os, wave
import numpy as np

SR = 22050
BPM = 96
BEAT = 60 / BPM
BARS = 16
LEN = int(SR * BEAT * 4 * BARS)
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "music_loop.wav")
rng = np.random.default_rng(3)

def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)

# Akkorde je Takt (Grundton MIDI, Typ)
C, G, Am, F, Em, Dm = (48, "maj"), (43, "maj"), (45, "min"), (41, "maj"), (40, "min"), (50, "min")
PROG = [C, G, Am, F, C, G, F, F, Am, Em, F, C, Dm, G, C, G]

def chord_notes(root, kind):
    third = 3 if kind == "min" else 4
    return [root, root + third, root + 7]

mix = np.zeros(LEN + SR * 2)

def add(sig, start_sec, gain):
    i = int(start_sec * SR)
    # Was über das Loopende hinausklingt, kommt vorne wieder rein (nahtlos).
    end = i + len(sig)
    mix[i:min(end, len(mix))] += gain * sig[: min(end, len(mix)) - i]

def pluck(freq, dur, bright=0.5):
    # Karplus-Strong: weiche Zupf-Gitarre/Harfe
    n = int(SR * dur)
    period = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, period)
    out = np.empty(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = 0.5 * (buf[j] + buf[(j + 1) % period]) * (0.994 + 0.004 * bright)
    return out

def marimba(freq, dur):
    t = np.arange(int(SR * dur)) / SR
    e = np.exp(-t * 7)
    return (np.sin(2 * math.pi * freq * t) + 0.25 * np.sin(2 * math.pi * freq * 4 * t) * np.exp(-t * 30)) * e * np.minimum(1, t / 0.004)

def bass(freq, dur):
    t = np.arange(int(SR * dur)) / SR
    e = np.minimum(1, t / 0.01) * np.exp(-t * 2.2)
    return (np.sin(2 * math.pi * freq * t) + 0.3 * np.sin(2 * math.pi * freq * 2 * t)) * e

def kick():
    t = np.arange(int(SR * 0.25)) / SR
    f = 50 + 70 * np.exp(-t * 30)
    return np.sin(2 * math.pi * np.cumsum(f) / SR) * np.exp(-t * 14)

def shaker():
    n = int(SR * 0.06)
    x = rng.standard_normal(n)
    x = x - np.convolve(x, np.ones(6) / 6, mode="same")
    return x * np.exp(-np.arange(n) / (SR * 0.012))

PENTA = [0, 2, 4, 7, 9]  # C-Dur-Pentatonik
motifs = [
    [(0, 4, 1.0), (1, 2, 0.5), (1.5, 4, 0.5), (2, 7, 1.0), (3, 9, 1.0)],
    [(0, 9, 1.0), (1, 7, 1.0), (2, 4, 0.5), (2.5, 2, 0.5), (3, 4, 1.0)],
    [(0, 7, 1.5), (1.5, 9, 0.5), (2, 12, 1.0), (3, 9, 1.0)],
    [(0, 4, 0.5), (0.5, 7, 0.5), (1, 4, 1.0), (2, 2, 1.0), (3, 0, 1.0)],
]

for bar, (root, kind) in enumerate(PROG):
    t0 = bar * 4 * BEAT
    notes = chord_notes(root + 12, kind)
    # Arpeggio in Achteln
    pattern = [0, 1, 2, 1, 0, 2, 1, 2]
    for k, p in enumerate(pattern):
        add(pluck(midi(notes[p] + 12), 1.2, 0.3), t0 + k * BEAT / 2, 0.16)
    # Bass auf 1 und 3
    add(bass(midi(root), BEAT * 1.8), t0, 0.5)
    add(bass(midi(root + (7 if bar % 2 else 0)), BEAT * 1.8), t0 + 2 * BEAT, 0.42)
    # Schlagzeug sehr dezent
    for b in range(4):
        if b in (0, 2):
            add(kick(), t0 + b * BEAT, 0.45)
        add(shaker(), t0 + b * BEAT + BEAT / 2, 0.06)
    # Melodie: Motive im 2-Takt-Raster, in Takt 8 und 16 Pause
    if bar % 8 != 7 and bar % 2 == 0 or bar in (5, 13):
        motif = motifs[(bar // 2 + (1 if bar >= 8 else 0)) % len(motifs)]
        for beat, step, dur in motif:
            add(marimba(midi(72 + step), dur * BEAT + 0.4), t0 + beat * BEAT, 0.22)

# Nachklang nahtlos an den Anfang falten
tail = mix[LEN:]
mix[: len(tail)] += tail
x = mix[:LEN]
# sanfter Limiter
x = np.tanh(1.3 * x / (np.max(np.abs(x)) + 1e-9)) * 0.8
data = (x * 32767).astype("<i2").tobytes()
with wave.open(OUT, "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(data)
print("ok", OUT, round(LEN / SR, 1), "s")

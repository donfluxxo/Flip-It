"""Erzeugt die Soundeffekte der Claude-Variante synthetisch (keine fremden Samples).

Aufruf: python3 tools/make_sfx.py  (schreibt nach audio/*.wav, 22,05 kHz mono 16 bit)
"""
import math, os, random, struct, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def lowpass(x, cutoff):
    a = math.exp(-2 * math.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def env(n, attack, decay_sec):
    e = np.exp(-np.arange(n) / (SR * decay_sec))
    a = int(SR * attack)
    if a > 0:
        e[:a] *= np.linspace(0, 1, a)
    return e


def saw(freq, tt):
    phase = np.cumsum(np.broadcast_to(freq, tt.shape) / SR)
    return 2 * (phase % 1.0) - 1


def save(name, x, gain=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    fade = min(len(x), int(SR * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def tap():
    tt = t(0.05)
    x = np.sin(2 * math.pi * 1800 * tt) * env(len(tt), 0.001, 0.012)
    x += 0.4 * highpass(rng.standard_normal(len(tt)), 2000) * env(len(tt), 0, 0.004)
    save("tap", x, 0.5)


def grab():
    # Plastik-Knistern: kurze gefilterte Rauschstöße
    tt = t(0.12)
    x = np.zeros(len(tt))
    for k in range(4):
        s = int(SR * (0.005 + 0.022 * k + rng.uniform(0, 0.008)))
        n = int(SR * 0.018)
        x[s:s + n] += highpass(rng.standard_normal(n), 1500) * env(n, 0.001, 0.005) * (1 - 0.2 * k)
    x += 0.5 * np.sin(2 * math.pi * 180 * tt) * env(len(tt), 0.002, 0.02)
    save("grab", x, 0.45)


def throw():
    tt = t(0.32)
    n = rng.standard_normal(len(tt))
    shape = np.sin(np.pi * tt / tt[-1]) ** 2
    x = highpass(lowpass(n, 2500), 400) * shape
    save("throw", x, 0.5)


def thud():
    tt = t(0.22)
    f = 140 * np.exp(-tt * 9) + 70
    x = np.sin(2 * math.pi * np.cumsum(f) / SR) * env(len(tt), 0.001, 0.06)
    x += 0.35 * lowpass(rng.standard_normal(len(tt)), 1200) * env(len(tt), 0, 0.015)
    save("thud", x, 0.9)


def slosh():
    tt = t(0.45)
    n = lowpass(lowpass(rng.standard_normal(len(tt)), 900), 900)
    wob = 0.5 + 0.5 * np.sin(2 * math.pi * 9 * tt + 1.0)
    x = highpass(n, 120) * wob * env(len(tt), 0.03, 0.15)
    # kleine Blubb-Töne
    for k in range(3):
        s = int(SR * (0.04 + 0.09 * k))
        m = int(SR * 0.05)
        bt = np.arange(m) / SR
        x[s:s + m] += 0.15 * np.sin(2 * math.pi * (500 + 250 * k + 900 * bt) * bt) * env(m, 0.003, 0.012)
    save("slosh", x, 0.55)


def bell(freqs, dur, decay):
    tt = t(dur)
    x = np.zeros(len(tt))
    for i, f in enumerate(freqs):
        x += np.sin(2 * math.pi * f * tt) * env(len(tt), 0.002, decay) / (i + 1)
        x += 0.25 * np.sin(2 * math.pi * f * 2.76 * tt) * env(len(tt), 0.001, decay * 0.3) / (i + 1)
    return x


def win():
    a = bell([1318.5], 0.7, 0.25)
    b = bell([1975.5], 0.9, 0.3)
    x = np.zeros(int(SR * 1.0))
    x[:len(a)] += a
    s = int(SR * 0.09)
    x[s:s + len(b)] += b
    save("win", x, 0.6)


def flip():
    tt = t(0.12)
    f = 700 + 900 * tt / tt[-1]
    x = np.sign(np.sin(2 * math.pi * np.cumsum(f) / SR)) * 0.5 + np.sin(2 * math.pi * np.cumsum(f) / SR)
    x = lowpass(x, 3500) * env(len(tt), 0.004, 0.05)
    save("flip", x, 0.4)


def airhorn():
    # Meme-Airhorn: drei Stöße, Sägezahn-Akkord mit Vibrato
    x = np.zeros(int(SR * 1.25))
    for s, d in [(0.0, 0.16), (0.2, 0.16), (0.4, 0.8)]:
        tt = t(d)
        vib = 1 + 0.012 * np.sin(2 * math.pi * 7 * tt)
        tone = sum(saw(f * vib, tt) for f in (415, 523, 622)) / 3
        tone = lowpass(tone, 3000)
        e = np.minimum(1, tt / 0.01) * np.minimum(1, (d - tt) / 0.03)
        i = int(SR * s)
        x[i:i + len(tt)] += tone * e
    save("mega", np.tanh(2.2 * x), 0.7)


def fail():
    # "Wah wah wah waaah": absteigende, gedämpfte Posaune
    notes = [(0.0, 0.26, 311.1), (0.3, 0.26, 293.7), (0.6, 0.26, 277.2), (0.9, 0.75, 261.6)]
    x = np.zeros(int(SR * 1.7))
    for s, d, f in notes:
        tt = t(d)
        last = d > 0.5
        freq = f * (1 + (0.015 * np.sin(2 * math.pi * 6 * tt) if last else 0)) * (1 - (0.06 * tt / d if last else 0))
        tone = lowpass(saw(freq, tt), 900 + 600 * np.sin(np.pi * min(1, 0.26 / d)))
        wah = 0.35 + 0.65 * np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 0.7
        i = int(SR * s)
        x[i:i + len(tt)] += tone * wah
    save("fail", x, 0.55)


def record():
    notes = [523.3, 659.3, 784.0, 1046.5]
    x = np.zeros(int(SR * 1.0))
    for k, f in enumerate(notes):
        b = bell([f], 0.6 if k < 3 else 0.8, 0.18 if k < 3 else 0.35)
        i = int(SR * 0.08 * k)
        x[i:i + len(b)] += b[: len(x) - i]
    save("record", x, 0.6)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for fn in (tap, grab, throw, thud, slosh, win, flip, airhorn, fail, record):
        fn()
    print("ok", sorted(os.listdir(OUT)))

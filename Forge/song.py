"""Original score: damped strings, small bells, airy choral pads, glass, wind and water.
Rebuild with NumPy, soundfile and SciPy. Durations in seconds, notes in MIDI pitches."""

from pathlib import Path
import numpy as np, random, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.ndimage import gaussian_filter1d
from math import pi

S = 24000
TAU = 2 * pi
dest = Path(__file__).resolve().parents[1] / "Ashbell" / "audio"
rng = np.random.default_rng(74)
random.seed(408)
U = random.uniform
C = random.choice


def T(d):
    return np.arange(int(d * S), dtype=np.float32) / S


def note(i):
    return 440 * 2 ** ((i - 69) / 12)


def env(t, a, r):
    return np.minimum(1, t / a) * np.minimum(1, (t[-1] - t) / r)


def rand(t, lo, hi):
    w = rng.normal(size=len(t))
    k = butter(3, [lo * 2 / S, hi * 2 / S], btype="bandpass", output="sos")
    x = sosfilt(k, w)
    return (x / x.std()).astype("f")


def wave(p):
    return np.sin(TAU * p)


def chord(n, d, flute=False):
    t = T(d)
    x = np.zeros_like(t)
    f = note(n)
    for k, amp in [(1, 0.51), (2, 0.31), (3, 0.15), (4, 0.067), (5, 0.043)]:
        if flute and k > 1:
            amp *= 0.26
        ph = U(0, 1)
        w = U(0.21, 0.49)
        b = U(4, 6)
        for u in [-0.0021, 0.0003, 0.00245]:
            y = f * (1 + u) * t + 0.134 * wave(t * w + ph) + 0.014 * wave(b * t)
            x += amp * wave(k * y + U(0, 1)) * (0.86 + 0.14 * wave(t * 0.25 + U(0, 1)))
    x += rand(t, 420, 1120) * 0.014
    return x * env(t, min(d * 0.23, 1.46), min(1.82, d * 0.49))


def harp(n, d=3.8):
    t = T(d)
    f = note(n)
    x = np.zeros_like(t)
    for i in range(1, 8):
        x += wave(t * f * i * (1 + i * 0.00044) + U(0, 0.2)) * np.exp(-t * (0.98 + 0.65 * (i - 1))) * 0.5 / i
    return (x + rand(t, 920, 3900) * np.exp(-t * 55) * 0.044) * env(t, 0.003, 0.5)


def bell(n, d=3.9):
    t = T(d)
    f = note(n)
    x = np.zeros_like(t)
    for k, w, r in [
        (0.5, 0.39, 0.91),
        (0.998, 0.57, 0.61),
        (1.002, 0.44, 0.79),
        (1.193, 0.22, 0.72),
        (1.502, 0.32, 1.32),
        (2.58, 0.24, 1.02),
        (3.09, 0.13, 2.76),
        (4.78, 0.08, 3.48),
        (6.96, 0.046, 5.71),
    ]:
        x += wave(t * f * k) * np.exp(-t * r) * w
    return x * env(t, 0.008, d * 0.25)


def reverb(x, seconds=1.3, gain=0.29):
    t = T(seconds)
    ir = (rand(t, 120, 4680) * np.exp(-4 * t / seconds) * env(t, 0.035, 0.19)).astype("f")
    ir /= np.sqrt(np.sum(ir**2))
    k = fftconvolve(x, ir)
    return x + gain * k[: len(x)]


def save(key, x, peak=0.7):
    x = np.array(x)
    x = x / max(0.0001, np.max(np.abs(x))) * peak
    sf.write(dest / (key + ".ogg"), x.T, S, format="OGG", subtype="VORBIS")


def score(name, bars, phrase, speed=1.04, haunted=False):
    dur = speed * 4 * len(bars)
    a = np.zeros((2, int(S * dur)), dtype="f")

    def put(buf, start, gain, l=0.0):
        j0 = int(start * speed * S) % a.shape[1]
        end = j0 + len(buf)
        buf = buf * gain
        L = buf * (1 - l)
        R = buf * (1 + l)
        b = np.stack((L, R))
        if end > a.shape[1]:
            a[:, j0:] += b[:, : a.shape[1] - j0]
            a[:, : end - a.shape[1]] += b[:, a.shape[1] - j0 :]
        else:
            a[:, j0:end] += b

    for i, b in enumerate(bars):
        t = i * 4
        for j, n in enumerate(b):
            put(chord(n, 6.51 * speed), t - 0.76 + 0.15 * j, [0.153, 0.1, 0.084, 0.076][j], U(-0.43, 0.43))
        if haunted:
            if i % 4 == 0:
                put(bell(b[0] + 12, 6), t + 0.33, 0.21, U(-0.61, 0.61))
            if i % 3 == 0:
                put(harp(b[2] + 12, 4), t + 3.21, 0.27, U(-0.6, 0.6))
        else:
            for j, v in enumerate([0, 1, 2, 1, 3, 1, 2, 3]):
                if j in [2, 5, 7] and i % 2 or random.random() < 0.155:
                    continue
                key = b[v] + 12 * (1 if j < 5 else 2)
                put(harp(key, 3.7), t + j * 0.5 + U(-0.021, 0.021), U(0.12, 0.29), U(-0.52, 0.52))
            if i % 4 == 0:
                put(bell(b[2] + 12, 5), t + 0.5, 0.071, U(-0.37, 0.37))
    for off, key, duration in phrase:
        put(chord(key, duration * speed, True), off, 0.11, -0.19)
        put(harp(key, 3.6), off + 0.033, 0.27, 0.35)
    for chan in range(2):
        t = T(dur)
        x = a[chan]
        w = rand(t, 88, 310)
        x += w * 0.012 * (0.66 + 0.33 * wave(0.23 * t))
        a[chan] = reverb(np.tile(x, 2), 2.6, 0.6)[-len(x) :]
    save(name, a, 0.58)


def music():
    b = [
        (38, 45, 53, 64),
        (34, 41, 50, 57),
        (36, 43, 52, 60),
        (33, 40, 50, 57),
        (38, 45, 53, 62),
        (41, 48, 57, 64),
        (36, 43, 52, 60),
        (33, 40, 49, 57),
        (34, 41, 50, 57),
        (36, 43, 52, 55),
        (38, 45, 53, 64),
        (38, 45, 55, 62),
        (34, 41, 53, 62),
        (31, 38, 53, 58),
        (33, 40, 49, 57),
        (33, 40, 52, 57),
    ]
    phrase = [
        (4, 69, 2),
        (6, 67, 1.7),
        (8, 64, 3.5),
        (11.5, 60, 1.37),
        (13, 62, 2.89),
        (16, 65, 2.3),
        (18, 69, 1.67),
        (20, 72, 3.37),
        (23.5, 74, 1.57),
        (25, 72, 1.73),
        (27, 67, 2.23),
        (29, 64, 3.37),
        (35.5, 65, 1.3),
        (37, 67, 1.6),
        (39, 64, 1.41),
        (41, 62, 3.3),
        (48, 62, 1.87),
        (50, 65, 1.63),
        (52, 69, 2.37),
        (54.5, 67, 1.52),
        (56, 64, 2.74),
        (59, 61, 2.1),
        (61.5, 57, 1.73),
    ]
    score("valley", b, phrase, 1.087)
    b = [
        (31, 38, 46, 57),
        (31, 38, 45, 58),
        (27, 34, 43, 50),
        (26, 33, 43, 51),
        (24, 31, 39, 50),
        (27, 34, 43, 51),
        (26, 33, 45, 50),
        (26, 33, 42, 48),
    ]
    score(
        "vault",
        b,
        [(2, 62, 4), (8, 63, 2), (10, 62, 4.8), (18, 55, 3.8), (24, 57, 3.3), (27.6, 54, 4.9)],
        1.33,
        True,
    )
    # Slow heartbeat and orchestral ostinato, crossfaded only when something has noticed the player.
    t = T(25.6)
    x = np.zeros_like(t)
    for i in range(64):
        buf = harp(C([38, 45, 50, 53, 54]) if i % 4 else 38, 1.12) * 0.42
        r = int(i * 0.4 * S)
        x[r : r + len(buf)] += buf[: len(x) - r]
        if i % 4 in [0, 3]:
            t0 = T(0.73)
            q = wave(46 * t0 + 1.57 * (1 - np.exp(-26 * t0))) + rand(t0, 91, 227) * 0.37
            v = q * env(t0, 0.002, 0.07) * np.exp(-t0 * (5 if i % 4 == 0 else 9)) * 0.61
            x[r : r + len(v)] += v[: len(x) - r]
    for j in range(8):
        n = [38, 38, 34, 36, 38, 39, 41, 33][j]
        r = int(j * 3.2 * S)
        for k in [0, 7, 12]:
            v = chord(n + k, 4.26) * 0.21
            x[r : r + len(v)] += v[: len(x) - r]
    x = reverb(x, 2, 0.52)
    save("pulse", x, 0.67)


def ambience():
    t = T(22)
    x = rand(t, 101, 350) * 0.36 + rand(t, 417, 804) * 0.132 + rand(t, 1650, 4200) * 0.034
    x *= 0.74 + 0.27 * wave(t * 0.24) + 0.13 * wave(t * 0.37 + 0.26) + 0.08 * wave(t * 0.67 + 0.44)
    for j in range(10):
        s = U(0, 19)
        f0 = U(1520, 2600)
        for k in range(C([2, 2, 3])):
            u = T(U(0.155, 0.32))
            a = f0 * U(0.94, 1.06)
            f = np.cumsum(a + 232 * wave(u * 5) + 86 * wave(u * 14)) / S
            v = (wave(f) + 0.18 * wave(f * 2)) * env(u, 0.034, 0.118) * 0.221
            r = int(S * (s + k * 0.359))
            x[r : r + len(u)] += v
    save("meadow", x * env(t, 0.27, 0.47), 0.39)
    t = T(8)
    x = rand(t, 69, 284) * 0.24 + rand(t, 341, 867) * 0.19 + rand(t, 1431, 2846) * 0.09
    save("water", x * env(t, 0.22, 0.31), 0.38)
    x = rand(t, 76, 462) * 0.15 + rand(t, 1300, 3510) * 0.057
    for j in range(320):
        u = T(U(0.038, 0.09))
        a = rand(u, 481, 5128) * U(0.04, 1) * np.exp(-u * U(79, 316))
        r = int(S * U(0, 7.73))
        x[r : r + len(u)] += a
    save("embers", x * env(t, 0.17, 0.21), 0.55)


def fx():
    t = T(0.56)
    save(
        "cast",
        reverb(
            (wave(726 * t - 634 * t * t) * 0.32 + wave(1421 * t - 771 * t * t) * 0.12 + rand(t, 340, 2468) * 0.39)
            * np.exp(-t * 7.87)
            * env(t, 0.029, 0.19),
            0.42,
            0.43,
        ),
    )
    save(
        "fury",
        (rand(t, 110, 830) * 0.38 + wave(171 * t - 120 * t * t) * 0.27) * np.exp(-t * 5.63) * env(t, 0.072, 0.11),
    )
    save("dash", rand(t, 110, 940) * np.exp(-(((t - 0.137) * 13) ** 2)))
    save("step", (rand(t, 67, 185) + rand(t, 693, 4500) * 0.21) * np.exp(-t * 24) * env(t, 0.008, 0.12))
    save(
        "hurt",
        (rand(t, 89, 343) * 0.39 + wave(137 * t - 311 * t * t) * 0.48 + rand(t, 1200, 3800) * 0.055)
        * np.exp(-t * 11.7)
        * env(t, 0.01, 0.21),
    )
    save(
        "hit",
        reverb((rand(t, 250, 1611) * 0.61 + wave(391 * t - 167 * t * t) * 0.47) * np.exp(-t * 28), 0.55, 0.69),
    )
    save("leaf", rand(t, 831, 4261) * env(t, 0.04, 0.27) * np.exp(-t * 7))
    t = T(1.23)
    save(
        "break",
        reverb(
            (rand(t, 140, 651) + rand(t, 2740, 5964) * 0.21) * env(t, 0.006, 0.31) * np.exp(-t * 5.61), 1.42, 0.63
        ),
    )
    save(
        "charge",
        reverb(
            (wave(t * 151 + 52 * t * t) + 0.8 * wave(t * 304 + 105 * t * t) + rand(t, 721, 1424) * 0.32)
            * env(t, 0.78, 0.48),
            1,
            0.218,
        ),
    )
    save("ward", reverb(bell(81, 1.2), 1.12, 0.83))
    save("hint", harp(76, 0.72))
    save("found", bell(86, 1.45))
    for i, n in enumerate([69, 62, 55]):
        save("bell" + str(i + 1), reverb(bell(n, 4.3), 2, 0.59))
    for k, notes in [
        ("awakening", [62, 69, 74, 76, 81]),
        ("heal", [67, 71, 79]),
        ("touch", [53, 62]),
        ("travel", [52, 57, 62, 72]),
        ("loss", [50, 49, 45, 38]),
        ("wave", [38, 45, 62]),
    ]:
        t = T(3.56)
        x = np.zeros_like(t)
        for j, n in enumerate(notes):
            r = int(0.157 * S * j)
            v = bell(n, 2.57) * (0.93 - j * 0.076) if k != "touch" else harp(n, 2.16)
            x[r : r + len(v)] += v
        save(k, reverb(x, 1.6, 0.47))


if __name__ == "__main__":
    music()
    ambience()
    fx()
    print(sum(p.stat().st_size for p in dest.glob("*.ogg")), "bytes ogg")

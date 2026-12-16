"""Veyra • score for chamber ensemble and reeds, ambience, and foley.

The three musical stems start and loop in phase (same metre and ground bass).
Pitches use MIDI numbering. The twelve cut VSCO CE recordings in ensemble/ are CC0;
see Ashbell/licenses/vsco-credits.txt. No soundfont, online service or DAW required.
"""

from pathlib import Path
import random
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

S = 24000
TAU = 2.0 * np.pi
HOME = Path(__file__).resolve().parent
dest = HOME.parent / "Ashbell" / "audio"
R = np.random.default_rng(73402)
roll = random.Random(233)
U = roll.uniform
C = roll.choice


def clock(seconds):
    return np.arange(round(S * seconds)) / S


def shape(t, attack=0.023, release=0.12):
    u = np.clip(t / attack, 0.0, 1.0) * np.clip((t[-1] - t) / release, 0.0, 1.0)
    return u * u * (3.0 - 2.0 * u)


def wave(n):
    return np.sin(n * TAU)


def band(x, lo, hi, order=3):
    return sosfilt(butter(order, (lo, hi), btype="bandpass", fs=S, output="sos"), x)


def air(t, lo, hi):
    a = band(R.standard_normal(t.shape), lo, hi)
    return a / np.std(a)


def rms(x):
    return np.sqrt(np.mean(np.square(x)))


def echo(x, sec=1.34, wet=0.55, circle=False):
    # Dark, decorrelated early reflections. Wrap reverberation at the bar line on stems.
    t = clock(sec)
    kernel = air(t, 130, 2510) * np.exp(-5.87 * t / sec) * shape(t, 0.075, 0.36)
    for at, level in [(0.036, 0.20), (0.074, -0.11), (0.113, 0.051)]:
        kernel[round(at * S)] += level * np.sqrt(np.sum(kernel * kernel))
    kernel /= np.sqrt(np.sum(kernel * kernel))
    y = fftconvolve(x, kernel)
    if circle:
        y[: len(kernel) - 1] += y[len(x) :]
    r = y[: len(x)]
    return x + r * (rms(x) / max(rms(r), 1e-6)) * wet


def print_take(name, x, db=-16, peak=0.52, cut=3540, loop=False):
    # One-shot levels are set by the loudest short block, not by a single peak.
    # This keeps a sustained note from drowning out a footstep with the same peak.
    a = np.atleast_2d(np.array(x))
    if loop:
        p = int(0.4 * S)
        a = band(np.concatenate((a[:, -p:], a), axis=-1), 44, cut, 4)[:, p:]
        # The codec does not preserve periodic padding. Feather just a few samples.
        a *= shape(clock(a.shape[-1] / S), 0.0016, 0.0016)
        level = rms(a)
    else:
        a = band(a, 55, cut, 4) * shape(
            clock(a.shape[-1] / S), 0.009, min(0.21, 0.24 * a.shape[-1] / S)
        )
        h = round(0.06 * S)
        blocks = a[:, : a.shape[-1] // h * h].reshape(-1, h)
        level = np.sqrt(np.max(np.mean(blocks**2, axis=1)))
    a *= min(peak / np.max(abs(a)), 10.0 ** (db / 20.0) / level)
    sf.write(
        dest / (name + ".ogg"),
        a.T,
        S,
        subtype="VORBIS",
        compression_level=0.73 if loop else 0.58,
    )


BASE = {
    "hLow": 37.94,
    "hMid": 48.0,
    "hTop": 54.96,
    "hHigh": 61.9,
    "cBass": 40.0,
    "cMid": 50.0,
    "cHigh": 57.0,
    "clar": 62.04,
    "viola": 62.0,
    "flute": 64.0,
    "bass": 47.0,
    "timp": 46.9,
}
SAMPLES = {}
for key in BASE:
    take, rate = sf.read(HOME / "ensemble" / (key + ".ogg"))
    assert rate == S
    SAMPLES[key] = take


def voice(part, n, dur):
    if part == "harp":
        part = min(("hLow", "hMid", "hTop", "hHigh"), key=lambda k: abs(n - BASE[k]))
    if part == "cello":
        part = min(("cBass", "cMid", "cHigh"), key=lambda k: abs(n - BASE[k]))
    take = SAMPLES[part]
    t = clock(dur)
    skip = {"viola": 0.862, "cBass": 0.174, "cMid": 0.371, "cHigh": 0.216}.get(
        part, 0.0
    )
    if skip:
        skip += U(0, 0.19)
    pos = (skip + t * 2 ** ((n - BASE[part] + U(-0.033, 0.033)) / 12)) * S
    u = np.minimum(pos.astype(int), len(take) - 2)
    x = take[u] + (take[u + 1] - take[u]) * np.minimum(1.0, pos - u)
    x[pos >= len(take) - 2] = 0.0
    if part.startswith("h") or part in ("bass", "timp"):
        x *= shape(t, 0.013 if part.startswith("h") else 0.006, min(0.55, dur * 0.49))
        # Deliberately retain the natural decay and most of the dynamic range.
        return x / max(0.024, rms(x[: int(0.215 * S)]))
    wind = part in ("flute", "clar")
    swell = 0.81 + 0.19 * wave(0.63 * t / dur + U(-0.18, 0.03))
    x *= (
        shape(
            t,
            min(dur * 0.33, 0.22 if wind else 0.78),
            min(0.56 * dur, 0.64 if wind else 1.53),
        )
        * swell
    )
    return x / max(0.019, rms(x))


def reed(midi, dur=4.82):
    # Air through a wooden pipe, answered by bowed strings. Attack, breath
    # and the follow-through are independent of the old percussive decay.
    t = clock(dur)
    air_low = air(t,90,510)*shape(t,min(dur*.28,.16),min(.62,dur*.54))
    sustained = voice("clar",midi,dur)*.151+voice("cello",midi-12,dur)*.092
    return (.088*air_low+sustained)*(1.+.061*wave(t*4.17))


# D minor. The wandering melody is independent of the wind trail.
HARMONY = [
    (38, 45, 53, 62),
    (34, 41, 50, 57),
    (41, 48, 52, 57),
    (36, 43, 52, 60),
    (38, 45, 53, 62),
    (31, 43, 50, 58),
    (34, 41, 50, 57),
    (33, 45, 49, 57),
    (38, 45, 53, 57),
    (41, 48, 53, 60),
    (36, 43, 52, 55),
    (33, 40, 52, 60),
    (34, 41, 50, 57),
    (31, 38, 50, 58),
    (33, 40, 50, 57),
    (33, 40, 49, 57),
]
# The phrasing straddles each strong beat; leave air between answers.
SONG = [
    (2, 57, 1.6),
    (3.5, 60, 0.75),
    (4.1, 62, 2.86),
    (7.0, 65, 1.49),
    (8.3, 64, 2.76),
    (11.12, 60, 1.31),
    (12.33, 55, 2.87),
    (16.58, 57, 1.74),
    (18.28, 62, 1.8),
    (20, 65, 1.37),
    (21.17, 67, 2.5),
    (23.58, 65, 1.41),
    (24.79, 62, 2.67),
    (27.48, 61, 3.66),
    (33.15, 65, 1.36),
    (34.21, 69, 2.21),
    (36.26, 67, 1.43),
    (37.41, 65, 3.05),
    (40.26, 64, 2.6),
    (42.7, 60, 1.56),
    (44.01, 57, 2.86),
    (48.0, 53, 1.81),
    (49.52, 57, 1.63),
    (50.91, 60, 1.55),
    (52.18, 62, 3.16),
    (56.14, 57, 1.4),
    (57.49, 62, 2.58),
    (59.94, 61, 3.26),
]
BEAT = 1.12


def partiture(label, count):
    track = np.zeros((2, round(count * 4 * BEAT * S)))

    def insert(buf, at, vol, pan=0.0):
        left = round((at + U(-0.023, 0.023)) * BEAT * S) % track.shape[1]
        note = buf[None, :] * vol * np.sqrt([[1.0 - pan], [1.0 + pan]])
        span = min(buf.size, track.shape[1] - left)
        track[:, left : left + span] += note[:, :span]
        if span < len(buf):
            track[:, : buf.size - span] += note[:, span:]

    for i, (r, f, m, h) in enumerate(HARMONY[:count]):
        bar = 4 * i
        if label == "valley":
            insert(voice("cello", r, 5.94), bar - 0.78, 0.155, 0.16)
            if i % 8 not in (0, 7):
                insert(voice("cello", m, 5.36), bar - 0.65, 0.109, -0.17)
            if i in (2, 3, 5, 6, 9, 10, 11, 12, 14, 15):
                insert(voice("viola", h, 5.48), bar - 0.41, 0.077, 0.4)
            arp = [r + 12, f + 12, m + 12, h + 12, m + 12, f + 12]
            for j, when in enumerate([0.02, 0.57, 1.12, 2.02, 2.57, 3.53]):
                if j in (3, 5) and (i % 3 == 1 or i in [7, 11, 15]):
                    continue
                if i % 4 == 2 and j in (1, 4):
                    continue
                pitch = arp[j]
                if j == 3 and i % 4 == 3:
                    pitch = h
                insert(
                    voice("harp", pitch, 2.59),
                    bar + when,
                    U(0.19, 0.296) * (0.68 if j == 3 else 1.0),
                    -0.31 + 0.08 * j,
                )
            if i in [0, 8]:
                insert(reed(50, 5.48), bar + 0.041, 0.248, 0.3)
        elif label == "vault":
            insert(voice("cello", r, 6.03), bar - 0.66, 0.20, -0.22)
            insert(voice("cello", f, 5.72), bar - 0.52, 0.13, 0.25)
            if i % 4 != 1:
                insert(voice("viola", m, 6.0), bar - 0.87, 0.114, 0.37)
            if i % 4 in (0, 2, 3):
                insert(voice("clar", h - 12, 4.16), bar + 0.7, 0.043, -0.35)
            if i in (0, 5, 8, 12):
                insert(reed(r + 12, 5.53), bar + 0.42, 0.413, 0.26)
            if i % 3 != 1:
                insert(voice("harp", m + 12, 3.21), bar + 1.621, 0.155, -0.26)
                insert(voice("harp", f + 12, 2.9), bar + 2.88, 0.16, -0.13)
        else:
            for j, pitch in enumerate(
                [r + 12, f + 12, r + 12, m, f + 12, m + 12, f + 12, r + 12]
            ):
                if j == 1 and i % 2 == 0:
                    continue
                insert(
                    voice("bass", pitch, 1.27),
                    bar + j * 0.5,
                    [0.51, 0.22, 0.33, 0.43, 0.48, 0.31, 0.31, 0.24][j],
                    -0.12,
                )
            for j in [0.0, 1.52, 2.02, 3.50]:
                if i % 2 == 0 and j == 3.50:
                    continue
                insert(
                    voice("timp", r + 12, 1.92),
                    bar + j,
                    0.52 if j == 0.0 else 0.22,
                    0.16,
                )
            insert(voice("viola", h, 5.71), bar - 0.75, 0.10, 0.32)
            insert(voice("cello", m, 5.02), bar - 0.5, 0.19, -0.31)
    if label == "valley":
        for off, tone, length in SONG:
            clar = off < 16.0 or off >= 48.0
            insert(
                voice("clar" if clar else "flute", tone, length * BEAT),
                off,
                0.107 if clar else 0.096,
                -0.12,
            )
    for i in range(2):
        track[i] = echo(
            track[i],
            3.14 if label == "vault" else 2.33,
            0.566 if label != "pulse" else 0.325,
            True,
        )
    # Narrow the image just a little; the whole melody must survive mono phone speakers.
    track = track * 0.81 + 0.19 * track.mean(axis=0)
    print_take(label, track, -18.8 if label != "pulse" else -19.8, 0.645, 3120, True)


def field():
    t = clock(24.0)
    x = (
        0.31 * air(t, 127, 338) + 0.13 * air(t, 370, 734) + 0.047 * air(t, 1270, 2530)
    ) * (
        0.74 + 0.145 * wave(t * 0.125) + 0.123 * wave(t * 0.5) + 0.084 * wave(t * 0.25)
    )
    for start, hz in [
        (2.21, 1374),
        (10.4, 1208),
        (12.26, 1218),
        (17.30, 1472),
        (22.37, 1112),
    ]:
        for j in range(C([2, 3])):
            u = clock(U(0.174, 0.35))
            whistle = hz + U(-60, 70) + 119 * wave(u * 3.54) + 79 * wave(u * 8.3)
            v = wave(np.cumsum(whistle) / S) * shape(u, 0.065, 0.142) * U(0.066, 0.18)
            i = round(S * (start + j * 0.386))
            x[i : i + len(u)] += v
    print_take("meadow", x, -24.0, 0.31, 2800, True)
    t = clock(11)
    x = air(t, 90, 316) * 0.279 + air(t, 351, 831) * 0.247 + air(t, 1283, 2321) * 0.119
    x *= 0.79 + 0.082 * wave(4.0 * t / 11.0) + 0.091 * wave(t / 11.0)
    for i in range(54):
        u = clock(U(0.103, 0.311))
        at = int(S * U(0.1, 10.67))
        x[at : at + len(u)] += (
            0.31 * wave(U(320, 610) * u + U(320, 940) * u * u) * shape(u, 0.034, 0.14)
        )
    print_take("water", x, -22.8, 0.36, 3350, True)
    x = air(t, 78, 220) * 0.226 + air(t, 390, 571) * 0.083 + air(t, 1363, 2560) * 0.038
    for i in range(117):
        u = clock(U(0.07, 0.174))
        at = int(S * U(0.03, 10.8))
        x[at : at + len(u)] += (
            air(u, 395, 2605)
            * shape(u, 0.006, 0.043)
            * U(0.07, 0.45)
            * np.exp(-u * 31.0)
        )
    print_take("embers", x, -23.9, 0.317, 2870, True)


def effects():
    # Gentle transients: wooden grains, cloth, stone, dust. No instantaneous hard attacks.
    def impact(t, at, damp, lo, hi, attack=0.012):
        v = np.maximum(0.0, t - at)
        return air(t, lo, hi) * np.exp(-damp * v) * np.minimum(1.0, v / attack) ** 2

    t = clock(0.58)
    for name, l, h, sand in [
        ("step", 83, 197, 0.132),
        ("earth", 68, 143, 0.277),
        ("floor", 119, 307, 0.109),
    ]:
        x = impact(t, 0.01, 19, l, h) + 0.58 * impact(t, 0.087, 26, l * 1.45, h * 1.53)
        x += sand * impact(t, 0.027, 14, 442, 2152, 0.037) + 0.079 * impact(
            t, 0.121, 21, 756, 1970, 0.023
        )
        if name == "floor":
            x += 0.23 * wave(t * 165.0) * shape(t, 0.029, 0.12) * np.exp(-t * 9.0)
        print_take(name, x, -17.4, 0.459, 2837)
    x = (
        impact(t, 0.027, 23, 273, 632)
        + impact(t, 0.081, 26, 419, 1304) * 0.7
        + impact(t, 0.194, 15, 98, 332) * 1.38
    )
    x += 0.21 * impact(t, 0.15, 10, 420, 1120, 0.074) + 0.18 * voice("bass", 48, 0.58)
    print_take("latch", echo(x, 0.58, 0.31), -15.9, 0.481)
    x = air(t, 381, 1850) * shape(t, 0.076, 0.27) * np.exp(-t * 5.7) + 0.42 * impact(
        t, 0.211, 11, 618, 2016, 0.071
    )
    print_take("leaf", x, -19.1, 0.39)
    print_take(
        "dash",
        air(t, 100, 636) * np.exp(-(((t - 0.194) / 0.089) ** 2)),
        -16.1,
        0.48,
        1970,
    )
    x = (
        impact(t, 0.011, 10, 71, 211)
        + 0.38 * impact(t, 0.018, 16, 321, 655)
        + 0.43 * voice("timp", 46, 0.58)
    )
    print_take("hurt", x, -14.8, 0.49, 1680)
    x = (
        impact(t, 0.008, 26, 140, 404)
        + 0.49 * impact(t, 0.016, 34, 533, 1316)
        + 0.25 * voice("bass", 55, 0.58)
    )
    print_take("hit", echo(x, 0.57, 0.29), -16.3, 0.47, 2280)
    t = clock(1.29)
    crack = (
        impact(t, 0.009, 24, 91, 307)
        + 0.44 * impact(t, 0.041, 29, 181, 1347)
        + 0.5 * impact(t, 0.108, 19, 198, 601)
    )
    for j in range(12):
        crack += U(0.08, 0.29) * impact(
            t, U(0.105, 0.592), U(18.0, 39.0), U(160.0, 596.0), U(713.0, 1798.0), 0.0055
        )
    print_take("wood", echo(crack, 0.9, 0.21), -15.7, 0.49, 2881)
    # Magic is built from reversed notes, cloth and bow rather than sharp pitch sweeps.
    x = air(t, 173, 785) * np.exp(-(((t - 0.131) / 0.074) ** 2)) + 0.31 * impact(
        t, 0.034, 14, 465, 1590, 0.051
    )
    x += 0.64 * voice("harp", 57, 1.29) + 0.153 * voice("harp", 69, 1.29)
    print_take("cast", echo(x, 1.13, 0.53), -16.71, 0.41, 2473)
    x = (
        air(t, 79, 361) * np.exp(-(((t - 0.19) / 0.11) ** 2))
        + 0.75 * voice("timp", 47, 1.29)
        + 0.11 * voice("cello", 43, 1.29)
    )
    print_take("fury", echo(x, 1.24, 0.4), -14.9, 0.5, 1960)
    x = (
        voice("viola", 57, 1.29) * 0.74
        + voice("harp", 50, 1.29)[::-1] * 0.79
        + air(t, 135, 456) * 0.54
    )
    x *= shape(t, 0.77, 0.44)
    print_take("charge", echo(x, 0.94, 0.37), -17.3, 0.442, 1764)
    x = (
        voice("harp", 53, 1.29)[::-1] * 0.47
        + 0.29 * air(t, 130, 619) * shape(t, 0.07, 0.412) * np.exp(-t * 2.77)
        + 0.16 * voice("bass", 49, 1.29)
    )
    print_take("break", echo(x, 1.42, 0.42), -17.24, 0.47, 2092)
    x = reed(57, 1.29) + 0.49 * voice("harp", 62, 1.29)
    print_take("ward", echo(x, 1.39, 0.59), -17.5, 0.414, 2510)
    print_take("hint", voice("harp", 62, 0.42), -16.1, 0.44, 2120)
    for i, tone in enumerate([65, 57, 50]):
        t=clock(2.27)
        x=voice(["flute","clar","viola"][i],tone,2.27)*.48
        x+=.27*voice("cello",tone-12,2.27)+.23*air(t,137,928)*shape(t,.29,1.13)
        print_take("wind" + str(i + 1), echo(x, 1.67, .43), -18.7, .413, 2820)
    for k, notes, spacing in [
        ("awakening", [50, 57, 62, 65, 69], 0.191),
        ("touch", [50, 57], 0.113),
        ("found", [57, 65], 0.151),
        ("travel", [50, 45, 57, 62], 0.229),
        ("heal", [53, 57, 65], 0.191),
        ("wave", [38, 50, 57], 0.081),
        ("loss", [50, 45, 41, 38], 0.327),
    ]:
        t = clock(
            4.54
            if k in ("awakening", "loss", "travel")
            else (1.87 if k == "found" or k == "touch" else 3.14)
        )
        x = np.zeros_like(t)
        for j, n in enumerate(notes):
            i = round(S * spacing * j)
            d = (len(x) - i) / S
            part = (
                "cello"
                if k == "loss"
                else ("timp" if j == 0 and k == "wave" else "harp")
            )
            v = voice(part, n, d)
            if k in ("wave", "travel", "awakening"):
                v += reed(n, d) * 0.872
            x[i:] += v * (0.96 - j * 0.104)
        print_take(
            k, echo(x, 2.21, 0.56), -15.5 if k == "wave" else -17.28, 0.477, 3050
        )


def splash():
    # Broken spray above a low, sliding entry. Isolated random stream so
    # rendering this foley clip alone and reprinting the score agree.
    g=np.random.default_rng(912)
    t=clock(.775)
    wash=band(g.standard_normal(len(t)),194,1226)*shape(t,.076,.37)*np.exp(-4.81*t)
    wash+=.43*band(g.standard_normal(len(t)),1910,5311)*np.exp(-6.33*t)
    for _ in range(52):
        u=np.maximum(0,t-g.uniform(.013,.423))
        wash+=wave(g.uniform(327,2037)*u+2701*u*u)*np.exp(-u*107)*.149
    print_take("splash",wash,-19.,.47,5080)


def downpour():
    # A separate 16-second stereo sound bed. Close drops, leaf scatter and
    # the broad caul of the squall, with no percussion in the score itself.
    t = clock(16)
    broad = air(t, 84, 301) * (.154 + .064 * wave(t * .125))
    channels = []
    for i in range(2):
        x = broad + .141 * air(t, 1330, 5332) + .129 * air(t, 458, 1110)
        x *= .793 + .14 * wave(t * .1875 + .18 * i) + .103 * wave(t * .4375)
        u = clock(.071)
        for _ in range(477):
            j = int(U(.0, 15.925) * S)
            x[j:j + len(u)] += (.24 * air(u, 881, 4224) + .28 * wave(U(637, 1631) * u + 4421 * u ** 2)) * shape(u, .0031, .044) * np.exp(-u * U(38, 92))
        channels.append(x)
    print_take("shower", np.vstack(channels), -22.8, .482, 5731, True)


if __name__ == "__main__":
    for name, count in [("valley", 16), ("vault", 16), ("pulse", 16)]:
        partiture(name, count)
    field()
    effects()
    splash()
    downpour()
    print("Vorbis takes:", sum(p.stat().st_size for p in dest.glob("*.ogg")), "bytes")

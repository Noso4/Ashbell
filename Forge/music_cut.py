"""Mix the game's music and effects underneath the captured tour."""

import soundfile as sf, numpy as np, subprocess, sys, os, random
from pathlib import Path
import imageio_ffmpeg as ff
from scipy.signal import resample_poly

base = Path(__file__).resolve().parents[1]
audio = base / "Ashbell" / "audio"
path = Path(sys.argv[1])
shot = np.cumsum([0, 92, 57, 72, 63, 51, 71, 85, 81, 73]) / 24.0
length = shot[-1]
S = 24000
mix = np.zeros((int(length * S), 2), dtype="f")
random.seed(249)


def cue(k, at, vol, start=0, end=100.0, enter=0.015, leave=0.07, pitch=1.0):
    x, s = sf.read(audio / (k + ".ogg"), always_2d=True, dtype="float32")
    assert s == S
    x = x[int(start * s) :]
    if pitch != 1.0:
        x = resample_poly(x, 100, round(100 * pitch), axis=0)
    u = int(at * S)
    x = x[: min(len(mix) - u, max(0, int((end - at) * S)))]
    t = np.arange(len(x)) / S
    e = np.minimum(np.minimum(t / enter, 1), np.clip((t[-1] - t) / leave, 0, 1))
    mix[u : u + len(x)] += vol * x * e[:, None]


cue("valley", 0, 0.78, 3.0, 13.7, 0.49, 4.21)
cue("meadow", 0, 0.31, 0.48, 10.0, 0.67, 1.07)
cue("water", shot[2] - 0.72, 0.49, 0, shot[3] + 0.2, 0.81, 0.67)
cue("vault", shot[3] - 0.37, 0.72, 3.7, 90, 2.1, 0.71)
cue("embers", shot[4], 0.24, 0, shot[7], 1.7, 0.76)
cue("pulse", shot[6] - 0.98, 0.47, 0.0, 98, 1.2, 0.67)
cue("touch", 1.33, 0.22)
cue("bell2", shot[2] - 0.33, 0.36, 0, 18, 0.035, 0.13, 0.89)
cue("bell3", shot[3], 0.57, 0, 18, 0.03, 0.27, 0.93)
for i, w in enumerate([0.405, 0.716, 0.88, 0.63, 0.46, 0.45, 0.95, 0.62, 0.86]):
    for at in np.arange(shot[i] + w * 0.76, shot[i + 1], w):
        cue("step", at, 0.18, pitch=random.uniform(0.87, 1.12))
cue("travel", shot[4], 0.34, 0, 17, 0.02, 0.73, 0.76)
cue("touch", shot[5] + 0.84, 0.43, pitch=0.72)
for tick in [10, 23, 49, 66]:
    at = shot[6] + tick / 24.0
    cue("cast", at, 0.41, pitch=random.uniform(0.92, 1.12))
    cue("hit", at + 0.19, 0.4)
cue("ward", shot[6] + 32 / 24.0, 0.36, pitch=0.76)
cue("fury", shot[6] + 1.91, 0.26)
cue("wave", shot[6] + 3.14, 0.53)
cue("bell3", shot[7] + 0.67, 0.61, pitch=0.75)
cue("charge", shot[8] + 0.91, 0.38)
cue("fury", shot[8] + 1.92, 0.61, pitch=0.8)
cue("ward", shot[8] + 2.36, 0.41, pitch=0.85)
t = np.arange(len(mix)) / S
mix *= np.clip((length - t) / 0.59, 0, 1)[:, None]
mix = 0.92 * np.tanh(mix * 1.76)
sf.write(path / "mix.wav", mix, S)
exe = ff.get_ffmpeg_exe()
fades = ["fade=out:st=%.5f:d=0.62" % (length - 0.62)]
subprocess.run(
    [
        exe,
        "-v",
        "error",
        "-y",
        "-threads",
        "2",
        "-framerate",
        "24",
        "-i",
        str(path / "%04d.jpg"),
        "-i",
        str(path / "mix.wav"),
        "-vf",
        ",".join(fades),
        "-pix_fmt",
        "yuv420p",
        "-c:v",
        "libx264",
        "-threads",
        "2",
        "-crf",
        "18",
        "-maxrate",
        "3140k",
        "-bufsize",
        "4150k",
        "-preset",
        "fast",
        "-c:a",
        "aac",
        "-b:a",
        "128k",
        "-ar",
        "44100",
        "-movflags",
        "+faststart",
        "-metadata",
        "title=Пепельный звон | Кадры из игры",
        str(base / "Ashbell.mp4"),
    ],
    check=True,
)
print(length, "s ·", (base / "Ashbell.mp4").stat().st_size, "bytes")

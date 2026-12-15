"""Encode the 720 gameplay frames and the master bus captured by atelier_tour.gd."""

import os
import subprocess
from pathlib import Path

import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1]
CAPTURE = ROOT / ".cache" / "tour"


def encode():
    for src in ("take00000001.png", "take00000720.png", "take.wav"):
        if not (CAPTURE / src).is_file():
            raise SystemExit(f"No {src} in {CAPTURE}. Run Forge/atelier_tour.gd first.")
    # The end of the capture contains a few extra engine shutdown frames.
    # Keep the near ink cells, distant details and full-resolution interface.
    args = [
        imageio_ffmpeg.get_ffmpeg_exe(),
        "-y",
        "-loglevel",
        "error",
        "-threads",
        "2",
        "-start_number",
        "1",
        "-framerate",
        "24",
        "-i",
        str(CAPTURE / "take%08d.png"),
        "-ss",
        "0.041666667",
        "-i",
        str(CAPTURE / "take.wav"),
        "-threads",
        "2",
        "-filter_threads",
        "2",
        "-vf",
        "scale=1152:648:flags=area:out_color_matrix=bt709,format=yuv420p,fade=t=out:st=29.42:d=0.53",
        "-r",
        "24",
        "-t",
        "30",
        "-colorspace",
        "bt709",
        "-color_primaries",
        "bt709",
        "-color_trc",
        "bt709",
        "-c:v",
        "libx264",
        "-preset",
        "slow",
        "-x264-params",
        "qcomp=0.72:deblock=-1,-1:aq-mode=3",
        "-b:v",
        "2592k",
        "-passlogfile",
        str(CAPTURE / "encode"),
    ]
    subprocess.run(args + ["-an", "-pass", "1", "-f", "null", os.devnull], check=True)
    output = ROOT / "Ashbell-Preview.mp4"
    finish = [
        "-pass",
        "2",
        "-c:a",
        "aac",
        "-b:a",
        "128k",
        "-af",
        "volume=3dB,afade=t=out:st=29.16:d=0.82",
        "-movflags",
        "+faststart",
        "-metadata",
        "title=Пепельный ветер · Четыре оттиска · 10.0",
        "-metadata",
        "comment=Десять планов из игры, 24 кадра/с. Съёмка и звук: Godot 4.4.1 Movie Maker.",
        str(output),
    ]
    subprocess.run(args + finish, check=True)
    print(output.name, output.stat().st_size, "bytes")


if __name__ == "__main__":
    encode()

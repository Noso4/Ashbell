"""Reachability check, using the built world, not a simplified artist's map."""

import json, zstandard, math
from pathlib import Path
import numpy as np
from scipy.ndimage import label, distance_transform_edt
from PIL import Image

base = Path(__file__).resolve().parents[1]
p = base / "Ashbell" / "world"
g = json.loads((p / "map.json").read_text())
buf = zstandard.ZstdDecompressor().decompress((p / "valley.dat").read_bytes()[4:])
height = np.frombuffer(buf, dtype="<f", count=g["grid"] ** 2).reshape(
    g["grid"], g["grid"]
)
rate = 4
starts = [(-0.74, 101.34), (0, 21), (0, 12), (0, 22), (0, 11)]
for zone, area in enumerate(g["zones"]):
    B = g["limit"] + 1 if not zone else 50
    D = 2 * B * rate
    v = np.arange(D, dtype="f") / rate - B
    x, z = np.meshgrid(v, v)

    def ip(a, b):
        return int((b + B) * rate + 0.5), int((a + B) * rate + 0.5)

    if zone == 0:
        gx = (x + g["radius"]) / 1.5
        gz = (z + g["radius"]) / 1.5
        i = gx.astype(int)
        j = gz.astype(int)
        a = height[j, i]
        b = height[j + 1, i]
        c = height[j, i + 1]
        d = height[j + 1, i + 1]
        u = gx - i
        w = gz - j
        y = a + np.where(u < w, (b - a) * w + (d - b) * u, (c - a) * u + (d - c) * w)
        for px, pz, pw, pd, py in g["bridges"]:
            f = (abs(x - px) < pw) & (abs(z - pz) < pd)
            y[f] = np.maximum(py, y[f])
        free = (y > 0.04) & (abs(x) < g["limit"]) & (abs(z) < g["limit"])
        for p0 in [(3, 17), (72, 18), (-34, 16), (166, 17)]:
            j, i = ip(*p0)
            print(
                "crossing",
                p0,
                np.max(abs(np.diff(y[j - 11 * rate : j + 13 * rate : 2, i]))).round(2),
            )
    else:
        free = np.zeros_like(z, dtype=bool)
        for ax, az, bx, bz in area["rooms"]:
            free |= (
                (x > ax + 0.31) & (z > az + 0.31) & (x < bx - 0.31) & (z < bz - 0.31)
            )
    for px, pz, pw, pd, _ in area["obs"]:
        a, b = ip(px, pz)
        dx = math.ceil((pw + 0.4) * rate)
        dz = math.ceil(((pd or pw) + 0.4) * rate)
        sl = np.s_[
            max(0, a - dz) : max(0, a + dz + 1), max(0, b - dx) : max(0, b + dx + 1)
        ]
        u = x[sl] - px
        v = z[sl] - pz
        if pd:
            free[sl] &= (abs(u) >= pw + 0.31) | (abs(v) >= pd + 0.31)
        else:
            free[sl] &= u * u + v * v >= (pw + 0.31) ** 2
    components, n = label(free)
    root = components[ip(*(starts[zone] if zone < 5 else area["spawn"]))]
    assert root, ("solid start", zone)
    reachable = components == root
    dist = distance_transform_edt(~reachable) / rate
    print(
        "zone",
        zone,
        "components",
        n,
        "root",
        root,
        "reachable",
        np.mean(reachable[free]).round(5),
    )
    cnt = 0
    for row in g["entities"] + g["foes"]:
        if row["zone"] != zone:
            continue
        px, py, pz = row["pt"]
        d = dist[ip(px, pz)]
        if d > 1.35 or row["k"] in ("lord", "revenant", "moth") and d > 0.34:
            print("   ", row["id"], px, pz, d.round(2))
        assert d < 2.3, row
        cnt += 1
    print("  checked", cnt)
    if zone == 0 and (base / ".cache").exists():
        arr = np.stack(
            [
                np.minimum(y * 5 + 56, 237),
                np.minimum(y * 6 + 69, 228),
                np.minimum(y * 2 + 91, 223),
            ],
            2,
        )
        arr[~reachable] = [18, 10, 14]
        arr[y < 0.04] = [14, 46, 109]
        im = Image.fromarray(arr.astype("uint8"))
        im.resize((600, 600)).save(base / ".cache" / "navi.png")

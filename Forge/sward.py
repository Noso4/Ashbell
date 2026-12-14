"""Author pigment masks, short brush strokes and the near meadow layer.

Run after vaults.py. Positions are sampled from the *shipped* height data with
its exact diagonal. One instanced clump is a drawing of 15–40 blades. No
geometry is rerolled as the camera turns. The grid is only for frustum culling.
"""

from pathlib import Path
import json, random, struct
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
import zstandard

ROOT = Path(__file__).resolve().parents[1] / "Ashbell"
ART = ROOT / "art"
WORLD = ROOT / "world"


def washes():
    r = random.Random(2418)
    gen = np.random.default_rng(542)

    def noise(h, w):
        a = gaussian_filter(gen.normal(size=(512, 512)), (h, w), mode="wrap")
        return a / a.std()

    # Contour of the colour masses, dry-brush relief, chips of slate and flint.
    wash = (
        0.51
        + noise(16, 22) * 0.152
        + noise(7, 11) * 0.073
        + noise(2, 3.1) * 0.042
        + noise(0.55, 0.67) * 0.029
    )
    hill = 0.50 + 0.093 * noise(4, 7) + 0.029 * noise(0.64, 2)
    tile = Image.fromarray(np.uint8(np.clip(hill * 255, 34, 199)))
    ink = ImageDraw.Draw(tile)
    pebbles = Image.new("L", (512, 512), 0)
    flint = ImageDraw.Draw(pebbles)
    for i in range(4100):
        x, y = r.randrange(512), r.randrange(512)
        light = tile.getpixel((x, y)) + r.randint(-42, 45)
        for _ in range(r.randint(3, 6)):
            a = x + r.randint(-5, 5)
            b = y + r.randint(-3, 3)
            d = r.randrange(2, 8)
            c = r.choice((-1, -1, 0, 1))
            ink.line((a, b + 1, a + d, b + 1 + c), max(30, light - 37), r.randint(1, 2))
            ink.line((a, b, a + d - 1, b + c), min(255, light + 11))
            ink.point((a + d - 1, b + c - 1), min(255, light + 44))
        if i % 4:
            continue
        m = r.randint(2, 5) if i % 12 else r.randint(6, 12)
        h = int(m * r.uniform(0.42, 0.92))
        flint.polygon(
            [
                (x - m, y),
                (x - 1, y - h),
                (x + m - 2, y - h + 1),
                (x + m, y + 1),
                (x + 1, y + h),
                (x - m + 2, y + h - 1),
            ],
            59,
        )
        flint.polygon(
            [
                (x - m, y - 1),
                (x - 2, y - h),
                (x + m - 3, y - h + 1),
                (x + m - 1, y),
                (x + 1, y + h - 2),
                (x - m + 2, y + h - 3),
            ],
            r.randint(109, 211),
        )
        flint.line((x - m + 2, y - 2, x - 1, y - h), 251, 1)
    out = Image.merge(
        "RGB", (Image.fromarray(np.uint8(np.clip(wash * 255, 0, 255))), tile, pebbles)
    )
    out.save(ART / "washes.png", optimize=True)


def blades():
    rows = [
        "151c29 1b302b 21412e 2b5935 397337 578e3e 7da344 a6b752 b8ce72",
        "121f2a 132b2e 153e33 1d553b 2b6b3c 3e8543 589944 8aaf55 b8c861",
        "171c2d 1b2e34 1c403a 255345 366e4e 508849 689c52 96b654 b9c164",
        "231d29 343329 45442e 565630 707037 898c39 ada14a cdb45d e1d479",
        "281b27 422227 653129 834126 9f5429 b16b34 cf8f3d d8a94a f1cd64",
        "191c29 1c302b 264135 2c5b43 436f42 568246 819851 a8a962 d8bf78",
    ]
    r = random.Random(21231)
    sheet = Image.new("RGBA", (384, 192))
    for j, row in enumerate(rows):
        inks = ["#" + x for x in row.split()]
        for k in range(8):
            tile = Image.new("RGBA", (48, 32))
            d = ImageDraw.Draw(tile)
            lean = r.uniform(-3, 5)
            for layer in range(3):
                for _ in range(16 if k < 6 else 10):
                    x = r.randrange(3, 45)
                    y = r.randrange(26, 31)
                    h = int(
                        (1 - abs(x - 24) / 43) * r.uniform(14, 29) * (1 - 0.29 * layer)
                    )
                    dx = round(lean + r.uniform(-3.8, 2.7) + 0.168 * (x - 24))
                    end = max(1, min(46, x + dx))
                    w = r.choice([1, 2, 2, 3])
                    # Join strokes by layer, not per blade. Small families
                    # of light along a rim, one broad shadow underneath.
                    v = (6,4,3)[layer]+int(((x+k*7)//15)%4==0)
                    d.polygon(
                        [
                            (x - w, y),
                            (x - 1 + dx // 2, y - h // 2),
                            (end, y - h),
                            (end + 1, y - h + max(1, h // 4)),
                            (x + w, y),
                        ],
                        inks[v],
                    )
                    if layer==0:
                        d.line((end, y-h, x+dx//2, y-h//2),inks[min(v+1,8)],2)
                    d.line((x - 2, y - 1, x + 2, y), inks[max(1, v - 2)], 3)
                    if r.random() < 0.056 and layer==0:
                        d.point((end, y - h), inks[8])
            if k == 7:
                for _ in range(6):
                    x = r.randrange(4, 43)
                    y = r.randrange(2, 15)
                    d.line((x, y, x - 2, 25), inks[5])
                    d.line((x, y + 1, x + 2, y + 1), inks[2])
                    d.line(
                        (x - 1, y, x + 1, y),
                        r.choice(["#ffda67", "#ffebbe", "#a7d884", "#8fd2cc"]),
                    )
                    d.point((x, y - 1), "#f0b368")
            sheet.alpha_composite(tile, (48 * k, j * 32))
    sheet.save(ART / "tufts.png", optimize=True)


def grow():
    scene = json.loads((WORLD / "map.json").read_text())
    buf = zstandard.ZstdDecompressor().decompress(
        (WORLD / "valley.dat").read_bytes()[4:]
    )
    side = scene["grid"]
    B = scene["radius"]
    H = np.frombuffer(buf, dtype="<f", count=side**2).reshape(side, side)

    def altitude(x, z):
        u, v = (x + B) / 1.5, (z + B) / 1.5
        a, b = u.astype(int), v.astype(int)
        u -= a
        v -= b
        return (
            H[b, a] * (1 - np.maximum(u, v))
            + H[b + 1, a + 1] * np.minimum(u, v)
            + H[b, a + 1] * np.maximum(u - v, 0.0)
            + H[b + 1, a] * np.maximum(v - u, 0.0)
        )

    pigment = np.asarray(Image.open(ART / "field.png").convert("RGB")) / 255.0
    # Exclude houses and the timber of the piers. Small clumps may still
    # grow up against tree trunks and along both sides of a road.
    blocked = Image.new("L", (1080, 1080))
    ink = ImageDraw.Draw(blocked)
    for x, z, rx, rz, _ in scene["zones"][0]["obs"] + scene["bridges"]:
        # Out-of-bounds cliffs are not houses. Keep the old random stream
        # when a rim collider is added at the edge of the playable area.
        if rx < 0.89 or max(abs(x), abs(z)) > 202:
            continue
        rz = rz or rx
        ink.rectangle(
            tuple(round((t + B) * 2.5) for t in (x - rx, z - rz, x + rx, z + rz)), 255
        )
    fence = np.asarray(blocked)
    r = np.random.default_rng(25981)
    data = bytearray(b"SOD1")
    total = 0
    for cz in range(-B, B, 18):
        for cx in range(-B, B, 18):
            count = 28
            j, i = np.indices((count, count))
            i = i.ravel()
            j = j.ravel()
            x = cx + (i + r.random(len(i))) * 18 / count
            z = cz + (j + r.random(len(i))) * 18 / count
            y = altitude(x.clip(-215, 215), z.clip(-215, 215))
            a, b = ((x + B) * 2.5).astype(int), ((z + B) * 2.5).astype(int)
            road, light, dry = pigment[b, a].T
            clump = (
                np.sin(0.93 * x + 0.47 * z)
                + np.cos(0.52 * x - 0.99 * z)
                + 0.65 * np.cos(0.19 * x + 0.26 * z)
            )
            ok = (
                (road < r.uniform(0.1, 0.46, len(x)))
                & (fence[b, a] == 0)
                & (y > -0.08)
                & (np.maximum(np.abs(x), np.abs(z)) < 203)
            )
            ok &= ~((x < -133) & (x > -175) & (z > 52) & (z < 112))
            ok &= (clump > -1.1) | (r.random(len(x)) < 0.32)
            if not ok.any():
                continue
            x, y, z, road, light, dry, clump = [
                v[ok] for v in [x, y, z, road, light, dry, clump]
            ]
            n = len(x)
            total += n
            radius = r.uniform(0.94, 1.53, n)
            angle = r.uniform(0, np.pi, n)
            width = np.sin(angle) * radius
            depth = np.cos(angle) * radius
            h = r.uniform(0.269, 0.526, n) * np.clip(
                1 + 0.173 * clump - 0.8 * road, 0.48, 1.48
            )
            wet = y < 0.52
            h = np.where(wet, h * 1.46, h)
            rise = altitude(x + width * 0.5, z + depth * 0.5) - altitude(
                x - width * 0.5, z - depth * 0.5
            )
            idx = np.where(
                wet,
                5,
                np.where(
                    dry > 0.68,
                    4,
                    np.where(
                        dry > 0.354, 3, np.where(light < 0.52, 2, r.integers(0, 2, n))
                    ),
                ),
            )
            variant = idx * 8 + (
                r.integers(0, 8, n) if cx > -100 else r.integers(0, 7, n)
            )
            rows = np.zeros((n, 16), dtype="<f")
            rows[:, [0, 2, 3, 4, 5, 7, 8, 10, 11]] = np.stack(
                [width, -depth, x, rise, h, y - h * 0.16 - 0.024, depth, width, z], 1
            )
            # The ridge and two flanks rest on the same local slope.
            sx=altitude(x+.5,z)-altitude(x-.5,z)
            sz=altitude(x,z+.5)-altitude(x,z-.5)
            rows[:, 12:] = np.stack([variant / 64,light,.5+sx,.5+sz],1)
            steps = np.array([256] * 12 + [64, 32, 32, 32])
            data.extend(struct.pack("<I2f", n, cx, cz))
            data.extend((np.rint(rows * steps) / steps).astype("<f").tobytes())
    path = WORLD / "sward.dat"
    path.write_bytes(
        struct.pack("<I", len(data)) + zstandard.ZstdCompressor(level=13).compress(data)
    )
    print("Meadow:", total, "clumps,", path.stat().st_size, "bytes")


if __name__ == "__main__":
    blades()
    washes()
    grow()

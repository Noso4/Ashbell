"""Pose the miniature figures in their own pixel grid. This is an offline cut-paper rig:
hand-separated arms, elbow arcs, eyelids, faces, cloth, contact feet, spectral ribbons.
The original v4 speak cels live only on the dialogue page; all walkers are 3D.
"""

import json, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "Ashbell/art"
MASTERS = ROOT / "Forge/masters"
TAU = math.tau
sin = math.sin
cos = math.cos
frames, sources = {}, {}


def source(name):
    m = Image.open(MASTERS / (name + ".png")).convert("RGBA")
    alpha = m.getchannel("A")
    m = (
        m.convert("RGB")
        .quantize(67, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        .convert("RGBA")
    )
    m.putalpha(alpha.point(lambda p: 255 if p >= 127 else 0))
    return m.crop(m.getbbox())


def record(name, clip, frame, m, px, py, high):
    a, b, c, d = m.getbbox()
    key = name + "/" + clip
    if key not in frames:
        frames[key] = []
    frames[key].append(None)
    sources[key, frame] = (m.crop((a, b, c, d)), px - a, py - b, high)


def curve(v, a, b):
    f = np.clip((v - a) / (b - a), 0.0, 1.0)
    return f * f * (3.0 - 2.0 * f)


def sample(m, x, y):
    u = np.rint(x).astype(int)
    v = np.rint(y).astype(int)
    b = np.asarray(m)
    valid = (u >= 0) & (u < m.width) & (v >= 0) & (v < m.height)
    out = np.zeros((*x.shape, 4), dtype=np.uint8)
    out[valid] = b[v[valid], u[valid]]
    return Image.fromarray(out)


def fill(m, mask, extra):
    # Supply a few pixels of underpainting behind pieces that swing away from the body.
    a = np.array(m)
    a[mask, 3] = 0
    dist, nearest = distance_transform_edt(a[:, :, 3] < 0.5, return_indices=True)
    cover = (dist <= extra) & mask
    a[cover] = a[nearest[0][cover], nearest[1][cover]]
    return Image.fromarray(a)


def isolate(m, shapes, extra=1.4):
    mask = Image.new("L", m.size)
    for s in shapes:
        ImageDraw.Draw(mask).polygon(s, 255)
    a = Image.new("RGBA", m.size)
    a.paste(m, (0, 0), mask=mask)
    return a, fill(m, np.asarray(mask) > 0, extra)


def actors(name):
    src = source(name)
    w, h = src.size
    my, mx = np.indices((h + 44, w + 76), dtype=float)
    x = mx - 38
    y = my - 22
    frame = src.copy()
    if name == "roadkeeper":
        light, frame = isolate(
            frame, [[(0, 38), (13, 39), (16, 45), (13, 52), (13, 74), (0, 76)]], 1.4
        )
        # Lamplight needs to move as a rigid weight underneath the wrist joint.
        lamp, hand = isolate(light, [[(0, 46), (12, 46), (13, 74), (0, 76)]], 0.1)
    for clip, count in [("speak", 13)]:
        for i in range(count):
            phase = TAU * i / count
            lift = sin(phase * 0.5) ** 4
            chat = clip == "speak"
            brim = sin(phase)
            nod = (
                (sin(phase * 2.0 + 0.83) * 1.5 + 1.6 * lift)
                if chat
                else (1.72 * lift - 0.9 * sin(phase))
            )
            blink = (i in (16, 17)) if not chat else i == 9
            syllable = [0, 1, 2, 1, 0, 2, 1, 2, 1, 0, 0, 1, 0][i] if chat else 0
            im = frame.copy()
            d = ImageDraw.Draw(im)
            upper = curve(y, h * 0.85, 24)
            if name == "roadkeeper":
                # Hood dipping; the other hand tugs at the sash, hem counter-swings.
                if blink:
                    d.line((27, 13, 29, 13), "#9a542b")
                    d.line((31, 13, 35, 13), "#b27340")
                    d.line((31, 14, 35, 14), "#532521")
                    d.point((28, 14), "#532521")
                if syllable:
                    d.line((30, 18, 32, 18), "#7a3427")
                    d.line((30, 19, 32, 19), "#eeaa60" if syllable == 1 else "#562429")
                neck = curve(y, 36, 18)
                wave = curve(y, 50, 112)
                sides = curve(abs(x - 33), 9, 24)
                dx = brim * (0.69 * upper + 1.4 * neck) + wave * sides * (
                    3.91 * np.sin(0.071 * y - phase * 2.0) + 1.47 * brim
                )
                dy = (
                    1.3 * brim * upper
                    + neck * (nod + (x - 31) * brim * 0.109)
                    + wave * sides * 1.68 * cos(phase * 2.0)
                )
                dy -= (
                    curve(x, 29, 43)
                    * curve(x, 55, 46)
                    * curve(abs(y - 55), 21, 5)
                    * lift
                    * 4.12
                )
                body = sample(im, x - dx, y - dy)
                bend = (-0.71 if chat else -0.53) * lift - 0.083 * cos(phase)
                # Screen Y grows downwards; positive rotation lifts the left forearm.
                hx = 20.0 - 14.0 * cos(bend) + 4.0 * sin(bend)
                hy = 40.0 + 14.0 * sin(bend) + 4.0 * cos(bend) + brim * 1.29
                angle = sin(phase * 2.0 - 0.4) * 0.139
                bx = x - hx
                by = y - hy
                glass = sample(
                    lamp,
                    6.0 + cos(angle) * bx + sin(angle) * by,
                    44.0 - sin(angle) * bx + cos(angle) * by,
                )
                bd = ImageDraw.Draw(body)
                bd.line(
                    [
                        (round(hx) + 38, round(hy) + 22),
                        (round(20 + brim) + 38, round(40 + brim) + 22),
                    ],
                    "#2e1719",
                    8,
                )
                bd.line(
                    [
                        (round(hx) + 38, round(hy) + 22),
                        (round(20 + brim) + 38, round(40 + brim) + 22),
                    ],
                    "#69341e",
                    5,
                )
                arm = sample(
                    hand,
                    20.0
                    + cos(bend) * (x - 20.0)
                    - sin(bend) * (y - 40.0 - brim * 1.29),
                    40.0
                    + sin(bend) * (x - 20.0)
                    + cos(bend) * (y - 40.0 - brim * 1.29),
                )
                body.alpha_composite(glass)
                body.alpha_composite(arm)
            elif name == "miller":
                if blink:
                    for xx in (27, 34):
                        d.line((xx - 1, 19, xx + 1, 19), "#543022")
                if syllable:
                    d.line((30, 25, 33, 25 + syllable // 2), "#5e332b")
                neck = curve(y, 39, 26)
                page = curve(abs(y - 55), 20, 6) * curve(x, 6, 19)
                brimtilt = brim * (x - 27) * 0.112
                dx = (
                    brim * upper
                    + neck * (1.7 * brim + 1.6 * lift)
                    + curve(y, 51, 101)
                    * curve(y, 107, 103)
                    * curve(abs(x - 29), 12, 24)
                    * 2.2
                    * sin(phase * 2.0)
                )
                dy = (
                    cos(phase) * upper
                    + neck * (nod + brimtilt + lift * 2.7)
                    + page * (-4.7 * lift - 0.092 * (x - 33) * brim + 1.45 * brim)
                )
                # A paper leaf lifts and falls over Savva's open atlas.
                if i in [7, 8, 9, 10, 11, 12, 13] and not chat:
                    t = (i - 7) / 6
                    edge = round(43 + 10 * cos(t * math.pi))
                    height = round(49 - 11 * sin(t * math.pi))
                    d.polygon(
                        [(41, 52), (edge - 4, height), (edge, height - 1), (47, 52)],
                        "#f6d797",
                        "#9c6943",
                    )
                    d.line(
                        [(41, 51), (edge - 4, height), (edge, height - 1)], "#fff1ce"
                    )
                body = sample(im, x - dx, y - dy)
            else:
                if blink:
                    for xx in (41, 47):
                        d.line((xx - 1, 14, xx + 1, 14), "#738198")
                if syllable:
                    d.line((43, 19, 45, 19 + syllable // 2), "#4c5263")
                hair = curve(x, 36, 15) * curve(y, 17, 38) * curve(y, 82, 53)
                arms = curve(x, 17, 39) * curve(abs(y - 39), 17, 5)
                silk = curve(y, 39, 134)
                neck = curve(y, 34, 19)
                dx = (
                    brim * (0.84 * upper + 1.9 * neck)
                    + hair * (2.8 * np.sin(phase * 2.0 - y * 0.086) - 3.43 * lift)
                    + silk * 3.3 * np.sin(phase * 2.0 - y * 0.041)
                    + arms * lift * 1.4
                )
                dy = (
                    upper * 1.3 * brim
                    + neck * (2.13 * lift + nod + brim * (x - 42) * 0.132)
                    - arms * (4.74 * lift + 1.6 * brim)
                    + silk * 2.08 * np.sin(phase - 0.13 * x)
                )
                body = sample(im, x - dx, y - dy)
            record(name, clip, i, body, w * 0.5 + 38, h + 22, h)


def residents():
    from townsfolk import livery, swatch
    from figures import PATTERNS
    from PIL import ImageColor

    # In the four old idle drawings, alpha codes 208–228 name stitches
    # and hair/skin colours, not transparencies. Use the actual model dyes.
    paper = Image.open(MASTERS / "paper.png").convert("RGBA")
    actors = json.loads((ART.parent / "world/map.json").read_text())["people"]
    recipes = {a["id"]: (a["style"], livery[a["id"]]) for a in actors}
    for name, (style, dye) in {**recipes, **PATTERNS}.items():
        colours = [ImageColor.getcolor(s, "RGBA") for s in swatch(dye)]
        for k in range(4):
            pixels = np.array(
                paper.crop((72 * k, 104 * style, 72 * k + 72, 104 * style + 104))
            )
            idx = pixels[:, :, 3].copy()
            for j, c in enumerate(colours):
                pixels[idx == 208 + j] = c
            im = Image.fromarray(pixels)
            # The eight new outfits have recognisable silhouettes in miniature.
            d = ImageDraw.Draw(im)
            if name in ("leaf", "soroka"):
                for i in range(6):
                    u, v = 28 + 3 * i, 18 - abs(3 - i)
                    d.line((u - 2, v - 2, u + 2, v + 1), "#55a147", 2)
                    d.point((u, v), "#f3bc48" if name == "leaf" else "#ef3645")
            if name == "goldsmith":
                for u in [34, 40]:
                    d.ellipse((u - 2, 17, u + 2, 21), "#39546e", "#efbd69")
                    d.point((u, 18), "#ffebc6")
            if name in ("lecturer", "veil"):
                for i in range(7):
                    d.point((29 + i * 2, 11 - abs(i - 3)), "#fae699")
                    d.line((29 + i * 2, 12 - abs(i - 3), 29 + i * 2, 14), "#84c8db")
            if name in ("garnet", "dusk"):
                for h in [-1, 1]:
                    d.polygon(
                        [
                            (38 + 8 * h, 16),
                            (38 + 15 * h, 8),
                            (38 + 13 * h, 18),
                            (38 + 7 * h, 21),
                        ],
                        "#f3b947" if name == "garnet" else "#aacad7",
                        "#713632",
                    )
            if name == "tollman":
                d.polygon(
                    [(31, 42), (43, 42), (47, 65), (29, 63)], "#462333", "#8c3731"
                )
                for h in range(3):
                    d.line((32, 45 + h * 5, 42, 47 + h * 5), "#dd993e")
            record(name, "speak", k, im, 36, 99, 94)


def pack():
    page = Image.new("RGBA", (1024, 2048))
    x = y = 1
    line = 0
    table = {}
    for (key, _), (m, a, b, height) in sources.items():
        name = key.split("/")[0]
        if x + m.width + 1 > page.width:
            y += line + 2
            line = 0
            x = 1
        page.paste(m, (x, y))
        table.setdefault(name, []).append([x, y, *m.size, a, b, height])
        x += m.width + 2
        line = max(m.height, line)
    assert y + line < page.height
    page.crop((0, 0, page.width, y + line + 1)).save(ART / "sitters.png", optimize=True)
    (ART / "sittings.json").write_text(json.dumps(table, separators=(",", ":")) + "\n")
    print(len(table), "speakers,", len(sources), "drawn cels")


if __name__ == "__main__":
    for key in ["roadkeeper", "miller", "widow"]:
        actors(key)
    residents()
    pack()

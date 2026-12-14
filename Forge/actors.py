"""Pose the miniature figures in their own pixel grid. This is an offline cut-paper rig:
hand-separated arms, elbow arcs, eyelids, faces, cloth, contact feet, spectral ribbons.
The game only swaps complete drawn cels, including the portraits in conversations.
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
atlas = Image.new("RGBA", (2048, 2048))
space = 4
frames = {}
sources = {}


def source(name):
    if name == "moth":
        x, y, w, h = json.loads((ART / "things.json").read_text())[name]
        m = Image.open(ART / "things.png").crop((x, y, x + w, y + h))
    else:
        m = Image.open(MASTERS / (name + ".png"))
    m = m.convert("RGBA")
    if name != "moth":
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


def pack():
    # Related frames share a shelf to preserve runs in the palette atlas.
    x = y = space
    shelf = 0
    for (key, i), (m, p, q, high) in sources.items():
        if x + m.width + space > atlas.width:
            y += shelf + space * 2
            x = space
            shelf = 0
        assert y + m.height + space <= atlas.height, (y, key, i)
        atlas.paste(m, (x, y))
        frames[key][i] = [x, y, m.width, m.height, p, q, high]
        x += m.width + space * 2
        shelf = max(shelf, m.height)
    sheet = atlas.crop((0, 0, 2048, ((y + shelf + space + 63) // 64) * 64))
    a = sheet.getchannel("A")
    sheet = sheet.convert("RGB").quantize(
        255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    )
    sheet.putpalette(sheet.getpalette() + [0, 0, 0])
    sheet.paste(255, mask=a.point(lambda p: 255 if p < 127 else 0))
    sheet.save(ART / "players.png", transparency=255, optimize=True)
    (ART / "players.json").write_text(json.dumps(frames, separators=(",", ":")))
    print(
        "Cels",
        len(sources),
        "used",
        y + shelf,
        "height. Bytes",
        (ART / "players.png").stat().st_size,
    )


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
    for clip, count in [("wait", 22), ("speak", 13)]:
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


def enemy(name):
    m = source(name)
    w, h = m.size
    my, mx = np.indices((h + 80, w + 88), dtype=float)
    x = mx - 44
    y = my - 40
    king = name == "lord"
    center = w * 0.5
    if king:
        outline = [(0, 38), (32, 52), (39, 64), (37, 78), (35, 89), (25, 105), (0, 109)]
        joints = [(29, 61), (92, 61)]
    else:
        outline = [(0, 32), (12, 33), (18, 46), (20, 55), (16, 67), (10, 79), (0, 79)]
        joints = [(16, 39), (w - 16, 39)]
    arms = []
    for j in range(2):
        piece, m = isolate(m, [[(w - 1 - x if j else x, y) for x, y in outline]], 2.7)
        arms.append(piece)
    if king:
        for j in range(2):
            poly = [(0, 74), (36, 73), (34, 90), (21, 102), (0, 108)]
            ImageDraw.Draw(m).polygon(
                [(w - 1 - x if j else x, y) for x, y in poly], (0, 0, 0, 0)
            )
    clips = [("wait", 7), ("advance", 9), ("summon", 5), ("release", 5), ("hurt", 2)]
    for clip, n in clips:
        for i in range(n):
            phase = TAU * i / n
            through = i / (n - 1)
            walk = clip == "advance"
            call = (
                through
                if clip == "summon"
                else 1.0 - through
                if clip == "release"
                else 0.0
            )
            lunge = [0.51, 1.0, 0.67, 0.37, 0.0][i] if clip == "release" else 0.0
            flick = sin(phase * 2.0) if walk else sin(phase)
            impact = 1.0 - 0.48 * through if clip == "hurt" else 0.0
            stride = sin(phase) if walk else 0.0
            breath = 1.49 * flick if clip in ["wait", "advance"] else 0.0
            head = curve(y, h * 0.36, h * 0.18)
            chest = curve(y, h * 0.91, h * 0.49)
            leg = curve(y, h * 0.6, h * 0.943)
            side = curve(x, center - 3, center + 3) * 2.0 - 1.0
            if king:
                mantle = (
                    curve(y, 101, 143)
                    * np.maximum(
                        curve(abs(x - center), 20, 31), curve(abs(x - center), 13, 5)
                    )
                    * curve(y, 173, 154)
                )
                cloth = np.sin(phase * 1.0 - 0.104 * y + x * 0.113)
                dx = (
                    chest * (stride * 2.47 + impact * 5.3)
                    + head * (cos(phase) * 1.3 + call * 1.76)
                    + leg * stride * side * 3.56
                    + mantle * (cloth * 5.1 + call * 8.16 * side)
                )
                dy = (
                    chest * (breath + call * 2.64 + 8.0 * lunge - 5.4 * impact)
                    + head * (call * 3.13 - 2.6 * lunge + 0.107 * (x - center) * impact)
                    + mantle * (4.0 * cloth - 11.0 * call)
                )
                if walk:
                    dy -= leg * np.maximum(side * cos(phase), 0.0) * 12.0
            else:
                smoke = curve(y, 69, 129)
                dx = (
                    smoke * (7.0 * np.sin(phase * 1.0 - y * 0.099) + call * 3.0)
                    + stride * 2.0
                    + head * impact * 4.8
                )
                dy = (
                    breath
                    + smoke * (6.0 * np.cos(phase - y * 0.097) + 13.0 * call)
                    + head * (call * 3.5 - 5.5 * impact)
                    + lunge * 5.0
                )
            body = sample(m, x - dx, y - dy)
            for j, (cx, cy) in enumerate(joints):
                hand = arms[j]
                s = 2 * j - 1
                bend = -s * (
                    call * (1.29 if king else 1.06)
                    - lunge * 0.85
                    - impact * 0.42
                    + (0.08 + 0.13 * stride * s) * sin(phase + s)
                )
                along = 1.0 + 0.09 * call - 0.23 * lunge
                a = x - cx - stride * 2.0 - impact * 3.0
                b = y - cy - breath - 2.52 * call - lunge * 6.4 + impact * 3.0
                px = cx + (a * cos(bend) + b * sin(bend)) / along
                py = cy - a * sin(bend) + b * cos(bend)
                body.alpha_composite(sample(hand, px, py))
            if call > 0.2:
                # Ash escaping the hands during the cue for a cast.
                d = ImageDraw.Draw(body)
                for j, (cx, cy) in enumerate(joints):
                    s = 2 * j - 1
                    rad = -s * call * 1.23
                    tx = (
                        cx
                        + 44
                        + int(
                            s * (25 if king else 12) * cos(rad)
                            - (30 if king else 18) * sin(rad)
                        )
                    )
                    ty = (
                        cy
                        + 40
                        + int(
                            s * (25 if king else 12) * sin(rad)
                            + (30 if king else 18) * cos(rad)
                        )
                    )
                    for a in range(9):
                        u = tx + round(sin(a * 1.53 + phase) * 9)
                        v = ty - 4 - (i * 5 + a * 3 + j * 8) % 26
                        d.line(
                            (u, v, u, v - round(3 * call)),
                            "#f48043" if a % 3 else "#ffdf8a",
                        )
            record(name, clip, i, body, 44 + center, h + 40, h)


def wings():
    m = source("moth")
    w, h = m.size
    my, mx = np.indices((104, 110), dtype=float)
    x = mx - 19
    y = my - 30
    for i in range(10):
        t = i * TAU / 10
        r = abs(x - 35.0)
        wgt = curve(r, 3, 32)
        u = 35.0 + (x - 35.0) / (0.93 + 0.14 * cos(t))
        v = 23.0 + (y - 23.0 + wgt * 22.0 * sin(t) + 4.0 * wgt) / (
            1.0 - 0.26 * wgt * (1.0 - cos(t))
        )
        body = sample(m, u, v)
        record("moth", "flap", i, body, 54, 30 + h, h)


def ascend(name):
    # A high-contrast paint edge travels up the figure, leaving a wake of embers.
    m, px, py, height = sources[name + ("/flap" if name == "moth" else "/hurt"), 0]
    w, h = m.size
    noise = np.random.default_rng(162)
    y, x = np.indices((h, w))
    grains = noise.random((h // 3 + 1, w // 3 + 1))[y // 3, x // 3]
    alpha = np.array(m)[:, :, 3] > 0.5
    phase = (
        (1.0 - y / h) * 0.76
        + grains * 0.16
        + 0.12 * noise.random((h, w))
        + 0.04 * np.sin(0.23 * x)
    )
    for i in range(8):
        t = (i + 1) / 9.0
        a = np.array(m)
        a[(phase < t + 0.115) & alpha] = [154, 48, 46, 255]
        a[(phase < t + 0.061) & alpha] = [248, 132, 42, 255]
        a[(phase < t + 0.027) & alpha] = [255, 237, 169, 255]
        a[:, :, 3][phase < t] = 0
        layer = Image.new("RGBA", (w + 40, h + 46))
        layer.paste(Image.fromarray(a), (20, 46))
        d = ImageDraw.Draw(layer)
        for yy, xx in zip(
            *np.nonzero(
                alpha & (phase < t) & (phase > t - 0.47) & ((x * 13 + y * 17) % 57 == 0)
            )
        ):
            drift = t - phase[yy, xx]
            u = int(20 + xx + 21 * drift * sin(yy + 0.054 * xx + i * 0.21))
            v = int(46 + yy - 76 * drift)
            d.line(
                (u, v, u, v + 1 if drift < 0.3 else v),
                "#ffdf9f" if drift < 0.18 else "#f57838",
            )
        record(name, "fade", i, layer, px + 20, py + 46, height)


if __name__ == "__main__":
    for key in ["roadkeeper", "miller", "widow"]:
        actors(key)
    for key in ["lord", "revenant"]:
        enemy(key)
    wings()
    for key in ["lord", "revenant", "moth"]:
        ascend(key)
    pack()

"""Printed chart and ink insignia used by the journal, menu and hotbar."""

import numpy as np
import random
from math import cos, pi, sin
from PIL import Image, ImageDraw, ImageOps
from paint import pal
from mesh import B, D, H, R, U, art, pick, rng, road_image, ss


def chart():
    # Coordinates cover exactly the playable world and the outer ridge.
    R0 = B * 2
    road = np.asarray(road_image(3))
    road = Image.fromarray(road).resize((R0, R0), Image.Resampling.LANCZOS)
    a = lambda f: np.asarray(
        Image.fromarray(np.array(f, dtype="f")).resize(
            (R0, R0), Image.Resampling.BICUBIC
        )
    )
    ht = a(H)
    dirt = a(rng.normal(size=(27, 27)))
    coast = a(D)
    a1, b = np.gradient(ht)
    light = a1 * 0.19 + b * 0.23
    land = ss(0.12, 0.69, coast)
    iz, ix = np.indices(land.shape)
    edge = ss(165, 217, np.maximum(abs(iz - B), abs(ix - B)))
    east = ss(B + 34, B + 91, ix) + ss(100, 37, iz) * 0.36
    noise = rng.random((R0, R0))
    grain = light + noise * 0.44 + (0.18 * dirt) - 0.6 * edge
    base0 = np.stack(
        [183 + grain * 36 + east * 9, 151 + grain * 37, 97 + grain * 30 - east * 5],
        axis=2,
    )
    base0 -= np.expand_dims(ss(8, 26, ht) * 39, 2)
    water = np.stack(
        [47 + grain * 16, 86 + grain * 21, 89 + grain * 19], 2
    ) + np.expand_dims(26 * ss(-7, 0, coast), 2)
    rgb = np.where((coast < 0.36)[:, :, None], water, base0)
    im = Image.fromarray(np.clip(rgb, 0, 255).astype("uint8"))
    p = pal("312025 51302a 694433 95633d b58e56 edcf88 ffe2a6")
    d = ImageDraw.Draw(im)
    for n in range(2460):
        x = R(0, (B * 2 - 1))
        y = R(0, (B * 2 - 1))
        co = coast[y, x]
        if co < 0:
            d.line(
                (x, y, min((B * 2 - 1), x + R(2, 6)), y),
                "#577476" if y % 2 else "#375957",
            )
            continue
        if ht[y, x] > 8 and R(0, 2) == 0 and (edge[y, x] > 0.1 or y < 95 or x > 201):
            h = R(4, 9)
            w = R(3, 8)
            d.polygon([(x - w, y), (x, y - h), (x + w, y + 1)], p[3])
            d.polygon([(x - w, y), (x, y - h), (x - 1, y)], p[4])
            d.line([(x - w, y), (x, y - h), (x + w, y)], p[2])
            d.line((x - w + 1, y, x - 1, y - h + 3), p[5])
        elif (
            cos(x * 0.157) * sin(y * 0.163) + cos(y * 0.26 + x * 0.21) > 0.3
            and coast[y, x] > 1
        ):
            d.polygon([(x - 2, y), (x, y - R(2, 4)), (x + 2, y)], "#5b5a3c")
            d.point((x, y + 1), p[1])
    for n in range(4):
        a = R(4, 7)
        for y in range(0, (B * 2), 24):
            d.point((a, y), p[2])
            d.point(((B * 2 - 1) - a, y), p[2])
            d.point((y, a), p[2])
            d.point((y, (B * 2 - 1) - a), p[2])
    im.paste(p[0], (0, 0, (B * 2), (B * 2)), road.point(lambda t: min(209, t * 2)))
    im.paste(p[6], (0, 0, (B * 2), (B * 2)), road.point(lambda t: max(0, t * 2 - 303)))
    d = ImageDraw.Draw(im)
    for x, z in [(3, 17), (-34, 16), (72, 18), (166, 17)]:
        d.rectangle((x + B - 2, z + B - 6, x + B + 2, z + B + 6), p[4], p[1])
        for yy in range(z + B - 4, z + B + 6, 3):
            d.line((x + B - 2, yy, x + B + 2, yy), p[2])

    def stamp(x, y, w, h, k):
        d.rectangle((x - w, y - h, x + w, y), p[2], p[1])
        d.line((x - w + 1, y - h, x - w + 1, y), p[4])
        d.polygon([(x - w - 1, y - h), (x, y - h - w * 1.82), (x + w + 1, y - h)], p[0])
        d.line((x, y - h + 2, x, y - 1), p[5])

    for x, y in [
        (0, 70),
        (-69, -78),
        (75, 59),
        (88, -24),
        (23, -85),
        (-64, 83),
        (100, -92),
        (-157, 82),
        (-117, -120),
        (-23, -162),
        (157, -52),
        (8, 158),
        (-94, 163),
        (139, -156),
        (150, 152),
    ]:
        u = x + B
        v = y + B
        d.ellipse((u - 7, v - 4, u + 8, v + 4), p[3], p[2])
        if x != 100:
            for s in [-1, 1]:
                stamp(u + s * 5, v, 2, 5, 0)
        stamp(u, v, 3, 9 if x == 23 else 5, 0)
    # A compass engraved on an unwalkable corner of the map
    u = 19
    v = 21
    for r in [9, 11]:
        d.ellipse((u - r, v - r, u + r, v + r), outline=p[1])
    for j in range(8):
        t = j * pi / 4
        r = 15 if j % 2 == 0 else 8
        t2 = t + pi / 2
        a0 = (round(u + sin(t) * r), round(v + cos(t) * r))
        d.polygon(
            [a0, (round(u + sin(t2) * 2.5), round(v + cos(t2) * 2.5)), (u, v)], p[1]
        )
        d.polygon(
            [a0, (round(u - sin(t2) * 2.5), round(v - cos(t2) * 2.5)), (u, v)], p[5]
        )
    d.ellipse((u - 2, v - 2, u + 2, v + 2), p[1])
    for b in [1, 3]:
        d.rectangle((b, b, (B * 2 - 1) - b, (B * 2 - 1) - b), outline=p[1])
    im.convert("RGB").quantize(43, dither=Image.Dither.NONE).save(
        art / "chart.png", optimize=True
    )


def regalia():
    m = Image.new("RGBA", (94, 88))
    d = ImageDraw.Draw(m)
    p = pal("39202c 653432 965736 c28538 e8af57 f5d987 fff3bd")

    def ring(r, c, w=1, a=0, b=360):
        d.arc((47 - r, 45 - r, 47 + r, 45 + r), a, b, c, w)

    for j in range(24):
        t = j * pi / 12
        n = 36 if j % 2 else 40
        d.line(
            (47 + 26 * sin(t), 45 + 26 * cos(t), 47 + n * sin(t), 45 + n * cos(t)),
            p[2 + (j % 3)],
        )
        if j % 2 == 0:
            d.ellipse(
                (46 + n * sin(t), 44 + n * cos(t), 48 + n * sin(t), 46 + n * cos(t)),
                p[4],
            )
    for r, k in [(32, 1), (30, 3), (27, 5), (25, 3), (23, 2), (22, 1)]:
        ring(r, p[k])
    ring(27, p[-1], 2, 192, 308)
    ring(30, p[-1], 1, 7, 81)
    ring(22, p[4], 2, 30, 127)
    for i in [-1, 1]:
        for j in [1, 2, 3, 4]:
            u = 47 + i * (11 + j * 7)
            v = 57 + 2 * j
            d.line(
                [(47, 83), (u, v), (u - 3 * i, v - 4), (u - 4 * i, v - 17)], p[j + 1]
            )
            d.polygon([(u, v + 1), (u + 5 * i, v - 9), (u + 2 * i, v)], p[j])
        for dx, dy in [(2, 3), (-1, 5)]:
            d.line([(47, 4), (47 + 20 * i, 32), (47 + 17 * i, 51), (47, 78)], p[2 + dx])
    d.polygon(
        [(47, 0), (53, 32), (68, 41), (53, 44), (47, 84), (41, 44), (26, 41), (41, 32)],
        p[1],
        p[5],
    )
    d.polygon([(47, 2), (51, 34), (65, 40), (47, 40)], p[6])
    d.polygon([(47, 79), (43, 42), (31, 40), (47, 39)], p[4])
    d.polygon([(47, 22), (53, 39), (47, 57), (41, 39)], "#1a3c49", p[5])
    d.polygon([(47, 27), (50, 39), (47, 52), (44, 39)], "#43bfae")
    d.polygon([(47, 27), (47, 39), (44, 39)], "#cfffe8")
    d.point((49, 39), "#ffeb94")
    m.save(art / "sigil.png")
    # Lift a second gauntlet with an amber light instead of a crystal.
    s = Image.open(art / "staff.png").convert("RGBA")
    l = Image.open(art / "lantern.png")
    m = Image.new("RGBA", (84, 162))
    d = ImageDraw.Draw(m)
    d.line((25, 54, 26, 89), p[0], 8)
    d.line((24, 53, 23, 89), p[3], 4)
    d.line((23, 53, 22, 89), p[5])
    d.rectangle((17, 53, 31, 64), p[1], p[0])
    d.line((18, 61, 31, 61), p[4], 2)
    d.rectangle((18, 67, 29, 72), p[2], p[0])
    d.line((19, 69, 28, 69), p[4], 2)
    m.alpha_composite(l, (4, 0))
    m.alpha_composite(s.crop((0, 105, 79, 195)), (0, 74))
    m = ImageOps.mirror(m)
    m.save(art / "handlamp.png")


def skyfire():
    # Keep the eclipse plate independent of future resizing of the world.
    # Its original stream started after the 193² terrain, 748 samples of
    # paper grain and the 288² map. Chart ink now uses a much larger field.
    rng = np.random.Generator(np.random.PCG64(2025).advance(193**2 + 748 + 288**2))
    W, H = 864, 288
    yy, xx = np.indices((H, W), dtype=float)

    def noise(n, s):
        z = rng.normal(size=(s, n))
        return np.array(
            Image.fromarray(z.astype("f")).resize((W, H), Image.Resampling.BICUBIC)
        )

    f = (
        noise(11, 9) * 0.54
        + noise(31, 21) * 0.32
        + noise(79, 49) * 0.19
        + noise(202, 168) * 0.098
        + noise(399, 282) * 0.044
    )
    f += 1.26 - yy / H * 1.62 + 0.27 * np.sin(xx * 0.021 + yy * 0.021)
    f = f[
        (np.arange(H)[:, None]),
        np.mod(
            (
                xx
                + 51 * np.sin(yy * 0.038 + xx * 0.008)
                + 24 * np.cos(yy * 0.078 + xx * 0.014)
            ).astype(int),
            W,
        ),
    ]
    p = np.array(
        pal(
            "ffbd70 ff8b48 fa5d32 ea4329 bd242b 942332 701f2e 581d35 4f1c32 411b31 30192e 291a33 261b34 20192e 211934 191626"
        )
    )
    ids = np.clip(np.rint(f * 5.7 + 6).astype(int), 0, len(p) - 1)
    img = Image.fromarray(np.uint8(p[ids]))
    img.save(art / "storm.png")


# The sleeve continues beyond the old crop, so the arm also reaches the edge when blocking.
def guard():
    a = Image.open(art / "staff.png")
    m = Image.new("RGBA", (236, 322))
    d = ImageDraw.Draw(m)
    off = 35
    random.seed(11)
    p = pal(
        "100d1b 181125 211831 31223d 3a2d49 473756 514568 6d5364 8d5934 c1873d e7aa62"
    )
    for y in range(164, 322):
        w = y - 191
        x1 = round(43 + w * 0.52)
        x2 = round(93 + w * 0.78)
        r = x2 - x1
        if y < 178:
            x2 = min(x2, 78)
        for x in range(x1, x2):
            u = x - x1
            t = u / r
            k = round(
                (1 + 3.3 * sin(pi * t * 0.82))
                * (0.78 + 0.18 * sin(t * 29 + 0.25 * cos(y * 0.074)))
                + U(-0.66, 0.66)
            )
            if x >= x2 - 2 or x == x1:
                k = 0
            if x >= x2 - 6:
                k = max(0, k - 2)
            if abs(x - 73 - w * 0.73) < 3:
                k = pick([8, 9, 4]) if (y % 10 in [1, 2, 3, 6, 7]) else 1
            if 2 < abs(x - 73 - w * 0.73) < 4 and y % 11 < 6:
                k = pick([8, 9, 10])
            if y > 183 or x > 75:
                d.point((x + off, y), p[min(10, max(0, k))])
    for i in range(26):
        y = R(182, 313)
        x = R(45, 79) + round((y - 191) * 0.57)
        d.line((x + off, y, x + off + 3, y + 4), pick(p[:4]))
    for j in range(193, 321):
        x = round(5.3 - (j - 193) * 0.221)
        d.line((off + x - 5, j, off + x + 5, j), "#150d14")
        d.line((off + x - 3, j, off + x + 2, j), "#30191d")
        d.line((off + x, j, off + x + 1, j), "#412219")
        d.point((off + x + 4, j), "#543021")
    m.alpha_composite(a, (off, 0))
    m.save(art / "sleeve.png")
    # Amber grip behind the fist
    hand = Image.open(art / "handlamp.png")
    base = Image.new("RGBA", hand.size)
    d = ImageDraw.Draw(base)
    d.rectangle((53, 54, 64, 111), "#281419")
    d.rectangle((54, 58, 60, 111), "#572626")
    d.line((55, 64, 56, 96), "#cb8448")
    base.alpha_composite(hand)
    base.save(art / "handlamp.png")


def grasp():
    """Gloved forearm passing across the frame to lift a latch or take a draught."""
    a = ImageOps.mirror(Image.open(art / "sleeve.png").convert("RGBA")).crop(
        (74, 73, 236, 322)
    )
    d = ImageDraw.Draw(a)
    clear = (0, 0, 0, 0)
    d.polygon(
        [
            (0, 0),
            (162, 0),
            (162, 31),
            (106, 32),
            (108, 37),
            (102, 35),
            (98, 36),
            (85, 41),
            (0, 41),
        ],
        clear,
    )
    d.polygon(
        [(107, 72), (112, 70), (162, 70), (162, 249), (87, 249), (91, 88), (105, 78)],
        clear,
    )
    d.line([(94, 38), (99, 36), (104, 36), (109, 39)], "#291319", 2)
    d.line([(99, 37), (103, 37), (108, 40)], "#aa5427")
    d.line([(105, 72), (111, 70), (117, 69)], "#1f1017", 2)
    a.save(art / "grasp.png")
    # Amethyst glass, pale cork, the last glint of light through the red tincture.
    vial = Image.new("RGBA", a.size)
    d = ImageDraw.Draw(vial)
    edge = "#190f22"
    d.rounded_rectangle((94, 8, 111, 36), 3, "#785662", edge, 2)
    d.rectangle((92, 6, 112, 11), "#c48248", edge, 2)
    d.line((95, 8, 107, 8), "#ffd082")
    d.rectangle((94, 13, 111, 19), "#8b4534", edge)
    d.line((96, 15, 109, 15), "#eda859", 2)
    d.rounded_rectangle((79, 21, 128, 69), 19, "#352337", edge, 3)
    d.ellipse((83, 25, 123, 63), "#755175")
    d.pieslice((83, 18, 125, 60), -3, 187, "#ae233e")
    d.ellipse((83, 35, 125, 43), "#f36b5f")
    d.arc((84, 23, 123, 64), 182, 266, "#dfa1a3", 2)
    d.ellipse((89, 29, 96, 33), "#ffeed7")
    d.ellipse((86, 34, 88, 37), "#ffb999")
    d.arc((88, 22, 127, 63), 291, 360, "#c3795d", 2)
    d.line((99, 20, 104, 20), "#c89692")
    vial.alpha_composite(a)
    vial.save(art / "draught.png")


def adaptive_icon():
    # Android crops adaptive icons to several different masks. Leave an 84 px gutter.
    cache = art.parent / "icons"
    cache.mkdir(exist_ok=True)
    a = Image.open(art / "icon.png").convert("RGBA")
    fg = Image.new("RGBA", (432, 432))
    a = a.crop((6, 6, 122, 122))
    alpha = np.array(a)
    alpha[:, :, 3] = np.where((alpha[:, :, 0] > 78) & (alpha[:, :, 3] > 0), 255, 0)
    fg.alpha_composite(
        Image.fromarray(alpha).resize((244, 244), Image.Resampling.NEAREST), (94, 94)
    )
    fg.save(cache / "foreground.png")
    bg = Image.new("RGBA", fg.size, "#191323")
    bg.save(cache / "background.png")
    mono = Image.new("RGBA", fg.size, "white")
    mono.putalpha(fg.getchannel("A"))
    mono.save(cache / "monochrome.png")
    Image.open(art / "icon.png").resize((192, 192), Image.Resampling.NEAREST).save(
        cache / "legacy.png"
    )


if __name__ == "__main__":
    chart()
    regalia()
    skyfire()
    guard()
    grasp()
    adaptive_icon()

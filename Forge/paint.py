"""Ashbell. Rebuild pixel tiles and cutouts using only local sources."""

import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageOps
from pathlib import Path
import math, random, json, colorsys
from scipy.ndimage import gaussian_filter

root = Path(__file__).resolve().parent
art = root.parent / "Ashbell/art"
mr = root / "masters"
PI = math.pi
sin = math.sin
cos = math.cos
random.seed(201)
rng = np.random.default_rng(2383)
R = random.randint
U = random.uniform
pick = random.choice


def col(h):
    return ImageColor.getrgb("#" + h.strip("#")) if isinstance(h, str) else h


def pal(s):
    return [col(x) for x in s.split()]


def tint(h, s):
    return tuple(max(0, min(255, round(c * s))) for c in col(h)[:3])


def mix(a, b, r):
    return tuple(round(x + (y - x) * r) for x, y in zip(col(a), col(b)))


def blank(w=64, h=64, color=(0, 0, 0, 0)):
    m = Image.new("RGBA", (w, h), col(color))
    return m, ImageDraw.Draw(m)


def tile(n, x):
    tiles.paste(x, (n % 8 * 64, n // 8 * 64))


tiles, _ = blank(512, 512)


def ramp(s, contrast=0.85, sigma=2, seed=False):
    a = np.array(pal(s))
    v = rng.normal(size=(64, 64))
    b = gaussian_filter(v, sigma, mode="wrap")
    c = gaussian_filter(v, 6, mode="wrap")
    x = (b / b.std() + 0.85 * v + 0.62 * c / c.std()) / 1.42
    k = np.clip(np.floor((x * 0.205 * contrast + 0.52) * len(a)).astype(int), 0, len(a) - 1)
    return Image.fromarray(a[k].astype("uint8")).convert("RGBA")


def leaves(im, p, number=280):
    d = ImageDraw.Draw(im)
    for _ in range(number):
        a = pick(p)
        u = R(0, 63)
        v = R(0, 63)
        r = R(-3, 3)
        d.line((u, v, u + r, v - R(0, 2)), a)
        if R(0, 5) == 0:
            d.point((u + 1, v), tint(a, 1.28))


def grass(pid, ps, n):
    p = pal(ps)
    im = ramp(ps, 0.79, 1.95)
    leaves(im, p, n)
    d = ImageDraw.Draw(im)
    for _ in range(36):
        x, y = R(0, 63), R(0, 63)
        d.line((x, y, x + 1, y), p[1])
        d.point((x, y - 1), p[-2])
    tile(pid, im)


def stone(k, ps, pattern=1, rows=6, ncols=3, weather=1):
    p = pal(ps)
    m, d = blank(64, 64, p[0])
    r = 0
    for row in range(rows):
        top = round(row * 64 / rows)
        bottom = round((row + 1) * 64 / rows) - 1
        w = 64 / ncols
        sx = R(-7, 1) if pattern else (row % 2) * -w / 2
        xs = [int(round((i * w + sx) + (R(-3, 3) if pattern else 0))) for i in range(ncols)]
        xs.append(xs[0] + 64)
        for i in range(ncols):
            x0, x1 = xs[i], xs[i + 1] - 1
            offset = R(0, 1)
            v = pick([2, 3, 3, 4, 4, 5])
            base = p[v]
            s = R(1, 3 if pattern else 2)
            e = R(1, 2)
            px0 = top + 1
            px1 = bottom
            for dx in [-64, 0, 64]:
                a = x0 + dx + 1
                b = x1 + dx
                c = px0 + offset * pattern
                f = px1
                d.polygon(
                    [
                        (a + s, c),
                        (b - e, c),
                        (b, c + e),
                        (b, f - 1),
                        (b - 1, f),
                        (a + s, f),
                        (a, f - s),
                        (a, c + s),
                    ],
                    base,
                )
                d.line([(a, c + s), (a + s, c), (b - e, c)], p[min(v + 1, 6)])
                d.line((a + 1, c + 1, a + max(s, round((b - a) * 0.5)), c + 1), p[min(6, v + 1)])
                d.line([(a + s, f), (b - 1, f), (b, f - 1), (b, c + e)], p[max(1, v - 2)])
                for _ in range(round((x1 - x0) * (f - c) * 0.11)):
                    if b <= a + 3 or f <= c + 2:
                        continue
                    x = R(a + 1, b - 2)
                    y = R(c + 1, f - 1)
                    d.line(
                        [x, y, min(x + R(0, 3), b - 1), y],
                        pick([tint(base, 0.89), tint(base, 1.12), p[max(v - 1, 1)]]),
                    )
                if b - a > 8 and R(0, 6) < weather:
                    z = R(a + 3, b - 3)
                    d.line([(z, c), (z - 2, c + 2), (z, c + 3), (z - 1, c + 4)], p[1])
    tile(k, m)


def planks(k, s, n=6, turn=False):
    p = pal(s)
    m, d = blank(color=p[0])
    for i in range(n):
        a = round(i * 64 / n)
        b = round((i + 1) * 64 / n) - 1
        v = pick([2, 2, 3])
        d.rectangle((a + 1, 0, b, 63), p[v])
        d.line((a + 1, 0, a + 1, 63), p[v + 1])
        d.line((b, 0, b, 63), p[1])
        for _ in range(20):
            x = R(a + 2, b - 1)
            y = R(-7, 62)
            d.line(
                (x, y, x + pick([-1, 0, 0, 1]), y + R(2, 14)), pick([p[v - 1], tint(p[v], 0.85), tint(p[v], 1.21)])
            )
        x = (a + b) // 2
        y = R(9, 56)
        d.ellipse((x - 1, y - 3, x + 2, y + 3), outline=p[1])
        d.line((x, y - 2, x, y), p[0])
    tile(k, m.transpose(Image.Transpose.ROTATE_90) if turn else m)


def roof(k, s):
    p = pal(s)
    m, d = blank(color=p[0])
    for j in range(-2, 9):
        for i in range(-1, 9):
            x = i * 8 - (j % 2) * 4
            y = j * 8
            v = pick([1, 2, 2, 3])
            d.polygon(
                [(x, y), (x + 7, y), (x + 7, y + 7), (x + 4, y + 10), (x + 2, y + 10), (x, y + 8)], p[v], p[0]
            )
            d.line([(x + 1, y + 2), (x + 1, y + 7), (x + 3, y + 9)], p[v + 1])
            d.line((x + 2, y + 2, x + 6, y + 2), p[1])
            d.point((x + 2, y + 7), p[4])
            d.line((x + 5, y + 3, x + 5, y + R(5, 7)), tint(p[v], 1.13))
    tile(k, m)


def glass(k, shape, colors, lit=True):
    p = pal(colors)
    m, d = blank()
    mask, _ = blank()
    wall = pal("181427 322933 655256 a98762 ffd98b")
    j = 0

    def window(q=0):
        if shape == 0:
            return [
                (7 + q, 63 - q),
                (7 + q, 26),
                (9 + q, 21),
                (17 + q, 13),
                (31, 1 + q),
                (46 - q, 13),
                (54 - q, 21),
                (56 - q, 26),
                (56 - q, 63 - q),
            ]
        if shape == 1:
            return [(5 + q, 4 + q), (58 - q, 4 + q), (58 - q, 60 - q), (5 + q, 60 - q)]
        return [
            (round(32 + (31 - q) * sin(i * PI / 32)), round(32 + (31 - q) * cos(i * PI / 32))) for i in range(65)
        ]

    for q in range(6):
        d.polygon(window(q), wall[[0, 2, 1, 3, 1, 0][q]])
    v, a = blank(color=p[0])
    a = ImageDraw.Draw(v)
    for i in range(36):
        a.rectangle((i, 0, i + 28, 64), pick(p))
    for x in range(64):
        for y in range(64):
            u = x - 32
            w = y - 32
            r = math.hypot(u, w)
            theta = math.atan2(w, u)
            val = 32
            if shape == 2:
                z = int(r / 4 + (theta + 0.22) * 8 / PI)
                co = p[z % len(p)]
                c = cos(theta * 12)
                if (
                    int(r) % 8 < 2
                    or abs(sin(12 * theta)) < 0.075
                    or abs(r - 16 - 4 * c) < 1
                    or abs(r - 10 - 4 * c) < 1
                ):
                    co = wall[0]
                if r < 5:
                    co = wall[4] if r < 3 else wall[2]
            else:
                a1 = abs((u + w) % 10)
                a2 = abs((u - w) % 10)
                co = p[(x * 4 // 39 + y // 9) % len(p)]
                if a1 < 1 or a2 < 1:
                    co = mix(p[0], wall[0], 0.66)
                if abs(x - 31) < 1.5 or shape == 0 and (abs(x - 21) < 1 or abs(x - 42) < 1):
                    co = wall[0]
                if abs(y - 37) < 2 or (shape == 0 and abs(y - 22 - abs(u) * 0.57) < 1):
                    co = wall[0]
            v.putpixel((x, y), co)
    mask = Image.new("L", (64, 64))
    ImageDraw.Draw(mask).polygon(window(6), 255)
    m.paste(v, (0, 0), mask)
    tile(k, m)


def herald(k, bg):
    m, d = blank()
    gold = pal("75422d f2ac4f fbe49c")
    p = pal(bg)
    for x in range(1, 63):
        d.line(
            (x, 0, x, 52 + round(10 - abs(x - 32) / 3)), p[int(1.8 + 1.29 * sin(x * 0.34) + 0.42 * sin(x * 0.73))]
        )
    for x in (4, 8, 55, 59):
        d.line((x, 2, x, 50), gold[0 if x in (4, 59) else 1], 2)
    d.line([(5, 49), (31, 58), (59, 49)], gold[1], 2)
    d.line((1, 2, 63, 2), gold[1], 2)
    d.ellipse((16, 15, 46, 44), outline=gold[0], width=2)
    for i in range(12):
        t = i * PI / 6
        d.line(
            (round(31 + 13 * sin(t)), round(29 + 13 * cos(t)), round(31 + 20 * sin(t)), round(29 + 20 * cos(t))),
            gold[1],
        )
    d.polygon([(31, 6), (36, 24), (48, 29), (36, 33), (31, 51), (27, 33), (14, 29), (27, 24)], gold[1])
    d.polygon([(31, 16), (35, 29), (31, 42), (27, 29)], gold[2])
    d.line((31, 22, 31, 35), p[1], 2)
    tile(k, m)


def door(k):
    p = pal("1d1623 43272b 64322a 814932 b6743b efbd6d")
    m = tiles.crop((320, 0, 384, 64))
    d = ImageDraw.Draw(m)
    for i in range(5):
        d.line((i, 0, i, 64), p[i % 3])
        d.line((63 - i, 0, 63 - i, 64), p[i % 3])
        d.line((0, i, 63, i), p[4 - i])
    d.line((31, 0, 31, 64), p[0], 2)
    for y in (12, 50):
        for x, s in [(4, 1), (58, -1)]:
            d.line((x, y, x + 18 * s, y), p[0], 4)
            d.line((x, y - 2, x + 18 * s, y - 2), p[4])
            d.ellipse((x + 18 * s - 3, y - 3, x + 18 * s + 3, y + 3), p[0])
            for u in [3, 11, 18]:
                d.ellipse((x + u * s - 1, y - 1, x + u * s + 1, y + 1), p[4])
                d.point((x + u * s, y), p[5])
    for x in (24, 39):
        d.ellipse((x - 4, 25, x + 4, 34), p[0], p[4])
        d.ellipse((x - 3, 29, x + 3, 35), outline=p[-1], width=2)
    tile(k, m)


def main():
    grass(0, "34482c 475c31 546933 65793b 788844 90a04e b8b257", 260)
    stone(1, "514337 775b43 936e52 b38a61 c09e71 cba87a e8cb99", 1, 7, 5, 0)
    stone(2, "272333 423843 51464a 62565a 736566 84736d a1927c", 1, 6, 4)
    stone(3, "151525 242234 343042 3d3a49 4e4958 574f5d 786c72", 0, 6, 3)
    im = ramp("995f43 b97e53 dcac78 e4bb85 eccd9a", 0.72)
    leaves(im, pal("a87855 dbad75 b88a5b ecd396"), 78)
    tile(4, im)
    wood = "190e1b 351e25 4d2824 63362a 8d5033 b96c43"
    planks(5, wood)
    planks(6, wood, 6, True)
    roof(7, "4c1d29 802b28 a03c2b c85831 f5944f")
    roof(8, "151021 282036 38334b 484661 72708a")
    grass(9, "622f29 88402a 9e502d ae6a32 b67e3b c5853c e5aa53", 340)
    grass(10, "292637 393643 46404d 554c51 5f5553 705e5c 816b5d", 154)
    im = ramp("231e2c 34323c 3e3b49 59535a 6c6362 82746b 928574", 1.03, 2.3)
    im = im.resize((64, 40), Image.Resampling.NEAREST).resize((64, 64), Image.Resampling.NEAREST)
    leaves(im, pal("302938 494554 615859"), 80)
    tile(11, im)
    grass(12, "1a3325 2e4936 365733 41613c 4d7045 609147 86a24b", 254)
    stone(13, "22202d 403844 61505a 745d60 876f67 938069 b29a7a", 0, 4, 3, 3)
    stone(14, "292637 564853 7e7276 908284 aa9c91 b9a392 ccc2a5", 0, 5, 3)
    tile(15, ramp("ac5d2d ce8237 dc9c47 efbe66 f7d481", 1.0, 1.5))
    glass(16, 0, "6a293a cc5632 ff973f ffd66e ffefd0")
    glass(17, 1, "b3482d e67e31 ffbe44 ffe89c")
    glass(18, 2, "40265c 1f6882 3dd9b0 e9b55c c94a42 ffb253")
    glass(19, 0, "2a2344 236699 448cae 7bc5d4 cba2c7 f6d6ac")
    herald(20, "370f23 68122b 8e202a b53733")
    herald(21, "0f1e35 193045 1c4a52 2d6c65")
    door(22)
    tile(23, ramp("201a2b 242033 2e2b3a 363143", 0.9))
    planks(24, "26181d 46312d 6d4a37 8b5a3c bb8050 d89c59", 7)
    planks(25, "26181d 46312d 6d4a37 8b5a3c bb8050 d89c59", 7, True)
    tile(26, ramp("261e2c 39232c 492c2d 593234 6b4138"))
    tile(27, ramp("5d2427 722a25 8f2924 db3430 f09649"))
    im = ramp("154249 276061 427979 629588")
    leaves(im, pal("539898 84aaa1 335d76"), 85)
    tile(28, im)
    stone(29, "141829 262137 322d43 454059 584f60 67566a 887780", 1, 4, 3, 3)
    stone(30, "1a242d 253640 32414c 415457 526460 6c7a69 828c72", 1, 5, 3, 3)
    im, d = blank(color="291d26")
    d.rectangle((2, 2, 61, 61), fill="#702330", outline="#bc7e44", width=2)
    d.polygon([(32, 4), (58, 32), (32, 60), (5, 32)], "#913638", "#d29045", 3)
    d.line((32, 11, 32, 52), "#c28a4e", 3)
    d.line((11, 32, 51, 32), "#c28a4e", 3)
    tile(31, im)
    for k in [32, 33, 34, 35]:
        im, d = blank(color=["ffbd53", "ff793c", "93eaeb", "811f36"][k - 32])
        tile(k, im)
    im, d = blank()
    for x in range(0, 64, 8):
        d.line((x, 0, x, 64), "#130e1b", 4)
        d.line((x, 0, x, 64), "#664344")
    for y in [7, 46]:
        d.line((0, y, 64, y), "#201421", 5)
        d.line((0, y - 2, 64, y - 2), "#8b5841")
    tile(36, im)
    im, d = blank()
    p = pal("1e3027 325137 476837 628133 90a447")
    for x in range(0, 64, 5):
        y0 = R(5, 59)
        d.line((x, 0, x + 2, y0), p[1])
        for y in range(0, y0, 2):
            q = R(-3, 3) + x
            d.polygon([(q - 2, y), (q + 3, y), (q, y + 4)], pick(p[:-1]))
            d.line((q - 1, y, q + 1, y), pick(p[1:]))
    tile(37, im)
    tile(38, im.transpose(Image.Transpose.ROTATE_180))
    im = ramp("2b1827 571f29 6a2430 842536 912d31")
    d = ImageDraw.Draw(im)
    for x in (1, 6, 57, 62):
        d.line((x, 0, x, 64), "#ce8040")
    for x in (3, 60):
        for y in range(0, 65, 8):
            d.polygon([(x, y), (x - 2, y + 3), (x, y + 6), (x + 2, y + 3)], "#f7c278")
    for y in (16, 48):
        d.polygon([(32, y - 15), (43, y), (32, y + 14), (20, y)], "#a04030", "#ca7840")
        d.polygon([(32, y - 9), (37, y), (32, y + 9), (26, y)], "#df9a4f")
    tile(39, im)
    # Generate a second paving motif for the old valley road.
    import cobble

    cobble.tile = tile
    cobble.pave(1, "514035 846146 9c7651 b98c5d d0a36d e0bd82 f0d8a4")
    import pigment
    pigment.decorate(tile,tiles)
    from quay import textiles
    textiles(tile)
    pigment.stipple()
    pigment.colors()
    tiles.save(art / "tiles.png")


if __name__ == "__main__":
    main()

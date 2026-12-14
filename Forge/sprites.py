"""Illuminated journal miniatures. No in-world figure uses this plate."""

import json
import math
from paint import blank, art, pal, U, R

sheet, _ = blank(4 * 80, 3 * 80)
meta = {}


def store(name, m):
    if m.getbbox():
        m = m.crop(m.getbbox())
    assert m.width <= 78 and m.height <= 78, (name, m.size)
    i = len(meta)
    x = (i % 4) * 80 + 1
    y = (i // 4) * 80 + 1
    assert y + m.height <= sheet.height
    sheet.paste(m, (x, y))
    meta[name] = [x, y, m.width, m.height]
    return m


bronze = pal("1e1220 47212a 773d29 b3652e dc8b37 f5b847 ffd77d fff0a7")
rock = pal("141421 242633 303444 464654 5c5b5e 787166 98917c b8ae93")


def block(d, x, y, r, b, p, v=3):
    d.rectangle((x, y, r, b), p[v], p[0])
    d.line((x + 1, b - 1, r - 1, b - 1), p[1])
    d.line((x + 1, y + 1, r - 1, y + 1), p[min(7, v + 2)])
    d.line((x + 1, y + 1, x + 1, b - 2), p[v + 1])
    d.line((r - 2, y + 2, r - 2, b - 2), p[v - 1])


def bell():
    m, d = blank(47, 57)
    p = bronze
    d.ellipse((17, 0, 30, 14), p[0], p[4], 3)
    d.ellipse((18, 45, 29, 56), p[4], p[0])
    for i in range(44):
        w = round(12 + min(11, (max(0, i - 30) / 4) ** 2) - max(0, (9 - i) * 0.67))
        y = 7 + i
        for j in range(-w, w + 1):
            f = j / w
            c = round(
                2
                + 4.3 * math.exp(-((f + 0.58) ** 2) * 12)
                + 1.28 * math.exp(-((f - 0.77) ** 2) * 58)
                - 1.52 * abs(f)
                + U(-0.4, 0.4)
            )
            if i in [4, 7, 25, 33, 38, 42]:
                c += 2
            elif i in [5, 9, 27, 34, 39, 43] or abs(j) == w:
                c = 0
            d.point((23 + j, y), p[min(7, max(0, c))])
    d.polygon([(23, 17), (29, 23), (23, 29), (17, 23)], p[3], p[6])
    d.line((23, 20, 23, 26), p[7])
    return m


store("bell", bell())


def lantern(flame=False):
    m, d = blank(42, 64)
    p = bronze
    d.ellipse((14, 0, 28, 16), outline=p[1], width=4)
    d.ellipse((15, 1, 27, 15), outline=p[5], width=1)
    block(d, 17, 9, 25, 15, p)
    block(d, 5, 19, 37, 54, p)
    d.rectangle((9, 20, 33, 51), "#691824")
    for i, c in enumerate(["#b53615", "#e65613", "#ff9623", "#ffd948", "#fff696", "#fffedb"]):
        d.ellipse((8 + i, 23 + i * 2, 33 - i, 55 - i), c)
    d.polygon([(21, 12), (2, 24), (40, 24)], p[1], p[0])
    d.line((4, 23, 20, 12), p[6], 2)
    d.line((11, 21, 21, 13), p[4], 2)
    block(d, 1, 22, 40, 27, p)
    for s in (-1, 1):
        for x in [9, 13, 15]:
            d.line((21 + x * s, 29, 21 + x * s, 53), p[1 if x != 13 else 5])
        d.line((21, 25, 21 + s * 9, 37), p[0], 2)
        d.line((21 + s * 9, 48, 21, 54), p[2], 2)
    block(d, 2, 52, 39, 57, p)
    block(d, 8, 56, 34, 61, p, 2)
    return m


lamp = store("lamp", lantern())
lamp.save(art / "lantern.png")


def chest(opened):
    m, d = blank(65, 53)
    p = bronze
    block(d, 2, 21, 62, 51, p, 2)
    for y in [27, 33, 39, 45]:
        d.line((3, y, 60, y), p[0])
        d.line((4, y + 1, 60, y + 1), p[3])
    for x in [3, 52]:
        block(d, x, 21, x + 8, 51, p)
        for y in range(24, 51, 7):
            d.ellipse((x + 3, y, x + 5, y + 2), p[-2])
    d.rounded_rectangle((2, 6 if opened else 15, 62, 27), radius=5, fill=p[2], outline=p[0], width=2)
    d.line((6, 9 if opened else 18, 58, 9 if opened else 18), p[4], 2)
    if opened:
        d.rectangle((7, 10, 57, 24), p[0], p[4])
        block(d, 0, 24, 64, 29, p)
    else:
        block(d, 0, 25, 64, 30, p)
        block(d, 25, 21, 39, 37, p, 4)
        d.ellipse((29, 25, 35, 31), p[0])
        d.line((32, 27, 32, 33), p[0], 2)
        for x in [3, 52]:
            block(d, x, 15, x + 8, 30, p, 4)
    return m


store("cache", chest(False))
store("taken", chest(True))


def jar(k):
    m, d = blank(20, 27)
    p = pal("100f1f 3e2434 732331 a52635 e43a38 ff7544 fff298 ffffe7")
    if k:
        p = pal("120f1f 262545 224262 176871 24bdb7 73eacc f8f187 ffffe7")
    d.ellipse((1, 6, 18, 25), p[1], p[0])
    d.ellipse((3, 9, 16, 22), p[3], p[2])
    d.ellipse((6, 13, 14, 21), p[4])
    d.line((5, 14, 13, 14), p[5])
    d.line((4, 12, 6, 10), p[7], 2)
    d.line((15, 16, 15, 19), p[5])
    block(d, 6, 0, 13, 6, bronze)
    block(d, 4, 4, 15, 8, bronze, 4)
    return m


store("vial", jar(0)).save(art / "vial.png")
store("blue", jar(1))


def page():
    m, d = blank(33, 30)
    p = pal("321720 8a4427 b96935 e2a455 f7cf79 fde99b")
    d.polygon([(0, 23), (4, 5), (31, 3), (27, 24), (7, 27)], p[4], p[1], 2)
    for y in range(9, 22, 3):
        d.line((8, y, R(15, 24), y - 1), p[2])
    d.ellipse((20, 16, 26, 22), "#b42229", "#661531")
    d.line((5, 3, 30, 2), p[3], 4)
    d.line((2, 26, 27, 25), p[3], 4)
    return m


store("page", page())


def arch():
    m, d = blank(38, 58)
    p = bronze
    d.polygon([(19, 2), (34, 17), (34, 38), (19, 54), (4, 38), (4, 17)], p[0], p[4], 2)
    d.ellipse((6, 13, 32, 40), outline=p[6], width=2)
    d.polygon([(19, 0), (23, 23), (35, 27), (23, 31), (19, 55), (15, 31), (3, 27), (15, 23)], p[5], p[2])
    d.polygon([(19, 9), (22, 25), (19, 46), (16, 25)], "#fff6b2")
    return m


store("voice", arch())


def angel():
    m, d = blank(60, 74)
    d.ellipse((17, 1, 43, 27), None, bronze[5], 2)
    for s in (-1, 1):

        def x(k):
            return 30 + s * k

        for i in range(6):
            k = 15 + i * 3
            d.polygon(
                [
                    (x(8), 26),
                    (x(k), 16 + i * 4),
                    (x(k - 3), 4 + i * 10),
                    (x(18), 36 + i * 4),
                    (x(9), 49),
                ],
                rock[2],
                rock[6],
            )
            d.line((x(k - 2), 15 + i * 7, x(k - 5), 30 + i * 4), rock[4])
    d.polygon(
        [(20, 16), (30, 8), (39, 18), (38, 26), (44, 58), (48, 68), (12, 68), (17, 60), (20, 29)],
        rock[4],
        rock[7],
    )
    d.polygon([(22, 20), (30, 12), (37, 22), (30, 32)], rock[1])
    d.polygon([(30, 16), (35, 24), (30, 29), (25, 22)], rock[6])
    for x in [19, 23, 30, 36, 41]:
        d.line((30, 35, x, 66), rock[6], 2)
    d.polygon([(30, 29), (36, 37), (30, 50), (24, 37)], bronze[5], bronze[7])
    block(d, 11, 67, 49, 72, rock, 4)
    return m


store("angel", angel())
sheet.save(art / "things.png")
(art / "things.json").write_text(json.dumps(meta))

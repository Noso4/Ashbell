"""Night market: sailcloth, brass, fruit, heraldry, inlaid wood and crockery."""

import random
from math import pi, cos, sin
from PIL import Image, ImageDraw


def textiles(tile):
    r = random.Random(8993)
    # The last ten cells of the sheet are the dyers' quarter.
    for k, bg, mid, hi in [
        (54, "#132133", "#21505a", "#4f9893"),
        (55, "#270e28", "#872139", "#eb5341"),
        (56, "#271d26", "#8b532b", "#ffc767"),
    ]:
        im = Image.new("RGBA", (64, 64), bg)
        d = ImageDraw.Draw(im)
        for j in range(-1, 4):
            for i in range(-1, 4):
                a = 16 * i + 8 * (j % 2)
                b = 16 * j
                d.polygon(
                    [
                        (a, b),
                        (a + 14, b),
                        (a + 14, b + 13),
                        (a + 7, b + 17),
                        (a, b + 13),
                    ],
                    mid,
                    bg,
                )
                d.line([(a + 1, b + 12), (a + 7, b + 16), (a + 13, b + 12)], hi)
                for t in range(12):
                    x = a + r.randrange(2, 13)
                    y = b + r.randrange(2, 11)
                    d.line((x, y, x, y + r.randrange(3)), hi if t == 1 else bg)
        tile(k, im)
    for k, colors in [
        (57, ["#791736", "#ab2938", "#d74241", "#fb8a52"]),
        (58, ["#103446", "#17505c", "#237073", "#349a88"]),
    ]:
        im = Image.new("RGBA", (64, 64))
        d = ImageDraw.Draw(im)
        for x in range(64):
            t = x % 32
            c = colors if x < 32 else ["#8a593b", "#c0915a", "#e5ba75", "#fbdc94"]
            d.line(
                (x, 0, x, 63), c[0 if t < 3 else (1 if t < 8 else (2 if t < 28 else 3))]
            )
        for j in range(6):
            d.line((0, 60 - j, 63, 60 - j), "#fdd174" if j in (0, 4) else "#57222d")
        for j in range(8):
            u = j * 8 + 4
            d.polygon([(u - 5, 54), (u, 49), (u + 5, 54)], "#992b33", "#fdd176")
        tile(k, im)
    im = Image.new("RGBA", (64, 64))
    d = ImageDraw.Draw(im)
    for i in range(330):
        x = r.randrange(64)
        y = r.randrange(60)
        if y > 18 + 17 * sin(x * 0.31) + r.random() * 21:
            continue
        leaf = r.choice(
            ["#101f28", "#102932", "#203437", "#324c32", "#65732d", "#253833"]
        )
        d.polygon(
            [(x - 3, y - 2), (x + 4, y - 3), (x + 3, y + 1), (x + 1, y + 4)],
            leaf,
            "#111428",
        )
        d.line(
            (x - 2, y - 2, x + 2, y - 1), r.choice(["#a6b84a", "#7d953c", "#527237"])
        )
        if i % 9 == 0:
            d.ellipse((x, y, x + 3, y + 4), "#be2246")
            d.point((x + 1, y), "#ffae74")
    tile(59, im)
    im = Image.new("RGBA", (64, 64))
    d = ImageDraw.Draw(im)
    d.polygon([(8, 1), (55, 1), (55, 62), (32, 52), (8, 62)], "#380f2a", "#151429")
    for x in range(10, 54):
        d.line(
            (x, 3, x, 60 - abs(22 - abs(x - 32)) * 0.45),
            ["#5e172f", "#911831", "#b32939", "#df4137"][
                int(1.8 + 1.8 * sin(0.39 * x))
            ],
        )
    for x in [12, 15, 49, 52]:
        d.line((x, 0, x, 57), "#f19a40")
    for i in range(2):
        z = 13 + i * 3
        d.line([(32, z), (45, 28), (32, 44 - i * 3), (19, 28), (32, z)], "#fcbc66")
    d.ellipse((24, 20, 40, 36), "#ffcf75")
    d.ellipse((30, 19, 42, 31), "#781332")
    d.line((18, 4, 46, 4), "#ebb46d")
    tile(60, im)
    # A star plate and the brass clasp on the register.
    im = Image.new("RGBA", (64, 64), "#18172d")
    d = ImageDraw.Draw(im)
    for i in [2, 4, 9, 11, 17, 21]:
        d.ellipse(
            (i, i, 63 - i, 63 - i), outline="#e1a251" if i % 2 == 0 else "#744336"
        )
    for i in range(16):
        a = i * pi / 8
        d.line(
            [
                (32 + int(sin(a) * 14), 32 + int(cos(a) * 14)),
                (32 + int(sin(a) * 26), 32 + int(cos(a) * 26)),
            ],
            "#c38d49" if i % 2 else "#ffdf86",
        )
    d.polygon(
        [(32, 5), (36, 27), (56, 32), (36, 36), (32, 58), (28, 36), (6, 32), (28, 27)],
        "#cea042",
        "#ffdf7a",
    )
    d.ellipse((27, 27, 36, 36), "#66dddd", "#197077")
    tile(61, im)
    im = Image.new("RGBA", (64, 64), "#451332")
    d = ImageDraw.Draw(im)
    for x in [2, 5, 58, 61]:
        d.line((x, 1, x, 63), "#e9c071")
        d.line((0, x, 63, x), "#cb8542")
    d.line((16, 20, 48, 20), "#ffc565", 2)
    d.line((32, 10, 32, 52), "#ffc565", 3)
    d.line((20, 50, 44, 50), "#ffc565", 2)
    for x in (17, 47):
        d.line([(x - 8, 36), (x, 20), (x + 8, 36)], "#d79f54")
        d.pieslice((x - 9, 30, x + 9, 42), 0, 180, "#ffdf8d")
    tile(62, im)
    im = Image.new("RGBA", (64, 64), "#28233d")
    d = ImageDraw.Draw(im)
    for i in range(8):
        for j in range(8):
            x = 8 * i
            y = 8 * j
            d.rectangle(
                (x + 1, y + 1, x + 7, y + 7),
                r.choice(["#474758", "#45445a", "#3d3a50", "#57556a", "#404754"]),
            )
            d.line((x + 1, y + 1, x + 6, y + 1), "#736779")
            d.line((x + 1, y + 7, x + 7, y + 7), "#141526")
            if (i + j) % 8 == 0 or (i - j) % 8 == 0:
                d.polygon(
                    [(x + 4, y), (x + 8, y + 4), (x + 4, y + 8), (x, y + 4)],
                    "#775235",
                    "#cd8246",
                )
    tile(63, im)


def wares():
    # Keep compact solid meshes in the same local-space library as old fittings.
    from carving import Block, V, X, Y, Z

    for key, k in [("water", 28), ("oil", 55), ("wine", 54)]:
        m = Block(key, 1, 43)
        m.lathe(
            [
                (0, 0.117),
                (0.027, 0.152),
                (0.192, 0.215),
                (0.31, 0.171),
                (0.393, 0.096),
                (0.45, 0.098),
                (0.478, 0.13),
                (0.514, 0.124),
                (0.526, 0.073),
                (0.485, 0.061),
            ],
            [15, k, k, k, 15, 42, k, 15, 23],
            8,
            s=1.21,
        )
        m.lathe([(0.194, 0.217), (0.226, 0.209)], 42, 8)
        m.lathe([(0.405, 0.085), (0.555, 0.06)], 26, 6)
        for side in (-1, 1):
            m.span(V(side * 0.166, 0.258, 0), V(side * 0.249, 0.412, 0), 0.032, 42)
            m.span(V(side * 0.249, 0.412, 0), V(side * 0.093, 0.437, 0), 0.032, 42)
    m = Block("balance", 1, 44)
    m.lathe([(0, 0.719), (0.038, 0.712), (0.093, 0.644)], [15, 42], 12)
    m.q(
        [
            V(-0.59, 0.096, -0.59),
            V(0.59, 0.096, -0.59),
            V(0.59, 0.096, 0.59),
            V(-0.59, 0.096, 0.59),
        ],
        61,
        1.38,
    )
    m = Block("register", 1, 70)
    m.box(Y * 0.007, 0.54, 0.125, 0.411, 47, 1.0)
    m.box(Y * 0.123, 0.581, 0.029, 0.449, 55)
    m.q(
        [
            V(-0.28, 0.155, -0.22),
            V(0.28, 0.155, -0.22),
            V(0.28, 0.155, 0.22),
            V(-0.28, 0.155, 0.22),
        ],
        62,
        1.67,
    )
    m.box(X * -0.27, 0.07, 0.152, 0.46, 42)
    m = Block("lantern_dark", 1, 70)
    m.lathe(
        [
            (0, 0.19),
            (0.053, 0.265),
            (0.13, 0.216),
            (0.64, 0.213),
            (0.67, 0.263),
            (0.81, 0.098),
            (0.869, 0.067),
        ],
        [15, 26, 23, 42, 15, 15],
        6,
    )
    for i in range(4):
        a = pi * 0.5 * i + 0.785
        m.box(V(cos(a) * 0.223, 0.13, sin(a) * 0.223), 0.048, 0.51, 0.048, 15)
    m = Block("cedar", 1, 60)
    m.box(Y * 0.0, 0.94, 0.96, 0.94, 26, 1.12)
    for s in [-1, 1]:
        m.box(Z * (s * 0.49), 1, 0.13, 0.067, 15)
        m.box(Z * (s * 0.49) + Y * 0.8, 1, 0.13, 0.067, 15)
        m.span(V(-0.44, 0.16, s * 0.502), V(0.44, 0.81, s * 0.502), 0.121, 42)
    m = Block("purse", 1, 30)
    m.lathe(
        [
            (0, 0.13),
            (0.036, 0.171),
            (0.16, 0.188),
            (0.239, 0.057),
            (0.266, 0.062),
            (0.312, 0.111),
        ],
        [42, 56, 56, 15, 42],
        6,
    )
    m = Block("bellstone", 1, 38)
    m.lathe([(0, 0.07), (0.045, 0.103), (0.117, 0.087), (0.152, 0.051)], 11, 6)
    m = Block("reed", 1, 53)
    for i in range(6):
        a = i * 2.43
        b = V(0.33 * sin(a), -0.25, 0.33 * cos(a))
        p = b + V(0.192 * sin(a), 1.1 + 0.32 * cos(a * 2), 0.177 * cos(a))
        m.span(b, p, 0.022, 12)
        m.span(p, p + Y * 0.21, 0.068, 56)

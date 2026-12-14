"""Small, solid details for the Marches. +Z is towards the street.

Local palettes are applied to the faces themselves. The swag, stitched
pennants, nets and sails have a cross section, not alpha-tested textures.
"""

from math import cos, sin, pi
from carving import Block, X, Y, Z, V, direction, TAU
from figures import (
    Effigy,
    BOOT,
    COAL,
    LIGHT,
    MILK,
    GILT,
    TEAR,
    WINE,
    FROST,
    BRONZE,
    SILVER,
)

IVY = ["132638", "184843", "386344", "71903c", "b29249"]
EMBER = "e14c38"


def circle(m, center, u, v, radius, width, metal=BRONZE, spokes=0, count=12):
    for i in range(count):
        a, b = (TAU * j / count for j in (i, i + 1))
        p, q = [center + radius * (u * sin(t) + v * cos(t)) for t in (a, b)]
        m.span(p, q, width, metal)
        if spokes and (spokes * i) % count == 0:
            m.span(center, p, width * 0.66, BOOT)


def folds(m, bottom, top, width, high, colors, n=9, fray=False):
    """A folded double-faced runner. Join the long edges of the cloth."""

    def pair(t):
        dst = (t - 0.5) * width
        fold = Z * (0.103 * cos(t * 19.41) + 0.061 * sin(t * 8.0))
        edge = 0.117 * ((t * n) % 2) if fray else 0
        return bottom + X * dst + fold + Y * (edge + high * abs(t - 0.5) * 0.29), top + X * dst + fold * 0.56

    for j in range(n):
        a, b = pair(j / n)
        c, d = pair((j + 1) / n)
        ink = colors[j % len(colors)]
        for side in (-1, 1):
            v = Z * 0.032 * side
            m.q([a + v, b + v, d + v, c + v], ink, 0.77 + 0.19 * (j % 3))
        for p, q in [(a, c), (b, d)] + ([(a, b)] if not j else [(c, d)] if j == n - 1 else []):
            m.q([p - Z * 0.032, p + Z * 0.032, q + Z * 0.032, q - Z * 0.032], ink, 0.61)


def livery():
    for k, tint in enumerate(["ae233b", "1f596c", "583866"]):
        m = Effigy("standard" + str(k), 8, 156)
        m.span(V(-1.32, 6.17, 0), V(1.32, 6.17, 0), 0.072, BRONZE)
        folds(m, Y * 0.04, Y * 6.18, 2.11, 3.84, [GILT] + [tint] * 7 + [GILT], fray=True)
        for s in [-1, 1]:
            m.stone(V(s * 1.32, 6.17, 0), 0.16, 0.19, 0.16, GILT)
            for i in range(3):
                m.vane(
                    (s * (0.846 - 0.055 * i), 4.73 - 0.34 * i, 0.19),
                    (s * 0.083, 3.68 - 0.391 * i, 0.181),
                    0.116,
                    0.069,
                    MILK,
                )
            m.vane((s * 0.5, 2.37, 0.17), (0, 1.54, 0.19), 0.053, 0.036, GILT)
        m.stone(V(0, 3.71, 0.186), 0.31, 0.739, 0.068, GILT)
        m.stone(V(0, 3.71, 0.241), 0.182, 0.496, 0.047, COAL)
        m.stone(V(0, 3.71, 0.29), 0.118, 0.336, 0.034, TEAR if k else LIGHT)
    m = Effigy("signet", 8, 61)
    m.span(V(0, 1.18, -0.8), V(0, 1.18, 0.23), 0.074, BOOT)
    m.span(V(0, 0.29, -0.63), V(0, 1.17, 0.0), 0.033, BRONZE)
    m.span(Y * 0.46, Y * 1.39, 0.058, GILT)
    m.stone(Y * 0.13, 0.57, 0.69, 0.139, COAL, 10)
    circle(m, Y * 0.14, X, Y, 0.55, 0.051, BRONZE)
    # The split-tail magpie of the inn.
    m.vane((0.05, 0.39, 0.17), (-0.28, -0.18, 0.16), 0.139, 0.061, FROST)
    m.stone(V(0.114, 0.326, 0.157), 0.14, 0.137, 0.071, MILK)
    m.vane((0.17, 0.35, 0.161), (0.391, 0.312, 0.19), 0.066, 0.042, GILT)
    m.stone(V(0.148, 0.355, 0.221), 0.029, 0.031, 0.03, COAL)
    for j in range(4):
        m.vane(
            (0.02, 0.204, 0.235),
            (-0.317 - j * 0.023, 0.58 - 0.112 * j, 0.147),
            0.071,
            0.041,
            "3c9998" if j % 2 else SILVER,
        )
    # Two high poles with a sagging line of bunting, clear of the path.
    m = Effigy("festoons", 8, 86)
    for s in (-1, 1):
        m.span(V(s * 5.1, -0.3, 0), V(s * 5.1, 5.74, 0), 0.076, BOOT)
        m.stone(V(s * 5.1, 5.56, 0), 0.144, 0.32, 0.155, GILT)
    for i in range(19):
        a, b = [
            V(
                (j / 19 - 0.5) * 10.21,
                4.11 + 1.09 * (j / 9.5 - 1) ** 2,
                0.07 * sin(j * 0.53),
            )
            for j in (i, i + 1)
        ]
        m.span(a, b, 0.027, BOOT, n=3)
        p = 0.5 * (a + b)
        t = p + V(0.14, -0.52 - 0.285 * abs(cos(1.57 * i)), 0.13)
        ink = [WINE, BRONZE, "286b70", MILK, WINE][i % 5]
        m.vane(p + Y * 0.13, t, 0.242, 0.064, ink)
        if i % 3 == 0:
            m.stone(t, 0.073, 0.107, 0.079, LIGHT)


def overgrowth():
    # Diamond-section leaves, tendrils and clusters of fruit.
    m = Effigy("trellis", 8, 47)
    for j in range(14):
        a = V((j - 6.5) * 0.193, 0, 0.085 * cos(j * 11.4))
        length = 0.62 + 1.134 * (0.5 + 0.5 * cos(1.48 * j))
        b = a + V(0.116 * sin(j * 3.1), -length, 0.116)
        m.span(a, b, 0.021, IVY[0], n=3)
        for k in range(8):
            p = a + (b - a) * (k / 8)
            s = 1 if k % 2 else -1
            size = 0.119 + 0.066 * sin(j + 13.37 * k)
            m.vane(
                p,
                p + V(0.15 * s, -0.19 - s * 0.06, 0.119 + size * 0.37),
                size,
                0.06,
                IVY[1 + (j * 7 + 3 * k) % 4],
            )
            if (j + 3 * k) % 13 == 0:
                m.stone(p + Z * 0.17, 0.052, 0.082, 0.062, EMBER)
    m = Effigy("coppervine", 8, 52)
    m.layers(
        [
            (-0.162, 0.31, 0.32),
            (0.113, 0.37, 0.39),
            (0.443, 0.474, 0.421),
            (0.497, 0.501, 0.44),
        ],
        ["452033", BOOT, BRONZE],
        9,
    )
    for j in range(19):
        p = direction(j * 2.41)
        base = p * 0.27 + 0.462 * Y
        up = p * (0.47 + 0.21 * sin(21.0 * j)) + Y * (0.76 + 0.281 * cos(7.0 * j))
        m.vane(base, up, 0.15, 0.059, IVY[1 + j % 3])
        if j % 3 == 0:
            m.stone(up, 0.127, 0.135, 0.14, WINE if j % 2 else EMBER)
            m.stone(up + Y * 0.066, 0.064, 0.089, 0.061, MILK)
    # A wind-split, crystalline antler in the snow; no coloured tree cards.
    m = Effigy("antler", 8, 142)
    for s in [-1, 1]:
        u = V(0.16 * s, 0, 0)
        for j in range(7):
            v = u + V(
                s * (1.7 - 0.189 * j),
                1.0 + 0.963 * abs(sin(j * 1.22)),
                0.55 * cos(j * 4.26 + s),
            )
            col = [SILVER, "728196", FROST][j % 3]
            m.span(u, v, 0.573 - j * 0.059, col, n=6)
            if j in [1, 3, 5]:
                m.vane(v, v + V(-1.37 * s, 3.42, -0.85), 0.538, 0.392, FROST)
                m.vane(v, v + V(1.34 * s, 1.76, 0.97), 0.293, 0.262, "51779c")
                m.stone(v, 0.443, 0.46, 0.471, TEAR)
            u = v
        m.vane(u, u + V(-1.81 * s, 4.29, 0.41), 0.56, 0.34, FROST)
    m.stone(Y * 1.09, 2.38, 2.29, 1.87, SILVER)
    m.stone(Y * 5.44, 0.48, 1.06, 0.42, TEAR)
    m.span(Y * 2.0, Y * 5.0, 0.14, GILT)


def stall():
    # Fruit, loaves, folded leaves and copper bowls are independent volumes.
    m = Effigy("harvest", 8, 38)
    for j in [-1, 0, 1]:
        c = X * j * 1.09
        for s in [-1, 1]:
            m.box(c + Z * 0.312 * s, 1.01, 0.161, 0.053, BRONZE)
            m.box(c + X * 0.48 * s, 0.061, 0.141, 0.631, BOOT)
        for i in range(12):
            p = c + X * ((i % 4) - 1.5) * 0.211 + Z * (i // 4 - 1) * 0.186 + Y * (0.132 + 0.048 * cos(i * 3.86))
            m.stone(
                p,
                0.136,
                0.138,
                0.115,
                [[WINE, EMBER], ["b95e2e", "ecab4d"], [IVY[3], "c6a24d"]][j + 1][i % 2],
                6,
            )
            if i % 2:
                m.vane(p + Y * 0.103, p + Y * 0.22 - X * 0.09, 0.042, 0.022, IVY[2])
        for i in range(5):
            p = c + direction(2.27 * i) * 0.23 + Y * 0.304
            m.stone(p, 0.13, 0.123, 0.116, [EMBER, "dda74d", "7a9a48"][j + 1], 6)
    m = Effigy("breadboard", 8, 39)
    for i in range(4):
        x = -1.43 + i * 0.827
        m.stone(V(x, 0.032, 0.01), 0.418, 0.061, 0.336, "ba7949", 9)
        for j in range(2):
            u = V(x - 0.14 + j * 0.22, 0.157, -0.017)
            m.stone(u, 0.192, 0.149, 0.309, "e3a04e", 9)
            for q in [-1, 0, 1]:
                m.vane(
                    u + V(-0.132, 0.056, q * 0.116 - 0.036),
                    u + V(0.092, 0.135, q * 0.116 + 0.024),
                    0.037,
                    0.026,
                    "ffe08a",
                )
    # The same tallow candles light cellar niches and the parlour.
    m = Effigy("cordials", 8, 36)
    for j in range(8):
        p = V((j - 3.5) * 0.244, 0.0, 0.064 * cos(j * 1.93))
        h = 0.201 + 0.106 * abs(sin(j * 1.2))
        col = ["214653", "852c33", "347058", "393055"][j % 4]
        m.lathe(
            [
                (0, 0.083),
                (0.027, 0.092),
                (h * 0.71, 0.097),
                (h, 0.046),
                (h + 0.121, 0.039),
                (h + 0.14, 0.047),
            ],
            [BOOT, col, col, col, BRONZE],
            4,
            p,
        )
        m.box(p + Z * 0.08 + Y * 0.081, 0.08, 0.079, 0.018, MILK)
    m = Block("taproom", 1, 48)
    # Two facing ends of a tun, the hoops, a tap and a wooden rack.
    for j in [-1, 1]:
        p = V(0.807 * j, 1.38, 0.0)
        m.box(X * 0.812 * j, 0.21, 2.28, 0.394, 24)
        for i in range(14):
            a, b = [p + 0.697 * (sin(k * pi / 7) * X + cos(k * pi / 7) * Y) for k in (i, i + 1)]
            m.span(a, b, 0.089, 23)
            m.q([a, b, b - Z * 0.88, a - Z * 0.88], 25, 0.76)
            m.q([a, b, p, p], 25, 0.718 + 0.17 * (i % 2))
        m.box(p - Y * 0.418 + Z * 0.041, 0.109, 0.192, 0.28, 15)
        m.box(p - Y * 0.463 + Z * 0.257, 0.13, 0.114, 0.107, 15)
    m.box(Y * 0.558, 3.27, 0.203, 0.842, 26)
    # A hard-wearing wooden counter, with a lower shelf.
    m = Block("trestle", 1, 69)
    for a in [-1, 1]:
        for b in [-1, 1]:
            m.box(V(1.66 * a, -0.033, 0.282 * b), 0.157, 1.0, 0.176, 26)
    m.box(Y * 0.04, 3.66, 0.152, 0.794, 24)
    m.box(Y * 0.82, 3.73, 0.146, 0.924, 25)
    m.box(Y * 0.944, 3.86, 0.058, 1.004, 26)
    for j in range(7):
        m.box(V((j - 3) * 0.522, 0.17, 0.382), 0.48, 0.674, 0.07, 24 if j % 2 else 26)


def passage():
    # Ore or a cargo of saffron, depending on the district.
    m = Effigy("wagon", 8, 70)
    m.box(Y * 0.487, 1.226, 0.616, 1.65, BOOT)
    for j in [-1, 1]:
        m.box(X * 0.534 * j + Y * 0.944, 0.183, 0.302, 1.74, BRONZE)
        m.box(Z * 0.818 * j + Y * 0.903, 1.26, 0.38, 0.11, "774439")
        m.span(V(j * 0.56, 0.798, 0.82), V(j * 0.56, 0.92, 2.73), 0.077, BOOT)
        for b in [-1, 1]:
            p = V(j * 0.784, 0.471, 0.481 * b)
            circle(m, p, Y, Z, 0.462, 0.064, "452839", 6)
            m.stone(p, 0.176, 0.182, 0.18, BRONZE)
    for j in range(17):
        p = V(0.35 * sin(j * 4.11), 1.28 + 0.12 * sin(j * 1.52), 0.66 * cos(j * 2.3))
        m.stone(p, 0.243, 0.364, 0.186, [SILVER, "367789", FROST, "339a91"][j % 4])
    m = Block("pitframe", 1, 142)
    for s in [-1, 1]:
        for j in [-1, 1]:
            p = V(s * 2.78, -0.71, 0.77 * j)
            m.box(p, 0.43, 9.82, 0.433, 26)
            for k in range(3):
                m.box(p + Y * (0.61 + 4.17 * k), 0.59, 0.223, 0.59, 23)
            m.span(p + Y * 3.15, p - X * s * 2.51 + Y * 5.85, 0.249, 24)
        m.box(V(0.0, 5.04, 0.762 * s), 7.84, 0.533, 0.52, 26)
        m.span(V(3.36 * s, 5.54, 0.728), V(0.0, 9.61, 0.728), 0.263, 24)
    m.box(Y * 8.67, 7.96, 0.48, 2.03, 26)
    m.box(Y * 9.41, 6.39, 0.24, 1.91, 25)
    for s in [-1, 1]:
        m.span(V(2.76 * s, 4.66, 1.04), V(0.0, 2.34, 1.21), 0.046, 23)
    m = Effigy("pitwheel", 8, 96)
    circle(m, Y * 6.84, X, Y, 1.699, 0.147, BRONZE, 8, 16)
    m.stone(Y * 6.84, 0.39, 0.42, 0.21, COAL)
    m.stone(Y * 6.84 + Z * 0.22, 0.194, 0.217, 0.16, GILT)
    m = Effigy("ferry", 8, 117)
    m.layers(
        [
            (-0.83, 0.43, 1.64),
            (-0.12, 1.39, 3.67),
            (0.713, 1.72, 4.02),
            (0.849, 1.74, 4.16),
            (0.877, 1.47, 3.78),
        ],
        [COAL, BOOT, BRONZE, WINE],
        12,
    )
    m.span(Y * 0.83, Y * 8.89, 0.104, BOOT, n=6)
    for y in [2.27, 7.52]:
        m.span(V(-2.24, y, 0), V(2.24, y, 0), 0.083, BRONZE)
    folds(
        m,
        V(0, 2.36, 0.28),
        V(0, 7.55, 0),
        4.2,
        5.0,
        [WINE, WINE, "ca5d32", MILK, "e0b079", MILK, "ca5d32", WINE, WINE],
    )
    for s in [-1, 1]:
        m.span(V(s * 0.37, 0.84, 3.55), V(s * 1.99, 7.52, 0), 0.031, BOOT)
        m.span(V(s * 1.44, 0.84, -1.7), V(0, 8.31, 0), 0.031, BOOT)
    m.stone(Y * 8.92, 0.31, 0.48, 0.316, GILT)
    m = Effigy("celestial", 8, 126)
    for i in range(3):
        circle(
            m,
            Y * 3.21,
            X,
            Y,
            1.43 + i * 0.81,
            0.062 + i * 0.012,
            [SILVER, BRONZE, GILT][i],
            0,
            24,
        )
    for i in range(18):
        d = X * sin(TAU * i / 18) + Y * cos(TAU * i / 18)
        p = Y * 3.21
        m.vane(
            p + d * 0.569,
            p + d * (3.09 if i % 2 else 1.79),
            0.076,
            0.076,
            BRONZE if i % 2 else FROST,
        )
        m.stone(p + d * 2.21, 0.116, 0.12, 0.098, TEAR)
    m.stone(Y * 3.21, 0.79, 1.24, 0.48, TEAR, 10)
    m = Effigy("vigil", 8, 124)
    # A split crescent on a high shrine. Narrow at the base, hollow at the crown.
    for i in [-1, 1]:
        for j in range(13):
            x, y = [pi * 0.768 * k / 13 for k in (j, j + 1)]
            a, b = [2.846 * (i * sin(t) * X - cos(t) * Y) + Y * 3.12 for t in (x, y)]
            m.span(a, b, 0.35 - 0.023 * j, BRONZE if j % 4 else GILT, n=6)
            if j % 3 == 2:
                m.vane(a, a * 1.11 + Y * 1.21, 0.148, 0.094, FROST)
    m.stone(Y * 2.91, 0.511, 1.134, 0.48, "b22b47", 10)
    m.stone(Y * 2.91 + Z * 0.4, 0.27, 0.757, 0.201, "ffc96f", 8)


def capitals():
    # Flat northern roofs with clustered lanterns, copper domes with a
    # ribbed profile and the shingled needles of the inland courts.
    m = Block("cupola", 1, 343)
    m.lathe(
        [
            (-0.34, 3.57),
            (0.18, 3.61),
            (0.27, 2.93),
            (0.74, 2.96),
            (1.48, 3.23),
            (2.43, 3.47),
            (3.14, 3.26),
            (4.76, 1.97),
            (5.47, 1.57),
            (6.77, 0.57),
            (7.41, 0.17),
        ],
        [14, 2, 15, 28, 28, 28, 28, 28, 28, 15],
        12,
    )
    for j in range(12):
        d = direction(TAU * j / 12)
        b = d * 2.97 + Y * 0.76
        for k in [(3.23, 1.48), (3.47, 2.43), (3.26, 3.14), (1.97, 4.76), (0.57, 6.77)]:
            a = d * k[0] + Y * k[1]
            m.span(b, a, 0.078, 15)
            b = a
    m.lathe([(6.98, 0.236), (7.63, 0.269), (7.77, 0.589), (8.34, 0.16), (9.71, 0.0)], 15, 6)
    m = Block("diadem", 1, 326)
    m.lathe(
        [
            (-0.31, 3.48),
            (0.54, 3.58),
            (0.61, 3.1),
            (2.84, 2.75),
            (3.12, 3.25),
            (3.62, 3.26),
            (4.11, 2.42),
            (4.58, 2.13),
            (6.73, 0.89),
            (7.74, 0.0),
        ],
        [2, 15, 19, 3, 14, 15, 8, 8, 8],
        8,
    )
    for i in range(8):
        d = direction(i * TAU / 8.0)
        m.span(d * 3.13 + Y * 0.37, d * 3.06 + Y * 3.54, 0.241, 3, n=5)
        top = 7.731 if i % 2 == 0 else 5.22
        m.lathe([(3.15, 0.583), (4.16, 0.412), (4.34, 0.737), (top, 0.017)], [14, 15, 8], 5, d * 2.84)
    m = Block("court", 1, 186)
    # A smaller merchant house: stone ground floor, glazed winter gallery,
    # hipped slate roof. Same footprint and threshold as a timbered house.
    m.box(Y * -1.49, 8.0, 5.37, 6.0, 3, 1.15, 2.0)
    m.box(Y * 3.42, 8.46, 3.27, 6.44, 2, 1.28, 2.1)
    for y in [0.04, 2.96, 3.43, 6.41]:
        m.box(Y * y, 8.68, 0.278, 6.71, 14)
    for s in [-1, 1]:
        p = Z * s * 3.267
        m.box(p - Y * 0.037, 2.27, 3.22, 0.27, 26)
        panel = [p + X * u + Z * s * 0.164 for u in [-0.94, 0.94]]
        m.q([panel[0] + Y * 2.93, panel[1] + Y * 2.93, panel[1], panel[0]], 22, 1.31)
        for j in range(-2, 3):
            a = p + X * (1.58 * j) + Y * 3.83
            m.q(
                [a - X * 0.669 + Y * 2.17, a + X * 0.669 + Y * 2.17, a + X * 0.669, a - X * 0.669],
                19 if j % 2 else 16,
                1.52,
            )
            m.box(a - Y * 0.22, 1.517, 0.191, 0.388, 14)
            for side in [-1, 1]:
                m.span(a + X * side * 0.767, a + X * side * 0.767 + Y * 2.107, 0.153, 3, n=5)
                m.span(a + X * side * 0.748 + Y * 2.08, a + Y * 2.574, 0.147, 14)
        for sign in [-1, 1]:
            a = V(s * 3.89, 0.0, sign * 3.052)
            m.box(a - Y * 0.402, 0.626, 7.04, 0.646, 13, 1.16)
            m.box(a + Y * 6.69, 0.784, 0.42, 0.762, 15)
            m.lathe([(7.1, 0.38), (9.35, 0.0)], 8, 5, a)
            m.box(V(s * 1.761, 0.0, sign * 3.131), 0.46, 3.41, 0.453, 14)
        a = Y * 6.63 + Z * s * 3.55
        m.q([a - X * 4.5, a + X * 4.5, Y * 10.03 + X * 2.26, Y * 10.03 - X * 2.26], 8, 1.071, (3.16, 1.94))
        b = Y * 6.63 + X * s * 4.5
        m.q(
            [b - Z * 3.55, b + Z * 3.55, Y * 10.03 + X * s * 2.26, Y * 10.03 + X * s * 2.26],
            8,
            0.79,
            (2.32, 1.74),
        )
        for j in [-1, 1]:
            m.span(b + Z * 3.55 * j, Y * 10.03 + X * s * 2.26, 0.135, 15)
    m.box(Y * 9.86, 4.89, 0.32, 0.3, 15)
    m.box(V(-1.41, 9.71, -0.227), 0.573, 2.24, 0.624, 3)
    m.box(V(-1.41, 11.71, -0.227), 0.784, 0.316, 0.827, 14)
    # Strata born out of the heightfield, with long buried roots. Custom
    # cross sections project beyond the coarse mesh of the hills.
    for i, kind in enumerate(["scree", "mesa", "serac"]):
        m = Block(kind, 1, 302)
        for j in range(4):
            p = direction(j * TAU / 3.0) * (0.0 if j == 3 else 2.63)
            h = [8.12, 13.7, 6.74, 17.82][j]
            r = [1.58, 1.72, 1.74, 3.1][j]
            if i == 1:
                m.lathe(
                    [
                        (-23.0, r * 1.04),
                        (0.21 * h, r * 0.986),
                        (0.27 * h, r * 0.873),
                        (0.71 * h, r * 0.946),
                        (0.79 * h, r * 1.21),
                        (0.91 * h, r * 1.28),
                        (h, r * 1.019),
                    ],
                    [11, 13, 11, 13, 1, 11],
                    6,
                    p,
                    0.861,
                )
            elif i == 0:
                m.lathe(
                    [
                        (-22.0, r * 1.042),
                        (0.368 * h, r * 1.04),
                        (0.379 * h, r * 0.937),
                        (0.91 * h, r * 0.826),
                        (h, r * 0.617),
                    ],
                    [3, 30, 11, 3],
                    6,
                    p,
                    0.916,
                )
            else:
                m.lathe(
                    [
                        (-17.0, r * 1.132),
                        (0.3 * h, r * 1.12),
                        (0.41 * h, r * 0.94),
                        (0.72 * h, r * 0.57),
                        (0.77 * h, r * 0.54),
                        (h, 0.0),
                    ],
                    [3, 30, 14, 19, 14],
                    5,
                    p,
                    1.22,
                )


def make():
    capitals()
    livery()
    overgrowth()
    stall()
    passage()

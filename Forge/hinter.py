"""Modular solid castings used by the runtime Marches builder.

All lengths are metres. The elevations, wings, storeys, number of spires,
plots, aisles and entire underground plans are composed from seed in Godot.
+Z is the street side. No camera-relative meshes or cutout props.
"""

from math import sin, cos, pi
from carving import Block, TAU, V, X, Y, Z, direction, unit
from figures import Effigy, COAL, GILT, TEAR, WINE, BRONZE, FROST, MILK


def pane(m, p, u, w, h, ink, bright=1.15):
    """One side of a recessed glazed frame. The jambs are separate solids."""
    u = u * (w / 2)
    m.q([p - u + Y * h, p + u + Y * h, p + u, p - u], ink, bright)


def flag(m, p, k=20):
    m.span(p, p + Y * 4.8, 0.078, 15, n=5)
    # Folded, thick cloth with two tapering tails.
    for j in range(6):
        a = p + Y * 4.56 + V(j * 0.6, -0.08 * j, 0.28 * sin(j * 1.63))
        b = p + Y * 4.56 + V((j + 1) * 0.6, -0.08 * (j + 1), 0.28 * sin((j + 1) * 1.63))
        for s in [-1, 1]:
            for t in range(2):
                length = 0.62 - 0.18 * (j > 3)
                z = Z * 0.036 * s
                low = a - Y * 0.71 * t + z
                end = b - Y * (0.71 * t - 0.06) + z
                m.q([low, end, end - length * Y, low - 0.62 * Y], 27 if k == 20 else 21, 1.24 - 0.19 * (j % 2))


def masonry():
    m = Block("spire", 1, 364)
    m.lathe(
        [
            (-0.31, 3.52),
            (0.32, 3.78),
            (0.71, 3.37),
            (0.93, 3.48),
            (4.45, 2.16),
            (4.62, 2.37),
            (4.81, 2.31),
            (10.3, 0.49),
            (10.74, 0.43),
            (11.21, 0.06),
        ],
        [3, 14, 15, 8, 23, 15, 8, 15, 8],
        8,
    )
    for j in range(8):
        d = direction(TAU * j / 8)
        m.span(d * 3.43 + Y * 0.86, d * 2.16 + Y * 4.59, 0.091, 14)
        m.span(d * 2.29 + Y * 4.76, d * 0.32 + Y * 10.68, 0.058, 14)
        m.lathe([(1.36, 0.57), (2.93, 0.54), (3.05, 0.64), (4.56, 0.0)], [3, 14, 8], 4, d * 2.95)
    m.lathe([(10.3, 0.16), (11.06, 0.48), (11.48, 0.22), (13.05, 0.0)], 15, 4)
    m = Block("pennon", 1, 272)
    flag(m, Y * -0.37)
    m = Block("donjon", 1, 351)
    m.lathe(
        [
            (-3.9, 3.16),
            (0.36, 3.16),
            (1.84, 2.88),
            (2.17, 3.04),
            (2.41, 2.85),
            (6.6, 2.85),
            (6.81, 3.07),
            (6.96, 3.07),
            (7.32, 2.86),
            (10.78, 2.86),
            (11.46, 3.47),
            (11.68, 3.49),
            (12.0, 3.39),
        ],
        [3, 3, 14, 2, 3, 2, 14, 2, 3, 3, 14, 2],
        8,
    )
    for j in range(12):
        n = direction(TAU * j / 12)
        u = direction(TAU * j / 12 + pi / 2)
        b = Y * 7.92 + n * 2.772
        pane(m, b, u, 0.98, 2.24, 16 if j % 3 else 19)
        for s in [-1, 1]:
            a = b + u * 0.54 * s
            m.span(a, a + Y * 2.14, 0.119, 14, 0.95)
            m.span(a + Y * 2.11, b + Y * 2.71, 0.13, 14)
        m.span(b - u * 0.645, b + u * 0.645, 0.143, 2)
        a = n * 2.78 + Y * 3.73
        m.span(a, a + Y * 1.41, 0.118, 23)
        a = n * 2.97 + Y * 9.82 + u * 0.769
        m.span(a, a + Y * 1.63 + n * 0.3, 0.286, 3)
    m = Block("merlon", 1, 318)
    m.lathe([(-0.12, 3.44), (0.43, 3.61), (0.77, 3.52), (0.81, 2.32)], [3, 14, 2], 8)
    for j in range(12):
        d = direction(TAU * j / 12)
        a = d * 3.16 + Y * 0.67
        m.span(a, a + Y * 1.26, 0.704, 3, 1.14)
        m.span(a + Y * 1.26, a + Y * 1.46, 0.783, 14)
    m = Block("rampart", 1, 270)
    m.box(-Y * 2, 9.6, 10.0, 1.15, 3, 1.03, 2.4)
    for h in [0.25, 5.35, 7.92]:
        m.box(Y * h, 9.68, 0.258, 1.45, 14, 0.94, 1.68)
    for j in range(-3, 4):
        m.box(X * 1.399 * j + Y * 8.1, 0.91, 0.98, 1.23, 3, 1.17)
        m.box(X * 1.399 * j + Y * 9.01, 1.04, 0.162, 1.38, 14)
        for side in [-1, 1]:
            p = X * 1.399 * j + Z * 0.652 * side
            m.box(p + Y * 5.74, 0.114, 1.57, 0.214, 23)
            if j % 2:
                m.box(p, 0.561, 5.64, 0.59, 2, 1.16, 1.65)
                m.box(p + Y * 4.33, 0.71, 0.261, 0.64, 14)
    # A clear 5 m passage between paired, layered lancets.
    m = Block("arcade", 1, 301)
    for side in [-1, 1]:
        p = X * 2.97 * side
        m.box(p - Y * 2.0, 1.0, 6.42, 1.63, 3, 1.27, 1.42)
        for h in [0.21, 3.61, 4.1]:
            m.box(p + Y * h, 1.29, 0.234, 1.83, 14)
        for s in [-1, 1]:
            a = p + Z * 0.805 * s
            m.span(a - Y * 0.6, a + Y * 4.18, 0.213, 2, 1.27, 6)
        for i in range(7):

            def crown(t):
                return V(side * 2.94 * (1 - t * t), 4.3 + 3.88 * t, 0)

            a, b = crown(i / 7), crown((i + 1) / 7)
            for k in [-1, 0, 1]:
                m.span(
                    a + Z * 0.62 * k,
                    b + Z * 0.62 * k,
                    0.464 if k else 0.66,
                    3 if k == 0 else (14 if i % 3 == 0 else 2),
                    1.12,
                    5,
                )
    m.box(Y * 7.65, 0.887, 1.13, 2.05, 14)
    m.box(Y * 8.38, 0.517, 0.82, 0.651, 3)
    m.lathe([(9.18, 0.561), (10.69, 0.0)], 15, 4)
    m = Block("gateway", 1, 126)
    m.box(V(0, -0.26, -0.19), 3.54, 4.02, 0.54, 23)
    pane(m, Z * 0.092, X, 2.77, 3.59, 22)
    for s in [-1, 1]:
        p = X * s * 1.57 + Z * 0.153
        m.box(p - 0.44 * Y, 0.34, 4.12, 0.57, 2)
        for h in [0.074, 0.41, 2.86, 3.34]:
            m.box(p + Y * h, 0.46, 0.16, 0.67, 14)
        m.span(p + Y * 3.52, Y * 4.49 + Z * 0.153, 0.316, 3, 1.41)
        m.box(X * s * 0.161 + Z * 0.172 + Y * 1.44, 0.143, 0.372, 0.129, 15)
    m.box(Z * 0.181 + Y * 3.423, 0.59, 0.62, 0.44, 15)
    m.lathe([(3.79, 0.27), (4.11, 0.0)], 15, 4, Z * 0.261)
    m = Block("pillar", 1, 176)
    m.lathe(
        [
            (-1, 0.58),
            (0.21, 0.58),
            (0.29, 0.51),
            (0.66, 0.46),
            (0.73, 0.54),
            (0.92, 0.391),
            (4.64, 0.34),
            (4.91, 0.54),
            (5.12, 0.57),
            (5.32, 0.44),
            (5.67, 0.649),
            (5.92, 0.69),
        ],
        [3, 14, 2, 14, 2, 3, 14, 15, 3, 14, 3],
        6,
    )
    for j in range(7):
        d = direction(TAU * j / 7)
        m.span(d * 0.372 + Y * 0.91, d * 0.328 + Y * 4.78, 0.068, 14, 1.03)
    m = Block("window", 1, 208)
    m.box(-Z * 0.15, 2.98, 6.2, 0.32, 23)
    pane(m, Z * 0.025, X, 2.81, 6.11, 18, 1.42)
    for j in range(3):
        m.box(X * (j - 1) * 0.754 + Z * 0.067, 0.097, 6.19, 0.187, 26)
    for h in [0.1, 1.82, 4.19, 5.99]:
        m.box(Y * h + Z * 0.066, 2.98, 0.12, 0.185, 26)
    for s in [-1, 1]:
        p = X * s * 1.51
        m.box(p, 0.26, 6.36, 0.47, 14)
        m.span(p + Y * 6.19, Y * 7.73, 0.241, 14)
        m.box(p + Y * 6.16, 0.412, 0.41, 0.58, 15)
    m = Block("rosette", 1, 171)
    for j in range(16):
        a, b = [V(sin(i * pi / 8), cos(i * pi / 8), 0) for i in [j, j + 1]]
        m.q([a * 2.83, b * 2.83, b * 0.23, a * 0.23], 18, 1.47)
        m.span(a * 2.81, b * 2.81, 0.34, 14, 1.13)
        m.span(a * 1.66 + Z * 0.13, b * 1.66 + Z * 0.13, 0.096, 15)
        m.span(a * 0.48 + Z * 0.09, a * 2.82 + Z * 0.09, 0.13, 3, 1.22)
    m.box(-0.46 * Y, 1.0, 0.97, 0.42, 15)


def street():
    for variant in range(3):
        m = Block("gable" + str(variant), 1, 213)
        h = 3.21 + variant * 0.64
        m.box(-Y * 1.76, 8, 1.99, 6, 13, 0.84, 1.47)
        m.box(Y * 0.22, 8, h - 0.22, 6, 4 if variant != 1 else 1, 1.07, 1.83)
        for s in [-1, 1]:
            a = Z * s * 3.036
            m.q([a - X * 4 + Y * h, a + Y * (h + 3.68), a + Y * (h + 3.68), a + X * 4 + Y * h], 4, 0.89)
            for k in range(-2, 3):
                b = X * k * 1.966 + a
                m.box(b, 0.16, h + 3.66 - abs(k) * 1.82, 0.16, 26)
                if k != 0:
                    p = b + Y * h
                    m.span(p, p - X * 1.966 * (1 if k > 0 else -1) + Y * 0.94, 0.123, 26)
            for y in [0.19, h - 0.12, h + 0.16]:
                m.box(a + Y * y, 8.29, 0.16, 0.25, 26)
            pane(m, a + Z * 0.11 * s + Y * 0.21, X, 1.65, 2.56, 22)
            for i in [-1, 1]:
                b = a + X * 2.799 * i + Y * 1.43
                pane(m, b + Z * 0.094 * s, X, 1.216, 1.23, 16 if i == 1 else 17)
                for k in [0, 1.18]:
                    m.box(b + Y * k, 1.47, 0.135, 0.526, 24)
                for k in [-1, 1]:
                    m.box(b + 0.646 * X * k, 0.162, 1.25, 0.263, 26)
            pane(m, a + Z * 0.126 * s + Y * (h + 0.76), X, 1.46, 1.53, 17)
            m.box(a + Y * (h + 0.61), 1.65, 0.166, 0.44, 25)
            m.box(X * 3.996 * s + Y * h, 0.263, 0.218, 6.56, 26)
            for i in range(3):
                b = X * 4.021 * s + Z * (i - 1) * 1.93
                m.box(b, 0.13, h, 0.167, 26)
                for k in [-1, 1]:
                    p = b + 0.88 * Z * k
                    if abs(p[2]) < 2:
                        pane(m, p + X * 0.072 * s + Y * 1.12, Z, 0.97, 1.38, 16)
                        m.box(p + Y * 1.03, 0.34, 0.111, 1.22, 24)
            m.span(X * 4.47 * s + Y * (h - 0.45) + Z * 3.67, Y * (h + 3.85) + Z * 3.67, 0.148, 26)
            for z in [-3.52, 3.52]:
                a = Y * (h + 3.78) + Z * z
                b = X * 4.44 * s + Y * (h - 0.372) + Z * z
                m.span(a, b, 0.163, 24)
                m.span(b - X * s * 0.8, b - Y * 0.78 - X * s * 0.39, 0.097, 26)
            a = Y * (h + 3.76)
            b = X * 4.47 * s + Y * (h - 0.327)
            for dh in [0, 0.083]:
                m.q(
                    [a + Z * 3.58 + Y * dh, a - Z * 3.58 + Y * dh, b - Z * 3.58 + Y * dh, b + Z * 3.58 + Y * dh],
                    8 if variant == 2 else 7,
                    0.82 + 0.22 * s,
                    (2.57, 1.79),
                )
        m.box(Y * (h + 3.72), 0.24, 0.178, 7.56, 26)
        m.box(V(2.0, h + 1.43, -1.4), 0.925, 2.75, 0.95, 13)
        m.box(V(2.0, h + 4.04, -1.4), 1.148, 0.331, 1.18, 2)
    m = Block("cask", 1, 80)
    m.lathe(
        [
            (-0.09, 0.37),
            (0.04, 0.39),
            (0.158, 0.43),
            (0.27, 0.432),
            (0.57, 0.473),
            (0.915, 0.431),
            (1.011, 0.424),
            (1.121, 0.388),
            (1.156, 0.403),
        ],
        [26, 24, 23, 24, 24, 23, 24, 26],
        6,
    )
    m.lathe([(1.148, 0.356), (1.163, 0.348)], 25, 6)
    m.lathe([(1.154, 0.065), (1.216, 0.061)], 15, 4, X * 0.218)
    for k in range(2):
        m = Block("awning" + str(k), 1, 121)
        for s in [-1, 1]:
            for r in [-1, 1]:
                a = X * 2.19 * s + Z * 1.41 * r
                m.box(a - Y * 0.49, 0.136, 3.21, 0.149, 24)
                m.span(a + Y * 2.271, a + Y * 2.69 - X * s * 0.471, 0.094, 24)
                m.box(a + Y * 2.635, 0.212, 0.19, 0.225, 15)
            m.box(Y * 2.64 + Z * 1.44 * s, 4.871, 0.161, 0.189, 26)
        for i in range(12):
            p = X * (i - 5.5) * 0.417
            cloth = (27 if k == 0 else 21) if i % 2 else 4
            m.box(p + Y * 2.537 + Z * 1.719, 0.42, 0.21 + 0.093 * (i % 2), 0.068, cloth, 1.35)
            for side in [-1, 1]:
                a, b = p + Y * 3.59, p + Y * 2.721 + Z * 1.76 * side
                for dy in [0, 0.046]:
                    m.q(
                        [a - X * 0.21 + Y * dy, a + X * 0.21 + Y * dy, b + X * 0.21 + Y * dy, b - X * 0.21 + Y * dy],
                        cloth,
                        1.262,
                    )
    m = Block("counter", 1, 74)
    m.box(-Y * 0.09, 3.68, 0.93, 0.811, 25)
    for h in [0.046, 0.813]:
        m.box(Y * h, 3.85, 0.138, 0.911, 26)
    for k in range(-2, 3):
        m.box(X * k * 0.813 + Z * 0.412, 0.094, 0.914, 0.11, 24)
    m.box(Y * 0.946, 3.89, 0.056, 0.95, 6, 1.3)
    for j in range(-2, 3):
        p = X * j * 0.671 + Y * 1.002 - Z * 0.12
        m.lathe([(0, 0.144), (0.04, 0.156), (0.239, 0.139), (0.254, 0.157)], [23, 42 if j == 1 else 24, 15], 4, p)
        for i in range(4):
            a = p + direction(TAU * i / 4) * 0.138 + Z * 0.292
            if j < 0:
                m.lathe(
                    [(0, 0.073), (0.162, 0.085), (0.199, 0.038), (0.29, 0.034), (0.31, 0.055)], [30, 30, 23, 15], 4, a
                )
            else:
                m.lathe(
                    [(0, 0.06), (0.09, 0.101), (0.16, 0.076), (0.183, 0.024)],
                    [27, 27, 15] if j == 0 else [15, 15, 26],
                    3,
                    a,
                )
    m = Block("bookcase", 1, 72)
    m.box(-Z * 0.097, 2.25, 3.326, 0.313, 26)
    for s in [-1, 1]:
        m.box(X * 1.077 * s, 0.147, 3.49, 0.68, 25)
    for i in range(6):
        a = Y * i * 0.561
        m.box(a, 2.32, 0.117, 0.66, 24)
        for j in range(12):
            b = a + X * (j - 5.51) * 0.158 + Z * 0.149 + Y * 0.104
            h = 0.31 + 0.131 * abs(sin(11.2 * j + 1.9 * i))
            m.box(b, 0.147, h, 0.281, [27, 25, 30, 23, 24, 31][(j * 5 + i) % 6])
            m.box(b + Y * h * 0.79 + Z * 0.144, 0.125, 0.041, 0.032, 15)


def curios():
    m = Effigy("orrery", 8, 205)
    m.layers(
        [
            (-0.36, 1.82, 1.82),
            (0.26, 2.13, 2.13),
            (0.51, 1.88, 1.88),
            (0.78, 1.33, 1.33),
            (1.82, 0.81, 0.81),
            (2.31, 0.42, 0.42),
        ],
        [COAL, BRONZE, COAL, BRONZE, GILT],
        12,
    )
    m.stone(Y * 4.16, 0.84, 1.09, 0.84, TEAR, 12)
    for j in range(4):
        n = direction(j * 1.01)
        u = unit(Y * 0.93 + n * (j - 1.62))
        v = direction(j * 1.01 + pi / 2)

        def arc(t):
            return Y * 4.16 + (u * cos(t) + v * sin(t)) * (1.54 + 0.27 * j)

        for i in range(24):
            p = arc(i * TAU / 24)
            m.span(p, arc((i + 1) * TAU / 24), 0.086, BRONZE if j % 2 else GILT, n=5)
            if i % 6 == 0:
                m.stone(p, 0.213, 0.26, 0.217, WINE if j % 2 else MILK)
    m = Effigy("rune", 8, 126)
    m.layers(
        [
            (-1.1, 0.513, 0.414),
            (0.26, 0.743, 0.591),
            (0.37, 0.694, 0.516),
            (3.12, 0.461, 0.33),
            (3.39, 0.59, 0.499),
            (4.8, 0, 0),
        ],
        [COAL, FROST, "34425b", GILT, "72819a"],
        6,
    )
    for j in range(5):
        p = V(0, 1.02 + 0.35 * j, 0.498 - 0.022 * j)
        m.stone(p, 0.26 if j % 2 else 0.11, 0.243, 0.081, TEAR, 5)
    m = Block("torchpost", 1, 94)
    m.lathe(
        [
            (-0.92, 0.18),
            (0.19, 0.212),
            (0.391, 0.198),
            (0.417, 0.103),
            (2.61, 0.076),
            (2.77, 0.17),
            (2.84, 0.107),
            (3.18, 0),
        ],
        [2, 14, 15, 26, 15, 23, 15],
        4,
    )
    m.box(V(0, 2.62, 0.311), 0.134, 0.124, 0.92, 24)
    m.span(Y * 2.08, Y * 2.611 + Z * 0.474, 0.076, 26)
    m = Block("pit", 1, 85)
    for j in range(10):
        d = direction(j * TAU / 10)
        m.span(d * 0.71 - Y * 0.37, d * 0.71 + Y * (0.24 + 0.082 * (j % 3)), 0.312, 2 if j % 2 else 14)
        m.span(d * 0.57 + Y * 0.18, Y * 0.774 - d * 0.06, 0.128, 40)
    m = Block("obelisk", 1, 183)
    m.lathe(
        [(-1.0, 0.94), (0.31, 1.07), (0.58, 0.83), (0.76, 0.64), (4.13, 0.441), (4.43, 0.529), (6.41, 0)],
        [3, 14, 23, 3, 15, 8],
        4,
    )
    m = Block("sarcophagus", 1, 93)
    m.box(Y * -0.32, 1.29, 0.99, 2.51, 3, 1.07)
    m.box(Y * 0.651, 1.51, 0.21, 2.76, 2)
    for j in [-1, 1]:
        m.box(Y * 0.026 + Z * 0.713 * j, 1.572, 0.856, 0.104, 15)
    m.box(Y * 0.869, 0.16, 0.099, 1.73, 14)
    m.box(Y * 0.873 + Z * 0.41, 0.75, 0.109, 0.161, 14)
    # Repeated hulls for variable-length dungeon surfaces. Avoid stretched
    # bricks by feeding physical tile distances via the UV scale in mode 25.
    for tile in [2, 3, 4, 6, 8, 13, 14, 15, 23, 24, 25, 26, 29, 30, 39]:
        m = Block("ashlar" + str(tile), 25, 309)
        m.box(V(0, 0, 0), 1, 1, 1, tile, 1.11, 1.0)


def make():
    import fair

    fair.make()
    masonry()
    street()
    curios()

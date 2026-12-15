"""A kit of working domestic interiors and small outlying structures.

Origins lie on the floor between the feet; +Z faces the visitor. The doors,
chairs, beds and kitchen stove all have independent footprints in the plan.
"""

from math import cos, sin

from carving import TAU, Block, V, X, Y, Z
from figures import BRONZE, COAL, GILT, MILK, TEAR, WINE, Effigy

WOOD = "67373a"
PINE = "9d5340"
OAK = "431f29"
HONEY = "e59252"
MOSS = "32796a"


def hut():
    m = Block("porch", 1, 84)
    m.box(V(0, -0.33, 0.08), 1.95, 0.434, 0.88, 13)
    m.box(V(0, 0.063, 0.0), 1.816, 2.49, 0.31, 26)
    m.q(
        [
            V(-0.81, 2.52, 0.159),
            V(0.81, 2.52, 0.159),
            V(0.81, 0.082, 0.159),
            V(-0.81, 0.082, 0.159),
        ],
        22,
        1.42,
    )
    for s in [-1, 1]:
        p = X * 0.943 * s
        m.box(p - Y * 0.18, 0.173, 2.984, 0.531, 24)
        m.box(p + Y * 0.714, 0.218, 0.094, 0.592, 23)
        m.span(p + Y * 2.63, V(0, 3.19, 0.14), 0.193, 26)
        m.span(p + Y * 2.07, V(s * 0.88, 2.723, 0.723), 0.126, 26)
        for j in range(5):
            q = p + Z * (0.239 * j - 0.187) + Y * 2.62
            m.span(q, q + X * (-0.956 * s) + Y * 0.564, 0.192, 7)
        for h in [0.78, 2.01]:
            m.box(V(0.57 * s, h, 0.162), 0.568, 0.073, 0.07, 23)
        m.lathe(
            [(1.12, 0.042), (1.16, 0.085), (1.238, 0.026)], 15, 4, V(0.19 * s, 0, 0.236)
        )
    m.box(Y * 2.548, 2.0, 0.157, 0.543, 26)
    m = Block("descent", 1, 105)
    m.box(V(0.0, -2.0, -0.2), 3.916, 5.61, 2.361, 3, 1.13, 1.79)
    for s in [-1, 1]:
        m.box(V(s * 1.822, -1.8, 0.04), 0.69, 5.34, 2.89, 13)
        m.box(V(s * 1.822, 3.34, 0.04), 0.913, 0.414, 3.1, 14)
        m.lathe(
            [(3.68, 0.41), (4.16, 0.376), (4.756, 0.0)],
            [2, 15],
            4,
            V(1.814 * s, 0, 1.075),
        )
        for z in [-0.96, -0.21, 0.54, 1.29]:
            m.span(V(1.98 * s, 3.71, z), V(0.0, 4.69, z), 0.671, 2)
        for j in range(3):
            m.box(
                V(s * (1.91 + j * 0.57), -2.337, -0.41),
                0.693,
                4.912 - j * 0.731,
                0.93,
                3,
            )
    m.box(V(0, 3.424, 0.271), 3.628, 0.462, 2.718, 14)
    m = Block("oven", 1, 45)
    for s in [-1, 1]:
        m.box(X * s * 0.777, 0.39, 1.703, 1.09, 13)
        for h in [0.0, 0.94, 1.55]:
            m.box(X * s * 0.777 + Y * h, 0.531, 0.194, 1.173, 14)
        m.span(V(s * 0.813, 1.641, 0), V(s * 0.37, 2.75, 0), 0.46, 3)
    m.box(Y * 1.67, 1.866, 0.688, 1.076, 13)
    m.box(Y * 1.71, 2.096, 0.171, 1.218, 26)
    m.box(Y * 2.162, 1.191, 0.55, 0.881, 3)
    m.box(Y * 2.41, 0.889, 4.19, 0.771, 13)
    m.box(V(0, 0.08, -0.436), 1.29, 1.63, 0.13, 23, 0.437)
    m.box(Y * (-0.086), 2.0, 0.249, 1.367, 14)
    for j in range(5):
        p = Y * (0.216 + (j % 3) * 0.157) + Z * 0.28
        m.span(
            p + X * 0.511 + Z * (0.157 * sin(j)),
            p - X * 0.59 - Z * (0.211 * sin(j)),
            0.186,
            26,
        )
    m = Block("bench", 1, 57)
    for s in [-1, 1]:
        m.box(X * s * 0.716, 0.195, 0.547, 0.513, 26)
        m.box(V(s * 0.711, 0.21, -0.243), 0.119, 0.856, 0.097, 24)
    m.box(Y * 0.479, 1.947, 0.107, 0.61, 25)
    m.box(V(0, 0.837, -0.251), 1.677, 0.23, 0.117, 26)
    m = Block("well", 1, 128)
    m.lathe(
        [(-2.1, 1.12), (0.5, 1.14), (0.711, 1.27), (0.86, 1.26), (0.897, 1.03)],
        [3, 14, 13, 14],
        10,
    )
    m.lathe([(0.892, 0.918), (0.921, 0.918)], 28, 10)
    for s in [-1, 1]:
        m.box(X * s * 1.067, 0.19, 3.15, 0.24, 26)
        m.span(V(1.12 * s, 2.84, 0), V(0.274 * s, 3.187, 0), 0.127, 24)
        for z in range(-4, 5):
            m.span(V(1.74 * s, 2.86, z * 0.358), V(0, 3.84, z * 0.358), 0.434, 7)
    m.span(V(-1.46, 2.041, 0), V(1.52, 2.041, 0), 0.223, 26)
    m.box(Y * 0.919, 0.047, 1.211, 0.041, 42)
    m.lathe(
        [(-0.01, 0.184), (0.396, 0.241), (0.459, 0.241), (0.46, 0.201)],
        [24, 23, 26],
        6,
        V(0.646, 0.917, 0.56),
    )


def wares():
    for n, cloth in enumerate([MOSS, WINE, "3e4b81"]):
        m = Effigy("cot" + str(n), 8, 55)
        for s in [-1, 1]:
            m.box(Z * s * 1.139, 1.348, 0.79 if s > 0 else 1.04, 0.13, WOOD)
            m.box(X * s * 0.627 + Y * 0.313, 0.109, 0.191, 2.191, OAK)
            for r in [-1, 1]:
                p = Z * s * 1.17 + X * r * 0.652
                m.box(p, 0.114, 0.824 if s > 0 else 1.127, 0.114, PINE)
                m.stone(p + Y * (0.844 if s > 0 else 1.13), 0.093, 0.141, 0.093, HONEY)
        m.box(Y * 0.358, 1.247, 0.256, 2.206, "dbc490")
        m.box(Y * 0.607 - Z * 0.808, 0.96, 0.151, 0.428, MILK)
        m.box(Y * 0.604 + Z * 0.305, 1.471, 0.082, 1.531, cloth)
        for j in range(8):
            z = 1.004 - 0.186 * j
            m.box(V(0, 0.677, z), 1.522, 0.051, 0.184, cloth, 1 - 0.193 * (j % 2))
            if j in (1, 6):
                m.box(V(0, 0.721, z), 1.51, 0.034, 0.046, GILT)
            for s in [-1, 1]:
                m.box(
                    V(s * 0.713, 0.22 + 0.066 * sin(j), z),
                    0.092,
                    0.47 - 0.064 * sin(j),
                    0.184,
                    cloth,
                    1.0 - 0.15 * (j % 3),
                )
        m = Effigy("kilim" + str(n), 8, 57)
        m.box(Y * 0.012, 2.47, 0.021, 3.841, cloth)
        for s in [-1, 1]:
            m.box(X * 1.079 * s + Y * 0.032, 0.049, 0.006, 3.64, HONEY)
            m.box(Z * 1.744 * s + Y * 0.032, 2.241, 0.006, 0.076, GILT)
            for i in range(-9, 10):
                m.box(V(0.128 * i, 0.016, 1.953 * s), 0.079, 0.011, 0.163, MILK)
        for j in [-1, 0, 1]:
            p = V(0, 0.036, 1.03 * j)
            for k in [0, 1, 2]:
                r = 0.472 - k * 0.139
                m.q([p + X * r, p + Z * r, p - X * r, p - Z * r], [GILT, WOOD, TEAR][k])
                p += Y * 0.004
    m = Effigy("loom", 8, 69)
    for s in [-1, 1]:
        a = V(s * 0.811, 0, 0)
        m.box(a, 0.119, 2.53, 0.164, WOOD)
        m.box(a, 0.141, 0.126, 0.993, PINE)
        m.span(a + Y * 0.814, a + Z * 0.48, 0.088, WOOD)
        m.span(a + Y * 0.814, a - Z * 0.48, 0.088, WOOD)
        m.stone(a + Y * 2.54, 0.111, 0.167, 0.111, GILT)
    for j in range(23):
        a = V((j - 11) * 0.062, 0, 0.02)
        m.box(a + Y * 0.49, 0.019, 1.891, 0.024, "dcb191")
        m.box(
            a + Y * 0.41,
            0.063,
            1.529 - 0.136 * (j % 4),
            0.041,
            [MOSS, BRONZE, WINE, GILT, WINE][j % 5],
        )
    for h in (0.43, 2.29, 1.16):
        m.span(V(-0.939, h, 0.087), V(0.939, h, 0.087), 0.129, WOOD, n=7)
    m = Effigy("parchment", 8, 41)
    m.box(Y * 0.004, 0.71, 0.018, 0.493, "ecc67b")
    for k in range(7):
        m.box(
            V(-0.061 + 0.019 * (k % 2), 0.024, k * 0.05 - 0.171),
            0.216 + 0.17 * (k % 3),
            0.004,
            0.016,
            WOOD,
        )
    for s in [-1, 1]:
        m.span(
            V(0.349 * s, 0.056, -0.289), V(0.349 * s, 0.056, 0.289), 0.109, MILK, n=7
        )
    x = V(0.59, 0, -0.153)
    m.layers(
        [
            (0, 0.11, 0.11, x[0], x[2]),
            (0.18, 0.089, 0.086, x[0], x[2]),
            (0.214, 0.049, 0.051, x[0], x[2]),
        ],
        [COAL, BRONZE],
    )
    m.vane(x + Y * 0.132, x + V(0.239, 0.714, 0), 0.087, 0.024, MILK)
    m = Effigy("spice", 8, 53)
    for j in range(11):
        p = X * (j % 4 - 1.5) * 0.296 + Z * (j // 4 - 1) * 0.267
        h = 0.199 + 0.268 * abs(sin(j * 1.23))
        m.lathe(
            [(0, 0.084), (h * 0.63, 0.124), (h * 0.94, 0.073), (h, 0.086)],
            [MOSS if j % 3 else WINE, BRONZE, GILT],
            4,
            p,
        )
        for i in range(3):
            a = p + Y * h
            m.vane(
                a,
                a
                + V(
                    0.112 * (i - 1),
                    0.231 + cos(j * 1.73 + i) * 0.17,
                    0.168 * sin(TAU * i / 3),
                ),
                0.038,
                0.023,
                ["61b875", "cec546", "45a696"][i],
            )


def skep():
    # A plaited, tapered straw hive. Its landing ledge, legs and flight
    # slit distinguish it from the destructible shipping crates at a stall.
    m = Effigy("skep", 8, 64)
    for s in [-1, 1]:
        for t in [-1, 1]:
            m.span(
                V(s * 0.31, -0.132, t * 0.269), V(s * 0.24, 0.37, t * 0.26), 0.082, WOOD
            )
    m.box(Y * 0.301, 0.914, 0.119, 0.927, PINE)
    m.layers(
        [
            (0.42, 0.432, 0.43),
            (0.65, 0.469, 0.454),
            (0.86, 0.439, 0.427),
            (1.115, 0.33, 0.32),
            (1.216, 0.18, 0.17),
            (1.274, 0, 0),
        ],
        [HONEY, "e4a94e", "edbd68", "f3d179", MILK],
        10,
    )
    for i in range(9):
        a = V(sin(TAU * i / 9), 0.0, cos(TAU * i / 9))
        m.vane(a * 0.437 + 0.42 * Y, a * 0.439 + 0.952 * Y, 0.022, 0.032, BRONZE)
        m.vane(a * 0.42 + 0.946 * Y, a * 0.106 + 1.256 * Y, 0.021, 0.026, BRONZE)
    m.box(V(0, 0.495, 0.425), 0.192, 0.084, 0.04, COAL)
    m.box(V(0, 0.456, 0.474), 0.271, 0.047, 0.174, WOOD)
    m.span(V(-0.035, 1.228, 0), V(0.048, 1.35, 0.018), 0.056, OAK)


def make():
    hut()
    wares()
    skep()

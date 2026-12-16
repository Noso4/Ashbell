"""The bridge workshop. Relief is cut into the mesh, not painted on a flat face."""

from math import sin, cos
from carving import V, X, Y, Z, direction, TAU
from figures import Effigy, BRONZE, GILT, TEAR, COAL, MILK, WINE, FROST, SILVER, LIGHT

chalk = "d7d4c1"
marble = "94afac"
slate = "38506a"
verdigris = "347a70"


def foot(key):
    m = Effigy(key, 17, 167)
    m.layers(
        [
            (-0.06, 0.215, 0.184),
            (0.018, 0.214, 0.186),
            (0.027, 0.188, 0.167),
            (0.046, 0.173, 0.155),
            (0.067, 0.184, 0.162),
            (0.078, 0.149, 0.126),
        ],
        [slate, chalk, slate, GILT, marble],
        16,
    )
    return m


def angel():
    m = foot("saint")
    # Contrapposto, pleated skirt, cinched waist, cowl and shoulders.
    m.layers(
        [
            (0.06, 0.163, 0.124),
            (0.116, 0.15, 0.115),
            (0.307, 0.114, 0.086, 0.018, 0.0),
            (0.427, 0.098, 0.077, 0.007, 0.0),
            (0.48, 0.087, 0.061),
            (0.515, 0.092, 0.067),
            (0.602, 0.125, 0.092),
            (0.664, 0.144, 0.083),
            (0.701, 0.109, 0.069),
            (0.722, 0.044, 0.048),
        ],
        [slate, marble, marble, marble, BRONZE, FROST, marble, FROST, slate],
        18,
    )
    for j in range(19):
        t = j * TAU / 19
        lines = []
        for y, w, d, b in [
            (0.072, 0.171, 0.136, 0.0),
            (0.171, 0.146, 0.105, 0.02),
            (0.324, 0.113, 0.09, 0.04),
            (0.469, 0.088, 0.061, -0.02),
        ]:
            a = t + b + 0.083 * sin(9 * t + y * 7)
            lines.append(
                V(
                    sin(a) * w + 0.016 * sin((y - 0.06) * 7.6),
                    y,
                    cos(a) * d + 0.014 * sin(t * 5),
                )
            )
        m.cord(
            lines,
            [0.016, 0.013, 0.009],
            [marble, slate, FROST, chalk, marble][j % 5],
            6,
        )
    m.layers([(0.675, 0.057, 0.054), (0.76, 0.037, 0.039)], marble, 12)
    m.layers(
        [
            (0.682, 0.12, 0.092, 0, -0.047),
            (0.815, 0.092, 0.092, 0, -0.024),
            (0.899, 0.061, 0.052, 0, -0.026),
            (0.927, 0.012, 0.015, 0, -0.03),
        ],
        marble,
        16,
    )
    m.layers(
        [
            (0.729, 0.017, 0.018, 0, 0.108),
            (0.744, 0.038, 0.033, 0, 0.099),
            (0.788, 0.061, 0.054, 0, 0.079),
            (0.822, 0.056, 0.055, 0, 0.074),
            (0.862, 0.043, 0.045, 0, 0.057),
            (0.876, 0.016, 0.024, 0, 0.054),
        ],
        chalk,
        16,
    )
    # Slightly bowed, closed eyes beneath lowered lids. A carved leaf crown.
    m.vane((0, 0.812, 0.129), (0, 0.766, 0.146), 0.01, 0.011, FROST)
    m.vane((-0.016, 0.754, 0.133), (0.016, 0.754, 0.133), 0.004, 0.006, slate)
    m.stone(V(0, 0.854, 0.107), 0.012, 0.028, 0.01, TEAR, 7)
    for s in [-1, 1]:

        def a(x, y, z):
            return V(s * x, y, z)

        m.cord(
            [a(0.008, 0.79, 0.131), a(0.026, 0.784, 0.13), a(0.043, 0.791, 0.117)],
            0.0045,
            slate,
            6,
        )
        m.cord(
            [a(0.009, 0.803, 0.13), a(0.026, 0.809, 0.128), a(0.047, 0.801, 0.112)],
            0.005,
            marble,
            6,
        )
        m.cord(
            [a(0.0, 0.844, 0.111), a(0.051, 0.859, 0.091), a(0.083, 0.824, 0.04)],
            0.008,
            GILT,
            6,
        )
        for i in range(4):
            m.vane(
                a(0.015 * i, 0.844, 0.109 - i * 0.006),
                a(0.019 * i, 0.91 - 0.012 * i, 0.081 - i * 0.008),
                0.009,
                0.008,
                MILK,
            )
            row = [
                a(0.026 + i * 0.01, 0.876, 0.064),
                a(0.054 + i * 0.009, 0.826, 0.097 - i * 0.018),
                a(0.060 + i * 0.011, 0.752, 0.093 - i * 0.018),
                a(0.082 + i * 0.012, 0.679, 0.095 - i * 0.024),
                a(0.075 + i * 0.018, 0.645, 0.086 - i * 0.023),
            ]
            m.cord(
                row, [0.012, 0.011, 0.015, 0.009], [slate, marble, FROST, GILT][i], 6
            )
        # Gathered sleeve, forearm, palm and five fingers enclosing a branch.
        m.cord(
            [
                a(0.082, 0.673, 0),
                a(0.143, 0.632, 0.018),
                a(0.142, 0.531, 0.063),
                a(0.109, 0.526, 0.11),
                a(0.042, 0.583, 0.159),
            ],
            [0.051, 0.046, 0.05, 0.039],
            marble,
            9,
        )
        m.cord(
            [a(0.138, 0.538, 0.059), a(0.137, 0.499, 0.109), a(0.07, 0.55, 0.159)],
            [0.026, 0.021],
            slate,
            7,
        )
        for i in range(4):
            m.cord(
                [
                    a(0.13, 0.543 + i * 0.017, 0.081),
                    a(0.096, 0.556 + i * 0.014, 0.139),
                    a(0.045, 0.58 + i * 0.007, 0.178),
                ],
                [0.011, 0.008],
                [chalk, FROST, marble, chalk][i],
                6,
            )
        m.span(a(0.061, 0.566, 0.15), a(0.047, 0.583, 0.16), 0.034, BRONZE, n=8)
        m.stone(a(0.036, 0.597, 0.169), 0.031, 0.028, 0.019, chalk, 8)
        for j in range(4):
            m.span(
                a(0.047, 0.593 + 0.009 * j, 0.17),
                a(0.005, 0.6 + 0.007 * j, 0.184),
                0.0052,
                chalk,
                n=5,
            )
        m.vane(a(0.057, 0.579, 0.172), a(0.019, 0.615, 0.19), 0.011, 0.009, MILK)
        # Raised shoulders, two ranks of overlapping flight feathers; each has a quill.
        m.cord(
            [
                a(0.076, 0.57, -0.067),
                a(0.176, 0.727, -0.122),
                a(0.235, 0.866, -0.141),
                a(0.293, 0.899, -0.134),
            ],
            [0.061, 0.048, 0.036],
            slate,
            8,
        )
        for i in range(13):
            u = i / 12
            root = a(0.124 + 0.126 * u, 0.66 + 0.191 * u, -0.108)
            tip = a(0.204 + 0.19 * u, 0.133 + 0.605 * u**1.61, -0.212 + 0.087 * u)
            bend = (root + tip) * 0.5 + a(0.034, 0.016, 0.007)
            col = [FROST, chalk, marble, chalk][i % 4]
            m.vane(root, bend, 0.031, 0.034, marble)
            m.vane(root * 0.27 + bend * 0.73, tip, 0.031, 0.025, col)
            m.cord(
                [root + Z * 0.022, bend + Z * 0.021, tip * 0.82 + 0.18 * bend],
                [0.005, 0.004],
                slate,
                4,
            )
            for j in range(2):
                b = a(0.124 + 0.094 * u, 0.6 + 0.213 * u, 0.014 - j * 0.056)
                c = a(
                    0.184 + 0.165 * u, 0.403 + 0.388 * u + 0.09 * j, -0.064 - j * 0.011
                )
                m.vane(b, c, 0.032, 0.024, [marble, FROST, chalk][(i + j) % 3])
        for j in range(7):
            u = j / 6
            m.vane(
                a(0.103, 0.644, -0.069),
                a(0.17 + 0.193 * u, 0.99 - 0.116 * u * u, -0.104),
                0.031,
                0.036,
                FROST if j % 2 else chalk,
            )
    m.stone(V(0, 0.66, 0.154), 0.028, 0.089, 0.019, GILT, 8)
    m.stone(V(0, 0.655, 0.178), 0.013, 0.05, 0.015, TEAR, 6)


def stag():
    m = foot("hart")
    m.layers(
        [
            (0.066, 0.134, 0.131),
            (0.296, 0.107, 0.106, 0.0, -0.019),
            (0.4, 0.141, 0.137),
            (0.477, 0.121, 0.119),
            (0.595, 0.071, 0.072, 0, 0.046),
            (0.703, 0.088, 0.094, 0, 0.06),
        ],
        [slate, verdigris, marble, verdigris, marble],
        12,
    )
    m.layers(
        [
            (0.573, 0.037, 0.041, 0, 0.194),
            (0.606, 0.057, 0.068, 0.0, 0.157),
            (0.674, 0.083, 0.092, 0.0, 0.124),
            (0.716, 0.047, 0.067, 0.0, 0.091),
        ],
        marble,
        12,
    )
    m.stone(V(0, 0.61, 0.222), 0.038, 0.021, 0.032, slate, 8)
    for s in [-1, 1]:

        def a(x, y, z):
            return V(s * x, y, z)

        m.cord(
            [a(0.09, 0.397, 0.049), a(0.093, 0.226, 0.092), a(0.087, 0.08, 0.11)],
            [0.034, 0.024],
            chalk,
            7,
        )
        m.stone(a(0.067, 0.669, 0.164), 0.017, 0.014, 0.018, GILT, 6)
        m.vane(a(0.06, 0.688, 0.056), a(0.204, 0.743, 0.007), 0.034, 0.044, verdigris)
        q = [
            a(0.041, 0.706, 0.104),
            a(0.135, 0.77, 0.056),
            a(0.213, 0.844, 0.086),
            a(0.246, 0.94, -0.019),
            a(0.259, 0.998, -0.038),
        ]
        m.cord(q, [0.027, 0.021, 0.017, 0.009], BRONZE, 7)
        for j in range(3):
            p = q[1 + j]
            m.vane(p, p + a(-0.083, 0.157 - j * 0.021, 0.048), 0.017, 0.012, GILT)
            m.vane(p, p + a(0.083, 0.022 + j * 0.022, -0.031), 0.017, 0.012, MILK)
        for i in range(8):
            m.vane(
                a(0.107, 0.485, 0.036),
                a(0.013 * i, 0.258 + 0.019 * i, 0.16),
                0.03,
                0.018,
                [slate, chalk, marble][i % 3],
            )


def heron():
    m = foot("heron")
    m.layers(
        [(0.072, 0.14, 0.115), (0.272, 0.078, 0.071), (0.31, 0.108, 0.107)],
        [SILVER, BRONZE],
        10,
    )
    for s in [-1, 1]:
        m.cord(
            [
                V(s * 0.063, 0.278, 0),
                V(s * 0.051, 0.456, -0.026),
                V(s * 0.047, 0.564, 0.026),
            ],
            0.014,
            BRONZE,
            6,
        )
        for i in range(6):
            m.vane(
                (s * 0.038, 0.615, 0),
                (s * (0.133 - i * 0.014), 0.31 + i * 0.02, -0.206),
                0.032,
                0.044,
                [slate, marble][i % 2],
            )
    m.layers(
        [
            (0.468, 0.053, 0.072),
            (0.525, 0.114, 0.159),
            (0.61, 0.09, 0.121),
            (0.653, 0.049, 0.072),
        ],
        chalk,
        14,
    )
    m.cord(
        [
            V(0.0, 0.585, 0.092),
            V(0.074, 0.656, 0.085),
            V(0.108, 0.733, 0),
            V(0.077, 0.796, -0.032),
            V(-0.028, 0.865, 0.044),
            V(-0.055, 0.906, 0.074),
        ],
        [0.056, 0.038, 0.027, 0.031, 0.028],
        marble,
        10,
    )
    m.stone(V(-0.056, 0.913, 0.078), 0.054, 0.051, 0.083, chalk, 10)
    m.stone(V(-0.102, 0.915, 0.107), 0.013, 0.012, 0.017, slate)
    m.vane((-0.062, 0.917, 0.114), (-0.202, 0.764, 0.323), 0.028, 0.023, BRONZE)
    for i in range(5):
        m.vane(
            (-0.041, 0.928, 0.061),
            (0.034 + 0.019 * i, 0.971 - i * 0.004, -0.127),
            0.019,
            0.014,
            slate,
        )
    for s in [-1, 1]:
        for i in range(4):
            m.vane(
                (s * 0.113, 0.06, 0.049),
                (s * (0.154 + i * 0.026), 0.436 - i * 0.081, 0.07),
                0.028,
                0.018,
                verdigris,
            )


def reliquary():
    m = foot("script")
    m.layers(
        [
            (0.067, 0.151, 0.121),
            (0.159, 0.112, 0.096),
            (0.237, 0.087, 0.087),
            (0.547, 0.081, 0.081),
            (0.591, 0.118, 0.102),
            (0.669, 0.141, 0.13),
        ],
        [marble, BRONZE, slate, GILT, marble],
        10,
    )
    for s in [-1, 1]:
        for j in range(6):
            a = V(0, 0.627, 0.13 + 0.005 * j)
            b = V(0.197 * s, 0.672 + 0.008 * j, 0.124)
            m.q(
                [a, b, b + Y * 0.275 - Z * 0.113, a + Y * 0.289 - Z * 0.113],
                BRONZE if not j else [MILK, chalk][j % 2],
            )
        for j in range(5):
            a = V(0.039 * s, 0.73 + j * 0.033, 0.149 - j * 0.014)
            m.span(a, a + V(0.117 * s, 0.038, 0), 0.004, WINE)
        m.vane((0.145 * s, 0.26, 0), (0.17 * s, 0.671, 0), 0.023, 0.047, GILT)
    m.stone(Y * 0.914, 0.039, 0.1, 0.04, TEAR, 8)


def weather_vanes():
    # Former monumental sites have a wind-bent tree of amber, an eyrie,
    # stained glass gables or pennants hanging from an actual crossbeam.
    m = Effigy("amberwood", 17, 205)
    m.layers(
        [
            (-0.21, 1.43, 1.26),
            (0.32, 1.621, 1.4),
            (0.61, 1.311, 1.106),
            (1.13, 0.612, 0.781),
            (2.16, 0.427, 0.461, 0.09, 0),
            (3.84, 0.297, 0.209, -0.29, 0.11),
            (5.1, 0.131, 0.142, 0.38, 0.12),
        ],
        [slate, BRONZE, slate, BRONZE, verdigris, BRONZE],
        12,
    )
    for j in range(11):
        v = direction(j * 2.4)
        r = 3.81 - 0.162 * j
        root = Y * (1.86 + j * 0.233) - X * 0.114
        a, b, c = [
            root + v * r * t + Y * (1.11 * t + dy) + X * 0.47 * t
            for t, dy in [(0.361, 0.53), (0.79, 0.29), (1.0, 0.88)]
        ]
        m.cord([root, a, b, c], [0.211, 0.153, 0.068], BRONZE, 7)
        for i, p in enumerate([a, b, c]):
            u = p + Y * (0.42 + 0.21 * cos(i + j)) + direction(i * 2 + j) * 0.71
            m.span(p, u, 0.048, BRONZE)
            for k in range(4):
                m.vane(
                    u,
                    u
                    + Y * (0.73 + 0.41 * sin(i * j + k))
                    + direction(k * 1.53) * 0.455,
                    0.152,
                    0.119,
                    [GILT, WINE, "df633d", TEAR][(i + 3 * j) % 4],
                )
            m.stone(p - Y * 0.327, 0.101, 0.419, 0.093, LIGHT)
    m = Effigy("lancets", 8, 154)
    for j in range(-2, 3):
        h = 6.7 - abs(j) * 1.41
        p = X * (0.88 * j)
        m.layers(
            [
                (-0.31, 0.472, 0.512, p[0], 0.0),
                (0.364, 0.467, 0.471, p[0], 0.0),
                (h * 0.67, 0.391, 0.357, p[0], 0.0),
                (h - 0.1, 0.071, 0.059, p[0], 0.0),
                (h, 0.0, 0.0, p[0], 0),
            ],
            [slate, SILVER, BRONZE, GILT],
            6,
        )
        for sign in [-1, 1]:
            m.vane(
                p + Z * sign * 0.36 + Y * 0.65,
                p + Z * sign * 0.367 + Y * (h * 0.748),
                0.197,
                0.187,
                TEAR if j % 2 else LIGHT,
            )
            m.span(p + Y * (h - 0.65), p + Y * (h + 0.293), 0.039, GILT)
    m = Effigy("falcon", 17, 154)
    m.layers(
        [
            (-0.3, 0.831, 0.69),
            (0.441, 0.884, 0.79),
            (0.713, 0.527, 0.519),
            (2.921, 0.227, 0.37),
        ],
        [slate, BRONZE, verdigris],
        10,
    )
    m.stone(Y * 3.136, 0.841, 1.31, 0.763, BRONZE, 12)
    m.stone(V(0, 4.19, 0.37), 0.54, 0.58, 0.853, chalk, 10)
    m.vane((0, 4.161, 0.731), (0, 3.87, 1.59), 0.31, 0.31, GILT)
    for s in [-1, 1]:
        m.stone(V(0.396 * s, 4.311, 0.743), 0.113, 0.106, 0.113, slate)
        m.span(V(0, 2.77, 0.0), V(1.694 * s, 4.125, 0.0), 0.29, BRONZE, n=7)
        for j in range(10):
            m.vane(
                (s * (0.343 + 0.127 * j), 2.913 + 0.118 * j, 0.071),
                (s * (2.02 + j * 0.18), 2.014 + 0.462 * j, -0.21),
                0.257,
                0.194,
                [verdigris, BRONZE, GILT][j % 3],
            )
    m = Effigy("haul", 8, 112)
    for s in [-1, 1]:
        m.span(X * s + Y * 8.7, X * s + Y * 5.35, 0.061, BRONZE)
        m.stone(V(s, 5.81, 0), 0.34, 0.77, 0.32, GILT, 7)
    m.span(V(-1.66, 7.61, 0), V(1.66, 7.61, 0), 0.311, BRONZE, n=6)
    m = Effigy("signal", 8, 129)
    for j in range(-1, 2):
        u = X * j * 0.161
        m.vane(
            u + Y * 0.02 * u[0] ** 2,
            u + Y * (1.09 - 0.26 * abs(j)),
            0.13,
            0.118,
            TEAR if not j else GILT,
        )
        m.vane(u + Z * 0.089 + Y * 0.246, u + Y * 0.77 + Z * 0.091, 0.031, 0.046, LIGHT)


def make():
    angel()
    stag()
    heron()
    reliquary()
    weather_vanes()

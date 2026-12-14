"""Veyran miniature theatre. +Z is forward and Y=0 the sole of the boot.

Each part is a solid. Its faces carry a flat ink and the joint which owns it.
Rig in world.gdshader: chest 0, arms ±1, boots ±2, hood 3, wings ±4,
hem 5, lower lip 6. All figures of one pose share a material, not geometry or a bearing.
"""

from math import sin, cos, pi
from functools import lru_cache
from carving import V, X, Y, Z, TAU, Block, direction, unit
from townsfolk import swatch, livery
import numpy as np


@lru_cache(None)
def rgb(code):
    return np.array(tuple(bytes.fromhex(code.strip("#")))) / 255


class Effigy(Block):
    joint = 0

    def q(self, points, k, shade=1, uv=None):
        r, g, b = np.minimum(1, rgb(k) * shade)
        self.faces.append((points, [(r, g)] * 4, [(b, self.joint)] * 4))

    def layers(self, rows, colors, n=8):
        """Rings (height, half width, half depth, offset x,z) joined over flat facets."""
        rings = []
        for y, w, d, *rest in rows:
            x, z = rest or (0, 0)
            rings.append([V(x + sin((i + 0.5) * TAU / n) * w, y, z + cos((i + 0.5) * TAU / n) * d) for i in range(n)])
        for j, (a, b) in enumerate(zip(rings, rings[1:])):
            k = colors[j] if isinstance(colors, list) else colors
            for i in range(n):
                shade = [1.13, 1.04, 0.84, 0.72, 0.69, 0.76, 0.89, 1.09][round((i + 1) * 8 / n) % 8]
                self.q([a[i - 1], a[i], b[i], b[i - 1]], k, shade)
        for h, v in [(0, 0.59), (-1, 1.16)]:
            if not rows[h][1]:
                continue
            k = colors[h] if isinstance(colors, list) else colors
            r = rings[h]
            for i in range(1, n - 1, 2):
                self.q([r[0], r[i], r[i + 1], r[(i + 2) % n]], k, v)

    def stone(self, p, w, h, d, k, n=5):
        # Join the poles across each equatorial edge. Two triangles per
        # segment, not two quads with half their triangles degenerate.
        belt = [p + direction((i + 0.5) * TAU / n) * V(w, 0, d) for i in range(n)]
        for i in range(n):
            shade = [1.13, 1.04, 0.84, 0.72, 0.69, 0.76, 0.89, 1.09][round((i + 1) * 8 / n) % 8]
            self.q([belt[i - 1], p - Y * h, belt[i], p + Y * h], k, shade)

    def cord(self, ridge, r, c, n=4):
        for i, (a, b) in enumerate(zip(ridge, ridge[1:])):
            self.span(V(*a), V(*b), r[i] if isinstance(r, list) else r, c, n=n)

    def vane(self, a, b, w, d, c):
        # A feather with two faces and a narrow spine. No alpha test.
        a, b = V(*a), V(*b)
        axis = unit(b - a)
        r = unit(np.cross(Z if abs(axis[2]) < 0.98 else Y, axis))
        s = unit(np.cross(axis, r)) * d
        r *= w
        p = a + (b - a) * 0.42
        ring = [p + r, p + s, p - r, p - s]
        for i in range(4):
            self.q([ring[i - 1], a, ring[i], b], c, [0.76, 1.14, 0.95, 0.68][i])


COAL = "141126"
TEAR = "56ede4"
GILT = "f1b75d"
LIGHT = "ffebae"
BRONZE = "a36434"
BOOT = "442333"
WINE = "8a2534"
MOSS = "28714b"
RUST = "cc633b"
FROST = "abbfcd"
SILVER = "4d617b"
MILK = "dfc994"


def keepsake(figure, key, dye):
    """A real prop, not a decal. Model it once at rest on the memorial.
    Bake the same facets into the living figure's left hand or belt so that
    the object animates with its owner, without another draw call per person.
    """
    m = Effigy("mark_" + key, 8, 54)
    hand = key in ("roadkeeper", "mint", "cherry", "dove", "host_baker", "roan", "toma")
    if key == "roadkeeper":
        m.layers(
            [
                (0, 0.103, 0.103),
                (0.029, 0.119, 0.119),
                (0.048, 0.091, 0.091),
                (0.207, 0.099, 0.099),
                (0.233, 0.126, 0.126),
                (0.299, 0.036, 0.036),
                (0.322, 0.022, 0.022),
            ],
            [BOOT, BRONZE, "ffda63", GILT, BRONZE, WINE],
            6,
        )
        for j in range(6):
            d = direction((j + 0.5) * TAU / 6)
            m.span(d * 0.092 + Y * 0.037, d * 0.106 + Y * 0.218, 0.012, BOOT)
        m.cord([(-0.064, 0.264, 0), (-0.042, 0.374, 0), (0.042, 0.374, 0), (0.064, 0.264, 0)], 0.014, BRONZE)
    elif key in ("dove", "host_baker", "toma"):
        m.layers(
            [(0, 0.11, 0.059), (0.091, 0.162, 0.121), (0.16, 0.127, 0.088), (0.185, 0.086, 0.04)],
            [dye, "bf6534", "dc8746"],
        )
        for j in (-1, 0, 1):
            m.vane((j * 0.072 - 0.035, 0.118, 0.113), (j * 0.072 + 0.017, 0.19, -0.013), 0.019, 0.018, MILK)
    elif key in ("cherry", "mint"):
        for i in range(6):
            top = direction(i * 2.41) * 0.092 + Y * (0.229 + (i % 3) * 0.053)
            m.span(Y * 0.01, top, 0.011, MOSS, n=3)
            m.stone(top, 0.052, 0.043, 0.047, ("ec4971", "f5db93", dye)[i % 3])
        m.box(Y * 0.111, 0.105, 0.038, 0.11, dye)
    elif key in ("widow", "enna", "iona", "host_pilot", "ashore", "host_haven"):
        # Set glass, a moonstone or a brass compass with a raised needle.
        m.vane((0, 0, 0), (0, 0.131, 0), 0.036, 0.035, BRONZE)
        m.stone(V(0, 0.151, 0), 0.133, 0.134, 0.061, GILT, 8)
        m.stone(V(0, 0.151, 0.032), 0.108, 0.109, 0.051, "a9f2f7" if key == "widow" else dye, 8)
        if key != "widow":
            m.vane((-0.071, 0.072, 0.071), (0.071, 0.228, 0.071), 0.027, 0.022, LIGHT)
            m.stone(V(0, 0.152, 0.089), 0.023, 0.025, 0.023, WINE)
    elif key in ("watch", "vela", "ram", "fil", "duty", "keeper"):
        m.layers([(0.022, 0.047, 0.026), (0.191, 0.127, 0.04), (0.209, 0.112, 0.045)], [dye, GILT], 6)
        for j in range(5):
            a = j * TAU / 5
            m.vane((0, 0.136, 0.038), (0.107 * sin(a), 0.133 + 0.096 * cos(a), 0.051), 0.024, 0.015, "f8cc76")
        if key == "keeper":
            m.span(V(-0.071, 0.16, 0.058), V(0.063, 0.028, 0.058), 0.018, GILT)
            m.box(V(0.019, 0.018, 0.058), 0.084, 0.027, 0.034, GILT)
    elif key in ("roan", "brin", "kus", "scribe", "miller", "ava", "snail"):
        m.box(Y * 0.006, 0.281, 0.199, 0.064, dye)
        m.box(V(0, 0.027, 0.036), 0.258, 0.162, 0.018, MILK)
        if key == "roan":
            for sign in (-1, 1):
                m.span(V(0.128 * sign, 0.192, 0.041), V(0, 0.076, 0.05), 0.009, BRONZE)
            m.stone(V(0, 0.081, 0.055), 0.039, 0.044, 0.019, WINE, 6)
        else:
            for i in range(3):
                m.box(V(-0.032, 0.05 + i * 0.049, 0.046), 0.101 + 0.031 * i, 0.012, 0.01, BOOT)
            m.box(V(0.084, 0.001, 0.05), 0.035, 0.195, 0.022, WINE)
    else:
        m.layers(
            [
                (0, 0.062, 0.056),
                (0.079, 0.114, 0.091),
                (0.148, 0.092, 0.074),
                (0.187, 0.049, 0.044),
                (0.244, 0.048, 0.045),
            ],
            [BOOT, dye, dye, GILT],
            6,
        )
        m.stone(V(-0.046, 0.117, 0.072), 0.016, 0.032, 0.012, LIGHT)
    top = max(pt[1] for face in m.faces for pt in face[0])
    if hand:
        offset = V(-0.179, 0.394 - top * 0.54, 0.184)
        size = 0.54
    else:
        offset = V(0.071, 0.455 - top * 0.39, 0.145)
        size = 0.39
    for points, ink, aux in m.faces:
        figure.faces.append(([p * size + offset for p in points], ink, [(blue, -1 if hand else 0) for blue, _ in aux]))


def tailor(m, scale, enemy):
    # Refit the medieval patterns to a standing figure. Soles and tips stay
    # put. Belt, elbows, shoulders and jaw have their own fitting points.
    # Fit carried props *with* the hands, including all the moving joints.
    old = [0, 0.216, 0.37, 0.48, 0.536, 0.674, 0.733, 0.772, 0.914, 1.0, 1.25]
    new = [0, 0.229, 0.417, 0.548, 0.609, 0.761, 0.798, 0.856, 0.943, 1.0, 1.23]
    points = np.asarray([f[0] for f in m.faces])
    y = points[..., 1]
    w = np.interp(y, [0.0, 0.3, 0.5, 0.69, 0.754, 1.0], [0.81, 0.74, 0.648, 0.732, 0.632, 0.613])
    if enemy:
        w *= 1.24
    points[..., 0] *= w * scale
    points[..., 2] *= w * (0.98 + 0.07 * (scale - 1))
    points[..., 1] = np.where(y < 0, y, np.interp(y, old, new))
    m.faces = [(points[i], ink, aux) for i, (_, ink, aux) in enumerate(m.faces)]


# The eight new trades use the same pivots, but get their own cuts. Keep
# this list separate from the census of the original thirty-one Veyrans.
PATTERNS = {
    "soroka": (2, (0, 0, 2)),  # a wreath of winter berries
    "goldsmith": (1, (14, 3, 1)),  # amber eyeglasses, turned-up cap
    "leaf": (2, (8, 2, 1)),  # herbs and green glass
    "veil": (5, (7, 4, 2)),  # silver tears and a fan of pins
    "lecturer": (1, (10, 5, 1)),  # a star chart on a violet cap
    "dusk": (3, (6, 3, 2)),  # sabre-winged visor
    "garnet": (3, (11, 1, 0)),  # swept bronze crown
    "tollman": (4, (13, 0, 0)),  # oiled apron, crossed lacings
}


def finery(m, key, coat, hair):
    if key not in PATTERNS:
        return
    m.joint = 0
    clasp = GILT if key not in ("veil", "dusk") else FROST
    if key in ("soroka", "leaf", "tollman"):
        # A laced, leather plastron and squared apron over the skirt.
        bib = "e8c68d" if key == "soroka" else ("925033" if key == "tollman" else "497339")
        m.layers(
            [
                (0.49, 0.112, 0.025, 0, 0.085),
                (0.531, 0.119, 0.029, 0, 0.081),
                (0.648, 0.129, 0.034, 0, 0.089),
                (0.681, 0.119, 0.026, 0, 0.093),
            ],
            [BOOT, "78332b", bib],
            10,
        )
        for side in [-1, 1]:
            m.vane(
                (side * 0.136, 0.724, 0.102),
                (side * 0.039, 0.608, 0.137),
                0.043,
                0.017,
                MILK,
            )
            for j in range(4):
                h = 0.518 + 0.024 * j
                m.span(
                    V(0.039 * side, h, 0.113),
                    V(-0.039 * side, h + 0.023, 0.126),
                    0.0045,
                    clasp,
                )
            m.stone(V(0.108 * side, 0.561, 0.111), 0.012, 0.013, 0.018, BRONZE)
    if key in ("veil", "lecturer", "goldsmith"):
        for i in range(15):
            a = (i - 7) / 7
            m.stone(
                V(0.171 * a, 0.568 + 0.132 * a * a, 0.129 - 0.044 * a * a),
                0.011,
                0.023 if not i % 3 else 0.012,
                0.013,
                clasp,
            )
        m.stone(V(0, 0.545, 0.128), 0.033, 0.051, 0.019, WINE if key == "veil" else TEAR)
    m.joint = 3
    if key in ("soroka", "leaf"):
        for i in range(13):
            d = direction(i * TAU / 13.0)
            v = direction(i * TAU / 13.0 + pi * 0.5)
            root = d * 0.112 + Y * (0.958 - 0.014 * cos(i * 2.418))
            m.vane(
                root - v * 0.058,
                root + v * 0.071 + d * 0.027 + Y * 0.024,
                0.031,
                0.032,
                "2b784a" if i % 2 else "597536",
            )
            m.stone(
                root + d * 0.021 + Y * 0.011,
                0.019,
                0.02,
                0.021,
                "be3333" if key == "soroka" else MILK,
            )
        for side in [-1, 1]:
            for i in range(6):
                x = side * (0.107 + 0.023 * cos(i * 1.24) + 0.008 * sin(i * 2.31))
                m.stone(
                    V(x, 0.867 - 0.041 * i, 0.068 + 0.013 * i),
                    0.026,
                    0.064,
                    0.023,
                    hair[3 + (i % 2)],
                    6,
                )
            m.vane(
                V(0.12 * side, 0.912, 0.076),
                V(0.105 * side, 0.756, 0.108),
                0.021,
                0.027,
                hair[4],
            )
        m.stone(V(0.091, 0.903, 0.079), 0.031, 0.029, 0.031, LIGHT)
        # The raised glasses line on a shopkeeper's apron stays still as
        # her head turns. Each cuff moves with its own forearm.
        for side in [-1, 1]:
            m.joint = side
            m.layers(
                [
                    (0.46, 0.063, 0.054, side * 0.179, 0.091),
                    (0.486, 0.071, 0.063, side * 0.179, 0.077),
                    (0.52, 0.066, 0.056, side * 0.179, 0.038),
                ],
                [MILK, "f4dab3"],
                8,
            )
    elif key in ("lecturer", "goldsmith"):
        m.layers(
            [
                (0.912, 0.151, 0.147),
                (0.923, 0.192, 0.181),
                (0.937, 0.179, 0.18),
                (0.951, 0.124, 0.13),
                (0.996, 0.089, 0.091),
                (1.055, 0.049, 0.063, 0.047, -0.068),
                (1.076, 0.022, 0.027, 0.093, -0.118),
            ],
            [BOOT, clasp, coat[3], coat[1], coat[4], coat[2]],
            12,
        )
        for i in range(7):
            d = direction(i * 0.46 - 1.38)
            m.stone(Y * 0.967 + d * 0.119, 0.009, 0.02, 0.009, LIGHT)
        m.vane(
            (-0.106, 0.93, 0.067),
            (-0.213, 1.17, -0.19),
            0.049,
            0.023,
            "b55237" if key == "goldsmith" else TEAR,
        )
        for i in range(12):
            a, b = [j * pi / 6 for j in (i, i + 1)]
            v = V(0.041, 0.847, 0.134)
            m.span(
                v + 0.035 * (X * cos(a) + Y * sin(a)),
                v + 0.035 * (X * cos(b) + Y * sin(b)),
                0.0047,
                clasp,
            )
        m.cord(
            [
                (0.076, 0.842, 0.135),
                (0.129, 0.79, 0.085),
                (0.123, 0.726, 0.061),
                (0.094, 0.677, 0.1),
            ],
            0.004,
            clasp,
        )
    elif key in ("dusk", "garnet", "veil"):
        for side in [-1, 1]:
            for j in range(3):
                m.vane(
                    (side * 0.083, 0.908, 0.027),
                    (side * (0.15 + 0.029 * j), 1.128 - 0.053 * j, -0.114),
                    0.037,
                    0.024,
                    clasp,
                )
            m.vane(
                (0.125 * side, 0.903, 0.065),
                (0.061 * side, 0.756, 0.133),
                0.039,
                0.014,
                SILVER if key == "dusk" else BRONZE,
            )
            for i in range(4):
                m.stone(
                    V(side * (0.046 + 0.011 * i), 0.843 - 0.016 * i, 0.121),
                    0.006,
                    0.009,
                    0.004,
                    TEAR if key == "veil" else LIGHT,
                )
        m.vane((0, 0.951, 0.131), (0, 0.812, 0.157), 0.027, 0.017, clasp)
    m.joint = 0


def sitter(key, style=0):
    m = Effigy(key, 18, 71)
    keeper = key == "roadkeeper"
    smith = key == "miller"
    bride = key == "widow"
    king = key == "lord"
    shade = key == "revenant"
    enemy = king or shade
    guard = not enemy and style == 3
    long_dress = bride or style in (0, 2, 5)
    beard = smith or (style in (1, 4) and key not in ("roan", "brin"))
    if key in livery or key in PATTERNS:
        cols = swatch(livery[key] if key in livery else PATTERNS[key][1])
        coat, hair, flesh = cols[:7], cols[7:14], cols[14:]
    else:
        coat = (
            "101427 192339 24345b 385483 63769c 8cbac8 cbe1d7"
            if bride
            else "101428 191f31 233c4a 316577 4c9982 9ace9d f0d598"
            if smith
            else "120f21 27172f 431f3b 72233c a1354b dc5336 f78c38"
            if enemy
            else "191026 32152b 702039 ae2935 d84430 f76e34 ffbe59"
        ).split()
        hair = (
            "171429 2b2544 415479 7382a3 acbac7 c5dde1 f8f3dd"
            if not keeper
            else "311229 431823 842533 b04432 db6734 fea83d ffeaaa"
        ).split()
        flesh = (
            "160e23 282042 68547c a386ac dbb7b6 e7d2c7 fce9cf"
            if bride
            else "220d1d 462236 8e4230 b96243 e58958 ffb878 ffd7a7"
        ).split()
    # A different cut, fastener and hair part for each of the sitters.
    cut = sum((k + 1) * ord(c) for k, c in enumerate(key))
    if key in ("enna", "host_tea", "mint", "soroka"):
        hair = "291431 55182e 791d2d a03126 ce4931 ed823d ffce78".split()
    piping = FROST if bride or style == 5 else GILT
    for s in (-1, 1):
        m.joint = s * 2
        x = 0.065 * s if not enemy else 0.096 * s
        # Heel below the datum so a resting boot still meets a sloping road.
        m.layers(
            [
                (-0.021, 0.049, 0.084, x, 0.023),
                (0.026, 0.049, 0.084, x, 0.023),
                (0.07, 0.042, 0.046, x, 0),
                (0.195, 0.05, 0.051, x, 0),
                (0.216, 0.053, 0.052, x, 0),
                (0.452, 0.058, 0.061, x, 0),
            ],
            [COAL, BOOT, BOOT, BRONZE, coat[1]],
            6,
        )
        m.box(V(x, 0.085, 0.042), 0.032, 0.022, 0.011, piping)
    m.joint = 5
    skirt = 0.037 if long_dress else (0.232 if not enemy else 0.154)
    radius = 0.187 if long_dress else 0.155
    m.layers(
        [
            (skirt, radius, 0.129),
            (skirt + 0.028, radius, 0.129),
            (0.36, 0.145, 0.115),
            (0.503, 0.111, 0.086),
        ],
        [coat[4], coat[2], coat[3]],
        12,
    )
    if keeper:
        # The red mantle opens over blue homespun, visible from the road.
        for j in range(6):
            a, b = (j - 3) * 0.244, (j - 2) * 0.244
            low = V(0.214, 0, 0.171)
            high = V(0.147, 0, 0.119)
            p, q = [direction(k) * low + Y * 0.065 for k in (a, b)]
            u, v = [direction(k) * high + Y * 0.448 for k in (a, b)]
            m.q([p, q, v, u], ["26304b", "334468", "47668b"][j % 3])
            m.q([p, q, q + Y * 0.019, p + Y * 0.019], GILT)
            if j < 1 or j == 5:
                m.span(p if j == 0 else q, u if j == 0 else v, 0.009, BRONZE)
    # Gold edging, pleats and apron. The folds wrap all the way around the body.
    for j in range(10):
        if keeper and j in (9, 0, 1):
            continue
        t = j * TAU / 10
        a = direction(t)
        v = a * V(radius, 0, 0.133) + Y * (skirt + 0.014)
        m.vane(a * V(0.114, 0, 0.091) + Y * 0.479, v, 0.024, 0.016, coat[1 if j % 3 == 2 else 3])
        if long_dress:
            m.stone(v + Y * 0.026, 0.01, 0.018, 0.009, piping)
    if style in (1, 2, 4) and not enemy:
        m.layers(
            [
                (skirt + 0.03, 0.096, 0.013, 0, 0.119),
                (0.355, 0.088, 0.018, 0, 0.109),
                (0.49, 0.081, 0.018, 0, 0.078),
            ],
            "ddac77" if style == 2 else "7e4432",
        )
    m.joint = 0
    m.layers(
        [
            (0.452, 0.123, 0.094),
            (0.489, 0.125, 0.097),
            (0.515, 0.119, 0.093),
            (0.648, 0.158, 0.113),
            (0.703, 0.162, 0.107),
            (0.756, 0.068, 0.061),
        ],
        [BOOT, BRONZE, coat[3], coat[4], coat[2]],
    )
    m.box(V(0, 0.456, 0.086), 0.064, 0.05, 0.016, GILT)
    m.box(V(0, 0.465, 0.1), 0.037, 0.028, 0.009, BOOT)
    m.cord([(-0.146, 0.699, 0.068), (0, 0.594, 0.115), (0.101, 0.51, 0.084)], 0.019, BOOT)
    m.layers([(0.694, 0.174, 0.128), (0.736, 0.137, 0.117), (0.757, 0.108, 0.096)], [coat[2], coat[4]], 10)
    for s in (-1, 1):
        m.cord([(0.136 * s, 0.702, 0.078), (0.071 * s, 0.676, 0.103), (0, 0.649, 0.117)], 0.008, piping)
    m.stone(V(0, 0.652, 0.123), 0.041, 0.057, 0.019, piping)
    m.stone(V(0, 0.652, 0.14), 0.024, 0.036, 0.009, TEAR if not enemy else "fd5136")
    if style in [0, 3, 5] or enemy:
        m.joint = 5
        m.layers(
            [
                (0.063 if not enemy else 0.028, 0.207, 0.047, 0, -0.142),
                (0.114, 0.211, 0.053, 0, -0.138),
                (0.477, 0.148, 0.036, 0, -0.11),
                (0.69, 0.179, 0.051, 0, -0.08),
            ],
            [coat[3], coat[1], coat[2]],
        )
        for j in range(-3, 4):
            m.vane(
                (j * 0.036, 0.672, -0.126),
                (j * 0.066, 0.048 + 0.039 * (j % 2), -0.185),
                0.037,
                0.025,
                coat[3 if j % 2 else 2],
            )
        m.stone(V(0, 0.516, -0.155), 0.044, 0.093, 0.011, piping)
        m.stone(V(0, 0.515, -0.168), 0.026, 0.06, 0.01, coat[2])
    else:
        m.box(V(-0.027, 0.361, -0.118), 0.23, 0.202, 0.096, BOOT)
        m.box(V(-0.027, 0.46, -0.125), 0.233, 0.097, 0.109, "914332")
        m.box(V(-0.026, 0.441, -0.189), 0.048, 0.05, 0.02, GILT)
    # Arms have independent joints. A puffed shoulder hides the seam at full extension.
    for s in (-1, 1):
        m.joint = s
        x = 0.165 * s
        out = 0.219 * s if enemy else 0.18 * s
        hand = 0.128 * s if (bride or smith) else 0.179 * s
        forward = 0.137 if not enemy else 0.164
        m.layers(
            [
                (0.42, 0.043, 0.039, hand, forward),
                (0.474, 0.054, 0.046, out, 0.079),
                (0.49, 0.063, 0.054, out, 0.066),
                (0.536, 0.048, 0.047, out, 0.01),
                (0.665, 0.067, 0.073, x, 0),
                (0.713, 0.067, 0.089, x, 0),
                (0.731, 0.031, 0.037, x, 0),
            ],
            [BOOT, piping, coat[4], coat[3], SILVER if guard else coat[2], coat[4]],
            7,
        )
        m.layers(
            [
                (0.37, 0.032, 0.034, hand, forward + 0.023),
                (0.398, 0.041, 0.052, hand, forward + 0.017),
                (0.447, 0.038, 0.046, hand, forward - 0.01),
            ],
            [BOOT, BRONZE] if enemy or guard else [flesh[2], flesh[4]],
            6,
        )
        # Separate fingers curl around a keepsake or open to the listener.
        glove = guard or enemy
        leather = BOOT if glove else flesh[4]
        for j in range(4):
            point = V(hand + (j - 1.5) * 0.016, 0.395, forward + 0.034)
            knuckle = point + V(-s * 0.004, -0.034, 0.011)
            tip = knuckle + V(-s * 0.009, -0.023 + 0.005 * abs(j - 1), -0.009)
            m.span(point, knuckle, 0.011, leather, n=5)
            m.span(knuckle, tip, 0.009, BRONZE if glove else flesh[5], n=5)
        m.vane((hand, 0.421, forward + 0.024), (hand - s * 0.054, 0.38, forward + 0.062), 0.022, 0.02, leather)
        # Wrapped cuffs and three brass buttons stand clear of the sleeves.
        for j in range(3):
            m.stone(V(out + s * 0.005, 0.505 + 0.037 * j, 0.096 - 0.023 * j), 0.009, 0.011, 0.009, piping)
        for j in range(5):
            a = direction(j * TAU / 5)
            m.vane(
                a * V(0.062, 0, 0.072) + V(x, 0.695, 0),
                a * V(0.041, 0, 0.046) + V(out, 0.533, 0.011),
                0.018,
                0.024,
                coat[4 if j % 2 else 3],
            )
        if guard or king:
            m.layers(
                [
                    (0.627, 0.088, 0.09, x, 0),
                    (0.644, 0.092, 0.099, x, 0),
                    (0.735, 0.08, 0.074, x, 0),
                    (0.765, 0.029, 0.044, x, 0),
                ],
                [piping, SILVER if guard else "713435", BRONZE],
                6,
            )
        if enemy:
            for k in range(3):
                m.vane(
                    (hand + 0.025 * (k - 1), 0.39, 0.2),
                    (hand + 0.024 * (k - 1), 0.31 + 0.008 * k, 0.252),
                    0.014,
                    0.011,
                    MILK,
                )
                m.vane(
                    (x, 0.66 + 0.032 * k, 0),
                    ((0.34 - 0.034 * k) * s, 0.74 + 0.065 * k, -0.069),
                    0.059,
                    0.051,
                    [coat[1], coat[3], BRONZE][k],
                )
        elif s > 0 and (style == 5 or smith):
            m.layers(
                [
                    (0.364, 0.052, 0.046, hand, 0.115),
                    (0.365, 0.052, 0.046, hand, 0.115),
                    (0.56, 0.048, 0.043, hand, 0.115),
                ],
                MILK,
                6,
            )
            m.box(V(hand, 0.514, 0.116), 0.105, 0.022, 0.086, WINE)
    # Leather harness, clasp and a back that reads as clearly as the face.
    m.joint = 0
    for sign in (-1, 1):
        m.cord([(sign * 0.117, 0.721, -0.056), (sign * 0.069, 0.632, -0.139), (0, 0.509, -0.156)], 0.011, BRONZE)
        for i in range(5):
            a = sign * (0.428 + 0.184 * i)
            x = direction(a)
            m.vane(
                x * V(0.155, 0, 0.113) + Y * 0.695,
                x * V(0.105, 0, 0.091) + Y * 0.513,
                0.018,
                0.017,
                coat[3 if i % 2 else 2],
            )
        if style in (0, 3, 5) or keeper:
            for k in range(4):
                a = direction(pi + sign * (0.23 + k * 0.311))
                m.vane(
                    V(0, 0.514, -0.175),
                    V(a[0] * 0.117, 0.29 + k * 0.044, -0.189),
                    0.018,
                    0.024,
                    piping if k == 0 else coat[4],
                )
    # Shoulder cape with a turned-back collar; neck visible above it.
    m.layers(
        [(0.713, 0.163, 0.116), (0.734, 0.173, 0.11), (0.754, 0.108, 0.088), (0.758, 0.097, 0.083)],
        [coat[1], coat[3], piping],
        12,
    )
    m.layers(
        [(0.737, 0.052, 0.049), (0.769, 0.054, 0.056), (0.797, 0.051, 0.056, 0, 0.011)],
        [flesh[2], flesh[3]] if not enemy else COAL,
    )
    # Jaw and temples meet along a narrow cheekbone.
    m.joint = 3
    m.layers(
        [
            (0.768, 0.037, 0.039, 0, 0.051),
            (0.78, 0.061, 0.072, 0, 0.032),
            (0.806, 0.081, 0.095, 0, 0.02),
            (0.829, 0.097, 0.103, 0, 0.018),
            (0.849, 0.096, 0.097, 0, 0.016),
            (0.871, 0.094, 0.106, 0, 0.013),
            (0.919, 0.093, 0.108),
            (0.957, 0.069, 0.072),
        ],
        [flesh[3], flesh[4], flesh[5], flesh[4], flesh[3], flesh[5], hair[1]] if not enemy else COAL,
        12,
    )
    if enemy:
        m.layers(
            [
                (0.856, 0.11, 0.105, 0, -0.02),
                (0.943, 0.101, 0.112, 0, -0.021),
                (0.977, 0.063, 0.083, 0, -0.01),
            ],
            [BOOT if king else coat[3], coat[1]],
        )
        for s in (-1, 1):
            m.vane(
                (0.11 * s, 0.907, 0.073),
                (0.064 * s, 0.75, 0.125),
                0.044,
                0.026,
                BRONZE if king else coat[2],
            )
            m.vane((0.125 * s, 0.875, 0.061), (0.039 * s, 0.795, 0.136), 0.038, 0.022, MILK)
            m.vane((0.057 * s, 0.815, 0.112), (0.031 * s, 0.747, 0.173), 0.023, 0.021, "c18750")
            m.vane((0.071 * s, 0.866, 0.124), (0.015 * s, 0.827, 0.144), 0.018, 0.01, "ff451e")
            m.box(V(0.043 * s, 0.843, 0.144), 0.018, 0.018, 0.008, "ffe280")
            if king:
                m.cord(
                    [
                        (0.066 * s, 0.906, -0.039),
                        (0.162 * s, 0.971, -0.014),
                        (0.235 * s, 1.089, -0.078),
                        (0.211 * s, 1.183, -0.106),
                    ],
                    [0.04, 0.034, 0.024],
                    BRONZE,
                    6,
                )
                for j in range(4):
                    x, y, z = [
                        (0.158, 0.969, -0.017),
                        (0.218, 1.071, -0.064),
                        (0.198, 1.044, -0.04),
                        (0.22, 1.139, -0.099),
                    ][j]
                    a, b = [(0.138, 1.13), (0.336, 1.195), (0.323, 1.031), (0.172, 1.25)][j]
                    m.vane((x * s, y, z), (a * s, b, z + 0.064), 0.029, 0.023, GILT)
        m.stone(V(0, 0.806, 0.148), 0.034, 0.076, 0.022, MILK)
        m.stone(V(0, 0.913, 0.10), 0.054, 0.119, 0.043, GILT)
        m.stone(V(0, 0.913, 0.13), 0.023, 0.073, 0.027, "f53328")
    else:
        m.layers(
            [
                (0.735, 0.114, 0.094, 0, -0.056),
                (0.866, 0.111, 0.095, 0, -0.053),
                (0.931, 0.089, 0.086, 0, -0.035),
            ],
            hair[2] if not keeper else coat[3],
        )
        for s in (-1, 1):
            # Each eye sits under a solid upper lid, with an iris, a pupil
            # and a pin of reflected light. The bridge projects in profile.
            eye = (0.038 + (cut % 4) * 0.001) * s
            m.stone(V(eye, 0.843, 0.104), 0.03, 0.017, 0.013, flesh[1], 8)
            m.stone(V(eye, 0.843, 0.11), 0.024, 0.013, 0.009, "ffe7ba", 8)
            m.stone(V(eye * 0.944, 0.843, 0.119), 0.012, 0.012, 0.008, ("0f605a", "65383e", "38506a")[cut % 3], 8)
            m.stone(V(eye * 0.944, 0.844, 0.124), 0.008, 0.01, 0.005, COAL)
            m.stone(V(eye * 0.944 - 0.004, 0.848, 0.129), 0.0036, 0.004, 0.003, "ffffcc")
            m.vane((0.013 * s, 0.85, 0.115), (0.074 * s, 0.855, 0.094), 0.005, 0.008, COAL)
            m.cord(
                [(0.014 * s, 0.864, 0.117), (0.047 * s, 0.875 - (cut % 3) * 0.003, 0.11), (0.07 * s, 0.868, 0.092)],
                [0.007, 0.005],
                hair[1],
                5,
            )
            m.vane((0.034 * s, 0.818, 0.115), (0.082 * s, 0.828, 0.078), 0.012, 0.007, flesh[4])
            m.stone(V(0.102 * s, 0.827, 0), 0.023, 0.036, 0.031, flesh[3])
            m.vane(
                (0.078 * s, 0.933, 0.047),
                (0.103 * s, 0.658 if long_dress else 0.812, 0.052),
                0.036,
                0.049,
                hair[3],
            )
            if long_dress:
                m.stone(V(0.109 * s, 0.782, 0.049), 0.013, 0.034, 0.018, piping)
        m.vane((0, 0.861, 0.108), (0, 0.812, 0.145), 0.011, 0.014, flesh[5])
        m.stone(V(0, 0.818, 0.133), 0.017, 0.012, 0.016, flesh[4], 7)
        m.vane((-0.024, 0.797, 0.107), (0.024, 0.797, 0.107), 0.006, 0.011, "722438")
        m.joint = 6
        m.stone(V(0, 0.791, 0.111), 0.021, 0.006, 0.009, "bc5143", 8)
        m.joint = 3
        # Curled locks around the full back of the head and a swept fringe.
        for i in range(-5, 6):
            a = direction(pi + i * 0.305)
            tip = a * V(0.109, 0, 0.147) + Y * (0.672 + (i % 3) * 0.033 if long_dress else 0.702 + (i % 3) * 0.026)
            m.vane(a * V(0.076, 0, 0.11) + Y * 0.952, tip, 0.029, 0.052, hair[2 + (i + cut) % 3])
        for i in range(7):
            x = i * 0.027 - 0.081
            a = V(x + 0.021, 0.957 + (cut % 2) * 0.01, 0.064)
            b = V(x - 0.018, 0.901 - (i + cut) % 3 * 0.009 - abs(x) * 0.22, 0.127 - abs(x) * 0.28)
            m.vane(a, b, 0.028, 0.029, hair[2 + (i + cut) % 3])
        if long_dress and not bride:
            for j in range(7):
                m.stone(
                    V((-1) ** j * 0.017, 0.753 - j * 0.038, -0.166 - 0.014 * j),
                    0.042 - j * 0.002,
                    0.045,
                    0.034,
                    hair[3 + j % 2],
                )
            m.stone(V(0, 0.489, -0.244), 0.03, 0.034, 0.025, piping)
        if beard:
            m.layers(
                [
                    (0.671, 0.013, 0.023, 0, 0.117),
                    (0.763, 0.084, 0.053, 0, 0.073),
                    (0.817, 0.09, 0.054, 0, 0.052),
                ],
                [hair[4], hair[3]],
            )
            m.box(V(0, 0.78, 0.128), 0.048, 0.012, 0.008, COAL)
        if smith:
            for x in (-0.041, 0.041):
                for i in range(8):

                    def lens(t):
                        return V(x + 0.036 * sin(t), 0.85 + 0.035 * cos(t), 0.134)

                    m.span(lens(i * pi / 4), lens((i + 1) * pi / 4), 0.005, GILT)
        hood = keeper or bride or style in (0, 5)
        main = SILVER if guard else ("e3c699" if style == 2 else coat[4])
        if hood or guard or style == 4:
            m.layers(
                [
                    (0.914, 0.118, 0.122),
                    (0.925, 0.121, 0.126),
                    (0.973, 0.107, 0.113),
                    (0.996, 0.061, 0.064, -0.01, -0.03),
                ],
                [piping, main, coat[3] if not guard else FROST],
            )
        else:
            m.layers(
                [(0.925, 0.111, 0.122), (0.963, 0.106, 0.113), (0.989, 0.076, 0.079), (0.998, 0.021, 0.04)],
                [hair[2], hair[3], hair[4]],
                10,
            )
            if long_dress or cut % 3 == 0:
                m.stone(V(-0.012, 0.917, -0.142), 0.091, 0.094, 0.077, hair[3], 9)
                m.span(V(-0.146, 0.943, -0.133), V(0.13, 0.88, -0.143), 0.011, piping)
                m.stone(V(0.126, 0.88, -0.141), 0.024, 0.026, 0.023, TEAR)
        if guard:
            m.vane((0, 0.914, 0.075), (0, 1.104, -0.118), 0.021, 0.082, coat[4])
        elif hood:
            for s in (-1, 1):
                m.vane((0.09 * s, 0.941, 0.044), (0.136 * s, 0.694, -0.017), 0.041, 0.119, coat[3])
                m.cord(
                    [(0.105 * s, 0.726, 0.1), (0.098 * s, 0.879, 0.115), (0.049 * s, 0.921, 0.113)],
                    0.008,
                    piping,
                )
            m.stone(V(0, 0.922, 0.126), 0.025, 0.041, 0.015, TEAR)
        if bride:
            for side in (-1, 1):
                for j in range(3):
                    m.vane(
                        (side * (0.089 + j * 0.008), 0.861, 0.015 + j * 0.027),
                        (side * (0.145 + j * 0.017), 0.489 + j * 0.042, -0.131 + j * 0.111),
                        0.031,
                        0.053,
                        hair[5 - j],
                    )
                m.stone(V(0.052 * side, 0.902, 0.119), 0.013, 0.025, 0.016, TEAR)
                m.vane((side * 0.081, 0.853, 0.106), (side * 0.054, 0.738, 0.117), 0.019, 0.012, hair[6])
        if keeper:
            for i in range(8):
                m.stone(V(-0.112 + 0.018 * (i % 2), 0.795 - 0.035 * i, 0.107), 0.033, 0.039, 0.032, hair[4])
            m.vane((-0.079, 0.921, 0.077), (-0.152, 1.039, -0.049), 0.026, 0.012, LIGHT)

    if not enemy:
        finery(m, key, coat, hair)
        keepsake(m, key, coat[4])
    scale = (1.107 if guard or smith else 0.966) + ((cut % 5) - 2) * 0.025
    tailor(m, scale, enemy)


def flyers():
    m = Effigy("moth", 18, 64)
    m.stone(V(0, 0.497, 0), 0.155, 0.179, 0.333, COAL, 8)
    m.stone(V(0, 0.521, 0.208), 0.107, 0.112, 0.168, WINE)
    for s in [-1, 1]:
        m.stone(V(0.066 * s, 0.562, 0.329), 0.039, 0.027, 0.042, "fff087")
        m.cord([(0.045 * s, 0.563, 0.224), (0.17 * s, 0.736, 0.318), (0.14 * s, 0.766, 0.334)], 0.012, RUST)
        m.joint = 4 * s
        for j in range(6):
            m.vane(
                (0.055 * s, 0.541, 0.144),
                ((1.109 - j * 0.107) * s, 0.824 - j * 0.13, 0.02 - 0.074 * j),
                0.177,
                0.084,
                [RUST, WINE, "942434", "482242", "712634", COAL][j],
            )
        for z in (-0.151, 0.045):
            m.stone(V(0.563 * s, 0.559, z), 0.211, 0.176, 0.028, COAL)
            m.stone(V(0.563 * s, 0.56, z + 0.022), 0.133, 0.127, 0.029, "ee4f38")
            m.stone(V(0.563 * s, 0.56, z + 0.049), 0.056, 0.057, 0.018, "ffca62")
        m.joint = 0
    for i in range(3):
        m = Effigy("bird" + str(i), 8, 106)
        m.stone(V(0, 0.015, 0), 0.131, 0.117, 0.407, COAL, 6)
        m.stone(V(0, 0.089, 0.25), 0.091, 0.094, 0.149, "23204a")
        m.vane((0, 0.08, 0.278), (0, 0.079, 0.47), 0.052, 0.036, "be804a")
        m.vane((0, 0, -0.054), (0, -0.119, -0.56), 0.162, 0.143, COAL)
        for s in (-1, 1):
            for j in range(4):
                m.vane(
                    (0.031 * s, 0.019, 0.134 - j * 0.053),
                    ((0.918 - 0.068 * j) * s, [0.483, 0.094, -0.298][i] - 0.05 * j, 0.046 - j * 0.096),
                    0.082,
                    0.121,
                    COAL,
                )


def angel():
    m = Effigy("saint", 17, 152)
    stone = "93a7a8"
    dark = "45627b"
    white = "f3debd"
    m.layers(
        [
            (-0.068, 0.187, 0.153),
            (0.027, 0.194, 0.158),
            (0.055, 0.159, 0.121),
            (0.086, 0.152, 0.112),
            (0.448, 0.101, 0.084),
            (0.619, 0.13, 0.082),
            (0.693, 0.144, 0.09),
            (0.773, 0.047, 0.07),
        ],
        [dark, white, dark, stone, stone, FROST, stone],
        10,
    )
    m.layers([(0.699, 0.094, 0.081), (0.821, 0.073, 0.078), (0.922, 0.034, 0.042), (0.933, 0, 0)], dark, 9)
    m.stone(V(0, 0.8, 0.064), 0.059, 0.09, 0.055, white, 7)
    for j in range(10):
        a = direction(j * TAU / 10)
        m.vane(
            a * V(0.109, 0, 0.086) + Y * 0.542,
            a * V(0.161, 0, 0.126) + Y * 0.049,
            0.032,
            0.02,
            FROST if j % 2 else dark,
        )
    for s in [-1, 1]:
        m.vane((s * 0.126, 0.661, 0.022), (0, 0.511, 0.137), 0.05, 0.05, white)
        m.vane((s * 0.103, 0.506, 0.102), (s * 0.016, 0.675, 0.128), 0.046, 0.042, stone)
        m.vane((s * 0.061, 0.857, 0.038), (s * 0.078, 0.71, 0.099), 0.021, 0.034, FROST)
        m.vane((s * 0.04, 0.791, 0.101), (s * 0.011, 0.783, 0.115), 0.006, 0.004, dark)
        for j in range(8):
            m.vane(
                (s * 0.105, 0.567, -0.045),
                (s * (0.159 + j * 0.026), 0.998 - j * 0.05, -0.114 - 0.012 * j),
                0.049,
                0.052,
                [stone, FROST, white][j % 3],
            )
        for j in range(6):
            m.vane(
                (s * 0.167, 0.691, -0.078),
                (s * (0.188 + 0.033 * j), 0.143 + 0.067 * j, -0.176),
                0.053,
                0.066,
                dark if j % 2 else stone,
            )
    m.stone(V(0, 0.588, 0.13), 0.035, 0.087, 0.027, GILT)
    for j in range(16):

        def halo(t):
            return V(0.138 * sin(t), 0.832 + 0.142 * cos(t), -0.075)

        m.span(halo(j * pi / 8), halo((j + 1) * pi / 8), 0.013, GILT)


def sundries():
    for lit in (False, True):
        m = Effigy("tribute" if lit else "token", 8, 54)
        m.layers(
            [(-0.15, 0.279, 0.259), (0.081, 0.306, 0.282), (0.148, 0.205, 0.182)],
            ["374052", "69717a"],
            7,
        )
        m.box(V(0.046, 0.145, -0.074), 0.274, 0.291, 0.093, BOOT)
        m.box(V(0.046, 0.412, -0.074), 0.302, 0.039, 0.103, GILT)
        for i in range(3):
            m.box(V(0.017, 0.351 - 0.031 * i, -0.023), 0.125 + 0.029 * (i % 2), 0.014, 0.012, MILK)
        # The left ledge holds a separate model belonging to this resident.
        m.box(V(-0.109, 0.088, 0.109), 0.226, 0.067, 0.212, WINE)
        m.box(V(-0.108, 0.125, 0.108), 0.229, 0.013, 0.208, BRONZE)
        m.layers([(0.12, 0.071, 0.062, 0.114, 0.088), (0.292, 0.061, 0.064, 0.114, 0.088)], MILK, 6)
        m.span(V(0.114, 0.288, 0.088), V(0.114, 0.34, 0.088), 0.012, COAL)
        if lit:
            m.stone(V(0.113, 0.381, 0.088), 0.061, 0.098, 0.042, "ffec93")

    # Axially enclosed ember, with a dark shell and a split heart.
    for j in range(3):
        m = Effigy("fire" + str(j), 5, 116)
        m.layers(
            [
                (-0.057, 0.087, 0.089),
                (0.17, 0.261, 0.227),
                (0.43, 0.19, 0.16),
                (0.744, 0.087, 0.093, 0.07, 0),
                (0.988, 0, 0, -0.02, 0.03),
            ],
            ["ffe669", "ffb021", "fc6525", "d43129"],
            7,
        )
        for s in (-1, 1):
            m.vane((s * 0.132, 0.057, 0.112), (s * 0.287, 0.58, -0.018), 0.131, 0.117, "ff731f")
            m.vane((0.054, 0.004, s * 0.162), (-0.036, 0.624, s * 0.131), 0.134, 0.132, "fff39c")
    # Volumetric glows are sampled on the surface of a small convex hull.
    for j in range(2):
        m = Block("aura" + str(j), 14 + j, 127)
        m.lathe([(0.5 * sin(i * pi / 6), 0.5 * cos(i * pi / 6)) for i in range(-3, 4)], 0, 7, closed=False)
    m = Effigy("pollen", 8, 67)
    m.stone(Y * 0.5, 0.341, 0.494, 0.35, TEAR, 6)
    m = Effigy("balsam", 8, 48)
    for i in range(7):
        s = direction(i * 2.4)
        top = s * 0.31 + Y * (0.48 + 0.196 * sin(i))
        m.vane(-Y * 0.21, top, 0.132, 0.134, "386c54")
        m.stone(top, 0.087, 0.134, 0.109, "2eb7ad" if i % 2 else TEAR)
    m.span(-Y * 0.31, Y * 0.77, 0.049, "40ae82", n=5)
    m.stone(Y * 0.792, 0.173, 0.25, 0.168, "a1fff2")
    m = Effigy("page", 8, 44)
    m.box(-0.03 * Y, 1.21, 0.133, 0.919, BOOT)
    m.box(Y * 0.095, 1.155, 0.158, 0.874, MILK)
    m.box(Y * 0.251, 1.193, 0.034, 0.905, "e5c279")
    for s in [-1, 1]:
        for i in range(5):
            m.box(
                X * s * 0.293 + Z * (i * 0.133 - 0.265) + Y * 0.282,
                0.36 - 0.058 * (i % 2),
                0.012,
                0.033,
                BRONZE,
            )
        m.box(X * s * 0.55 + Y * 0.21, 0.088, 0.099, 0.977, GILT)
    m.stone(V(0.22, 0.31, 0.196), 0.125, 0.054, 0.128, WINE)
    m.box(V(0.234, 0.107, 0.414), 0.163, 0.189, 0.078, WINE)
    m = Effigy("voice", 8, 110)
    m.layers(
        [
            (-0.063, 0.309, 0.309),
            (0.06, 0.318, 0.318),
            (0.103, 0.23, 0.23),
            (0.164, 0.137, 0.137),
            (0.236, 0.125, 0.125),
            (0.338, 0.242, 0.242),
        ],
        [BOOT, BRONZE, WINE, COAL, GILT],
    )
    m.stone(Y * 0.635, 0.185, 0.345, 0.184, TEAR, 6)
    for j in range(4):
        a = direction(j * pi / 2)
        m.vane(Y * 0.296 + a * 0.132, Y * 0.672 + a * 0.318, 0.053, 0.059, GILT)
        m.vane(Y * 0.594 + a * 0.28, Y * 1.09 + a * 0.025, 0.05, 0.06, BRONZE)
        m.stone(Y * 0.605 + a * 0.289, 0.059, 0.085, 0.058, LIGHT)
    m = Effigy("votive", 8, 81)
    m.box(-0.08 * Y, 1.66, 0.159, 0.587, BRONZE)
    for i in range(-2, 3):
        h = 0.586 + 0.083 * cos(i * 3.0)
        m.layers([(0.041, 0.124, 0.123, i * 0.309, 0), (h, 0.113, 0.116, i * 0.309, 0)], MILK, 6)
        m.stone(V(i * 0.309, h + 0.14, 0), 0.079, 0.17, 0.076, "ffdc69")

    # The near and far versions share the same roots, tips and bearings.
    # The second UV coordinate stores the end of the fade in metres for
    # these non-articulated solids. Far stalks are small tetrahedra.
    def stalk(m, a, b, w, d, ink):
        mid = a * 0.71 + b * 0.29
        # Opposite diagonals cover all four faces exactly once.
        r = mid + w * X - d * 0.62 * Z
        t = mid + d * Z
        base = a - X * w - Z * d * 0.62
        m.q([base, r, b, t], ink)
        m.q([r, base, t, b], ink, 0.76)

    def florets(m, p, color, i):
        # A cupped flower, with five high points and a separate pollen dot.
        ring = []
        for j in range(10):
            spoke = direction(j * TAU / 10 + 2 * i)
            h = (0.035 if j % 2 else 0.061) + spoke[0] * (0.034 - 0.034 * i)
            ring.append(p + spoke * (0.081 if j % 2 else 0.142) + Y * h)
        for j in range(10):
            m.q([ring[j - 1], p - 0.035 * Y, ring[j], p + 0.024 * Y], color, 0.81 if j % 2 else 1.14)
        m.stone(p + Y * 0.039, 0.049, 0.038, 0.05, "e89934", 3)

    def ear(m, p, i):
        axis = unit(Y + direction(i * 2.4) * (0.09 + 0.14 * i))
        m.vane(p - 0.078 * Y, p + 0.178 * axis, 0.029, 0.034, "bb803b")
        for j in range(7):
            up = p + axis * (j * 0.024 - 0.07)
            side = direction(i + j * 2.84)
            m.vane(up, up + side * 0.046 + axis * 0.093, 0.022, 0.026, ["d49c47", "f4cf78", "efb551"][j % 3])
        for j in [-1, 0, 1]:
            beard = direction(i + 0.34) * j * 0.061
            m.vane(p + axis * 0.12, p + axis * 0.264 + beard, 0.006, 0.008, "ffe098")

    for far in [False, True]:
        suffix = "_small" if far else ""
        for k, color in enumerate(["d8474e", "ffc860", "ffdba1", "7ba9cb", "df4979", "e5b35b"]):
            wheat = k == 5
            key = "wheat" if wheat else "bloom" + str(k)
            m = Effigy(key + suffix, 6, 73 if wheat else 44)
            m.joint = m.reach
            for i in range(3):
                tip = direction(i * 2.4) * (0.37 if i else 0) + Y * (0.92 - 0.17 * i)
                ink = "ac8644" if wheat else MOSS
                if far:
                    stalk(m, -Y * 0.26, tip, 0.057, 0.052, ink)
                    if wheat:
                        m.stone(tip + Y * 0.055, 0.064, 0.154, 0.068, color, 4)
                    else:
                        m.stone(tip + Y * 0.025, 0.142, 0.063, 0.135, color, 4)
                    continue
                m.vane(-Y * 0.26, tip, 0.034, 0.028, ink)
                leaf = tip * (0.79 if wheat else 0.58) + direction(i * 2.5 + 2) * 0.32
                m.vane(-Y * 0.103 + tip * 0.153, leaf, 0.078, 0.042, "9f923e" if wheat else "63943b")
                if wheat:
                    ear(m, tip, i)
                else:
                    florets(m, tip, color, i)
        for k, color in enumerate(["548742", "377053", "ab4c32", "a37b41"]):
            m = Effigy("grass" + str(k) + suffix, 6, 34)
            m.joint = m.reach
            for i in [0, 2, 3, 4] if far else range(5):
                t = direction(i * 2.4) * (0.09 + 0.109 * i) + Y * (0.971 - 0.074 * i)
                a = -Y * 0.41 + direction(i * 2.4) * 0.073
                ink = "22423c" if not i % 3 else color
                if far:
                    stalk(m, a, t, 0.162, 0.153, ink)
                else:
                    m.vane(a, t, 0.137, 0.126, ink)


def make(people):
    for a in people:
        sitter(a["id"], a["style"])
    for k, style in [("roadkeeper", 0), ("miller", 1), ("widow", 0), ("lord", 3), ("revenant", 5)]:
        sitter(k, style)
    for key, (style, _) in PATTERNS.items():
        sitter(key, style)
    flyers()
    angel()
    sundries()

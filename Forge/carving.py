"""A small, instanced model library. +Z is the front of a carving. No camera-relative geometry.

The tree solids carry a painted-light normal in UV + one ordinate in UV2. Wood has its own
longitudinal coordinates. The two are rendered by one shader, not by a stack of leaf planes.
The rest of the objects use the ordinary world material, except for the carved angel's robe.
"""

from math import sin, cos, pi, hypot, sqrt, floor, atan2
from pathlib import Path
from collections import defaultdict
import random, struct, zstandard, json
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[1]
art = root / "Ashbell/art"
frames = json.loads((art / "things.json").read_text())
TAU = 2 * pi
rng = random.Random(1891)
U = rng.uniform
V = lambda *p: np.array(p, dtype=float)
Y = V(0, 1, 0)
X = V(1, 0, 0)
Z = V(0, 0, 1)
models = {}
placements = defaultdict(list)


def unit(d):
    return d / (np.linalg.norm(d) + 1e-12)


def direction(t):
    return sin(t) * X + cos(t) * Z


class Block:
    def __init__(self, name, mode=1, reach=90):
        self.faces = []
        self.boughs = []
        self.lobes = []
        self.mode = mode
        self.reach = reach
        models[name] = self

    def q(self, points, k, shade=1, uv=(1, 1)):
        if len(uv) == 2:
            a, b = uv
            uv = [(0, 0), (a, 0), (a, b), (0, b)]
        if isinstance(k, (float, int)):
            k = [(k, shade)] * 4
        self.faces.append((points, uv, k))

    def box(self, p, w, h, d, k, shade=1, grain=0.78):
        for side in [-1, 1]:
            for axis in [0, 1]:
                u = Z * d / 2 if axis else X * w / 2
                v = (X * w / 2 if axis else Z * d / 2) * side
                a = p + v
                length = d if axis else w
                self.q(
                    [a - u + h * Y, a + u + h * Y, a + u, a - u],
                    k,
                    shade
                    * (
                        (0.77 if side == 1 else 1.15)
                        if axis
                        else (0.96 if side == 1 else 0.81)
                    ),
                    (length / grain, h / grain),
                )
            v = p + Y * (h if side == 1 else 0)
            self.q(
                [
                    v - X * w / 2 - Z * d / 2,
                    v + X * w / 2 - Z * d / 2,
                    v + X * w / 2 + Z * d / 2,
                    v - X * w / 2 + Z * d / 2,
                ],
                k,
                shade * (1.22 if side == 1 else 0.53),
                (w / grain, d / grain),
            )

    def lathe(
        self, profile, k, segments=9, center=V(0, 0, 0), s=1, depth=1, closed=True
    ):
        # Round rims and ceramic lips should read as curves at arm's length.
        segments += max(3, segments // 2)
        for j in range(segments):
            a = TAU * (j + 0.5) / segments
            b = TAU * (j + 1.5) / segments
            va = V(sin(a), 0, depth * cos(a))
            vb = V(sin(b), 0, depth * cos(b))
            v = s * (0.89 + 0.23 * cos((a + b) * 0.5 + 0.92))
            for i, ((y0, r0), (y1, r1)) in enumerate(zip(profile, profile[1:])):
                p = center + Y * y0
                q = center + Y * y1
                self.q(
                    [q + va * r1, q + vb * r1, p + vb * r0, p + va * r0],
                    k[i] if type(k) == list else k,
                    v * (1 + 0.3 * (r1 < r0)),
                    (max(r0, r1) * 4 / segments, abs(y1 - y0) * 0.82),
                )
            if closed:
                for r, h, kx, vx in [
                    (profile[0][1], profile[0][0], 0, 0.44),
                    (profile[-1][1], profile[-1][0], -1, 1.15),
                ]:
                    p = center + Y * h
                    if r > 0:
                        self.q(
                            [p, p, p + va * r, p + vb * r],
                            k[kx] if type(k) == list else k,
                            vx * s,
                            (r, r),
                        )

    def span(self, a, b, r, k, s=1, n=4):
        tangent = unit(b - a)
        d = unit(np.cross(tangent, Y if abs(tangent[1]) < 0.8 else X))
        e = np.cross(tangent, d)
        for i in range(n):
            u = (i + 0.5) * TAU / n
            v = u + TAU / n
            x = (d * cos(u) + e * sin(u)) * r
            y = (d * cos(v) + e * sin(v)) * r
            self.q(
                [b + x, b + y, a + y, a + x],
                k,
                s * (0.85 + 0.31 * cos(u + 0.56)),
                (r * 1.9, float(np.linalg.norm(b - a))),
            )

    def branch(self, points, radii, n=5, s=1):
        if n>3:
            n += 3 if max(radii)>.18 else 1
        self.boughs.append((points, radii, s))
        # Continuous cross sections even at an elbow. Narrow roots follow the same grain.
        dist = U(0, 2)
        angle = U(0, TAU)
        path = [np.asarray(p, dtype=float) for p in points]
        for j, (p, r) in enumerate(zip(path, radii)):
            t = unit(path[min(len(path) - 1, j + 1)] - path[max(0, j - 1)])
            if j == 0:
                d = unit(np.cross(t, Y if abs(t[1]) < 0.92 else X))
            e = unit(np.cross(t, d))
            d = unit(np.cross(e, t))
            ring = []
            for i in range(n):
                a = angle + TAU * i / n + 0.15 * j
                offset = cos(a) * d + sin(a) * e
                ring.append(
                    (
                        p + r * offset * (1.1 if i % 2 == 0 else 0.95),
                        s
                        * (
                            0.74
                            + 0.24 * offset.dot(V(-0.68, 0.78, 0.31))
                            + 0.17 * (i % 2)
                        ),
                    )
                )
            if j:
                v = dist + np.linalg.norm(p - path[j - 1]) * 0.374
                for i in range(n):
                    a, b = ring[i - 1]
                    c, f = ring[i]
                    g, h = old[i]
                    l, m = old[i - 1]
                    u = i / n * w
                    u1 = (i + 1) / n * w
                    self.q(
                        [a, c, g, l],
                        0,
                        (b + f + h + m) * 0.25,
                        [(u, v), (u1, v), (u1, dist), (u, dist)],
                    )
                dist = v
            else:
                w = max(0.12, min(1.0, r * 2.2))
            old = ring

    def crown(self, p, r, y, d, s=0, kind=1, n=6):
        n += 2
        self.lobes.append((p, r, y, d, s, kind))
        # Irregular *solid* lobes. Their painted terminator is unrelated to triangle boundaries.
        a0 = U(0, TAU)
        f = U(0.78, 1.14)
        profiles = [
            (-0.84, 0.02, -0.84),
            (-0.47, .847, -.319),
            (-0.135, 1.04, 0.037),
            (0.48, 0.79, 0.69),
            (1.0, 0.015, 1.0),
        ]
        if kind == 2:
            profiles = [(-0.92, 0.01, -0.82), (-0.36, 1.12, 0.17), (0.13, .768, .52), (0.95, 0.012, 1.0)]
        if kind == 3:
            profiles = [
                (-1, 0.03, -0.83),
                (-0.24, 1, 0.13),
                (0.69, 0.79, 0.73),
                (1.02, 0.025, 1.03),
            ]
        for j, (h, t, my) in enumerate(profiles):
            ring = []
            for i in range(n):
                a = a0 + TAU * i / n + 0.12 * j + U(-0.065, 0.065)
                norm = V(sin(a), 0, cos(a))
                pt = (
                    p
                    + V(norm[0] * r, 0, norm[2] * d) * t * U(0.83, 1.18)
                    + Y * (h + U(-0.26, 0.24) * t) * y * f
                )
                if t < 0.08:
                    pt = p + Y * h * y * f
                normal = norm * sqrt(max(0.01, 1 - my**2))
                ring.append(
                    (pt, (normal[0], normal[2]), (kind, my + s + U(-0.117, 0.117)))
                )
            if j:
                for i in range(n):
                    q = [ring[i - 1], ring[i], old[i], old[i - 1]]
                    self.q([a[0] for a in q], [a[2] for a in q], uv=[a[1] for a in q])
            old = ring


def distance_model(key, far=False):
    # Two silhouette budgets for small projected crowns. All variants are closed volumes
    # in 3D, and keep the fork locations, colours, phase and individual tree rotation.
    orig = models[key]
    m = Block(key + ("_far" if far else "_mid"), 16, orig.reach)
    dry = "ash" in key
    shrub = "bramble" in key
    pine = "pine" in key
    for points, radii, s in orig.boughs:
        if max(radii) < (0.248 if far else 0.15) and not (
            dry and not far and max(radii) >= 0.075
        ):
            continue
        if points[-1][1] < 0:
            continue
        if far and not dry and len(points) < 6 and radii[0] < 0.29:
            continue
        if far or len(points) > 5:
            sel = [0, 2, 5, 8, 10] if len(points) > 6 else [0, len(points) - 1]
        elif len(points) >= 4:
            sel = [0, 1, len(points) - 1]
        else:
            sel = list(range(len(points)))
        m.branch([points[j] for j in sel], [radii[j] for j in sel], 3, s)
    for i, (p, r, y, d, s, kind) in enumerate(orig.lobes):
        if (
            not pine
            and not shrub
            and (r < 0.81 or far and i % 5 not in (1, 2) and i < 55)
        ):
            continue
        if pine and ((far and i % 7 != 0) or not far and i % 7 in [3, 5]):
            continue
        if shrub and far and i != 6:
            continue
        scale = 1.14 if not far else (1.66 if pine else 1.22)
        n = 4 if far else (5 if not shrub else 4)
        v = U(0, TAU)
        if shrub and far:
            p = p - Y * 1.0
        if pine and far:
            p = p - Y * 0.28
        w = r * scale
        h = y * (1.04 if not far else 1.22)
        for j in range(n):
            a = v + TAU * j / n
            b = v + TAU * (j + 1) / n
            u = direction(a)
            t = direction(b)
            x, t2 = p + u * w - Y * 0.07, p + t * w - Y * 0.07
            top = p + Y * h
            foot = p - Y * h * 0.91
            m.q(
                [x, top, t2, foot],
                [
                    (kind, s + 0.22),
                    (kind, s + 1.03),
                    (kind, s + 0.26),
                    (kind, s - 0.81),
                ],
                uv=[(u[0], u[2]), (0, 0), (t[0], t[2]), (0, 0)],
            )


def tree(name, conifer=False, bare=False):
    m = Block(name, 16, 202)
    k = 0.58 if conifer else 1.0
    # Buttress roots, then the knotted stem. Tree-space is ten metres high.
    for i in range(7):
        a = TAU * i / 7 + U(-0.34, 0.34)
        v = direction(a)
        b = direction(a + 0.44)
        m.branch(
            [
                Y * U(0.81, 1.53),
                v * k * 0.63 + Y * 0.28,
                b * k * 1.12,
                v * k * U(1.53, 2.33) - Y * 0.37,
            ],
            [0.34 * k, 0.3 * k, 0.146 * k, 0.016],
            5,
            0.96,
        )
    a = U(0, TAU)
    v = direction(a)
    stem = [
        -Y * 0.62,
        Y * 0.49,
        Y * 1.47 + v * 0.18,
        Y * 2.62 - v * 0.17,
        Y * 3.44 - v * 0.07,
        Y * 4.53 + v * 0.43,
        Y * 5.56 + v * 0.28,
        Y * 6.41 - v * 0.22,
        Y * 7.6 - v * 0.4,
        Y * 8.59,
        Y * (9.45 if bare else 9.07) + v * 0.11,
    ]
    if conifer:
        stem = [p * V(0.235, 1, 0.235) for p in stem]
    m.branch(
        stem,
        [
            0.79 * k,
            0.62 * k,
            0.472 * k,
            0.44 * k,
            0.493 * k,
            0.389 * k,
            0.29 * k,
            0.21 * k,
            0.16 * k,
            0.093 * k,
            0.04 * k,
        ],
        9,
        1.04,
    )
    if conifer:
        for j in range(9):
            u = j / 8
            h = 2.67 + 6.79 * u
            r = (1 - u) ** 0.83 * 1.61 + 0.31
            center = Y * h
            m.crown(center, r * 0.79, 1.56 - u * 0.71, r * 0.86, -0.15, 2, 8)
            for i in range(6):
                a = j * 1.16 + TAU * i / 6 + U(-0.28, 0.28)
                v = direction(a)
                z = U(0.72, 1.29)
                tip = center + v * r * z - Y * U(0.43, 0.89) * (1.0 - 0.61 * u)
                if j < 4:
                    m.branch([center, tip], [0.106 * (1.0 - u), 0.021], 3, 0.77)
                m.crown(
                    tip - v * 0.19 * r,
                    r * 0.49,
                    1.26 - u * 0.91,
                    r * 0.48,
                    U(-0.22, 0.17) + u * 0.16,
                    2,
                    5,
                )
        return
    for j in range(11):
        u = j / 11.0
        angle = (j * 2.4 + U(-0.32, 0.32)) % TAU
        v = direction(angle)
        t = direction(angle + U(-0.59, 0.59))
        node = stem[min(9, 3 + j // 2)]
        length = U(2.84, 4.03) * (1.0 - u * 0.51) * (0.92 if bare else 1.0)
        up = U(1.62, 2.62) * (1.0 - u * 0.38)
        z = node + v * length * 0.35 + Y * up * 0.46
        b = node + t * length * 0.71 + Y * up * 0.73
        end = node + v * length + Y * up
        if bare:
            end += Y * U(0.38, 1.39)
        scale = 1.0 - u * 0.57
        m.branch(
            [node, z, b, end], [q * scale for q in [0.31, 0.23, 0.12, 0.044]], 5, 1.05
        )
        for side in [-1, 1]:
            e = direction(angle + U(0.54, 1.26) * side)
            p = b if side == 1 else z
            f = p + e * length * 0.32 + Y * U(0.67, 1.52)
            tip = f + v * U(0.22, 0.82) + Y * U(0.33, 0.91)
            m.branch([p, f, tip], [0.135 * scale, 0.082 * scale, 0.016], 4, 0.94)
            if bare:
                m.branch(
                    [f, f + e * 0.75 - Y * 0.078, f + e * 1.17 + Y * 0.39],
                    [0.053, 0.036, 0.004],
                    3,
                    0.81,
                )
                m.branch([tip, tip + Y * 0.4 + v * 0.46], [0.035, 0.005], 3, 0.86)
            else:
                m.crown(tip, 1.13, 0.97, 1.24, U(-0.39, 0.06) + u * 0.22, n=6)
        if not bare:
            r = U(1.1, 1.59)
            m.crown(end, r, r * 0.71, r, -0.21 + 0.31 * u, n=7)
            for a1 in [angle - 0.91, angle + 0.53]:
                m.crown(
                    end + r * 0.83 * direction(a1) + Y * U(-0.39, 0.33),
                    r * 0.51,
                    r * 0.48,
                    r * 0.57,
                    U(-0.18, 0.24) + 0.14 * u,
                    n=5,
                )
    if not bare:
        m.crown(stem[-1], 1.67, 1.07, 1.77, 0.31, n=8)
        for j in range(5):
            m.crown(stem[-1] + direction(j * 1.31) * 1.18, 0.93, 0.91, 1.11, 0.25, n=6)


def hedges():
    m = Block("bramble", 16, 67)
    for j in range(6):
        a = j * TAU / 6
        p = direction(a) * U(3.27, 5.43) + Y * U(3.27, 5.45)
        m.crown(p, 3.3, 4.62, 3.66, -0.086, 3, n=5)
    m.crown(Y * 6.21, 5.22, 4.68, 5.91, 0.16, 3, n=6)
    for j in range(2):
        m = Block("rock" + str(j), 1, 56)
        chips = Block("rock" + str(j) + "_mid", 1, 56)
        for i in range(5):
            t = U(0, TAU)
            p = direction(t) * U(0.18, 0.97) if i else Y * 0
            h = U(0.32, 0.67) if i else 0.95
            r = h * U(0.54, 0.86)
            value = U(0.68, 0.97)
            # At only a few pixels high retain the same five stone centres,
            # palette, silhouettes and tints, without the turned bevels.
            for face in range(4):
                a = TAU * (face + 0.5) / 4
                b = a + TAU / 4
                radius = r * 1.24
                axis = p + Y * (0.46 * h)
                u, v = [axis + radius * V(sin(t), 0, 0.79 * cos(t)) for t in [a, b]]
                shade = value * (0.96 + 0.24 * cos((a + b) * 0.5 + 0.92))
                chips.q([u, p + Y * h, v, p - Y * 0.37], 11 if not j else 14, shade, (r, h))
            m.lathe(
                [(-0.62, r*.75), (-.049,r*1.123), (h*.43,r*1.06), (h*.81,r*.8), (h,r*.46)],
                11 if not j else 14,
                6,
                p,
                value,
                0.79,
            )


def statue():
    # A closed hood, robed body and two swept-back wings. Project the original miniature
    # on the curved front; use folded fabric on the rear instead of a second face.
    m = Block("saint", 17, 139)
    u0, v0, w, h = frames["angel"]

    def tex(u, v):
        return ((u0 + u) / 1536, (v0 + v) / 1920)

    def strip(profile, n=16, flip=1):
        prev = []
        for y, left, right, d, z in profile:
            row = []
            for i in range(n):
                a = TAU * i / n
                x = (left + right + (right - left) * sin(a)) * 0.5
                mx = 40 + (x - 40) * flip
                b = z + cos(a) * d
                if n == 12:
                    b -= (x - 9) * 0.38
                row.append(
                    (
                        V((mx - 40) / 163, (163 - y) / 163, b / 163),
                        tex(x, y),
                        (0.96 + 0.24 * cos(a + 0.46))
                        if n == 16
                        else (0.86 + 0.19 * cos(a - 0.56)),
                    )
                )
            if prev:
                for i in range(n):
                    face = [prev[i - 1], prev[i], row[i], row[i - 1]]
                    k = 1 if cos(TAU * (i - 0.5) / n) > -0.03 or n == 12 else 2
                    m.q(
                        [a[0] for a in face],
                        [(k, a[2]) for a in face],
                        uv=[a[1] for a in face],
                    )
            prev = row

    strip(
        [
            (9, 39, 41, 0.12, 0),
            (11, 34, 45, 6, 0),
            (17, 30, 49, 10, 1),
            (24, 29, 50, 10.9, 2),
            (32, 29, 51, 10, 1),
            (37, 26, 54, 10, 0),
            (43, 22, 58, 11, 0),
            (56, 19, 61, 14, 2),
            (64, 19, 61, 16, 3),
            (72, 23, 57, 14, 1),
            (79, 24, 56, 13, 0),
            (97, 23, 56, 13, 0),
            (117, 22, 58, 14, 0),
            (137, 20, 60, 15, 0),
            (150, 17, 63, 17, 0),
            (154, 14, 66, 19, 0),
            (162, 14, 66, 20, 0),
            (162, 40, 40, 0, 0),
        ]
    )
    for s in [-1, 1]:
        strip(
            [
                (0, 23, 23, 0.02, -16),
                (4, 19, 26, 2, -16),
                (14, 9, 26, 3, -14),
                (26, 4, 25, 3, -11),
                (37, 1, 31, 4, -8),
                (55, 1, 33, 5, -6),
                (69, 3, 28, 5, -7),
                (85, 5, 22, 4, -9),
                (105, 9, 20, 3, -10),
                (122, 11, 18, 2, -9),
                (132, 12, 12, 0, -6),
            ],
            12,
            s,
        )


def small_carvings():
    m = Block("lantern", 1, 81)
    m.lathe(
        [
            (0.04, 0.26),
            (0.126, 0.28),
            (0.18, 0.204),
            (0.64, 0.225),
            (0.66, 0.322),
            (0.73, 0.334),
            (0.925, 0.083),
            (0.967, 0.075),
        ],
        [26, 15, 41, 23, 15, 26, 15],
        6,
    )
    for j in range(6):
        p = direction(TAU * (j + 0.5) / 6) * 0.223
        m.span(p + Y * 0.132, p + Y * 0.715, 0.026, 23)
    m.span(Y * 0.91, Y * 1.12, 0.034, 15)
    m = Block("rope", 1, 85)
    for j in range(8):
        p = Y * (0.12 * j - 0.015)
        d = (Z if j % 2 else X) * 0.027
        for s in [-1, 1]:
            m.span(p + d * s, p + d * s + Y * 0.146, 0.0104, 23, 1.5)
        m.span(p - d, p + d, 0.012, 15, 0.56)
    m = Block("chime", 1, 120)
    m.lathe(
        [
            (0.096, 0.427),
            (0.13, 0.434),
            (0.16, 0.423),
            (0.18, 0.383),
            (0.213, 0.346),
            (0.24, 0.33),
            (0.31, 0.296),
            (0.59, 0.245),
            (0.714, 0.251),
            (0.72, 0.251),
            (0.827, 0.18),
            (0.868, 0.124),
            (0.93, 0.119),
        ],
        [15, 26, 15, 15, 26, 15, 42, 42, 15, 42, 15, 23],
        14,
        s=1,
        closed=False,
    )
    m.lathe([(0.107, 0.413), (0.413, 0.244), (0.81, 0.13)], 23, 14, closed=False)
    m.lathe(
        [(0.021, 0.06), (0.089, 0.093), (0.121, 0.063), (0.18, 0.027), (0.74, 0.029)],
        15,
        8,
    )
    m.span(Y * 0.9, Y * 1.12, 0.047, 23)
    m = Block("quartz", 1, 85)
    for j in range(6):
        h = 1.0 if not j else U(0.32, 0.74)
        v = direction(j * 1.46) * (0.0 if not j else U(0.13, 0.31))
        r = 0.146 if not j else 0.081
        for i in range(5):
            a = direction(i * TAU / 5) * r
            b = direction((i + 1) * TAU / 5) * r
            p = v + Y * h * 0.68
            m.q(
                [p + a, p + b, b + v * 0.49 - Y * 0.12, a + v * 0.49 - Y * 0.12],
                28 if i % 2 else 44,
                0.98 + cos(i) * 0.4,
            )
            m.q(
                [Y * h + v * 1.3, Y * h + v * 1.3, p + b, p + a],
                34 if i % 3 else 44,
                1.3,
            )
    for i in range(3):
        m = Block("stone" + str(i), 1, 87)
        m.box(Y * -0.11, 0.71, 0.31, 0.41, 29)
        m.box(Y * 0.18, 0.61, 0.064, 0.34, 14)
        if i == 0:
            m.box(Y * 0.231, 0.175, 0.77, 0.169, 14)
            m.box(Y * 0.647, 0.568, 0.154, 0.167, 14)
            m.box(Y * 0.655 + Z * 0.091, 0.119, 0.143, 0.021, 15)
        else:
            m.box(Y * 0.24, 0.494, 0.608, 0.234, 2 if i == 2 else 14)
            if i == 1:
                m.lathe(
                    [(0.841, 0.316), (0.887, 0.323), (0.965, 0.154), (1, 0.01)],
                    14,
                    6,
                    depth=0.53,
                )
            else:
                m.box(Y * 0.798, 0.563, 0.127, 0.296, 14)
                m.box(Y * 0.913, 0.431, 0.09, 0.25, 2)
            m.box(V(0, 0.414, 0.122), 0.313, 0.251, 0.031, 23)
            for j in range(3):
                m.box(
                    V(0, 0.465 + j * 0.071, 0.147),
                    0.21 - 0.03 * j,
                    0.023,
                    0.014,
                    15,
                    0.89,
                )


def fittings():
    m = Block("parcel", 1, 77)
    m.box(Y * -0.045, 0.95, 1, 0.95, 24, 0.92, 0.94)
    for s in [-1, 1]:
        for t in [-1, 1]:
            m.box(V(s * 0.456, 0, t * 0.456), 0.113, 1, 0.113, 26, 1.04)
            m.box(V(0.46 * s, 0.916 if t == 1 else 0, 0), 0.11, 0.084, 1, 26)
            m.box(V(0, 0.916 if t == 1 else 0, 0.46 * s), 1, 0.084, 0.11, 26)
        m.span(V(-0.438, 0.07, 0.485 * s), V(0.438, 0.937, 0.485 * s), 0.061, 25, 1.12)
        m.span(V(0.485 * s, 0.07, -0.439), V(0.485 * s, 0.937, 0.439), 0.061, 25, 1.12)
    m = Block("case", 1, 76)
    m.box(Y * 0, 1.33, 0.584, 0.83, 25, 1.1)
    m.box(Y * 0.584, 1.13, 0.014, 0.69, 23, 0.51)
    for x in [-0.57, 0.57]:
        m.box(X * x, 0.12, 0.616, 0.864, 15, 0.92)
    for y in [0, 0.531]:
        m.box(Y * y, 1.393, 0.07, 0.895, 26)
    m.box(V(0, 0.36, 0.434), 0.192, 0.258, 0.042, 15)
    m.box(V(0, 0.439, 0.46), 0.054, 0.116, 0.023, 23)
    m = Block("lid", 1, 76)
    # pivot on the rear hinge at +0.60m, -0.42m
    for i in range(7):
        a = i * pi / 7
        b = (i + 1) * pi / 7
        p = V(0, 0.313 * sin(a), 0.428 - 0.428 * cos(a))
        q = V(0, 0.313 * sin(b), 0.428 - 0.428 * cos(b))
        m.q(
            [p - X * 0.684, p + X * 0.684, q + X * 0.684, q - X * 0.684],
            25,
            0.98 + 0.32 * sin(a),
            (1.61, 0.25),
        )
        for s in [-1, 1]:
            x = X * 0.685 * s
            m.q([x, x + Z * 0.856, x + q, x + p], 24, 0.85, (1, 0.37))
            u = V(0, 0.012, -0.007 * cos(a))
            v = V(0, 0.012, -0.007 * cos(b))
            m.q(
                [
                    p + X * 0.634 * s + u,
                    p + X * 0.514 * s + u,
                    q + X * 0.514 * s + v,
                    q + X * 0.634 * s + v,
                ],
                15,
                1.18,
            )
    m.box(V(0, 0, 0.435), 1.41, 0.088, 0.935, 15, 0.75)
    for i in [0, 1]:
        m = Block("leaf" + str(i), 1, 133)
        # Local unit = full width and height of a doorway. Recessed side of the hinge stays fixed.
        s = 1 - 2 * i
        a = V(0, 0, 0)
        b = V(0.5 * s, 0, 0)
        m.box(V(0.25 * s, 0, -0.038), 0.497, 1, 0.074, 5, 0.71)
        m.q(
            [a + Y, b + Y, b, a],
            22,
            1.0,
            [(i, 0.002), (0.5, 0.002), (0.5, 0.998), (i, 0.998)],
        )
    m = Block("winch", 1, 52)
    m.box(Y * -0.21, 0.36, 0.53, 0.33, 26)
    m.box(Y * 0.24, 0.418, 0.093, 0.443, 15)
    m.span(Y * 0.26, V(0.09, 0.826, 0.157), 0.061, 23, 1.44, 7)
    m.lathe(
        [(0.77, 0.068), (0.84, 0.138), (0.92, 0.114), (0.96, 0.04)],
        15,
        7,
        X * 0.09 + Z * 0.16,
        1.14,
    )
    m = Block("wicket", 1, 80)
    for j in range(11):
        m.box(V(-0.491 + 0.0982 * j, 0, 0), 0.028, 1.0, 0.046, 23, 1.27)
    for y in [0.066, 0.264, 0.876]:
        m.box(V(0, y, 0), 1.032, 0.036, 0.066, 26, 1.12)
        for i in range(6):
            m.box(V(-0.491 + 0.1964 * i, y + 0.006, 0.039), 0.022, 0.017, 0.026, 42)
    m = Block("passkey", 1, 44)
    for i in range(8):
        a = TAU * i / 8
        b = TAU * (i + 1) / 8
        m.span(
            V(0.325 * cos(a), 0.325 * sin(a), 0),
            V(0.325 * cos(b), 0.325 * sin(b), 0),
            0.089,
            15,
            1.32,
            5,
        )
    m.span(-Y * 0.26, -Y * 1.11, 0.093, 15, 1.27, 6)
    for j in range(2):
        m.span(
            -Y * (0.79 + 0.235 * j),
            -Y * (0.79 + 0.235 * j) + X * 0.29,
            0.095,
            15,
            1.28,
            5,
        )
    m = Block("cog", 1, 66)
    m.lathe([(-0.08, 0.54), (0.04, 0.54)], 42, 12)
    for j in range(12):
        m.box(direction(TAU * j / 12) * 0.58 - Y * 0.068, 0.168, 0.139, 0.169, 15, 1.03)
        m.lathe([(0.03, 0.046), (0.09, 0.046)], 23, 6, direction(TAU * j / 12) * 0.418)
    m = Block("splinter", 1, 34)
    m.box(Y * 0, 0.22, 1, 0.15, 24, 1.18)


def create_library():
    for i in range(2):
        tree("oak" + str(i))
        tree("pine" + str(i), True)
        tree("ash" + str(i), False, True)
    hedges()
    statue()
    small_carvings()
    fittings()
    from quay import wares
    wares()
    for key in list(models):
        if models[key].mode == 16:
            for far in (True, False):
                distance_model(key, far)


def place(zone, key, x, h, z, size, angle=0, palette=0):
    width = 44 if key.startswith(("bramble", "rock")) else 76
    cx, cz = floor(x / width), floor(z / width)
    placements[zone, key, cx, cz].append((x, h, z, size, angle, palette))


def replace(zone, key, x, h, z, size, flip):
    # Separate deterministic stream: adding a model doesn't reshuffle the map.
    a = x * 31.536 + z * 73.368 + h * 17.39
    turn = (a % 1) * TAU
    var = str(int(a * 11) % 2)
    if key in ("oak", "teal", "gold", "copper", "fir", "spruce", "ash", "thorn"):
        i = ("oak", "teal", "gold", "copper", "fir", "spruce", "ash", "thorn").index(
            key
        )
        place(
            zone,
            ("oak" if i < 4 else ("pine" if i < 6 else "ash")) + var,
            x,
            h,
            z,
            size * 0.1,
            turn,
            i,
        )
    elif key in ("bracken", "rose", "briar", "cinder"):
        place(
            zone,
            "bramble",
            x,
            h,
            z,
            size * 0.095,
            turn,
            {"bracken": 1, "rose": 8, "briar": 0, "cinder": 9}[key],
        )
    elif key in ("rubble", "stones"):
        place(zone, "rock" + str(int(key == "rubble")), x, h, z, size, turn)
    elif key == "chain":
        for j in range(max(1, round(size / 2.1))):
            span = size / max(1, round(size / 2.1))
            place(zone, "rope", x, h + j * span, z, span, turn)
    elif key == "lamp":
        place(zone, "lantern", x, h, z, size, turn)
    elif key == "crystal":
        place(zone, "quartz", x, h, z, size, turn)
    elif key == "bell":
        place(zone, "chime", x, h, z, size)
    elif key == "angel":
        direction = 0
        if zone == 3:
            direction = -0.31 if x > 0 else 0.31
        elif zone == 1 and abs(x) > 20:
            direction = -1.1 if x > 0 else 1.1
        elif zone == 2:
            direction = -0.83 if x > 0 else 0.83
        elif not zone and -92 < z < -78 and 8 < x < 38:
            direction = -1.36 if x > 23 else 1.36
        elif not zone and 3 < z < 32:
            direction = -0.54 if flip else 0.54
        place(zone, "saint", x, h, z, size, direction)
    elif key.startswith("grave"):
        place(zone, "stone" + key[-1], x, h, z, size, 0.32 * sin(turn))
    else:
        return False
    return True


def write():
    create_library()
    data = bytearray(struct.pack("<I", len(models)))
    names = list(models)
    for name, m in models.items():
        data.extend(struct.pack("<16s3I", name.encode(), m.mode, m.reach, len(m.faces)))
        for k in range(3):
            a = np.array([face[k] for face in m.faces], dtype="<f")
            a = np.rint(a * 16384) / 16384
            data.extend(a.astype("<f").tobytes())
    data.extend(struct.pack("<I", len(placements)))
    for (zone, key, x, z), rows in placements.items():
        data.extend(struct.pack("<3I", zone, names.index(key), len(rows)))
        a = np.asarray(rows, dtype="<f")
        a[:, :3] = np.rint(a[:, :3] * 512) / 512
        a[:, 3:] = np.rint(a[:, 3:] * 1024) / 1024
        data.extend(a.astype("<f").tobytes())
    target = root / "Ashbell/world/objects.dat"
    target.write_bytes(struct.pack("<I", len(data)) + zstandard.ZstdCompressor(level=19).compress(data))
    print(
        "Solids:",
        len(models),
        "models;",
        len(placements),
        "batches;",
        sum(map(len, placements.values())),
        "instances;",
        target.stat().st_size,
        "bytes",
    )
    print("Models:", {k: len(v.faces) for k, v in models.items()})


if __name__ == "__main__":
    write()

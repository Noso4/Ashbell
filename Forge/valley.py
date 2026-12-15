"""Scattered hamlets, crossings, wild land and its inhabitants."""

from collections import Counter
import math
import numpy as np
import random
from math import cos, hypot, pi, sin
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
from mesh import (
    F, R, TAU, U, ZONES, beam, biome, block, brazier, bridges, clear, cyl, detail, face,
    flame, floor, foe, glow, house_shadow, ip, lamp, lamppost, light, obj, panel, pick,
    pin, prism, q, rect, res, river, roads, rotator, skip, top, y,
)
from stone import arch, jamb, manor, monastery, necropolis, stronghold, tower
import rooms


def tree(name, x, z, h, big=True):
    a = name not in ("ash", "thorn")
    t = "oak" if name == "oak" else name
    stem = detail(
        t,
        x,
        y(x, z) - 0.12,
        z,
        h,
        flip=R(0, 1) == 0,
    )
    if big:
        cyl(x, z, stem)
    top(x, z, h * 0.13, h * 0.09, 98)
    if a:
        # mottled projected canopy rather than round blobs
        w = h * (0.3 if name in ["oak", "teal", "gold", "copper"] else 0.19)
        for _ in range(14):
            t = U(0, TAU)
            r = U(0, w)
            b = h * 0.23 if h < 8 else h * 0.31
            a = x + b + r * cos(t)
            c = z - b * 0.69 + r * sin(t) * 0.8
            v = U(0.19, 0.55) * w
            top(a, c, v, v * 0.8, R(102, 181))


def home(index, x, z, w, d, l=1, k=7, flip=1, turn=False, basement=False):
    h = y(x, z) - 0.15
    H = 3.42 if l == 1 else 6.13
    roofH = w * (0.56 if not turn else 0.47)
    if turn:
        roofH = d * 0.51
    block(x, z, w, d)
    clear(x, z, w * 0.5 + 0.96, d * 0.5 + 0.96)
    house_shadow(x, z, w, d, H + roofH * 0.5)
    face(x, h - 3, z, w + 0.14, d + 0.14, 3.73, 2, 2.41, 0.87)
    face(x, h + 0.7, z, w, d, H - 0.68, 2 if basement else 4, 2.76, 0.89)
    for r in [0.65, H - 0.1] + ([3.07] if l > 1 else []):
        face(x, h + r, z, w + 0.38, d + 0.38, 0.26, 6, 1.65, 0.82, 113)
    for side in [-1, 1]:
        # front and flank doors, windows, braces, cross beams
        for axis in [0, 1]:
            W = w if not axis else d
            D = d if not axis else w
            ax = x if not axis else z
            az = z if not axis else x

            def local(v=0, L=0, dep=0.02):
                return (
                    (ax + v, h + L, az + side * (D * 0.5 + dep))
                    if not axis
                    else (az + side * (D * 0.5 + dep), h + L, ax + v)
                )

            n = max(2, round(W / 2.53))
            inc = W / n
            step = 0 if not axis else 1
            for i in range(n + 1):
                u = -W * 0.5 + inc * i
                a, b, c = local(u, 0.58)
                face(a, b, c, 0.23, 0.28, H - 0.38, 5, 1.6, 0.72, 116)
                if i < n:
                    isdoor = i == n // 2 and side == flip and axis == (0 if turn else 1)
                    m = u + inc * 0.5
                    if isdoor:
                        a, b, c = local(m, 0.01, 0.275)
                        rooms.entry(
                            index, a, c, side if axis else 0, side if not axis else 0
                        )
                    elif (i + step) % 3 != 0 or n <= 2:
                        a, b, c = local(m, 1.13)
                        panel(a, b, c, 1.33, 1.41, 17, axis, 0.89, 90)
                        a, b, c = local(m, 1.1, 0.12)
                        face(
                            a,
                            b,
                            c,
                            0.4 if axis else 1.52,
                            1.52 if axis else 0.4,
                            0.17,
                            26,
                            1,
                            0.75,
                            76,
                        )
                        if R(0, 2) == 0:
                            a, b, c = local(m, 1.35, 0.22)
                            panel(a, b, c, 1.41, 1.02, 45, axis, reach=64)
                    if l > 1:
                        if not i % 2:
                            a, b, c = local(m, 3.68)
                            panel(a, b, c, 1.53, 1.79, 17, axis, 1.08)
                        else:
                            for e in [-1, 1]:
                                beam(
                                    local(m - inc * 0.42 * e, 3.36, 0.04),
                                    local(m + inc * 0.43 * e, H - 0.14, 0.04),
                                    0.17,
                                    26,
                                    0.78,
                                    100,
                                )
                    if U(0, 1) > 0.55:
                        a, b, c = local(m, H - 0.86, 0.09)
                        panel(
                            a,
                            b,
                            c,
                            inc * 0.97,
                            1.19,
                            45 if (index + i) % 3 == 0 else 37,
                            axis,
                            reach=73,
                        )
            for i in [-1, 1]:
                beam(
                    local(i * (W * 0.5 - 0.16), H - 1, 0.12),
                    local(i * (W * 0.5 - 0.97), H, 0.1),
                    0.21,
                    26,
                    0.8,
                    72,
                )
        # ridge along Z (turned) or X
        W = w if turn else d
        D = d if turn else w
        R1 = W / 2 + 0.7
        R2 = D / 2 + 0.61

        def p(a, b, l):
            return (x + a, h + H + l, z + b) if turn else (x + b, h + H + l, z + a)

        q(
            [
                p(0, -R2, roofH),
                p(0, R2, roofH),
                p(side * R1, R2, -0.25),
                p(side * R1, -R2, -0.25),
            ],
            k,
            (D / 2.53, math.hypot(R1, roofH) / 2.2),
            0.9 if side > 0 else 1.19,
        )
        beam(p(side * R1, -R2, -0.25), p(side * R1, R2, -0.25), 0.27, 26, 1, 100)
        for e in [-1, 1]:
            beam(p(0, e * R2, roofH), p(side * R1, e * R2, -0.35), 0.24, 26, 0.83, 125)
        f = side * D * 0.5
        q(
            [p(0, f, roofH), p(0, f, roofH), p(W / 2, f, 0.12), p(-W / 2, f, 0.12)],
            4,
            [
                (1, 0),
                (1, 0),
                (1 + W * 0.17, roofH * 0.31),
                (1 - W * 0.17, roofH * 0.31),
            ],
            0.82 if side > 0 else 0.97,
        )
        for r in [0.17, 0.58]:
            beam(
                p((1 - r) * W * 0.51, f, r * roofH),
                p(-(1 - r) * W * 0.51, f, r * roofH),
                0.2,
                26,
                0.7,
                110,
            )
        for a in [-1, -0.47, 0, 0.47, 1]:
            v = a * W * 0.265
            beam(
                p(v, f + side * 0.01, 0.21),
                p(v, f + side * 0.01, roofH * (1 - 0.53 * abs(a))),
                0.15,
                26,
                0.77,
                97,
            )
        for e in [-1, 1]:
            beam(p(0, f, roofH * 0.57), p(W * e * 0.46, f, 0.32), 0.18, 5, 0.7)
        a, b, c = p(0, f + side * 0.126, 0.24 * roofH)
        panel(a, b, c, 1.12, roofH * 0.29, 17, 0 if turn else 1, 1.01)
    beam(p(0, -R2, roofH), p(0, R2, roofH), 0.29, 26, 1, 127)
    a, b, c = p(W * 0.18, D * 0.24, roofH * 0.48)
    face(a, b, c, 1.1, 0.93, roofH * 0.54 + 1.27, 2, 2.1, 0.79)
    face(a, b + roofH * 0.54 + 1.17, c, 1.3, 1.09, 0.32, 3, 1.45)


def mill(x, z):
    h = y(x, z)
    r = 3.23
    prism(x, h - 1, z, r + 1, 2.7, 11.81, 2, 10, 2.45, s=1.39)
    prism(x, h + 9.33, z, 3.2, 3.4, 2.23, 24, 10, 2.1)
    prism(x, h + 11.53, z, 4, 0, 6.7, 7, 10, 1.9)
    cyl(x, z, r * 1.2)
    house_shadow(x, z, r * 2, r * 2, 15)
    clear(x, z, 5, 4)
    rotator(np.array([x, h + 10, z + 4.12]))
    for a in range(4):
        t = a * pi * 0.5 + 0.55

        def p(u, v, dh=0):
            return (
                x + u * cos(t) - v * sin(t),
                h + 10 + u * sin(t) + v * cos(t),
                z + 4.12 + dh,
            )

        beam(p(-0.5, 0), p(8.74, 0), 0.21, 6, 1, 151)
        q([p(2, 0.1), p(8.52, 0.1), p(8.52, -1.54), p(2, -1.54)], 4, (3, 1), 1.19)
        for i in range(6):
            beam(p(2.2 + i * 1.2, 0.16), p(2.2 + i * 1.2, -1.63), 0.09, 26, 1, 118)
        beam(p(2, -1.51), p(8.57, -1.51), 0.14, 26, 1, 127)
    for r, a, b, k in [(.31,-1.121,.51,6),(.773,-.284,.326,24),(.866,.321,.53,23),(.591,.53,.711,15)]:
        beam((x,h+10,z+4.12+a),(x,h+10,z+4.12+b),r,k,1.24,164)
    rotator()
    face(x, h + 9.53, z + 3.63, 0.94, 1.84, 0.94, 6)
    rooms.entry(13, x, z + 4.32, 0, 1, 1.91, 3.14, h)
    lamp(x + 1.63, h + 2.3, z + 3.57)
    panel(x, h + 4.31, z + 3.5, 1.26, 2.53, 16)


def fence(*pts, stone=False, solid=True):
    for (x, z), (a, b) in zip(pts[:-1], pts[1:]):
        n = max(1, round(hypot(a - x, b - z) / 2.72))
        last = None
        for i in range(n + 1):
            t = i / n
            u = x + t * (a - x)
            v = z + t * (b - z)
            h = y(u, v)
            if stone:
                jamb(u, h - 0.27, v, 0.54, 0.54, 1.63, 2)
            else:
                face(u, h - 0.22, v, 0.22, 0.21, 1.49 + U(-0.1, 0.1), 24, 1, 0.78, 82)
            if solid:
                cyl(u, v, 0.15, 1.36 if stone else 1.26)
            if last:
                A, B, C = last
                if stone:
                    q(
                        [
                            (A, B + 0.96, C),
                            (u, h + 0.96, v),
                            (u, h - 0.4, v),
                            (A, B - 0.4, C),
                        ],
                        2,
                        (1, 0.61),
                    )
                    beam((A, B + 0.98, C), (u, h + 0.98, v), 0.41, 14, 1, 82)
                else:
                    for dh in [0.48, 0.97]:
                        beam((A, B + dh, C), (u, h + dh, v), 0.13, 6, 0.95, 70)
                if solid:
                    for j in range(1, 5):
                        cyl(A + (u - A) * j / 5, C + (v - C) * j / 5, 0.11, 1.18 if stone else 1.035)
            last = u, h, v


def crossing(x, wood=False):
    z = river(x)
    r = 2.42 if not wood else 1.91
    k = 2 if not wood else 6
    t = 1 if not wood else 25
    bridges.append([x, z, r, 11.42, 3.01])
    face(x, 2.48, z, r * 2, 22.84, 0.54, k, 2.33)
    rect(x, 3.04, z, r * 2, 22.84, t, 1.14, 2.5)
    for s in [-1, 1]:
        for e in [-1, 1]:
            a = x + r * s
            c = z + 10 * e
            if not wood:
                jamb(a, 0.7, c, 1, 1, 4, 2)
                block(a, c, 1.15, 1.15, 4.74)
                detail("angel", a, 4.91, c, 2.46, flip=s == 1)
            else:
                face(a, -0.5, c, 0.47, 0.47, 5.27, 24)
                block(a, c, 0.47, 0.47, 4.77)
            lamp(a - 0.37 * s, 4.24, c + 0.44 * e, 6, sz=0.76)
            top(a, c, 1, 1)
        if wood:
            for j in range(-3, 4):
                face(x + s * r, -1, z + 3 * j, 0.32, 0.32, 5.33, 26)
                block(x + s * r, z + 3 * j, 0.32, 0.32, 4.33)
            face(x + s * r, 4, z, 0.2, 21, 0.26, 5)
        else:
            arch(
                x + s * (r - 0.36),
                -1.4,
                z,
                5.55,
                3.86,
                1.25,
                2,
                1,
                roof=4.08,
                bind=False,
            )
            face(x + s * r, 3, z, 0.41, 21, 0.84, 2, 2.35)
            face(x + s * r, 3.82, z, 0.54, 21, 0.18, 14, 2.42)
        block(x + s * r, z, 0.20 if wood else 0.54, 21, 4.26 if wood else 4.0)
    clear(x, z, 4.06, 13)


def well(x, z):
    h = y(x, z)
    cyl(x, z, 1.67)
    prism(x, h - 0.5, z, 1.66, 1.6, 1.4, 2, 9, 2.18)
    prism(x, h + 0.89, z, 1.8, 1.8, 0.2, 14, 9, 2.1)
    prism(x, h + 1.08, z, 1.28, 1.28, 0.072, 28, 9, 2)
    for s in [-1, 1]:
        face(x + s * 1.43, h + 0.17, z, 0.22, 0.25, 3.61, 26)
        q(
            [
                (x - 2, h + 4.33, z),
                (x + 2, h + 4.33, z),
                (x + 2, h + 3.26, z + s * 1.7),
                (x - 2, h + 3.26, z + s * 1.7),
            ],
            7,
            (2, 1),
        )
    beam((x - 2, h + 3.45, z), (x + 2, h + 3.45, z), 0.24, 6)
    detail("chain", x, h + 1, z, 2.44)
    lamp(x, h + 1.51, z, 5.2)
    top(x, z, 2.7, 2.33)


def altar(id, x, z, name):
    h = floor(x, z)
    prism(x, h - 0.42, z, 1.22, 1.24, 0.63, 2, 9)
    prism(x, h + 0.18, z, 1.1, 0.68, 0.53, 3, 9)
    prism(x, h + 0.68, z, 0.79, 0.88, 0.18, 14, 8)
    detail("angel", x, h + 0.73, z, 2.71)
    cyl(x, z, 0.8)
    glow(x, h + 1.53, z + 0.48, 1.26, True)
    light(x, h + 1.42, z + 0.66, -5.81)
    for s in [-1, 1]:
        detail("votive", x + s * 0.87, h + 0.19, z + 0.34, 0.36)
        glow(x + s * 0.83, h + 0.49, z + 0.37, 0.68)
    top(x, z, 2, 1.4)
    obj("altar", id, x, z + 0.91, name)
    clear(x, z, 2.55, 2.53)


def barrel(x, z):
    rooms.barrel_prop(x, z, True, 1.19)


def village():
    # The opening set: open, irregular verge and long view up the winding road.
    for index, vals in enumerate(
        [
            (-8.05, 92.1, 7.36, 8.2, 2, 7, 1, False),
            (10.25, 96.1, 8.9, 8.1, 2, 7, -1, False, True),
            (-13.35, 76.83, 8.5, 8.43, 1, 7, 1, False),
            (8.78, 73.66, 7.77, 8.7, 2, 7, -1, False),
            (-9.86, 59.87, 8.9, 7.7, 2, 7, 1, True),
            (14.39, 57.21, 8.3, 9.2, 1, 8, -1, False, True),
            (-26.66, 62, 9, 8.72, 1, 8, 1, True),
            (1.8, 119.61, 8.32, 7.96, 1, 7, -1, False),
            (-23.1, 91.8, 9.37, 8.32, 1, 7, 1, False, True),
            (51, 97, 8.1, 7.4, 2, 8, -1, False),
            (-52.6, 89.5, 7.9, 7.2, 1, 7, -1, True),
            (-104, -57.12, 7.8, 7.22, 1, 8, 1, False, True),
            (-116, 45, 8, 8, 1, 8, -1, True),
        ]
    ):
        home(index, *vals)
    tower(-18.6, y(-18.6, 48.4), 48.4, 3.08, 12.34, 2, 1.1)
    mill(-66, 85)
    well(-6.95, 68.02)
    for x, z in [
        (-3.84, 95.86),
        (3.67, 70.66),
        (-7.32, 64.8),
        (9.2, 66.2),
        (-6.13, 58.7),
        (-6.3, 46.7),
        (4.6, 40.8),
        (-17.6, 71.9),
        (-35.53, 85.8),
        (-59.8, 78.4),
        (38.6, 88.3),
        (85.1, 2.4),
        (70, 39),
        (-62.6, -61),
        (-98, -50.6),
        (-40.5, 52),
        (1.8, -1.8),
        (11.8, -27.52),
        (14.7, -39.8),
        (26.47, -47.85),
        (17.1, -55.44),
        (-90, 46.7),
    ]:
        lamppost(x, z, 1 if x < 0 else -1)
    fence((-4.38, 87.73), (-5.54, 82), (-7.56, 80.7), (-10.4, 80.71))
    fence((6.09, 92.15), (4.83, 87.8), (5.92, 82.5), (13.93, 81))
    fence((7.14, 65.4), (6.33, 61.7), (7.82, 54.6), stone=True)
    fence((-7.1, 55), (-9, 48), (-6.26, 41.75))
    fence((-17, 72.8), (-27, 73.68), (-34, 78.97))
    fence((-46, 72.3), (-57, 75.8), (-72, 76.2), (-78, 68))
    fence((27, 82), (34, 83), (37, 90))
    fence((-32.5, 84.2), (-35.5, 88.32), (-31, 97.12))
    fence((-103, 51), (-86, 45.5), stone=True)
    for a, b in [
        (-3.68, 89.42),
        (-3.49, 93.98),
        (5.19, 94.16),
        (-5, 63.77),
        (-18.09, 67.66),
        (-18.62, 66.5),
        (5.33, 68.2),
        (-59.31, 86.8),
    ]:
        barrel(a, b)
    for i, (a, b) in enumerate(
        [
            (4.87, 97.86),
            (5.13, 99.17),
            (4.2, 75.49),
            (4.14, 76.7),
            (-5.24, 58.2),
            (-6.69, 64.06),
            (-3.74, 90.54),
            (-69, 88.21),
            (-69.81, 89.3),
        ]
    ):
        rooms.box("parcel" + str(i), a, b, U(0.89, 1.2))
    for x, z in [
        (-4.46, 86.93),
        (-6, 88.9),
        (-5.86, 81.29),
        (4.39, 90.16),
        (6.33, 91.58),
        (6.14, 82.41),
        (3.69, 72.5),
        (-4.8, 59.46),
        (-11.48, 81.72),
        (-12, 82.27),
        (-9.62, 63.46),
        (6.41, 55.1),
    ]:
        detail(
            pick(["briar", "rose", "rose"]),
            x,
            y(x, z) - 0.12,
            z,
            U(1.09, 1.73),
        )
    for t, a, c, h in [
        ("oak", 7.18, 83.18, 10.05),
        ("oak", -14.9, 84.42, 8.92),
        ("teal", -8, 73, 7.22),
        ("oak", -15.9, 53.56, 12.2),
        ("fir", -14.9, 42.8, 9.17),
        ("oak", 10.36, 48.89, 11.96),
        ("oak", -26, 73.6, 12.38),
        ("oak", -46, 80.8, 14.8),
        ("oak", -51.27, 41.4, 13.46),
        ("gold", -60, 44.21, 10.32),
        ("copper", 81, -15.9, 9.64),
        ("copper", 99, -14.2, 12.81),
        ("gold", 93.7, -3.86, 10.41),
    ]:
        tree(t, a, c, h)
    clear(0, 81, 8, 34)
    clear(0, 53, 5, 18)
    clear(1, 91, 17, 14)
    clear(0, 67, 19, 6)
    for i in range(2):
        x = 1.72 if i == 0 else -8
        z = 69.86 if i == 0 else 63.06
        h = y(x, z)
        face(x, h - 0.21, z, 0.21, 0.22, 3.02, 26)
        face(x + 0.23, h + 1.94, z, 1.72, 0.17, 0.4, 24)
        face(x - 0.22, h + 2.5, z, 1.64, 0.17, 0.4, 24)
        cyl(x, z, 0.18)
        for e in [-1, 1]:
            panel(x, h + 2.01, z + e * 0.1, 1.43, 0.24, 31)
    for x in [3, 72, -34]:
        crossing(x, x == -34)
    for j in range(550):
        x = U(-74, -40)
        z = U(61, 74)
        if not roads.getpixel(ip(x, z)):
            detail("wheat", x, y(x, z) - 0.16, z, U(0.99, 1.54))


# Add exposed toes on the distant rim *after* planting. Adding them earlier
# would change the exclusions and reroll every tree and rock on the map.
rim = []


def crag(x, z, r, h, k=11, cl=True, ofs=0):
    # Six cross sections, a skirt behind the bank and two closed fans.
    # The silhouette may bulge a little beyond the solid core, but never
    # far enough for a crouching player to put their eye through the cliff.
    terrace = k == 11.5
    count = 14 if r > 2.5 else 11
    gen = random.Random("%0.4f/%0.4f" % (x, z))
    twist = gen.uniform(0.38, 0.91)
    vx, vz = gen.uniform(-0.29, 0.29) * r, gen.uniform(-0.23, 0.23) * r
    base = y(x, z) if ofs == 0 else ofs
    ribs = [gen.uniform(0.81, 1.12) for _ in range(count)]
    axis = [twist + j * TAU / count + gen.uniform(-0.072, 0.072) for j in range(count)]
    profile = [
        (-0.27, 0.87, 0.0), (-0.015, 1.08, 0.035), (0.38, 0.946, 0.106),
        (0.69, 0.77, 0.064), (0.915, 0.531, 0.152), (1.0, 0.277, 0.194),
    ]
    solid = r * 0.91
    shoulder = r * 0.72
    lip = solid + 0.145 - shoulder
    rings = []
    for part, (t, width, cut) in enumerate(profile):
        ring = []
        for j, bearing in enumerate(axis):
            a = bearing + cut
            w = r * width * ribs[j] * gen.uniform(0.934, 1.074)
            dx, dz = w * sin(a) + t * vx, w * cos(a) + t * vz
            d = hypot(dx, dz)
            if d > shoulder:
                taper = (shoulder + lip * math.tanh((d - shoulder) / lip)) / d
                dx *= taper
                dz *= taper
            px, pz = x + dx, z + dz
            py = base + h * (t + gen.uniform(-0.073, 0.073))
            if part == 0:
                py = min(py, y(px, pz) - 0.43)
            ring.append((px, py, pz))
        rings.append(ring)

    # Check the actual output triangles, not just the number of rings.
    # A degenerate half-quad is how the compiler stores a single triangle.
    edges = Counter()

    def facet(quad, uv, shade):
        a, b, c, d = quad
        for u, v, w in ((a, b, c), (a, c, d)):
            if u == v or v == w or w == u:
                continue
            for edge in ((u, v), (v, w), (w, u)):
                edges[tuple(sorted(edge))] += 1
        if terrace:
            # Fraction of the rock ID: normalized height on THIS ledge.
            # Moss grows on its shoulder irrespective of sea level.
            paint = [(11.1 + 0.6 * max(0, min(1, (py - base) / h)), shade) for px, py, pz in quad]
            q(quad, paint, uv)
        else:
            q(quad, k, uv, shade)

    for belt, (a, b) in enumerate(zip(rings, rings[1:])):
        for j in range(count):
            th = axis[j] - pi / count
            tone = 0.792 - 0.226 * sin(th) + 0.073 * cos(th * 3) + 0.072 * belt
            side = [b[j - 1], b[j], a[j], a[j - 1]]
            uv = [(((px - x) * cos(th) - (pz - z) * sin(th)) * 0.293,
                   (base - py) * 0.273) for px, py, pz in side]
            facet(side, uv, tone * gen.uniform(0.91, 1.09))
    # Both halves of the fan share planar UVs, including at the hub.
    for ring, hub, tone in [
        (rings[0], (x, min(p[1] for p in rings[0]) - 0.31, z), 0.43),
        (rings[-1][::-1], (x + vx, base + h * 1.037, z + vz), 1.26),
    ]:
        for j in range(count):
            patch = [hub, hub, ring[j], ring[j - 1]]
            uv = [((px - x) * 0.31, (pz - z) * 0.31) for px, py, pz in patch]
            facet(patch, uv, tone)
    assert len(edges) == 18 * count and set(edges.values()) == {2}, (x, z)
    if terrace:
        for i in (3, 4, 5):
            for j in range(0, count, 2):
                if gen.random() < 0.34:
                    continue
                a, b, c = rings[i][j - 1], rings[i][j], rings[i - 1][j]
                px, py, pz = (0.6 * u + 0.19 * v + 0.21 * w for u, v, w in zip(a, b, c))
                foliage = gen.uniform(0.79, 2.48)
                detail(gen.choice(["bracken", "briar"]), px, py - foliage * 0.28, pz, foliage)
    if cl:
        cyl(x, z, solid, h if h <= 1.14 else 99)
    elif 202 < max(abs(x), abs(z)) < 202.31 + solid:
        rim.append((x, z, solid))
    top(x, z, r * 1.41, r * 1.15, 123)


def wild_land():
    # basalt walls, mountain rim and ruins
    for s in (-1, 1):
        for j in range(47):
            c = j * 8.6 - 192
            for x, z in [(s * U(207, 216), c), (c, s * U(207, 216))]:
                if x > -172:
                    crag(x, z, U(7, 15), U(8, 29), cl=False)
        for j in range(8):
            z = -29 - j * 3.5
            x = 16 + 18 * s + U(-2, 4)
            if -49 < z < -23:
                # Low, broken green shelves on either side of the castle
                # road. Keep the same foundations and random sequence.
                width, height = U(4.21, 7.82), U(8, 23)
                height = 2.3 + 0.186 * height + 0.46 * j
                crag(x, z, width, height, 11.5)
    for i in range(11):
        x = -84 + U(-13, 17)
        z = U(-43, -36)
        crag(x, z, U(3.52, 7.13), U(4.2, 14.8))
    # Grotto set into limestone at the lake's north end
    for s in [-1, 1]:
        crag(-68 + 4 * s, -49, 3.42, 7.66)
        brazier(-68 + 3 * s, -51.82, h=y(-68 + 3 * s, -51.82), scale=0.82)
    arch(-68, 15.51, -49, 4.72, 5.9, 2.7, 30, roof=8.72)
    panel(-68, 15.62, -49.06, 5, 6.88, 23)
    light(-68, 18, -50.32, -8)
    glow(-68, 18.33, -50, 3.6, True)
    obj("portal", "grotto", -68, -51, "Лазурный провал", to=4, front=[0, -1])
    clear(-68, -51, 5, 5)
    block(-68, -48.75, 5, 1)
    # the nameless beacon among wind-burnt rocks
    for i in range(11):
        t = TAU * i / 11
        x = 101 + 13 * sin(t)
        z = -95 + 12 * cos(t)
        if z < -85 and not roads.getpixel(ip(x, z)):
            crag(x, z, U(2.8, 4.6), U(5, 15))
    for i in [-1, 1]:
        a = 101 + i * 6.27
        prism(a, 15, -96, 2.34, 0.3, 10.7, 29, 6)
        cyl(a, -96, 1.42)
        brazier(101 + i * 3, -91, scale=1.23)
        for j in range(4):
            v = -91 - j * 2.38
            w = 101 + i * (4 + j * 0.59)
            k = U(1.5, 2.8)
            prism(w, y(w, v) - 0.8, v, 0.68, 0.15, k, 27, 6)
            flame(w, y(w, v) + k - 0.84, v, U(0.77, 1.4), 4.5)
    clear(101, -95, 8.7, 10)
    tower(101, 15.7, -101, 3.33, 13, 3, 0)
    # old viaduct by the lake
    for j in range(5):
        x = -112 + 0.62 * j
        z = -1 - 6.71 * j
        h = y(x, z)
        arch(x, h - 1.41, z, 5.52, 8.7, 1.26, 30, 1, broken=0 if j < 3 else 4)
    for j in range(4):
        x = -18.7 - 4.82 * j
        z = -27.5
        arch(x, y(x, z) - 0.83, z, 4.12, 6.57, 1.12, 2, broken=pick([0, 1, 3]))
    tower(-16.51, y(-16.51, -29.2), -29.2, 2.63, 8.3, 2, 0)
    dock(-83, 35.8)
    for j in range(4):
        a = 32 + j * 3.1
        b = 96
        h = y(a, b)
        if j < 3:
            for s in [-1, 1]:
                detail(
                    "grave" + str(R(0, 2)),
                    a - 0.71 * s,
                    h - 0.09,
                    b + 1.21 * s,
                    U(0.98, 1.94),
                )
    arch(47, y(47, 94), 94, 4.31, 6, 1.4, 2, broken=3)


def dock(x, z):
    h = 0.93
    face(x, h - 0.2, z - 4, 3.37, 12, 0.26, 25, 1.74)
    bridges.append([x, z - 4, 1.69, 6.03, h + 0.06])
    clear(x, z, 3, 7)
    for s in [-1, 1]:
        for j in range(4):
            b = z + 1 - 3.42 * j
            face(x + s * 1.6, -3, b, 0.31, 0.42, 5, 24)
            cyl(x + s * 1.6, b, 0.22)
        lamp(x + s * 1.6, 2.23, z - 9.32, 5.9, 0.65)


def furnish():
    for row in [
        ("dawn", "Златолесье", 0, 70, 22, "house"),
        ("mill", "Мельница", -66, 82, 17, "mill"),
        ("lake", "Синяя чаша", -81, 38, 23, "water"),
        ("ruin", "Поющая обитель", -69, -77, 23, "wind"),
        ("crypt", "Склеп девяти свечей", 75, 60, 17, "skull"),
        ("home", "Дом Мирены", 88, -23, 19, "house"),
        ("king", "Иглы Затмения", 23, -82, 30, "castle"),
        ("spire", "Пепельный маяк", 101, -94, 19, "fire"),
        ("road", "Мост ангелов", 3, 16, 12, "cross"),
        ("grove", "Судный сад", 44, 98, 11, "leaf"),
        ("blue", "Лазурный провал", -68, -49, 7, "cave"),
    ]:
        pin(*row)
    for item in [
        ("start", -3.33, 61, "Липовая дорога"),
        ("east", 67.3, 77.46, "Порог склепа"),
        ("west", -59, 42.2, "Озёрный свет"),
        ("ring", -62.3, -59, "Западный неф"),
        ("thorns", 95, -4, "Багровая ограда"),
        ("keep", 17.5, -62.4, "Иглы Затмения"),
    ]:
        altar(*item)
    for k, name, x, z, d in [
        ("roadkeeper", "Рада, смотрительница", -1.96, 75.64, 1.82),
        ("miller", "Савва, картограф", -63.75, 80.96, 1.81),
    ]:
        obj("npc", k, x, z, name, size=d)
        top(x, z, 0.51, 0.46)
        clear(x, z, 3.3, 3.1)
    light(-2.65, y(-1.8, 75) + 0.96, 75.92, 3.43)
    for i, (x, z) in enumerate(
        [
            (-24.6, 86.21),
            (43.82, 98.61),
            (-62.3, 90.84),
            (-83.48, 27.82),
            (-113.38, 39.87),
            (-117.33, -21.4),
            (68.1, 48.32),
            (110.3, 64.18),
            (-27.4, -32.12),
            (95.46, -33.51),
            (-87.32, -85.25),
            (9.3, -86.31),
            (98.261, -95.76),
        ]
    ):
        obj(
            "chest",
            "chest" + str(i),
            x,
            z,
            "Старый ларец",
            dy=0.03 if i != 3 else 0.99 - y(x, z),
            reward="relic" if i in [1, 5, 12] else "small",
        )
        clear(x, z, 1.23, 1.11)
        top(x, z, 0.91, 0.61)
    for id, x, z, name in [
        ("candle", 70.3, 69.12, "Смятый лист"),
        ("ship", -80.77, 39.37, "Последний рейс"),
        ("memorial", 43.71, 95.63, "У надгробия"),
        ("ash", 96.5, -93, "Печать огня"),
        ("gateway", 21, -56.31, "Предостережение"),
    ]:
        obj("page", id, x, z, name, dy=0.69)
        face(x, y(x, z) - 0.27, z, 0.97, 0.77, 0.97, 24, 1.3, 0.8, 65)
        block(x, z, 0.97, 0.78)
        clear(x, z, 1.3, 1.1)
    for i, (x, z) in enumerate(
        [
            (3.72, 85.87),
            (17.2, 71.38),
            (34.61, 82.8),
            (-21, 69.2),
            (-50.1, 77.16),
            (-39.7, 43.61),
            (-56.71, 38.42),
            (-94.13, 49.5),
            (-118.2, 31.36),
            (-113.7, -36.5),
            (-77.38, -54.41),
            (-82.61, -73.2),
            (-40.37, -55.27),
            (-29, -11.56),
            (11.67, 31.7),
            (-6.59, 6.44),
            (20.67, -31.25),
            (41.6, -11.7),
            (51.52, 33.5),
            (64.43, 61.81),
            (78.32, 79.4),
            (99.36, 73.86),
            (105.67, 34.38),
            (77.27, 3.22),
            (101.13, -10.4),
            (110, -57),
            (70, -63.23),
            (63.92, -24.23),
            (34.1, -79.62),
        ]
    ):
        id = "wild" + str(i)
        detail("bloom4", x, y(x, z) - 0.05, z, 0.77)
        obj("herb", id, x, z, "Звездоцвет", dy=0.)
        glow(x, y(x, z) + 0.48, z, 1.16, True)
        clear(x, z, 0.96, 0.91)
    for k, x, z in [
        ("revenant", 43, 94),
        ("moth", 78, 68),
        ("revenant", 67, 55),
        ("moth", 104, 76),
        ("moth", 108, -22),
        ("revenant", 93, -11),
        ("moth", 75, -43),
        ("revenant", 68, -58),
        ("moth", 99, -85),
        ("revenant", 106, -92),
        ("revenant", -18.4, -24),
        ("moth", -111, 40),
        ("moth", -107, -38),
        ("revenant", -89, -82),
        ("moth", -43, -55),
        ("revenant", -22, -53),
        ("moth", 26, -51),
        ("revenant", 21, -80),
        ("moth", 39, -87),
        ("revenant", 50, -6),
        ("moth", 112, 8),
    ]:
        foe(k, x, z)
        clear(x, z, 2, 2)


def wilderness():
    # Tree clusters are biased by valley aspect and clearings. No object on a road or entrance.
    red = np.asarray(roads)
    distance = distance_transform_edt(red == 0).astype("f") / res
    area = Image.new("L", (F, F))
    a = ImageDraw.Draw(area)
    for x, z, w, d in skip:
        a.rectangle([ip(x - w, z - d), ip(x + w, z + d)], 255)
    for x, z, w, d, u in ZONES[0]["obs"]:
        if w > 0.65:
            a.rectangle(
                [
                    ip(x - w - 0.4, z - (d or w) - 0.4),
                    ip(x + w + 0.4, z + (d or w) + 0.4),
                ],
                255,
            )

    def forbid(x, z):
        return area.getpixel(ip(x, z)) != 0

    def radius(x, z):
        i, j = ip(x, z)
        return float(distance[j, i])

    trees = []
    for _ in range(9600):
        x = U(-202, 202)
        z = U(-202, 202)
        h = y(x, z)
        if h < 0.57 or radius(x, z) < 1.67 or forbid(x, z):
            continue
        b = biome(x, z)
        rng0 = (
            sin(x * 0.139)
            + sin(0.19 * z)
            + cos(x * 0.08 - z * 0.12)
            + 0.77 * sin(z * 0.3 + x * 0.41)
        )
        if rng0 < -0.56 or (z > 42 and -62 < x < 61 and U(0, 1) > 0.43):
            continue
        if abs(x) < 24 and z < 57 and z > -52 and random.random() < 0.71:
            continue
        if (
            abs(x - 16) < 10
            and -54 < z < -25
            or abs(x + 61) < 13
            and 65 < z < 90
            or abs(x + 81) < 7
            and 32 < z < 48
        ):
            continue
        if -177 < x < -125 and 53 < z < 112:
            continue
        if z > 126 and x < 91:
            t = pick(["oak", "gold", "gold", "teal", "oak", "copper"])
        elif z < -126 and x < 45:
            t = pick(["spruce", "teal", "fir", "fir", "spruce"])
        elif b > 0.5 and z < 0 and x < 60:
            t = pick(["thorn", "ash", "spruce", "fir", "thorn"])
        elif x > 48:
            t = pick(["ash", "gold", "gold", "copper", "copper", "spruce", "thorn"])
        elif x < -41 and z < 0:
            t = pick(["spruce", "fir", "fir", "spruce", "teal", "gold"])
        else:
            t = pick(["oak", "teal", "spruce", "oak", "fir", "fir", "fir"])
        H = U(4.29, 11.5) * (U(1.06, 1.56) if t in ["fir", "spruce"] else 1)
        if any(
            (x - a) ** 2 + (z - b) ** 2 < max(0.13 * (H + r), 2.2) ** 2
            for a, b, r in trees
        ):
            continue
        tree(t, x, z, H)
        trees.append([x, z, H])
    print("trees", len(trees))
    for i in range(693):
        x = U(-196, 196)
        z = U(-196, 196)
        if (
            radius(x, z) > 4.4
            and not forbid(x, z)
            and y(x, z) > -0.4
            and not (-46 < x < 52 and 36 < z < 120)
        ):
            r = U(0.54, 2.4)
            crag(x, z, r, U(0.68, 1.64) * r, cl=r > 0.64)
    # Tall grass, berry bushes, rocks, wildflowers. Extra mix along paths.
    n = 0
    for i in range(58900):
        x = U(-202, 202)
        z = U(-202, 202)
        if 43700 < i <= 49000:
            x = U(-70, 63)
            z = U(37, 115)
        if 49000 < i <= 51500:
            x = U(-11, 11)
            z = U(56, 102)
        if 51500 < i <= 53700:
            x = U(-103, -36)
            z = U(20, 55)
        h = y(x, z)
        d = radius(x, z)
        if (
            h < 0.08
            or d <= U(0.01, 0.56)
            or (-175 < x < -134 and 51 < z < 111 and forbid(x, z))
        ):
            continue
        bg = forbid(x, z)
        b = biome(x, z) + U(-0.083, 0.07)
        c = U(0, 1)
        size = U(0.28, 0.78)
        if c < 0.136 and not bg and d > 1.42:
            t = (
                pick(["briar", "rose", "bracken"])
                if b < 0.29
                else pick(["briar", "cinder", "cinder"])
            )
            size = U(0.69, 1.77)
            top(x, z, size * 0.77, size * 0.55, 153)
        elif c < 0.217:
            t = pick(["stones", "rubble"])
            size = U(0.16, 0.56)
        elif c < 0.48 and b < 0.34:
            t = pick(["bloom0", "bloom1", "bloom2", "bloom2", "bloom3"])
            size = U(0.34, 0.72)
        elif b > 0.39:
            t = pick(["grass2", "grass2", "grass3"])
        else:
            t = pick(["grass0", "grass1", "grass0", "grass1"])
        if d < 0.46:
            size *= 0.67
        if i > 49000 and i < 51500 and d > 1.83 and c > 0.29:
            continue
        detail(t, x, h - size * 0.173, z, size, flip=R(0, 1) == 0)
        n += 1
    # Scalloped drifts at the road verge and fern brakes below the canopy.
    # A drift belongs to one species. Preserve every authored approach,
    # avoiding the old habit of one specimen of each colour per square.
    import carving
    botany = random.Random(869112)
    bank = botany.uniform
    for j in range(3010):
        x, z = bank(-202, 202), bank(-202, 202)
        height = y(x, z)
        if height < -.47 or radius(x, z) < .56 or forbid(x, z):
            continue
        label = botany.choice(['frond', 'frond', 'clary', 'lace', 'lace', 'roseherb'])
        if height < .72:
            label='bulrush'
        for k in range(7 + j % 4):
            u, v = x + bank(-2.21, 2.21), z + bank(-1.23, 1.23)
            h = y(u, v)
            if h < -.32 or radius(u, v) < .34 or forbid(u, v):
                continue
            if h < .061 and label != 'bulrush':
                continue
            if label=='bulrush' and h>.77:
                continue
            carving.place(0, label, u, h-.021, v, bank(.46,.941), bank(-3.14,3.14))
            n += 1
    print("understorey", n)


def build():
    village()
    stronghold()
    monastery()
    manor()
    necropolis()
    wild_land()
    furnish()
    rooms.towers()
    from reaches import outer_towns

    outer_towns()
    wilderness()
    for x, z, r in rim:
        cyl(x, z, r)

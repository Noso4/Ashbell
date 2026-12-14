"""Architecture kit. Pointed voussoirs, crenellations and individual timber framing."""

from math import cos, pi, sin
from mesh import (
    R, TAU, U, beam, block, brazier, clear, cyl, detail, face, glow, house_shadow, lamp,
    light, obj, panel, pick, prism, q, threshold, top, wall, y,
)


def jamb(x, h, z, w, d, u, k=3, s=1):
    face(x, h, z, w, d, u, k, 2.25, s)
    for a, t, v in [
        (0, 0.42, 0.3),
        (0.47, 0.19, 0.16),
        (u - 0.42, 0.17, 0.15),
        (u - 0.2, 0.24, 0.27),
    ]:
        face(x, h + a, z, w + v, d + v, t, k, 2.5, 1.32 * s, 120)


def arch(
    x, h, z, w, u, depth=0.94, k=3, side=0, roof=0, piers=True, s=1, broken=0, bind=True
):
    # A pointed Gothic arch made from two parabolic springs with individually cut faces.
    r = w / 2
    rise = min(u * 0.61, r * 1.33)
    start = h + u - rise
    stone = min(0.57, 0.22 + w * 0.045)
    n = 14

    def local(t, v, q):
        return (x + t, v, z + q) if not side else (x + q, v, z + t)

    for sign in [-1, 1]:
        if piers:
            a, b, c = local(sign * (r + 0.36), h, 0)
            jamb(
                a,
                b - 0.4,
                c,
                depth if side else 0.82,
                0.82 if side else depth,
                start - h + 0.54,
                k,
                s,
            )
            if bind:
                block(a, c, depth if side else 0.82, 0.82 if side else depth)
        for i in range(n):
            if broken and i * 9 > n * (broken if sign > 0 else broken + 1):
                continue
            f = i / n
            l = (i + 1) / n

            def point(a, b=0):
                return sign * (r + stone * b) * (1 - a**1.85), start + (
                    rise + stone * b
                ) * a

            a, b = point(f)
            c, d = point(l)
            A, C = point(f, 1)
            D, E = point(l, 1)
            m = depth * 0.5
            tint = s * U(0.94, 1.22)
            for e in [-1, 1]:
                v = e * (m + 0.09)
                q(
                    [local(A, C, v), local(D, E, v), local(c, d, v), local(a, b, v)],
                    k,
                    (0.45, 0.26),
                    tint * (1.06 if e > 0 else 0.77),
                )
                q(
                    [
                        local(a, b, v),
                        local(c, d, v),
                        local(c, d, v - e * 0.09),
                        local(a, b, v - e * 0.09),
                    ],
                    k,
                    (0.5, 0.1),
                    tint * 0.7,
                )
                if roof:
                    q(
                        [
                            local(A, h + roof, e * m),
                            local(D, h + roof, e * m),
                            local(D, E, e * m),
                            local(A, C, e * m),
                        ],
                        k,
                        [
                            (A * 0.35, -roof * 0.35),
                            (D * 0.35, -roof * 0.35),
                            (D * 0.35, (h - E) * 0.35),
                            (A * 0.35, (h - C) * 0.35),
                        ],
                        s,
                    )
            q(
                [local(a, b, -m), local(c, d, -m), local(c, d, m), local(a, b, m)],
                k,
                (0.39, 0.5),
                0.6 * tint,
            )
            if not roof:
                q(
                    [local(A, C, -m), local(D, E, -m), local(D, E, m), local(A, C, m)],
                    k,
                    (0.45, 0.52),
                    tint * 1.31,
                )


def rose(x, h, z, r, id=18):
    panel(x, h - r, z, r * 2, r * 2, id, reach=0)
    for i in range(12):
        t = i * TAU / 12
        u = t + TAU / 12
        q(
            [
                (x + sin(t) * r * 1.13, h + cos(t) * r * 1.13, z + 0.012),
                (x + sin(u) * r * 1.13, h + cos(u) * r * 1.13, z + 0.012),
                (x + sin(u) * r * 0.97, h + cos(u) * r * 0.97, z + 0.012),
                (x + sin(t) * r * 0.97, h + cos(t) * r * 0.97, z + 0.012),
            ],
            14,
            (0.48, 0.22),
            0.88 if i % 2 else 1.1,
        )


def tower(x, h, z, r, H, k=3, spire=1, lit=16, s=1, pinnacles=False):
    sides = 12 if r < 4 else 18
    prism(x, h - 2.8, z, r * 1.04, r, H + 2.8, k, sides, 2.86, s=s, cap=not spire)
    for b, l, t in [
        (0, r * 1.19, 0.81),
        (H * 0.39, r * 1.07, 0.27),
        (H - 2.8, r * 1.12, 0.42),
        (H - 0.53, r * 1.13, 0.56),
    ]:
        prism(x, h + b, z, l, l, t, k, sides, 2.4, s=s * 1.23, cap=False)
    cyl(x, z, r * 1.04)
    clear(x, z, r + 0.9, r + 0.9)
    top(x, z, r * 1.4, r * 1.4)
    house_shadow(x, z, 1.73 * r, 1.73 * r, min(H, 16))
    a = r * cos(pi / sides) + 0.14
    w = min(1.01, r * 0.35)
    l = min(H * 0.244, 3.9)
    for i in range(sides):
        t = TAU * (i + 0.5) / sides
        dx = sin(t)
        dz = cos(t)
        A = x + a * dx
        D = z + a * dz
        for j in [0.2, 0.55, 0.82] if H > 16 else [0.22, 0.65]:
            b = h + H * j
            v = min(l, (1 - j) * H - 0.61)
            if v > 0.8:
                wall(
                    A - w * dz * 0.5,
                    D + w * dx * 0.5,
                    A + w * dz * 0.5,
                    D - w * dx * 0.5,
                    b,
                    b + v,
                    lit if i % 3 != 1 or j > 0.65 else 23,
                    0,
                    reach=0,
                )
        if not spire or pinnacles:
            face(
                A, h + H, z + a * dz, 0.7 * r * TAU / sides, 0.67, r * 0.38, k, 2.3, 1.3
            )
            if pinnacles and i % 2 == 0:
                prism(A, h + H + 0.4, D, 0.88, 0.05, r * 1.72, 8, 6, 2.55, cap=False)
    if spire:
        qh = max(5, r * 2.8) * spire
        prism(x, h + H, z, r * 1.29, r * 0.78, qh * 0.24, 8, sides, 2.2, s=1, cap=False)
        prism(
            x,
            h + H + qh * 0.24,
            z,
            0.78 * r,
            0.04,
            qh * 0.76,
            8,
            sides,
            2.3,
            s=1,
            cap=False,
        )
        prism(x, h + H + qh - 0.3, z, 0.19, 0.02, 2.35, 15, 5, 1, cap=False)


def battlement(x, h, z, w, d, u, k=3):
    face(x, h - 3, z, w, d, u + 3, k, 3.3)
    block(x, z, w, d)
    face(x, h + u - 0.62, z, w + 0.3, d + 0.36, 0.72, k, 3, 1.24)
    count = max(2, int(max(w, d) / 2.72))
    for i in range(count):
        f = (i + 0.5) / count - 0.5
        face(
            x + (0 if d > w else f * w),
            h + u,
            z + (f * d if d > w else 0),
            min(1.36, w),
            min(1.39, d),
            1.43,
            k,
            2.5,
        )
    house_shadow(x, z, w, d, u)


def stronghold():
    # Thorn monastery & its walled court. The silhouette is part of the map.
    x = 23
    h = 21
    for a, c, r, H, m in [
        (17, -115, 7.3, 44, 1.38),
        (7, -110, 5.4, 33, 1.1),
        (28, -117, 5.5, 37, 1.63),
        (37, -110, 6.2, 31, 1.21),
        (0, -96, 4.6, 29, 1.24),
        (45, -99, 4.7, 35, 1.36),
        (14, -103, 4.2, 35, 1.6),
        (32, -103, 3.9, 29, 1.38),
        (45, -76, 4, 23, 0.8),
        (2, -76, 4, 20, 0.82),
    ]:
        tower(a, h, c, r, H, 3, m, pinnacles=True)
    battlement(x, h, -119, 42, 2.4, 13)
    battlement(2, h, -93, 2.2, 40, 10)
    battlement(44, h, -93, 2.2, 40, 11)
    for s in [-1, 1]:
        battlement(x + s * 14, h, -73, 14.4, 2.4, 9)
        tower(x + s * 6, h, -71, 3.26, 16, spire=0.98, pinnacles=True)
        for i in range(3):
            xx = x + s * (10 + i * 4)
            face(xx, h - 2, -71.8, 1.33, 1.16, 11.5, 3, 2.7, 1.18)
            panel(xx, h + 2, -71.14, 1.31, 5.21, 20, reach=116)
        brazier(x + s * 3, -65, scale=1.37, rad=8)
        brazier(x + s * 3, -92, scale=1.67, rad=9)
        for a in [-79, -85, -91]:
            prism(x + s * 13, h, -0 + a, 1.4, 0.96, 1.76, 3, 7)
            detail("angel", x + s * 13, h + 1.7, a, 5.2)
            cyl(x + s * 13, a, 1.35)
    arch(x, h, -71.4, 5.62, 8.2, 2.2, 3, roof=11)
    face(x, h + 10.8, -71, 9, 2.3, 0.54, 3, 2.54, 1.39)
    for b in [-3, -1, 1, 3]:
        face(x + b, h + 11, -71, 1.13, 2, 1.69, 3)
    # keep facade
    face(23, h, -105, 22, 17, 25, 3, 3.4, 0.78)
    block(23, -105, 22, 17)
    for r in [2, 9.8, 21.8, 24.5]:
        face(x, h + r, -105, 22.8, 17.7, 0.51, 3, 3.2, 1.32)
    for s in (-1, 1):
        for ww in (4.35, 8.6):
            face(x + ww * s, h, -96, 1.28, 2.1, 25.9, 3, 2.22, 1.19)
            prism(x + ww * s, h + 25.7, -96, 1.75, 0, 8.5, 8, 5, 1.95)
        panel(x + 6.58 * s, h + 3, -96.43, 2.7, 6.43, 20)
        panel(x + 6.5 * s, h + 11, -96.43, 2.66, 9.2, 16)
        lamp(x + 3.16 * s, h + 3.7, -93.21, rad=7.2, sz=1.37)
    arch(x, h, -95.6, 5.66, 8.1, 2, 3, roof=9.1)
    threshold("crown", "Врата Затмения", 23, h, -95.72, 5.87, 8.64, 0, 1, 3)
    rose(23, h + 16, -96.3, 3.43)
    panel(23, h + 9.05, -95.94, 2.43, 2.58, 20)
    clear(23, -88, 25, 32)


def manor():
    h = 9
    x = 88
    z = -26
    face(x, h - 0.3, z, 25, 13, 12.3, 3, 2.85, 1.33)
    block(x, z, 25, 13)
    house_shadow(x, z, 26, 14, 12)
    for s in [-1, 1]:
        tower(x + s * 12, h, z + 6, 3.25, 16 if s > 0 else 13.7, 3, 1.21, 19)
        tower(x + s * 10, h, z - 5, 2.9, 14.7, 3, 1.4, 16)
        for j in range(2):
            for i in range(3):
                panel(
                    x + 3.7 * s + i * 2.07 * s,
                    h + 1.03 + 5.7 * j,
                    z + 6.53,
                    1.28,
                    3.7,
                    19 if i != 1 else 16,
                )
        for k in [-1, 1]:
            for j in range(2):
                panel(x + 12.55 * s, h + 1 + 6 * j, z + 2 * k, 1.9, 4, 19, 1)
    for v in [0, 5.33, 11.5]:
        face(x, h + v, z, 25.45, 13.42, 0.36, 2, 2.5, 1.15)
    for s in [-1, 1]:
        q(
            [
                (x - 13, h + 19, z),
                (x + 13, h + 19, z),
                (x + 13, h + 11.55, z + 7 * s),
                (x - 13, h + 11.55, z + 7 * s),
            ],
            8,
            (10, 4.55),
            1 if s > 0 else 0.7,
        )
    for s in [-1, 1]:
        for j in [0, 1, 2]:
            a = x + s * (3.7 + 2.48 * j)
            prism(a, h + 11.6, z + 4, 0.68, 0, 4.12, 8, 5, 2)
        # End gables
        q(
            [(x + 12.5 * s, h + 19, z)] * 2
            + [(x + 12.5 * s, h + 12, z - 7), (x + 12.5 * s, h + 12, z + 7)],
            3,
            (5, 3),
            0.69,
        )
        brazier(x + 2.7 * s, z + 10, scale=1.1, rad=6)
    face(x, h, z + 4, 6.06, 8.55, 15, 3)
    block(x, z + 4, 6.06, 8.55)
    for s in [-1, 1]:
        q(
            [
                (x, h + 21.5, z - 2),
                (x, h + 21.5, z + 8.8),
                (x + 3.5 * s, h + 14, z + 8.8),
                (x + 3.5 * s, h + 14, z - 2),
            ],
            8,
            (4.9, 4),
            1 if s < 0 else 0.65,
        )
        jamb(x + 3.03 * s, h, z + 8, 0.72, 0.9, 14.67, 2)
    q(
        [(x, h + 21.45, z + 8.39)] * 2
        + [(x + 3.5, h + 14, z + 8.39), (x - 3.5, h + 14, z + 8.39)],
        3,
        (2.4, 3),
    )
    arch(x, h, z + 8.39, 3.1, 5.4, 1.1, 3, roof=6.3)
    rose(x, h + 10.9, z + 8.4, 2.37)
    threshold("manor", "Поместье Мирены", x, h, z + 8.51, 3.46, 5.66, 0, 1, 2)
    for s in (-1, 1):
        panel(x + s * 1.9, h + 6.62, z + 8.33, 2.6, 1.85, 37)
        lamp(x + 1.96 * s, h + 2.8, z + 9, 5.9)
    clear(x, z, 16, 14)
    for side in [-1, 1]:
        # courtyard walls and gateway
        for j in range(4):
            xx = x + (4.26 + 4 * j) * side
            jamb(xx, h - 0.5, -7, 0.6, 0.6, 3.8, 3)
            cyl(xx, -7, 0.4)
            if j < 3:
                panel(xx + 2 * side, h, -7, 4.1, 2.85, 36)
                block(xx + 2 * side, -7, 4, 0.25)
        detail("angel", x + side * 4.26, h + 3.2, -7, 2.7, flip=side > 0)
        lamp(x + side * 4.26, h + 2, -6.5, 4.72)
        for z0 in [-12, -32]:
            for j in (0, 1):
                detail("rose", x + side * (6 + 2 * j), h - 0.15, z0, 1.56)


def monastery():
    h = 14
    x = -69
    for s in [-1, 1]:
        for i in range(5):
            z = -66 - i * 6.6
            arch(
                x + 10.8 * s,
                h,
                z,
                5.8,
                9,
                1.1,
                2,
                side=1,
                broken=pick([0, 0, 3, 5, 1]),
                s=1.13,
            )
            if i % 2 == 1:
                panel(x + 10.8 * s, h + 5, z + 3.2, 2.3, 3.88, 37, 1)
        face(x + 10.8 * s, h - 0.2, -79, 1.12, 31, 0.86, 2)
        detail("angel", x + 4.7 * s, h + 0.02, -91, 4.6, flip=s < 0)
        cyl(x + 4.7 * s, -91, 0.7)
        tower(x + 12.86 * s, h, -93, 2.74, 14 if s < 0 else 10, 2, 0)
        jamb(x + 7.5 * s, h, -64, 1.2, 1.2, 6.2, 2)
        cyl(x + 7.5 * s, -64, 0.73)
        brazier(x + 4 * s, -66, scale=0.82)
    arch(x, h, -93, 10, 13, 1.1, 2, roof=16)
    rose(x, h + 9, -92.32, 3.8)
    face(x, h + 15.92, -93, 11.75, 1.2, 0.82, 2, 2.6, 1.1)
    for i in [-1, 0, 1]:
        a = x + i * 6.7
        b = -82 + 2.6 * abs(i)
        prism(a, h, b, 1.56, 1.1, 0.95, 2, 8)
        cyl(a, b, 1.27)
        for s in (-1, 1):
            jamb(a + s * 1.28, h, b, 0.34, 0.45, 4.24, 2)
            beam((a - 1.6, h + 4.2, b), (a + 1.6, h + 4.2, b), 0.32, 26)
        detail("chain", a, h + 3.35, b, 0.9)
        detail("bell", a, h + 3.7 - (i + 2) * 0.42 - 1.16, b, 1.18 + 0.42 * (i + 2))
        top(a, b, 2.4, 1.8)
        glow(a, h + 2.21, b + 0.67, 1.3)
        light(a, h + 2.3, b + 1.6, 4.1)
        obj(
            "chime",
            "chime" + str(i + 2),
            a,
            b + 1.31,
            ["Малый колокол", "Средний колокол", "Большой колокол"][i + 1],
            tone=i + 2,
        )
    for i in range(20):
        a = x + U(-9, 9)
        b = U(-89, -68)
        if abs(a - x) > 3:
            detail(
                pick(["rubble", "grass0", "briar", "stones"]),
                a,
                h - 0.06,
                b,
                U(0.29, 0.85),
            )
    obj("inscription", "tune", x, -69, "Стихи над аркой")
    block(x, -69, 1.5, 0.84)
    face(x, h, -69, 1.5, 0.9, 1.34, 2)
    panel(x, h + 0.17, -68.54, 1.2, 1, 31)
    clear(x, -79, 14, 23)
    obj("seal", "wind", x, -88, "Голос ветра")


def necropolis():
    x = 75
    h = 8.69
    z = 54
    face(x, h, z, 10.6, 9.2, 6.8, 2)
    block(x, z, 10.6, 9.2)
    for t in [-1, 1]:
        tower(x + t * 5.3, h, z + 2, 1.98, 7.2, 3, 1.14)
        brazier(x + t * 3, z + 7, scale=0.88)
        for j in range(5):
            for a in range(3):
                xx = x + t * (6.05 + 3 * a) + U(-0.38, 0.38)
                zz = z + 10.2 + 2.47 * j + U(-0.4, 0.4)
                detail("grave" + str(R(0, 2)), xx, y(xx, zz) - 0.1, zz, U(1.02, 2.15))
                top(xx, zz, 0.84, 0.56)
        panel(x + t * 3.1, h + 2, z + 4.66, 2.12, 4.3, 37)
        face(x, h + 6.7, z, 11.6, 10.2, 0.38, 14)
        q(
            [
                (x, h + 10, z - 5.3),
                (x, h + 10, z + 5.3),
                (x + t * 6, h + 7, z + 5.3),
                (x + t * 6, h + 7, z - 5.3),
            ],
            8,
            (5, 3),
            1,
        )
    q(
        [(x, h + 10, z + 5.28)] * 2
        + [(x + 6, h + 7, z + 5.28), (x - 6, h + 7, z + 5.28)],
        3,
        (4, 2),
    )
    rose(x, h + 7.72, z + 5.36, 1.21)
    arch(x, h, z + 5.4, 3.56, 4.8, 1.36, 3, roof=6.15)
    threshold("crypt", "Склеп девяти свечей", x, h, z + 5.23, 4, 5.23, 0, 1, 1)
    clear(x, z + 5, 9, 11)
    for t in [-1, 1]:
        for j in range(4):
            a = x + t * (3.4 + j * 4)
            jamb(a, h - 0.6, 74, 0.89, 0.73, 3.62, 2)
            cyl(a, 74, 0.44)
            if j < 3:
                panel(a + t * 2, h - 0.2, 74, 3.9, 2.7, 36)
                block(a + t * 2, 74, 4, 0.34)
        lamp(x + t * 3.4, h + 1.9, 74.55, 4)
        detail("angel", x + t * 3.4, h + 2.84, 74, 2.33, flip=t == 1)

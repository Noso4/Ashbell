"""The four sanctums of the main quest and the occupied houses of Veyra."""

import rooms
from math import cos, pi, sin
from mesh import (
    R, U, block, brazier, cyl, detail, face, flame, foe, glow, lamp, light, obj, panel,
    pick, prism, q, rect, room, setzone, threshold, wall, write,
)
from stone import arch, jamb, oriel
from valley import build


def bays(rooms, wall_k, floor_k, height=12):
    # subdivide non-convex volume into a union of rectangular nave & transepts
    A = sorted(set(v for r in rooms for v in (r[0], r[2])))
    C = sorted(set(v for r in rooms for v in (r[1], r[3])))
    for r in rooms:
        room(*r)

    def inside(x, z):
        return any(x1 <= x <= x2 and z1 <= z <= z2 for x1, z1, x2, z2 in rooms)

    for a, b in zip(A[:-1], A[1:]):
        for c, d in zip(C[:-1], C[1:]):
            x = (a + b) / 2
            z = (c + d) * 0.5
            w = b - a
            l = d - c
            if not inside(x, z):
                continue
            rect(x, 0, z, w, l, floor_k, 1.13, 2.72)
            rect(x, height, z, w, l, wall_k, 0.44, 2.76)
            for t in (-1, 1):
                if not inside(x + w * 0.5 * t + t * 0.12, z):
                    u = x + w * 0.5 * t
                    wall(
                        u,
                        c,
                        u,
                        d,
                        -0.06,
                        height + 0.12,
                        wall_k,
                        2.85,
                        1.07 if t < 0 else 0.97,
                    )
                    for h in [0, 4.72, height - 0.74]:
                        face(u, h, z, 0.31, l, 0.27, wall_k, 2, 1.23)
                if not inside(x, z + l * 0.5 * t + t * 0.1):
                    v = z + l * 0.5 * t
                    wall(
                        a,
                        v,
                        b,
                        v,
                        -0.06,
                        height + 0.1,
                        wall_k,
                        2.85,
                        0.87 if t > 0 else 1.13,
                    )
                    for h in [0, 4.72, height - 0.74]:
                        face(x, h, v, w, 0.31, 0.27, wall_k, 2, 1.23)


def return_door(z):
    arch(0, 0, z - 0.33, 3.6, 5.43, 0.94, 2, roof=6.1)
    threshold("leave", "В долину", 0, 0, z - 0.32, 4.2, 5.73, 0, -1, -1)
    for s in [-1, 1]:
        lamp(2.25 * s, 2.32, z - 1.1, 5.7)


def torch(x, z, side=1, height=2, reach=7):
    face(x, height - 0.18, z, 0.2, 0.25, 0.74, 24, 1)
    prism(x, height + 0.45, z, 0.13, 0.36, 0.35, 23, 7, 1)
    flame(x, height + 0.77, z, 1.05, reach)


def altar_table(x, z, k=2, dy=0):
    face(x, dy, z, 3.48, 1.24, 0.28, k)
    face(x, dy + 0.28, z, 3, 1, 0.66, k)
    face(x, dy + 0.89, z, 3.63, 1.39, 0.29, 14)
    block(x, z, 3.48, 1.21)
    for i in [-1, 1]:
        detail("votive", x + 1.24 * i, dy + 1.14, z + 0.31, 0.68)
        glow(x + i * 1.21, dy + 1.61, z + 0.28, 1.63)
        light(x + i * 1.13, dy + 1.46, z + 0.81, 4.56)
    panel(x, dy + 0.16, z + 0.71, 1.3, 0.92, 31)


def slab(x, z):
    face(x, 0, z, 1.8, 3.2, 0.21, 2)
    face(x, 0.19, z, 1.43, 2.92, 0.77, 29)
    face(x, 0.87, z, 1.73, 3.1, 0.3, 2)
    rect(x, 1.185, z, 1.17, 2.46, 31, 1.1, 2.54)
    block(x, z, 1.8, 3.26)
    for i in (-1, 1):
        detail("votive", x + i * 0.37, 1.17, z - 1.03, 0.42)
        glow(x + i * 0.37, 1.57, z - 1.03, 0.87)


def crypt():
    setzone(1)
    plan = [(-5.5, -23, 5.5, 24), (-23, -12, 23, 1), (-14, -43, 14, -22)]
    for z in [18, 12, 6, -17.6, -22.15]:
        mid = z + 2.62
        for a, b in [(4.34, 9.95), (-9.95, -4.34)]:
            plan.append((a, mid - 1.71, b, mid + 1.71))
    bays(plan, 30, 30, 12.6)
    return_door(24)
    for i, z in enumerate([18, 12, 6, 0, -6, -12, -17.6, -22.15]):
        arch(0, -0.09, z, 6.22, 8.6, 1.26, 30, roof=11.2, s=0.94)
        for s in [-1, 1]:
            x = s * 3.42
            if i in [0, 2, 3, 5, 6, 7]:
                torch(s * 2.83, z + 0.7, height=1.54, reach=8.09)
            if i not in [3, 4, 5]:
                panel(x, 3, z + 0.77, 1.45, 4.01, 37)
                a = 5.28 * s
                # The former decorative grilles now lift into lintels; walk behind them.
                mid = z + 2.62
                uid = str(i) + ("e" if s > 0 else "w")
                obj("grille", "cell_" + uid, a, mid, "Поднять решётку", width=3.48)
                face(a, 4.52, mid, 0.42, 3.47, 8.13, 30, 2.76)
                face(a, 4.42, mid, 0.79, 3.67, 0.246, 14, 2.41)
                x = 9.06 * s
                face(x, 0.0, mid, 1.04, 2.4, 0.83, 29)
                block(x, mid, 1.01, 2.37)
                face(x, 0.82, mid, 1.23, 2.52, 0.21, 14)
                if (i, s) in [(0, -1), (2, 1), (6, -1)]:
                    obj(
                        "chest",
                        "tomb_" + uid,
                        7.17 * s,
                        mid,
                        "Печать погребения",
                        reward="home",
                        dy=0.036,
                    )
                if i % 2 == 0:
                    glow(x - 0.27 * s, 1.59, mid, 2.71, True)
                    detail("crystal", x, 1.01, mid, 1.12)
                    light(x - 0.48 * s, 1.84, mid, -6.79)
                else:
                    detail("votive", x, 1.04, mid, 0.63)
                    light(x - 0.66 * s, 1.82, mid, 5.32)
                    glow(x, 1.38, mid, 2.45)
                panel(s * 9.82, 1.22, mid, 2.15, 4.75, 19, 1)
            if i % 3 == 1:
                detail("chain", 1.96 * s, 3.91, z - 0.82, 8.9)
            for j in range(3):
                detail(
                    pick(["rubble", "stones"]),
                    s * U(2.28, 5.15),
                    -0.06,
                    z + U(0.1, 3.5),
                    U(0.21, 0.61),
                )
    for s in [-1, 1]:
        for xx in [6.65, 12.72, 18.67]:
            a = xx * s
            arch(a, 0, -5.5, 6.73, 8.9, 1.14, 30, 1)
            brazier(a, -1.74, scale=0.82, rad=6.11)
            brazier(a, -9.34, scale=0.88)
        slab(10.4 * s, -8.67)
        slab(15.7 * s, -3.76)
        jamb(22.4 * s, -0.16, -5.5, 1.17, 2.1, 11, 2)
        block(22.4 * s, -5.5, 1.18, 2.12)
        detail("angel", 21 * s, 0, -9.6, 3.76)
        cyl(21 * s, -9.6, 0.67)
        light(20 * s, 2.41, -9.4, -5.7)
        panel(s * 22.93, 1.62, -3.3, 3.45, 8.1, 19, 1)
        panel(s * 22.88, 2.3, -8.86, 3.71, 6, 37, 1)
        for xx in [1.1, 3.3, 5.5]:
            face(s * xx, -0.06, -17.65, 0.27, 0.6, 0.32, 2)
        for i in range(4):
            b = -23.91 - i * 5.45
            arch(9.91 * s, 0, b, 4.35, 7.23, 1.21, 30, 1)
            if i % 2 == 0:
                slab(7.67 * s, b - 1)
            panel(13.93 * s, 1.64, b, 3.11, 6.72, 19, 1)
        for x, z in [(4, -24.6), (6, -32.2), (4.3, -39.31)]:
            brazier(s * x, z, scale=1.2, rad=8.25)
        face(7 * s, 0, -41, 2.36, 2.11, 1.62, 3)
        detail("angel", 7 * s, 1.62, -41, 5.1, flip=s > 0)
        cyl(7 * s, -41, 1.36)
        panel(s * 5.73, 1.04, -42.78, 2.34, 8.6, 21)
    oriel(0, 7.36, -42.83, 4.16)
    altar_table(0, -39.84, 30)
    arch(0, 0, -39.21, 6.41, 11.43, 1.34, 30)
    light(0, 4.2, -39, -8.5)
    glow(0, 4.1, -40, 4.12, True)
    obj("lever", "winch", -21.24, -5.5, "Лебёдка решётки", dy=1.02)
    light(-20, 2.82, -6, 6.73)
    obj("gate", "bars", 0, -17.58, "Запертая решётка")
    obj("chest", "crypt_box", 20.64, -5.48, "Костяной ларец", reward="relic")
    obj("chest", "vault_box", -12.17, -39.6, "Ларец капеллана", reward="small")
    obj("seal", "stone", 0, -39.44, "Голос камня", dy=1.18)
    obj("page", "chainhint", -1.64, -12.6, "Письмо привратника", dy=0.67)
    face(-1.64, 0, -12.6, 0.8, 0.72, 0.68, 24)
    block(-1.64, -12.6, 0.8, 0.73)
    for k, x, z in [
        ("revenant", 0.5, 3.7),
        ("moth", -14.4, -7),
        ("revenant", 16, -7.38),
        ("revenant", -1.8, -31.3),
        ("moth", 5, -36),
        ("moth", -5.8, -38),
    ]:
        foe(k, x, z)


def library(x, z, side):
    face(x, 0, z, 0.53, 6.1, 5.28, 5, 1.7, 0.58)
    block(x, z, 0.61, 6.18)
    for i in range(6):
        h = i * 0.78 + 0.39
        face(x - side * 0.11, h, z, 0.63, 6.2, 0.11, 6, 1.31, 1)
        for j in range(19):
            a = z + j * 0.3 - 2.8
            k = pick([29, 20, 21, 23, 26, 28, 27, 25])
            panel(
                x - side * 0.43, h + 0.11, a, 0.286, U(0.41, 0.68), k, 1, U(0.51, 0.83)
            )
    for a in [z - 3, z, z + 3]:
        face(x - 0.16 * side, 0, a, 0.72, 0.18, 5.13, 26, 1)


def manor_rooms():
    setzone(2)
    bays([(-11, -19, 11, 16), (-18, -13, 18, 3)], 29, 25, 14.3)
    return_door(16)
    q(
        [
            (-2.01, 0.026, -16),
            (2.01, 0.026, -16),
            (2.01, 0.026, 16),
            (-2.01, 0.026, 16),
        ],
        39,
        (1, 8),
    )
    for s in [-1, 1]:
        for i in range(4):
            b = 11.6 - i * 7.67
            arch(6.27 * s, 0, b, 6.58, 10.7, 1.22, 3, side=1, roof=12.8)
            panel(s * 5.54, 3.68, b + 3.8, 1.63, 5.14, 20, 1)
            brazier(s * 5.37, b + 3.75, scale=0.95, rad=7.43)
            if i % 2 == 0:
                prism(s * 4.3, -0.1, b, 1.11, 0.86, 1.54, 3, 7)
                detail("angel", s * 4.3, 1.4, b, 3.31, flip=s > 0)
                cyl(4.3 * s, b, 1.05)
        for a in [6.34, 9.53]:
            panel(s * a, 1.2, -18.72, 2.91, 10, 16)
        for b in [-8.92, -1.24]:
            library(17.42 * s, b, s)
        for b in [-12.89, 2.88]:
            panel(13.5 * s, 1.26, b, 4.55, 8.42, 19)
        for b in [7.14, 12.27, -15.16]:
            panel(s * 10.89, 1.5, b, 3.86, 9.72, 19, 1)
        face(12.92 * s, 0, -5.82, 2, 5.74, 0.91, 26, 1.93)
        block(12.92 * s, -5.82, 2, 5.74)
        for b in [-7.9, -4.27]:
            detail("votive", s * 12.74, 0.91, b, 0.73)
            glow(s * 12.74, 1.47, b, 1.42)
            light(s * 12.74, 1.65, b, 6.2)
        panel(3.33 * s, 1.27, -18.84, 1.71, 10.54, 20)
        lamp(2.81 * s, 2.56, -15.23, 7.4, 1.21)
    for z in [8, -4, -13]:
        detail("chain", 0, 6, z, 8.74)
        prism(0, 5.9, z, 2.2, 2.39, 0.27, 15, 10, 1, s=0.71, cap=False)
        for i in range(8):
            a = i * pi / 4
            detail("votive", sin(a) * 2.26, 6.14, z + cos(a) * 2.26, 0.71)
            glow(sin(a) * 2.26, 6.67, z + cos(a) * 2.26, 1.73)
        light(0, 5.84, z, 9.81)
    face(0, 0, -16.47, 2.31, 1.75, 1.11, 3)
    face(0, 1, -17.21, 2.29, 0.41, 3.41, 20)
    block(0, -16.47, 2.3, 1.76)
    for s in [-1, 1]:
        prism(1.24 * s, 0, -17.17, 0.33, 0.14, 5, 15, 6)
    oriel(0, 8.4, -18.68, 3.53)
    light(0, 2, -12.78, -5.8)
    glow(0, 2.1, -13.72, 2.03, True)
    obj("npc", "widow", 0, -12.75, "Мирена, хозяйка дома", size=2.14)

    obj("page", "diary", -12.38, -5.93, "Открытый дневник", dy=0.91)
    obj("chest", "noble_box", 14.52, -9.75, "Шкатулка хозяйки", reward="small")
    obj("page", "mirror", 12.38, -6.17, "Письмо в рамке", dy=0.91)


def throne():
    setzone(3)
    bays([(-7, -14, 7, 26), (-19, -43, 19, -12)], 3, 29, 23.72)
    return_door(26)
    for i in range(5):
        b = 20.67 - 7.73 * i
        arch(0, 0, b, 8.65, 14.7, 1.53, 3, roof=21.67, s=0.85)
        for s in [-1, 1]:
            if i % 2 == 0:
                detail("chain", 2.91 * s, 6, b + 2.1, 17.8)
            torch(s * 4.09, b + 1.07, height=1.98, reach=9.35)
            panel(s * 4.63, 3.86, b + 0.91, 1.87, 6.72, 20, 0, 1.31)
            panel(s * 6.9, 1.72, b - 3.1, 4.65, 13.34, 16, 1)
    for s in [-1, 1]:
        for i in range(4):
            z = -16.23 - 7.32 * i
            arch(s * 12.72, 0, z, 6.34, 15.98, 1.92, 3, 1, roof=21.5)
            brazier(10.4 * s, z, scale=1.51, rad=9.52)
            panel(s * 18.81, 2.13, z, 6, 16.4, 16, 1)
            panel(s * 11.56, 4.25, z - 3.51, 3.11, 8.42, 20, 1)
        for x in [3.91, 8.57, 13.39]:
            jamb(x * s, -0.1, -41, 1.51, 1.66, 20.4, 3)
            block(x * s, -41, 1.52, 1.66)
            panel(x * s, 5.97, -39.91, 2.61, 11.7, 20)
        face(6 * s, 1.1, -36, 2.7, 2.56, 2, 3)
        detail("angel", 6 * s, 3, -36, 6.93, flip=s > 0)
        block(s * 6, -36, 2.73, 2.61)
        for j in range(3):
            brazier((2.32 + j * 3.32) * s, -32.8, h=1.13, scale=1.39, rad=8.24)
    for i in range(8):
        face(0, i * 0.2, -29.5 - i * 0.59, 19.71, 0.595, 0.21, 3, 2.7)
    face(0, 0, -38.43, 19.68, 9.13, 1.6, 3, 2.5)
    q(
        [(-2, 0.04, -29.2), (2, 0.04, -29.2), (2, 0.04, 25.7), (-2, 0.04, 25.7)],
        39,
        (1, 11),
        1.34,
    )
    altar_table(0, -36, 3, 1.6)
    oriel(0, 11.53, -42.69, 7.2)
    arch(0, 1.6, -39.68, 6.6, 10.02, 1.6, 3)
    glow(0, 6.2, -37.3, 9.7)
    light(0, 5, -36, 13.1)
    obj("ending", "eclipse", 0, -35.34, "Окно рассвета", dy=2.96)
    foe("lord", 0, -26.3, "lord")


def cavern():
    setzone(4)
    bays([(-5, -11, 5, 14), (-13, -29, 13, -7)], 11, 30, 11)
    return_door(14)
    for s in (-1, 1):
        for z in range(-28, 13, 3):
            x = (11.4 if z < -7 else 4.4) * s
            r = U(1.3, 2.6)
            prism(x, -0.43, z, r, 0.22, U(3, 13), 11, 6)
            cyl(x, z, r * 0.8)
            prism(x, 5.76, z, 0.22, r, 6, 30, 6)
            if R(0, 2):
                a = x - s * U(1.1, 2.37)
                detail("crystal", a, -0.12, z, U(1.43, 3.04))
                glow(a, 1.16, z, 3.35, True)
                light(a, 1.84, z, -7.78)
        for j in range(21):
            x = s * U(2, 10.64)
            z = U(-27, -7)
            detail(
                pick(["rubble", "stones", "bloom4", "bracken"]),
                x,
                -0.12,
                z,
                U(0.52, 1.82),
            )
        arch(s * 3.61, 0, -18, 4.23, 6.51, 1.21, 30, broken=3)
        a = s * 4.55
        detail("angel", a, 0.2, -25.2, 5.4)
        cyl(a, -25.2, 0.91)
        prism(a, 0, -25.2, 1.63, 1.4, 0.58, 30, 6)
    for i in range(6):
        a = U(-8, 8)
        b = U(-27, -16)
        prism(a, 7, b, 0.01, 1.46, 5, 11, 5, t=2.41)
    arch(0, 0, -26, 5.42, 8.65, 1.3, 30)
    panel(0, 0, -28.67, 6, 9, 19)
    glow(0, 2.4, -25.8, 5.53, True)
    light(0, 2, -25, -11)
    obj("chest", "cave_box", 0, -24, "Сокровище глубин", reward="relic")
    obj("page", "azure", 5.87, -12.7, "Промокшая карта", dy=0.65)
    face(5.87, 0, -12.7, 1.2, 0.82, 0.67, 30)
    block(5.87, -12.7, 1.2, 0.82)
    foe("moth", -2, -16)
    foe("moth", 3, -19)


if __name__ == "__main__":
    build()
    crypt()
    manor_rooms()
    throne()
    cavern()
    rooms.build_interiors()
    from reaches import finish
    finish()
    write()

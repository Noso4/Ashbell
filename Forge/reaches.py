"""The Port of Salt and outer parishes. All elevations are in world metres.

The roofs, stairs, sluices and weights below compile BOTH an illustration and
usable geometry. A distraction on a plate works in exactly the same world as
one on a roof: the survey never runs in a separate 'heist' scene.
"""

import carving
import math
import rooms
from math import cos, hypot, pi, sin
from mesh import (
    TAU, U, ZONES, beam, block, brazier, bridges, clear, cyl, detail, face, flame,
    floor, foe, glow, house_shadow, ip, lamp, lamppost, lanterns, light, obj, objs,
    panel, people, pick, pin, prism, q, rect, river, roads, room, setzone, stock,
    threshold, top, wall, y,
)
from stone import arch, rose, tower
from valley import altar, barrel, crossing, home, tree, well
import mesh

HALL = 32


# Stable save ids rather than indices in any of the mutable prop collections.
def cargo(key, kind, x, z, dy=0, **kwargs):
    record = dict(id=key, k=kind, zone=mesh.zone, pt=[x, floor(x, z) + dy, z])
    record.update(kwargs)
    stock.append(record)
    if not mesh.zone:
        clear(x, z, 1.14, 1.12)
    return record


def resident(key, label, job, style, route, evening=None):
    people.append(
        dict(
            id=key,
            name=label,
            job=job,
            zone=mesh.zone,
            style=style,
            route=route,
            late=evening or route,
        )
    )
    if not mesh.zone:
        for line in [route, evening or []]:
            for (a, b), (c, d) in zip(line, line[1:] + line[:1]):
                clear(
                    (a + c) / 2,
                    (b + d) / 2,
                    abs(a - c) / 2 + 1.35,
                    abs(b - d) / 2 + 1.35,
                )


def deck(x, z, w, d, h, fall=0, k=25):
    """Platform with a north high edge. If fall>0 a stair descends to the south."""
    ZONES[mesh.zone].setdefault("decks", []).append([x, z, w * 0.5, d * 0.5, h, fall])
    n = math.ceil(fall / 0.19) if fall else 1
    for j in range(n):
        a = z - d * 0.5 + (j + 0.5) * d / n
        height = h - fall * (j + 0.23) / n
        face(x, height - 0.207, a, w, d / n + 0.008, 0.207, k, 1.85, 1.05)
    for side in [-1, 1]:
        u = x + side * (w * 0.5 - 0.092)
        beam((u, h - 0.207, z - d * 0.5), (u, h - fall - 0.207, z + d * 0.5), 0.214, 26)
    if mesh.zone == 0:
        clear(x, z, w * 0.5 + 0.89, d * 0.5 + 0.8)


def festoon(p1, p2, drop=1.23, colour=0):
    a, b, c = p1
    u, v, w = p2
    steps = max(3, int(hypot(u - a, w - c) / 1.24))
    last = p1
    for j in range(steps + 1):
        t = j / steps
        pt = (
            a + (u - a) * t,
            b + (v - b) * t - 4 * drop * t * (1 - t),
            c + (w - c) * t,
        )
        if j:
            beam(last, pt, 0.035, 26, 0.68, 72)
            if j % 4 == 2:
                lamp(pt[0], pt[1] - 0.29, pt[2], 3.08 if j % 8 == 2 else 0, 0.51)
            elif j < steps:
                dx = (pt[0] - last[0]) * 0.53
                dz = (pt[2] - last[2]) * 0.53
                l = 0.46 + 0.19 * (j % 3)
                q(
                    [
                        pt,
                        (pt[0] - dx, pt[1], pt[2] - dz),
                        (pt[0] - dx * 0.37, pt[1] - l, pt[2] - dz * 0.37),
                        (pt[0] - dx * 0.42, pt[1] - l, pt[2] - dz * 0.42),
                    ],
                    [55, 56, 54][(j + colour) % 3],
                    (0.5, 0.82),
                    1.28,
                    reach=84,
                )
        last = pt


def booth(x, z, n, orient=False):
    h = floor(x, z)

    def pt(dx, dy, dz):
        return (x + dz, h + dy, z + dx) if orient else (x + dx, h + dy, z + dz)

    for s in [-1, 1]:
        for t in [-1, 1]:
            u, v, w = pt(1.75 * s, -0.36, 0.79 * t)
            face(u, v, w, 0.105, 0.105, 3.22, 26, 1.4)
            cyl(u, w, 0.066)
        beam(pt(-1.91, 2.75, s * 0.89), pt(1.91, 2.75, s * 0.89), 0.133, 26)
        q(
            [
                pt(-1.98, 3.38, 0),
                pt(1.98, 3.38, 0),
                pt(1.98, 2.67, 1.21 * s),
                pt(-1.98, 2.67, 1.21 * s),
            ],
            57 + n % 2,
            (6, 1),
            1.27 if s == 1 else 0.88,
        )
        for j in range(10):
            dx = -1.98 + j * 0.396
            q(
                [
                    pt(dx, 2.67, s * 1.21),
                    pt(dx + 0.398, 2.67, s * 1.21),
                    pt(dx + 0.34, 2.43, 1.21 * s),
                    pt(dx + 0.05, 2.43, s * 1.21),
                ],
                57 + n % 2,
                (0.631, 0.38),
                0.91,
                reach=83,
            )
        lamp(*pt(1.79 * s, 2.08, 0.78), 4.81, 0.59)
    u, v, w = pt(0, 0, 0.43)
    rooms.table(u, w, 1.0 if orient else 3.42, 3.42 if orient else 1.0, h)
    for j in range(3):
        dx = 1.11 * (j - 1)
        a, b, c = pt(dx, 0.947, 0.407)
        if j == 1:
            cargo("stock_%d" % n, "water" if n % 2 == 0 else "oil", a, c, 0.972)
            continue
        face(a, b, c, 0.88, 0.84, 0.099, 25, 1.0, 1.0, 55)
        for t in range(8):
            pos = pt(dx + (t % 3 - 1) * 0.249, 1.05, 0.67 - (t // 3) * 0.237)
            if (j + n) % 4 == 0:
                carving.place(mesh.zone, "wine", *pos, 0.64 + 0.12 * (t % 3), t * 0.812)
            else:
                k = [56, 55, 12, 42, 55][(j + n + t // 4) % 5]
                prism(*pos, 0.136, 0.087, 0.124 + 0.013 * (t % 3), k, 6, 0.57, reach=54)
    top(x, z, 2.56, 1.68, 109)
    if not mesh.zone:
        clear(x, z, 2.6, 2.6)


def galleon(x, z, scale, flag):
    def p(u, h, v):
        return (x + u * scale, h * scale, z + v * scale)

    for s in (-1, 1):
        hull = []
        for j in range(9):
            k = j / 4.0 - 1
            a = p(2.54 * (1 - k * k) * s, 1.9 + 1.91 * k * k, k * 10)
            b = p(1.47 * (1 - k * k) * s, -0.42, 9.8 * k)
            if hull:
                q([hull[-1][0], a, b, hull[-1][1]], 25, (1, 1), 0.98 if s > 0 else 0.58)
                beam(hull[-1][0], a, 0.29 * scale, 42, reach=165)
                q(
                    [
                        a,
                        hull[-1][0],
                        p(0, 1.9 + 1.91 * (k - 0.25) ** 2, (k - 0.25) * 10),
                        p(0, 1.9 + 1.91 * k * k, k * 10),
                    ],
                    25,
                )
            hull.append((a, b))
    for sh, t in [(-3.6, 12), (3.2, 15.31)]:
        beam(p(0, 1, sh), p(0, t, sh), 0.28 * scale, 26, reach=244)
        beam(
            p(-4.3, t - 1, sh - 1), p(4.3, t - 1, sh + 1), 0.211 * scale, 25, reach=244
        )
        for j in range(6):

            def sail(k, side):
                f = k / 6
                return p(
                    (4.14 - f * 0.82) * side,
                    t - 1 - f * (t - 5),
                    sh + side + 2.31 * sin(f * pi),
                )

            q(
                [sail(j, -1), sail(j, 1), sail(j + 1, 1), sail(j + 1, -1)],
                flag,
                (1.5, 0.213),
                0.96 + 0.21 * cos(j * 0.7),
            )
        for side in [-1, 1]:
            beam(
                p(side * 1.62, 2.0, sh + 2.24),
                p(0.12, t - 1, sh),
                0.041 * scale,
                23,
                reach=180,
            )
        q(
            [
                p(0, t, sh),
                p(0, t + 0.12, sh - 3.1),
                p(0, t - 0.56, sh - 2.97),
                p(0, t - 0.78, sh),
            ],
            55,
        )
        lamp(*p(0, 4.0, sh), 0, scale)
    glow(*p(0, 4, 3.1), 2 * scale)


def wharf():
    for z, length in [(69, 17), (82, 20), (99, 15)]:
        center = -171.0 - length * 0.5
        face(center, 2.06, z, length, 3.29, 0.33, 25, 1.91)
        bridges.append([center, z, length * 0.5, 1.64, 2.39])
        last = -172.6
        for j in range(5):
            for side in [-1, 1]:
                x = -172.6 - (length - 2) * j * 0.25
                a = z + side * 1.54
                face(x, -3.46, a, 0.28, 0.31, 6.78, 5, 1.28)
                cyl(x, a, 0.145)
                if j and side == 1:
                    beam((last, 2.91, a), (x, 2.91, a), 0.073, 42)
                if j % 3 == 1:
                    lamp(x, 3.57, a, 5.16, 0.63)
            last = x
    galleon(-193.8, 66.0, 0.97, 57)
    galleon(-210, 110, 0.82, 58)
    galleon(-241, 39, 1.04, 58)
    for j in range(6):
        z = 56 + j * 10
        face(-174.36, -2, z, 1.1, 10, 4.35, 2)
        for d in range(2):
            a = z + d * 4.21
            if min(abs(a - t) for t in [69, 82, 99]) < 2.33:
                continue
            prism(-174.0, 2.27, a, 0.342, 0.261, 0.82, 30, 7, 1.26)
            cyl(-174, a, 0.34)
    for a, c in [
        (-171, 93),
        (-171, 95),
        (-171.9, 92),
        (-168.6, 75),
        (-169, 76),
        (-168, 62),
        (-145.7, 91.1),
    ]:
        barrel(a, c)
    for j in range(4):
        cargo("dock%d" % j, "cedar", -167.6 + (j % 2) * 1.34, 95 + (j // 2) * 1.31)
    obj(
        "chest",
        "hold",
        -188,
        82,
        "Сундучок с «Ласточки»",
        dy=2.415 - y(-188, 82),
        reward="small",
    )


def chambers():
    # Public doors in the square; the eastern balcony leads to a separate
    # upstairs landing inside. Both may be used in either direction.
    h = 2.33
    x = -157
    z = 60
    face(x, h - 1, z, 16, 12, 13, 3, 2.55)
    block(x, z, 16, 12)
    clear(x, z, 12, 9)
    face(x, h + 11.93, z, 17.12, 13.12, 0.65, 14, 2.31)
    house_shadow(x, z, 16, 12, 13)
    for s in [-1, 1]:
        tower(x + s * 7, h, z - 5, 2.87, 18 if s == 1 else 15, 3, 1, 16)
        tower(x + s * 6.9, h, z + 4.8, 2.13, 14, 3, 1, 16)
        a = x + s * 3.85
        for u in [1.48, 6.71]:
            panel(a, h + u, 66.103, 2.36, 3.93, 16)
            panel(a - 0.32, h + u + 2.78, 66.15, 3.29, 2.11, 59)
        panel(x + 2.14 * s, h + 2.25, 66.49, 1.74, 4.72, 60)
        lamp(x + s * 1.83, h + 2.44, 67.64, 6.48, 0.851)
        for j in range(3):
            panel(x + 8.041 * s, h + 6.45, z - 3 + j * 3, 1.82, 3.91, 19, 1)
        pillar = x + s * 1.86
        face(pillar, h, 67.21, 0.41, 1.16, 4.64, 2, 2.03)
        cyl(pillar, 67.21, 0.31)
    arch(x, h, 66.79, 3.12, 4.89, 1.37, 2, roof=5.4)
    rose(x, h + 8.71, 66.062, 2.18, 18)
    panel(x, h + 3.68, 67.51, 1.25, 1.25, 62)
    threshold("scales", "Палата мер", x, h - 0.01, 66.153, 2.21, 3.27, 0, 1, HALL)
    # A loading ramp stops one tread short of the counting-house skylight.
    deck(-147, 58.2, 4, 4, 5.23)
    deck(-144, 58.2, 2, 4, 5.23)
    deck(-144, 63.19, 2, 6, 5.23, 2.9)
    threshold(
        "gallery",
        "Войти с галереи",
        -148.919,
        5.21,
        58.16,
        1.85,
        2.51,
        1,
        0,
        HALL,
        balcony=True,
    )
    for z in [56.25, 60.12]:
        face(-146.0, 2.09, z, 0.25, 0.29, 3.15, 26)
        beam((-148.8, 5.97, z), (-143.0, 5.97, z), 0.126, 26)
        lamp(-146, 6.29, z, 4.46, 0.65)
    for i in range(4):
        face(-148.55 + i * 1.21, 5.19, 56.26, 0.17, 0.211, 0.93, 26)
    cargo("cargo_gallery", "oil", -145.91, 57.27, 2.91)


def port():
    clear(-155, 82, 21, 29)
    wharf()
    chambers()
    for idx, vals in enumerate(
        [
            (-145.0, 77.0, 8, 8, 2, 54, -1),
            (-146, 97, 8, 9, 2, 55, -1),
            (-166.0, 104.0, 8, 8, 2, 54, 1, True),
        ],
        21,
    ):
        home(idx, *vals)
    tower(-137.0, 2.31, 74.0, 2.71, 10.61, 2, 1.35)
    tower(-136.0, 2.31, 96.0, 3.16, 9.15, 2, 1.51)
    for z in [85.0, 92.0]:
        arch(-139.0, 2.29, z, 5.28, 5.81, 1.4, 2, 1, broken=0 if z == 85 else 4)
    for j, (x, z) in enumerate([(-163, 91), (-163, 78), (-165, 73), (-151, 88)]):
        booth(x, z, j, j < 2)
    for j, z in enumerate([74.0, 79.0, 88.0, 96.0]):
        a, b = (-168.0, -147.0) if j < 2 else (-165.0, -148.0)
        face(a, 2.17, z, 0.19, 0.193, 6.0, 26)
        cyl(a, z, 0.12)
        festoon((a, 8.0, z), (b, 8.24, z + 1.66), 1.79, j)
    for d in [-1, 1]:
        u = -157 + d * 2.3
        brazier(u, 71.11, scale=1.12, rad=6.9)
        prism(u, 2.17, 76, 0.35, 0.22, 2.82, 30, 6, 1.33)
        cyl(u, 76, 0.31)
        lamp(u, 5.17, 76, 6.0, 0.73)
    for i, (x, z) in enumerate(
        [
            (-158.1, 93.2),
            (-139.5, 87.42),
            (-154.4, 87.0),
            (-167.0, 101),
            (-152, 70.0),
            (-160.6, 68.9),
            (-150.1, 103.1),
        ]
    ):
        lamppost(x, z, -1 if i % 2 else 1)
    altar("saltfire", -159.9, 102, "Порт Соли")
    cargo("quay_purse", "purse", -163.81, 86.78, owned=True)
    cargo("seafarer", "water", -163.01, 83.31)
    cargo("spice", "oil", -160.75, 71.81)
    for i, (x, z) in enumerate(
        [
            (-159, 79),
            (-171, 86.0),
            (-147, 85.1),
            (-156, 99.0),
            (-172, 72.0),
            (-161, 95.0),
        ]
    ):
        cargo("freight" + str(i), "cedar", x, z)
    resident(
        "enna",
        "Энна, лоцман",
        "witness",
        0,
        [(-161.1, 84.36), (-165.16, 84.12), (-170.18, 83.17)],
        [(-161.1, 84.36), (-163, 82.0)],
    )
    resident(
        "brin",
        "Брин, сборщик",
        "trader",
        1,
        [(-161, 91.2), (-157, 91.3), (-155.1, 96.0)],
        [(-151.91, 92.9), (-151.11, 96.1)],
    )
    resident(
        "vela",
        "Вела, дозорная",
        "guard",
        3,
        [(-158.1, 72.71), (-158, 83.0), (-155.67, 86.0), (-155.6, 72.71)],
    )
    resident(
        "dove",
        "Голубка, пекарь",
        "merchant",
        2,
        [(-161.21, 77.39), (-161.23, 81.35)],
        [(-162.2, 98.11), (-158, 98.01)],
    )
    resident(
        "snail",
        "Улит, грузчик",
        "worker",
        4,
        [(-171.17, 78.41), (-172, 81.97), (-185.0, 82.0)],
        [(-166, 82.17), (-168.31, 83.64)],
    )
    resident(
        "kus",
        "Кус, писарь",
        "clerk",
        5,
        [(-153, 71.33), (-152, 76.1), (-151.7, 80.34)],
        [(-152.91, 99), (-158.09, 99)],
    )


def orrery(x, h, z):
    # The nested meridians stand over a floor star. The outer hoop frames the moon.
    clear(x, z, 17, 13)
    for j in range(13):
        a = (j - 6) * 0.382
        u = x + 14 * sin(a)
        v = z - 10.8 * cos(a)
        k = U(4.4, 10.0)
        prism(u, h - 0.44, v, 0.681, 0.38, k, 30, 8)
        prism(u, h + k - 0.68, v, 0.42, 0.687, 0.58, 14, 8)
        panel(u, h + k - 3.6, v + 0.671, 1.52, 2.76, 60)
        glow(u, h + k, v, 2.7, True)
        detail("crystal", u, h + k - 0.14, v, 1.01)
        cyl(u, v, 0.53)
    rect(x, h + 0.036, z, 12, 12, 63, 1, 3.0)
    rect(x, h + 0.052, z, 6, 6, 61, 1.36, 6.0)
    for i in range(3):
        angle = i * 0.86
        prev = None
        for j in range(33):
            t = TAU * j / 32
            p = (
                x + sin(t) * (6.0 - i * 0.8) * cos(angle),
                h + 6.42 + cos(t) * (6.0 - i * 0.8),
                z + sin(t) * (6 - i * 0.8) * sin(angle),
            )
            if j:
                beam(
                    prev, p, 0.181 if i == 0 else 0.101, 42 if i != 1 else 26, 1.43, 125
                )
            if j % 4 == 2:
                detail("crystal", p[0], p[1] - 0.37, p[2], 0.78)
            prev = p
    detail("bell", x, h + 4.73, z, 3.26)
    detail("chain", x, h + 7.98, z, 4.41)
    light(x, h + 4.38, z, -10)
    glow(x, h + 4.39, z, 5.16, True)
    for sign in [-1, 1]:
        tower(x + sign * 18, h - 1.1, z - 3, 2.65, 13.0, 3, 1.28, 19)
        brazier(x + sign * 4.35, z + 7.0, scale=0.98)
    prism(x,h-.13,z,.53,.278,.65,42,8)  # meridian socket
    for i in (1,2):
        beam((x,h+12.34,z),(x,h+12.42-.8*i,z),.17,15,1.,129)
    beam((x,h+4.52,z),(x,h+5.08,z),.13,15,1.,121)
    obj("wheel", "skywheel", x, z, dy=4.56)
    cargo("firmament", "tone", x, z, 0, name="Небесный камертон", value="sky")
    cargo("astrolabe", "cedar", x - 4, z + 5)
    cargo("skyweight", "pad", x + 4, z, link="firmament", name="Гнездо противовеса")
    resident(
        "iona",
        "Иона, звездочёт",
        "sage",
        1,
        [(x - 3, z - 0.7), (x - 5, z - 6), (x - 1, z - 6)],
    )


def wayfire(x, z, index):
    """An unlit roadside signal, with a double brass kite and silk tails.
    No duplicate light: the watch, the art and the pact share one wick.
    """
    h = y(x, z)
    brazier(x, z, scale=0.71, rad=6.71)
    assert lanterns[-1][6] and abs(lanterns[-1][1] - x) < 0.01
    lanterns[-1].append("signal_%02d" % index)

    def pt(dx, dy, dz=0):
        return (x + dx, h + dy, z + dz - 0.32)

    for side in [-1, 1]:
        for a, b in [(0, 1.04), (0.12, 1.22)]:
            beam(
                pt(side * (0.23 + a), 0.09),
                pt(side * (0.41 + a), 3.34),
                0.105,
                23,
                0.94,
                115,
            )
            beam(pt(side * (0.41 + a), 3.34), pt(side * b, 4.16), 0.129, 34, 0.82, 115)
            beam(pt(side * b, 4.16), pt(0, 5.7 + 0.22 * a), 0.12, 23, 1.38, 115)
        beam(pt(0.0, 3.11), pt(1.63 * side, 3.11), 0.157, 26, 1.0)
        a = 1.44 * side
        q(
            [pt(0.78 * side, 3.03), pt(a, 3.03), pt(a, 1.55), pt(0.87 * side, 1.87)],
            54 + (index // 2) % 3,
            (1, 1),
            1.34,
            reach=83,
        )
        beam(pt(0.33 * side, 2.17), pt(0.91 * side, 3.06), 0.083, 23, 0.94)
    beam(pt(0, 5.69), pt(0, 6.31), 0.107, 23, 1.59, 115)
    prism(x, h + 6.31, z - 0.32, 0.24, 0.02, 0.38, 34, n=5, s=1.23, reach=121)
    # A chain and an empty bracket mark the cold fire even after nightfall.
    beam(pt(0, 5.65), pt(0, 4.55), 0.064, 23, 0.88)
    prism(x, h + 4.49, z - 0.32, 0.24, 0.04, 0.12, 23, n=8, s=1.0)
    beam(pt(0.41, 1.42), pt(-0.41, 1.42), 0.088, 23, 0.88)


def viaduct():
    for j in range(12):
        z = -113.1 - j * 6.73
        x = -44.61 - 3.96 * sin(j * 0.41)
        h = y(x, z) - 1.67
        arch(x, h, z, 5.5, 10.0, 1.75, 2, side=1, broken=3 if j == 5 else 0)
        if j in [2, 5, 11]:
            tower(x - 4, h, z, 2.36, 9.0, 2, 1)
        panel(x + 1, h + 5.23, z, 7.17, 2.941, 59, 1)
        if j % 2:
            lamp(x + 1.36, h + 3.64, z + 2.92, 5.31, 0.74)
    # Scattered free-standing shrines and fire circles between named settlements.
    for j, (x, z) in enumerate(
        [
            (-146, -169),
            (-118, -77),
            (-84, -127),
            (-24, -104),
            (-38, -17),
            (-134, -5),
            (-130, 140),
            (-49, 169),
            (51, 132),
            (99, 168),
            (129, 61),
            (182, 87),
            (185, -8),
            (66, -121),
            (168, -137),
            (38, -177),
            (182, -171),
            (-113, 28),
            (27, 48),
            (64, 23),
            (-55, 106),
            (-103, 91),
            (110, -62),
            (138, -13),
            (-29, 107),
        ]
    ):
        if y(x, z) < 0.4:
            continue
        clear(x, z, 3.84, 3.9)
        h = y(x, z)
        if j % 3 == 0:
            arch(x, h - 0.61, z - 1, 3.74, 4.88, 1.41, 2, broken=2)
            detail("angel", x - 1.63, h - 0.03, z, 2.94)
            panel(x - 1, h + 3.01, z - 0.18, 2.9, 2.19, 59)
        if j % 3 == 1:
            for s in [-1, 1]:
                a = x + s * 1.64
                beam((a, h - 0.66, z), (a, h + 2.744, z), 0.159)
                q(
                    [
                        (x, h + 3.26, z - 1.57),
                        (x, h + 3.26, z + 1.56),
                        (a, h + 0.443, z + 1.56),
                        (a, h + 0.443, z - 1.57),
                    ],
                    57 + j % 2,
                    (3.0, 1.0),
                    0.91,
                )
                cyl(a, z, 0.14)
            beam((x, h + 3.27, z - 1.72), (x, h + 3.27, z + 1.72), 0.15)
        if j % 3 == 2:
            for k in range(4):
                x1 = x + (k - 1.5) * 1.76
                detail(
                    "grave%d" % (k % 3), x1, y(x1, z - 1.21), z - 1.21, U(0.84, 1.75)
                )
            tree("gold", x + 2.39, z - 2.62, 9.41)
        if j % 2:
            wayfire(x - 1.92, z + 1.27, j)
            cargo("refuge_%d" % j, "water" if j % 4 == 1 else "oil", x - 1.0, z + 0.7)
        else:
            lamppost(x + 2.46, z + 0.51, -1)
        if j % 3 == 1:
            obj(
                "chest",
                "traveller_%d" % j,
                x,
                z + 0.13,
                "Походный ларец",
                reward="small",
            )
        else:
            obj("herb", "starbloom_%d" % j, x, z + 0.12, "Звездоцвет")


def gardens():
    # The flooded cloister. A broken rose window is all that remains of the roof.
    x = -118
    z = -121
    h = 15
    clear(x, z, 14.44, 11.96)
    for s in [-1, 1]:
        for j in range(4):
            v = z - 7 + j * 5.58
            arch(
                x + 8.16 * s,
                h - 0.1,
                v,
                4.94,
                8.421,
                1.08,
                30,
                1,
                broken=0 if j < 3 else 5,
            )
            panel(x + 7.63 * s, h + 5.47, v, 5.55, 3.32, 59, 1)
            if j % 2 == 1:
                tree("teal", x + 11.28 * s, v, 11.55)
            detail("briar", x + 6.4 * s, h, v - 0.4, 1.51)
        tower(x + 6.31 * s, h, z - 9.32, 2.61, 12, 30, 1, 19)
        prism(x + 3.27 * s, h, z - 5, 0.56, 0.34, 4.2, 14, 6)
        cyl(x + 3.27 * s, z - 5, 0.55)
        flame(x + 3.27 * s, h + 4.12, z - 5, 1.2, 7)
    rose(x, h + 7.02, z - 8.0, 3.93, 18)
    arch(x, h, z - 8, 7.0, 9.91, 2, 30, broken=1)
    for j in range(5):
        rect(x, h + 0.012, z - 4.0 + j * 2.41, 3.0, 2.41, 63, 1.2, 2.4)
    detail("angel", x, h, z - 5, 4.22)
    light(x, h + 2.36, z - 3, -7.0)
    cargo("pilgrims", "tone", x, z - 1, name="Камертон прилива", value="tide")
    cargo("spring_jar", "water", x + 3.71, z - 1.16)
    cargo("spring_jar2", "water", x + 2.71, z - 1.33)
    cargo("basin", "font", x + 4, z + 2, name="Наполнить кувшин")
    resident(
        "ava", "Ава, певчая", "singer", 2, [(-121, -117), (-122, -123), (-120, -125)]
    )
    # A grove on the upper road, loaded with scarlet lanterns.
    x = 139
    z = -156
    clear(x, z, 11.0, 15)
    for j in range(6):
        a = z - 9 + j * 4.05
        for s in [-1, 1]:
            u = x + s * (5.3 + 0.51 * sin(j))
            tree("copper" if j % 3 else "gold", u, a, U(11.5, 15.1))
            lamp(u - s, h + 7.44, a, 5.6, 0.85)
            detail("briar", u - s * 0.49, 19.8, a, 1.82)
        if j % 2:
            festoon((x - 5, 25.6, a), (x + 5, 25.6, a), 1.49, j)
    tower(140, 19.0, -169.0, 3.84, 13.0, 2, 0.8)
    cargo("red_purse", "purse", 142, -158)
    obj("chest", "rain_box", 139, -164, "Дар за дорогу", reward="home")
    # Warm springs to the south of the new bridge.
    x = 150
    z = 151
    clear(x, z, 12, 6)
    for s in [-1, 1]:
        for j in range(6):
            a = z - j * 4.6
            b = x + s * (3.29 + j * 2.93)
            u = y(b, a)
            prism(b, u - 0.75, a, 1.11, 0.712, 6.32, 30, 8, 1.97)
            cyl(b, a, 0.821)
            prism(b, u + 5.43, a, 0.831, 1.17, 0.53, 14, 8)
            detail("crystal", b, u + 5.97, a, 1.71)
            glow(b, u + 6.42, a, 3.17, True)
            if not j % 2:
                lamp(b - s, u + 1.88, a, 6.0, 0.781)
    rect(150, 4.324, 151.0, 5, 5, 61, 1.42, 5)
    cargo("grotto_jar", "water", 147, 152)
    cargo("southern_spring", "font", 150, 149, name="Вода горячих ключей")
    resident("theo", "Тео, банщик", "merchant", 4, [(147, 153), (154, 153)])


def foundry():
    x = 157
    z = -52
    h = 10.0
    clear(x, z, 17, 17)
    home(24, 168.0, -55.0, 9.0, 8.5, 2, 54, -1, False, True)
    home(25, 145.0, -46.0, 8.34, 8.34, 1, 55, 1, False, True)
    for u, v in [(146, -63), (151, -64), (165, -66), (170, -65)]:
        height = U(10, 18)
        prism(u, h - 1, v, 2.23, 1.31, height, 3, 9, 2.07)
        cyl(u, v, 2.0)
        prism(u, h + height - 1.61, v, 1.44, 1.6, 0.81, 15, 9)
        flame(u, h + height - 1, v, 2.31, 10.0)
        for n in range(3):
            panel(u, h + 3 + n * 2.16, v + 1.94, 1.12, 1.67, 16)
        glow(u, h + height, v, 7.31)
    for side in [-1, 1]:
        v = x + side * 3.7
        face(v, 9.5, -59.0, 0.79, 1.64, 7.82, 30, 2.31)
        block(v, -59.0, 0.8, 1.64)
        beam((v, h + 6.2, -59.0), (x, h + 8.43, -59.0), 0.51, 15)
        brazier(v, -56.69, scale=1.14, rad=8.33)
        panel(v, 12.96, -58.11, 2.14, 4.41, 60)
        for j in range(3):
            a = z + 2.5 * j
            b = x + side * 3.4
            prism(b, h, a, 0.93, 0.67, 1.31, 3, 7, 1.12)
            cyl(b, a, 0.9)
            flame(b, h + 1.34, a, 0.74, 5.38)
    rect(x, h + 0.017, -58.0, 6.0, 6.0, 63, 1.18, 2.0)
    detail("bell", x, 14.62, -59, 3.14)
    detail("chain", x, 17.7, -59, 0.91)
    cargo("forge", "tone", 157, -58.0, name="Камертон жара", value="heat")
    cargo("forge_jar", "oil", 161.26, -54)
    cargo("forge_jar2", "oil", 153.2, -54.3)
    cargo("forge_weight", "cedar", 158.1, -49)
    resident(
        "kar",
        "Кар, литейщик",
        "smith",
        1,
        [(159, -55), (159, -59), (156, -61), (155, -55)],
    )
    resident(
        "fil",
        "Филь, сторож",
        "guard",
        3,
        [(151, -43), (151, -55), (154, -54), (162, -53.94), (161, -44)],
    )
    altar("firelight", 149.4, -56.12, "Литейная")


def perfume():
    # The saffron terraces, with long furrows facing a chain of greenhouses.
    home(26, -94.0, 166.0, 8.2, 7.9, 2, 54, -1, True)
    for j in range(4):
        x = -102.6 + 5 * j
        for side in [-1, 1]:
            for l in range(3):
                z = 153.2 + l * 2.13
                beam((x + 1.83 * side, 7.83, z), (x + 1.66 * side, 10, z), 0.127, 26)
                beam((x + 1.66 * side, 10, z), (x, 11.1, z), 0.132, 15)
                if not l:
                    cyl(x + 1.81 * side, z, 0.077)
            q(
                [
                    (x, 11.1, 153.2),
                    (x, 11.1, 157.44),
                    (x + 1.72 * side, 10, 157.44),
                    (x + 1.72 * side, 10, 153.2),
                ],
                58,
                (5, 1),
                1.24,
            )
        for i in range(6):
            detail("rose", x - 1.37, 7.85, 153.28 + i * 0.79, 1.296)
    for u, c in [(-103.0, 166.0), (-85.0, 166.0), (-91.0, 161.0)]:
        lamppost(u, c)
    clear(-94, 163, 12, 11)
    cargo("petals", "purse", -88.0, 163.0)
    resident(
        "cherry", "Вишня, садовница", "merchant", 0, [(-93.0, 161.0), (-100, 161.13)]
    )
    clear(8, 158, 17, 12)
    for j in range(6):
        a = j * TAU / 6
        x = 8 + 12 * sin(a)
        z = 158 + 10 * cos(a)
        tree("gold" if j % 2 else "oak", x, z, U(11, 15))
        brazier(x - sin(a), z - cos(a), scale=0.73)
        festoon((x, 17.0, z), (8.0, 18.3, 158.0), 1.61, j)
    well(8, 158)
    booth(1, 158, 6, True)
    booth(13, 152, 7, False)
    arch(8, 11.0, 145.0, 5.7, 6.4, 1.33, 2)
    panel(8, 15.92, 145.86, 7.34, 2.44, 59)
    cargo("mayday", "purse", 13.7, 164.0, owned=True)
    resident("lime", "Липа, торговка", "merchant", 2, [(4.0, 155.0), (4.7, 161.4)])
    resident(
        "ram",
        "Баран, обходчик",
        "guard",
        3,
        [(11.0, 155.0), (17.0, 159.0), (11.0, 164.0), (5.0, 164.0)],
    )
    for j in range(426):
        x = U(-109.0, -77.0)
        z = U(152.0, 178.0)
        if abs(x + 94) < 6 or abs(z - 160) < 2 or roads.getpixel(ip(x, z)) > 100:
            continue
        detail(
            "bloom3" if j % 3 else "bloom0",
            x,
            y(x, z) - 0.11,
            z,
            U(0.47, 0.85),
        )


def first_street():
    # Thread the port's motifs through old streets, not just new rooms.
    for j, (a, b, dx, dz, l) in enumerate(
        [
            (-4.42, 90.0, 5.81, 94.0, 5.7),
            (-8.71, 77.23, 4.8, 76.0, 5.12),
            (-11.0, 56.44, 8.0, 58.14, 6.94),
            (-12.42, 94.1, -18.38, 89.0, 5.11),
            (-34, 68, -25, 72.84, 4.34),
        ]
    ):
        festoon((a, y(a, b) + l, b), (dx, y(dx, dz) + l + 0.2, dz), 1.26, j)
    for j, (a, b) in enumerate(
        [
            (-4.65, 89.78),
            (5.48, 94),
            (-8.84, 77.11),
            (4.52, 77.42),
            (-5.0, 86.1),
            (5.0, 90.52),
            (-7.81, 64),
            (-1, 53.2),
        ]
    ):
        h = y(a, b)
        if j < 4:
            panel(a, h + 2.98, b, 2.27, 2.64, 60, 1)
            panel(a + 0.06, h + 4.67, b - 0.64, 3.04, 2.71, 59, 1)
        else:
            if j == 7:
                continue
            prism(a, h - 0.078, b, 0.321, 0.41, 0.584, 42, 8, 1)
            detail("rose", a, h + 0.51, b, 1.42)
    booth(-5.24, 72.82, 4, True)
    booth(6.62, 68.9, 5, True)
    cargo("first_weight", "cedar", 2.97, 94.41)
    cargo("first_jar", "water", -2.93, 97.53)
    cargo("soot", "oil", -3.18, 89.65)
    cargo("copper", "purse", -4.27, 75.99, owned=True)
    cargo("fountain", "font", -6.96, 69.82, name="Набрать воду из колодца")
    resident(
        "lute",
        "Лада, трактирщица",
        "merchant",
        0,
        [(-2.57, 90.71), (-2.27, 84.97), (-2.53, 80.2)],
        [(-2.54, 90.38), (-2.43, 93.22)],
    )
    resident(
        "roan",
        "Рыжий, гонец",
        "courier",
        4,
        [(1.71, 74.06), (1.98, 88.63), (1.13, 93.0), (0.63, 96.71)],
        [(1.24, 69.92), (1.1, 83.1)],
    )
    resident(
        "watch",
        "Фрол, страж",
        "guard",
        3,
        [(1.0, 72.0), (1.0, 80.0), (0.24, 86.0), (-0.75, 88.7)],
        [(-0.71, 70.2), (-0.34, 84.37), (0.41, 94.22)],
    )
    resident(
        "mint",
        "Мята, цветочница",
        "worker",
        2,
        [(3.35, 71.1), (3.91, 67.97), (0.68, 66.31)],
    )
    resident(
        "ashore",
        "Бор, рыбак",
        "worker",
        4,
        [(-82.0, 41.4), (-88, 43.1), (-86.37, 39.0)],
    )
    resident("toma", "Тома, мукомол", "merchant", 5, [(-61.22, 80.04), (-60, 76.77)])
    # Sculpted sides on the lake, offset from the old route into the grotto.
    for j in range(3):
        u = -90.0 - j * 5.4
        v = -37.0 - j * 1.3
        tower(u, y(u, v) - 0.9, v, 2.52, 12 + j * 4, 30, 1.2, 19)
    for i in range(4):
        x = -82.9 + (i - 1.5) * 1.17
        if i in (0, 3):
            face(x, 0.83, 34.31, 0.16, 0.23, 3.47, 25)
            lamp(x, 3.91, 34.31, 6.31, 0.62)
    festoon((-84.71, 4.36, 34.31), (-81.10, 4.36, 34.31), 0.41)
    for j in range(1450):
        if j < 970:
            t = U(0, TAU)
            u = -77 + cos(t) * U(38.5, 41)
            v = 1 + sin(t) * U(33, 35)
        else:
            u = U(-169, 193)
            v = river(u) + pick([-1, 1]) * U(4.3, 6.52)
        h = y(u, v)
        if (
            -0.25 < h < 1.1
            and roads.getpixel(ip(u, v)) < 10
            and not (-86 < u < -81 and 24 < v < 40)
        ):
            carving.place(0, "reed", u, h, v, U(0.55, 1.12), U(0, TAU))
    for i, (u, v) in enumerate(
        [
            (-91.0, 36.4),
            (-101.2, 37.18),
            (-78.5, 38.6),
            (-99.17, 27.0),
            (-58.0, 35.0),
            (-92.81, 48.0),
        ]
    ):
        if y(u, v) > 0.1:
            tree("teal" if i % 3 else "gold", u, v, U(8.23, 13.2))
    # Thin actual geometry along door lintels, avoiding the walking plane.
    for e in objs:
        if e["zone"] != 0 or "door" not in e:
            continue
        x, h, z = e["pt"]
        w, u, a, b = e["door"]
        for j in (-1, 1):
            count = 2 if j == 1 else 1
            for n in range(count):
                k = j * (w * 0.71 + n * 0.481)
                panel(
                    x + a * (0.194 + n * 0.14) + b * k,
                    h + u - 0.57 - n * 0.31,
                    z + b * (0.194 + n * 0.14) - a * k,
                    1.68,
                    1.27,
                    59,
                    int(bool(a)),
                    0.93,
                    61,
                )


def outer_towns():
    for k, label, x, z in [
        ("harbor", "Порт Соли", -157, 82),
        ("ruins", "Тихий хор", -118, -121),
        ("stars", "Палата звёзд", -22, -162),
        ("scarlet", "Роща обетов", 139, -156),
        ("kilns", "Литейная", 157, -52),
        ("steam", "Горячие ключи", 150, 151),
        ("fair", "Солнечный торг", 8, 158),
        ("glass", "Охряные сады", -94, 163),
    ]:
        pin(k, label, x, z, 16, "house")
    crossing(166, True)
    port()
    gardens()
    perfume()
    foundry()
    orrery(-22, 21.0, -162)
    viaduct()
    first_street()
    for j, (k, x, z) in enumerate(
        [
            ("moth", -145.0, -34.0),
            ("revenant", -128.0, -104.0),
            ("revenant", -92.0, -175.0),
            ("moth", -36.0, -134.0),
            ("revenant", -1.0, -144.0),
            ("moth", 73.0, -141.0),
            ("revenant", 113.0, -146.0),
            ("revenant", 147.0, -97.0),
            ("moth", 177.0, -72.0),
            ("moth", 136.0, -14.0),
            ("revenant", 166.0, 5.8),
            ("revenant", 174.0, 75.0),
            ("moth", 171.0, 118.0),
            ("moth", 116.0, 154.0),
            ("revenant", 54.0, 132.0),
            ("moth", -45.0, 147.0),
            ("revenant", -127.0, 129.0),
            ("moth", -149.0, 44.0),
        ]
    ):
        clear(x, z, 2.24, 2.24)
        scouts.append((k, x, z, "rim" + str(j)))


scouts = []


def weights_hall():
    setzone(HALL)
    a = 14
    b = 16
    area = ZONES[HALL]
    area.update(
        title="Палата мер", tag="АРХИВ ДОЛЖНИКОВ", entry="scales", spawn=[0, 13.86]
    )
    room(-a, -b, a, b)
    rect(0, 0, 0, 28, 32, 29, 0.96, 2.72)
    rect(0, 10, 0, 28, 32, 25, 0.41, 2.81)
    for s in [-1, 1]:
        wall(-a, s * b, a, s * b, -0.08, 10, 3, 2.8, 0.91)
        wall(s * a, -b, s * a, b, -0.08, 10, 30, 2.41, 0.92)
        for t in [-1, 1]:
            for j in range(2):
                x = s * (4.22 + 6.05 * j)
                panel(x, 3.61, t * (b - 0.11), 2.91, 5.21, 19 if j % 2 else 16)
                panel(x, 7.12, t * (b - 0.14), 3.27, 2.42, 59)
            panel(s * 1.85, 4.8, t * (b - 0.13), 2.4, 4.69, 60)
        for j in range(5):
            z = -13.0 + 6.38 * j
            if s < 0 or j != 2:
                panel(s * (a - 0.11), 3.58, z, 2.46, 4.31, 19, 1)
            face(s * (a - 0.11), 0, z + 2.21, 0.52, 0.491, 10, 2, 1.62)
            if j % 2 == 0:
                light((a - 1.88) * s, 5.2, z, -6.45)
        face(5.12 * s, 0.0, -5, 6.94, 0.68, 10, 3, 1.9)
        block(5.12 * s, -5, 6.94, 0.68)
        face(s * 12.82, 0.0, -5, 2.42, 0.68, 10, 3)
        block(s * 12.82, -5, 2.42, 0.68)
        for j in [-1, 1]:
            panel(5.1 * s, 1.26, -5.0 + j * 0.372, 3.57, 6.87, 60)
        arch(
            10.11 * s,
            0.0,
            -5.0,
            3.04,
            7.5 if s > 0 else 4.11,
            0.86,
            30,
            roof=10,
            bind=False,
        )
        for j in range(3):
            z = -9.82 - j * 2.27
            rooms.cabinet(13.47 * s, z, True)
        for z in [7.0, -1.0, -9.0]:
            prism(5.21 * s, -0.061, z, 0.57, 0.43, 9.91, 3, 9, 2.62)
            prism(5.21 * s, 0.014, z, 0.892, 0.814, 0.71, 15, 9)
            cyl(5.21 * s, z, 0.71)
            panel(5.21 * s, 6.34, z + 0.891, 2.7, 2.69, 59)
            lamp(4.38 * s, 2.12, z, 6.61, 0.86)
        for z in [11.0, 5.52, -2.0, -8.6, -13.0]:
            beam((a * s, 9.21, z), (0.0, 9.79, z), 0.29, 26)
        for z in [-10.68, 10.67]:
            brazier(s * 2.72, z, scale=1.14)
        for j in [0, 1]:
            x = (6.9 + 2.71 * j) * s
            if s > 0 and j == 1:
                continue
            rooms.table(x, 10.94, 2.2, 1.07)
            for k in range(4):
                rooms.bottle(
                    x - 0.79 + k * 0.46,
                    0.93,
                    10.68,
                    [28, 42, 50, 26][k],
                    0.29 + 0.09 * k,
                )
        rooms.table(s * 8.0, -12.6, 4.0, 1.62)
        for j in range(4):
            carving.place(
                HALL, "register", s * (7.06 + j * 0.736), 0.927, -12.3, 0.73, 0.04 * j
            )
    arch(0, 0, -5, 3.31, 5.82, 0.77, 2, roof=10, bind=False)
    face(0, 6.2, -5.0, 3.5, 0.92, 3.81, 2)
    rect(0, 0.014, 5.72, 3.3, 19.85, 39, 1.36, 3.65)
    for z in [-7.13, -11.15, -15.17]:
        rect(0, 0.015, z, 3.95, 4.02, 63, 1.2, 4.0)
    # Portal on the loading balcony opens above the weighbridge. Access is two-way.
    deck(11.1, 0.67, 5.76, 4.1, 2.9)
    deck(10.29, 5.7, 2.55, 6, 2.9, 2.9)
    deck(10.05, -5.36, 2.54, 8, 2.9)
    deck(10.06, -10.48, 3.19, 2.35, 2.9)
    for z in [1.74, -3.17, -7.52, -10.81]:
        face(11.02, 0, z, 0.18, 0.231, 3.0, 26)
        lamp(9.11, 4, z, -4.1, 0.61)
    # The west bay is held by a pitch-soaked brace. The east hatch is
    # counterweighted. The centre door accepts the captain's key or an order.
    cargo("portcullis", "lock", 0, -5, name="Решётка архива", width=3.41)
    cargo("timber", "brace", -10.14, -5, name="Смоляной засов", width=3.22)
    cargo("scaffold", "lift", 10.05, -5, 2.9, name="Затвор весовой", width=3.1)
    cargo("weight", "pad", 11.72, 0.6, 2.9, name="Чаша весов", link="scaffold")
    cargo("ballast", "cedar", 9.16, 0.41, 2.9)
    cargo("measure", "cedar", -7.92, 4.74)
    cargo("library", "cedar", -10.4, 4.46)
    cargo("sealing_oil", "oil", -9.0, 1.72)
    cargo("water_carafe", "water", -9.81, 0.44)
    cargo("tithe", "purse", -7.64, 10.99, 0.94, owned=True)
    cargo("bounty", "purse", 5.16, -14.0, owned=True)
    beam((-3.37,2.49,-2.73),(-3.37,10.8,-2.73),.081,23,.97)
    cargo("alarum", "gong", -3.37, -2.73, name="Сигнальная цепь")
    lamp(-11.61, 2.34, -3.71, 6.42, 0.86)
    lamp(11.6, 4.81, -2.0, 6.27, 0.68)
    rooms.table(0.0, -12.44, 3.91, 1.89)
    cargo("register", "register", 0, -11.92, 0.93, name="Книга долгов", owned=True)
    detail("votive", -1.0, 0.947, -12.51, 0.69)
    light(-0.26, 2.38, -12.39, 5.94)
    rose(0, 6.41, -15.86, 2.96)
    detail("angel", 0, 0.0, -14.75, 3.7)
    cyl(0, -14.72, 0.54)
    obj(
        "memento",
        "story_scales",
        -6.29,
        11.13,
        "Распорядок стражи",
        dy=0.958,
        text="Дозорный, сдай ключ начальнику или спрячь под плащ со спины. Восточную чашу держи пустой, пока везут книги. У западного засова никакого огня! Если масло разлито, принеси кувшин с водой.",
    )
    threshold("leave", "К рынку", 0, 0.007, 15.87, 2.26, 3.32, 0, -1, -1)
    threshold(
        "from_gallery",
        "К погрузочному трапу",
        13.89,
        2.914,
        0.73,
        1.96,
        2.56,
        -1,
        0,
        -1,
        balcony=True,
    )
    resident(
        "keeper",
        "Гарт, ключник",
        "warden",
        3,
        [(-2.7, 6.1), (-2.75, 0.26), (3.61, 0.26), (3.61, 6.1)],
        [(2.56, 1.04), (2.73, 7.0), (-2.67, 7.0), (-2.64, 1.0)],
    )
    resident(
        "duty",
        "Оса, ночная стража",
        "guard",
        3,
        [(-7.39, -7.31), (7.2, -7.3), (7.15, -10.29), (-7.61, -10.33)],
        [(5.0, -12.25), (-4.73, -12.29), (-4.74, -7.83), (4.21, -7.89)],
    )
    resident("scribe", "Орс, казначей", "clerk", 1, [(-8.41, 9.81), (-6.2, 9.77)])


def extra_furnishings():
    # Set dressing belongs to a specific trade, not every object in every house.
    for i, (key, name, where, a, b, loft) in enumerate(rooms.HOUSES):
        zone = i + 5
        setzone(zone)
        level = 6.88 if loft else (5.98 if i >= 14 or i in (5, 11, 13) else 4.28)
        for s in [-1, 1]:
            for n in range(2):
                panel(
                    s * (a - 0.25),
                    level - 2.61,
                    2.59 - n * 2.33,
                    3.27,
                    2.49,
                    59,
                    1,
                    0.94,
                )
            if i in (0, 2, 4, 6, 7, 14, 21, 22, 23, 24, 26):
                for j in range(2):
                    x = s * (2.32 + j * 0.73)
                    h = level - 0.31
                    z = b - 0.519
                    detail("chain", x, h - 1.31, z, 1.41)
                    detail("rose" if i != 4 else "briar", x, h - 1.56, z, 0.924)
        if i in (0, 21, 22, 26):
            wall_z = -0.73 if loft else -b + 0.27
            for j in range(3):
                h = 1.379 + j * 0.61
                x = -2.06 if i == 0 else 2.13
                face(x, h, wall_z, 1.67, 0.33, 0.113, 25, 1.7)
                for k in range(4):
                    rooms.bottle(
                        x - 0.621 + k * 0.398,
                        h + 0.125,
                        wall_z,
                        [28, 42, 26, 55][k],
                        0.261 + k * 0.054,
                    )
        if i in (1, 5, 10, 11, 12, 13, 20, 21, 23, 24, 25):
            cargo("urn_" + key, "oil" if i % 2 else "water", -1.61, b - 1.06)
        if i in (4, 9, 14, 15, 19, 21, 24):
            cargo("purse_" + key, "purse", 0.43, -b + 1.42, 2.86, owned=True)
        if i in (21, 22, 23, 24, 25, 26):
            panel(
                -1.34,
                1.32,
                (-0.63 if loft else -b + 0.19),
                1.59,
                1.79,
                62 if i in (21, 23) else 61,
            )
        if i in (6, 11, 21, 22, 25):
            resident(
                "host_" + key,
                [
                    "Аня, пекарь",
                    "Тихон, паломник",
                    "Фин, лоцман",
                    "Лёля, хозяйка",
                    "Ир, красильщик",
                ][[6, 11, 21, 22, 25].index(i)],
                "merchant",
                [2, 1, 4, 0, 5][[6, 11, 21, 22, 25].index(i)],
                [(1.84, b - 1.31), (2.26, b - 2.31)],
            )
    # Lanterns, water, cargo and the sound of the floor matter outside the port as well.
    for zone, x, z in [
        (1, -1.9, 15.5),
        (1, 1.84, -9.1),
        (2, 2.6, 8.0),
        (3, 5.0, 18.0),
        (4, 3.0, 4.0),
    ]:
        setzone(zone)
        index = len(stock)
        cargo("recess_%s" % index, "water", x, z)
        cargo("box_%s" % index, "cedar", x + 0.77, z - 1.0)
    setzone(0)


def finish():
    weights_hall()
    extra_furnishings()
    for kind, x, z, ident in scouts:
        foe(kind, x, z, ident)

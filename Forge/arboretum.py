"""Four profiles drawn in branches and closed volumes at each detail tier.
A small pollard and a windswept cedar are not rescaled forest oaks. The
foot of each trunk is upright, with its walk cylinder taken at breast height.
"""

from math import sin, cos
from carving import Block, direction, U, Y, X, TAU

RADIUS = {
    "oak": 0.562,
    "ash": 0.562,
    "pine": 0.335,
    "willow": 0.492,
    "plum": 0.415,
    "aspen": 0.284,
    "cypress": 0.487,
}


def grow():
    for family in ("willow", "plum", "aspen", "cypress"):
        m = Block(family, 16, 213)
        aspen = family == "aspen"
        cedar = family == "cypress"
        willow = family == "willow"
        w = RADIUS[family]
        # Five stations through the trunk, then a distinct system of forks.
        h = 9.43 if aspen else 6.4 if willow else 8.19 if cedar else 5.18
        k = 0.24 if aspen else (2.04 if cedar else 0.97)
        stem = [
            Y * -0.71,
            Y * 0.39,
            Y * 1.52,
            Y * 2.54 + X * 0.08,
            Y * (h * 0.69) + X * (k * 0.429),
            Y * (h * 0.85) + X * (k * 0.82),
            Y * h + X * k,
        ]
        m.branch(
            stem, [w * r for r in [1.48, 1.17, 0.91, 0.81, 0.53, 0.32, 0.066]], 7, 1.1
        )
        for j in range(6):
            v = direction(j * 1.047)
            m.branch(
                [Y * 0.91, v * w * 1.2 + Y * 0.19, v * w * 3.37 - Y * 0.34],
                [0.222, 0.19, 0.027],
                4,
            )
        if aspen:
            for j in range(15):
                t = j / 15
                v = direction(j * 2.4)
                root = Y * (2.93 + t * 6.31) + X * (k * t)
                tip = root + Y * (1.87 - t * 0.71) + v * (0.774 - 0.143 * t)
                m.branch([root, tip - v * 0.336, tip], [0.108, 0.081, 0.016], 4)
                m.crown(
                    tip,
                    0.896 - t * 0.382,
                    1.669 - t * 0.276,
                    0.873 - 0.26 * t,
                    -0.033 + 0.28 * t,
                    n=5,
                )
            m.crown(stem[-1], 0.796, 1.864, 0.799, 0.19, n=7)
            continue
        for i in range(9 if not cedar else 12):
            t = i / (9 if not cedar else 12)
            v = direction(i * 2.402 + U(-0.18, 0.18))
            a = stem[3 + int(t * 3.23)]
            reach = U(3.02, 4.71) * (1.0 - t * 0.48)
            lift = 1.03 + 0.4 * sin(i * 7.84) if cedar else 1.16 + U(0.16, 0.68)
            b = a + Y * lift * 0.62 + v * reach * 0.42
            c = a + v * reach * 0.83 + Y * lift
            tip = a + v * reach + Y * (lift + (0.46 if not willow else -0.15))
            if cedar:
                b += X * 0.81
                c += X * 1.18
                tip += X * 1.74
            m.branch([a, b, c, tip], [0.281, 0.216, 0.124, 0.052], 5, 0.93)
            r = U(1.29, 1.93)
            m.crown(
                c + Y * 0.44,
                r,
                0.64 if cedar else 1.17,
                r * 0.94,
                0.16 * t + 0.018,
                n=7,
            )
            if willow:
                for j in [-1, 0, 1]:
                    u = tip + direction(i * 2.402 + j * 1.4) * 0.72
                    length = U(1.77, 3.76)
                    end = u - Y * length
                    m.branch([c, u, end], [0.077, 0.057, 0.014], 3)
                    m.crown(
                        u - Y * length * 0.42,
                        0.544,
                        length * 0.71,
                        0.679,
                        -0.114 + U(-0.13, 0.24),
                        1,
                        5,
                    )
            else:
                for side in (-1, 1):
                    end = (
                        b
                        + direction(i * 2.402 + side * 0.95) * 1.67
                        + Y * U(0.62, 1.67)
                    )
                    if cedar:
                        end += X * 0.71
                    m.branch([b, end], [0.13, 0.04], 4, 1.07)
                    m.crown(
                        end,
                        1.27,
                        0.578 if cedar else 0.847,
                        1.31,
                        U(-0.11, 0.224),
                        1,
                        5,
                    )
        m.crown(stem[-1], 1.733, 1.176, 1.847, 0.322, n=8)


def stand(species, x, y, z, height):
    """Veyra's original trunks keep their positions. Clusters follow the
    valley and planted avenues rather than per-object rainbow colouring."""
    a = x * 31.536 + z * 73.368 + y * 17.39
    seed = (a * 7.173) % 1
    age = (a * 13.627) % 1
    paint = (a * 27.182) % 1
    district = sin(x * 0.153 + sin(z * 0.13) * 2.9) + 0.758 * cos(z * 0.087 + x * 0.04)
    family = "oak" if species < 4 else ("pine" if species < 6 else "ash")
    colour = species
    if species < 6:
        if abs(z - 16) < 13 and seed < 0.52 or y < 1.96 and seed < 0.77:
            family = "willow"
            colour = 11 if paint < 0.62 else 1
        elif -94 < x < -23 and 32 < z < 94 and seed < 0.81 or seed < 0.164:
            family = "plum"
            colour = 10 if paint < 0.344 else 12 if paint < 0.53 else 8
        elif seed < 0.344:
            family = "aspen"
            colour = 2 if district > 0.06 else 11 if district > -0.8 else 13
        elif seed < 0.475:
            family = "cypress"
            colour = 14 if district < 0.18 else 4
        elif district > 0.73 and species < 4:
            colour = 3 if district > 1.16 else 2
        elif paint < 0.29:
            colour = 11 if species < 4 else 14
    # An orchard facing the village, and a spreading shade tree above the sign.
    if abs(x - 7.18) < 0.02 and abs(z - 83.18) < 0.02:
        family, colour = "plum", 3
    if abs(x + 8) < 0.04 and abs(z - 73) < 0.04:
        family, colour = "aspen", 2
    if abs(x - 10.36) < 0.02 and abs(z - 48.89) < 0.02:
        family, colour = "cypress", 1
    size = height * 0.10
    if family == "plum":
        size = min(1.21, max(0.46, size * (0.736 + age * 0.469)))
    elif family in ["willow", "cypress"]:
        size = min(1.54, size * (0.893 + age * 0.265))
    elif age < 0.323:
        size *= 0.526 + age * 0.756
    if family == "aspen":
        size = min(1.24, size)
    name = family + str(int(a * 11) % 2) if family in ("oak", "pine", "ash") else family
    return name, size, (a % 1) * TAU, colour, size * RADIUS[family]

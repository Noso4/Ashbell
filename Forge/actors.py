"""Only the first-person overlay lives here. See figures.py for the actors."""

from paint import art, blank, pal

ink, cold, shadow, rust, copper, amber, gold, tip = pal(
    "100f21 202038 372237 673038 af4a27 ea8938 ffca62 fff3be"
)
sea = pal("0d152c 122a49 134666 147078 21aaa4 4fede0 befff2 fffff1")
slate = pal("11132b 24213f 393452 575276 7d7a8c 9cb5b7 e9e4c7 fffde5")


def pen(d):
    def p(c, *xy):
        d.polygon(xy, c)

    def l(c, *xy, w=1):
        d.line(xy, c, w)

    def jewel(x, y, u, v, h):
        p(h[0], x, y - v - 1, x + u + 1, y, x, y + v + 1, x - u - 1, y)
        p(h[4], x, y - v, x + u, y, x, y + v, x - u, y)
        p(h[2], x + u, y, x, y + v, x + u // 3, y)
        p(h[5], x - u, y, x, y - v, x - 1, y + v // 2)
        l(h[6], x - u + 1, y, x, y - v + 1)
        l(h[7], x - 1, y, x, y - v // 2)

    return p, l, jewel


def pilgrim():
    m, d = blank(79, 195)
    p, l, jewel = pen(d)
    # Bell-tree: split yew with a blade of sea glass between the two brass crescent tips.
    line = (3, 199, 26, 88, 28, 72, 31, 65, 42, 62, 52, 54)
    l(ink, *line, w=10)
    l(shadow, *line, w=6)
    l(rust, 1, 194, 22, 89, 25, 70, 50, 54, w=2)
    l(amber, 21, 102, 24, 85)
    l(copper, 1, 194, 9, 156)
    ring = (
        6,
        26,
        8,
        17,
        13,
        10,
        23,
        5,
        33,
        2,
        44,
        3,
        60,
        8,
        68,
        17,
        71,
        26,
        71,
        39,
        66,
        49,
        54,
        57,
        36,
        62,
        24,
        57,
        12,
        46,
        6,
        34,
        6,
        26,
    )
    l(ink, *ring, w=5)
    l(rust, *ring, w=3)
    l(gold, 6, 26, 8, 17, 13, 10, 23, 5, 33, 2, 44, 3, 60, 8)
    l(amber, 71, 25, 71, 39, 66, 49, 54, 57)
    l(copper, 6, 34, 12, 46, 24, 57)
    jewel(40, 32, 17, 26, sea)
    p(sea[3], 40, 9, 54, 32, 42, 25, 42, 19)
    p(sea[6], 40, 53, 41, 38, 48, 36)
    p(sea[7], 39, 37, 29, 32, 35, 29, 39, 19, 41, 30, 50, 32, 42, 34, 39, 43)
    l(sea[6], 35, 32, 14, 32)
    l(sea[5], 66, 32, 52, 32)
    for s in (-1, 1):

        def x(v):
            return 40 + s * v

        p(
            ink,
            x(35),
            19,
            x(35),
            36,
            x(29),
            48,
            x(32),
            42,
            x(39),
            35,
            x(35),
            50,
            x(25),
            60,
            x(5),
            69,
            x(0),
            68,
            x(10),
            50,
            x(20),
            38,
            x(18),
            47,
            x(27),
            38,
        )
        p(copper, x(34), 25, x(33), 40, x(27), 47, x(17), 53, x(11), 57, x(16), 47, x(21), 47, x(28), 39)
        l(tip if s < 0 else amber, x(34), 26, x(28), 40, x(21), 46, x(17), 47, x(3), 65, w=2)
        l(gold, x(37), 39, x(34), 49, x(22), 60, x(5), 66)
        l(copper, x(34), 45, x(25), 54, x(12), 61, w=3)
        jewel(x(21), 17, 2, 4, sea)
    jewel(34, 64, 6, 8, [ink, rust, copper, copper, amber, gold, tip, tip])
    jewel(34, 64, 3, 5, sea)
    for i in range(4):
        x = 26 - i
        y = 75 + i * 5
        l(ink, x - 5, y - 1, x + 4, y + 1, w=5)
        l(copper, x - 5, y - 1, x + 4, y + 1, w=3)
        l(gold, x - 5, y - 2, x, y - 1)
    # Folded cuff and palm. The hand also fits the other grips at y=105.
    p(
        ink,
        16,
        115,
        24,
        108,
        33,
        111,
        39,
        124,
        40,
        137,
        51,
        149,
        77,
        190,
        79,
        195,
        38,
        195,
        32,
        175,
        25,
        155,
        12,
        148,
    )
    p(rust, 18, 116, 26, 110, 33, 114, 38, 132, 36, 141, 42, 145, 32, 157, 18, 146)
    p(shadow, 34, 116, 39, 127, 37, 141, 30, 147, 26, 141, 35, 138)
    p(cold, 28, 160, 50, 151, 78, 194, 40, 195)
    p(slate[2], 29, 160, 41, 157, 62, 194, 41, 194)
    for j in (0, 1, 2, 3):
        x = 9 - j * 2
        y = 114 + 8 * j
        p(ink, x - 1, y + 3, x + 3, y - 2, x + 14, y + 2, x + 15, y + 8, x + 12, y + 10, x + 1, y + 6)
        p(rust, x, y + 3, x + 3, y, x + 12, y + 3, x + 13, y + 7, x + 6, y + 6)
        l(copper, x + 1, y + 3, x + 4, y + 1, x + 10, y + 3, w=2)
        l(amber, x + 2, y + 2, x + 6, y + 2)
    p(ink, 16, 116, 17, 111, 25, 106, 33, 109, 37, 122, 33, 131, 28, 128, 24, 119)
    p(copper, 17, 115, 18, 112, 25, 108, 31, 110, 35, 121, 32, 127, 26, 117)
    p(rust, 22, 115, 30, 113, 35, 121, 32, 127, 26, 117)
    l(amber, 18, 113, 25, 109, 29, 110, w=2)
    for j in (0, 10):
        l(ink, 22 + j // 2, 153 + j, 43 + j // 2, 143 + j, w=9)
        l(copper, 22 + j // 2, 153 + j, 43 + j // 2, 143 + j, w=5)
        l(gold, 22 + j // 2, 152 + j, 39 + j // 2, 144 + j)
    jewel(38, 154, 6, 8, [ink, rust, rust, copper, copper, amber, gold, tip])
    jewel(38, 154, 3, 4, sea)
    l(slate[3], 34, 166, 47, 195, w=4)
    l(ink, 43, 161, 61, 194, w=4)
    l(copper, 43, 161, 61, 194)
    for i in range(3):
        l(amber, 44 + 5 * i, 167 + 9 * i, 46 + 5 * i, 170 + 9 * i, 49 + 5 * i, 168 + 9 * i)
    m.save(art / "staff.png")


if __name__ == "__main__":
    pilgrim()

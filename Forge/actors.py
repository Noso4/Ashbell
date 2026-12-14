"""Miniatures on the conversation screen and the player's hand.

Drawn in integer coordinates, without input pictures. The three sitters share
an eye line but have different profiles, costumes, and lip and eyelid cels.
World characters are articulated solids, not cuts out of this sheet.
"""

import json
from PIL import Image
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


def portrait(who, j):
    keeper = who == "roadkeeper"
    elder = who == "miller"
    lady = who == "widow"
    m, d = blank(76, 100)
    p, l, jewel = pen(d)
    skin = pal("221529 5b2530 a44338 c56645 e99258 f8b971 ffdb93 fff1cb")
    cloth = pal("131026 29132a 491930 792032 b73830 eb5d36 ff9e4d ffe584")
    hair = pal("170f20 3f1930 742530 9d3525 e05b25 f89339 ffd478 ffe5a3")
    if elder:
        cloth = pal("11132b 1f1c34 30334b 305563 407771 76ac93 b6d697 eadeb1")
        hair = slate
        skin = pal("23132a 3d1925 62202a 8f443b ac6041 da8555 f7b978 ffe49c")
    if lady:
        cloth = pal("0d1125 141730 1d2444 2a3e63 3a5984 6389a5 9fc2cb e2f7ec")
        hair = pal("101228 252a46 3e4b65 5a6b8a 7898a1 a2c4c6 c7e2dd fffbe2")
        skin = pal("18172f 2e2342 584368 896681 ae8597 d7a0a9 f4c5b4 ffedce")
    # Silhouette behind the face
    p(
        ink,
        2,
        99,
        4,
        74,
        12,
        62,
        19,
        58,
        11,
        52,
        12,
        27,
        17,
        16,
        26,
        10,
        43,
        7,
        57,
        15,
        64,
        39,
        62,
        52,
        56,
        60,
        68,
        68,
        74,
        87,
        75,
        99,
    )
    p(cloth[2], 12, 52, 14, 25, 25, 12, 44, 9, 54, 12, 62, 28, 63, 45, 59, 63, 15, 64)
    p(ink, 2, 99, 5, 72, 14, 63, 27, 55, 50, 57, 68, 68, 73, 88, 75, 99)
    p(cloth[3], 4, 99, 7, 73, 17, 64, 31, 56, 51, 60, 66, 68, 73, 99)
    p(cloth[2], 36, 99, 45, 59, 57, 63, 69, 74, 73, 99)
    p(cloth[4], 5, 96, 10, 70, 25, 65, 22, 80, 15, 77)
    p(cloth[5], 7, 78, 10, 71, 18, 66, 14, 72)
    p(cloth[1], 8, 99, 17, 84, 22, 97, 14, 92)
    l(ink, 21, 81, 24, 99, w=2)
    p(ink, 22, 61, 30, 48, 48, 47, 55, 64, 42, 87)
    p(skin[2], 29, 62, 32, 46, 48, 47, 52, 61, 43, 74)
    p(skin[4], 44, 55, 49, 52, 49, 61, 42, 70, 39, 56)
    # Brows, three-quarter profile and broken light along one cheek
    p(ink, 23, 29, 28, 17, 51, 15, 57, 25, 56, 36, 58, 43, 54, 47, 50, 54, 45, 58, 33, 55, 23, 45)
    p(skin[3], 23, 38, 28, 23, 48, 18, 55, 24, 54, 37, 56, 42, 53, 47, 49, 53, 44, 56, 35, 53, 29, 44)
    p(skin[5], 31, 32, 38, 23, 51, 21, 55, 25, 54, 34, 56, 42, 52, 46, 48, 53, 42, 54, 36, 46, 38, 40)
    p(skin[4], 34, 37, 46, 34, 46, 40, 49, 45, 43, 47, 40, 51, 34, 43)
    p(skin[6], 41, 29, 48, 23, 52, 25, 54, 31)
    p(skin[6], 35, 41, 44, 39, 39, 44)
    p(skin[3], 46, 36, 47, 43, 52, 44, 49, 46, 44, 44)
    l(skin[7], 48, 36, 49, 41, 51, 42)
    l(skin[2], 47, 44, 51, 44)
    for x, w in [(34, 9), (50, 5)]:
        l(hair[1], x - 1, 34, x + 2, 32 if not elder else 31, x + w, 34, w=2)
        l(ink, x - 1, 36, x + w, 36)
        if j != 5:
            d.rectangle((x, 37, x + w - 1, 39), skin[7])
            d.rectangle((x + w - 4, 36, x + w - 2, 39), sea[3 if not lady else 5])
            l(ink, x + w - 3, 36, x + w - 3, 38)
            d.point((x + w - 4, 37), tip)
        l(skin[2], x + 2, 40, x + w - 2, 40)
    mouth = [0, 1, 0, 2, 1, 0, 0, 0][j]
    p(skin[2], 41, 48, 46, 47, 51, 48, 48, 49 + mouth, 44, 49 + mouth)
    l(ink, 42, 48, 50, 48, w=mouth + 1)
    l(skin[6], 45, 50 + mouth, 48, 50 + mouth)
    if mouth:
        l(tip, 44, 48, 48, 48)
    p(hair[1], 22, 42, 19, 27, 28, 16, 49, 14, 55, 20, 51, 24, 45, 22, 34, 34, 31, 44, 29, 57, 19, 59)
    p(hair[3], 22, 45, 22, 26, 44, 18, 47, 21, 33, 32, 29, 51, 23, 55)
    l(hair[5], 24, 38, 28, 27, 38, 23, w=2)
    l(hair[6], 27, 40, 34, 29, 40, 26)
    l(hair[3], 46, 22, 41, 31, 49, 24, w=2)
    if elder:
        # Heavy, forked beard, spectacles and the rolled cap of the cartographers.
        p(
            hair[1],
            28,
            37,
            33,
            40,
            37,
            47,
            45,
            46,
            54,
            45,
            54,
            57,
            50,
            67,
            44,
            74,
            42,
            70,
            37,
            75,
            31,
            61,
        )
        p(hair[4], 30, 41, 34, 45, 37, 48, 52, 46, 52, 56, 45, 71, 44, 63, 38, 71, 33, 59)
        p(hair[6], 32, 44, 37, 50, 42, 55, 45, 68, 38, 61, 38, 66, 35, 56)
        p(hair[1], 40, 50, 49, 49, 50, 52 + mouth, 44, 54)
        l(skin[5], 44, 52 + mouth, 47, 52 + mouth)
        l(hair[7], 35, 52, 42, 48, 47, 48, w=2)
        for x in (38, 53):
            d.ellipse((x - 6, 32, x + 5, 43), None, ink, 2)
            d.arc((x - 6, 32, x + 5, 43), 45, 220, gold)
            l(sea[6], x - 4, 38, x - 2, 35)
        l(copper, 44, 37, 47, 37)
        l(gold, 24, 33, 32, 36)
        p(ink, 13, 31, 11, 17, 21, 6, 40, 4, 55, 10, 60, 23, 29, 27, 19, 34)
        p(cloth[4], 15, 28, 13, 18, 21, 8, 39, 6, 53, 12, 57, 21, 29, 24)
        p(cloth[2], 19, 16, 33, 11, 53, 13, 55, 21, 22, 25)
        p(cloth[5], 14, 19, 22, 9, 34, 7)
        l(rust, 15, 29, 28, 23, 49, 20, 58, 22, w=6)
        l(gold, 15, 28, 28, 22, 48, 19)
        jewel(31, 22, 4, 5, sea)
    else:
        p(
            cloth[3],
            11,
            59,
            13,
            30,
            18,
            15,
            29,
            7,
            42,
            6,
            55,
            11,
            62,
            23,
            65,
            41,
            63,
            59,
            58,
            50,
            54,
            20,
            44,
            16,
            32,
            20,
            20,
            39,
            18,
            56,
        )
        p(cloth[5], 13, 42, 14, 28, 24, 12, 33, 8, 44, 8, 31, 15, 21, 29)
        p(cloth[2], 23, 26, 32, 13, 45, 7, 60, 19, 49, 15, 39, 15)
        l(gold if keeper else sea[5], 17, 53, 19, 35, 28, 22, 41, 15, 53, 17, 59, 27)
        l(amber if keeper else hair[5], 12, 44, 16, 23, 27, 10, w=2)
        if keeper:
            for i in range(6):
                jewel(23 + (i % 2) * 3, 48 + i * 6, 4, 5, hair)
            l(gold, 21, 62, 27, 63)
            l(amber, 20, 75, 27, 76, w=2)
            p(rust, 17, 21, 13, 10, 14, 4, 19, 15, 20, 21)
            l(tip, 14, 6, 17, 16, 23, 21)
        else:
            l(hair[4], 26, 38, 28, 49, 26, 65, 31, 78, w=5)
            l(hair[6], 25, 40, 26, 54, 24, 69, 30, 77)
            for x, y in [(29, 20), (36, 17), (43, 15), (50, 16), (56, 20)]:
                jewel(x, y, 2, 4, sea)
            for x in (18, 59):
                l(gold, x, 40, x, 55)
                jewel(x, 55, 2, 5, sea)
    l(ink, 10, 67, 29, 75, 40, 82, 47, 81, 59, 64, w=8)
    l(cloth[4], 10, 65, 30, 74, 41, 81, 47, 79, 59, 64, w=5)
    l(gold, 11, 65, 31, 74, 42, 81, 49, 77, 59, 63)
    l(copper, 18, 72, 38, 83, 48, 84, 58, 70, 66, 66)
    for x, y in [(23, 75), (31, 79), (36, 82), (52, 80), (56, 75)]:
        d.rectangle((x, y, x + 1, y + 1), gold)
    jewel(44, 83, 8, 11, [ink, rust, rust, copper, copper, amber, gold, tip])
    jewel(44, 83, 4, 6, sea)
    l(tip, 62, 70, 67, 74, 70, 85)
    l(amber, 60, 71, 61, 85, 65, 90, w=2)
    l(shadow, 11, 99, 41, 88, 59, 89, 69, 99, w=4)
    l(copper, 12, 98, 40, 88)
    return m


def draw():
    pilgrim()
    book = Image.new("RGBA", (80 * 8, 104 * 3))
    meta = {}
    for i, name in enumerate(("roadkeeper", "miller", "widow")):
        seq = []
        for j in range(8):
            x, y = 80 * j + 2, 104 * i + 2
            book.alpha_composite(portrait(name, j), (x, y))
            seq.append([x, y, 76, 100, 38, 100, 100])
        meta[name + "/speak"] = seq
    book.save(art / "players.png")
    (art / "players.json").write_text(json.dumps(meta, separators=(",", ":")))


if __name__ == "__main__":
    draw()

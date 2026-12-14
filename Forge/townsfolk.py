"""Cut-paper population. Six sets of clothes, four bearings, 8-step walks,
4 resting frames. Hands, carried kit, apron, fringe and cloak have separate
arcs. The back silhouette of the watch is deliberately easy to recognise.
"""

from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
from math import sin, cos, pi
import random
from PIL import ImageColor
import numpy as np
import json

OUT = Path(__file__).resolve().parents[1] / "Ashbell/art/citizens.png"
W, H = 72, 104


def pal(s):
    return ["#" + k for k in s.split()]


cloth = [
    pal(v)
    for v in [
        "101426 12273a 173942 20635f 33917b 62c799 c0e0a5",
        "160e21 371e34 612431 8d3537 c7553c f18752 ffb86b",
        "1c1120 3b1b25 773420 b75826 d68b30 febe56 f4e5a5",
        "140e1f 37132a 69182e a62339 d63835 f97847 ffaa61",
        "120f19 2d1e25 492a2c 6b3c30 a26136 c48346 f8bf69",
        "14112a 271938 401f53 60396c 995780 c58697 f2bda3",
    ]
]
ink = "#0a0915"
brass = pal("291326 6b3125 aa632f e3a249 ffde94 fff3b6")
steel = pal("0d1023 201f35 33354d 51546a 7a7d92 bbc1c7 fbf6d3")
linen = pal("201627 413040 6a4850 94635a c28f66 e6b782 fff3c6")
skin = pal("381624 65242f 993e36 b86248 e98c5b fdb97b ffdda0")
leather = cloth[4]


def pose(style, angle, frame):
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)
    side = angle == 1
    back = angle == 2
    watch = style == 3
    p = tagged(cloth[style], 0)
    hair = tagged([cloth[1], linen, leather, steel, cloth[1], cloth[5]][style], 7)
    complexion = tagged(skin, 14)
    rng = random.Random(786 + style)
    idle = frame >= 8
    phase = (frame % 4) * pi * 0.5 if idle else frame * pi * 0.25
    bounce = round(0.53 * sin(phase)) if idle else round(abs(cos(phase)) * 2)
    turn = round(1.31 * sin(phase)) if not idle and not side else 0
    c = 36 + turn

    def poly(pts, col, brd=None):
        d.polygon([(round(x), round(y)) for x, y in pts], col, brd)

    def ln(pts, col, w=1):
        d.line([(round(x), round(y)) for x, y in pts], col, w)

    def disk(x, y, w, h, col, edge=None):
        d.ellipse((round(x - w), round(y - h), round(x + w), round(y + h)), col, edge)

    def limb(x, y, dx, dy, w, color, level=3):
        ln([(x, y), (dx, dy)], ink, w + 2)
        ln([(x, y), (dx, dy)], color[level - 1], w)
        ln([(x - 1, y), (dx - 1, dy - 1)], color[level], w - 2)
        ln([(x - 2, y + 1), (dx - 2, dy - 2)], color[level + 1], 1)

    lift = 1.2 if side else 0.54
    # Alternating feet. The back leg remains tinted even in the frontal view.
    for s in (1, -1):
        k = 0 if idle else s * sin(phase)
        x = c + (-s if side else s * 6)
        dx = (1 if side else 0) + k * (13 if side else 4)
        knee = (x + dx * 0.52 + (2 if side else 0), 76 + bounce)
        toe = round(97 - (0 if idle else 5 * max(0, -s * cos(phase))))
        limb(x, 56, *knee, 8, steel, 2 if s > 0 else 3)
        limb(*knee, x + dx, toe - 4, 7, leather, 2 if s > 0 else 3)
        u = x + dx
        poly(
            [
                (u - 4, toe - 4),
                (u + 3, toe - 6),
                (u + 7 if side else u + 4, toe - 1),
                (u + 7 if side else u + 4, toe),
                (u - 4, toe),
            ],
            leather[2],
            ink,
        )
        ln([(u - 2, toe - 3), (u + 2, toe - 4), (u + 4, toe - 2)], leather[4])
        ln([(u - 4, toe - 11), (u + 3, toe - 10)], brass[1])
        ln([(u - 4, toe - 12), (u, toe - 11)], brass[3])
    a = 24 + bounce
    waist = a + 25
    span = 9 if side else (14 if style in [1, 3] else 12)

    def cape():
        fall = 89 if style in [0, 5] else (76 if watch else 68)
        tail = round((-4 if side else 0) + (2 if idle else 6) * cos(phase - 0.48))
        l = c - span - (5 if not side else 9) + tail
        u = c + span + tail
        if side:
            u = c - 3 + tail
        poly(
            [
                (c - span, a + 3),
                (c + span * 0.61, a + 5),
                (u, fall - 3),
                (l + 8, fall),
                (l, fall - 3),
            ],
            p[1],
            ink,
        )
        for j in range(5):
            x0 = l + (u - l) * j / 5
            x1 = l + (u - l) * (j + 1) / 5
            xh = c - span + 0.32 * span * j
            poly(
                [(xh, a + 9), (x1, fall - 3), (x0, fall - 1 - j % 2), (xh - 1, a + 35)],
                p[3 if j % 2 == 0 else 2],
            )
            ln(
                [(xh, a + 15), (xh - 2, a + 32), (x0, fall - 7)],
                p[4] if j < 3 else p[2],
            )
        ln([(l, fall - 8), (l + 8, fall - 4), (u - 1, fall - 7)], brass[2])
        ln([(l + 1, fall - 7), (l + 8, fall - 3)], brass[4])
        if back and watch:
            ln([(c, 37), (c + 7, 46), (c, 55), (c - 8, 46), (c, 37)], brass[3])
            disk(c, 46, 4, 4, brass[4])
            disk(c + 2, 45, 3, 3, p[3])

    if not back and style in [0, 3, 5]:
        cape()

    def arm(s, occluded=False):
        k = sin(phase) * s
        x = c + s * span if not side else c - 1
        dx = x + (3 * s if not side else k * (2 if idle else 13))
        dy = waist + 6 - int(abs(k) * 3)
        if style == 2 and not back and s == -1:
            dx = c + 6
            dy = waist - 6
        ex = x + (4 * s if not side else (dx - x) * 0.48 - 2)
        ey = a + 17 + bounce
        limb(x, a + 5, ex, ey, 8, steel if watch else p, 2 if occluded else 3)
        limb(ex, ey, dx, dy, 6, leather, 2 if occluded else 3)
        disk(x - 1, a + 6, 6, 7, steel[3] if watch else p[3], ink)
        ln(
            [(x - 6, a + 7), (x - 5, a + 3), (x - 1, a), (x + 2, a + 1)],
            steel[5] if watch else p[5],
        )
        ln(
            [(x - 6, a + 8), (x - 1, a + 10), (x + 5, a + 7)],
            brass[3] if watch else p[1],
        )
        disk(dx, dy + 2, 3, 4, leather[3] if watch else complexion[3], ink)
        ln(
            [(dx - 2, dy), (dx, dy - 1), (dx + 1, dy)],
            brass[3] if watch else complexion[5],
        )
        if watch and s == (-1 if back else 1):
            ln([(dx, dy + 5), (dx + 2, dy + 9)], brass[3], 2)
            disk(dx + 1, dy + 12, 3, 4, brass[2], ink)
            ln([(dx, dy + 10), (dx, dy + 13)], "#ffe56b", 2)
        if back and style == 3 and s == 1:
            disk(dx - 2, dy + 7, 2, 3, ink, brass[4])
            ln([(dx - 2, dy + 10), (dx - 2, dy + 16), (dx + 1, dy + 16)], brass[3], 2)

    if side:
        arm(-1, True)
    skirt = 86 if style in [0, 2, 5] else 68 if watch else 61
    l = c - span
    u = c + span
    poly(
        [
            (l, a + 3),
            (c, a - 2),
            (u, a + 4),
            (u - 3, waist - 1),
            (u + 4, skirt),
            (l - 4, skirt + 1),
            (l + 2, waist),
        ],
        p[2],
        ink,
    )
    poly(
        [
            (l + 1, a + 6),
            (c + 5, a + 5),
            (c + 1, waist),
            (c + 4, skirt - 2),
            (c - 6, skirt - 2),
            (l, skirt - 1),
            (l + 4, waist),
        ],
        p[3],
    )
    for i in range(5):
        dx = l + 1 + i * span * 0.421
        poly(
            [(dx, waist + 1), (dx - 2, skirt - 2), (dx - 6 + i % 3, skirt - 2)],
            p[4] if i < 3 else p[1],
        )
    ln([(l - 3, skirt - 3), (c + 3, skirt - 2), (u + 3, skirt - 4)], brass[2])
    for i in range(3):
        ln(
            [(l + 2, a + 5 + i * 6), (c, a + 10 + i * 6), (u - 2, a + 4 + i * 6)],
            p[4] if i == 0 else p[2],
        )
    if style in [1, 2, 4] and not back:
        z = linen if style == 2 else leather
        poly(
            [
                (l + 4, a + 7),
                (u - 4, a + 7),
                (u - 5, waist),
                (u - 1, skirt + 3),
                (l, skirt),
                (l + 5, waist),
            ],
            z[3],
            z[1],
        )
        ln([(l + 4, skirt - 4), (l + 7, waist + 7), (u - 6, waist + 7)], z[4])
        for i in range(18):
            x = rng.randint(l + 5, u - 5)
            y = rng.randrange(waist + 2, skirt)
            ln([(x, y), (x + 1, y)], z[rng.choice([2, 4])])
    if not back:
        ln([(l + 2, a + 4), (u - 3, waist)], leather[1], 4)
        ln([(l + 3, a + 3), (u - 2, waist)], brass[2], 1)
        for j in range(4):
            disk(l + 6 + j * 4, a + 9 + j * 5, 1, 1, brass[4])
    ln([(l + 2, waist - 2), (c, waist), (u - 2, waist - 2)], leather[1], 5)
    ln([(l + 2, waist - 4), (c, waist - 2), (u - 2, waist - 4)], leather[4])
    disk(c, waist, 3, 2, brass[1], brass[3])
    disk(c, waist, 1, 1, brass[4])
    if back and style in [0, 3, 5]:
        cape()
    if not side:
        arm(-1)
    arm(1)
    if not side:
        disk(l + 3, waist + 4, 4, 5, leather[3], ink)
        ln([(l, waist + 3), (l + 3, waist + 5), (l + 6, waist + 3)], brass[3])
    # Collars; the bright edge of the gorget follows the head, not the shoulders.
    scarf = steel if watch else (linen if style == 2 else p)
    poly(
        [(c - 11, a + 4), (c - 7, a - 4), (c + 8, a - 3), (c + 11, a + 3), (c, a + 9)],
        scarf[2],
        ink,
    )
    ln([(c - 10, a + 3), (c, a + 7), (c + 9, a + 2)], scarf[4], 2)
    disk(c - 6, a + 4, 2, 2, brass[4], brass[1])
    disk(c - 6, a + 4, 1, 1, "#61d0cb")
    h = c + int(side) * 2
    y = a - 7
    if not watch:
        disk(h - 1, y - 2, 9, 10, hair[2], ink)
        if style in [0, 2, 5]:
            for sign in [-1, 1]:
                ln(
                    [
                        (h + sign * 6, y - 2),
                        (h + sign * 9, y + 4),
                        (h + sign * 7, y + 14),
                    ],
                    hair[2],
                    5,
                )
                ln(
                    [
                        (h + sign * 6, y - 6),
                        (h + sign * 9, y + 6),
                        (h + sign * 7, y + 14),
                    ],
                    hair[4],
                )
    if not back:
        p0 = h + (3 if side else 0)
        disk(p0, y, 6, 8, complexion[3], ink)
        poly(
            [
                (p0 - 5, y - 3),
                (p0 + 3, y - 4),
                (p0 + 4, y + 3),
                (p0, y + 7),
                (p0 - 5, y + 2),
            ],
            complexion[4],
        )
        ln([(p0 - 4, y + 2), (p0 - 3, y + 3)], complexion[5], 2)
        for k in [3] if side else [-3, 3]:
            ln([(p0 + k - 2, y - 2), (p0 + k + 1, y - 2)], leather[1])
            ln([(p0 + k - 1, y), (p0 + k + 1, y)], ink)
            if frame != 11:
                d.point((p0 + k - 1, y), "#ffe0ab")
                d.point((p0 + k, y + 1), "#2b1621")
        ln([(p0 + side * 4, y + 1), (p0 + side * 6, y + 3)], complexion[5], 2)
        ln([(p0 + side * 4 - 2, y + 4), (p0 + side * 4 + 1, y + 4)], complexion[1])
        d.point((p0 - 1, y + 5), complexion[5])
        if style in [1, 4]:
            poly(
                [
                    (p0 - 6, y + 1),
                    (p0, y + 5),
                    (p0 + 6, y + 2),
                    (p0 + 5, y + 10),
                    (p0 + 1, y + (14 if style == 1 else 9)),
                    (p0 - 5, y + 8),
                ],
                hair[2],
            )
            ln([(p0 - 4, y + 3), (p0 - 2, y + 9), (p0 + 2, y + 10)], hair[4], 2)
            ln([(p0 - 4, y + 5), (p0 + 1, y + 3), (p0 + 4, y + 5)], hair[4])
    if watch:
        disk(h, y - 3, 9, 10, steel[2], ink)
        poly(
            [
                (h - 8, y - 4),
                (h - 4, y - 11),
                (h + 1, y - 12),
                (h, y + 3),
                (h - 7, y + 5),
            ],
            steel[4],
        )
        ln([(h - 7, y - 4), (h - 4, y - 9), (h, y - 11)], steel[6], 2)
        if not back:
            ln([(h + (0 if side else -6), y), (h + 8, y)], ink, 4)
            for k in [5] if side else [-3, 4]:
                ln([(h + k - 1, y), (h + k, y)], brass[4])
            for u in range(4 if side else -5, 6, 2):
                ln([(h + u, y + 3), (h + u, y + 5)], steel[0])
        ln([(h - 10, y - 2), (h + 9, y - 2)], brass[2], 2)
        ln([(h - 9, y - 3), (h + 4, y - 3)], brass[4])
        poly(
            [
                (h, y - 11),
                (h - 4, y - 15),
                (h - 11, y - 14),
                (h - 15, y - 7),
                (h - 8, y - 10),
            ],
            p[3],
            p[1],
        )
        ln([(h - 2, y - 13), (h - 9, y - 14), (h - 12, y - 11)], p[5])
    elif style in [2, 4, 5]:
        hat = p if style != 4 else leather
        poly(
            [
                (h - 10, y + 1),
                (h - 10, y - 8),
                (h - 2, y - 13),
                (h + 6, y - 11),
                (h + 11, y - 6),
                (h + 9, y + 1),
                (h + 5, y - 6),
                (h - 2, y - 7),
                (h - 6, y + 3),
            ],
            hat[3],
            ink,
        )
        ln([(h - 8, y - 7), (h - 2, y - 10), (h + 4, y - 10)], hat[5], 2)
        ln([(h - 9, y - 3), (h - 1, y - 7), (h + 7, y - 5)], brass[4])
        if back:
            disk(h, y - 1, 8, 7, p[3])
    else:
        poly(
            [
                (h - 8, y - 9),
                (h + 3, y - 11),
                (h + 8, y - 6),
                (h + 7, y - 3),
                (h + 1, y - 6),
                (h - 6, y - 1),
                (h - 7, y + 5),
                (h - 9, y),
            ],
            hair[3],
        )
        ln([(h - 8, y - 3), (h - 5, y - 7), (h + 2, y - 9)], hair[4], 2)
        ln([(h - 6, y - 3), (h + 2, y - 7), (h + 6, y - 5)], hair[2])
        ln([(h - 7, y - 6), (h - 3, y - 8)], hair[5])
        if back:
            disk(h - 1, y + 1, 6, 6, hair[3])
            ln([(h - 6, y - 1), (h, y + 4), (h + 4, y + 1)], hair[2])
    edge = Image.new("RGBA", im.size, ink)
    edge.putalpha(
        im.getchannel("A")
        .filter(ImageFilter.MaxFilter(3))
        .point(lambda a: 255 if a else 0)
    )
    edge.paste(im, (0, 0), im.getchannel("A").point(lambda a: 255 if a else 0))
    return edge


# Keep palette and body plan separate: the same keyframe can wear any livery.
# Swatches are stored under the atlas. The warden's red, the pilot's turquoise
# and the collector's saffron make them readable across a busy street.


def tagged(colors, offset):
    return [s + "%02x" % (208 + offset + i) for i, s in enumerate(colors)]


def swatch(row):
    garment, hair, face = row
    return (
        dyes[garment]
        + [cloth[1], linen, leather, steel, cloth[5], cloth[2]][hair]
        + faces[face]
    )


dyes = cloth + [
    pal(s)
    for s in (
        "0a0e1f 14182d 222947 344d78 336ca0 6db0c8 b3e7dd",  #  6 woad
        "130f22 272234 484456 776a70 b2a294 d2c9b2 fff5d4",  #  7 pearl
        "0d1122 171f2a 2a3f34 42623b 6f8f38 9cab43 eada67",  #  8 nettle
        "170f23 321d39 5b194c 85275d aa3e6e fc7280 ffd2a0",  #  9 cherry
        "151126 191b38 262055 403689 7056ad ac8ad8 eed0fd",  # 10 iris
        "130b21 291526 3d1831 62172c 982035 dc3838 fe813a",  # 11 madder
        "111525 182637 263a49 405669 638da3 8dbacd d3e6ef",  # 12 pewter
        "190f21 2d1b2a 532a27 914528 ca702a faa349 f7e4a3",  # 13 copper
        "171123 261e2c 49302c 805333 b87d2e eab558 fdf2bc",  # 14 ochre
        "13111c 201b2a 393048 533f61 674e6d 976782 f2c6a5",  # 15 mulberry
    )
]
faces = [
    skin,
    pal("241425 411e2e 612734 8b3b39 a8563e d17b54 f8b680"),
    pal("461825 61252c aa4f4b cf7259 f6a27c ffcca2 ffe4ad"),
]
livery = {
    "enna": (0, 0, 0),
    "brin": (14, 3, 1),
    "vela": (11, 2, 2),
    "dove": (7, 5, 1),
    "snail": (6, 3, 1),
    "kus": (5, 2, 0),
    "ava": (6, 1, 2),
    "theo": (7, 0, 0),
    "cherry": (9, 3, 2),
    "lime": (8, 2, 0),
    "ram": (13, 4, 0),
    "kar": (13, 2, 1),
    "fil": (15, 1, 1),
    "iona": (10, 3, 0),
    "lute": (2, 2, 1),
    "roan": (1, 0, 2),
    "watch": (3, 2, 1),
    "mint": (0, 1, 2),
    "ashore": (8, 3, 0),
    "toma": (14, 0, 1),
    "keeper": (3, 1, 0),
    "duty": (11, 4, 1),
    "scribe": (12, 1, 0),
    "host_baker": (2, 0, 0),
    "host_haven": (7, 1, 2),
    "host_pilot": (12, 1, 1),
    "host_tea": (10, 5, 1),
    "host_pell": (6, 4, 0),
}


def make():
    assert len(livery) <= 32
    sheet = Image.new("RGBA", (W * 12, H * 18 + 32))
    for i in range(6):
        for d in range(3):
            for n in range(12):
                sheet.paste(pose(i, d, n), (W * n, H * (i * 3 + d)))
    for i, dyeset in enumerate(livery.values()):
        for j, color in enumerate(swatch(dyeset)):
            sheet.putpixel((j, H * 18 + i), ImageColor.getcolor(color, "RGBA"))
    OUT.with_name("livery.json").write_text(
        json.dumps({name: i for i, name in enumerate(livery)}, indent=2) + "\n"
    )
    # Lossless indexed PNG including the alpha tags. No lossy quantisation.
    rgba = np.asarray(sheet).copy()
    rgba[rgba[:, :, 3] == 0] = 0
    table, index = np.unique(rgba.reshape(-1, 4).view("u4"), return_inverse=True)
    assert table.size <= 256
    colours = table.view("u1").reshape(-1, 4)
    packed = Image.fromarray(index.reshape(rgba.shape[:2]).astype("u1"))
    packed.putpalette(colours[:, :3].tobytes())
    packed.save(OUT, optimize=True, transparency=colours[:, 3].tobytes())
    assert np.array_equal(np.asarray(Image.open(OUT).convert("RGBA")), rgba)
    print(len(livery), "dyes", table.size, "indexed colours")


if __name__ == "__main__":
    make()

"""Hand-selected pigment ramps, tiling stipples and small material illustrations.
The sky, masonry, cloth and new models all share one set of inks in the final pass.
"""

from paint import col, pal, art, tint, mix
import random, math
from PIL import Image, ImageDraw
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

# Each row reads out of cold shadow into sunlight. Sixteen per-species leaf ramps.
greens = [
    "0f1529 102134 122c3b 184136 285437 346438 468540 65a638 91c740 bde34c e8f87d fff2aa",
    "0c1221 101b2c 132636 183949 184549 225954 306f5a 458459 619a64 81b969 b0cf73 e5ec96",
    "1e1426 361e2a 542c2a 683c25 824621 a45823 bf7320 dc9229 febd46 fdd65d ffe17e fef2ad",
    "160f25 25162c 421a2d 62202a 7f2728 9a3221 b74521 cf5927 ed7631 fb993b ffbe5d fbe495",
    "0b1021 0e1725 0c1d28 112831 17383c 234d46 345e4a 487654 65885c 8ea95b bac667 f1dd8b",
    "0a1021 0e1728 111f30 152b38 183947 214d58 355f61 487471 608984 83a68a b6c891 e4e6ac",
    "171420 211829 281d27 31232b 3d2933 533630 684538 795638 966642 b68258 d3a264 ebca8a",
    "141323 1c1723 221d28 2e2530 3a2b36 47313c 593840 6d4447 8e5146 ba6b4f d48566 efbd8e",
    "171929 18232b 192f2d 223e30 385431 48682f 5d8238 749538 90ad45 b8c655 d9d779 fdebaf",
    "181126 25182d 411c2c 5c252d 7e3527 904324 a55323 b9672b d18134 e89a43 fcb959 fadd80",
    "241429 421938 63314e 7d3459 9d445c bd5472 d7607d ec7a86 fd9694 feada5 ffc9b8 ffeaca",
    "10202b 132d34 1f4741 275335 426b36 627d25 7e9829 a4b52a c8cf42 e1e45d f8f28b fff9c4",
    "212039 313352 585773 796686 9e748f b58e9b d7a0a0 e3b8ad efd8b0 ffe3c1 fff1bf fffdd9",
    "171934 20294d 323b58 405371 516877 668295 7f99a7 91b3bb b1ccd4 c8e4de eaf3e6 fffbec",
    "101932 142746 143656 194464 225678 2d6c82 3c8a8a 55a899 74c5ab 86dfb3 a9ebce eaf9d9",
    "17152c 292140 432653 523065 683971 824981 9f5794 b870a5 d38aad e8a8c6 fcc0c5 f5e8cf",
]
# Ten eight-ink strips shared by every world material. Brightest chips
# are reserved for glass, gilding, eyes and open sky. Source mixtures above
# are not extra display colours. No random dithering between two inks.
ramps = [
    "090c17 131725 202637 2c3548 41485d 595c76 827f95 b5afc5",
    "141323 251e29 372a34 583742 804c50 ad6561 db8e76 ffc498",
    "2a1720 491d29 73232e a43736 d65c42 f78851 ffb568 ffd98e",
    "382628 5a3828 845536 aa7440 c8934f e5ba65 f1d984 f7eaaa",
    "403439 5b4941 776357 9f8365 b99e78 d5bb90 e9d8ae fff3cf",
    "19232b 293844 364953 4a5d66 60717b 75858a 93a1a0 c1c9c5",
    "0d1a22 142a2c 243d34 354f3d 4c6846 6d8350 94a658 b9c071",
    "222825 343a27 4c512b 686935 8b8740 aaa14d d0bc62 e7da84",
    "142239 203453 325170 476784 5d849f 7d9eb1 9dbac0 d6dfd6",
    "0f2430 22414b 305f61 407778 60a6a4 88cfca c7f1d7 fffdf1",
]


def colors():
    leaf = np.array([pal(row) for row in greens], dtype="uint8")
    img = Image.fromarray(leaf)
    img.save(art / "leafinks.png")
    palette = np.array(list(dict.fromkeys(pal(" ".join(ramps)))), dtype=float)

    assert len(palette) == 80

    def percept(a):
        z = a / 255
        z = np.where(z < 0.04045, z / 12.92, ((z + 0.055) / 1.055) ** 2.4)
        q = np.cbrt(
            z
            @ np.array(
                [
                    [0.412221, 0.536333, 0.051446],
                    [0.211903, 0.680699, 0.107397],
                    [0.088302, 0.281719, 0.629979],
                ]
            ).T
        )
        return (
            q
            @ np.array(
                [
                    [0.2104543, 0.7936178, -0.004072],
                    [1.977998, -2.42859, 0.450594],
                    [0.025904, 0.782771, -0.808676],
                ]
            ).T
        ) * [1.0, 1.19, 1.14]

    tree = cKDTree(percept(palette))
    # 64 steps per channel; the dark end needs the most care.
    yy, xx = np.indices((512, 512))
    a = (
        np.stack([xx % 64, yy % 64, xx // 64 + yy // 64 * 8], axis=-1).reshape(-1, 3)
        * 255
        / 63
    )
    idx = tree.query(percept(a))[1]
    Image.fromarray(palette[idx].reshape(512, 512, 3).astype("uint8")).save(
        art / "inks.png"
    )
    print("Inks:", len(palette))


def stipple():
    # R: tufts in perspective, G: gaps between leaves, B: broken pigment used on every surface.
    r = random.Random(202)
    rand = np.random.default_rng(148)

    def patch(s):
        m = gaussian_filter(rand.standard_normal((128, 128)), s, mode="wrap")
        return m / m.std()

    raw = patch(4.3) * 0.103 + patch(2.13) * 0.069 + patch(0.66) * 0.057
    m = Image.fromarray(np.clip(126 + raw * 255, 0, 255).astype("uint8"))
    a = ImageDraw.Draw(m)
    for j in range(480):
        x, y = r.randrange(128), r.randrange(128)
        v = int(np.clip(m.getpixel((x, y)) + r.randint(-35, 25), 52, 208))
        for i in range(r.randint(3, 8)):
            u, w = x + r.randint(-5, 5), y + r.randint(-3, 3)
            s = r.choice((-1, 1))
            length = r.randint(1, 4)
            a.line((u, w + 1, u + s * length, w + r.randint(1, 3)), max(v - 43, 12), 2)
            a.line((u, w, u + s * length, w + 1), v)
            a.point((u, w - 1), v + 39)
    val = np.asarray(m) / 255.0
    gap = patch(2.1) * 0.143 + patch(0.66) * 0.113 + patch(7.2) * 0.091 + 0.52
    brush = (
        0.49
        + patch(0.53) * 0.076
        + patch(1.41) * 0.109
        + patch(4.47) * 0.093
        + patch(11.0) * 0.11
    )
    tex = np.stack([val, gap, brush], axis=-1)
    Image.fromarray(np.clip(np.rint(tex * 28) * 9, 0, 255).astype("uint8")).save(
        art / "marks.png"
    )


def decorate(tile, tiles):
    r = random.Random(281)
    box = Image.new("RGB", (64, 64), col("412532"))
    d = ImageDraw.Draw(box)
    wood = pal(
        "1d1727 281b28 35232b 482d2e 613933 78432f 92583c b2774a 574330 605d39 85804c"
    )
    for i in range(43):
        u = r.uniform(0.09, 0.4)
        phase = r.random() * 6.28
        x = r.randrange(-4, 68)
        z = r.randrange(-62, 63)
        w = r.randrange(13, 82)
        a = r.randint(1, 4)
        line = [
            (
                x
                + int(
                    2.2 * math.sin(t * u * 0.77 + phase)
                    + 0.93 * math.sin(t * 0.43 + phase)
                ),
                t,
            )
            for t in range(z, z + w, 2)
        ]
        for off in [0, 64]:
            for dx, ink, size in [(-1, a + 2, 6), (0, a - 1, 4), (2, a + 1, 2)]:
                d.line([(x0 + dx, y + off) for x0, y in line], wood[ink], size)
    for i in range(9):
        x = r.randint(0, 64)
        y = r.randint(0, 63)
        d.arc((x - 3, y - 8, x + 4, y + 8), 85, 364, wood[1], 2)
        d.arc((x - 2, y - 7, x + 6, y + 8), 267, 423, wood[5])
        d.line((x, y - 4, x + 1, y + 2), wood[1], 2)
    for i in range(176):
        x = r.randrange(64)
        y = r.randrange(64)
        d.line((x, y, x + 1, y + r.randint(1, 4)), r.choice(wood[:6] + wood[8:]))
    tile(40, box)
    m = Image.new("RGB", (64, 64), col("ffd582"))
    d = ImageDraw.Draw(m)
    for i in range(27):
        d.ellipse((4 + i, 4 + i, 59 - i, 61 - i), mix("ffb048", "fffde3", i / 26))
    tile(41, m)
    m = Image.new("RGB", (64, 64), col("94502b"))
    d = ImageDraw.Draw(m)
    for i in range(44):
        x = r.randint(0, 62)
        d.rectangle(
            (x, 0, x + 2, 63),
            r.choice(pal("8b4932 a85933 c5823f d58c42 9b5533 a65c2f")),
        )
    for j in range(113):
        x = r.randint(0, 63)
        y = r.randint(0, 63)
        d.line(
            (x, y, x + r.randint(0, 1), y + r.randint(1, 6)),
            r.choice(pal("d18d44 e9b256 934529 b87e52 70312e")),
        )
    tile(42, m)
    m = Image.new("RGB", (64, 64), col("365263"))
    d = ImageDraw.Draw(m)
    for i in range(27):
        x = r.randint(0, 63)
        y = r.randint(-16, 50)
        d.line(
            (x, y, x + r.randint(-3, 3), y + r.randint(33, 79)),
            r.choice(pal("2d4150 172b42 729499 203648 486d7b")),
            r.randint(1, 5),
        )
    tile(43, m)
    m = Image.new("RGB", (64, 64), col("1eb3c1"))
    d = ImageDraw.Draw(m)
    for i in range(20):
        x = r.randint(0, 62)
        d.line(
            (x, 0, x + 5, 63), r.choice(pal("69c7bf 319eb1 77eece 206c97 84f9d9")), 2
        )
    tile(44, m)
    # Moss and rose leaves creeping down cornices and under the sills.
    m = Image.new("RGBA", (64, 64))
    d = ImageDraw.Draw(m)
    p = pal("14232c 19322e 28503c 44693a 6d8733 a5b540 e3d674")
    for x in range(0, 65, 6):
        h = r.randint(13, 64)
        phase = r.uniform(0, 6)
        for y in range(0, h, 2):
            cx = x + round(2.41 * math.sin(0.17 * y + phase))
            for s in [-1, 1]:
                a = cx + s * r.randint(1, 4)
                v = r.randint(0, 4)
                d.polygon(
                    [(cx, y), (a, y - 1), (a + s * 2, y + 2), (a, y + 5), (cx, y + 2)],
                    p[v],
                )
                d.line((cx, y, a, y - 1), p[v + 1])
                d.point((a, y), p[v + 2])
                if r.random() < 0.068:
                    d.ellipse((a - 2, y - 1, a + 1, y + 3), col("a13440"))
                    d.line((a - 1, y, a + 1, y - 1), col("fc6b53"))
                    d.point((a - 1, y - 1), col("ffd789"))
    tile(45, m)
    # A woven blanket, two linen tints, a small painting, bound books, cast iron.
    m = tiles.crop((448, 256, 512, 320)).convert("RGB")
    s = np.asarray(m)
    tile(46, Image.fromarray(np.ascontiguousarray(s[:, :, [2, 1, 0]])))
    for k, c in [(47, "d8b782"), (48, "9b5250"), (49, "443142"), (50, "686358")]:
        m = Image.new("RGB", (64, 64), col(c))
        d = ImageDraw.Draw(m)
        for i in range(210):
            x, y = r.randrange(64), r.randrange(64)
            d.line(
                (x, y, x + r.randrange(4), y + r.randrange(4)),
                tint(c, r.uniform(0.77, 1.18)),
            )
        tile(k, m)
    # Framed miniature: the three towers at the mouth of the river.
    m = Image.new("RGB", (64,64), col("7899ac"))
    d = ImageDraw.Draw(m)
    d.ellipse((31,10,47,26),"#fff2b2")
    d.polygon([(4,28),(21,16),(40,27),(53,19),(62,28),(61,45),(5,45)],"#515373")
    d.rectangle((4,36,59,61),"#36818a")
    for x in [19,27,37]:
        h=13 if x==27 else 19
        d.rectangle((x-3,h+4,x+3,38),"#2a233d");d.rectangle((x,h+6,x+3,36),"#ecb774")
        d.polygon([(x-4,h+5),(x,h-4),(x+4,h+5)],"#a43c3b")
    for j in range(6):
        d.line((42-2*j,38+j*2,49-j,38+j*2),"#f4ca8b")
    d.polygon([(3,26),(12,34),(31,36),(46,41),(21,43),(8,51),(42,59),(8,59)],"#183347")
    for i, c in enumerate(pal("2a1823 64322e be7736 552426 432427 a76437 211827")):
        d.rectangle((i, i, 63 - i, 63 - i), outline=c)
    tile(51, m)
    m = Image.new("RGB", (64, 64), col("251827"))
    d = ImageDraw.Draw(m)
    x = 0
    while x < 63:
        w = r.randint(4, 8)
        y = r.randint(3, 22)
        base = r.choice(pal("6b302f 7f4838 8b2826 3f5953 69413e 865338 493444"))
        d.rectangle((x, y, x + w - 2, 62), base)
        d.line((x, y, x, 62), tint(base, 1.36))
        for v in [y + 3, y + 6, 54, 57]:
            d.line((x, v, x + w - 2, v), col("c68245"))
        x += w
    tile(52, m)
    # Woven copper key motif for the locksmith's sign.
    m = tiles.crop((448, 192, 512, 256)).convert("RGB")
    d = ImageDraw.Draw(m)
    d.ellipse((18, 14, 35, 31), outline="#ffe49a", width=4)
    d.line((31, 29, 48, 46), "#f6c45a", 4)
    for n in [41, 47]:
        d.line((n, n - 1, n - 5, n + 4), "#ffdf89", 3)
    tile(53, m)


if __name__ == "__main__":
    colors()
    stipple()

"""Hand-selected pigment ramps, tiling stipples and small material illustrations.
The sky, masonry, cloth and new models all share one set of inks in the final pass.
"""

from paint import col, pal, art, tint, mix
import random, math
from PIL import Image, ImageDraw
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

# Each row reads out of cold shadow into sunlight. The top ten are also per-species leaf ramps.
greens = [
    "0f1525 121f2b 112e30 183e31 255238 396436 557e34 749636 90b340 b6ce52 dddd72 fff2aa",
    "0c1221 101b2c 132636 183949 184549 225954 306f5a 458459 619a64 81b969 b0cf73 e5ec96",
    "1e1426 361e2a 542c2a 683c25 824621 a45823 bf7320 dc9229 febd46 fdd65d ffe17e fef2ad",
    "160f25 25162c 421a2d 62202a 7f2728 9a3221 b74521 cf5927 ed7631 fb993b ffbe5d fbe495",
    "0b1021 0e1725 0c1d28 112831 17383c 234d46 345e4a 487654 65885c 8ea95b bac667 f1dd8b",
    "0a1021 0e1728 111f30 152b38 183947 214d58 355f61 487471 608984 83a68a b6c891 e4e6ac",
    "171420 211829 281d27 31232b 3d2933 533630 684538 795638 966642 b68258 d3a264 ebca8a",
    "141323 1c1723 221d28 2e2530 3a2b36 47313c 593840 6d4447 8e5146 ba6b4f d48566 efbd8e",
    "171929 18232b 192f2d 223e30 385431 48682f 5d8238 749538 90ad45 b8c655 d9d779 fdebaf",
    "181126 25182d 411c2c 5c252d 7e3527 904324 a55323 b9672b d18134 e89a43 fcb959 fadd80",
]
ramps = [
    "040410 090918 101027 131231 1d1842 221e57 2d2c72 373982 48569a 5c75b8 89a4db b8d0f7",
    "13081b 270b27 450f29 731333 9a162e c73444 f3555c ff7061 ff9786 ffccc4 ffe1dc fffdf1",
    "150e26 201337 2e214a 482c5b 764973 a15e8c d7799a e695ad f6acbc ffd5c9 fff7e4",
    "0a0d1d 0a1826 112431 19383a 1b4732 246333 34843c 57aa4b 8cce4d c1e366 fff4c1",
    "161b3f 1e2955 292f76 374d92 455fc0 857cc6 9b84d4 c2b6e6 e6d7fc",
    "080819 0e0d1b 121120 171423 1b1827 1f1b2b 262032 30293a 3f3544 554653 655466 837181 a58a91 dcb5ad f9e0c8",
    "090b1d 0f1122 141727 191e30 1f2436 282d41 32374d 3c4459 4f5569 64708b 8895ab a6b8cc d3dee3 f5eeea",
    "100e1e 17101e 1f1622 271c27 36212a 462a2c 5b352f 774432 965535 b6693c cd804c eba261 f8c887 ffe8bf",
    "181121 221421 301725 431a26 602028 852728 a1322a be432a de5e2d f77f3b fba55a ffc27c fde3ab fff6d4",
    "150f20 201223 381627 58182e 771632 951734 b62537 d53938 ed5a45 f48c60 fcb380 f9dbb3",
    "110f1f 1d1429 2b1a30 3a2238 4e2b3c 633041 7b384a 9b4654 ba5c59 d07969 e29980 f2b895 fbd1ac",
    "161328 231a32 35203e 472a49 5a354e 724555 915b62 a56873 ba807a dba091 f5c2a5 fed6b2",
    "191724 24202c 30262d 403035 513c39 654940 785444 906145 a47552 b58861 cd9767 dda974 e8bc82 f3ce94 ffe2ae",
    "1e192a 2a222d 3b2e34 4b3939 59453f 6a5549 846854 9c795e af916c bfa079 cfaf83 e3c396 efdaa8 f5e2c2",
    "1d1623 2a2126 3f3225 574329 775727 987033 b38a43 cea54c ecbd55 ffd676 ffe794 fff4bc fffbe2",
    "171a27 272732 3c373e 50474a 68585c 796968 908179 a39484 bcab95 d4bea7 e1d0b8 eee0c9",
    "111924 192330 242e3a 2e3d45 374b50 41585a 506a6b 6a8283 859d99 9db4ae c5d3c7 e7eee0",
    "171626 20202a 282c28 383d2b 4c532e 626938 757f3c 8b9242 a5a44b beaf5a dec878 f7dc9b",
    "15222b 1c302f 263f32 365638 49663a 5a763e 6e8d47 83a14b 9bba60 b3ce75 d4d889 ede59f",
    "151923 24212a 36302f 504036 68503b 865f3a a87739 b88b42 d1a14f eabb6b f8d98a ffe9be",
    "0a1323 0c1d2d 11293a 143444 1b4653 1e5961 28716f 448a84 539f9b 76b7ab 9fd3bd cce9cf",
    "091227 0b2134 10304a 13445c 12596e 167287 1a9297 23adac 36c9c4 59e3d8 8bf7e4 d3fff4",
    "0d1225 122139 19334a 224864 2b5f77 33748b 4388a4 54a2b7 70bbcc 8acddd b3dee5 d4f1e8",
    "101627 1b2539 243852 334966 445e77 53738d 6b8fa6 86a6b9 9fbed0 c4d4de e8efef ffffe6",
    "16172d 1c2444 29355c 324a79 395f93 437bb2 4b93c2 5bacd9 77c1e6 96d8f1 c0e8f9",
    "141124 211c3a 30264e 473765 635282 816f9a 9a89aa b99eb9 d1b6be eed1bd ffdabe",
    "1c2138 273553 344566 435883 5c72a0 708bc4 889cd5 9fafe0 b5bfdf d4cfe2 eddee3 fef1d3",
]


def colors():
    leaf = np.array([pal(row) for row in greens], dtype="uint8")
    img = Image.fromarray(leaf)
    img.save(art / "leafinks.png")
    palette = np.array(list(dict.fromkeys(pal(" ".join(ramps + greens)))), dtype=float)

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
    m = (
        Image.open(art / "sky.png")
        .convert("RGB")
        .crop((190, 65, 415, 265))
        .resize((64, 64), Image.Resampling.NEAREST)
    )
    d = ImageDraw.Draw(m)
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

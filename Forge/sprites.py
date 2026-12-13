from paint import *
from PIL import ImageEnhance

sheet, _ = blank(192 * 8, 192 * 10)
meta = {}


def store(name, m):
    if m.getbbox():
        m = m.crop(m.getbbox())
    assert m.width <= 190 and m.height <= 190, (name, m.size)
    i = len(meta)
    x = (i % 8) * 192 + 1
    y = (i // 8) * 192 + 1
    sheet.paste(m, (x, y))
    meta[name] = [x, y, m.width, m.height]
    return m


def decomp(m, ramps):
    a = np.asarray(m)
    b = a[:, :, :3].astype(float)
    r, g, h = b.transpose(2, 0, 1)
    mask = (g > r * 0.88) & (g > h * 0.8)
    key = np.clip(np.round((r * 0.28 + g * 0.59 + h * 0.13) * ((len(ramps) - 1) / 211)), 0, len(ramps) - 1).astype(
        int
    )
    out = b.copy()
    out[mask] = np.array(ramps)[key[mask]]
    k = Image.fromarray(out.astype("uint8"))
    k.putalpha(m.getchannel("A"))
    return k


def crop(key):
    return Image.open(mr / (key + ".png")).convert("RGBA")


for name in ["oak", "fir", "angel", "roadkeeper", "miller", "widow", "revenant", "lord"]:
    store(name, crop(name))
oak = crop("oak")
fir = crop("fir")
store("copper", decomp(oak, pal("170f23 341727 5e1d29 81262a a53123 cb5027 f68732 fdb94f ffdd72")))
store("gold", decomp(oak, pal("221728 3e252a 693729 854422 b86526 cb8a26 f8b634 efd852 fce688")))
store("teal", decomp(oak, pal("111222 132537 143d41 1d4f53 286e60 3e8969 50966d 8db856 cdd779")))
store("spruce", decomp(fir, pal("0e1424 0f1e29 172e38 204447 2a6051 407456 549568 79b675 aac894")))

leaf = pal("16232a 19382c 2f5229 476c2d 709337 a4b43c d0cc60")
dusk = pal("191323 342132 562430 7a2c29 a04024 cd5922 fa942d")
frost = pal("0a202c 123d3f 1a5f48 3b7e4a 79a737 99c841 c8cd74")


def shrub(p, flower=None):
    m, d = blank(84, 58)
    for i in range(34):
        x = R(9, 74)
        y = round(45 - 27 * sin(x / 84 * PI)) + R(-7, 5)
        y = R(y, 43)
        r = R(5, 11)
        a = R(0, 2)
        d.line((x, y, 42, 48), p[0], 2)
        for u in range(36):
            t = U(0, 2 * PI)
            z = r * U(0, 1)
            dx = int(z * cos(t))
            dy = int(z * sin(t))
            v = a + int(1.67 + (-dx * 0.4 - dy) * 2 / r)
            v = min(5, max(0, v))
            d.polygon(
                [
                    (x + dx - 3, y + dy - 2),
                    (x + dx + 1, y + dy - 1),
                    (x + dx + 2, y + dy + 2),
                    (x + dx - 2, y + dy + 2),
                ],
                p[max(0, v - 1)],
            )
            d.point((x + dx - 1, y + dy - 2), p[v + 1])
            d.line((x + dx - 2, y + dy - 1, x + dx, y + dy), p[v])
    for i in range(138):
        x = R(7, 77)
        y = R(48, 54)
        h = R(2, 12)
        d.line([x, y, x + R(-6, 6), y - h], pick(p[:5]))
    if flower:
        for _ in range(27):
            x = R(7, 74)
            y = int(35 - 18 * sin(x * PI / 80)) + R(-3, 13)
            d.ellipse((x - 2, y - 1, x + 1, y + 2), flower[0])
            d.line((x - 2, y, x + 1, y), flower[1])
            d.point((x, y - 1), flower[2])
            d.point((x - 1, y), flower[2])
    return m


store("briar", shrub(leaf))
store("rose", shrub(leaf, pal("992549 f3574a ffbd79")))
store("bracken", shrub(frost))
store("cinder", shrub(dusk, pal("ad323a ff8426 ffdb72")))


def grass(p, fl=None, scale=1):
    m, d = blank(36, 36)
    for i in range(53):
        x = R(5, 30)
        y = R(28, 34)
        h = R(4, 16) - int(abs(x - 18) / 3)
        h = max(h, 4)
        dx = R(-6, 6)
        a = pick([0, 0, 1, 2, 2, 3])
        d.polygon([(x - 1, y), (x + dx, y - h), (x + 1, y)], p[a])
        d.line([(x + 1, y - h // 2), (x + dx, y - h)], p[min(6, a + 2)])
    if fl:
        for i in range(R(4, 9)):
            x = R(3, 31)
            y = R(4, 22)
            d.line((x, y, x + 2, 28), p[2])
            d.line((x + 1, y + 4, x + 4, y + 2), p[4])
            d.line((x - 2, y, x + 2, y), fl[0], 2)
            d.line((x, y - 2, x, y + 1), fl[1], 2)
            d.point((x, y), fl[2])
            d.point((x + 1, y - 1), fl[2])
            d.point((x - 2, y - 1), fl[1])
    return m


for i, p in enumerate((leaf, frost, dusk, pal("241f2a 493238 6f4a38 965d3e a9854d d4ab63 f3d589"))):
    store("grass" + str(i), grass(p))
for i, fl in enumerate(
    (
        "b0254c fe4050 ffaa7a",
        "6d4595 b374ff ffacff",
        "ed9043 fff89c fffff1",
        "936080 f5878a fcf9d4",
        "319fa3 66faff e1ffda",
    )
):
    store("bloom" + str(i), grass(leaf if i < 4 else frost, pal(fl)))


def bare(big=False):
    m, d = blank(155, 166)
    p = pal("15111e 27202a 382c2b 493432 664532 916344 b68a54")

    def b(x, y, t, r, l):
        a = x + cos(t) * l
        q = y + sin(t) * l
        if r <= 1.82:
            d.line((int(x), int(y), int(a), int(q)), p[1], max(1, int(r)))
            return
        for w, c in [(1.17, 0), (0.94, 1), (0.7, 2), (0.35, 4)]:
            dx = r * (1 - w) * -0.32
            d.line((round(x + dx), round(y), round(a + dx), round(q)), p[c], int(w * r))
        for _ in range(round(r)):
            f = U(0, 1)
            u = x + f * (a - x) + U(-0.4, 0.2) * r
            v = y + f * (q - y)
            d.line((u, v, u + cos(t) * 7, v + sin(t) * 7), pick(p[:6]))
        b(a, q, t + U(-0.43, 0.43), r * 0.71, l * 0.89)
        if r > 2:
            b(a, q, t + pick([-1, 1]) * U(0.4, 1.27), r * 0.54, l * U(0.78, 1.18))

    for i in range(7):
        d.polygon([(74, 141), (80, 141), (R(31, 120), 163)], pick(p[:3]))
    b(77, 158, -PI * 0.48, 18, 28)
    b(77, 126, -2.33, 12, 24)
    b(77, 114, -0.85, 9, 24)
    return m


store("ash", bare())
store("thorn", bare())


def rocks():
    m, d = blank(51, 30)
    p = pal("1c1723 363038 49434a 5e5955 716963 8e7d65 b19f78")
    for i in range(9):
        x = R(8, 44)
        y = R(10, 24)
        a = R(4, 10)
        b = R(3, 9)
        u = R(0, 1)
        d.polygon(
            [
                (x - a, y),
                (x - a + 1, y - b // 2),
                (x - a // 2, y - b),
                (x + a // 2, y - b),
                (x + a, y - 2),
                (x + a, y + 1),
                (x, y + 4),
                (x - a, y + 2),
            ],
            p[1 + u],
            p[0],
        )
        d.polygon(
            [(x - a + 1, y), (x - a // 2, y - b + 1), (x + a // 2, y - b + 1), (x + 1, y), (x - 1, y + 2)], p[3 + u]
        )
        d.line((x - a + 1, y - 2, x - a // 2, y - b + 1), p[-1])
        d.line((x - a // 2, y - b + 1, x + a // 2, y - b + 1), p[5])
    return m


store("stones", rocks())
store("rubble", rocks())
bronze = pal("1e1220 47212a 773d29 b3652e dc8b37 f5b847 ffd77d fff0a7")
rock = pal("141421 242633 303444 464654 5c5b5e 787166 98917c b8ae93")


def block(d, x, y, r, b, p, v=3):
    d.rectangle((x, y, r, b), p[v], p[0])
    d.line((x + 1, b - 1, r - 1, b - 1), p[1])
    d.line((x + 1, y + 1, r - 1, y + 1), p[min(7, v + 2)])
    d.line((x + 1, y + 1, x + 1, b - 2), p[v + 1])
    d.line((r - 2, y + 2, r - 2, b - 2), p[v - 1])


def grave(k):
    m, d = blank(44, 63)
    p = rock
    if k == 0:
        d.ellipse((6, 1, 37, 32), p[3], p[5], 2)
        block(d, 5, 18, 39, 56, p, 4)
    if k == 1:
        d.ellipse((6, 3, 38, 34), outline=p[3], width=5)
        block(d, 17, 1, 27, 58, p, 4)
        block(d, 3, 12, 41, 25, p, 4)
        d.ellipse((14, 10, 30, 27), p[2], p[6])
        d.ellipse((17, 13, 27, 23), p[5], p[3])
    if k == 2:
        d.polygon([(6, 56), (6, 16), (22, 1), (38, 16), (38, 56)], p[3], p[6], 2)
        block(d, 11, 20, 32, 50, p, 2)
    if k != 1:
        d.line((22, 7, 22, 27), p[1], 3)
        d.line((16, 14, 28, 14), p[1], 3)
        for j in range(3):
            d.line((15, 33 + j * 4, R(22, 30), 33 + j * 4), p[1])
    for j in range(50):
        d.point((R(16, 27), R(23, 53)), pick(p[:5]))
    block(d, 4, 53, 40, 61, p)
    m.alpha_composite(grass(leaf), (-4, 46))
    return m


for i in range(3):
    store("grave" + str(i), grave(i))


def bell():
    m, d = blank(47, 57)
    p = bronze
    d.ellipse((17, 0, 30, 14), p[0], p[4], 3)
    d.ellipse((18, 45, 29, 56), p[4], p[0])
    for i in range(44):
        w = round(12 + min(11, (max(0, i - 30) / 4) ** 2) - max(0, (9 - i) * 0.67))
        y = 7 + i
        for j in range(-w, w + 1):
            f = j / w
            c = round(
                2
                + 4.3 * math.exp(-((f + 0.58) ** 2) * 12)
                + 1.28 * math.exp(-((f - 0.77) ** 2) * 58)
                - 1.52 * abs(f)
                + U(-0.4, 0.4)
            )
            if i in [4, 7, 25, 33, 38, 42]:
                c += 2
            elif i in [5, 9, 27, 34, 39, 43] or abs(j) == w:
                c = 0
            d.point((23 + j, y), p[min(7, max(0, c))])
    d.polygon([(23, 17), (29, 23), (23, 29), (17, 23)], p[3], p[6])
    d.line((23, 20, 23, 26), p[7])
    return m


store("bell", bell())


def lantern(flame=False):
    m, d = blank(42, 64)
    p = bronze
    d.ellipse((14, 0, 28, 16), outline=p[1], width=4)
    d.ellipse((15, 1, 27, 15), outline=p[5], width=1)
    block(d, 17, 9, 25, 15, p)
    block(d, 5, 19, 37, 54, p)
    d.rectangle((9, 20, 33, 51), "#691824")
    for i, c in enumerate(["#b53615", "#e65613", "#ff9623", "#ffd948", "#fff696", "#fffedb"]):
        d.ellipse((8 + i, 23 + i * 2, 33 - i, 55 - i), c)
    d.polygon([(21, 12), (2, 24), (40, 24)], p[1], p[0])
    d.line((4, 23, 20, 12), p[6], 2)
    d.line((11, 21, 21, 13), p[4], 2)
    block(d, 1, 22, 40, 27, p)
    for s in (-1, 1):
        for x in [9, 13, 15]:
            d.line((21 + x * s, 29, 21 + x * s, 53), p[1 if x != 13 else 5])
        d.line((21, 25, 21 + s * 9, 37), p[0], 2)
        d.line((21 + s * 9, 48, 21, 54), p[2], 2)
    block(d, 2, 52, 39, 57, p)
    block(d, 8, 56, 34, 61, p, 2)
    return m


lamp = store("lamp", lantern())
lamp.save(art / "lantern.png")


def fire(j):
    m, d = blank(28, 44)
    v = math.sin(j * PI / 2)
    for i, c in enumerate(["#ba2710", "#e63e10", "#ff7a11", "#ffbf16", "#ffe566", "#fffbda"]):
        h = 39 - 4 * i + R(-2, 2)
        w = 12 - i * 1.79
        for l in range(h):
            a = l / h
            x = round(14 + v * 4 * a + sin(l * 0.32 + j) * 1.8)
            r = round(w * math.pow(max(0, sin((a + 0.082) * 2.9)), 0.7) * (1 - a) ** 0.85)
            d.line((x - r, 42 - l, x + r, 42 - l), c)
    for _ in range(4):
        d.point((R(4, 25), R(0, 13)), "#ffcb41")
    return m


for i in range(4):
    store("fire" + str(i), fire(i))


def crystal():
    m, d = blank(26, 47)
    p = pal("142935 275365 3fadb8 61eace a7ffe5 fffbd3")
    d.polygon([(10, 0), (24, 14), (16, 46), (1, 30), (3, 11)], p[1], p[0])
    d.polygon([(4, 11), (9, 1), (12, 16), (9, 32), (3, 29)], p[3])
    d.polygon([(12, 15), (10, 1), (22, 14), (15, 36)], p[2])
    d.polygon([(16, 19), (19, 14), (13, 6), (15, 15)], p[4])
    d.line([(5, 11), (10, 2), (11, 14), (7, 27)], p[5], 2)
    return m


store("crystal", crystal())


def chest(opened):
    m, d = blank(65, 53)
    p = bronze
    block(d, 2, 21, 62, 51, p, 2)
    for y in [27, 33, 39, 45]:
        d.line((3, y, 60, y), p[0])
        d.line((4, y + 1, 60, y + 1), p[3])
    for x in [3, 52]:
        block(d, x, 21, x + 8, 51, p)
        for y in range(24, 51, 7):
            d.ellipse((x + 3, y, x + 5, y + 2), p[-2])
    d.rounded_rectangle((2, 6 if opened else 15, 62, 27), radius=5, fill=p[2], outline=p[0], width=2)
    d.line((6, 9 if opened else 18, 58, 9 if opened else 18), p[4], 2)
    if opened:
        d.rectangle((7, 10, 57, 24), p[0], p[4])
        block(d, 0, 24, 64, 29, p)
    else:
        block(d, 0, 25, 64, 30, p)
        block(d, 25, 21, 39, 37, p, 4)
        d.ellipse((29, 25, 35, 31), p[0])
        d.line((32, 27, 32, 33), p[0], 2)
        for x in [3, 52]:
            block(d, x, 15, x + 8, 30, p, 4)
    return m


store("cache", chest(False))
store("taken", chest(True))


def jar(k):
    m, d = blank(20, 27)
    p = pal("100f1f 3e2434 732331 a52635 e43a38 ff7544 fff298 ffffe7")
    if k:
        p = pal("120f1f 262545 224262 176871 24bdb7 73eacc f8f187 ffffe7")
    d.ellipse((1, 6, 18, 25), p[1], p[0])
    d.ellipse((3, 9, 16, 22), p[3], p[2])
    d.ellipse((6, 13, 14, 21), p[4])
    d.line((5, 14, 13, 14), p[5])
    d.line((4, 12, 6, 10), p[7], 2)
    d.line((15, 16, 15, 19), p[5])
    block(d, 6, 0, 13, 6, bronze)
    block(d, 4, 4, 15, 8, bronze, 4)
    return m


store("vial", jar(0)).save(art / "vial.png")
store("blue", jar(1))


def page():
    m, d = blank(33, 30)
    p = pal("321720 8a4427 b96935 e2a455 f7cf79 fde99b")
    d.polygon([(0, 23), (4, 5), (31, 3), (27, 24), (7, 27)], p[4], p[1], 2)
    for y in range(9, 22, 3):
        d.line((8, y, R(15, 24), y - 1), p[2])
    d.ellipse((20, 16, 26, 22), "#b42229", "#661531")
    d.line((5, 3, 30, 2), p[3], 4)
    d.line((2, 26, 27, 25), p[3], 4)
    return m


store("page", page())


def arch():
    m, d = blank(38, 58)
    p = bronze
    d.polygon([(19, 2), (34, 17), (34, 38), (19, 54), (4, 38), (4, 17)], p[0], p[4], 2)
    d.ellipse((6, 13, 32, 40), outline=p[6], width=2)
    d.polygon([(19, 0), (23, 23), (35, 27), (23, 31), (19, 55), (15, 31), (3, 27), (15, 23)], p[5], p[2])
    d.polygon([(19, 9), (22, 25), (19, 46), (16, 25)], "#fff6b2")
    return m


store("voice", arch())


def crosslever(on):
    m, d = blank(34, 48)
    p = bronze
    block(d, 5, 13, 29, 41, p, 1)
    block(d, 8, 16, 26, 38, rock, 2)
    d.ellipse((10, 20, 24, 34), p[0], p[3])
    y = 39 if on else 6
    x = 23 if on else 11
    d.line((17, 28, x, y), p[0], 6)
    d.line((17, 28, x, y), p[4], 4)
    d.ellipse((x - 6, y - 6, x + 6, y + 6), "#41d5ce" if on else "#f09028", p[1], 2)
    d.point((x - 2, y - 2), p[7])
    return m


store("switch", crosslever(False))
store("switchon", crosslever(True))


def coins():
    m, d = blank(25, 27)
    p = bronze
    d.ellipse((2, 1, 22, 25), p[4], p[1], 2)
    d.ellipse((5, 4, 19, 21), p[2], p[6])
    d.polygon([(12, 5), (16, 12), (12, 19), (8, 12)], p[5])
    d.line((12, 5, 12, 16), p[7])
    return m


store("sun", coins())


def bat():
    m, d = blank(71, 46)
    p = pal("110f20 22182c 451637 851b3c ad2141 e44945 f58461 fce2a7")
    for side in [-1, 1]:

        def pp(q):
            return [(35 + side * x, y) for x, y in q]

        d.polygon(
            pp(
                [
                    (0, 15),
                    (11, 6),
                    (22, 3),
                    (34, 0),
                    (30, 9),
                    (34, 23),
                    (25, 20),
                    (22, 27),
                    (16, 24),
                    (12, 31),
                    (6, 28),
                    (0, 43),
                ]
            ),
            p[3],
            p[0],
            2,
        )
        for x, y in [(34, 22), (23, 29), (12, 34), (2, 35)]:
            d.line(pp([(2, 20), (14, 8), (31, 1), (x - 2, y - 9), (x, y)]), p[1], 3)
            d.line(pp([(15, 7), (32, 1), (x, y - 2)]), p[4])
        d.polygon(pp([(0, 8), (4, 13), (12, 7), (7, 21), (9, 33), (0, 43)]), p[1], p[0])
        d.line(pp([(11, 8), (4, 14), (6, 20)]), p[5])
        d.line(pp([(3, 22), (6, 19)]), p[7], 2)
    d.polygon([(35, 19), (39, 26), (35, 32), (31, 26)], p[4], p[5])
    d.line((35, 23, 35, 28), p[7])
    return m


store("moth", bat())


def straws():
    m, d = blank(52, 61)
    p = pal("30252c 5a3b27 975329 d48c39 ecbf57 f9df86")
    for x in range(5, 46, 3):
        z = R(-4, 4)
        y = R(13, 39)
        d.line((x + 1, 60, x + z, y), p[R(1, 4)])
        d.line((x + z, y, x + 2 * z, y - 11), p[3], 3)
        d.line((x + z - 1, y, x + 2 * z - 1, y - 11), p[5])
        d.line((x + z, y + 11, x + z * 2 + 4, y + 1), p[2])
    return m


store("wheat", straws())


def chain():
    m, d = blank(8, 115)
    p = rock
    for i in range(0, 106, 9):
        d.ellipse((0, i, 7, i + 12), p[1], p[5])
        d.ellipse((2, i + 2, 5, i + 9), (0, 0, 0, 0))
        d.line((3, i - 4, 3, i + 4), p[0], 2)
    return m


store("chain", chain())
m, d = blank(41, 30)
for x in range(5, 40, 6):
    y = R(7, 21)
    block(d, x, y, x + 4, 28, bronze, 5)
    d.ellipse((x, y - 6, x + 4, y - 1), "#ff812e")
    d.line((x + 2, y - 5, x + 2, y), "#fffaba", 2)
store("votive", m)
# scattered bright sprites for bats, spores and sparks
for i in range(3):
    m, d = blank(24, 15)
    v = [0, 5, 12][i]
    d.line([(0, v), (5, 2 + v // 2), (11, 8), (17, 2 + v // 2), (23, v)], "#181427", 2)
    d.polygon([(9, 6), (14, 6), (11, 13)], "#161324")
    store("bird" + str(i), m)
# Local item metadata and shared cutouts, no sprite filtering.
sheet.save(art / "things.png")
(art / "things.json").write_text(json.dumps(meta))
print(len(meta), "cutouts")

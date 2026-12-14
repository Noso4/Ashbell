"""Forty-eight pixel miniatures: jewels, clothes, stores and attributes.

Opaque facets inside a one-pixel keyline. Icons share the copper, verdigris
and moonlight ramps of the two painted gloves. No external assets or fonts.
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1] / "Ashbell" / "art"
S = 48
T = Image.new("RGBA", (S * 6, S * 5))


def colors(v):
    return ["#" + x for x in v.split()]


ore = colors("1b1021 3f1c21 673425 9f5122 d68033 f5b958 ffe599 fff1d2")
steel = colors("140e21 30263d 51465d 756885 8b93ad c1c8c9 f7eddb fff6e3")
wood = colors("170e1e 331826 58262b 8f432a b6673a d39257 f0c98b f6de9c")
teal = colors("141027 142743 1d475c 256b80 279ca3 60d8cf a8f3d8 f6ffe3")
blue = colors("1b0f21 1f233e 253461 354d86 497aba 82b4cf c0dadb fff2e7")
red = colors("190e22 401a2a 702133 a8293c e44945 fa7754 fcb986 ffecd7")
green = colors("191023 142936 234137 386449 588b52 95b755 cede80 fff0b7")
purple = colors("150e21 271930 362451 523769 8664a4 b48dc8 f3cce0 fff4e0")


def begin():
    global tile, d
    tile = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(tile)


def end(i):
    outline = Image.new("RGBA", (S, S), ore[0])
    outline.putalpha(tile.getchannel("A").filter(ImageFilter.MaxFilter(3)))
    outline.alpha_composite(tile)
    T.alpha_composite(outline, (i % 6 * S, i // 6 * S))


def P(c, *v):
    d.polygon(v, fill=c)


def L(c, *v):
    d.line(v, fill=c)


def E(c, x, y, r, b=None):
    if b is None:
        b = r
    d.ellipse((x - r, y - b, x + r, y + b), fill=c)


def spark(x, y, c=ore):
    L(c[6], x - 3, y, x + 3, y)
    L(c[6], x, y - 4, x, y + 4)
    E(c[7], x, y, 1)


def gem(x, y, w, h, c):
    P(c[2], x, y - h, x + w, y - 1, x, y + h, x - w, y - 1)
    P(c[5], x, y - h, x + w, y - 1, x, y, x - w, y - 1)
    P(c[4], x, y - h + 2, x + w, y - 1, x + 1, y + 2)
    P(c[3], x - w, y - 1, x, y, x, y + h)
    P(c[6], x, y - h + 1, x - 2, y - 1, x - w + 1, y - 1)
    L(c[5], x + 1, y + h - 2, x + w - 1, y)
    L(c[7], x - 2, y - h + 3, x - w + 1, y - 1)
    E(c[7], x - 2, y - 2, 1)


def pendant(n):
    begin()
    c = [teal, red, blue, purple][n]
    k = ore if n % 2 == 0 else steel
    for sign in [-1, 1]:
        for j in range(9):
            x, y = 24 + sign * (3 + 2 * j), 12 - j
            E(k[1], x, y, 2)
            E(k[4 + j % 2], x, y, 1)
            d.point((x - 1, y - 1), k[6])
    E(k[3], 24, 12, 4, 6)
    E(k[0], 24, 12, 2, 4)
    L(k[6], 22, 9, 24, 7, 26, 8)
    if n == 0:
        for offset in [1, -1]:
            x = offset * 15
            P(k[3], 24 + x, 14, 24 + x, 29, 24, 39, 24, 24)
            L(k[6], 24 + x, 15, 24 + offset * 13, 23, 24, 34)
            L(k[5], 24 + x, 29, 24, 39)
        gem(24, 26, 13, 17, ore)
        gem(24, 26, 10, 14, c)
    if n == 1:
        for offset in [1, -1]:
            j = offset * 18
            P(ore[3], 24, 11, 24 + j, 30, 24, 42)
            L(ore[6], 24 + j, 30, 24, 12)
        E(ore[1], 24, 26, 15)
        E(ore[5], 24, 26, 13)
        E(c[2], 24, 26, 11)
        gem(24, 27, 9, 13, c)
        P(c[5], 17, 30, 15, 20, 20, 28, 29, 26, 34, 18, 33, 30, 24, 37)
        L(ore[6], 16, 23, 21, 29, 26, 21, 26, 29, 32, 25)
        gem(24, 31, 4, 5, red)
    if n == 2:
        E(steel[3], 24, 27, 16)
        E(steel[5], 23, 26, 15)
        E(c[1], 24, 25, 14)
        E(c[3], 24, 24, 12)
        E(c[4], 25, 21, 9)
        E(teal[6], 24, 27, 10)
        E(c[3], 27, 23, 10)
        E(c[4], 28, 22, 8)
        L(teal[7], 14, 30, 18, 35, 24, 37, 30, 35, 33, 32)
        spark(28, 22, teal)
        gem(24, 40, 4, 5, teal)
    if n == 3:
        for v in [-1, 1]:
            for m in range(4):
                j = 19 - m * 3
                x = 24 + j * v
                y = 12 + m * 5
                P(ore[2], x, y, x, y + 12, 24, 39, 24, 21)
                L(ore[6], x, y, x - v * 3, y + 8, 24, 32)
        gem(24, 28, 11, 18, ore)
        gem(24, 26, 9, 15, c)
        L(ore[6], 21, 32, 21, 23, 27, 20, 27, 29)
        E(ore[6], 19, 32, 2)
        E(ore[6], 25, 29, 2)
    spark(18, 19, c)
    end(n)


def mantle(n):
    begin()
    c = [red, purple, steel, teal][n]
    k = [ore, steel, ore, ore][n]
    # Silk in the deep folds, over a darker doublet.
    P(c[2], 7, 14, 16, 8, 31, 8, 40, 14, 44, 38, 33, 43, 24, 37, 12, 44, 3, 39)
    P(c[1], 19, 18, 31, 11, 36, 41, 24, 37, 15, 40)
    P(c[4], 8, 14, 22, 14, 15, 40, 4, 39, 8, 32)
    P(c[3], 24, 14, 38, 12, 42, 37, 35, 33)
    P(c[5], 9, 13, 13, 20, 8, 33, 6, 35)
    P(c[3], 18, 20, 18, 29, 12, 40)
    P(c[4], 29, 19, 36, 17, 40, 33, 36, 28)
    P(c[2], 11, 12, 15, 4, 27, 3, 34, 5, 38, 15, 26, 22, 15, 16)
    P(c[4], 11, 11, 16, 5, 29, 4, 35, 8, 25, 10, 19, 17)
    L(c[6], 14, 9, 17, 5, 29, 4)
    P(c[0], 17, 15, 22, 8, 30, 8, 34, 14, 24, 20)
    P(c[3], 6, 13, 16, 10, 23, 19, 38, 10, 41, 17, 30, 23, 23, 21, 11, 22)
    L(c[5], 6, 13, 16, 11, 20, 15)
    L(c[6], 20, 15, 23, 18)
    L(k[4], 6, 16, 17, 19, 24, 22, 39, 15)
    L(k[6], 7, 15, 17, 18, 24, 20, 38, 14)
    L(k[5], 4, 38, 12, 42, 18, 38, 22, 24)
    L(k[4], 26, 24, 33, 41, 43, 37)
    for j in range(n + 1):
        x = 6 + j * 2
        L(c[6], x, 37, x + 2, 34, x + 3, 37)
        L(k[4], 43 - x + 3, 37, 43 - x + 1, 34, 43 - x, 37)
    if n == 2:
        for j in range(4):
            for x in (9, 32):
                L(steel[5], x, 22 + j * 3, x + 2, 24 + j * 3, x + 6, 21 + j * 3)
    if n == 1:
        for j in range(5):
            L(c[5], 40 - j, 18, 39 - j, 25, 37 - j, 21)
    gem(24, 20, 5, 6, k)
    gem(24, 20, 3, 4, [blue, teal, red, purple][n])
    end(4 + n)


def boots(n):
    begin()
    c = [wood, purple, red, teal][n]
    k = steel if n == 1 else ore
    for x, y in ((24, 6), (9, 11)):
        P(
            c[1],
            x,
            y,
            x + 14,
            y,
            x + 12,
            y + 21,
            x + 20,
            y + 24,
            x + 22,
            y + 30,
            x + 9,
            y + 32,
            x + 1,
            y + 30,
            x + 1,
            y + 22,
            x + 3,
            y + 15,
        )
        P(
            c[3],
            x + 2,
            y,
            x + 12,
            y,
            x + 9,
            y + 13,
            x + 13,
            y + 23,
            x + 20,
            y + 26,
            x + 18,
            y + 28,
            x + 2,
            y + 28,
            x + 4,
            y + 18,
        )
        P(c[4], x + 4, y + 6, x + 12, y + 5, x + 9, y + 9, x + 5, y + 19)
        L(c[5], x + 5, y + 12, x + 7, y + 19, x + 14, y + 24, x + 17, y + 24)
        P(c[4], x - 2, y, x + 15, y - 2, x + 14, y + 5, x, y + 7)
        L(k[5], x - 2, y, x + 15, y - 2)
        L(c[5], x + 4, y + 2, x + 11, y + 1)
        for j in range(2):
            yy = y + 13 + j * 4
            L(k[1], x + 2, yy, x + 11, yy - 3)
            L(k[5], x + 2, yy + 1, x + 11, yy - 2)
        L(k[3], x + 2, y + 29, x + 20, y + 29, x + 20, y + 28)
        gem(x + 5, y + 20, 3, 4, k)
        E(c[2], x + 5, y + 20, 1)
        if n == 2 or n == 3:
            P(k[4], x + 1, y + 20, x - 5, y + 6, x + 3, y + 11)
            L(k[6], x + 1, y + 17, x - 4, y + 7)
            L(k[6], x + 1, y + 17, x + 2, y + 11)
    end(n + 8)


def jar(n, c):
    begin()
    k = ore if n in (12, 17) else teal
    P(
        steel[2],
        17,
        12,
        31,
        12,
        31,
        18,
        40,
        26,
        39,
        36,
        33,
        43,
        15,
        43,
        8,
        36,
        8,
        26,
        17,
        18,
    )
    E(c[4], 24, 30, 13, 12)
    E(c[2], 24, 32, 13, 9)
    E(c[3], 25, 34, 9, 6)
    P(c[1], 12, 24, 18, 17, 18, 13, 31, 12, 31, 19, 34, 23, 27, 25)
    L(c[5], 12, 24, 25, 25, 35, 22)
    L(steel[5], 10, 33, 10, 26, 18, 18)
    L(c[6], 13, 37, 17, 40, 30, 40)
    for u in [16, 18, 20]:
        E(steel[6], u, 22 - (u - 16), 1)
    P(wood[3], 18, 4, 30, 4, 29, 13, 19, 13)
    L(wood[6], 18, 4, 30, 4)
    P(k[4], 15, 10, 33, 10, 33, 14, 15, 14)
    L(k[6], 16, 11, 29, 11)
    L(k[1], 16, 14, 33, 14)
    if n == 12:
        P(
            ore[6],
            22,
            25,
            26,
            25,
            26,
            29,
            30,
            29,
            30,
            33,
            26,
            33,
            26,
            37,
            22,
            37,
            22,
            33,
            18,
            33,
            18,
            29,
            22,
            29,
        )
    else:
        gem(24, 31, 5, 7, k)
        gem(24, 31, 3, 5, c)
        if n == 17:
            L(wood[5], 32, 18, 41, 14, 43, 18, 38, 27, 34, 27)
    spark(15, 24, steel)
    end(n)


def stores():
    jar(12, red)
    jar(17, wood)
    jar(18, blue)
    begin()
    P(wood[2], 4, 27, 11, 16, 24, 10, 34, 10, 43, 18, 41, 28, 23, 38, 11, 39, 4, 34)
    P(wood[4], 4, 27, 12, 17, 23, 12, 34, 11, 41, 17, 35, 23, 18, 33, 7, 34)
    for j in range(3):
        x = 9 + j * 8
        y = 24 - j * 5
        P(wood[2], x, y, x + 5, y - 4, x + 11, y + 4, x + 8, y + 6)
        L(ore[5], x + 2, y - 1, x + 7, y + 3)
        L(ore[6], x + 5, y - 3, x + 9, y + 1)
    L(wood[5], 6, 28, 12, 19, 23, 12)
    L(wood[3], 9, 36, 18, 36, 32, 29)
    end(13)
    begin()
    gem(24, 24, 11, 21, blue)
    gem(14, 30, 8, 11, teal)
    gem(33, 28, 10, 14, teal)
    spark(22, 15, teal)
    spark(9, 11, teal)
    spark(28, 33, teal)
    end(14)
    begin()
    P(green[3], 7, 20, 22, 28, 25, 39, 43, 24, 37, 36, 26, 42, 10, 34)
    L(green[5], 8, 21, 24, 39, 41, 26)
    for x, y in [(14, 19), (30, 14), (27, 27)]:
        for a, b in [(5, 1), (-4, -2), (1, -6), (-3, 5), (3, 6)]:
            E(blue[4], x + a, y + b, 5)
            E(teal[6], x + a, y + b - 2, 3)
        E(ore[4], x, y, 4)
        spark(x, y)
    end(15)
    begin()
    E(purple[2], 21, 30, 14, 13)
    E(purple[4], 19, 26, 10, 9)
    L(wood[5], 21, 17, 25, 12, 25, 6, 29, 5)
    for x, y in [(18, 14), (24, 8), (32, 8), (37, 14), (32, 19)]:
        E(steel[3], x, y, 4)
        L(steel[5], x - 3, y - 2, x + 1, y - 3)
    L(ore[5], 8, 30, 20, 24, 33, 25)
    L(ore[4], 11, 37, 26, 30, 34, 30)
    spark(13, 23, steel)
    end(16)
    begin()
    E(ore[3], 24, 24, 18)
    E(ore[6], 23, 23, 17)
    E(green[1], 23, 23, 15)
    E(blue[2], 23, 23, 12)
    L(teal[4], 23, 9, 23, 36)
    L(teal[4], 9, 23, 36, 23)
    P(red[5], 35, 12, 26, 27, 20, 21)
    P(steel[6], 11, 35, 26, 27, 20, 21)
    E(ore[5], 23, 23, 3)
    E(ore[7], 23, 23, 1)
    end(19)
    begin()
    for x, y, k in [(35, 15, steel), (25, 10, ore)]:
        E(k[4], x, y, 8)
        E(k[6], x - 1, y - 1, 7)
        E(k[2], x, y, 5)
        E(k[0], x, y, 3)
        for i in range(5):
            L(k[i + 2], x - 3 + i, y + 6, x - 19 + i, y + 25)
        L(
            k[4],
            x - 16,
            y + 23,
            x - 11,
            y + 27,
            x - 11,
            y + 24,
            x - 8,
            y + 25,
            x - 7,
            y + 23,
            x - 13,
            y + 18,
        )
    end(20)
    begin()
    k = ore
    P(k[4], 4, 22, 21, 19, 33, 7, 44, 20, 26, 38, 14, 36)
    P(k[6], 5, 21, 29, 6, 39, 17, 25, 31, 14, 35)
    for i in range(3):
        L(k[3], 12 + i * 3, 22 + i * 3, 26 + i * 3, 12 + i * 3)
    E(red[3], 29, 31, 8)
    E(red[5], 29, 30, 6)
    spark(28, 28)
    end(21)
    begin()
    P(wood[1], 8, 11, 33, 5, 41, 9, 41, 38, 16, 44, 8, 39)
    P(ore[6], 10, 12, 33, 7, 39, 10, 15, 17)
    P(red[2], 15, 16, 41, 9, 41, 37, 15, 43)
    L(ore[4], 38, 12, 17, 17, 17, 41, 38, 36, 38, 12)
    gem(28, 26, 8, 9, ore)
    gem(28, 26, 6, 7, red)
    end(22)
    begin()
    for i in range(3):
        x = 4 + 13 * i
        y = [12, 6, 13][i]
        P(ore[5 - i % 2], x, y, x + 13, 19 - y + 2, x + 13, 43 - y // 2, x, 42 - y // 2)
    L(red[3], 9, 30, 15, 23, 25, 29, 31, 22, 38, 25)
    L(red[2], 24, 17, 31, 25)
    L(red[2], 25, 24, 32, 15)
    end(23)
    begin()
    for sign in [-1, 1]:
        x = 24 + sign * 9
        E(red[4], x, 17, 10)
        E(red[5], x - 2, 15, 7)
        P(red[3 if sign > 0 else 4], 24, 43, x + 10 * sign, 21, 24, 18)
        L(ore[5], 24, 42, x + 10 * sign, 22)
    L(ore[6], 9, 16, 12, 11, 16, 10)
    gem(24, 24, 6, 9, ore)
    end(24)
    begin()
    E(teal[1], 24, 24, 18)
    E(teal[4], 24, 24, 15)
    E(blue[2], 24, 24, 13)
    gem(24, 24, 5, 22, teal)
    gem(24, 24, 21, 4, teal)
    gem(24, 24, 9, 12, teal)
    spark(21, 21, teal)
    end(25)
    begin()
    for i in range(7):
        x = 7 + i * 4
        y = 39 - i * 4
        P(green[3 + i % 2], x, y, x + 3, y - 10, min(42, x + 15), y - 13, x + 10, y)
        L(green[6], x + 1, y - 7, min(42, x + 14), y - 13)
    L(ore[5], 5, 44, 34, 12)
    L(green[5], 12, 38, 31, 28)
    end(26)
    begin()
    E(ore[3], 24, 18, 10, 13)
    E(ore[0], 24, 18, 6, 9)
    L(ore[6], 16, 14, 19, 9, 26, 7, 31, 12)
    P(ore[3], 10, 19, 38, 19, 38, 41, 10, 41)
    P(ore[4], 12, 21, 35, 21, 35, 38, 12, 38)
    L(ore[6], 13, 22, 34, 22)
    E(ore[1], 24, 28, 4)
    P(ore[1], 23, 29, 25, 29, 28, 36, 20, 36)
    end(27)
    begin()
    E(wood[3], 24, 13, 10, 8)
    E(ore[1], 24, 13, 6, 5)
    P(wood[2], 6, 15, 42, 15, 41, 41, 7, 41)
    P(wood[4], 5, 12, 43, 12, 42, 22, 24, 30, 6, 23)
    L(ore[5], 6, 22, 24, 29, 42, 21)
    gem(24, 28, 5, 7, ore)
    gem(24, 28, 3, 4, teal)
    end(28)
    begin()
    gem(24, 24, 11, 19, ore)
    gem(24, 24, 9, 15, red)
    spark(18, 17)
    spark(35, 12)
    end(29)


def tailoring():
    """Re-dye existing ink, respecting the stitching, brass and leather.
    Keep the top 54 px separate so five pendants (including the bare staff)
    can combine with five coats without twenty-five full-size copies.
    """
    sheets = Image.new("RGBA", (5 * 162, 215 + 249 * 2))
    for start, file, cut in [
        (0, "dusk_staff", 105),
        (215, "grasp", 71),
        (464, "draught", 71),
    ]:
        base = Image.open(ART / (file + ".png")).convert("RGBA")
        for j in range(5):
            m = base.copy()
            pixels = m.load()
            for y in range(m.height):
                for x in range(m.width):
                    r, g, b, a = pixels[x, y]
                    if a == 0:
                        continue
                    if not start and y < 54 and b > r + 9 and g > r + 6:
                        new = [
                            (r, g, b),
                            (
                                b,
                                min(255, round(0.64 * r + 0.29 * g)),
                                round(0.55 * r + 0.28 * g),
                            ),
                            (round(0.76 * g + 0.24 * r), round(0.87 * g), b),
                            (round(0.86 * g + 0.14 * r), round(0.34 * g + 0.57 * r), b),
                            (
                                round((r + b) * 0.32),
                                round((g + b) * 0.36),
                                round(0.75 * b),
                            ),
                        ][j]
                    elif y >= cut and b >= r + 4 and b >= g + 4:
                        new = [
                            (b * 1.50, g * 0.94, r * 1.11),
                            (r * 1.19, g, b * 1.12),
                            (b * 1.28, b * 1.37, b * 1.54),
                            (r * 0.56, b * 1.27, b * 1.17),
                            (r, g, b),
                        ][j]
                    else:
                        continue
                    pixels[x, y] = tuple(max(0, min(255, round(c))) for c in new) + (a,)
            sheets.alpha_composite(m, (j * 162, start))
    sheets.save(ART / "linings.png", optimize=True)


if __name__ == "__main__":
    tailoring()
    for i in range(4):
        pendant(i)
        mantle(i)
        boots(i)
    stores()
    T.save(ART / "satchel.png", optimize=True)

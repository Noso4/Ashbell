"""Punched edging, lantern shading and face details of the speaking miniatures.

The original paper shapes are the poses. Work on a finer grid for hairlines,
eyelids and embroidery. Keep the cut contour: no screen-space interpolation.
"""

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter


def double(src):
    # Split each source stitch into four. Round a corner only if the two
    # coloured neighbours corroborate it. Preserve single-pixel lines.
    a = src.copy().view(np.uint32)[:, :, 0]
    n, s = np.roll(a, 1, 0), np.roll(a, -1, 0)
    w, e = np.roll(a, 1, 1), np.roll(a, -1, 1)
    corner = (n != s) & (w != e)
    b = np.empty((a.shape[0] * 2, a.shape[1] * 2), np.uint32)
    for dy, v in enumerate((n, s)):
        for dx, u in enumerate((w, e)):
            b[dy::2, dx::2] = np.where(corner & (u == v), v, a)
    return b.view(np.uint8).reshape(*b.shape, 4)


def etch(pixels, ink, name, style, colours, k):
    q = double(pixels)
    tag = ink.repeat(2, 0).repeat(2, 1)
    x, y = np.indices(tag.shape, dtype=float)[::-1]
    visible = q[:, :, 3] != 0
    light = np.mean(q[:, :, :3], axis=2)
    # Fixed point of the rig under the fringe, through all four drawings.
    move = [0, 2, 0, -2][k]
    y -= move * np.clip((161.0 - y) / 121, 0, 1)
    code = sum((i + 47) * ord(c) for i, c in enumerate(name))
    coat = (tag >= 209) & (tag <= 214)
    hair = (tag >= 216) & (tag <= 221)
    cloth = (y >= 57) & (y < 169) & ((light > 38) | coat)
    faces = (tag >= 222) & (tag <= 228) & (y < 52)
    run = np.floor(x + 0.13 * np.sin(y * 0.19) * (y - 56) * 0.11 + 0.082 * y)
    # Pile and satin folds, with very small dashed bright seams.
    edge = distance_transform_edt(visible)
    ridge = 0.06 * np.cos(run * 0.52) + 0.117 * np.sin(run * 0.97 + y * 0.103)
    c = (np.floor(x) * 7 + np.floor(y) * 11 + code) % 17
    wool = np.where(c < 4, 0.072, np.where(c > 14, -0.064, 0.0))
    z = gaussian_filter(light, 1.63)
    dv, du = np.gradient(z)
    volume = np.clip(0.0061 * du + 0.0092 * dv, -0.28, 0.34)
    shape = np.clip(
        0.814 + 0.202 * np.sin(x * 0.065 - 1.82) + 0.149 * ((108.0 - x) / 60.0),
        0.72,
        1.17,
    )
    lift = np.where(faces, 1.13 + 0.66 * volume, shape + volume)
    lift += cloth * (wool + ridge) + hair * (0.12 * np.sin(0.42 * y + x * 1.41) + wool)
    lift += 0.15 * np.sin(0.058 * x + 1.05) * (edge < 6) * visible
    embroidered = coat & (y > 53) & (x < 103) & (x > 41) & (light > 47)
    embroidery = np.abs((run + code) % 11 - 5) + np.abs((np.floor(y) + code) % 13 - 6)
    lift += 0.201 * embroidered * (embroidery == 3)
    values = q[:, :, :3] * lift[:, :, None]
    values += np.clip((89 - x) / 57, 0.0, 1.0)[:, :, None] * np.array([11.4, 4.0, 0.0])
    values += np.where((y > 75) & (y < 148) & (edge < 5), 1.0, 0.0)[:, :, None] * [
        0.0,
        0.0,
        7.0,
    ]
    q[:, :, :3] = np.uint8(np.clip(np.rint(values * 0.20) * 5.0, 0.0, 255.0))
    q[~visible] = 0
    image = Image.fromarray(q)
    d = ImageDraw.Draw(image)
    gold = "#e99d41"
    glow = "#ffe99e"
    deep = "#391832"
    ruby = "#a22037"
    # Headpieces on the moving fringe, not texturing over the eyes.
    if name in ("soroka", "leaf"):
        for i in range(7):
            u = 54 + 6 * i
            v = 19 + move + abs(3 - i) * 2
            d.polygon(
                [(u - 4, v + 1), (u - 7, v - 7), (u - 2, v - 5), (u + 4, v + 1)],
                "#16352b",
                "#122124",
            )
            d.line((u - 5, v - 5, u, v), "#88ab48", 2)
            d.ellipse(
                (u - 2, v - 3, u + 3, v + 2),
                "#eda439" if name == "leaf" else ruby,
                "#5a2732",
            )
            d.point((u - 1, v - 2), glow)
            d.line((u + 1, v, u + 2, v), "#fada6e" if name == "leaf" else "#ff6d46")
    if name in ("veil", "lecturer"):
        for i in range(9):
            u = 56 + 4 * i
            v = 13 + move + 2 * abs(i - 4)
            d.line((u, v - 6, u, v + 4), "#5e91ac", 2)
            d.line((u, v - 7, u, v - 2), "#9de1e4")
            d.line((u - 1, v - 5, u + 2, v - 5), glow)
            d.point((u, v - 6), "white")
    if name in ("dusk", "garnet"):
        for sign in [-1, 1]:
            for j in range(3):

                def pt(x, y, sign=sign):
                    return (75 + sign * x, y + move)

                base = 19 + j * 4
                line = [
                    pt(10, 29 + j * 2),
                    pt(base + 10, 8 + j * 9),
                    pt(base + 6, 23 + j * 6),
                    pt(14, 31 + j * 3),
                ]
                d.polygon(line, "#ad6224" if name == "garnet" else "#5e779c", "#351927")
                d.line(
                    (pt(12, 29 + j * 2), pt(base + 9, 11 + j * 9)),
                    "#ffd474" if name == "garnet" else "#96ffff",
                    2,
                )
    if name == "tollman":
        d.polygon([(63, 84), (86, 84), (94, 128), (58, 126)], "#402032", "#752b2b")
        for i in range(4):
            d.line((64, 89 + i * 9, 86, 95 + i * 9), "#b66429", 3)
            d.line((64, 88 + i * 9, 83, 93 + i * 9), gold)
    if style == 3:
        # Prism rivets, reflections of sky above a shaded visor.
        for x in range(58, 90, 6):
            d.line((x, 31 + move, x + 1, 31 + move), glow)
        d.line((64, 35 + move, 81, 35 + move), "#342036")
        if k != 3:
            for x in [67, 78]:
                d.line((x, 36 + move, x + 2, 36 + move), "#df8b45")
                d.point((x, 36 + move), glow)
    else:
        # A mouth opening on two syllables. The third cel blinks.
        for x in [66, 78]:
            y = 34 + move
            if k != 3:
                d.line((x - 2, y, x + 3, y), "#301323")
                d.line((x - 1, y + 1, x + 1, y + 1), "#301323")
                d.point((x + 1, y + 1), "#fcdf90")
            else:
                d.line((x - 1, y + 1, x + 3, y + 1), "#542028")
        d.point((72, 38 + move), colours[-1])
        d.point((73, 39 + move), colours[-2])
        d.point((74, 40 + move), colours[-5])
        if k == 1 or k == 2:
            y = 42 + move
            d.line((69, y, 75, y), deep if k == 1 else "#782036", 2)
            d.line((70, y + 2, 74, y + 2), deep if k == 1 else ruby)
            d.line((70, y + 3, 73, y + 3), colours[-4])
        if name == "goldsmith":
            d.line((66, 35 + move, 78, 35 + move), "#efad51")
            for x in [66, 78]:
                d.ellipse((x - 5, 30 + move, x + 5, 40 + move), "#273450", "#e4a34f")
                d.line((x - 3, 35 + move, x, 32 + move), "#729ebe", 2)
                d.line((x - 3, 34 + move, x - 2, 33 + move), "#eaffff")
    return image

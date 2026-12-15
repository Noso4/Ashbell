"""Two small print plates for the atelier. No samples from other games.

Run python Forge/press.py. Tempera uses pigment.py, the woodcut separates its
inks procedurally. Glass uses one perceptual colour per texel. Arcade instead
stores a *pair* of inks: two registered 32-cubes stacked vertically. Select
between them with an ordered screen, not RGB noise added before indexing.
"""
from paint import art, pal
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

GLASS = """
070711 0d0e1a 151726 202338 353751 525475 8784a0 c8bdcc
100d1f 1e1632 311f43 482f56 6d4670 946486 cc949c f8c9b4
1b101b 331723 572236 812c3d b03b43 e85240 ff8055 ffa464
23181e 432732 6b383d 974c46 c86959 de9276 ffc396 ffe1af
21191a 392924 594234 856044 b08256 d8a558 fbd26c fff6a6
302630 4d3e42 675659 927575 b3968a d8baa6 f6e0c6 fff6e2
131627 202639 353b51 4d5670 69748a 90949f b5b8bd e1e4dd
0b141b 0c2629 123932 17503b 266644 3f8750 62a657 a7cb6a
141c21 253220 3a4922 55642c 777b32 9a9d3f c4bd53 e4db83
101634 141d54 222e78 3a489a 5861b9 857dd5 b698ea e9d0fc
0e1a2d 112945 1d4162 325a84 4678a2 65a0be 91c0d2 c3dfe5
0b1c26 12313c 124954 166167 30857e 58aba1 93d8c6 dbfcde
140e13 29131d 441c2c 652038 993052 cb4875 fd72a2 ffb5be
171327 272441 3a3556 554767 775c7b a67c8e e4aba1 fffefa
"""
ARCADE = """
100d25 201838 422451 694376 a06daa d7aeeb
2c122b 601b3d 9e2647 e24555 ff7383 ffc3a6
3b2032 7d3d33 b95030 f68b35 ffc83e ffee88
3e3043 73465a 9b6666 c59375 f5c391 fff8d7
102535 0c4245 117053 25a35f 68d663 c2f576
283335 435038 699232 99bc34 d7de4e fff297
161e47 272978 4447b5 456be3 5cacf3 a1d8ff
153357 1b557a 1780a1 2abebd 85eddd fffffb
"""


def lab(rgb):
    c = np.where(rgb < .04045, rgb / 12.92, ((rgb + .055) / 1.055) ** 2.4)
    lms = np.cbrt(c @ np.array([[.412221, .211903, .088302],
                              [.536333, .680699, .281719],
                              [.051446, .107397, .629979]]))
    return (lms @ np.array([[.210454, 1.977998, .025904],
                            [.793618, -2.42859, .782771],
                            [-.004072, .450594, -.808676]])) * [1, 1.22, 1.14]


def make(name, words, side, paired=False):
    palette = np.array(pal(words), dtype=np.uint8)
    assert len(set(words.split())) == len(palette) == (48 if paired else 112)
    width, height = side * 8, side * side // 8
    y, x = np.indices((height, width))
    samples = np.stack([x % side, y % side, x // side + y // side * 8], axis=-1)
    grid = lab(samples.reshape(-1, 3) / (side - 1))
    inks = lab(palette / 255.)
    primary = cKDTree(inks).query(grid)[1]
    rows = [primary]
    if paired:
        # Project the quantisation error onto each possible companion.
        # Penalise long segments (high local contrast at short distance).
        origin = inks[primary]
        err = grid - origin
        scores = []
        for other in inks:
            d = other - origin
            length = (d * d).sum(axis=1)
            t = np.clip((err * d).sum(axis=1) / (length + 1e-8), 0, .5)
            loss = ((err - d * t[:, None]) ** 2).sum(axis=1)
            scores.append(loss + .038 * t * length)
        rows.append(np.argmin(scores, axis=0))
    image = palette[np.concatenate(rows)].reshape(-1, width, 3)
    Image.fromarray(image).save(art / (name + '.png'), optimize=True)
    print(name, image.shape, len(palette))


if __name__ == '__main__':
    make('prism', GLASS, 64)
    make('dotpair', ARCADE, 32, True)

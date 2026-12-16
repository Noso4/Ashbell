"""Cut a full-turn, cylindrical woodblock of cloud edges, far hills and cirrus.

Channels are masks rather than RGB: each may be re-inked at dawn or moonrise.
The dome is periodic, never mirrored. Keep the break over the western strait.
"""

from pathlib import Path
import numpy as np
import random, math
from PIL import Image
from scipy.ndimage import map_coordinates

art = Path(__file__).resolve().parents[1] / "Ashbell" / "art"
r = random.Random(3456)
gen = np.random.default_rng(2107)
W, H = 1536, 304
Y, X = np.indices((H, W), dtype="f")
X = X - W / 2


def noise(horizontal, vertical):
    a = gen.standard_normal((int(H / vertical) + 2, round(W / horizontal))).astype("f")
    return map_coordinates(
        a, [Y / vertical, (X + W / 2) * a.shape[1] / W], order=3, mode="grid-wrap"
    )


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def paint():
    # Closed lobes, built back-to-front around a broken contour. Each has
    # its own light falloff, avoiding the line of identical rim highlights.
    bank = np.zeros_like(Y)
    light = np.zeros_like(Y)
    points = [
        (-775, 123, 48),
        (-688, 184, 29),
        (-588, 184, 41),
        (-489, 177, 35),
        (-412, 196, 22),
        (-289, 135, 53),
        (-216, 157, 32),
        (-158, 178, 29),
        (33, 152, 51),
        (127, 193, 31),
        (206, 135, 63),
        (309, 192, 24),
        (383, 173, 33),
        (549, 134, 57),
        (651, 151, 39),
        (750, 112, 43),
    ]
    grains = (
        noise(18, 12) * 2.1
        + noise(6, 6) * 1.36
        + noise(2.4, 2.8) * 0.71
        + noise(1.4, 1.35) * 0.29
    )
    for xx, yy, sz in points:
        for j in range(57):
            k = r.uniform(-1.55, 1.55)
            x = xx + sz * k
            y = yy + sz * (
                0.64 * k * k
                + 0.32
                + (0.03 * j if j > 24 else 0)
                - 0.33 * math.sin(j * 31.0)
            )
            u = sz * r.uniform(0.21, 0.73) * max(0.25, 1.1 - 0.27 * abs(k))
            if j > 40:
                u *= 0.42
            v = u * r.uniform(0.5, 1.28)
            if y > 230:
                continue
            for dx in [0, -W, W]:
                a = x + dx + W * 0.5
                x0, y0 = max(0, int(a - u - 10)), max(0, int(y - v - 10))
                x1, y1 = min(W, int(a + u + 10)), min(H, int(y + v + 10))
                if x0 >= x1 or y0 >= y1:
                    continue
                cut = np.s_[y0:y1, x0:x1]
                ry = (Y[cut] - y) / v
                rx = (X[cut] - x - dx) / u + 0.07 * ry
                d = 1.0 - np.hypot(rx, ry)
                ink = d + grains[cut] / (12 + u)
                clr = 0.51 - 0.43 * ry - np.sign(x + 67) * 0.18 * rx
                band = 0.138 * noise_l(cut, rx, ry, j)
                m = ink > 0
                fold = ramp(-0.1, 0.23, ink)
                e = (1.0 - fold) * np.clip(clr - 0.3, 0, 0.6)
                shade = (
                    clr + band + e * 0.38 - ink * 0.16 - ramp(168, 238, Y[cut]) * 0.37
                )
                shade = np.clip(shade, 0.0, 1.0)
                prev = light[cut]
                light[cut] = np.where(m, np.maximum(prev * 0.87, shade), prev)
                bank[cut] = np.maximum(bank[cut], m)
    # Long strokes with broken undersides, and small flanking clouds in the gap.
    rough = noise(44, 3) + noise(14, 2) * 0.34 + noise(6, 1.18) * 0.33
    brisk = noise(62, 13) * 0.7 + rough * 0.64 + noise(109, 2) * 0.35
    bank *= ramp(252, 203, Y + rough * 5.0)
    light = np.clip((light + 0.053 * grains - 0.04 + rough * 0.039), 0, 1)
    lit = (0.158 + light * 0.841) * bank
    cirrus = ramp(1.25, 1.9, brisk) * ramp(8, 116, Y) * ramp(252, 220, Y)
    lit = np.maximum(
        lit,
        0.43 * ramp(1.12, 1.68, rough + 0.5) * ramp(270, 216, Y) * ramp(185, 237, Y),
    )
    # Two strata of fractured peaks. Negative space over water faces west.
    hills = np.zeros_like(Y)
    for layer in range(2):
        coast = 1.0 - ramp(215, 330, -X) * ramp(548, 440, -X)
        rou = 0.0
        for step, scale in [(96, 21), (41, 7), (14, 4), (4, 2), (1, 0.9)]:
            cells = round(W / step)
            knots = gen.normal(size=cells)
            rou += (
                np.interp(
                    X[0] + W / 2,
                    np.arange(cells + 1) * W / cells,
                    np.r_[knots, knots[:1]],
                )
                * scale
            )
        crest = 259.0 - (34 - 17 * layer + rou) * coast
        h = (Y >= crest) & (coast > 0.16)
        n = (np.interp((X + 0.61 * Y + W * 0.5) % W, np.arange(W), rou) - rou) * 0.014
        hills = np.where(
            h,
            0.42
            + 0.28 * (1 - layer)
            + np.clip(n, -0.22, 0.33)
            + grains * 0.018
            - (Y - crest) * 0.004,
            hills,
        )
    block = np.stack(
        (lit, np.where(hills > 0, np.maximum(0.129, hills), 0), cirrus), axis=-1
    )
    block = np.int16(np.clip(block, 0, 1) * 15 + 0.5)
    Image.fromarray(np.uint8(block * 17)).save(art / "heavens.png", optimize=True)


def noise_l(cut, x, y, i):
    return np.sin(x * 3 + y * 4 + i * 0.73) * 0.33 + np.sin(x * 5 - y * 2 - i) * 0.2


def zenith():
    # Separate square exposure for the upper hemisphere, where cylindrical
    # azimuth and its derivatives become singular. R: day, G: ice, B: storm.
    from scipy.ndimage import gaussian_filter
    g = np.random.default_rng(4195)
    z, x = np.indices((512,512),dtype=float)
    def cloud(a,b):
        data=gaussian_filter(g.normal(size=z.shape),(a,b),mode='reflect')
        return data / data.std()
    warp=cloud(12,18)*6.1+cloud(3,5)*2.41+cloud(.72,1.1)*1.18
    ice=cloud(2,25)*.7+cloud(1.,6)*.41+cloud(21,34)*.61
    bank=np.zeros_like(z)
    for cx,cz in [(176,121),(371,304),(90,317),(340,83),(145,451)]:
        for _ in range(21):
            ox,oz=g.normal(0,32),g.normal(0,16)
            w=g.uniform(12,45);h=w*g.uniform(.58,1.07)
            a=(x-cx-ox+warp*.56)/w
            b=(z-cz-oz+warp)/h
            mask=np.hypot(a,b)<1.
            ink=.42-.32*b+.14*a+.037*warp+.041*ice
            bank=np.where(mask,np.maximum(np.clip(ink,.181,.99),bank*.84),bank)
    # The band bends over the zenith, with a dark break for stars.
    arc=np.abs(z+warp-203-.31*(x-200)-42.*np.sin(.015*x))
    eclipse=np.clip(.12+.51*np.exp(-arc/68)+.102*cloud(19,41)+.059*ice+.113*bank,0,1)
    silk=ramp(.92,1.91,ice)
    t=np.stack([bank,silk,eclipse],-1)
    Image.fromarray(np.uint8(np.rint(t*25)*10)).save(art/'zenith.png',optimize=True)


if __name__ == "__main__":
    paint()
    zenith()

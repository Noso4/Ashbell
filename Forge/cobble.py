import numpy as np
import random
from paint import blank, pal, tile, tint
from scipy.spatial import Voronoi


def pave(n, ps):
    from math import hypot

    p = pal(ps)
    m, d = blank(color=p[0])
    r = random.Random(911)
    U = r.uniform
    seeds = []
    for _ in range(800):
        x, y = U(0, 64), U(0, 64)
        if any(
            hypot(min(abs(x - a), 64 - abs(x - a)) * 0.74, min(abs(y - b), 64 - abs(y - b))) < 8.68
            for a, b in seeds
        ):
            continue
        seeds.append((x, y))
    pts = [(a + dx, b + dy) for dx in [-64, 0, 64] for dy in [-64, 0, 64] for a, b in seeds]
    vor = Voronoi(np.array(pts) * [0.74, 1])
    for pos, (x, y) in enumerate(pts):
        idx = vor.regions[vor.point_region[pos]]
        if not idx or -1 in idx:
            continue
        a = vor.vertices[idx] / [0.74, 1]
        if x < -14 or x > 78 or y < -14 or y > 78:
            continue
        q = random.Random(pos % len(seeds) * 3 + 73)
        k = q.choice([2, 2, 3, 3, 3, 4, 4, 5])
        poly = []
        for i in range(len(a)):
            for j in [i - 1, (i + 1) % len(a)]:
                v = 0.77 * a[i] + 0.23 * a[j]
                b = v * 0.889 + 0.111 * np.array([x, y])
                poly.append(tuple(np.rint(b).astype(int)))
        d.polygon(poly, p[k])
        for (u, v), (x1, y1) in zip(poly, poly[1:] + [poly[0]]):
            if (u + x1 - 2 * x) * 0.61 + (v + y1 - 2 * y) < -3:
                d.line((u, v, x1, y1), p[min(k + 1, 6)])
            else:
                d.line((u, v, x1, y1), p[max(1, k - 2)])
        for _ in range(4):
            u, v = q.randint(-4, 4) + x, q.randint(-2, 2) + y
            d.line((u, v, u + q.randint(1, 3), v), q.choice([p[k - 1], tint(p[k], 0.92), tint(p[k], 1.08)]))
        if q.random() < 0.14:
            d.line((x + 1, y - 3, x, y, x - 2, y, x - 2, y + 1), p[1])
    for _ in range(110):
        x, y = r.randint(0, 63), r.randint(0, 63)
        d.point((x, y), r.choice(p[1:6]))
    tile(n, m)

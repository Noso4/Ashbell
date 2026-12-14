"""Settle the loose set dressing on the surfaces it is actually drawn above.

The outdoor height grid alone misses bridges, steps, balconies, cabinets and
caps. Index the static triangles *before* adding fixtures. Find a vertical
contact, or a real point on a lintel for a lamp's hook. No screen-space offsets.
"""

from math import floor, hypot
from collections import defaultdict, Counter
import numpy as np


def contact():
    import mesh as world
    from carving import placements

    counts = Counter()
    cells = defaultdict(list)
    spans = []
    for (area, mode, *_), page in world.pages.items():
        if mode != 1:
            continue
        pts = np.asarray([row[0] for row in page])
        low = pts.min(axis=1)
        high = pts.max(axis=1)
        start = len(spans)
        for k, ((x, _, z), (u, _, v)) in enumerate(zip(low.tolist(), high.tolist())):
            # Do not index the skyline outside the playable volume.
            if x > 210 or z > 210 or u < -210 or v < -210:
                continue
            for i in range(floor(x / 4), floor(u / 4) + 1):
                for j in range(floor(z / 4), floor(v / 4) + 1):
                    cells[area, i, j].append(start + k)
        spans.extend(pts)
    spans = np.asarray(spans)

    def heights(area, x, z):
        game = world.y(x, z) if not area else 0.0
        indices = cells[area, floor(x / 4), floor(z / 4)]
        if not indices:
            return [game]
        q = spans[indices]
        # Barycentric test with the same diagonal as _make_mesh.
        a, b, c = q[:, [0, 0]].reshape(-1, 3), q[:, [1, 2]].reshape(-1, 3), q[:, [2, 3]].reshape(-1, 3)
        b = b - a
        c = c - a
        d = b[:, 0] * c[:, 2] - c[:, 0] * b[:, 2]
        valid = abs(d) > 1e-7
        d[~valid] = 1
        dx = x - a[:, 0]
        dz = z - a[:, 2]
        s = (dx * c[:, 2] - dz * c[:, 0]) / d
        t = (dz * b[:, 0] - dx * b[:, 2]) / d
        y = a[:, 1] + s * b[:, 1] + t * c[:, 1]
        return [game] + y[valid & (s >= -0.002) & (t >= -0.002) & (s + t <= 1.002)].tolist()

    def land(a, x, z, y):
        return max([v for v in heights(a, x, z) if v <= y + 0.157] or [world.y(x, z) if not a else 0])

    def post(a, x, z, base, top, r=0.044):
        if top - base < 0.008:
            return
        world.setzone(a)
        world.face(x, base - 0.09, z, 2 * r, 2 * r, top - base + 0.12, 26, 1.1, 0.84, 121)
        counts["post"] += 1

    def hang(a, x, h, z, base):
        # Shoot upwards first. Otherwise run a short strut to the nearest edge,
        # not to a bounding box or another unconnected lamp.
        level = heights(a, x, z)
        roof = min([v for v in level if v > h - 0.048] or [1000.0])
        end = (x, roof, z)
        if roof > h + 0.26:
            i = floor(x / 4)
            j = floor(z / 4)
            local = [k for u in range(i - 1, i + 2) for v in range(j - 1, j + 2) for k in cells[a, u, v]]
            if local:
                q = spans[local]
                q = q[(q[:, :, 1].max(axis=1) > h - 0.13) & (q[:, :, 1].min(axis=1) < h + 4.0)]
                if len(q):
                    start = np.array([x, h, z])
                    edges = np.roll(q, -1, axis=1) - q
                    t = np.clip(
                        ((start - q) * edges).sum(axis=2) / np.maximum(1e-8, (edges**2).sum(axis=2)),
                        0,
                        1,
                    )
                    p = (q + t[:, :, None] * edges).reshape(-1, 3)
                    p = p[p[:, 1] >= h - 0.14]
                    if len(p):
                        costs = np.linalg.norm((p - start) * [1.3, 1.0, 1.3], axis=1)
                        k = costs.argmin()
                        if costs[k] < roof - h:
                            end = p[k]
        reach = hypot(end[0] - x, end[2] - z)
        world.setzone(a)
        if end[1] - h > 14 or reach > 2.68:
            post(a, x, z, land(a, x, z, base), base + 0.125, 0.076)
            return
        # Dark chain or wall bracket. Brass ferrule overlaps the socket.
        if reach + abs(end[1] - h) > 0.012:
            world.beam((x, h - 0.09, z), tuple(end), 0.058 if reach < 0.13 else 0.084, 23, 0.91, 135)
        counts["hook"] += 1

    for e in world.objs + world.stock:
        if e["k"] not in (
            "herb",
            "chest",
            "memento",
            "page",
            "seal",
            "ending",
            "crate",
            "tool",
            "npc",
            "oil",
            "water",
            "cedar",
            "tone",
            "purse",
            "register",
            "font",
            "pad",
        ):
            continue
        x, h, z = e["pt"]
        a = e["zone"]
        if e["k"] == "herb":
            h = world.y(x, z)
        floor_y = land(a, x, z, h)
        if e["k"] in ("page", "memento", "seal", "ending", "tool"):
            assert abs(floor_y - h) < 0.36, (e, floor_y)
        e["pt"][1] = floor_y
        counts["object"] += 1
        if e["k"] in ("crate", "chest") and a == 0:
            # A plinth covers the downhill side rather than tilting the hinges.
            low = min(world.y(x + i, z + j) for i in (-0.59, 0.59) for j in (-0.36, 0.36))
            if floor_y - 0.046 > low and floor_y - low < 0.66:
                world.setzone(0)
                world.face(
                    x,
                    low - 0.083,
                    z,
                    1.14 if e["k"] == "chest" else 0.73,
                    0.716,
                    floor_y - low + 0.095,
                    26,
                    1,
                    0.58,
                    77,
                )
    for a, x, h, z, _, s, flame, *tag in world.lanterns:
        if not flame:
            hang(a, x, h + 0.435 * s, z, h - s * 0.47)
        elif h - s * 0.45 - land(a, x, z, h - s * 0.45) > 0.021:
            post(a, x, z, land(a, x, z, h - s * 0.45), h - s * 0.45, 0.087)
    for (a, k, _, _), rows in placements.items():
        for j, (x, h, z, s, t, dye) in enumerate(rows):
            if k == "lantern":
                hang(a, x, h + 0.927 * s, z, h + s * 0.04)
            elif k == "bramble" and a > 0 and h > 1.9:
                world.setzone(a)
                world.prism(x, h - 0.012, z, 0.237, 0.369, 0.293, 25, 7)
                world.prism(x, h + 0.239, z, 0.383, 0.383, 0.085, 15, 7)
                hang(a, x, h + 1.581, z, h)
            elif k == "chime":
                # The yoke is the tip of the stem; some bells already share a chain.
                ropes = [
                    (p[1], p[1] + p[3])
                    for (area, key, *_), items in placements.items()
                    if key == "rope" and a == area
                    for p in items
                    if abs(p[0] - x) + abs(p[2] - z) < 0.07
                ]
                top = h + 1.08 * s
                if not any(lo - 0.04 < top < hi + 0.04 for lo, hi in ropes):
                    hang(a, x, top, z, h)
            elif k in ("saint", "votive", "quartz", "fire0") or k.startswith("stone"):
                if not a and k == "quartz" and abs(z + 162) < 6 and abs(x + 22) < 7:
                    continue  # pinned through a meridian
                floor_y = land(a, x, z, h)
                if h - floor_y > 0.015:
                    if h - floor_y > max(0.21, 0.097 * s):
                        post(a, x, z, floor_y, h + 0.032, 0.157 * s if k == "saint" else 0.124 * s)
                    else:
                        rows[j] = (x, floor_y, z, s, t, dye)
                counts["static"] += 1
    world.setzone(0)
    print("Contact:", dict(counts))

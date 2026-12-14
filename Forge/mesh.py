"""Grid, road splines and static mesh compiler. All distances are metres, North = -Z."""

import json, struct, zstandard, random, math, sys
from math import sin, cos, pi, sqrt, hypot
from pathlib import Path
from collections import defaultdict
from PIL import Image, ImageDraw, ImageOps
import numpy as np
from scipy.ndimage import gaussian_filter, distance_transform_edt
from scipy.interpolate import CubicSpline
from paint import col, pal, mix, tint
import carving

base = Path(__file__).resolve().parents[1] / "Ashbell"
dst = base / "world"
art = base / "art"
frames = json.loads((art / "things.json").read_text())
random.seed(9408)
rng = np.random.default_rng(2025)
U = random.uniform
R = random.randint
pick = random.choice
TAU = 2 * pi
B = 216
N = 289
grid = 2 * B / (N - 1)
res = 4
F = 2 * B * res
V = np.linspace(-B, B, N)
X, Z = np.meshgrid(V, V)


def ss(a, b, x):
    d = np.clip((x - a) / (b - a), 0, 1)
    return d * d * (3 - 2 * d)


def n(x, y):
    return math.hypot(x, y)


def clamp(a, x, y):
    return max(x, min(y, a))


def river(x):
    return 16 + 4 * np.sin(x * 0.093)


def lake(x, z):
    return (np.hypot((x + 77) / 39, (z - 1) / 34) - 1) * 36


def pools(x, z):
    sea = x + 178 + 7 * np.sin(z * 0.089) + 4 * np.sin(z * 0.161)
    # Harbour front, indented fjord, eastern hot spring and the white mere.
    sea = sea + ss(40, 3, abs(z - 80)) * (x + 176.5 - sea)
    sea -= np.maximum(0, 29.0 - 0.75 * np.abs(z + 63))
    springs = np.hypot(x - 150, (z - 128) * 1.25) - 17
    mere = np.hypot((x + 71) * 0.91, (z + 153) * 1.23) - 23
    return np.minimum(
        np.minimum(sea, np.minimum(springs, mere)),
        np.minimum(lake(x, z), np.abs(z - river(x)) - 5.18),
    )


def biome(x, z):
    return (
        ss(15, 96, x + 7 * np.sin(z * 0.13)) * 0.51
        + 0.54 * ss(-3, -86, z + 12 * np.sin(0.087 * x)) * ss(-52, 13, x)
        + 0.22 * ss(32, -70, z) * ss(-23, -84, x)
    )


def ga(x, z, r, t, mag):
    return mag * np.exp(-(((X - x) / r) ** 2) - ((Z - z) / t) ** 2)


# Foothills, valley and the two plateaux.
H = (
    3.5
    + 1.94 * np.sin(X * 0.059) * np.cos(Z * 0.078)
    + 1.4 * np.sin(0.086 * Z + 0.07 * X)
    + 0.68 * np.cos(0.18 * Z - 0.064 * X)
    + 0.36 * np.sin(0.27 * X + 0.12 * Z)
)
H += (
    ga(0, 114, 28, 22, 4.3)
    + ga(-49, 90, 21, 23, 5)
    + ga(77, 60, 28, 34, 4.9)
    + ga(100, -38, 22, 30, 5)
    + ga(-82, -72, 38, 45, 10)
    + ga(98, -103, 23, 28, 12)
    + ga(35, 62, 13, 22, 4.15)
)
H += ss(0, -86, Z) * ss(65, 27, np.abs(X - 21)) * 17 + ga(-71, -39, 21, 16, 14)
# The road now crosses the old boundary into a ring of high moors, port
# terraces, warm springs and open western water. Do not wall off the passes.
H += ga(-24, -164, 51, 27, 16) + ga(131, -157, 43, 41, 17) + ga(-125, -127, 27, 26, 13)
H += ga(-98, 144, 36, 23, 8) + ga(11, 169, 42, 33, 7) + ga(150, -49, 38, 34, 6)
H += ga(79, 162, 23, 36, 12) + ga(176, 74, 18, 14, 7) + ga(-150, 35, 21, 8, 6)
cliffs = ss(186, 216, np.maximum(X, np.abs(Z)))
H += cliffs * (
    16 + 4 * np.sin(Z * 0.27) + 4 * np.cos(X * 0.22) + 4 * rng.random(H.shape)
)
H = np.maximum(H, 1.31)
D = pools(X, Z)
H = np.minimum(D * 0.47 + 0.53, H) * (1 - ss(1, 22, D)) + H * ss(1, 22, D)
H = np.maximum(H, -4)
# The central road and its river stone crossings.
for bx in [3, 72, -34]:
    bz = river(bx)
    w = (
        ss(14, 4, np.abs(X - bx))
        * ss(31, 12, np.abs(Z - bz))
        * ss(2.6, 8.3, np.abs(Z - bz))
    )
    H = H * (1 - w) + w * 2.9
w = ss(7, 2, np.abs(X - 115)) * ss(18, 3, np.abs(Z - river(X)))
H = H * (1 - w) + w * 0.14
# Softly terrace the hamlet slope and the rising castle path.
w = ss(28, 9, abs(X - 2)) * ss(110, 92, Z) * ss(37, 61, Z)
v = (
    3.5
    + 0.035 * (Z - 55)
    + 0.0015 * np.maximum(0, Z - 64) ** 2
    + 0.38 * np.cos(X * 0.21)
)
H = H * (1 - w) + w * v
w = ss(32, 6, np.abs(X - (5 - 0.22 * Z))) * ss(9, -6, Z)
v = 3 + 18 * ss(7, -77, Z)
H = H * (1 - w) + w * v


pads = []


def level(x, z, rx, rz, alt, margin=5):
    global H
    pads.append((x, z, rx, rz, alt))
    d = np.maximum(np.abs(X - x) - rx, np.abs(Z - z) - rz)
    f = ss(margin, 0, d)
    H += f * (alt - H)


def y(x, z):
    i = clamp((x + B) / grid, 0, N - 1.001)
    j = clamp((z + B) / grid, 0, N - 1.001)
    a = int(i)
    b = int(j)
    u = i - a
    v = j - b
    if u < v:
        return float(
            H[b, a] + (H[b + 1, a] - H[b, a]) * v + (H[b + 1, a + 1] - H[b + 1, a]) * u
        )
    return float(
        H[b, a] + (H[b, a + 1] - H[b, a]) * u + (H[b + 1, a + 1] - H[b, a + 1]) * v
    )


level(23, -92, 27, 25, 21, 9)
level(88, -26, 24, 21, 9, 10)
level(75, 60, 19, 19, 8.7, 8)
level(-69, -79, 25, 20, 14, 8)
level(-65, 84, 16, 10, 8.2, 9)
level(-68, -48, 9, 4, 16, 6)
level(101, -95, 11, 12, 15.8, 8)
level(-9, 68, 20, 8, 4.4, 5)
level(45, 99, 10, 9, 6, 6)
# The port is cut into two terraces. The tide stops beyond the retaining wall.
level(-154, 82, 20, 29, 2.33, 7)
level(-118, -121, 13, 12, 15, 9)
level(-22, -162, 18, 15, 21, 12)
level(-94, 163, 13, 11, 8, 7)
level(8, 158, 19, 14, 11, 8)
level(157, -52, 18, 17, 10, 8)
level(139, -156, 13, 17, 20, 12)
level(150, 152, 14, 7, 4.3, 5)
level(166, river(166), 7, 15, 2.9, 6)
level(166, river(166), 7, 4, -1.9, 3)
# Constrain elevation before *any* door, root or collider samples it. The
# erosion/dilation pair computes a Lipschitz envelope on the height lattice.
# A blur alone leaves the old near-vertical sides of the raised districts.
def grade(height, slope):
    def downhill(h):
        for axis in (0, 1):
            for _ in range(2):
                rise = (X if axis == 1 else Z) * slope
                h = np.flip(np.minimum.accumulate(h - rise, axis=axis) + rise, axis=axis)
        return h

    upper = -downhill(-height)
    lower = downhill(height)
    return lower * 0.56 + upper * 0.44


def reshape():
    # Lock the masonry to its surveyed altitude. Surround it with rounded
    # shoulders, not a square edge. Narrower pads leave space for the shore.
    raw = gaussian_filter(H, 1.88)
    raw = grade(raw, 0.49)
    lo = np.full_like(H, -9)
    hi = np.full_like(H, 50)
    for x, z, rx, rz, alt in pads[:-2]:
        if x == -154:
            rx = 18.3
        elif x == 75:
            rz = 14
        elif x == 88:
            rz = 15
        elif x == -68:
            rz = 3.85
        elif x == -22:
            rx = 16
        elif x == 150:
            rz = 4.9
        d = np.hypot(np.maximum(0, np.abs(X-x)-rx), np.maximum(0, np.abs(Z-z)-rz))
        ramp = np.where(d<4, d*d*.059, .472*(d-2))
        if x == -68:
            ramp = np.where(d<2, d*d*.122, .488*(d-1))
        lo = np.maximum(lo,alt-ramp)
        hi = np.minimum(hi,alt+ramp)
    # Keep a ford and both ends of every span walkable without levitating
    # the riverbed. Do not force the submerged middle of a bridge dry.
    for bx in (3,72,-34,166):
        for sign in [-1,1]:
            dz = np.abs(Z-river(bx)-sign*12.6)
            d = np.hypot(np.maximum(0,np.abs(X-bx)-3.4),np.maximum(0,dz-2.65))
            hi = np.minimum(hi, 2.94+.43*d)
            lo = np.maximum(lo, 2.94-.43*d)
    d = np.hypot(np.maximum(0,np.abs(X-115)-2.15),np.maximum(0,np.abs(Z-river(115))-7))
    lo=np.maximum(lo,.16-.39*d)
    hi=np.minimum(hi,.16+.39*d)
    # A continuous channel with a genuine deep-water middle even behind
    # the high shoreline. Through the port the masonry takes precedence.
    water = np.maximum(-3.91, (D+1.05)*.426)
    raw = np.minimum(raw,water)
    raw = np.maximum(raw, np.minimum(water,1.08))
    shaped = np.minimum(hi,np.maximum(raw,lo))
    return gaussian_filter(grade(shaped,.433),1.06)


H = reshape()

# Catmull-like interpolating paths form the continuous road graph.
paths = []


def path(width, *pts):
    paths.append((width, pts))


path(
    3.45,
    (-16, 132),
    (-5, 111),
    (0, 99),
    (1.1, 92),
    (-0.4, 85),
    (-2.2, 79),
    (0, 70),
    (1, 64),
    (-2, 55),
    (-3, 48),
    (2, 38),
    (3, 28),
    (3, 6),
    (6, -4),
    (15, -13),
    (14, -27),
    (16, -36),
    (22, -48),
    (23, -57),
    (23, -89),
)
path(
    2.65,
    (-121, 108),
    (-93, 88),
    (-64, 81),
    (-43, 78),
    (-30, 68),
    (-14, 68),
    (1, 69),
    (21, 76),
    (34, 78),
    (48, 72),
    (67, 77),
    (75, 73),
    (75, 60),
)
path(
    2.2,
    (-34, 71),
    (-46, 47),
    (-55, 40),
    (-81, 43),
    (-103, 53),
    (-123, 34),
    (-124, -9),
    (-118, -32),
    (-105, -47),
    (-81, -52),
    (-72, -62),
    (-69, -87),
)
path(2.55, (-1, 55), (-17, 48), (-33, 39), (-45, 43), (-56, 39))
path(
    2.1,
    (-34, 41),
    (-37, 33),
    (-34, 27),
    (-34, 10),
    (-32, -4),
    (-47, -34),
    (-62, -43),
    (-76, -59),
)
path(2.85, (13, -21), (1, -19), (-11, -22), (-31, -19), (-43, -30))
path(2.36, (-56, -67), (-35, -58), (-25, -49), (-5, -54), (23, -55))
path(
    2.55,
    (16, 73),
    (33, 62),
    (43, 43),
    (64, 37),
    (72, 30),
    (72, 10),
    (83, 1),
    (88, -8),
    (88, -23),
)
path(
    2.28,
    (74, 74),
    (86, 81),
    (101, 79),
    (109, 56),
    (122, 33),
    (115, 10),
    (123, -3),
    (102, -8),
    (85, -5),
    (70, -3),
    (53, -8),
    (38, -15),
    (15, -17),
)
path(2.1, (70, -4), (68, -27), (64, -49), (48, -58), (23, -54))
path(1.95, (30, 77), (38, 92), (47, 101), (67, 104), (90, 90), (101, 77))
path(1.75, (-29, 66), (-42, 85), (-27, 104), (-4, 110))
path(
    1.8,
    (87, -7),
    (104, -11),
    (108, -35),
    (105, -54),
    (100, -74),
    (102, -94),
    (89, -106),
    (72, -93),
    (69, -60),
    (63, -44),
)
path(
    1.4,
    (-68, -61),
    (-48, -72),
    (-50, -86),
    (-69, -94),
    (-89, -88),
    (-88, -70),
    (-71, -60),
)


# Long-distance bridle paths, not just scattered props in a larger box.
path(3.1, (-92, 88), (-115, 99), (-137, 86), (-155, 85), (-172, 82))
path(
    3.3,
    (-157, 111),
    (-157, 88),
    (-157, 71),
    (-158, 58),
    (-145, 38),
    (-119, 37),
    (-115, 42),
)
path(2.3, (-136, 88), (-137, 67), (-155, 66), (-174, 69))
path(
    2.4,
    (-158, 103),
    (-138, 133),
    (-94, 158),
    (-62, 154),
    (-28, 141),
    (-16, 132),
    (-12, 119),
)
path(2.7, (-94, 158), (-90, 138), (-65, 112), (-65, 88))
path(
    2.5,
    (-16, 132),
    (0, 154),
    (26, 163),
    (62, 152),
    (93, 135),
    (130, 141),
    (150, 152),
    (181, 155),
)
path(2.1, (8, 185), (9, 157), (12, 132), (47, 103))
path(2.7, (95, 91), (119, 100), (147, 103), (170, 112), (175, 135), (152, 154))
path(
    2.2,
    (74, 75),
    (119, 62),
    (143, 45),
    (166, 32),
    (166, 3),
    (158, -17),
    (157, -48),
    (158, -86),
    (139, -154),
)
path(2.54, (172, 112), (159, 77), (142, 47), (117, 27), (115, 10), (122, -3))
path(3.0, (103, -32), (138, -44), (159, -52), (180, -49))
path(
    2.1,
    (154, -67),
    (124, -79),
    (109, -100),
    (135, -149),
    (123, -167),
    (84, -152),
    (50, -136),
    (-20, -162),
    (-40, -147),
    (-71, -118),
    (-91, -88),
)
path(
    2.6,
    (-24, -165),
    (-49, -181),
    (-89, -184),
    (-117, -138),
    (-118, -120),
    (-106, -86),
    (-104, -54),
    (-128, -28),
    (-134, 1),
)
path(2.3, (-150, -153), (-122, -120), (-88, -97), (-71, -88))
path(2.7, (-119, -120), (-146, -95), (-127, -57), (-103, -53))
path(2.0, (-17, -166), (-12, -130), (-4, -99), (-28, -70), (-42, -68))
path(2.0, (63, -148), (56, -128), (74, -93))


def ip(x, z):
    return round((x + B) * res), round((z + B) * res)


def road_image(scale=res):
    m = Image.new("L", (2 * B * scale,) * 2)
    d = ImageDraw.Draw(m)
    for width, pts in paths:
        n = len(pts)
        v = CubicSpline(np.arange(n), np.array(pts), bc_type="natural")(
            np.arange(0, n - 1 + 0.001, 0.04)
        )
        d.line(
            [tuple(round((i + B) * scale) for i in p) for p in v],
            fill=255,
            width=max(1, int(scale * width)),
            joint="curve",
        )
    return m


roads = road_image()
rd = ImageDraw.Draw(roads)
shade = Image.new("L", (F, F), 248)
sd = ImageDraw.Draw(shade)


def road_rect(x, z, w, d):
    rd.rectangle([ip(x - w, z - d), ip(x + w, z + d)], 255)


for vals in [
    (-7, 68, 12, 4),
    (75, 60, 5, 7),
    (23, -84, 17, 12),
    (89, -24, 11, 10),
    (-70, -79, 18, 10),
    (-67, 83, 5, 5),
    (-157, 82, 9, 13),
    (-157, 67, 5, 5),
    (-172, 82, 3, 24),
    (-22, -162, 13, 12),
    (157, -52, 9, 7),
    (8, 158, 7, 5),
]:
    road_rect(*vals)
ZONES = [{"id": k, "obs": [], "rooms": []} for k in range(5)]
zone = 0
pages = defaultdict(list)
objs = []
lights = []
spawns = []
pins = []
bridges = []
skip = []
lanterns = []
people = []
stock = []


def setzone(k):
    global zone
    zone = k
    while len(ZONES) <= k:
        ZONES.append({"id": len(ZONES), "rooms": [], "obs": []})


def floor(x, z):
    return y(x, z) if not zone else 0


def room(x1, z1, x2, z2):
    ZONES[zone]["rooms"].append([x1, z1, x2, z2])


def block(x, z, w, d, top=99):
    ZONES[zone]["obs"].append([x, z, w * 0.5, d * 0.5, top])


def cyl(x, z, r, top=99):
    ZONES[zone]["obs"].append([x, z, r, 0, top])


def clear(x, z, rx, rz):
    skip.append((x, z, rx, rz))


def pin(id, name, x, z, size, icon):
    pins.append(dict(id=id, name=name, x=x, z=z, size=size, icon=icon))


def obj(k, id, x, z, name="", dy=0, **extras):
    a = dict(k=k, id=id, pt=[x, floor(x, z) + dy, z], name=name, zone=zone)
    a.update(extras)
    objs.append(a)
    return a


def threshold(key, name, x, h, z, w, high, nx, nz, target, **extras):
    # Every door leaf belongs to a traversable threshold. Black depth beyond the moving leaves.
    panel(
        x - nx * 0.026,
        h,
        z - nz * 0.026,
        w + 0.039,
        high + 0.039,
        23,
        int(bool(nx)),
        0.27,
        0,
    )
    return obj(
        "return" if target < 0 else "portal",
        key,
        x,
        z,
        name,
        dy=h - floor(x, z),
        to=target,
        door=[w, high, nx, nz],
        **extras,
    )


def foe(k, x, z, id=""):
    spawns.append(
        dict(id=id or "foe" + str(len(spawns)), k=k, pt=[x, floor(x, z), z], zone=zone)
    )


def light(x, h, z, reach):
    lights.append([zone, x, h, z, reach])


def point(x, z, dx, dz):
    return (x + dx, floor(x + dx, z + dz), z + dz)


def top(x, z, w, d, c=95):
    if not zone:
        sd.ellipse([ip(x - w, z - d), ip(x + w, z + d)], c)


def house_shadow(x, z, w, d, h):
    if zone:
        return
    x0 = x - w / 2
    x1 = x + w / 2
    z0 = z - d / 2
    z1 = z + d / 2
    u = 0.67 * h
    v = -h * 0.46
    sd.polygon(
        [
            ip(x0, z0),
            ip(x0 + u, z0 + v),
            ip(x1 + u, z0 + v),
            ip(x1 + u, z1 + v),
            ip(x1, z1),
            ip(x0, z1),
        ],
        113,
    )
    sd.rectangle([ip(x0 - 0.32, z0 - 0.32), ip(x1 + 0.32, z1 + 0.32)], 80)


wheel = None


def rotator(center=None):
    global wheel
    wheel = center


def ptile(x, z):
    return int(math.floor(x / 32)), int(math.floor(z / 32))


def q(p, tile=2, uv=(1, 1), shade=1, mode=1, reach=0, flip=False):
    if wheel is not None:
        p = [np.asarray(v) - wheel for v in p]
        mode = 7
    x = p[0][0]
    z = p[0][2]
    cx, cz = ptile(x, z)
    reach = 0 if zone else (next((r for r in [0, 49, 83, 121, 178] if reach <= r), 194))
    key = zone, mode, reach, cx, cz
    if isinstance(uv[0], (int, float, np.floating)):
        u, v = uv
        uv = (
            [(0, 0), (u, 0), (u, v), (0, v)]
            if not flip
            else [(u, 0), (0, 0), (0, v), (u, v)]
        )
    if isinstance(tile, (int, float)):
        attr = [(tile, shade)] * 4
    else:
        attr = tile
    pages[key].append((p, uv, attr))


def rect(x, h, z, w, d, k, s=1, f=2, reach=0):
    q(
        [
            (x - w / 2, h, z - d / 2),
            (x + w / 2, h, z - d / 2),
            (x + w / 2, h, z + d / 2),
            (x - w / 2, h, z + d / 2),
        ],
        k,
        (w / f, d / f),
        s,
        reach=reach,
    )


def wall(x1, z1, x2, z2, lo, hi, k=2, t=2.6, s=1, reach=0, flip=False):
    l = hypot(x2 - x1, z2 - z1)
    uv = (l / t, (hi - lo) / t) if t else (1, 1)
    q(
        [(x1, hi, z1), (x2, hi, z2), (x2, lo, z2), (x1, lo, z1)],
        k,
        uv,
        s,
        reach=reach,
        flip=flip,
    )


def face(x, h, z, w, d, u, k, t=2.5, s=1, reach=0, cap=True):
    a = x - w * 0.5
    b = x + w * 0.5
    c = z - d * 0.5
    e = z + d * 0.5
    wall(a, c, a, e, h, h + u, k, t, s * 1.11, reach)
    wall(b, e, b, c, h, h + u, k, t, s * 0.63, reach)
    wall(b, c, a, c, h, h + u, k, t, s * 0.74, reach)
    wall(a, e, b, e, h, h + u, k, t, s * 0.98, reach)
    if cap:
        rect(x, h + u, z, w, d, k, s * 1.16, t or max(w, d), reach)
        if u>.035 and (h>floor(x,z)+.04 or u>2.3):
            rect(x,h,z,w,d,k,.53*s,t or max(w,d),reach)


def panel(x, h, z, w, l, k, axis=0, s=1, reach=88):
    if not axis:
        wall(x - w / 2, z, x + w / 2, z, h, h + l, k, 0, s, reach)
    else:
        wall(x, z - w / 2, x, z + w / 2, h, h + l, k, 0, s, reach)


def prism(x, h, z, r1, r2, height, k=2, n=10, t=2.8, rot=0, s=1, cap=True, reach=0):
    if 5<=n<12 and max(r1,r2)>.2:
        n += 4 if n<8 else 3
    for i in range(n):
        a = rot + i * TAU / n
        b = a + TAU / n
        c = (a + b) * 0.5
        shade = 0.85 + 0.23 * (-sin(c) + 0.66 * cos(c))
        uv = (max(r1, r2) * 2 * sin(pi / n) / t, height / t) if t else (1, 1)
        w = x + r2 * sin(a)
        v = z + r2 * cos(a)
        ww = x + r2 * sin(b)
        vv = z + r2 * cos(b)
        p = [
            (w, h + height, v),
            (ww, h + height, vv),
            (x + r1 * sin(b), h, z + r1 * cos(b)),
            (x + r1 * sin(a), h, z + r1 * cos(a)),
        ]
        q(p, k, uv, shade * s, reach=reach)
        if cap and r1 > .04 and h>floor(x,z)+.025:
            foot=[(x,h,z),(x+r1*sin(a),h,z+r1*cos(a)),(x+r1*sin(b),h,z+r1*cos(b)),(x,h,z)]
            q(foot,k,[((a-x)/(t or 1),(b-z)/(t or 1)) for a,_,b in foot],s*.53,reach=reach)
        if cap and r2 > 0.04:
            q(
                [
                    (x, h + height, z),
                    (ww, h + height, vv),
                    (w, h + height, v),
                    (x, h + height, z),
                ],
                k,
                (r2 / (t or r2), r2 / (t or r2)),
                s * 1.19,
                reach=reach,
            )


def beam(a, b, w, k=26, s=1, reach=86):
    # square span between arbitrary points
    p = np.asarray(a)
    v = np.asarray(b) - p
    length = np.linalg.norm(v)
    n = v / (length + 0.00001)
    right = np.cross(n, [0, 1, 0] if abs(n[1]) < 0.91 else [1, 0, 0])
    right *= 0.5 * w / np.linalg.norm(right)
    up = np.cross(right, n)
    corners = [up + right, up - right, -up - right, -up + right]
    for i in range(4):
        c = corners[i]
        d = corners[(i + 1) % 4]
        q(
            [p + c + v, p + d + v, p + d, p + c],
            k,
            (w * 0.85, length * 0.6),
            s * [1, 0.77, 0.58, 0.95][i],
            reach=reach,
        )


def sprite(name, x, h, z, height, w=0, reach=65, flip=False, kind=2):
    if carving.replace(zone, name, x, h, z, height, flip):
        return
    a, b, c, d = frames[name]
    u = (a + 0.18) / 1536
    v = (b + 0.18) / 1920
    r = (a + c - 0.18) / 1536
    t = (b + d - 0.18) / 1920
    w = (w or height * c / d) * 0.5
    if flip:
        u, r = r, u
    q(
        [(x, h, z)] * 4,
        [(-w, height), (w, height), (w, 0), (-w, 0)],
        [(u, v), (r, v), (r, t), (u, t)],
        mode=kind,
        reach=reach,
    )


def glow(x, h, z, size, blue=False, reach=65):
    a = 2 if blue else 0
    r = size * 0.5
    q(
        [(x, h, z)] * 4,
        [(-r, r), (r, r), (r, -r), (-r, -r)],
        [(a, 0), (a + 1, 0), (a + 1, 1), (a, 1)],
        mode=4,
        reach=reach,
    )


def flame(x, h, z, size=0.68, rad=6):
    if rad and 0.38 < h - floor(x, z) < 2.38:
        lanterns.append([zone, x, h + size * 0.45, z, rad, size, True])
        return
    sprite("fire0", x, h, z, size, kind=5)
    glow(x, h + 0.35 * size, z, size * 3.4)
    if rad:
        light(x, h + 0.53 * size, z, rad)


def lamp(x, h, z, rad=5.4, sz=0.86):
    if rad and h - floor(x, z) < 3.04:
        lanterns.append([zone, x, h, z, rad, sz, False])
        return
    sprite("lamp", x, h - sz * 0.5, z, sz)
    glow(x, h - 0.04, z, sz * 2.16)
    if rad:
        light(x, h, z, rad)


def lamppost(x, z, side=1):
    h = floor(x, z)
    a = x + side * 0.69
    face(x, h - 0.32, z, 0.21, 0.21, 3.87, 26, 1, 1, 84)
    face(x + side * 0.34, h + 3.06, z, 0.99, 0.16, 0.18, 26, 1, 1, 84)
    beam((x, h + 2.42, z), (a, h + 3.11, z), 0.114, 26)
    lamp(a, h + 2.59, z)
    cyl(x, z, 0.18)
    top(x, z, 0.41, 0.32, 118)


def brazier(x, z, h=None, scale=1, rad=6):
    if h is None:
        h = floor(x, z)
    s = scale
    prism(x, h - 0.12, z, 0.36 * s, 0.22 * s, 0.89 * s, 3, 7, 1, cap=False)
    prism(x, h + 0.74 * s, z, 0.19 * s, 0.46 * s, 0.48 * s, 15, 7, 1, s=0.7)
    prism(x, h + 1.17 * s, z, 0.49 * s, 0.49 * s, 0.14 * s, 23, 7, 1)
    flame(x, h + 1.27 * s, z, 0.98 * s, rad)
    cyl(x, z, 0.44 * s)
    top(x, z, 0.65 * s, 0.57 * s)


def terrain():
    field = H.astype("float32")
    normz, normx = np.gradient(field, grid)
    lt = (0.58 - (-0.54 * normx + 0.36 * normz)) / np.sqrt(1 + normz**2 + normx**2)
    sh = np.clip(0.79 + 0.325 * lt, 0.48, 1.13)
    rough = ss(0.44, 1.1, np.hypot(normz, normx))
    for x in range(-B, B, 16):
        for z in range(-B, B, 16):
            if min(pools(x + u, z + v) for u in [0, 8, 16] for v in [0, 8, 16]) < 10:
                q(
                    [(x, 0, z), (x + 16, 0, z), (x + 16, 0, z + 16), (x, 0, z + 16)],
                    0,
                    mode=3,
                )

    # Heights are shared with collision, the two pigment channels only need
    # one byte each. Land rebuilds UVs and tile indices from grid coordinates.
    return np.rint(sh * 128).astype("u1"), np.rint(rough * 64).astype("u1")


def write():
    setzone(0)
    relief, steepness = terrain()
    # Sea meets the sky instead of stopping at a square tile edge.
    for edge in [-B, B + 8]:
        rect_z = -540 if edge < 0 else 540
        q(
            [(-704, 0, edge), (-103, 0, edge), (-103, 0, rect_z), (-704, 0, rect_z)],
            0,
            mode=3,
        )
    q([(-704, 0, -B), (-B, 0, -B), (-B, 0, B + 8), (-704, 0, B + 8)], 0, mode=3)
    size = F
    zz, xx = np.indices((F, F), dtype="f") / res - B

    def noise(n):
        a = rng.normal(size=(n, n)).astype("f")
        return np.asarray(
            Image.fromarray(a).resize((size, size), Image.Resampling.BICUBIC)
        )

    r0 = np.asarray(roads).astype("f") / 255
    dd = (
        gaussian_filter(r0, 1.8) * 0.83
        + gaussian_filter(r0, 5) * 0.22
        + noise(760) * 0.12
        + noise(233) * 0.13
    )
    red = ss(0.23, 0.65, dd)
    s = np.asarray(shade).astype("f") / 255
    green = np.clip(
        0.38 * s
        + 0.41 * gaussian_filter(s, 1.12)
        + 0.21 * gaussian_filter(s, 7)
        + noise(60) * 0.066
        + noise(202) * 0.041,
        0,
        1,
    )
    blue = np.clip(biome(xx, zz) + noise(39) * 0.072 + noise(280) * 0.029, 0, 1)
    rgb = np.stack(
        [red, green, blue], 2
    )  # deliberately compact to stable lighting levels
    a = np.uint8(np.rint(rgb * 15) * 17)
    # An indexed mask takes little space in the four distribution formats.
    # Use nearest sampling in the game: gameplay exposure reads this same field.
    mask = Image.fromarray(a).resize((B * 5, B * 5), Image.Resampling.BILINEAR)
    mask.quantize(112, dither=Image.Dither.NONE).save(art / "field.png", optimize=True)
    carving.write()
    data = bytearray((np.rint(H * 1024) / 1024).astype("<f").tobytes())
    data.extend(b"INK3")
    data.extend(relief.tobytes())
    data.extend(steepness.tobytes())
    data.extend(struct.pack("<I", len(pages)))
    for (z, k, r, _, __), batch in pages.items():
        assert len(batch)<=16384,(z,k,r,len(batch))
        data.extend(struct.pack("<4I", z, k, r, len(batch)))
        for i in range(3):
            values = np.array([p[i] for p in batch], dtype="<f")
            steps = (1024, 65536, 4096)
            if k == 6:
                steps = (128, 65536, 64)  # roots and lengths of the small grass strokes
            elif k == 1:
                steps = (1024, 1024, 256)  # preserve all architectural edges
            step = steps[i]
            data.extend((np.rint(values * step) / step).astype("<f").tobytes())
    (dst / "valley.dat").write_bytes(
        struct.pack("<I", len(data)) + zstandard.ZstdCompressor(level=19).compress(data)
    )
    print(
        "Batches",
        len(pages),
        "+ 64 terrain tiles; quads",
        sum(map(len, pages.values())) + (N - 1) ** 2,
        "raw",
        len(data),
        "packed",
        (dst / "valley.dat").stat().st_size,
    )

    def clean(a):
        if isinstance(a, (np.floating, float)):
            return round(float(a), 3)
        if isinstance(a, dict):
            return {k: clean(v) for k, v in a.items()}
        if isinstance(a, (list, tuple)):
            return list(map(clean, a))
        return a

    level = clean(
        dict(
            zones=ZONES,
            entities=objs,
            lights=lights,
            foes=spawns,
            pins=pins,
            bridges=bridges,
            radius=B,
            limit=202,
            grid=N,
            lanterns=lanterns,
            people=people,
            stock=stock,
        )
    )
    (dst / "map.json").write_text(
        json.dumps(level, ensure_ascii=False, separators=(",", ":"))
    )
    print(
        len(objs),
        "interactions;",
        len(spawns),
        "enemies;",
        len(lights),
        "lights;",
        sum(len(x["obs"]) for x in ZONES),
        "solid obstacles",
    )

"""Independent cloth, hair and complexion dyes for the costume workshop."""

from pathlib import Path
import json

OUT = Path(__file__).resolve().parents[1] / "Ashbell/art/livery.json"


def pal(s):
    return ["#" + k for k in s.split()]


cloth = [
    pal(v)
    for v in [
        "101426 12273a 173942 20635f 33917b 62c799 c0e0a5",
        "160e21 371e34 612431 8d3537 c7553c f18752 ffb86b",
        "1c1120 3b1b25 773420 b75826 d68b30 febe56 f4e5a5",
        "140e1f 37132a 69182e a62339 d63835 f97847 ffaa61",
        "120f19 2d1e25 492a2c 6b3c30 a26136 c48346 f8bf69",
        "14112a 271938 401f53 60396c 995780 c58697 f2bda3",
    ]
]
ink = "#0a0915"
brass = pal("291326 6b3125 aa632f e3a249 ffde94 fff3b6")
steel = pal("0d1023 201f35 33354d 51546a 7a7d92 bbc1c7 fbf6d3")
linen = pal("201627 413040 6a4850 94635a c28f66 e6b782 fff3c6")
skin = pal("381624 65242f 993e36 b86248 e98c5b fdb97b ffdda0")
leather = cloth[4]


def swatch(row):
    garment, hair, face = row
    return (
        dyes[garment]
        + [cloth[1], linen, leather, steel, cloth[5], cloth[2]][hair]
        + faces[face]
    )


dyes = cloth + [
    pal(s)
    for s in (
        "0a0e1f 14182d 222947 344d78 336ca0 6db0c8 b3e7dd",  #  6 woad
        "130f22 272234 484456 776a70 b2a294 d2c9b2 fff5d4",  #  7 pearl
        "0d1122 171f2a 2a3f34 42623b 6f8f38 9cab43 eada67",  #  8 nettle
        "170f23 321d39 5b194c 85275d aa3e6e fc7280 ffd2a0",  #  9 cherry
        "151126 191b38 262055 403689 7056ad ac8ad8 eed0fd",  # 10 iris
        "130b21 291526 3d1831 62172c 982035 dc3838 fe813a",  # 11 madder
        "111525 182637 263a49 405669 638da3 8dbacd d3e6ef",  # 12 pewter
        "190f21 2d1b2a 532a27 914528 ca702a faa349 f7e4a3",  # 13 copper
        "171123 261e2c 49302c 805333 b87d2e eab558 fdf2bc",  # 14 ochre
        "13111c 201b2a 393048 533f61 674e6d 976782 f2c6a5",  # 15 mulberry
    )
]
faces = [
    skin,
    pal("241425 411e2e 612734 8b3b39 a8563e d17b54 f8b680"),
    pal("461825 61252c aa4f4b cf7259 f6a27c ffcca2 ffe4ad"),
]
livery = {
    "enna": (0, 0, 0),
    "brin": (14, 3, 1),
    "vela": (11, 2, 2),
    "dove": (7, 5, 1),
    "snail": (6, 3, 1),
    "kus": (5, 2, 0),
    "ava": (6, 1, 2),
    "theo": (7, 0, 0),
    "cherry": (9, 3, 2),
    "lime": (8, 2, 0),
    "ram": (13, 4, 0),
    "kar": (13, 2, 1),
    "fil": (15, 1, 1),
    "iona": (10, 3, 0),
    "lute": (2, 2, 1),
    "roan": (1, 0, 2),
    "watch": (3, 2, 1),
    "mint": (0, 1, 2),
    "ashore": (8, 3, 0),
    "toma": (14, 0, 1),
    "keeper": (3, 1, 0),
    "duty": (11, 4, 1),
    "scribe": (12, 1, 0),
    "host_baker": (2, 0, 0),
    "host_haven": (7, 1, 2),
    "host_pilot": (12, 1, 1),
    "host_tea": (10, 5, 1),
    "host_pell": (6, 4, 0),
}


if __name__ == "__main__":
    OUT.write_text(json.dumps({name: i for i, name in enumerate(livery)}, indent=2) + "\n")
    print(len(livery), "personal liveries")

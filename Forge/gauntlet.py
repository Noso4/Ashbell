"""First-person silhouettes registered to the 384x216 ink grid."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageOps
import random
from math import sin

art = Path(__file__).resolve().parents[1] / "Ashbell/art"


def emblem(im, xy, j):
    x, y = xy
    d = ImageDraw.Draw(im)
    if j:
        d.polygon(
            [
                (x, y - 10),
                (x - 2, y - 4),
                (x - 4, y - 5),
                (x - 6, y + 2),
                (x - 3, y + 6),
                (x + 3, y + 5),
                (x + 6, y + 1),
                (x + 3, y - 5),
                (x + 3, y - 1),
            ],
            "#fdad4a",
            "#ffed8b",
        )
        d.polygon(
            [(x, y - 3), (x - 2, y + 4), (x + 1, y + 5), (x + 2, y + 2)], "#d33d1d"
        )
    else:
        d.polygon(
            [
                (x, y - 9),
                (x - 6, y),
                (x - 6, y + 4),
                (x - 2, y + 7),
                (x + 3, y + 7),
                (x + 6, y + 3),
                (x + 5, y),
            ],
            "#4599b6",
            "#a6fff5",
        )
        d.line((x - 4, y + 2, x - 1, y - 3), "#f7fff2", 2)


def make():
    glove = Image.open(art / "grasp.png").convert("RGBA")
    glove = glove.resize((108, 166), Image.Resampling.NEAREST)
    staff = (
        Image.open(art / "sleeve.png")
        .convert("RGBA")
        .resize((157, 215), Image.Resampling.NEAREST)
    )
    staff.save(art / "dusk_staff.png")
    sheet = Image.new("RGBA", (360, 166))
    for j in range(3):
        im = Image.new("RGBA", (120, 166))
        d = ImageDraw.Draw(im)
        if j < 2:
            im.alpha_composite(glove, (0, 3))
            # Indigo glaze / oxblood glaze and brass armature.
            palette = (
                [
                    "#0d1327",
                    "#16213a",
                    "#1d4060",
                    "#205b74",
                    "#287893",
                    "#36bdba",
                    "#9df7e4",
                ]
                if not j
                else [
                    "#260f22",
                    "#461523",
                    "#672129",
                    "#92231e",
                    "#d03e1b",
                    "#fe7127",
                    "#ffbf62",
                ]
            )
            for i in range(5):
                z = 83 - i * 2
                x, y = z, 53
                w = 22 - i * 3
                h = 23 - i * 3
                d.ellipse((x - w, y - h, x + w, y + h), palette[i])
            d.polygon(
                [
                    (67, 36),
                    (72, 31),
                    (74, 19),
                    (90, 19),
                    (91, 32),
                    (99, 37),
                    (93, 39),
                    (71, 39),
                ],
                palette[1],
            )
            d.line([(71, 35), (77, 30), (77, 20)], palette[4], 4)
            for x, y, w, h in [
                (76, 11, 13, 9),
                (72, 17, 20, 6),
                (72, 27, 20, 4),
                (61, 48, 43, 6),
                (68, 70, 29, 5),
            ]:
                d.rectangle((x, y, x + w, y + h), "#3e1920", "#140e18")
                d.line((x + 1, y + 1, x + w - 1, y + 1), "#b46a32")
                d.line((x + 3, y + 2, x + w // 2, y + 2), "#e9a851")
                d.line((x + 3, y + 1, x + 5, y + 1), "#ffea96")
            d.ellipse((72, 40, 94, 62), palette[1], "#f9c455")
            d.ellipse((74, 42, 92, 60), palette[0], "#ac6834")
            emblem(im, (83, 51), j)
            d.line([(70, 41), (73, 37), (77, 36)], palette[-1], 2)
            d.line([(97, 35), (101, 40), (102, 44)], palette[3], 2)
            # Knuckles are a second layer in front of the handle.
            im.alpha_composite(glove.crop((42, 18, 81, 52)), (42, 21))
        else:
            rand = random.Random(728)
            d.polygon(
                [(25, 27), (98, 18), (119, 31), (119, 110), (25, 112)],
                "#46272a",
                "#100c18",
            )
            for i in range(6):
                x = 25 + i * 13
                y = 27 - i * 1.5
                d.polygon(
                    [(x, y), (x + 13, y - 1), (x + 13, y + 79), (x, y + 80)],
                    "#78402b",
                    "#1c1224",
                )
                for k in range(16):
                    v = x + rand.randint(1, 11)
                    z = y + rand.randint(1, 64)
                    d.line(
                        (v, z, v, z + rand.randint(1, 12)),
                        rand.choice(["#ae5930", "#402322", "#703727"]),
                    )
            for x in [25, 95]:
                d.line((x, 28, x, 110), "#271829", 9)
                d.line((x - 2, 28, x - 2, 108), "#814132", 3)
            for y in [28, 102]:
                d.line((24, y, 100, y - 9), "#261426", 9)
                d.line((24, y - 3, 100, y - 12), "#d98c4e", 2)
                d.line((24, y, 100, y - 9), "#89462b", 4)
                for x in [27, 96]:
                    d.ellipse(
                        (
                            x - 2,
                            y - 1 - (x - 24) * 0.122,
                            x + 1,
                            y + 2 - (x - 24) * 0.122,
                        ),
                        "#fcd265",
                        "#361722",
                    )
            d.line((96, 30, 34, 98), "#1b1423", 11)
            d.line((96, 30, 34, 98), "#83492b", 8)
            d.line((94, 29, 32, 97), "#df9650", 2)
            im.alpha_composite(glove, (-34, 24))
        sheet.alpha_composite(im, (j * 120, 0))
    sheet.save(art / "carried.png")


if __name__ == "__main__":
    make()

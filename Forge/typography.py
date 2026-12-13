"""The original Pixelify Sans file omits two Cyrillic capitals from its cmap. Register the existing matching contours for portable Web builds instead of system fallbacks."""

from fontTools.ttLib import TTFont
from pathlib import Path

path = Path(__file__).resolve().parents[1] / "Ashbell" / "fonts" / "pixel.ttf"
f = TTFont(path)
if 0x41E not in f.getBestCmap():
    for t in f["cmap"].tables:
        if t.isUnicode():
            t.cmap[0x41E] = "O"
            t.cmap[0x41F] = "Pi"
    for n in f["name"].names:
        if n.nameID in [1, 3, 4, 6, 16]:
            n.string = (
                n.toUnicode()
                .replace("Pixelify Sans", "Ashbell Runes")
                .replace("PixelifySans", "AshbellRunes")
                .encode(n.getEncoding())
            )
    f.save(path)
assert all(i in f.getBestCmap() for i in range(1040, 1104))

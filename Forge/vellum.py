import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from paint import art, col, rng


def img(key, a, c="080514"):
    m = Image.new("RGBA", (a.shape[1], a.shape[0]), col(c))
    m.putalpha(Image.fromarray(np.uint8(np.clip(a * 255, 0, 255))))
    m.save(art / (key + ".png"))


y, x = np.indices((162, 288), dtype="f")
X, Y = x / 287 - 0.5, y / 161 - 0.5
r = (2 * X) ** 2 + (2 * Y) ** 2
v = np.maximum(0, (r - 0.34) * 0.54) ** 2
img("edges", np.floor(42 * v) / 54)
img("hurt", np.floor(np.maximum(0, r - 0.49) * 25) / 24, "912432")
img("halo", np.floor(9 * np.maximum(0, 1 - np.hypot(X, Y) * 2) ** 2) / 9, "fff5db")
img(
    "curtain",
    (
        0.985
        - 0.955 * (np.clip((x - 40) / 156, 0, 1) ** 1.22) * (1 + 0.07 * np.sin(y * 0.026))
        + 0.105 * Y
        - 0.15 * np.cos(X * 3.2)
    ),
    "090815",
)
img(
    "ribbon",
    np.minimum(1, np.maximum(0, 1 - (X * 2) ** 6)) * np.minimum(1, np.maximum(0, 1 - (Y * 2) ** 6)),
    "0a0814",
)
# muted texture under modal inkwells
m = Image.new("RGBA", (192, 128))
y, x = np.indices((128, 192), dtype="f")
u = (
    0.5
    + np.sin(x * 0.09) * np.cos(0.17 * y) * 0.05
    + gaussian_filter(rng.random((128, 192)), 2) * 0.12
    + rng.normal(0, 0.051, (128, 192))
)
v = np.stack((u * 32, u * 29, u * 51), axis=2)
Image.fromarray(v.astype("uint8")).save(art / "ink.png")

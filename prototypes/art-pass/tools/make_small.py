"""Tiny sprites drawn in code rather than generated: at this size (a coin is
about 12 texels) it is cleaner to place the pixels by rule. Coins, scrap
shards, hearts and the warning mark."""
import os

import numpy as np
from PIL import Image

DARK = (43, 24, 28)


def outline(a):
    padded = np.pad(a, ((1, 1), (1, 1), (0, 0)))
    solid = padded[..., 3] > 0
    near = np.zeros_like(solid)
    near[1:, :] |= solid[:-1, :]
    near[:-1, :] |= solid[1:, :]
    near[:, 1:] |= solid[:, :-1]
    near[:, :-1] |= solid[:, 1:]
    edge = ~solid & near
    padded[edge, :3] = DARK
    padded[edge, 3] = 255
    return padded


def from_map(rows, colours):
    h, w = len(rows), len(rows[0])
    a = np.zeros((h, w, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colours:
                a[y, x, :3] = colours[ch]
                a[y, x, 3] = 255
    return a


def save(a, out_dir, name):
    Image.fromarray(a, "RGBA").save(os.path.join(out_dir, name + ".png"))
    print(f"{name:18s} {a.shape[1]:4d} x {a.shape[0]:<4d}")


def coin(light, mid, dark, shine, w=11, h=6, thick=2):
    """A coin lying flat, seen at an angle: an oval face and a rim below it."""
    a = np.zeros((h + thick, w, 4), np.uint8)
    cx, cy, rx, ry = (w - 1) / 2, (h - 1) / 2, w / 2, h / 2
    for y in range(h + thick):
        for x in range(w):
            def inside(yy):
                return ((x - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
            if inside(y):
                ring = ((x - cx) / (rx - 2.2)) ** 2 + ((y - cy) / (ry - 1.4)) ** 2
                c = mid if 0.55 < ring <= 1.25 else light
                a[y, x, :3] = c
                a[y, x, 3] = 255
            elif inside(y - 1) or inside(y - thick):
                a[y, x, :3] = dark
                a[y, x, 3] = 255
    for x in range(w // 4 + 1, w // 4 + 1 + max(2, w // 5)):
        a[max(1, h // 5), x, :3] = shine
    return outline(a)


def shard(rng, size, with_outline):
    """A jagged scrap of metal in greys, tinted by the game."""
    n = rng.integers(4, 7)
    angles = np.sort(rng.uniform(0, 2 * np.pi, n))
    radii = rng.uniform(0.7, 1.0, n) * size / 2
    pts = np.stack([np.cos(angles) * radii, np.sin(angles) * radii], 1) + size / 2
    a = np.zeros((size, size, 4), np.uint8)
    for y in range(size):
        for x in range(size):
            px, py = x + 0.5, y + 0.5
            inside = False
            j = n - 1
            for i in range(n):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
                    inside = not inside
                j = i
            if inside:
                a[y, x] = (235, 235, 235, 255)
    solid = a[..., 3] > 0
    if not solid.any():
        a[size // 2, size // 2] = (235, 235, 235, 255)
        solid = a[..., 3] > 0
    # Shade: the bottom and right edges are darker, the top-left is brightest.
    below = np.zeros_like(solid)
    below[:-1, :] = solid[1:, :]
    right = np.zeros_like(solid)
    right[:, :-1] = solid[:, 1:]
    a[solid & ~below, :3] = 150
    a[solid & ~right & below, :3] = 190
    ys, xs = np.where(solid)
    a[ys.min(), xs[ys == ys.min()].min(), :3] = 255
    ys, xs = np.where(a[..., 3] > 0)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    if a.shape[0] * a.shape[1] < size * size * 0.35:
        return shard(rng, size, with_outline)     # Too thin: roll again.
    return outline(a) if with_outline else a


# Small scrap: recognisable bits of metal, in three greys (L light, M mid,
# D dark) that the game tints. Ordered small to large.
SCRAP = [
    [".LM.",
     "L..D",
     "M..D",
     ".DD."],                 # washer
    ["L....",
     "LLM..",
     "MMMD.",
     ".DDDD"],                # shard
    ["LLLLM",
     "LMMMD",
     "MDDDD"],                # plate
    [".LLM.",
     "L...M",
     "L...D",
     "M...D",
     ".MDD."],                # nut
    ["LL....",
     "LMMMMD",
     "DD...."],               # bolt
    ["LL.",
     ".MM",
     "LL.",
     ".MM",
     "LL.",
     ".DD"],                  # spring
    [".LLLL.",
     "LLMMMD",
     "MMMMDD",
     ".DDDD."],               # can lid
    ["..L.L..",
     ".LLLLM.",
     "LLM.MMD",
     ".L...D.",
     "LMM.MDD",
     ".MMDDD.",
     "..M.D.."],              # gear
]

HEART = [
    ".HH...HH.",
    "HHHH.HHHH",
    "HSHHHHHHH",
    "HHHHHHHHH",
    ".HHHHHHH.",
    "..HHHHH..",
    "...HHH...",
    "....H....",
]

BANG = [
    ".RRRRRR.",
    "RRWRRRRR",
    "RRWRRRRR",
    "RRRRRRRR",
    "RRRRRRRR",
    "RRRRRRRR",
    ".RRRRRR.",
    ".RRRRRR.",
    ".RRRRRR.",
    "..RRRR..",
    "..RRRR..",
    "..RRRR..",
    "...RR...",
    "...RR...",
    "........",
    "........",
    "..RRRR..",
    ".RRWRRR.",
    ".RRRRRR.",
    ".RRRRRR.",
    "..RRRR..",
]
BANG_SMALL = [
    ".RRR.",
    ".RWR.",
    ".RRR.",
    ".RRR.",
    ".RRR.",
    "..R..",
    "..R..",
    ".....",
    ".RRR.",
    ".RRR.",
]


ARROW = [
    ".....G.....",
    "....GGG....",
    "...GGGGG...",
    "..GGGGGGD..",
    ".GGGGGGGDD.",
    "GGGGGGGGDDD",
    "...GGGDD...",
    "...GGGDD...",
    "...GGGDD...",
    "...GGGDD...",
]


def upgrade_sign(out_dir, green, green_dark):
    """The repair sign with its wrench painted out and a green arrow on the
    board instead: the sign that stands by anything you can upgrade."""
    a = np.array(Image.open(os.path.join(out_dir, "sign.png")).convert("RGBA"))
    rgb = a[..., :3].astype(int)
    solid = a[..., 3] > 0
    dark = rgb.sum(-1) < 200
    grey = solid & ~dark & (rgb.max(-1) - rgb.min(-1) < 45)
    board = solid & ~dark & ~grey & (rgb.sum(-1) > 560)
    colours, counts = np.unique(a[board][:, :3], axis=0, return_counts=True)
    # The wrench's dark outline goes too: dark pixels touching the grey.
    near = np.zeros_like(grey)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            near |= np.roll(np.roll(grey, dy, 0), dx, 1)
    a[grey | (near & dark & solid), :3] = colours[counts.argmax()]
    arrow = outline(from_map(ARROW, {"G": green, "D": green_dark}))
    ys, xs = np.where(grey)
    top = int(round(ys.mean() - arrow.shape[0] / 2))
    left = int(round(xs.mean() - arrow.shape[1] / 2))
    part = a[top:top + arrow.shape[0], left:left + arrow.shape[1]]
    part[arrow[..., 3] > 0] = arrow[arrow[..., 3] > 0]
    save(a, out_dir, "sign_up")


def build(palette, out_dir):
    def snap(c):
        d = ((palette.astype(int) - np.array(c)) ** 2 * np.array([3, 4, 2])).sum(-1)
        return tuple(int(v) for v in palette[d.argmin()])

    silver = (snap((226, 226, 232)), snap((176, 176, 188)), snap((112, 110, 128)), (255, 255, 255))
    save(coin(*silver), out_dir, "coin")
    save(coin(*silver, w=21, h=12, thick=4), out_dir, "coin_big")     # For the interface.

    greys = {"L": (245, 245, 245), "M": (200, 200, 200), "D": (150, 150, 150)}
    for i, rows in enumerate(SCRAP):
        save(outline(from_map(rows, greys)), out_dir, "scrap_%d" % i)
    rng = np.random.default_rng(11)
    for i, size in enumerate([9, 10, 12, 13]):
        save(shard(rng, size, True), out_dir, "chunk_%d" % i)

    water = snap((60, 205, 215))
    water_dark = snap((30, 150, 170))
    empty = snap((70, 56, 66))
    full = from_map(HEART, {"H": water, "S": (255, 255, 255)})
    for y in range(4, 8):
        for x in range(9):
            if full[y, x, 3] and x >= 4:
                full[y, x, :3] = water_dark
    none = from_map(HEART, {"H": empty, "S": empty})
    half = full.copy()
    half[:, 5:] = none[:, 5:]
    half[:, 4] = np.where(full[:, 4, 3:4] > 0, np.array([*water_dark, 255], np.uint8), 0)
    save(outline(full), out_dir, "heart_full")
    save(outline(half), out_dir, "heart_half")
    save(outline(none), out_dir, "heart_empty")

    red = {"R": snap((240, 70, 50)), "W": snap((255, 190, 150))}
    save(outline(from_map(BANG, red)), out_dir, "bang")
    save(outline(from_map(BANG_SMALL, red)), out_dir, "bang_small")

    # Green is not in the palette on purpose: it is kept for "this is good".
    upgrade_sign(out_dir, (110, 215, 90), (56, 156, 72))

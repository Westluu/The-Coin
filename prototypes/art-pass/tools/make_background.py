"""Bakes the whole floor plan into one image: art/background.png.

Both rooms, the back fence and back wall, the side walls seen from above,
the doorway, the painted arrows and the scenery props. It is 1040 x 400 texels and its top-left
corner sits at world (-1200, -500); layout.gd has the same numbers.
"""
import os

import numpy as np
from PIL import Image

W, H = 1040, 400
YARD = (40, 60, 520, 370)        # x0, y0, x1, y1 in texels
MINT = (530, 60, 1010, 370)
WALL = 10                        # Thickness of side walls and the divider.
DOOR = (156, 244)                # Rows of the doorway in the divider.
FENCE_H = 44                     # Height of the yard's back fence face.
WALL_H = 56                      # Height of the mint room's back wall face.
VOID = (34, 22, 30)

WOOD_LIGHT = (226, 140, 66)
WOOD = (196, 104, 44)
WOOD_DARK = (140, 70, 36)
BRICK_LIGHT = (150, 78, 54)
BRICK = (118, 60, 46)
MORTAR = (74, 40, 38)
DARK = (43, 24, 28)
BRASS = (232, 170, 50)
PAINT = (240, 200, 90)

# Scenery: (prop, x of its middle, y of its feet), in texels. Props stand
# against the back fence and wall, so they sit over the fence's face and
# scrap on the floor rarely runs under them.
SCENERY = [
    ("prop_tyres", 66, 72), ("prop_bike", 140, 70), ("prop_pot", 196, 67),
    ("prop_bin", 244, 71), ("prop_planks", 296, 70), ("prop_cone", 393, 70),
    ("prop_barrow", 430, 73), ("prop_crate", 498, 74),
    ("prop_stove", 556, 72), ("prop_bench", 668, 74), ("prop_sacks", 742, 73),
    ("prop_barrel", 800, 70), ("prop_anvil", 990, 75),
]
# Where the wall lamps hang over the mint room (x, in texels).
LAMPS = [650, 782, 997]
# Flat things lying on the floor: (prop, x of its middle, y of its middle).
FLOOR_THINGS = [("prop_mat", 556, 200), ("prop_tray", 636, 306)]


def bbox_of(rgba):
    ys, xs = np.where(rgba[..., 3] > 0)
    return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def remove_pebbles(rgba):
    """Grey pebbles would read as scrap, so paint dirt over them."""
    rgb = rgba[..., :3].astype(int)
    spread = rgb.max(-1) - rgb.min(-1)
    grey = (spread < 55) | (rgb.sum(-1) < 300)
    from scipy import ndimage as ndi
    grey = ndi.binary_dilation(grey, iterations=6)
    out = rgba.copy()
    for shift in (97, -97, 211, -211, 333):
        donor = np.roll(rgba, shift, axis=1)
        donor_bad = np.roll(grey, shift, axis=1)
        take = grey & ~donor_bad
        out[take] = donor[take]
        grey = grey & ~take
    return out


def warm_up_blues(rgba):
    """The bowl is the only blue thing in the game: turn any blue in the
    wall props (window, jars) amber."""
    rgb = rgba[..., :3].astype(float)
    blue = (rgb[..., 2] > rgb[..., 0] + 20) & (rgb[..., 2] > 90)
    v = rgb.max(-1)
    out = rgba.copy()
    out[blue, 0] = np.clip(v[blue] * 1.0, 0, 255)
    out[blue, 1] = np.clip(v[blue] * 0.78, 0, 255)
    out[blue, 2] = np.clip(v[blue] * 0.42, 0, 255)
    return out


def build(grounds, props, palette, shrink, out_dir):
    def snap_rgb(c):
        d = ((palette.astype(int) - np.array(c)) ** 2 * np.array([3, 4, 2])).sum(-1)
        return tuple(int(v) for v in palette[d.argmin()])

    img = np.zeros((H, W, 4), np.uint8)
    img[..., :3] = snap_rgb(VOID)
    img[..., 3] = 255
    palette_snap = snap_rgb

    def paste(tex, x, y):
        h, w = tex.shape[:2]
        x0, y0 = max(x, 0), max(y, 0)
        x1, y1 = min(x + w, W), min(y + h, H)
        part = tex[y0 - y:y1 - y, x0 - x:x1 - x]
        mask = part[..., 3] > 0
        img[y0:y1, x0:x1][mask] = part[mask]

    def rect(x0, y0, x1, y1, colour):
        img[y0:y1, x0:x1, :3] = snap_rgb(colour)

    # --- Floors -----------------------------------------------------------
    yw, yh = YARD[2] - YARD[0], YARD[3] - YARD[1]
    dirt = remove_pebbles(grounds["ground_yard"])
    crop_h = int(dirt.shape[1] * yh / yw)
    dirt = dirt[(dirt.shape[0] - crop_h) // 2:][:crop_h]
    dirt_small = shrink(dirt, yw, yh, palette)

    # Outside the walls: the same ground in deep shadow, so the edge of a
    # big window isn't one flat colour.
    outside = dirt_small.copy()
    dark = outside[..., :3].astype(float) * 0.2 + np.array(VOID) * 0.72
    flat = dark.reshape(-1, 3)
    d = ((flat[:, None, :] - palette[None].astype(float)) ** 2 * np.array([3, 4, 2])).sum(-1)
    outside[..., :3] = palette[d.argmin(1)].reshape(dark.shape)
    for ty in range(0, H, yh):
        for tx in range(0, W, yw):
            paste(outside if (tx // yw + ty // yh) % 2 == 0 else outside[::-1, ::-1], tx, ty)

    paste(dirt_small, YARD[0], YARD[1])

    slabs = grounds["ground_mint"][:1258]          # Four whole rows of slabs.
    half_w = yw // 2
    half_h = round(slabs.shape[0] * half_w / slabs.shape[1])
    tile = shrink(slabs, half_w, half_h, palette)
    row_a = np.concatenate([tile, tile[::-1, ::-1]], axis=1)
    row_b = np.concatenate([tile[::-1, ::-1], tile], axis=1)
    floor = np.concatenate([row_a, row_b, row_a], axis=0)[:yh]
    paste(floor, MINT[0], MINT[1])

    # --- Side walls, seen from above ---------------------------------------
    def wood_strip_v(x, y0, y1):
        rect(x, y0, x + WALL, y1, WOOD)
        rect(x + 1, y0, x + 3, y1, WOOD_LIGHT)
        for y in range(y0, y1, 7):
            rect(x, y, x + WALL, y + 1, WOOD_DARK)
        for y in range(y0 + 20, y1 - 8, 56):
            rect(x - 1, y, x + WALL + 1, y + 9, DARK)
            rect(x, y + 1, x + WALL, y + 8, WOOD_LIGHT)
            rect(x + 2, y + 5, x + WALL, y + 8, WOOD)
        rect(x, y0, x + 1, y1, DARK)
        rect(x + WALL - 1, y0, x + WALL, y1, DARK)

    def wood_strip_h(y, x0, x1):
        rect(x0, y, x1, y + WALL, WOOD)
        rect(x0, y + 1, x1, y + 3, WOOD_LIGHT)
        for x in range(x0, x1, 7):
            rect(x, y, x + 1, y + WALL, WOOD_DARK)
        for x in range(x0 + 24, x1 - 8, 56):
            rect(x, y - 1, x + 9, y + WALL + 1, DARK)
            rect(x + 1, y, x + 8, y + WALL, WOOD_LIGHT)
            rect(x + 5, y + 2, x + 8, y + WALL, WOOD)
        rect(x0, y, x1, y + 1, DARK)
        rect(x0, y + WALL - 1, x1, y + WALL, DARK)

    def brick_strip_v(x, y0, y1):
        rect(x, y0, x + WALL, y1, BRICK)
        for i, y in enumerate(range(y0, y1, 6)):
            rect(x, y, x + WALL, y + 1, MORTAR)
            rect(x + (3 if i % 2 else 6), y, x + (4 if i % 2 else 7), min(y + 6, y1), MORTAR)
            rect(x + 1, y + 1, x + 3, min(y + 2, y1), BRICK_LIGHT)
        rect(x, y0, x + 1, y1, DARK)
        rect(x + WALL - 1, y0, x + WALL, y1, DARK)

    def brick_strip_h(y, x0, x1):
        rect(x0, y, x1, y + WALL, BRICK)
        rect(x0, y + 5, x1, y + 6, MORTAR)
        for i, x in enumerate(range(x0, x1, 12)):
            rect(x, y, x + 1, y + 5, MORTAR)
            rect(x + 6, y + 5, x + 7, y + WALL, MORTAR)
            rect(x + 2, y + 1, x + 6, y + 2, BRICK_LIGHT)
        rect(x0, y, x1, y + 1, DARK)
        rect(x0, y + WALL - 1, x1, y + WALL, DARK)

    wood_strip_v(YARD[0] - WALL, YARD[1], YARD[3] + WALL)
    wood_strip_h(YARD[3], YARD[0] - WALL, YARD[2])
    brick_strip_h(MINT[3], YARD[2], MINT[2] + WALL)
    brick_strip_v(MINT[2], MINT[1], MINT[3] + WALL)
    brick_strip_v(YARD[2], YARD[1], DOOR[0])
    brick_strip_v(YARD[2], DOOR[1], YARD[3] + WALL)

    # The doorway: a wooden threshold between two brass-capped posts.
    rect(YARD[2], DOOR[0], MINT[0], DOOR[1], WOOD_DARK)
    for y in range(DOOR[0] + 5, DOOR[1], 11):
        rect(YARD[2], y, MINT[0], y + 1, DARK)
    rect(YARD[2] + 1, DOOR[0], YARD[2] + 3, DOOR[1], WOOD)
    for y in (DOOR[0] - 7, DOOR[1]):
        rect(YARD[2] - 2, y, MINT[0] + 2, y + 7, DARK)
        rect(YARD[2] - 1, y + 1, MINT[0] + 1, y + 6, BRASS)
        rect(YARD[2] + 3, y + 3, MINT[0] + 1, y + 6, WOOD_LIGHT)

    # --- Back fence and back wall (their faces, seen from the front) -------
    # Two different sections of fence, then the start of the first again,
    # mirrored, to fill the last stretch.
    def fence_tile(name):
        fence = bbox_of(grounds[name])
        fence = fence[:, : int(fence.shape[1] * 0.966)]     # Drop the last post so it tiles.
        return shrink(fence, round(fence.shape[1] * FENCE_H / fence.shape[0]), FENCE_H, palette)

    first, second = fence_tile("fence"), fence_tile("fence_2")
    x = YARD[0] - WALL
    for part in [first, second, first[:, ::-1]]:
        part = part[:, : max(YARD[2] - x, 0)]
        paste(part, x, YARD[1] - FENCE_H)
        x += part.shape[1]

    # Two different sections of wall side by side.
    def wall_tile(name):
        wall = warm_up_blues(bbox_of(grounds[name]))
        return shrink(wall, round(wall.shape[1] * WALL_H / wall.shape[0]), WALL_H, palette)

    strip = np.concatenate([wall_tile("wall"), wall_tile("wall_2")], axis=1)
    span = MINT[2] + WALL - YARD[2]
    strip = strip[:, strip.shape[1] - span:]
    paste(strip, YARD[2], MINT[1] - WALL_H)
    rect(YARD[2], MINT[1] - WALL_H, YARD[2] + 1, MINT[1], DARK)

    # --- Shadows the walls cast on the floor --------------------------------
    def shade(x0, y0, x1, y1, amount=0.78):
        block = img[y0:y1, x0:x1, :3].astype(float) * amount
        flat = block.reshape(-1, 3)
        d = ((flat[:, None, :] - palette[None].astype(float)) ** 2 * np.array([3, 4, 2])).sum(-1)
        img[y0:y1, x0:x1, :3] = palette[d.argmin(1)].reshape(block.shape)

    shade(YARD[0], YARD[1], YARD[2], YARD[1] + 5)
    shade(MINT[0], MINT[1], MINT[2], MINT[1] + 6, 0.7)
    shade(YARD[0], YARD[1] + 5, YARD[0] + 3, YARD[3])
    shade(MINT[0], MINT[1] + 6, MINT[0] + 3, DOOR[0])
    shade(MINT[0], DOOR[1], MINT[0] + 3, MINT[3])

    # --- Pools of lamplight on the mint room floor, under the wall lamps -----
    def lamplight(cx, cy, rx, ry, gain, warm):
        for y in range(max(cy - ry, MINT[1]), min(cy + ry + 1, MINT[3])):
            for x in range(max(cx - rx, MINT[0]), min(cx + rx + 1, MINT[2])):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                    c = img[y, x, :3].astype(float) * gain + np.array(warm)
                    img[y, x, :3] = snap_rgb(np.clip(c, 0, 255))

    for lamp_x in LAMPS:
        lamplight(lamp_x, MINT[1] + 6, 74, 46, 1.12, (10, 6, 0))
        lamplight(lamp_x, MINT[1] + 2, 46, 28, 1.12, (12, 7, 0))

    # --- Painted arrows on the yard floor, pointing at the doorway ----------
    mid = (DOOR[0] + DOOR[1]) // 2
    for i in range(3):
        tip = YARD[2] - 12 - i * 28
        for dy in range(-12, 13):
            x1 = tip - abs(dy)
            for x in range(x1 - 5, x1):
                if (x + dy) % 2 == 0 or abs(dy) < 11:
                    c = img[mid + dy, x, :3].astype(float) * 0.5 + np.array(PAINT) * 0.5
                    img[mid + dy, x, :3] = snap_rgb(c)

    # --- Scenery -------------------------------------------------------------
    def ground_shadow(cx, cy, rx, ry):
        for y in range(cy - ry, cy + ry + 1):
            for x in range(cx - rx, cx + rx + 1):
                if ((x - cx) / rx) ** 2 + ((y - cy) / max(ry, 1)) ** 2 <= 1.0:
                    c = img[y, x, :3].astype(float) * 0.72
                    img[y, x, :3] = snap_rgb(c)

    for name, cx, cy in FLOOR_THINGS:
        sprite = props[name]
        paste(sprite, cx - sprite.shape[1] // 2, cy - sprite.shape[0] // 2)
    for name, cx, feet in SCENERY:
        sprite = props[name]
        ground_shadow(cx, feet - 1, sprite.shape[1] // 2 + 2, 4)
        paste(sprite, cx - sprite.shape[1] // 2, feet - sprite.shape[0])

    Image.fromarray(img, "RGBA").save(os.path.join(out_dir, "background.png"))
    print("background        ", W, "x", H)

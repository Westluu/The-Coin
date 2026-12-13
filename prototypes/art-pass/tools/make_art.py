"""Turns the AI-generated sheets in art_src/ into low-res pixel sprites in art/.

Run from prototypes/art-pass with a Python that has pillow, numpy and scipy:
    python tools/make_art.py

Every sprite goes through the same steps, so they all sit on one pixel grid
and one palette:
  1. cut out of its sheet (each sprite is one blob of opaque pixels)
  2. snapped to the shared palette
  3. shrunk to its size in texels, taking the most common colour in each block
     (this keeps flat colours and outlines crisp instead of blurring them)
  4. given a clean 1-texel dark outline

One texel is 2.5 world units (the game draws sprites at 2.5x into a 640x360
view), so a sprite N texels wide is N * 2.5 world units wide.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "art_src")
OUT = os.path.join(HERE, "..", "art")
PALETTE_SIZE = 64
OUTLINE = (43, 24, 28)      # Dark plum-brown, added to the palette.
MAGENTA_KEY = True

# name: (sheet, (row, col), (rows, cols), size, extras)
#   size: ("w", texels) or ("h", texels) or ("like", other_name) to reuse
#   another sprite's scale (so poses of one character stay the same size).
#   extras: True keeps the small loose bits in the cell (shards, drops).
SPRITES = {
    # Junk. Small.
    "junk_can":        ("junk", (0, 0), (3, 4), ("w", 26), False),
    "junk_can_flat":   ("junk", (0, 1), (3, 4), ("w", 30), False),
    "junk_paint":      ("junk", (0, 2), (3, 4), ("w", 28), False),
    "junk_bucket":     ("junk", (0, 3), (3, 4), ("w", 30), False),
    # Medium.
    "junk_toaster":    ("junk", (1, 0), (3, 4), ("w", 44), False),
    "junk_kettle":     ("junk", (1, 1), (3, 4), ("w", 44), False),
    "junk_radio":      ("junk", (1, 2), (3, 4), ("w", 44), False),
    "junk_microwave":  ("junk", (1, 3), (3, 4), ("w", 50), False),
    # Big.
    "junk_washer":     ("junk", (2, 0), (3, 4), ("w", 62), False),
    "junk_tv":         ("junk", (2, 1), (3, 4), ("w", 68), False),
    "junk_drum":       ("junk", (2, 2), (3, 4), ("w", 56), False),
    "junk_barrel":     ("junk", (2, 3), (3, 4), ("w", 38), False),

    # Bots: walk a, walk b, wind-up, asleep.
    "thrower_a":       ("bots", (0, 0), (4, 4), ("h", 40), False),
    "thrower_b":       ("bots", (0, 1), (4, 4), ("like", "thrower_a"), False),
    "thrower_windup":  ("bots", (0, 2), (4, 4), ("like", "thrower_a"), False),
    "thrower_asleep":  ("bots", (0, 3), (4, 4), ("like", "thrower_a"), False),
    "biter_a":         ("bots", (1, 0), (4, 4), ("h", 44), False),
    "biter_b":         ("bots", (1, 1), (4, 4), ("like", "biter_a"), False),
    "biter_windup":    ("bots", (1, 2), (4, 4), ("like", "biter_a"), False),
    "biter_asleep":    ("bots", (1, 3), (4, 4), ("like", "biter_a"), False),
    "sponge_a":        ("bots", (2, 0), (4, 4), ("h", 42), False),
    "sponge_b":        ("bots", (2, 1), (4, 4), ("like", "sponge_a"), False),
    "sponge_windup":   ("bots", (2, 2), (4, 4), ("like", "sponge_a"), False),
    "sponge_asleep":   ("bots", (2, 3), (4, 4), ("like", "sponge_a"), False),
    "rusted_a":        ("bots", (3, 0), (4, 4), ("h", 36), False),
    "rusted_b":        ("bots", (3, 1), (4, 4), ("like", "rusted_a"), False),
    "rusted_windup":   ("bots", (3, 2), (4, 4), ("like", "rusted_a"), False),
    "rusted_asleep":   ("bots", (3, 3), (4, 4), ("like", "rusted_a"), False),

    # Bubbles and his bowl.
    "stool":           ("tank", (0, 0), (3, 3), ("w", 46), False),
    "bowl":            ("tank", (0, 1), (3, 3), ("w", 58), False),
    "bowl_broken":     ("tank", (0, 2), (3, 3), ("like", "bowl"), True),
    # Bubbles himself: two tail positions for each mood, so he can swim.
    "bubbles_smug_a":  ("bubbles", (0, 0), (2, 4), ("w", 27), False),
    "bubbles_smug_b":  ("bubbles", (0, 1), (2, 4), ("like", "bubbles_smug_a"), False),
    "bubbles_talk":    ("bubbles", (0, 2), (2, 4), ("like", "bubbles_smug_a"), False),
    "bubbles_happy":   ("bubbles", (0, 3), (2, 4), ("like", "bubbles_smug_a"), False),
    "bubbles_panic_a": ("bubbles", (1, 0), (2, 4), ("like", "bubbles_smug_a"), False),
    "bubbles_panic_b": ("bubbles", (1, 1), (2, 4), ("like", "bubbles_smug_a"), False),
    "bubbles_angry_a": ("bubbles", (1, 2), (2, 4), ("w", 36), False),
    "bubbles_angry_b": ("bubbles", (1, 3), (2, 4), ("like", "bubbles_angry_a"), False),
    "puddle":          ("tank", (2, 0), (3, 3), ("w", 96), True),
    "sign":            ("tank", (2, 1), (3, 3), ("w", 34), False),
    "rock":            ("tank", (2, 2), (3, 3), ("w", 22), False),

    # The mint machine and its press ram.
    "machine":         ("machine", (0, 0), (1, 2), ("w", 120), False),
    "ram":             ("machine", (0, 1), (1, 2), ("w", 26), False),

    # The hand, and the robot vacuum.
    "hand_open":       ("hands", (0, 0), (2, 2), ("w", 40), False),
    "hand_fist":       ("hands", (0, 1), (2, 2), ("like", "hand_open"), False),
    "mallet_up":       ("mallet", (0, 0), (2, 2), ("h", 58), False),
    "mallet_down":     ("mallet", (1, 1), (2, 2), ("like", "mallet_up"), False),
    "vacuum":          ("hands", (1, 1), (2, 2), ("w", 34), False),


    # The boss, The Compactor, and what comes with it.
    "boss_idle":       ("boss", (0, 0), (2, 3), ("w", 112), False),
    "boss_windup":     ("boss", (0, 1), (2, 3), ("like", "boss_idle"), False),
    "boss_slam":       ("boss", (0, 2), (2, 3), ("like", "boss_idle"), False),
    "boss_open":       ("boss", (1, 0), (2, 3), ("like", "boss_idle"), False),
    "boss_charge":     ("boss", (1, 1), (2, 3), ("like", "boss_idle"), False),
    "boss_dead":       ("boss", (1, 2), (2, 3), ("like", "boss_idle"), True),
    "weight":          ("boss_props", (0, 0), (2, 2), ("w", 64), False),
    "aquarium":        ("boss_props", (0, 1), (2, 2), ("w", 78), False),
    "crown":           ("boss_props", (1, 0), (2, 2), ("w", 11), False),
    "siren":           ("boss_props", (1, 1), (2, 2), ("w", 22), False),

    # Scenery. These are baked into the background, not saved on their own.
    "prop_tyres":      ("props", (0, 0), (4, 4), ("w", 30), False),
    "prop_crate":      ("props", (0, 1), (4, 4), ("w", 40), False),
    "prop_barrow":     ("props", (0, 2), (4, 4), ("w", 46), False),
    "prop_bin":        ("props", (0, 3), (4, 4), ("w", 28), False),
    "prop_bike":       ("props", (1, 0), (4, 4), ("w", 54), False),
    "prop_pot":        ("props", (1, 1), (4, 4), ("w", 22), False),
    "prop_cone":       ("props", (1, 2), (4, 4), ("w", 22), False),
    "prop_planks":     ("props", (1, 3), (4, 4), ("w", 42), False),
    "prop_bench":      ("props", (2, 0), (4, 4), ("w", 58), False),
    "prop_sacks":      ("props", (2, 1), (4, 4), ("w", 40), False),
    "prop_barrel":     ("props", (2, 2), (4, 4), ("w", 30), False),
    "prop_stove":      ("props", (2, 3), (4, 4), ("w", 34), False),
    "prop_anvil":      ("props", (3, 0), (4, 4), ("w", 36), False),
    "prop_ladder":     ("props", (3, 1), (4, 4), ("w", 32), False),
    "prop_mat":        ("props", (3, 2), (4, 4), ("w", 40), False),
    "prop_tray":       ("props", (3, 3), (4, 4), ("w", 84), False),
}


def load(name):
    return np.array(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA"))


def cut(sheet, cell, grid, extras):
    """The sprite in one cell of a sheet: its biggest blob, plus the loose
    bits around it if extras is set."""
    alpha = sheet[..., 3] > 40
    labels, count = ndi.label(alpha)
    h, w = alpha.shape
    rows, cols = grid
    best, best_size = 0, 0
    members = []
    for i, box in enumerate(ndi.find_objects(labels), start=1):
        cy = (box[0].start + box[0].stop) / 2 / h * rows
        cx = (box[1].start + box[1].stop) / 2 / w * cols
        if (int(cy), int(cx)) != cell:
            continue
        size = int((labels[box] == i).sum())
        members.append((i, size))
        if size > best_size:
            best, best_size = i, size
    keep = np.zeros_like(alpha)
    for i, size in members:
        if i == best or (extras and size > 300):
            keep |= labels == i
    ys, xs = np.where(keep)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    out = sheet[y0:y1, x0:x1].copy()
    out[..., 3] = np.where(keep[y0:y1, x0:x1], out[..., 3], 0)
    return out


def build_palette(images):
    """One palette for everything, from a sample of every source pixel."""
    samples = []
    for rgba, weight in images:
        opaque = rgba[rgba[..., 3] > 200][:, :3]
        step = max(1, len(opaque) // int(60000 * weight))
        samples.append(opaque[::step])
    pixels = np.concatenate(samples)
    side = int(np.ceil(np.sqrt(len(pixels))))
    pad = np.zeros((side * side - len(pixels), 3), np.uint8) + pixels[0]
    mosaic = Image.fromarray(np.concatenate([pixels, pad]).reshape(side, side, 3), "RGB")
    quant = mosaic.quantize(colors=PALETTE_SIZE - 1, method=Image.Quantize.MEDIANCUT, kmeans=4, dither=Image.Dither.NONE)
    pal = np.array(quant.getpalette()[: (PALETTE_SIZE - 1) * 3], np.uint8).reshape(-1, 3)
    return np.concatenate([pal, np.array([OUTLINE], np.uint8)])


def snap(rgb, palette):
    """Index of the nearest palette colour for each pixel (in a rough
    perceptual space: weighted RGB)."""
    flat = rgb.reshape(-1, 3).astype(np.int32)
    weights = np.array([3, 4, 2])
    out = np.empty(len(flat), np.int32)
    pal = palette.astype(np.int32)
    for start in range(0, len(flat), 200000):
        chunk = flat[start:start + 200000]
        d = ((chunk[:, None, :] - pal[None, :, :]) ** 2 * weights).sum(-1)
        out[start:start + 200000] = d.argmin(1)
    return out.reshape(rgb.shape[:2])


def shrink(rgba, tw, th, palette):
    """Shrinks to tw x th texels: each texel takes the most common palette
    colour of the block of source pixels it covers."""
    idx = snap(rgba[..., :3], palette)
    alpha = rgba[..., 3] > 110
    h, w = alpha.shape
    out = np.zeros((th, tw, 4), np.uint8)
    ys = np.linspace(0, h, th + 1).astype(int)
    xs = np.linspace(0, w, tw + 1).astype(int)
    for ty in range(th):
        for tx in range(tw):
            a = alpha[ys[ty]:ys[ty + 1], xs[tx]:xs[tx + 1]]
            if a.size == 0 or a.mean() < 0.5:
                continue
            block = idx[ys[ty]:ys[ty + 1], xs[tx]:xs[tx + 1]][a]
            out[ty, tx, :3] = palette[np.bincount(block, minlength=len(palette)).argmax()]
            out[ty, tx, 3] = 255
    return out


def outline(sprite):
    """A clean 1-texel dark outline: any empty texel touching a texel that
    isn't already dark becomes outline. The sprite grows by 1 texel a side."""
    padded = np.pad(sprite, ((1, 1), (1, 1), (0, 0)))
    solid = padded[..., 3] > 0
    lum = padded[..., :3].astype(int).sum(-1)
    light = solid & (lum > 260)
    near_light = np.zeros_like(solid)
    near_light[1:, :] |= light[:-1, :]
    near_light[:-1, :] |= light[1:, :]
    near_light[:, 1:] |= light[:, :-1]
    near_light[:, :-1] |= light[:, 1:]
    edge = ~solid & near_light
    padded[edge, :3] = OUTLINE
    padded[edge, 3] = 255
    return padded


def despeckle(sprite):
    """Removes lone pixels: one that matches none of its four neighbours,
    when at least three of them agree, takes their colour. For sprites whose
    source had soft shading, which shrinks into speckle. Dark pixels stay."""
    out = sprite.copy()
    h, w = sprite.shape[:2]
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if sprite[y, x, 3] == 0:
                continue
            here = tuple(sprite[y, x, :3])
            if sum(int(c) for c in here) < 260:
                continue     # Dark pixels are pupils and outline: keep them.
            around = [tuple(sprite[y + dy, x + dx, :3]) for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)) if sprite[y + dy, x + dx, 3] > 0]
            if len(around) == 4 and here not in around:
                best = max(set(around), key=around.count)
                if around.count(best) >= 3:
                    out[y, x, :3] = best
    return out


def trim(sprite):
    ys, xs = np.where(sprite[..., 3] > 0)
    return sprite[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def main():
    os.makedirs(OUT, exist_ok=True)
    sheets = {name: load(name) for name in ["junk", "bots", "tank", "machine", "hands", "props", "bubbles", "mallet"]}
    grounds = {name: load(name) for name in ["ground_yard", "ground_mint", "fence", "fence_2", "wall", "wall_2"]}
    for g in grounds.values():
        # Magenta is a key colour, not part of the art.
        rgb = g[..., :3].astype(int)
        key = (rgb[..., 0] > 180) & (rgb[..., 2] > 180) & (rgb[..., 1] < 110)
        g[key, 3] = 0
    palette = build_palette([(s, 1.0) for s in sheets.values()] + [(g, 0.6) for g in grounds.values()])
    # Sheets added later use the palette as it is, so the older sprites keep
    # their exact colours.
    for name in ["boss", "boss_props"]:
        sheets[name] = load(name)
    # The palette as a picture, for anyone drawing more art by hand.
    Image.fromarray(palette.reshape(8, -1, 3), "RGB").resize((palette.shape[0] // 8 * 16, 128), Image.NEAREST).save(os.path.join(HERE, "palette.png"))

    cuts = {name: cut(sheets[spec[0]], spec[1], spec[2], spec[4]) for name, spec in SPRITES.items()}
    scale = {}
    for name, spec in SPRITES.items():
        kind, value = spec[3]
        if kind == "w":
            scale[name] = value / cuts[name].shape[1]
        elif kind == "h":
            scale[name] = value / cuts[name].shape[0]
    for name, spec in SPRITES.items():
        if spec[3][0] == "like":
            scale[name] = scale[spec[3][1]]

    manifest = {}
    props = {}
    for name, src in cuts.items():
        tw = max(1, round(src.shape[1] * scale[name]))
        th = max(1, round(src.shape[0] * scale[name]))
        small = shrink(src, tw, th, palette)
        if name.startswith("bubbles_"):
            small = despeckle(small)
        sprite = trim(outline(small))
        if name.startswith("prop_"):
            props[name] = sprite
            continue
        Image.fromarray(sprite, "RGBA").save(os.path.join(OUT, name + ".png"))
        manifest[name] = [sprite.shape[1], sprite.shape[0]]
        print(f"{name:18s} {sprite.shape[1]:4d} x {sprite.shape[0]:<4d}")
    # The bowl with the water drained: the same sprite with its water turned
    # to pale glass. The game shows this above the water line.
    bowl = np.array(Image.open(os.path.join(OUT, "bowl.png")).convert("RGBA"))
    rgb = bowl[..., :3].astype(int)
    water = (rgb[..., 1] > rgb[..., 0] + 40) & (rgb[..., 2] > rgb[..., 0] + 40) & (bowl[..., 3] > 0)
    glass = (rgb * 0.22 + np.array([222, 236, 228]) * 0.78).astype(np.uint8)
    bowl[water, :3] = palette[snap(glass, palette)][water]
    Image.fromarray(bowl, "RGBA").save(os.path.join(OUT, "bowl_empty.png"))

    import make_background
    make_background.build(grounds, props, palette, shrink, OUT)
    import make_small
    make_small.build(palette, OUT)
    contact_sheet(manifest)


def contact_sheet(manifest):
    """All sprites on one sheet at 4x, to check them by eye."""
    names = sorted(manifest)
    cell_w, cell_h = 130, 130
    cols = 8
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell_w, rows * cell_h), (150, 96, 70, 255))
    for i, name in enumerate(names):
        im = Image.open(os.path.join(OUT, name + ".png"))
        x = (i % cols) * cell_w + (cell_w - im.width) // 2
        y = (i // cols) * cell_h + (cell_h - im.height) // 2
        sheet.alpha_composite(im, (x, y))
    sheet = sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST)
    sheet.convert("RGB").save(os.path.join(HERE, "_contact.png"))


if __name__ == "__main__":
    sys.path.insert(0, HERE)
    main()

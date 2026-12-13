"""Enlarge one sprite with a labelled 10-texel grid, to read off coordinates:
python tools/grid.py out.png zoom name"""
import os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
out, zoom, name = sys.argv[1], int(sys.argv[2]), sys.argv[3]
im = Image.open(os.path.join(HERE, "..", "art", name + ".png")).convert("RGBA")
bg = Image.new("RGBA", im.size, (176, 104, 72, 255)); bg.alpha_composite(im)
big = bg.resize((im.width * zoom, im.height * zoom), Image.NEAREST).convert("RGB")
canvas = Image.new("RGB", (big.width + 30, big.height + 14), (20, 20, 20)); canvas.paste(big, (30, 14))
d = ImageDraw.Draw(canvas)
for x in range(0, im.width, 10):
    d.line([(30 + x * zoom, 14), (30 + x * zoom, canvas.height)], fill=(0, 255, 0) if x % 50 == 0 else (0, 120, 0))
    d.text((30 + x * zoom + 2, 1), str(x), fill=(255, 255, 255))
for y in range(0, im.height, 10):
    d.line([(30, 14 + y * zoom), (canvas.width, 14 + y * zoom)], fill=(0, 255, 0) if y % 50 == 0 else (0, 120, 0))
    d.text((2, 14 + y * zoom + 1), str(y), fill=(255, 255, 255))
canvas.save(out)

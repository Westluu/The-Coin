"""Preview a set of sprites enlarged: python tools/preview.py out.png 6 name1 name2 ..."""
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
out, zoom, names = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
ims = [Image.open(os.path.join(HERE, "..", "art", n + ".png")).convert("RGBA") for n in names]
w = sum(i.width for i in ims) + 6 * (len(ims) + 1)
h = max(i.height for i in ims) + 12
sheet = Image.new("RGBA", (w, h), (176, 104, 72, 255))
x = 6
for i in ims:
    sheet.alpha_composite(i, (x, h - 6 - i.height))
    x += i.width + 6
sheet.resize((w * zoom, h * zoom), Image.NEAREST).convert("RGB").save(out)

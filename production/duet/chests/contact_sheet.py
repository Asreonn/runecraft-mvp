"""Contact sheet: closed (top) and open (bottom) renders of the chests given (default: all)."""
import os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
ALL = [f"chest_{f}_{t}" for f in ("rune", "tower", "artifact") for t in "slm"] + ["chest_gambler"]
ids = [i for i in (sys.argv[2:] or ALL) if os.path.exists(os.path.join(HERE, i, f"{i}_open.png"))]
out = os.path.join(HERE, sys.argv[1] if len(sys.argv) > 1 else "contact_sheet.png")
S = 400
cols = min(len(ids), 5)
rows = (len(ids) + cols - 1) // cols
sheet = Image.new("RGB", (cols * S, rows * (2 * S + 28)), (232, 232, 232))
d = ImageDraw.Draw(sheet)
for k, i in enumerate(ids):
    c, r = k % cols, k // cols
    y = r * (2 * S + 28)
    for j, st in enumerate(("closed", "open")):
        im = Image.open(os.path.join(HERE, i, f"{i}_{st}.png")).resize((S, S))
        sheet.paste(im, (c * S, y + 28 + j * S))
    d.text((c * S + 10, y + 8), i, fill=(40, 40, 40))
sheet.save(out)
print(out)

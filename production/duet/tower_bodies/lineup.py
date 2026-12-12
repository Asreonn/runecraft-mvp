"""Contact sheet of every body at G3 (7 x 4), from <id>/<id>_g3.png."""
import importlib, os, sys
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import ORDER, load

COLS, CELL, LAB = 7, 360, 34
rows = (len(ORDER) + COLS - 1) // COLS
sheet = Image.new("RGB", (COLS * CELL, rows * (CELL + LAB)), (232, 232, 232))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
except OSError:
    font = ImageFont.load_default()
for k, tid in enumerate(ORDER):
    r, c = divmod(k, COLS)
    x, y = c * CELL, r * (CELL + LAB)
    p = os.path.join(tid, f"{tid}_g3.png")
    if os.path.exists(p):
        im = Image.open(p).convert("RGB").resize((CELL, CELL), Image.LANCZOS)
        sheet.paste(im, (x, y + LAB))
    name = load(tid).NAME.split(" / ")[0]
    d.text((x + 10, y + 8), f"{k + 1}. {name}", fill=(50, 50, 60), font=font)
sheet.save("lineup_g3.png")
print("saved lineup_g3.png", sheet.size)

"""Contact sheets per section. Usage: python3 sheet.py castle|camp|world|stalls [out.png]"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
SECTIONS = {
 "castle": [("castle5", "7x7 m"), ("castle5_temple", "5x4 m"), ("castle5_mine", "5x4 m"),
            ("castle5_booth_smith", "3x3 m"), ("castle5_booth_runesmith", "3x3 m"),
            ("castle5_booth_packer", "3x3 m"), ("castle5_booth_keeper", "3x3 m"),
            ("castle5_house_a", "4x4 m"), ("castle5_house_b", "3x4 m"),
            ("castle5_path", "1x1 m"), ("castle5_lamp", "1x1 m")],
 "camp": [("camp_gate", "6x3 m"), ("camp_gate_b", "6x3 m"), ("camp_gate_c", "6x4 m"),
          ("camp_wall", "4x1.5 m"), ("camp_tower", "4x4 m"), ("camp_tower_b", "4x4 m"),
          ("camp_tower_c", "4x4 m"), ("camp_tent_big", "5x4 m"), ("camp_tent_small", "3x3 m"),
          ("camp_tent_round", "4x4 m"), ("camp_command_tent", "6x6 m"), ("camp_fire", "3x3 m"),
          ("camp_barricade", "4x2 m"), ("camp_barricade_b", "4x2 m"), ("camp_banner", "2x2 m"),
          ("camp_rack", "3x2 m"), ("camp_supplies", "3x3 m"), ("camp_cage", "3x3 m"),
          ("camp_drum", "3x3 m"), ("camp_siege", "4x5 m"), ("camp_totem", "2x2 m")],
 "world": [("altar2", "5x5 m"), ("cave2", "6x5 m"), ("caravan3", "5x4 m"), ("tribe3", "7x7 m"),
           ("runestone2", "3x3 m"), ("seraph_standard", "2x2 m")],
 "stalls": [("stall_castle", "3x3 m"), ("stall_rune_trader", "3x3 m"),
            ("stall_tower_architect", "3x3 m"), ("stall_relic_dealer", "3x3 m"),
            ("stall_gambler", "3x3 m"), ("stall_money_changer", "3x3 m"),
            ("stall_priest", "3x3 m"), ("stall_blacksmith", "3x3 m")],
 "tribe": [("tribe_hut", "3x3 m"), ("tribe_hut_small", "2x2 m"), ("tribe_hut_chief", "4x4 m"),
           ("tribe_fire", "3x3 m"), ("tribe_totem", "2x2 m"), ("tribe_rack", "2x1 m"),
           ("tribe_storage", "2x2 m"), ("tribe_garden", "2x2 m"), ("tribe_fence", "1x1 m"),
           ("tribe_fence_corner", "1x1 m"), ("tribe_fence_end", "1x1 m"), ("tribe_fence_gate", "3x1 m"),
           ("tribe_kit_demo", "birlesik ornek 10x8 m"), ("tribe3", "hazir koy 7x7 m")],
 "walls": [("wall_straight", "1x1 m"), ("wall_straight_3", "3x1 m"), ("wall_end", "1x1 m"),
           ("wall_corner", "1x1 m"), ("wall_t", "1x1 m"), ("wall_cross", "1x1 m"),
           ("wall_tower_small", "1x1 m"), ("wall_tower", "3x3 m"), ("wall_gate", "5x1 m"),
           ("wall_gate_open", "5x1 m"), ("wall_kit_demo", "birlesik ornek 12x8 m")],
}
sec = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, f"sheet_{sec}.png")
items = [(m, s) for m, s in SECTIONS[sec] if os.path.exists(os.path.join(HERE, m, m + ".png"))]
T, PAD, LAB, COLS = 400, 14, 52, 6 if len(items) > 8 else 4
try:
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 19); small = ImageFont.truetype("DejaVuSans.ttf", 16)
except OSError:
    font = small = ImageFont.load_default()
cols = min(COLS, len(items)); rows = (len(items) + cols - 1) // cols
W = cols * (T + PAD) + PAD; H = rows * (T + LAB + PAD) + PAD
sheet = Image.new("RGB", (W, H), (232, 232, 232)); d = ImageDraw.Draw(sheet)
for i, (mid, size) in enumerate(items):
    im = Image.open(os.path.join(HERE, mid, mid + ".png")).resize((T, T), Image.LANCZOS)
    x = PAD + (i % cols) * (T + PAD); y = PAD + (i // cols) * (T + LAB + PAD)
    sheet.paste(im, (x, y))
    d.text((x + T / 2, y + T + 6), mid, fill=(60, 60, 70), font=font, anchor="mt")
    d.text((x + T / 2, y + T + 30), size, fill=(110, 110, 120), font=small, anchor="mt")
sheet.save(out); print(out, len(items))

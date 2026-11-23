"""One-shot data fixes from VFX critic round 4 (work/vfx_critic/r4/CRITIQUE.md, MiMo v2.6, 22 Nov 2026): saturated
ice / electric / impact palettes (white only for highlights), no soft grey / brown washes under areas, deep-toned
projectile heads, element-tinted deaths, bolder beams."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; EF = d["families"]["element_flip"]
E["ice"]["palette"].update({"hot": "#E6FAFF", "core": "#8CE6FF", "mid": "#45B4F0", "body": "#2A9BE0"})
E["electric"]["palette"].update({"hot": "#F4ECFF", "core": "#C8A8FF", "mid": "#9A6BFF", "body": "#6A3CF0"})
E["impact"]["palette"].update({"hot": "#FFD6F0", "core": "#FF4FB8", "mid": "#D03AA0", "body": "#B01E78"})
E["light"]["palette"].update({"hot": "#FFF3C0"})
def strip_soft(el, *shapes):
    E[el]["area"] = [L for L in E[el]["area"] if not (L.get("layer") in ("soft", "soft_decal") and L.get("shape") in shapes)]
strip_soft("ice", "mist"); strip_soft("fire", "scorch", "smoke"); strip_soft("physical", "dust", "dustring")
strip_soft("lava", "scorch", "smoke"); strip_soft("impact", "dust", "scorch")
# projectile heads: deep tone (saturated element colour, white only in the hot band)
for el, row in EF.items():
    if isinstance(row, dict) and row.get("head"):
        for L in row["head"]:
            L["tone"] = "deep"
# deaths: element-coloured accents instead of white stars
for k in ("poof",):
    d["deaths"][k] = [L for L in d["deaths"][k] if not (L.get("layer") == "flip" and L.get("tex") == "hit_star")]
for k, lst in d["deaths"].items():
    for L in lst:
        if L.get("layer") == "flip" and L.get("blend") != "mix" and "tone" not in L:
            L["tone"] = "deep"
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-4 fixes applied")

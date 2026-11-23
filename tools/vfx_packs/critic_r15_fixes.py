"""Data fixes from VFX critic round 15 (MiMo, 22 Nov 2026): toon ink rims on liquids / dust, melt as a rising splash,
bright meteor chunks, bolder light star."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; EF = d["families"]["element_flip"]
INK = {"splash", "splash_up", "splash_ring", "drops", "smoke", "dust", "dust_dir", "shrapnel", "flames", "fire_burst", "fire_swirl"}
def walk(x):
    if isinstance(x, dict):
        if x.get("layer") == "flip" and x.get("tex") in INK and x.get("blend") == "mix":
            x["ink"] = 0.035
        for v in x.values(): walk(v)
    elif isinstance(x, list):
        for v in x: walk(v)
walk(d)
d["deaths"]["melt"] = [L for L in d["deaths"]["melt"] if not (L.get("layer") == "flip" and L.get("tex") == "splash" and not L.get("stamp"))] + [
    {"layer": "flip", "tex": "splash_up", "size": 0.55, "life": 0.45, "hdr": 1.0, "blend": "mix", "alpha": 1.0, "tone": "deep", "world": True, "ink": 0.035},
    {"layer": "flip", "tex": "drops", "size": 0.22, "life": 0.45, "hdr": 1.0, "blend": "mix", "alpha": 1.0, "tone": "deep", "world": True, "n": 4, "scatter": 1.2, "ink": 0.035}]
for L in d["deaths"]["melt"]:
    if L.get("stamp"): L["tex"] = "drops"
for el in ("impact", "physical", "lava"):
    for L in E[el]["area"]:
        if L.get("layer") == "mesh" and L.get("mesh") == "rocks":
            L["rock_dark"] = "mid" if el == "impact" else "body"
for L in EF["light"]["area"]:
    if L.get("tex") == "hit_star": L["size"] = 0.6; L["hdr"] = 1.7
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-15 fixes applied")

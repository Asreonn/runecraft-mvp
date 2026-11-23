"""Data fixes from VFX critic round 13 (MiMo, 22 Nov 2026; scores 9/9/8/8): shred cue as stone-beige shrapnel (the
default tone read yellow), electric area with three larger bolt blades, calmer element-coloured poof. Code side
(scripts/vfx.gd): shards ~3x the r11 size, contagion packets wider with a visible dark edge."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); EF = d["families"]["element_flip"]
d["statuses"]["shred"]["cue"].update({"tone": "smoke", "tex": "shrapnel", "blend": "mix", "alpha": 1.0})
for L in EF["electric"]["area"]:
    if L.get("tex") == "bolt": L["size"] = 0.95; L["n"] = 3; L["scatter"] = 0.55
for L in d["deaths"]["poof"]:
    if L.get("layer") == "soft" and L.get("shape") == "dust": L["n"] = 2; L["alpha"] = 0.65
    if L.get("layer") == "mesh" and L.get("mesh") == "rocks": L["n"] = 2
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-13 fixes applied")

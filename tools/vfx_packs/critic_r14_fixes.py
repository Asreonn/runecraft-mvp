"""Data fixes from VFX critic round 14 (MiMo, 22 Nov 2026) + Claude's own check of the round-14 sheets."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; EF = d["families"]["element_flip"]
# physical: the large crack decal read as brown tentacles on the golem slam -> small and thin
for L in E["physical"]["area"]:
    if L.get("layer") == "decal" and L.get("shape") == "cracks":
        L["size"] = min(float(L.get("size", 1.0)), 0.5)
# bright meteor-shower / impact chunks instead of near-black ones
for el in ("impact", "physical", "lava"):
    for L in E[el]["area"]:
        if L.get("layer") == "mesh" and L.get("mesh") == "rocks":
            L["rock_dark"] = "body"
# status cues sit just above the head, on the enemy, not floating away
for st in d["statuses"].values():
    c = st.get("cue")
    if isinstance(c, dict):
        c["up"] = 0.9
# melt / blood deaths open with a splash, not a star
for k in ("melt", "blood"):
    for L in d["deaths"].get(k, []):
        if L.get("stamp"):
            L["tex"] = "splash"; L["blend"] = "mix"; L["alpha"] = 1.0
# shatter / spark: every additive accent in the element tone (no white cores)
for k in ("shatter", "spark"):
    for L in d["deaths"].get(k, []):
        if L.get("layer") == "flip" and L.get("blend") != "mix":
            L["tone"] = "deep"
# light area: a bolder gold impact star at the centre
for L in EF["light"]["area"]:
    if L.get("tex") == "hit_star":
        L["size"] = 0.45
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-14 fixes applied")

"""Data fixes from VFX critic round 8 (MiMo v2.6, fresh context; work/vfx_critic/r8/CRITIQUE.md, 22 Nov 2026)."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; F = d["families"]; EF = F["element_flip"]
# "grey radiating strands" on impact / physical = the dark crack decals: draw them in the element's own colour
for el in ("impact", "physical"):
    for L in E[el]["area"]:
        if L.get("layer") == "decal" and L.get("shape") == "cracks":
            L["color"] = "body"; L["hdr"] = 0.9
# arcane: a dominant rune ring plus a smaller inner circle, saturated
EF["arcane"]["area"] = [L for L in EF["arcane"]["area"] if L.get("tex") != "magic_circle"] + [
    {"layer": "flip", "tex": "magic_circle", "size": 0.5, "life": 0.6, "hdr": 1.3, "ground": True, "spin": -2.2, "grow": 0.25, "tone": "deep"}]
for L in EF["arcane"]["area"]:
    if L.get("tex") == "rune_ring": L["hdr"] = 1.5
# bursts: a first-frame element-coloured star flash so the hit registers before the main shapes take over
F["burst"] = [L for L in F["burst"] if L.get("layer") != "flash"] + [
    {"layer": "flash", "shape": "star", "size": 1.5, "life": 0.1, "color": "mid", "hdr": 1.7}]
# bleed: crimson, not pink
c = d["statuses"].get("bleed", {}).get("cue")
if isinstance(c, dict): c["tone"] = "deep"
# muzzle flashes: element colour instead of white
for el, e in E.items():
    for L in e.get("muzzle", []):
        if L.get("layer") == "flash" and L.get("color") == "hot":
            L["color"] = "core"
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-8 fixes applied")

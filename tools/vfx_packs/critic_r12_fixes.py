"""Data fixes from VFX critic round 12 (MiMo, 22 Nov 2026): fire area/burst as opaque two-tone flame tongues, ice area
frost deepened (no pale wash), liquids (poison / water / blood) two-tone (light outer mass + darker inner core),
electric area blades, physical area darker opaque cracks, opaque hard-edged projectile heads, deeper meteor telegraph
disc, bigger melt / charge, poof with less white, slow / shred cues re-toned. Code side (scripts/vfx.gd): wider
contagion arc with dark edge, 2x shards, telegraph body disc; showcase field position fixed (fields were off-screen)."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; EF = d["families"]["element_flip"]


def opaque(layers):
    for L in layers:
        if L.get("layer") == "flip" and L.get("blend") != "mix":
            L["blend"] = "mix"; L["alpha"] = 1.0; L["tone"] = "deep"


# 1 + 6 fire area / burst: opaque dark-orange tongues + small additive yellow tips, element star stamp on the burst
opaque(EF["fire"]["area"]); opaque(EF["fire"]["burst"])
tip = {"layer": "flip", "tex": "flames", "size": 0.22, "life": 0.45, "hdr": 1.3, "lift": 0.5, "n": 2, "scatter": 0.6, "r12": 1}
EF["fire"]["area"] = [L for L in EF["fire"]["area"] if not L.get("r12")] + [tip]
EF["fire"]["burst"] = [L for L in EF["fire"]["burst"] if not L.get("r12")] + [
    dict(tip, world=True, size=0.3),
    {"layer": "flip", "tex": "hit_star", "size": 0.6, "life": 0.15, "hdr": 1.2, "blend": "mix", "alpha": 1.0,
     "tone": "deep", "world": True, "r12": 1}]
for L in E["fire"]["area"]:
    if L.get("layer") == "burst" and L.get("color") == "core": L["n"] = 5

# 2 ice area: frost decals deep blue and opaque (they were the pale wash), snow sparks no longer white
for L in E["ice"]["area"]:
    if L.get("layer") == "decal" and L.get("shape") == "frost":
        L["color"] = "body" if L.get("size", 1) >= 0.9 else "dark"; L["alpha"] = 0.8; L["size"] = min(L["size"], 0.8)
    if L.get("layer") == "burst" and L.get("shape") == "snow": L["color"] = "core"

# 3 physical area: dark opaque crack decal (reads on the path)
for L in E["physical"]["area"]:
    if L.get("layer") == "decal" and L.get("shape") == "cracks": L["color"] = "dark"; L["alpha"] = 0.9

# 4 liquids: two-tone mass — the splash keeps the light outer tone, a smaller deep-tone splash forms the inner core
for el in ("poison", "water", "blood"):
    row = [L for L in EF[el]["area"] if not L.get("r12")]
    for L in row:
        if L.get("tex") in ("splash", "splash_up") and not L.get("drops"): L["tone"] = ""
    row.append({"layer": "flip", "tex": "splash", "size": 0.2, "life": 0.42, "hdr": 1.0, "blend": "mix", "alpha": 1.0,
                "tone": "deep", "n": 2, "scatter": 0.4, "r12": 1})
    EF[el]["area"] = row

# 5 electric area: wider blades (bolt cards bigger, two of them), sparks in the core colour
for L in EF["electric"]["area"]:
    if L.get("tex") == "bolt": L["size"] = 0.7; L["n"] = 2; L["scatter"] = 0.5
for L in E["electric"]["area"]:
    if L.get("layer") == "arcs": L["n"] = 3

# 7 projectile heads: hard-edged opaque toon cards, no bloom
for el in ("fire", "water", "blood", "arcane"):
    for L in EF[el].get("head", []):
        L["blend"] = "mix"; L["alpha"] = 1.0
    if "head" in E[el]: E[el]["head"]["hdr"] = min(float(E[el]["head"].get("hdr", 1.6)), 1.3)

# 11 meteor strike telegraph: opaque deep-magenta disc + thin additive leading ring
E["impact"]["telegraph"].update({"body": "body", "alpha": 0.85, "color": "core", "hdr": 1.0})

# 12 deaths / statuses
for L in d["deaths"]["melt"]:
    if L.get("layer") == "flip" and L.get("tex") in ("splash", "splash_ring"):
        L["size"] = round(L["size"] * 1.5, 2); L["alpha"] = 1.0; L["tone"] = "deep"
for L in d["deaths"]["poof"]:
    if L.get("layer") == "burst" and L.get("shape") == "glow": L["n"] = 2; L["color"] = "mid"
d["statuses"]["charge"]["cue"]["size"] = 2.1
d["statuses"]["slow"]["cue"].update({"blend": "mix", "alpha": 1.0, "tone": "deep"})
d["statuses"]["shred"]["cue"].update({"tone": "", "blend": "mix", "alpha": 1.0, "tex": "shrapnel"})

open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-12 fixes applied")

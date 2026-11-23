"""Data fixes from VFX critic round 11 (MiMo, 22 Nov 2026): saturated two-tone ice / electric / impact / light /
physical / poison palettes (white only as a thin hint), opaque (mix) element cards where additive layers washed out to
white, bigger chunkier lava tongues, element-tinted poof deaths with a larger opening star, larger opaque status
cues, a fire trail with real flame licks. Beam / chain widths live in scripts/vfx.gd (beam_width, bolt w)."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; F = d["families"]; EF = F["element_flip"]

PAL = {
    "ice": {"hot": "#B8F0FF", "core": "#62D4FF", "mid": "#2E9FEA", "body": "#1E7FD0", "dark": "#1D4A7A"},
    "electric": {"hot": "#DCC6FF", "core": "#A77BFF", "mid": "#8148FF", "body": "#5B25E6", "dark": "#2A1260"},
    "poison": {"core": "#A6E848", "mid": "#3F9A2A", "body": "#4FAE22", "dark": "#1F4A14"},
    "impact": {"hot": "#FFA8DE", "core": "#FF3AAE", "mid": "#C81E8C", "body": "#9E0F6A", "dark": "#5A0F48"},
    "light": {"hot": "#FFF4C8", "core": "#FFE27A", "mid": "#FFC83C", "body": "#E8A010"},
    "physical": {"mid": "#8A6A44", "body": "#94683A", "dark": "#3E2A1A"},
}
for el, p in PAL.items():
    E[el]["palette"].update(p)


def opaque(layers, keep_tex=()):
    """Flip cards drawn additively wash out on grass; draw them as opaque toon cards (deep tone, mix blend)."""
    for L in layers:
        if L.get("layer") == "flip" and L.get("tex") not in keep_tex and L.get("blend") != "mix":
            L["blend"] = "mix"; L["alpha"] = 1.0; L["tone"] = "deep"


# 1-2 ice / electric: cores were white-dominant; opaque two-tone cards + a violet star stamp on electric bursts
for el in ("ice", "electric"):
    for kind in ("hit", "area", "burst"):
        opaque(EF[el][kind])
EF["electric"]["burst"] = [L for L in EF["electric"]["burst"] if not L.get("r11")] + [
    {"layer": "flip", "tex": "hit_star", "size": 0.7, "life": 0.16, "hdr": 1.2, "blend": "mix", "alpha": 1.0,
     "tone": "deep", "world": True, "r11": 1}]
opaque(d["deaths"]["shatter"])

# 4 poison: lobed splash already; more droplets + a green star opening on bursts
for kind in ("area", "burst"):
    for L in EF["poison"][kind]:
        if L.get("drops"): L["n"] = 5
EF["poison"]["burst"] = [L for L in EF["poison"]["burst"] if not L.get("r11")] + [
    {"layer": "flip", "tex": "hit_star", "size": 0.55, "life": 0.15, "hdr": 1.2, "blend": "mix", "alpha": 1.0,
     "tone": "deep", "world": True, "r11": 1}]

# 5 impact area: crisp opaque star + stronger spray
opaque(EF["impact"]["area"])
opaque(EF["impact"]["burst"])

# 6 lava area: chunky two-tone tongues (opaque dark-red base + small hot tips), near-100% opacity
EF["lava"]["area"] = [L for L in EF["lava"]["area"] if L.get("tex") != "flames"] + [
    {"layer": "flip", "tex": "flames", "size": 0.46, "life": 0.65, "hdr": 1.1, "blend": "mix", "alpha": 1.0,
     "tone": "deep", "lift": 0.3, "n": 4, "scatter": 0.8},
    {"layer": "flip", "tex": "flames", "size": 0.26, "life": 0.5, "hdr": 1.3, "lift": 0.45, "n": 2, "scatter": 0.6}]
for L in EF["lava"]["area"]:
    if L.get("layer") == "mesh" and L.get("mesh") == "rocks": L["n"] = 4; L["size"] = 0.16

# 7 physical area: darker umber body, opaque cards so the beige no longer vanishes on the path
opaque(EF["physical"]["area"])
for L in EF["physical"]["area"]:
    if L.get("layer") == "mesh" and L.get("mesh") == "crown": L["color"] = "body"; L["blend"] = "mix"

# 8 poof / spark deaths: element-tinted puff + bigger opening star
for L in d["deaths"]["poof"]:
    if L.get("layer") == "soft" and L.get("shape") == "dust": L["color"] = "mid"; L["alpha"] = 0.8
    if L.get("layer") == "burst" and L.get("shape") == "glow": L["color"] = "core"
    if L.get("layer") == "flip" and L.get("tex") == "smoke": L["tone"] = "deep"; L["alpha"] = 0.9
for k in ("poof", "spark"):
    for L in d["deaths"][k]:
        if L.get("stamp"): L["size"] = 0.5; L["blend"] = "mix"; L["alpha"] = 1.0

# 11 status cues: ~1/3 enemy height, hard-edged saturated (opaque) colour
for k, s in d["statuses"].items():
    cue = s.get("cue")
    if isinstance(cue, dict) and cue.get("layer") == "flip":
        cue["size"] = max(float(cue.get("size", 1.0)), 1.45)
        if k in ("charge", "lit", "blind", "shred", "cold", "bleed"):
            cue["blend"] = "mix"; cue["alpha"] = 1.0; cue["tone"] = "deep"

# 12 fire trail: 2-3 opaque orange flame licks over the scorch decal
d["events"]["field_fire_trail"] = [L for L in d["events"]["field_fire_trail"] if L.get("tex") != "flames"] + [
    {"layer": "flip", "tex": "flames", "size": 0.48, "life": 0.75, "hdr": 1.1, "blend": "mix", "alpha": 1.0,
     "tone": "deep", "lift": 0.35, "n": 3, "scatter": 0.8, "pack": 1},
    {"layer": "flip", "tex": "flames", "size": 0.26, "life": 0.55, "hdr": 1.3, "lift": 0.5, "n": 2, "scatter": 0.6, "pack": 1}]

open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-11 fixes applied")

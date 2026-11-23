"""One-shot data fixes after VFX critic round 6 + Claude's own check of the round-6 sheets (22 Nov 2026): saturated
(deep-tone) sigils and impact stars, no grey haze strands on physical / impact, smaller ice snow blobs, bigger fire."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; EF = d["families"]["element_flip"]
DEEP = {"rune_ring", "magic_circle", "bb_impact_a", "bb_impact_b", "bb_big_impact_a", "bb_big_impact_b", "bb_hit_a", "bb_hit_b",
        "hit_star", "spark_impact", "radial"}
def walk(x):
    if isinstance(x, dict):
        if x.get("layer") == "flip" and x.get("tex") in DEEP and x.get("blend") != "mix":
            x["tone"] = "deep"
        for v in x.values(): walk(v)
    elif isinstance(x, list):
        for v in x: walk(v)
walk(d)
for el in ("physical", "impact"):
    for kind in ("area", "burst", "hit"):
        row = EF[el].get(kind, [])
        EF[el][kind] = [L for L in row if L.get("tex") != "dust_dir" and not (L.get("tex") == "dust" and kind == "area")]
        for L in EF[el][kind]:
            if L.get("tex") == "shrapnel": L["tone"] = "deep"
for L in E["ice"]["area"]:
    if L.get("layer") == "burst" and L.get("shape") == "snow":
        L["size"] = 0.05; L["n"] = 5
# ice keeps two pooled ground decals (test_vfx_sizes): the frost ring + a small dark inner frost
frosts = [L for L in E["ice"]["area"] if L.get("layer") == "decal" and L.get("shape") == "frost"]
if len(frosts) < 2 and frosts:
    inner = dict(frosts[0]); inner.update({"size": round(float(frosts[0].get("size", 1.0)) * 0.45, 3), "color": "dark", "hdr": 0.9})
    E["ice"]["area"].insert(E["ice"]["area"].index(frosts[0]) + 1, inner)
# status cues: a flat element glyph above the head, often enough to always read (VFX critic r4-r6)
for k, st in d["statuses"].items():
    c = st.get("cue")
    if isinstance(c, dict):
        c.update({"up": 1.5, "every": 0.5, "size": 1.0}); c["life"] = max(float(c.get("life", 0.4)), 0.45)
for L in EF["fire"]["area"]:
    if L.get("tex") == "flames": L["size"] = 0.42; L["hdr"] = 1.4
    if L.get("tex") == "fire_swirl": L["size"] = 0.46; L["hdr"] = 1.4
EF["light"]["area"] = [L for L in EF["light"]["area"] if L.get("tex") != "hit_star"] + [
    {"layer": "flip", "tex": "hit_star", "size": 0.32, "life": 0.22, "hdr": 1.6, "tone": "deep"}]
# r7 (Claude's own check of r7 sheets): burn cue cream -> deep orange, slow pale -> deep blue, shred faint -> chip burst
for k in ("burn", "slow", "cold", "charge", "lit"):
    c = d["statuses"].get(k, {}).get("cue")
    if isinstance(c, dict) and c.get("blend") != "mix":
        c["tone"] = "deep"
if "shred" in d["statuses"]:
    d["statuses"]["shred"]["cue"] = {"layer": "flip", "tex": "bb_impact_a", "size": 1.0, "life": 0.45, "hdr": 1.3, "tone": "deep",
                                    "every": 0.5, "up": 1.5}
# golem punch / hurt: no long grey dust strands (VFX critic r6/r7)
for ev in ("punch", "golem_hurt"):
    d["events"][ev] = [L for L in d["events"].get(ev, []) if not (L.get("layer") == "soft" and L.get("shape") == "dust")]
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-6 fixes applied")

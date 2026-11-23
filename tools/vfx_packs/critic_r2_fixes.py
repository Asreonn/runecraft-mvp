"""One-shot data fixes from VFX critic round 2 (work/vfx_critic/r2/CRITIQUE.md, 22 Nov 2026): remove pale ground
washes / perfect rings, deep-toned liquids and crusts, one dominant glyph for light / arcane, summon-specific openers,
longer-lived status cues."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; F = d["families"]; EF = F["element_flip"]
def fl(tex, size, life, hdr=1.4, **kw):
    L = {"layer": "flip", "tex": tex, "size": size, "life": life, "hdr": hdr}; L.update(kw); return L
def mx(tex, size, life, alpha=1.0, **kw): return fl(tex, size, life, blend="mix", alpha=alpha, **kw)
def without(lst, *pairs):
    return [L for L in lst if (L.get("layer"), L.get("shape", L.get("mesh"))) not in pairs]
F["area"] = [L for L in F["area"] if L.get("layer") == "burst"]                      # no shared ring on every area
E["fire"]["area"] = without(E["fire"]["area"], ("decal", "shock"))
E["water"]["area"] = without(E["water"]["area"], ("soft_decal", "wet"), ("decal", "ripples"))
E["poison"]["area"] = without(E["poison"]["area"], ("decal", "splash"), ("soft", "smoke"))
E["blood"]["area"] = without(E["blood"]["area"], ("decal", "splash"))
E["lava"]["area"] = without(E["lava"]["area"], ("decal", "splash"), ("soft", "smoke"))
E["electric"]["area"] = without(E["electric"]["area"], ("decal", "shock"), ("flash", "glow"))
for L in E["electric"]["area"]:
    if L.get("layer") == "arcs": L["n"] = 2
E["impact"]["area"] = without(E["impact"]["area"], ("decal", "shock"))
E["arcane"]["area"] = without(E["arcane"]["area"], ("decal", "runes"))
for el, shape in (("physical", "cracks"), ("impact", "cracks"), ("ice", "frost")):
    for L in E[el]["area"]:
        if L.get("layer") == "decal" and L.get("shape") == shape:
            L["color"] = "dark" if shape == "cracks" else "mid"; L["hdr"] = 0.8
E["physical"]["area"] = without(E["physical"]["area"], ("soft", "dust"))
EF["impact"]["area"] = [r for r in EF["impact"]["area"] if r.get("mesh") != "crown"]
EF["poison"]["area"] = [mx("splash", 0.34, 0.5, tone="deep", n=3, scatter=0.8)]
EF["poison"]["burst"] = [mx("splash", 0.6, 0.45, tone="deep", world=True), mx("splash", 0.36, 0.5, tone="deep", world=True, n=3, scatter=0.9)]
EF["blood"]["area"] = [mx("splash", 0.34, 0.46, tone="deep", n=3, scatter=0.8)]
EF["water"]["area"] = [mx("splash_up", 0.36, 0.45, tone="deep", n=2, scatter=0.7), mx("splash", 0.3, 0.42, tone="deep", n=2, scatter=0.9)]
EF["lava"]["area"] = [mx("cracks", 0.6, 0.85, 1.0, ground=True, tone="deep", grow=0.1), fl("flames", 0.28, 0.6, 1.2, lift=0.4, n=3, scatter=0.8),
                      {"layer": "mesh", "mesh": "rocks", "n": 5, "size": 0.13, "life": 0.8}]
EF["electric"]["area"] = [fl("bolt", 0.5, 0.3, 1.5, lift=0.5, roll=False, tone="deep"), fl("elec_impact", 0.34, 0.26, 1.4, tone="deep")]
EF["electric"]["burst"] = [fl("elec_impact", 0.8, 0.3, 1.5, world=True, tone="deep"), fl("bolt", 0.6, 0.3, 1.5, world=True, lift=0.5, n=2, scatter=0.6, roll=False, tone="deep")]
EF["ice"]["burst"] = [fl("hit_spike", 0.8, 0.32, 1.3, world=True, tone="deep")] + [r for r in EF["ice"]["burst"] if r.get("mesh") == "spikes"]
EF["ice"]["area"] = [fl("hit_spike", 0.4, 0.32, 1.2, n=2, scatter=0.6, tone="deep")]
# fire: asymmetric tongues + sweeping arcs (fire_swirl), no circular ring
EF["fire"]["area"] = [fl("flames", 0.32, 0.6, 1.25, lift=0.4, n=3, scatter=1.0), fl("fire_swirl", 0.38, 0.45, 1.3, n=2, scatter=0.6)]
# summons: element-specific openers instead of a generic rune circle
d["events"]["summon"] = [L for L in d["events"]["summon"] if not (L.get("layer") == "decal" and L.get("shape") == "runes")
                         and not (L.get("layer") == "flip" and L.get("tex") == "rune_ring")]
d["events"]["summon"] = [L for L in d["events"]["summon"] if L.get("tex") != "radial"] + [fl("radial", 0.45, 0.3, 1.2, lift=0.6)]
# fire trail: broken orange tongues over dark ember patches
d["events"]["field_fire_trail"] = [fl("flames", 0.3, 0.7, 1.25, lift=0.5, n=2, scatter=0.8, pack=1),
                                   mx("cracks", 0.45, 1.0, 0.85, ground=True, tone="deep", pack=1)]
# status cues: a little longer and more frequent so an ongoing status is always readable
for k, st in d["statuses"].items():
    c = st.get("cue")
    if isinstance(c, dict):
        c["life"] = round(max(float(c["life"]), 0.45), 2)     # timing / placement are normalised in critic_r6_fixes.py
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-2 fixes applied")

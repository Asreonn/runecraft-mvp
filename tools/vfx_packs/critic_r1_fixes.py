"""One-shot data fixes from VFX critic round 1 (work/vfx_critic/r1/CRITIQUE.md, 22 Nov 2026): fewer stacked layers,
one identity shape per element, distinct burst geometry, solid hard-edged liquids, death break-up debris."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); E = d["elements"]; F = d["families"]; EF = F["element_flip"]
def fl(tex, size, life, hdr=1.4, **kw):
    L = {"layer": "flip", "tex": tex, "size": size, "life": life, "hdr": hdr}; L.update(kw); return L
def mx(tex, size, life, alpha=1.0, **kw): return fl(tex, size, life, blend="mix", alpha=alpha, **kw)
def drop_first(lst, pred, keep_one=True):
    """remove duplicates: keep the first layer matching pred (or none when keep_one=False)"""
    out, seen = [], False
    for L in lst:
        if pred(L):
            if keep_one and not seen: out.append(L); seen = True
            continue
        out.append(L)
    return out
is_ = lambda layer, key=None: (lambda L: L.get("layer") == layer and (key is None or key in (L.get("shape"), L.get("mesh"))))
# --- families: lighter shared templates; identity comes from each element ---
F["area"] = [L for L in F["area"] if L.get("layer") in ("decal", "burst")]
for L in F["area"]:
    if L.get("layer") == "decal": L.update({"color": "mid", "hdr": 1.0, "size": 1.15})
    if L.get("layer") == "burst": L["n"] = 5
F["burst"] = [L for L in F["burst"] if L.get("layer") == "decal"]
for L in F["burst"]:
    if L.get("shape") == "shock": L.update({"color": "mid", "hdr": 1.1, "size": 1.9})
F["hit"] = [L for L in F["hit"] if L.get("layer") == "burst"]
# --- element area cleanups ---
E["fire"]["area"] = drop_first([L for L in E["fire"]["area"] if not is_("mesh", "dome")(L)], is_("decal", "shock"))
E["impact"]["area"] = drop_first([L for L in E["impact"]["area"] if not is_("mesh", "dome")(L)], is_("decal", "shock"))
E["impact"]["area"] = drop_first(E["impact"]["area"], is_("decal", "cracks"))
E["ice"]["area"] = drop_first([L for L in E["ice"]["area"] if not is_("decal", "shock")(L)], is_("decal", "frost"))
E["water"]["area"] = drop_first([L for L in E["water"]["area"] if not is_("mesh", "band")(L)], is_("decal", "ripples"))
E["electric"]["area"] = drop_first(E["electric"]["area"], is_("decal", "shock"))
for L in E["electric"]["area"]:
    if L.get("layer") == "arcs": L["n"] = 3
    if L.get("layer") == "flash": L["size"] = float(L.get("size", 1.0)) * 0.6
E["poison"]["area"] = drop_first(drop_first(E["poison"]["area"], is_("decal", "splash")), is_("soft", "smoke"))
E["blood"]["area"] = drop_first(E["blood"]["area"], is_("decal", "splash"))
E["light"]["area"] = drop_first(E["light"]["area"], is_("decal", "hexagram"))
E["arcane"]["area"] = drop_first(E["arcane"]["area"], is_("decal", "runes"))
E["physical"]["area"] = drop_first([L for L in E["physical"]["area"] if not is_("soft_decal", "dustring")(L)], is_("decal", "cracks"))
E["lava"]["area"] = drop_first(E["lava"]["area"], is_("decal", "splash"))
# --- element flipbook rows (areas / bursts / hits) ---
crown = lambda size, **kw: dict({"layer": "mesh", "mesh": "crown", "size": size, "height": 0.45, "life": 0.34, "color": "mid", "hdr": 1.2}, **kw)
ice_spikes = {"layer": "mesh", "mesh": "spikes", "n": 6, "size": 0.15, "life": 0.7, "mode": 1, "blend": "mix", "hdr": 1.0, "world": True}
EF["fire"]["area"] = [fl("flames", 0.32, 0.6, 1.25, lift=0.4, n=3, scatter=0.9), fl("fire_burst", 0.42, 0.42, 1.3)]
EF["fire"]["burst"] = [fl("fire_swirl", 0.8, 0.45, 1.4, world=True), fl("flames", 0.4, 0.55, 1.2, world=True, lift=0.4, n=3, scatter=0.8)]
EF["ice"]["area"] = [fl("hit_spike", 0.42, 0.32, 1.2, n=2, scatter=0.5)]
EF["ice"]["burst"] = [fl("hit_spike", 0.8, 0.32, 1.35, world=True), ice_spikes]
EF["water"]["area"] = [mx("splash", 0.4, 0.42, n=2, scatter=0.6), mx("splash_up", 0.4, 0.45)]
EF["electric"]["area"] = [fl("bolt", 0.5, 0.3, 1.6, lift=0.5, roll=False), fl("elec_impact", 0.36, 0.26, 1.4)]
EF["electric"]["burst"] = [fl("elec_impact", 0.8, 0.3, 1.6, world=True), fl("bolt", 0.6, 0.3, 1.6, world=True, lift=0.5, n=2, scatter=0.6, roll=False)]
EF["poison"]["area"] = [mx("splash", 0.36, 0.45, n=2, scatter=0.7), mx("splash_up", 0.32, 0.45)]
EF["poison"]["burst"] = [mx("splash", 0.7, 0.42, world=True), mx("splash_up", 0.5, 0.45, world=True, n=2, scatter=0.6)]
EF["blood"]["area"] = [mx("splash", 0.36, 0.42, n=2, scatter=0.7)]
EF["light"]["area"] = [fl("spark_impact", 0.42, 0.3, 1.3)]
EF["arcane"]["area"] = [r for r in EF["arcane"]["area"] if r.get("tex") == "rune_ring"]
EF["impact"]["area"] = [fl("hit_star", 0.5, 0.24, 1.3), mx("shrapnel", 0.45, 0.42, tone="smoke", n=2, scatter=0.6), crown(0.3)]
EF["impact"]["burst"] = [fl("hit_star", 0.85, 0.26, 1.3, world=True), crown(0.5, world=True), mx("shrapnel", 0.6, 0.45, tone="smoke", world=True)]
EF["physical"]["area"] = [crown(0.32), mx("shrapnel", 0.42, 0.42, tone="smoke", n=2, scatter=0.6), mx("dust_dir", 0.3, 0.34, 0.85, tone="smoke", n=3, scatter=0.9)]
EF["physical"]["burst"] = [crown(0.5, world=True), mx("shrapnel", 0.6, 0.45, tone="smoke", world=True), fl("hit_slash", 0.7, 0.3, 1.2, world=True)]
EF["lava"]["area"] = [mx("cracks", 0.6, 0.8, 0.9, ground=True, tone="smoke", grow=0.1), fl("flames", 0.28, 0.6, 1.15, lift=0.4, n=3, scatter=0.8),
                      {"layer": "mesh", "mesh": "rocks", "n": 4, "size": 0.12, "life": 0.8}]
# --- deaths: break-up debris (small voxel chunks in the element's dark/mid colours) ---
for k in ["poof", "ash", "shatter", "melt", "spark", "blood", "crystal"]:
    lst = [L for L in d["deaths"].get(k, []) if not (L.get("layer") == "mesh" and L.get("mesh") == "rocks" and L.get("debris"))]
    lst.append({"layer": "mesh", "mesh": "rocks", "n": 4, "size": 0.06, "life": 0.55, "world": True, "debris": True})
    d["deaths"][k] = lst
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-1 fixes applied")

"""Author toon flipbook layers (user-supplied VFX packs, 2026-11-22) into every in-game VFX recipe of
data/vfx_styles_v1.json: element muzzle / onset (status applied) / impact, deaths, world events (tower build, rune
socket / unsocket, enemy spawn, boss spawn, castle hit, summons, traps, support casts). Idempotent: every layer it
writes carries "pack": 1 and is removed before re-authoring.  python3 -I tools/vfx_packs/author_pack_layers.py
Event / family sizes follow the kit's rules (target = struck-body units capped by AN10, area = radius units,
world = world units; one tile = 2 world units, a tower's rune sits ~2 units up)."""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P))


def fl(tex, size, life, hdr=1.4, **kw):
    L = {"layer": "flip", "tex": tex, "size": size, "life": life, "hdr": hdr, "pack": 1}
    L.update(kw)
    return L


def mx(tex, size, life, alpha=0.85, **kw):
    return fl(tex, size, life, blend="mix", alpha=alpha, **kw)


def strip(lst):
    return [L for L in lst if not (isinstance(L, dict) and L.get("pack"))]


def put(lst, new):
    return strip(lst if isinstance(lst, list) else []) + new


# ---- per element: muzzle flash at the tower, onset when a status lands (target units) ----
MUZZLE = {
    "fire": [fl("fire_burst", 0.34, 0.2)], "lava": [fl("fire_burst", 0.34, 0.22)],
    "electric": [fl("elec_impact", 0.32, 0.16, 1.6)], "light": [fl("spark_impact", 0.32, 0.18)],
    "ice": [fl("hit_star", 0.3, 0.16)], "water": [mx("splash", 0.3, 0.22)], "poison": [mx("splash", 0.28, 0.24)],
    "blood": [mx("splash", 0.28, 0.22)], "physical": [mx("dust_dir", 0.32, 0.22, tone="smoke")],
    "impact": [fl("hit_star", 0.3, 0.16)], "arcane": [fl("radial", 0.3, 0.18)], "shield": [fl("radial", 0.3, 0.18)],
}
ONSET = {
    "fire": [fl("flames", 0.85, 0.42, 1.2, lift=0.2)], "lava": [fl("flames", 0.85, 0.45, 1.2, lift=0.2)],
    "electric": [fl("elec_impact", 0.85, 0.22, 1.5)], "light": [fl("spark_impact", 0.85, 0.26)],
    "ice": [fl("hit_spike", 0.85, 0.26, 1.3)], "water": [mx("splash_up", 0.85, 0.36)],
    "poison": [mx("splash_up", 0.8, 0.4, 0.75)], "blood": [mx("splash", 0.8, 0.32)],
    "physical": [mx("dust_dir", 0.8, 0.3, tone="smoke")], "impact": [fl("hit_star", 0.8, 0.2)],
    "arcane": [fl("radial", 0.8, 0.28)], "shield": [fl("radial", 0.85, 0.26)],
}
for el, e in d["elements"].items():
    if el in MUZZLE:
        e["muzzle"] = put(e.get("muzzle", []), MUZZLE[el])
    if el in ONSET:
        e["onset"] = put(e.get("onset", []), ONSET[el])

# ---- deaths (target units, capped; boss is world) ----
DEATH = {
    "poof": [mx("smoke", 1.1, 0.5, 0.8, tone="smoke")],
    "ash": [fl("flames", 1.0, 0.45, 1.2, lift=0.2), mx("smoke", 1.0, 0.6, 0.75, tone="smoke")],
    "shatter": [fl("hit_spike", 1.1, 0.3, 1.4), fl("hit_star", 0.8, 0.2, 1.3)],
    "melt": [mx("splash", 1.1, 0.42, 0.85), mx("splash_ring", 1.0, 0.4, 0.8, ground=True)],
    "spark": [fl("elec_impact", 1.1, 0.26, 1.6), fl("spark_impact", 0.8, 0.24)],
    "blood": [mx("splash", 1.1, 0.38, 0.9), mx("splash_ring", 1.0, 0.42, 0.85, ground=True)],
    "crystal": [fl("hit_star", 1.0, 0.24, 1.5), fl("radial", 0.9, 0.3, 1.3)],
    "boss": [fl("explosion", 0.95, 0.6, 1.3), fl("magic_circle", 0.95, 0.9, 1.2, ground=True, spin=0.8, grow=0.3),
             mx("smoke", 0.95, 0.8, 0.8, tone="smoke")],
}
# deaths read at world scale (inside the half-tile actor scope the size probe checks), not capped to the body
for k, v in DEATH.items():
    if k != "boss":
        for L in v:
            L["world"] = True
            L["size"] = round(min(0.55, L["size"] * 0.5), 3)
    for L in v:
        if L.get("blend") != "mix" and "tone" not in L:
            L["tone"] = "deep"      # element-coloured accents, not white stars (VFX critic r4)
    d["deaths"][k] = put(d["deaths"].get(k, []), v)

# ---- world events ----
EVENTS = {
    # new events (scripts/game.gd → vfx.event): building a tower, socketing / unsocketing a rune
    "tower_build": [fl("rune_ring", 0.95, 0.75, 1.2, ground=True, spin=1.4, grow=0.35),
                    mx("dust", 0.95, 0.55, 0.8, tone="smoke"), fl("radial", 0.8, 0.4, 1.2, lift=0.9)],
    "rune_socket": [fl("magic_circle", 0.9, 0.7, 1.2, ground=True, spin=-1.2, grow=0.3),
                    fl("radial", 0.6, 0.36, 1.5, lift=3.3), fl("hit_spike", 0.55, 0.3, 1.3, lift=3.6)],
    "rune_unsocket": [mx("smoke", 0.6, 0.45, 0.7, tone="smoke", lift=2.8), fl("radial", 0.45, 0.25, 1.0, lift=4.0)],
    # existing events get a flipbook accent
    "spawn": [fl("rune_ring", 0.7, 0.5, 1.0, ground=True, spin=-2.0, grow=0.3)],
    "boss_spawn": [fl("magic_circle", 0.95, 0.9, 1.2, ground=True, spin=0.8, grow=0.35), fl("radial", 0.9, 0.5, 1.2, lift=0.7)],
    "castle_hit": [fl("hit_spike", 0.8, 0.3, 1.4), mx("dust", 0.8, 0.5, 0.8, tone="smoke")],
    "summon": [fl("rune_ring", 0.6, 0.55, 1.1, ground=True, spin=1.6, grow=0.3), mx("smoke", 0.6, 0.45, 0.7, tone="smoke")],
    "unsummon": [mx("smoke", 0.55, 0.45, 0.75, tone="smoke")],
    "punch": [fl("hit_star", 0.45, 0.18, 1.2)],
    "trap_set": [fl("rune_ring", 0.55, 0.5, 1.0, ground=True, spin=1.2, grow=0.25)],
    "trap_fire": [fl("hit_spike", 0.7, 0.28, 1.4)],
    "support_cast": [fl("magic_circle", 0.8, 0.6, 1.1, ground=True, spin=-1.0, grow=0.3)],
    "support_heal": [fl("spark_impact", 0.5, 0.3, 1.2)],
    # wind rune (Codex adds the "wind" palette; until then the arcane fallback colours it): a tornado
    "tornado": [{"layer": "mesh", "mesh": "funnel", "mode": 4, "size": 0.55, "height": 1.0, "life": 1.1, "hdr": 1.3, "pack": 1},
                fl("fire_swirl", 0.6, 0.6, 1.2, lift=0.9), fl("fire_swirl", 0.45, 0.7, 1.1, lift=1.8),
                mx("dust", 0.7, 0.8, 0.75, tone="smoke"), fl("rune_ring", 0.8, 1.0, 0.9, ground=True, spin=-3.0, grow=0.2)],
    # field openers (scripts/vfx.gd field_start → events.field_<kind>)
    "field_fire_trail": [fl("flames", 0.3, 0.7, 1.25, lift=0.5, n=2, scatter=0.8), mx("cracks", 0.45, 1.0, 0.85, ground=True, tone="deep")],
    "field_fire_field": [fl("flames", 0.6, 0.65, 1.2, lift=0.5), fl("fire_burst", 0.5, 0.4, 1.2)],
    "field_lava_pool": [fl("flames", 0.55, 0.7, 1.1, lift=0.5), mx("smoke", 0.5, 0.6, 0.6, tone="smoke", lift=1.0)],
    "field_crater": [mx("cracks", 0.85, 0.8, 0.6, ground=True, tone="smoke", grow=0.15), mx("dust", 0.6, 0.5, 0.75, tone="smoke")],
    "field_ash": [mx("smoke", 0.55, 0.6, 0.6, tone="smoke")],
    "field_ash_crown": [mx("smoke", 0.6, 0.6, 0.65, tone="smoke"), fl("flames", 0.45, 0.5, 1.0, lift=0.5)],
}
# ---- projectile heads: a looping flipbook card around the head core (families.element_flip[el].head) ----
HEAD = {"fire": ("fire_swirl", 3.2, 30.0, 1.5), "lava": ("fire_swirl", 3.2, 26.0, 1.4), "electric": ("elec_bolt", 3.2, 30.0, 1.7), "light": ("spark_impact", 3.0, 24.0, 1.45), "water": ("splash", 3.0, 20.0, 1.2), "poison": ("splash", 3.0, 18.0, 1.1), "blood": ("splash", 3.0, 20.0, 1.1), "arcane": ("radial", 3.0, 20.0, 1.3), "ice": ("hit_star", 3.0, 18.0, 1.35)}  # within the smallest body (vfx_sizes)
EF = d["families"]["element_flip"]
for el, (tex, size, fps, hdr) in HEAD.items():
    EF.setdefault(el, {})["head"] = [{"layer": "flip", "tex": tex, "size": size, "fps": fps, "hdr": hdr, "tone": "deep", "pack": 1}]

for k, v in EVENTS.items():
    d["events"][k] = put(d["events"].get(k, []), v)

open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("authored", len(MUZZLE), "muzzles,", len(ONSET), "onsets,", len(DEATH), "deaths,", len(EVENTS), "events")

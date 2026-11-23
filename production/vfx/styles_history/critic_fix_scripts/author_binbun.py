"""Put the rendered BinbunVFX flipbooks (bb_*, user-supplied packs, 22 Nov 2026) into the game's VFX recipes.
Idempotent: every layer written here carries "bb": 1 and is replaced on re-run. Run after author_pack_layers.py.
    python3 -I tools/vfx_packs/author_binbun.py
Choices follow the VFX critic (work/vfx_critic): directional stars and debris over perfect rings, angular ice shards,
red cuts for bleed, violet zigzags for charge, a portal for spawns, sprites that fly along their motion."""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P))
EF = d["families"]["element_flip"]
ALIGN = -35.0      # the Binbun projectile sprites travel toward the lower right (measured)


def fl(tex, size, life, hdr=1.4, **kw):
    L = {"layer": "flip", "tex": tex, "size": size, "life": life, "hdr": hdr, "bb": 1}
    L.update(kw)
    return L


def mx(tex, size, life, alpha=1.0, **kw):
    return fl(tex, size, life, blend="mix", alpha=alpha, **kw)


def clean(lst):
    return [L for L in (lst or []) if not (isinstance(L, dict) and L.get("bb"))]


def add(lst, new):
    return clean(lst) + new


# ---- projectile heads (looping, turned to the flight direction) ----
HEADS = {"fire": "bb_fireball", "lava": "bb_proj_basic_4", "ice": "bb_proj_javelin_2", "water": "bb_proj_wave_2",
         "poison": "bb_proj_basic_2", "light": "bb_proj_javelin_1", "blood": "bb_proj_wave_4", "arcane": "bb_dark_projectile",
         "electric": None}
for el, tex in HEADS.items():
    if tex:
        EF.setdefault(el, {})["head"] = [{"layer": "flip", "tex": tex, "size": 3.1, "fps": 22.0, "hdr": 1.45, "align": ALIGN, "tone": "deep", "bb": 1}]
EF["electric"]["head"] = [{"layer": "flip", "tex": "bb_ball_lightning", "size": 3.1, "fps": 26.0, "hdr": 1.6, "tone": "deep", "bb": 1}]

# ---- hits (target units, capped to the struck body) ----
EF["*"]["hit"] = add(EF["*"].get("hit"), [fl("bb_hit_b", 1.1, 0.24, 1.5)])
for el in ("physical", "impact"):
    EF[el]["hit"] = add(EF[el].get("hit"), [fl("bb_slash", 1.1, 0.26, 1.3)])
EF["blood"]["hit"] = add(EF["blood"].get("hit"), [fl("bb_claw", 1.1, 0.28, 1.3)])
EF["ice"]["hit"] = add(EF["ice"].get("hit"), [fl("bb_shatter", 1.0, 0.24, 1.3, tone="deep")])
EF["electric"]["hit"] = add(EF["electric"].get("hit"), [fl("bb_zap", 1.1, 0.24, 1.6, tone="deep")])

# ---- areas (area-radius units) ----
EF["impact"]["area"] = add(EF["impact"].get("area"), [fl("bb_impact_b", 0.55, 0.36, 1.3)])
EF["physical"]["area"] = add(EF["physical"].get("area"), [fl("bb_impact_a", 0.5, 0.34, 1.2)])
EF["electric"]["area"] = add(EF["electric"].get("area"), [fl("bb_zap", 0.5, 0.3, 1.5, tone="deep", lift=0.4)])

# ---- bursts (world units, threshold releases) ----
EF["*"]["burst"] = add(EF["*"].get("burst"), [fl("bb_big_impact_b", 0.8, 0.36, 1.4, world=True)])
EF["impact"]["burst"] = add(EF["impact"].get("burst"), [fl("bb_big_impact_a", 0.85, 0.36, 1.3, world=True)])
EF["ice"]["burst"] = add(EF["ice"].get("burst"), [fl("bb_shatter", 0.85, 0.34, 1.35, world=True, tone="deep")])
EF["shield"]["burst"] = add(EF["shield"].get("burst"), [fl("bb_shield", 0.85, 0.42, 1.2, world=True)])

# ---- deaths (world, inside the half-tile actor scope) ----
d["deaths"]["shatter"] = add(d["deaths"].get("shatter"), [fl("bb_shatter", 0.5, 0.3, 1.35, world=True, tone="deep")])
d["deaths"]["spark"] = add(d["deaths"].get("spark"), [fl("bb_zap", 0.5, 0.26, 1.6, world=True, tone="deep")])
d["deaths"]["blood"] = add(d["deaths"].get("blood"), [fl("bb_claw", 0.45, 0.28, 1.3, world=True)])

# ---- status cues (statuses.<kind>.cue holds one layer) ----
CUES = {"burn": fl("bb_fire", 1.0, 0.5, 1.3, every=0.5, up=1.5), "charge": fl("bb_zap", 1.0, 0.45, 1.6, tone="deep", every=0.5, up=1.5),
        "bleed": fl("bb_claw", 1.0, 0.45, 1.3, every=0.5, up=1.5)}
for k, v in CUES.items():
    if k in d["statuses"]:
        d["statuses"][k]["cue"] = v

# ---- world events ----
d["events"]["spawn"] = add(d["events"].get("spawn"), [fl("bb_portal", 0.55, 0.5, 1.2, lift=0.6)])
d["events"]["boss_spawn"] = add(d["events"].get("boss_spawn"), [fl("bb_portal", 0.95, 0.8, 1.3, lift=0.6)])
d["events"]["rune_socket"] = add(d["events"].get("rune_socket"), [fl("bb_cast", 0.6, 0.5, 1.4, lift=3.3)])
d["events"]["tower_build"] = add(d["events"].get("tower_build"), [fl("bb_charge", 0.8, 0.6, 1.2, lift=0.6)])
for k in ("support_cast",):
    d["events"][k] = add(d["events"].get(k), [fl("bb_dark_area", 0.8, 0.6, 1.1)])

open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("binbun layers authored")

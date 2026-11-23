"""Registry of the user-supplied BinbunVFX scenes for scripts/vfx/vfx_packfx.gd (22 Nov 2026).
  python3 -I tools/vfx_packs/make_packfx_registry.py
radius = measured on-screen half size from work/vfx_render/render.gd (tight framing side / 2.36: 1.18 margin x 2),
life = how long an instance stays busy, pool = max live instances per (effect, element)."""
import json, os, glob
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
idx = json.load(open(os.path.join(ROOT, "production/vfx/packs/rendered/binbun/index.json")))
LIFE = {"hit": 0.5, "impact": 0.75, "big_impact": 1.0, "area": 1.4, "cast": 0.9, "zap": 0.5, "claw": 0.55, "slash": 0.55,
        "swing": 0.55, "charge": 1.1, "shield": 1.3, "shatter": 0.75, "portal": 1.2, "loot": 1.6, "basic_fire": 1.3,
        "ball": 1.0, "beam": 0.6, "projectile": 1.0, "mprojectile": 1.0}
POOL = {"hit": 12, "impact": 8, "zap": 8, "claw": 6, "slash": 6, "shatter": 6, "mprojectile": 24, "projectile": 16}
out = {"doc": "BinbunVFX scenes (vfx_packs/) for PackFX. radius in world units at scale 1; colors map controller colour "
               "properties to element palette keys.", "fx": {}}
for scene in sorted(glob.glob(os.path.join(ROOT, "vfx_packs/**/effects/**/*.tscn"), recursive=True)):
    stem = os.path.basename(scene)[:-5]
    if stem not in idx:
        continue
    kind = next((k for k in sorted(LIFE, key=len, reverse=True) if k in stem), "hit")
    fid = "bb_" + stem.replace("vfx_", "").replace("_vfx", "")
    out["fx"][fid] = {"scene": "res://" + os.path.relpath(scene, ROOT), "radius": round(float(idx[stem]["side"]) / 2.36, 3),
                      "life": LIFE[kind], "pool": POOL.get(kind, 4),
                      "colors": {"primary_color": "core", "secondary_color": "mid", "tertiary_color": "body"}}
# per-effect colour slots (checked on the VFX stage): the basic fire paints its body with the primary colour
out["fx"]["bb_basic_fire_01"]["colors"] = {"primary_color": "body", "secondary_color": "core", "tertiary_color": "dark"}
json.dump(out, open(os.path.join(ROOT, "data/vfx_packfx_v1.json"), "w"), indent=1)
print(len(out["fx"]), "effects:", " ".join(sorted(out["fx"])))

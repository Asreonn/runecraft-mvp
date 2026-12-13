"""Build RuneCraft tower bodies.

usage: python3 build.py <id> [<id> ...] [--grades 1,2,3] [--no-render] [--samples 40]
       python3 build.py --all

For each body <id> (module bodies/<id>.py with build(g) -> dict of Parts) and each
grade G1..G5 it writes to <id>/:
  <id>_g<N>.glb   nodes: body, idle (origin at its turn centre), gem_1..gem_4
                  (G3+, one shared mesh), halo (G4+)
  <id>_g<N>.png   preview from one diagonal corner, with a ghost rune (preview only)
  <id>_sym.png    G5 seen from all four diagonal corners (C4 proof)
  <id>_grades.png G1..G5 side by side
"""
import importlib.util
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import towerlib as T  # noqa: E402

ORDER = [
    "hunter", "ricochet", "prism", "bell", "piercer", "marker", "resonance",
    "harvest", "trapper", "sentinel", "rhythm", "current", "disruptor", "executioner",
    "core", "horizon", "lodestone", "pulse", "field_resonator", "ring_seal", "twins",
    "accumulator", "crossing", "tracker", "weaver", "sacrifice_monolith", "threshold",
    "constellation",
]


def load(tid):
    path = os.path.join(HERE, tid, f"{tid}.py")
    spec = importlib.util.spec_from_file_location(f"body_{tid}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def grade_parts(mod, g):
    parts = mod.build(g)
    rare = mod.RARITY
    for a in parts.get("anim", []):          # where an anim piece meets the body, the body wins
        a.v[parts["body"].v != 0] = 0
    if g >= 3:
        T.gem_sockets(parts["body"], getattr(mod, "SOCKET_STONE", "wgrey"),
                      getattr(mod, "SOCKET_TRIM", "iron"), rare, g)
        parts["gem"] = T.gem_part(rare, getattr(mod, "GEM_STYLE", "octa"))
    if g >= 4 and "halo" not in parts:
        r0, r1, z0, z1 = mod.HALO
        parts["halo"] = T.halo_part(r0, r1, z0, z1, rare, g)
    return parts


def build_one(tid, grades=(1, 2, 3, 4, 5), render=True, samples=40):
    import bpy
    from PIL import Image
    mod = load(tid)
    out = os.path.join(HERE, tid)
    stats = {"id": tid, "name": getattr(mod, "NAME", tid), "rarity": mod.RARITY, "grades": {}}
    for g in grades:
        t0 = time.time()
        parts = grade_parts(mod, g)
        errs = T.validate(tid, g, parts)
        T.reset_scene()
        objs = T.build_objects(parts)
        allo = [o for lst in objs.values() for o in lst]
        T.export_glb(os.path.join(out, f"{tid}_g{g}.glb"), allo)
        s = {"footprint": T.footprint(parts["body"], parts), "tris": T.tri_count(allo),
             "parts": sorted(objs.keys()), "errors": errs}
        stats["grades"][g] = s
        if render:
            rune = T.part_to_object(T.rune_preview(), "rune_preview")
            cam, sun = T.setup_render(samples=samples)
            T.render_view(os.path.join(out, f"{tid}_g{g}.png"), cam, sun, 0)
            if g == 5:
                for c in (1, 2, 3):
                    T.render_view(os.path.join(out, f".{tid}_c{c}.png"), cam, sun, c)
        print(f"[{tid} G{g}] fp={s['footprint']} tris={s['tris']} {errs or 'OK'} {time.time()-t0:.1f}s",
              flush=True)
    if render and set(grades) >= {1, 2, 3, 4, 5}:
        ims = [Image.open(os.path.join(out, f"{tid}_g{g}.png")) for g in range(1, 6)]
        w, h = ims[0].size
        crop = (int(w * 0.08), int(h * 0.04), int(w * 0.92), int(h * 0.96))
        ims = [im.crop(crop) for im in ims]
        cw, ch = ims[0].size
        sheet = Image.new("RGB", (cw * 5, ch + 90), (232, 232, 232))
        T.label(sheet, f"{stats['name']}  ({mod.RARITY})", (14, 8), size=30, fill=(50, 50, 60))
        for i, im in enumerate(ims):
            sheet.paste(im, (i * cw, 90))
            T.label(sheet, f"G{i+1}", (i * cw + 14, 52))
        sheet.save(os.path.join(out, f"{tid}_grades.png"))
        views = [os.path.join(out, f"{tid}_g5.png")] + [os.path.join(out, f".{tid}_c{c}.png") for c in (1, 2, 3)]
        vims = [Image.open(p).crop(crop) for p in views]
        sym = Image.new("RGB", (cw * 4, ch + 50), (232, 232, 232))
        for i, im in enumerate(vims):
            sym.paste(im, (i * cw, 50))
            T.label(sym, f"corner {i+1}", (i * cw + 14, 10))
        sym.save(os.path.join(out, f"{tid}_sym.png"))
        for p in views[1:]:
            os.remove(p)
    with open(os.path.join(out, "stats.json"), "w") as f:
        json.dump(stats, f, indent=1)
    return stats


if __name__ == "__main__":
    args = sys.argv[1:]
    render = "--no-render" not in args
    grades = (1, 2, 3, 4, 5)
    samples = 40
    if "--grades" in args:
        grades = tuple(int(x) for x in args[args.index("--grades") + 1].split(","))
    if "--samples" in args:
        samples = int(args[args.index("--samples") + 1])
    ids = [a for a in args if not a.startswith("--") and not a[0].isdigit()]
    if "--all" in args:
        ids = ORDER
    for tid in ids:
        build_one(tid, grades, render, samples)

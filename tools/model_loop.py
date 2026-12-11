#!/usr/bin/env python3
"""Free-model iteration loop for the structure 3D models (user 9 Dec 2026: "give all 3D models — castle, camp modules,
structures — to opencode's free models; let them iterate in a loop for a while, they can get much better").

Per round and per piece:
  1. render the piece (two opposite corners, the game palette) from the loop's own copy of its design file;
  2. a vision critic (free model) names its worst flaws for the game camera;
  3. a coder (free model) rewrites ONLY that piece's code block (text in, text out — no tools, no files);
  4. the new block is applied to the copy, rendered and checked (sforge.check / builds without error, same footprint);
  5. two judges compare BEFORE | AFTER side by side; the change stays only if both prefer AFTER, else it is reverted.

Reference mode (user 9 Dec 2026: "the reference pictures came; let the models bring them into the game as well as they
can — cut each one, good prompts, the models work in parallel while the others critique"): ref_step() shows the
critic REFERENCE | CURRENT, three coders write candidates at once from a reference brief, two other models judge each
on REFERENCE | A | B, and their reasons feed the next round. The reference gives the look only; SCALE keeps the game's
sizes (the user: the reference draws the castle as big as a house).
Safety (2026-12-01 escape incident): models run through work/tower_forge/forge.py in its own git sandbox with the
`designer` agent (all tools off). They never see a project path; only this script writes, and only into
work/model_loop/. Nothing reaches assets/: Claude reviews work/model_loop/out/ and installs the winners.

  python3 tools/model_loop.py setup                 # copy the design files into work/model_loop/designs/
  python3 tools/model_loop.py run --hours 3         # loop (resumable; state in work/model_loop/state.json)
  python3 tools/model_loop.py report                # summary.md with before/after sheets per piece
"""
from __future__ import annotations

import argparse
import ast
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
LOOP = ROOT / "work/model_loop"
DESIGNS = LOOP / "designs"
OUT = LOOP / "out"
STATE = LOOP / "state.json"
LOG = LOOP / "log.jsonl"
sys.path.insert(0, str(ROOT / "work/tower_forge"))
import forge  # noqa: E402


def ask(pool: list, key: str, prompt: str, image=None, avoid=frozenset()):
    if hasattr(forge, "_rr") and isinstance(forge._rr, dict):
        forge._rr.setdefault(key, 0)          # forge's round-robin counters only know their own keys
    return forge.ask(pool, key, prompt, image, avoid=set(avoid))

SOURCES = {
    "castle5.py": ROOT / "production/units/pipeline/castle5.py",
    "castle5_court.py": ROOT / "production/units/pipeline/castle5_court.py",
    "camp_v6.py": ROOT / "production/units/pipeline/camp_v6.py",
    "structures_v2.py": ROOT / "production/units/pipeline/structures_v2.py",
}
# unit -> (file, render ids, block: ("names", [top-level names]) | ("def", function name) | ("marker", text))
UNITS = {
    "castle5": ("castle5.py", ["castle5"], ("names", ["_castle5_half", "S:castle5"])),
    "castle5_temple": ("castle5_court.py", ["castle5_temple"], ("names", ["_temple_half", "S:castle5_temple"])),
    "castle5_mine": ("castle5_court.py", ["castle5_mine"], ("names", ["_mine_half", "S:castle5_mine"])),
    "castle5_booths": ("castle5_court.py", ["castle5_booth_smith", "castle5_booth_runesmith", "castle5_booth_packer",
                                             "castle5_booth_keeper"], ("names", ["_AWNING", "_booth"])),
    "castle5_house_a": ("castle5_court.py", ["castle5_house_a"], ("names", ["_house_a", "S:castle5_house_a"])),
    "castle5_house_b": ("castle5_court.py", ["castle5_house_b"], ("names", ["_house_b", "S:castle5_house_b"])),
}
for _fn, _ids in {"gate": ["gate", "gate_b", "gate_c"], "wall": ["wall"], "tower": ["tower", "tower_b", "tower_c"],
                  "tent_big": ["tent_big"], "tent_small": ["tent_small"], "tent_round": ["tent_round"],
                  "command_tent": ["command_tent"], "fire": ["fire"], "barricade": ["barricade", "barricade_b"],
                  "banner": ["banner"], "rack": ["rack"], "supplies": ["supplies"], "cage": ["cage"], "drum": ["drum"],
                  "siege": ["siege"], "totem": ["totem"]}.items():
    UNITS["camp_" + _fn] = ("camp_v6.py", _ids, ("def", _fn))
for _fn in ("altar2", "cave2", "caravan3", "tribe3", "runestone2"):          # world structures (user refs 9 Dec)
    UNITS[_fn] = ("structures_v2.py", [_fn], ("def", _fn))
UNITS["stalls"] = ("structures_v2.py", ["stall_rune_trader", "stall_tower_architect", "stall_gambler"],
                   ("names", ["STALL", "emblem", "stall"]))
# merchant roster v4 (user 9 Dec 2026): each new profession stall is its own piece
for _k in ("money_changer", "priest", "blacksmith", "packer"):
    UNITS["stall_" + _k] = ("structures_v2.py", ["stall_" + _k], ("def", "_stall_" + _k))

# reference images (production/references/models, cut from the user's sheets by tools/ref_crop.py): unit -> ref ids
REFS_DIR = ROOT / "production/references/models"
REFS = {u: [u] for u in UNITS}
REFS["castle5_booths"] = ["castle5_booth_smith", "castle5_booth_runesmith", "castle5_booth_packer", "castle5_booth_keeper"]
REFS["stalls"] = ["stall_rune_trader", "stall_tower_architect", "stall_gambler"]
REFS["stall_packer"] = ["castle5_booth_packer"]
for _u in [u for u in UNITS if u.startswith("camp_")]:
    REFS[_u] = [_u]

# the user (9 Dec 2026): "the sizes in the references are off — the castle as big as a house, the tribe as big as one
# house; let the models fix that". The reference gives the LOOK; the size comes from the game.
SCALE = ("SCALE RULE: the reference picture shows the LOOK only — its sizes are WRONG (every object was drawn at the same "
         "size). Keep this piece's footprint (w x d, unchanged) and keep its height in proportion to the game world: "
         "the player's castle is by far the biggest and tallest building; temple and mine wings are about half the "
         "castle's height; houses are small one- or two-storey homes (about a third of the castle); merchant booths and "
         "stalls are low, human-sized; a tribe village is a group of SMALL huts, each hut smaller than a house; camp "
         "tents are human-sized, the command tent is the biggest tent; a runestone is a tall narrow stone, an altar a "
         "low wide plaza. Scale the reference's details down to fit; never copy its proportions blindly.")

VISION = ["opencode/muse-ember-1.1-free", "openrouter/meta/muse-ember-1.1:free", "opencode-go/muse-ember-1.1-free",
          "opencode/subq-savant-1.4-free", "opencode-go/subq-savant-1.4-free", "opencode/nemotron-3.5-super-vl-free",
          "openrouter/nvidia/nemotron-3.5-super-vl:free", "openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free",
          "openrouter/particle-ai/particle-1:free", "opencode/hy4-flash-free"]
CODERS = ["opencode/muse-ember-1.1-free", "opencode-go/beam-contributor", "opencode-go/iceman-contributor-free", "openrouter/meta/muse-ember-1.1:free", "opencode-go/muse-ember-1.1-free",
          "opencode/subq-savant-1.4-free", "opencode/deepseek-v4.1-flash-free", "opencode/mimo-v2.6-flash-free",
          "opencode/seaglass-alpha-free", "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free", "openrouter/particle-ai/particle-1:free"]

GAME = ("Game: RuneCraft, a bright fantasy voxel tower defence seen from a FIXED 45-degree diagonal camera; a structure "
        "is ~150-300 px on screen. Style rules (binding): chunky 4-voxel cells, a few big readable blocks, the fixed "
        "palette in big colour blocks, baked light; symmetric where it is a building; NO cone roofs, NO thin shafts or "
        "poles thinner than a cell (except small posts), NO stripes, NO one-sided clutter, NO sub-cell noise.")
FAMILY = {
    "castle5.py": "The player's castle family: cream stone walls, marble cornices, stepped royal-blue roofs, gold accents, "
                  "cyan rune magic; it must look like one noble, warm castle town.",
    "castle5_court.py": "Castle town pieces that stand beside the player's castle (same family: cream stone, marble "
                        "cornices, stepped royal-blue roofs, gold accents). They must feel part of the castle.",
    "structures_v2.py": "World structures and merchant stalls found on the map: weathered stone, timber, cloth awnings, "
                        "moss, rune light; friendly fantasy landmarks, chunky and readable.",
    "camp_v6.py": "Enemy war-camp kit: dark weathered timber, crimson war-cloth, cream canvas, black iron, earth berms; "
                  "menacing but chunky and readable.",
}


# ------------------------------------------------------------------ blocks

def _block_span(src: str, spec) -> tuple[int, int]:
    """0-based [start, end) line span of a unit's code block in `src`."""
    tree = ast.parse(src)
    kind, what = spec
    spans = []
    for node in tree.body:
        if kind == "def" and isinstance(node, ast.FunctionDef) and node.name == what:
            spans.append((node.lineno - 1 - len(node.decorator_list), node.end_lineno))
        if kind == "names":
            for w in what:
                if w.startswith("S:"):
                    if isinstance(node, ast.Expr) and isinstance(node.value, ast.Call) and getattr(node.value.func, "id", "") == "S" \
                            and node.value.args and isinstance(node.value.args[0], ast.Constant) and node.value.args[0].value == w[2:]:
                        spans.append((node.lineno - 1, node.end_lineno))
                elif isinstance(node, ast.Assign) and any(getattr(t, "id", "") == w for t in node.targets):
                    spans.append((node.lineno - 1, node.end_lineno))
                elif isinstance(node, ast.FunctionDef) and node.name == w:
                    spans.append((node.lineno - 1, node.end_lineno))
            if isinstance(node, ast.For) and "_booth" in what and "castle5_booth_" in ast.get_source_segment(src, node):
                spans.append((node.lineno - 1, node.end_lineno))
    if not spans:
        raise KeyError(f"block {spec} not found")
    return min(a for a, _ in spans), max(b for _, b in spans)


def get_block(unit: str) -> str:
    f, _, spec = UNITS[unit]
    src = (DESIGNS / f).read_text()
    a, b = _block_span(src, spec)
    return "\n".join(src.splitlines()[a:b])


def put_block(unit: str, code: str) -> None:
    f, _, spec = UNITS[unit]
    p = DESIGNS / f
    lines = p.read_text().splitlines()
    a, b = _block_span("\n".join(lines), spec)
    p.write_text("\n".join(lines[:a] + code.rstrip("\n").splitlines() + lines[b:]) + "\n")


# ------------------------------------------------------------------ render / check

RUNNER = r'''
import importlib.util, json, sys
from pathlib import Path
designs, f, out, ids = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3]), json.loads(sys.argv[4])
sys.path.insert(0, str(designs))
sys.path.append(str(designs.parents[2] / "production/units/pipeline"))   # vox_preview & co (read-only)
sys.path.append(str(designs.parents[2] / "production/tileset/pipeline"))  # voxcore (structures_v2)
spec = importlib.util.spec_from_file_location(f[:-3], designs / f)
m = importlib.util.module_from_spec(spec); sys.modules[f[:-3]] = m; spec.loader.exec_module(m)
if f == "camp_v6.py":
    ms = m.models()
    sizes = {k: list(ms[k].shape) for k in ids}
    m.sheet(out, ids=ids)
elif f == "structures_v2.py":
    from vox_preview import render as vrender
    from PIL import Image
    ims, sizes = [], {}
    for k in ids:
        v = m.MODELS2[k]()
        if not v.any(): raise SystemExit("EMPTY " + k)
        zs = v.any(axis=(0, 1)).nonzero()[0]
        sizes[k] = [int(v.shape[0]), int(v.shape[1]), int(zs.max()) + 1]
        pal = [(0, 0, 0, 0)] + list(m.TB.palette())                  # .vox indices start at 1
        ims.append(vrender(v, pal, s=2))
        ims.append(vrender(v[::-1, ::-1], pal, s=2))                  # the opposite corner
    W = sum(i.width + 8 for i in ims); H = max(i.height for i in ims)
    img = Image.new("RGBA", (W, H), (110, 160, 90, 255)); x = 0
    for i in ims:
        img.alpha_composite(i, (x, H - i.height)); x += i.width + 8
    img.save(out)
else:
    import sforge
    D = getattr(m, "D", None) or sys.modules["castle5"].D
    errs = []
    for k in ids:
        errs += [e for e in sforge.check(D[k]) if "thin" not in e]
    if errs: raise SystemExit("CHECK " + "; ".join(errs)[:400])
    sizes = {k: [D[k]["w"], D[k]["d"]] + sorted({str(p.get("g")) for p in D[k]["parts"] if p.get("g")}) for k in ids}
    sforge.sheet([D[k] for k in ids], out, px=3, cols=len(ids))
print("SIZES " + json.dumps(sizes))
'''


EXPORT_RUNNER = r'''
import importlib.util, json, sys
from pathlib import Path
designs, f, out, ids = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3]), json.loads(sys.argv[4])
sys.path.insert(0, str(designs))
sys.path.append(str(designs.parents[2] / "production/units/pipeline"))
spec = importlib.util.spec_from_file_location(f[:-3], designs / f)
m = importlib.util.module_from_spec(spec); sys.modules[f[:-3]] = m; spec.loader.exec_module(m)
C = sys.modules["castle5"]
D = getattr(m, "D", None) or C.D
import sforge, vox_opt as VO
from install_all import resample_even
out.mkdir(parents=True, exist_ok=True)
vox = out / "_vox"
import shutil
if vox.exists(): shutil.rmtree(vox)
sforge.export([D[k] for k in ids], vox)
meta_src = json.loads((vox / "meta.json").read_text())["models"]
meta_p = out / "structures_meta.json"
meta = json.loads(meta_p.read_text()) if meta_p.exists() else {"models": {}}
for name in ids:
    g, pal, _ = VO.load_vox_grid(vox / f"{name}.vox", kind="prop", rot_y_deg=0)
    g, eff = resample_even(g, 1.0)
    v, n, uv, idx, atlas = C._mesh_atlas_no_ground_bottom(g, pal, (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0), drop_bottom=True)
    VO.write_glb_atlas(out / f"{name}.glb", name, v, n, uv, idx, atlas)
    parts = []
    for pt in meta_src[name].get("parts", []):
        if pt["name"] == "static": continue
        pg, ppal, _ = VO.load_vox_grid(vox / f"{pt['file']}.vox", kind="prop", rot_y_deg=0)
        pg, _ = resample_even(pg, eff)
        qg, qpal = VO.quantize_palette(pg, ppal, 40.0)
        pv, pn, pc, pi = VO.mesh_voxel_grid(qg, qpal, (pg.shape[0] / 2.0, pg.shape[1] / 2.0, 0.0))
        pfile = f"{name}_{pt['name']}"
        VO.write_glb(out / f"{pfile}.glb", pfile, pv, pn, pc, pi)
        e = {"name": pt["name"], "file": pfile, "x": round(pt["x"] / 0.04) * 0.04, "y": round(pt["y"] / 0.04) * 0.04,
             "z": round(pt["z"] / 0.04) * 0.04}
        for k in ("spin", "bob", "beat", "slam", "swing", "sweep", "phase"):
            if k in pt: e[k] = pt[k]
        parts.append(e)
    meta["models"][name] = {"parts": parts}
meta_p.write_text(json.dumps(meta, indent=1))
print("EXPORTED", ids)
'''


def export_glbs(unit: str, out: Path) -> None:
    """The unit's pieces as game GLBs (+ moving parts and their structures_meta entries) into `out` — never assets/."""
    f, ids, _ = UNITS[unit]
    runner = LOOP / "_export.py"
    runner.write_text(EXPORT_RUNNER)
    r = subprocess.run([sys.executable, str(runner), str(DESIGNS), f, str(out), json.dumps(ids)], cwd=str(LOOP),
                       capture_output=True, text=True, timeout=600)
    if r.returncode != 0:
        raise RuntimeError((r.stdout + r.stderr).strip()[-600:])


INGAME = ("castle5.py", "castle5_court.py")
GLB_CUR = LOOP / "glb/current"
GLB_CAND = LOOP / "glb/cand"


def ingame_shot(glb_dir: Path, out: Path) -> Path:
    """The castle court in the game camera (fixed seed, every wing owned) with the GLBs of `glb_dir` (tools/court_shot.gd)."""
    out.parent.mkdir(parents=True, exist_ok=True)
    shots = LOOP / "_shots"
    rel_glb = "res://" + str(glb_dir.relative_to(ROOT))
    env = {**__import__("os").environ}
    for k, sub in (("XDG_DATA_HOME", "xdg-data"), ("XDG_CONFIG_HOME", "xdg-config"), ("XDG_CACHE_HOME", "xdg-cache")):
        env[k] = str(ROOT / "tests/artifacts" / sub)
    # the shared Godot lock can be held for an hour by a full test run: wait for it instead of failing the vote
    cmd = ["flock", "-w", "3600", str(ROOT / "work/locks/godot.lock"), "timeout", "300", "nice", "-n", "10", "gamescope", "--backend",
           "headless", "-w", "1920", "-h", "1080", "--", "godot", "--path", str(ROOT), "--audio-driver", "Dummy",
           "--resolution", "1920x1080", "--script", "res://tools/court_shot.gd", "--",
           str(shots.relative_to(ROOT)), "--glb", rel_glb, "--seed", "4242", "--only-close"]
    subprocess.run(cmd, cwd=str(ROOT), env=env, capture_output=True, text=True, timeout=4000)
    src = shots / "02_court_close.png"
    if not src.exists():
        raise RuntimeError("in-game capture failed")
    img = Image.open(src).convert("RGB").crop((240, 40, 1680, 1040)).resize((1152, 800))   # the castle court
    img.save(out)
    src.unlink()
    return out


def judge_pair(unit: str, pair: Path, prompt: str, tag: str) -> list:
    votes = []
    for _ in range(2):
        try:
            jm, verdict = ask(VISION, unit + ":" + tag + str(len(votes)), prompt, pair.resolve(), avoid={v[0] for v in votes})
            votes.append((jm, str(verdict.get("better", "A")).strip().upper()[:1], str(verdict.get("why", ""))[:160]))
        except Exception as e:
            votes.append(("none", "A", str(e)[:80]))
    return votes


INGAME_JUDGE = ("Game: RuneCraft, a bright fantasy voxel tower defence. The image shows the SAME castle with its castle-town "
                "pieces (temple wing, mine wing, merchant booths, small houses, paths, lamps) in the real game camera: A "
                "(left) and B (right). Which castle court looks better IN THE GAME — reads as one connected, noble castle "
                "town, clear silhouettes at this size, good proportions next to the castle, nothing cluttered or out of "
                "style? Be strict: prefer A unless B is clearly better. "
                'Reply with ONE JSON object only: {"better": "A" or "B", "why": "one sentence"}')


def render(unit: str, out: Path) -> dict:
    f, ids, _ = UNITS[unit]
    runner = LOOP / "_render.py"
    runner.write_text(RUNNER)
    out.parent.mkdir(parents=True, exist_ok=True)
    r = subprocess.run([sys.executable, str(runner), str(DESIGNS), f, str(out), json.dumps(ids)], cwd=str(LOOP),
                       capture_output=True, text=True, timeout=300)
    if r.returncode != 0 or not out.exists():
        raise RuntimeError((r.stdout + r.stderr).strip()[-600:])
    for ln in r.stdout.splitlines():
        if ln.startswith("SIZES "):
            return json.loads(ln[6:])
    return {}


def side_by_side(a: Path, b: Path, out: Path) -> Path:
    ia, ib = Image.open(a).convert("RGB"), Image.open(b).convert("RGB")
    W, H = ia.width + ib.width + 30, max(ia.height, ib.height) + 50
    img = Image.new("RGB", (W, H), (24, 26, 32))
    img.paste(ia, (0, 50)); img.paste(ib, (ia.width + 30, 50))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", 34)
    except Exception:
        font = ImageFont.load_default()
    d.text((10, 6), "A", fill=(255, 220, 120), font=font)
    d.text((ia.width + 40, 6), "B", fill=(255, 220, 120), font=font)
    img.save(out)
    return out


# ------------------------------------------------------------------ prompts

def api_text(f: str) -> str:
    if f == "structures_v2.py":
        src = (DESIGNS / f).read_text()
        tree = ast.parse(src)
        builders = set(UNITS) | {"stall"} | {n.name for n in tree.body if isinstance(n, ast.FunctionDef)
                                              and n.name.startswith(("camp", "castle", "enemy", "temple", "mine", "ruin", "ritual"))}
        sigs, consts = [], []
        for n in tree.body:
            if isinstance(n, ast.FunctionDef) and n.name not in builders and not n.name.startswith("main"):
                doc = (ast.get_docstring(n) or "").split("\n")[0][:110]
                sigs.append(f"{n.name}({ast.unparse(n.args)})" + (f"  # {doc}" if doc else ""))
            elif isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets):
                consts += [t.id for t in n.targets if len(t.id) <= 8]
        return ("Helpers (numpy volume v[x, y, z] of uint8 palette indices, z up, +X is the FRONT; most helpers work in "
                "2-voxel cells with HALF-OPEN ranges, e.g. g2(v, x0, x1, y0, y1, z0, z1, colour); a builder makes its own "
                "v = np.zeros(...) of the SAME shape as now and returns finish(v, ...)). Available helpers:\n" +
                "\n".join(sigs[:90]) + "\nColour / constant names: " + ", ".join(sorted(set(consts))[:80]))
    if f == "camp_v6.py":
        src = (DESIGNS / f).read_text()
        a = src.index("def vol(")
        b = src.index("# ---- pieces")
        return ("Helpers (numpy volume v[x, y, z], x = front→back with the door at x = 0, z up; HALF-OPEN ranges; "
                "colours are the constants TIM, TIL, CRI, CAN, IRO, EAR, DRK, EMB, STD, STO):\n" + src[a:b])
    return ("Helpers (cell = 4 voxels; box/octo/cut ranges are INCLUSIVE cells; x = front (gate side, x = 0) → back, "
            "y across, z = height in cells; fbox uses half-cells (2-voxel units, coordinates doubled); every part can "
            "take a trailing group name for a moving part):\n"
            "box(x0,x1,y0,y1,z0,z1,colour[,group]); fbox(...same in half cells...); octo(x0,x1,y0,y1,z0,z1,colour,k) "
            "(octagon, corners cut by k); cut(x0,x1,y0,y1,z0,z1) removes; crate(x,y,z[,s]); barrel(x,y,z[,h]); "
            "lantern(x,y,z); door(x,y,z,w,h,face); blue_tower(x0,x1,y0,y1,h); wall_window(x,y,z,face) faces x+/x-/y+/y-; "
            "merlons_rect(x0,x1,y0,y1,z); ysym(parts, d_cells) mirrors parts across the Y midplane.\n"
            "Colours: stone, stone_dark, marble, slate, blue, gold, magic, wood, iron, light, ember, grass, teal, "
            "purple, red, cloth, bronze, green, sky.\n"
            "S(id, w, d, idea, anims, *parts, ground='none') registers a design of w x d cells (keep w and d unchanged).")


def critic_prompt(unit: str) -> str:
    f = UNITS[unit][0]
    return (GAME + " " + FAMILY[f] + " The image shows the piece(s) from two opposite corners. You are a RUTHLESS "
            "senior art director for a commercial release; do not be polite. Score 1-10 (5 = asset-store filler, "
            "7 = shippable, 9 = best in class). List the 3-5 WORST concrete flaws (silhouette, proportion, readability "
            "at game size, colour blocking, cheapness, what reads wrong) and for each ONE concrete construction fix in "
            "blocks/colours/positions. Reply with ONE JSON object only: "
            '{"score": n, "flaws": [{"what": "...", "fix": "..."}]}')


def coder_prompt(unit: str, block: str, critique: dict) -> str:
    f = UNITS[unit][0]
    return ("You are a senior voxel prop designer improving ONE piece of the game RuneCraft. Do not use any tools, do "
            "not read files. " + GAME + " " + FAMILY[f] + "\n\n" + api_text(f) + "\n\n"
            "CURRENT CODE BLOCK (Python; it is pasted back verbatim in place of the old block, so keep the same top-level "
            "names, the same function signature / S(...) id, w and d, and any moving-part group names and anims):\n"
            "```python\n" + block + "\n```\n\n"
            "ART DIRECTOR'S CRITIQUE:\n" + json.dumps(critique, ensure_ascii=False) + "\n\n"
            "Rewrite the block so the piece is clearly better at game size: stronger silhouette, cleaner big blocks, "
            "better proportions, richer but disciplined detail. Stay within the footprint and the style rules; use only "
            "the helpers and colours listed. Reply with ONE JSON object only: "
            '{"code": "<the complete replacement block as a JSON string>", "notes": "one sentence"}')


def judge_prompt(unit: str) -> str:
    f = UNITS[unit][0]
    return (GAME + " " + FAMILY[f] + " The image shows two versions of the same game piece: A (left) and B (right), each "
            "from two opposite corners. Which one is the better game asset at game size (silhouette, proportion, "
            "readability, colour blocking, appeal, style rules)? Be strict: prefer A unless B is clearly better. "
            # identity gate (Claude, 9 Dec 2026): round 1–6 accepted camp pieces that stopped being what they are (a
            # palisade became a block, a banner a figure, a round tent a box, a weapon rack a hut)
            f"The piece is: {unit.replace('camp_', 'war-camp ').replace('castle5_', 'castle ').replace('_', ' ')}. B MUST "
            "still be clearly and immediately that same object with A's defining features (shape type, round vs "
            "square, open vs closed, its signature props); if B turns it into a different kind of object or drops its "
            "signature feature, answer A no matter how clean B looks. "
            'Reply with ONE JSON object only: {"better": "A" or "B", "why": "one sentence"}')


# ------------------------------------------------------------------ art direction (docs/archive/design/STRUCTURE_DIRECTION.md)
# user 9 Dec 2026: "all structures look bad: you cannot tell what they are or what they are meant to say; lone
# meaningless cubes, empty spots. Give the loop's models a direction."
DIRECTION = (
    "ART DIRECTION (binding): (1) PURPOSE FIRST: the piece has ONE big hero element that says at a glance what it is "
    "and what it does (at least a third of the height, central or front, facing the camera). (2) The SILHOUETTE tells "
    "the type (round vs square, tall vs low, open vs closed), not the colour. (3) NO ORPHAN CUBES: every block belongs to "
    "a recognisable object; a lone 1-2 cell cube says nothing - make it a real object or delete it; small things (coins, "
    "candles, crystals, stones) only in groups. (4) NO EMPTY AREAS: compose the whole footprint - a path or approach "
    "leading to the hero, supporting props around it, a few natural details at the edges. (5) 2-3 SUPPORTING PROPS tell "
    "the story and relate to the hero. (6) Everything sits on something or hangs from something; nothing floats. "
    "(7) At most three main colours plus wood and stone; the glowing accent only on the hero. (8) ONE-SECOND TEST: a "
    "player who sees it for one second at game zoom can name it - if not, simplify and enlarge.")

INTENT = {
    "castle5": "the player's royal castle, the heart of the base: a ring of crenellated walls with four corner towers, "
               "a big gate facing the road, a central keep clearly taller than the towers, and the glowing cyan rune "
               "crystal floating above the keep as the hero.",
    "castle5_temple": "the castle's temple wing: a row of white columns in front of a hall, an eternal flame on the roof "
                      "as the hero, warm light from an open doorway up three steps.",
    "castle5_mine": "the castle's treasury mine: a dark timber-framed mine mouth in a stone/rock face as the hero, a "
                    "rail cart full of glowing cyan crystals and gold coming out of it, a winch.",
    "castle5_booths": "four small market booths of the castle town; each booth's goods are its hero - a forge and anvil "
                      "(smith), shelves of glowing rune cubes (rune merchant), a pile of treasure chests (chest packer), "
                      "a glowing orb on a pedestal with relics (curiosity dealer).",
    "castle5_house_a": "a small cosy one-storey town house: door, two lit windows, a chimney, a flower box.",
    "castle5_house_b": "a narrow two-storey town house with timber-framed upper floor and a small balcony.",
    "camp_gate": "the enemy camp's entrance: a heavy log gate between two palisade towers, a war banner over it.",
    "camp_wall": "a straight log palisade of sharpened stakes of uneven height bound with iron bands.",
    "camp_tower": "an enemy watchtower: a platform on four braced log legs, a ladder, a flat cloth roof, a fire basket.",
    "camp_tent_big": "a big red A-frame war tent with an open door flap and guy ropes.",
    "camp_tent_small": "a small cream A-frame tent with red trim and a bedroll in front.",
    "camp_tent_round": "a ROUND yurt: circular canvas wall, low stepped round red roof, smoke hole, a door frame.",
    "camp_command_tent": "the warlord's command pavilion, the biggest tent: a square red canopy on posts, a war-map "
                         "table under it as the hero, skull banners at the entrance.",
    "camp_fire": "a camp fire: a big fire in a ring of stones as the hero, a cooking pot on a tripod, log benches.",
    "camp_barricade": "a cheval-de-frise: crossed sharpened stakes pointing outwards on a low mound.",
    "camp_banner": "a war banner: a pole on a heavy base with a large red banner showing a white skull.",
    "camp_rack": "an OPEN weapon rack holding spears, axes and a round shield - clearly a rack, not a hut.",
    "camp_supplies": "a pile of camp supplies: stacked crates, barrels and grain sacks under a red tarp.",
    "camp_cage": "a prisoner cage of thick dark bars with a padlocked door.",
    "camp_drum": "a big round war drum on a stand with two drumsticks.",
    "camp_siege": "a catapult: a thick throwing arm with a boulder in its bucket on a wheeled frame.",
    "camp_totem": "a tall carved war totem of stacked fierce faces with horns on top.",
    "altar2": "an ancient altar of blessing: a stepped stone plaza leading up to a carved altar slab with glowing runes "
              "as the hero, two braziers with violet flames, moss.",
    "cave2": "a cave in a rocky hill (a dungeon to delve): a big dark arched mouth framed with timber as the hero, glowing "
             "crystals at the entrance, a path leading in.",
    "caravan3": "a merchant caravan: a covered wagon with a big cream canvas hood and wooden wheels as the hero, cargo "
                "crates and barrels, a small side awning stall, a lantern on a post.",
    "tribe3": "a nomad tribe's camp: two or three SMALL round huts around a fire, a carved totem, a low fence.",
    "runestone2": "a holy runestone: a tall narrow monolith with big glowing cyan rune glyphs as the hero on a stepped "
                  "base, a few floating stone fragments.",
    "stalls": "three merchant stalls; each stall's goods are its big hero prop: shelves of glowing rune cubes (rune "
              "trader), miniature towers and a blueprint (tower architect), giant dice and a wheel of fortune (gambler).",
    "stall_money_changer": "a money changer's stall: a GIANT gold balance scale on the counter as the hero, a pile of "
                           "glowing cyan mana crystals on one pan and grey stones on the other, coin stacks.",
    "stall_priest": "a travelling priest's shrine-stall: a white-and-gold canopy on stone pillars over a big stone font "
                    "of glowing healing water as the hero, candle clusters, a bell hanging from a beam.",
    "stall_blacksmith": "a blacksmith's shed: a big stone forge glowing with embers and a chimney as the hero, an "
                        "oversized anvil with a red-hot ingot in front, hammers and tongs on a rack.",
    "stall_packer": "a chest seller's stall: a pyramid of three treasure chests as the hero, the top one open and "
                    "glowing with gold, crates and sacks around.",
}


def intent(unit: str) -> str:
    return f"THIS PIECE IS: {INTENT.get(unit, unit.replace('_', ' '))} "


# ------------------------------------------------------------------ references (user sheets, 9 Dec 2026)

def ref_image(unit: str) -> Path | None:
    ids = [r for r in REFS.get(unit, []) if (REFS_DIR / f"{r}.png").exists()]
    if not ids:
        return None
    out = OUT / unit / "_ref.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    ims = [Image.open(REFS_DIR / f"{r}.png").convert("RGB") for r in ids]
    h = 420
    ims = [i.resize((max(1, int(i.width * h / i.height)), h)) for i in ims]
    img = Image.new("RGB", (sum(i.width for i in ims) + 10 * (len(ims) - 1), h), (235, 236, 240))
    x = 0
    for i in ims:
        img.paste(i, (x, 0)); x += i.width + 10
    img.save(out)
    return out


def triptych(ref: Path, a: Path, b: Path, out: Path) -> Path:
    """REFERENCE | A | B in one picture for the judges."""
    ims = [Image.open(p).convert("RGB") for p in (ref, a, b)]
    h = max(i.height for i in ims[1:])
    ims[0] = ims[0].resize((max(1, int(ims[0].width * h / ims[0].height)), h))
    W = sum(i.width for i in ims) + 60
    img = Image.new("RGB", (W, h + 50), (24, 26, 32))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", 30)
    except Exception:
        font = ImageFont.load_default()
    x = 0
    for lab, i in zip(("REFERENCE", "A", "B"), ims):
        img.paste(i, (x, 50)); d.text((x + 8, 8), lab, fill=(255, 220, 120), font=font); x += i.width + 30
    img.save(out)
    return out


def ref_desc(unit: str) -> str:
    """A vision model turns the reference into a build brief once per unit (cached): what makes it read, in blocks."""
    cache = OUT / unit / "ref_desc.json"
    if cache.exists():
        return json.loads(cache.read_text()).get("brief", "")
    ref = ref_image(unit)
    if ref is None:
        return ""
    prompt = ("You are briefing a voxel modeller. The image is a REFERENCE illustration for a voxel game piece (" +
              unit.replace("_", " ") + "). Describe, as a build brief in big blocks, everything that makes it read: "
              "overall silhouette and massing, the parts and where they sit (front/back/left/right/top), materials and "
              "exact colours per part, signature props and details worth keeping at game size, and what to leave out "
              "because it is too small. Ignore its absolute size. Reply with ONE JSON object only: "
              '{"brief": "<8-14 short sentences>"}')
    try:
        _, r = ask(VISION, unit + ":ref", prompt, ref.resolve())
        brief = str(r.get("brief", ""))
    except Exception as e:
        log({"unit": unit, "phase": "ref_desc", "error": str(e)[:200]})
        return ""
    cache.write_text(json.dumps({"brief": brief}, ensure_ascii=False, indent=1))
    return brief


def ref_critic_prompt(unit: str) -> str:
    f = UNITS[unit][0]
    return (GAME + " " + FAMILY[f] + " The image shows the REFERENCE (left: the look the art director wants) and "
            "CURRENT (right: our voxel piece from two corners). " + intent(unit) + DIRECTION + " You are a RUTHLESS art "
            "director. FIRST write in 'reads_as' what CURRENT looks like to a player in one second, without using the "
            "intent; if that is not the intended object, that is the #1 flaw. Then score how close CURRENT "
            "is to the reference's look while obeying the style rules, 1-10. List the 3-5 biggest differences that "
            "matter at game size and for each ONE concrete construction fix (blocks/colours/positions). " + SCALE +
            ' Reply with ONE JSON object only: {"score": n, "flaws": [{"what": "...", "fix": "..."}]}')


def ref_coder_prompt(unit: str, block: str, critique: dict, brief: str, notes: list) -> str:
    f = UNITS[unit][0]
    return ("You are a senior voxel prop designer rebuilding ONE piece of the game RuneCraft to match an art "
            "director's reference. Do not use any tools, do not read files. " + GAME + " " + FAMILY.get(f, "") + "\n\n" +
            api_text(f) + "\n\n" + intent(unit) + "\n\n" + DIRECTION + "\n\nREFERENCE BRIEF (what the reference picture shows):\n" + brief + "\n\n" + SCALE + "\n\n"
            "CURRENT CODE BLOCK (Python; it is pasted back verbatim in place of the old block, so keep the same top-level "
            "names, the same function signature / S(...) id, w and d, and any moving-part group names and anims):\n"
            "```python\n" + block + "\n```\n\nART DIRECTOR'S CRITIQUE (current vs reference):\n" +
            json.dumps(critique, ensure_ascii=False) + "\n\n" +
            ("WHAT THE JUDGES SAID ABOUT EARLIER ATTEMPTS (learn from it):\n- " + "\n- ".join(notes[-6:]) + "\n\n" if notes else "") +
            "Rewrite the block so the piece looks like the reference at game size, within the footprint, the scale rule "
            "and the style rules; use only the helpers and colours available in the code. Reply with ONE JSON object "
            'only: {"code": "<the complete replacement block as a JSON string>", "notes": "one sentence"}')


def ref_judge_prompt(unit: str) -> str:
    f = UNITS[unit][0]
    return (GAME + " " + FAMILY[f] + " The image shows REFERENCE (the look the art director wants), then two voxel "
            "versions of the same piece: A (current) and B (candidate), each from two corners. " + intent(unit) +
            DIRECTION + " Which one is the better "
            "game asset that is CLOSER to the reference's look (silhouette, parts, colours, signature props) while "
            "obeying the style rules and staying readable at game size - above all, which one a player would RECOGNISE "
            "as the intended object in one second? " + SCALE + " B must still be the same kind of "
            "object. Be strict: prefer A unless B is clearly better. Reply with ONE JSON object only: "
            '{"better": "A" or "B", "why": "one sentence"}')


PARALLEL = 3          # coders per piece per round (user: "the models work in parallel and the others critique")


def ref_step(unit: str, st: dict) -> bool:
    """Reference mode: critic (ref vs current) → PARALLEL coders at once → every candidate judged by two other models
    on REFERENCE | A | B (castle pieces also in the game camera) → the best unanimous candidate is kept; the judges'
    reasons feed the next round's coders."""
    from concurrent.futures import ThreadPoolExecutor
    us = st["units"].setdefault(unit, {"accepted": 0, "tries": 0, "fails": 0})
    notes = us.setdefault("judge_notes", [])
    d = OUT / unit
    d.mkdir(parents=True, exist_ok=True)
    cur = d / "current.png"
    if not cur.exists():
        render(unit, cur)
        shutil.copy(cur, d / "original.png")
    ref = ref_image(unit)
    if ref is None:
        return step(unit, st)
    brief = ref_desc(unit)
    old_block = get_block(unit)
    try:
        cm, critique = ask(VISION, unit + ":critic", ref_critic_prompt(unit), side_by_side(ref, cur, d / "_refcur.png").resolve())
    except Exception as e:
        log({"unit": unit, "phase": "critic", "error": str(e)[:200]})
        return False
    us["tries"] += 1
    us["last_score"] = critique.get("score")

    def one(i):
        try:
            km, reply = ask(CODERS, unit + ":coder%d" % i, ref_coder_prompt(unit, old_block, critique, brief, notes), None)
            code = str(reply.get("code", ""))
            if len(code) < 40:
                raise ValueError("empty code")
            ast.parse(code)
            return km, code
        except Exception as e:
            return None, str(e)[:160]

    with ThreadPoolExecutor(PARALLEL) as ex:
        outs = list(ex.map(one, range(PARALLEL)))
    old_sizes = render(unit, d / "_before.png")
    best = None
    for i, (km, code) in enumerate(outs):
        if km is None:
            us["fails"] += 1
            log({"unit": unit, "phase": "coder", "error": code})
            continue
        cand = d / f"_cand{i}.png"
        put_block(unit, code)
        try:
            new_sizes = render(unit, cand)
            if {k: v[:2] for k, v in new_sizes.items()} != {k: v[:2] for k, v in old_sizes.items()}:
                raise RuntimeError(f"footprint changed {old_sizes} -> {new_sizes}")
            for k, v in old_sizes.items():
                lost = [x for x in v[2:] if isinstance(x, str) and x not in new_sizes.get(k, [])[2:]]
                if lost:
                    raise RuntimeError(f"moving part group(s) {lost} removed from {k}")
        except Exception as e:
            put_block(unit, old_block)
            us["fails"] += 1
            log({"unit": unit, "phase": "apply", "coder": km, "error": str(e)[:300]})
            continue
        put_block(unit, old_block)
        trip = triptych(ref, cur, cand, d / f"_trip{i}.png")
        votes = []
        for _ in range(2):
            try:
                jm, verdict = ask(VISION, unit + ":judge%d" % len(votes), ref_judge_prompt(unit), trip.resolve(),
                                  avoid={v[0] for v in votes} | {km})
                votes.append((jm, str(verdict.get("better", "A")).strip().upper()[:1], str(verdict.get("why", ""))[:160]))
            except Exception as e:
                votes.append(("none", "A", str(e)[:80]))
        for v in votes:
            if v[0] != "none":
                notes.append(f"{v[1]} ({'kept' if v[1] == 'B' else 'rejected'}): {v[2]}")
        del notes[:-12]
        nb = sum(1 for v in votes if v[1] == "B")
        log({"unit": unit, "phase": "candidate", "i": i, "coder": km, "votes": votes})
        if nb == len(votes) and (best is None or nb > best[0]):
            best = (nb, i, km, code, cand, votes)
    if best is None:
        log({"unit": unit, "phase": "reject", "critic_score": critique.get("score")})
        return True
    _, i, km, code, cand, votes = best
    put_block(unit, code)
    if UNITS[unit][0] in INGAME:                       # castle pieces: the court in the game camera decides too
        try:
            if not (GLB_CUR / "castle5_temple.glb").exists():
                put_block(unit, old_block)
                for u2, (f2, _, _) in UNITS.items():
                    if f2 in INGAME: export_glbs(u2, GLB_CUR)
                put_block(unit, code)
            cur_g = d / "ingame_current.png"
            if not cur_g.exists():
                ingame_shot(GLB_CUR, cur_g)
            if GLB_CAND.exists(): shutil.rmtree(GLB_CAND)
            shutil.copytree(GLB_CUR, GLB_CAND)
            export_glbs(unit, GLB_CAND)
            cand_g = ingame_shot(GLB_CAND, d / "_ingame_cand.png")
            gvotes = judge_pair(unit, side_by_side(cur_g, cand_g, d / "_ingame_pair.png"), INGAME_JUDGE, "game")
            votes = votes + [("in-game " + v[0], v[1], v[2]) for v in gvotes]
        except Exception as e:
            votes.append(("in-game", "A", str(e)[:160]))
        if not all(v[1] == "B" for v in votes):
            put_block(unit, old_block)
            log({"unit": unit, "phase": "reject_ingame", "coder": km, "votes": votes})
            return True
    us["accepted"] += 1
    n = us["accepted"]
    shutil.copy(cand, d / f"v{n:02d}.png")
    shutil.copy(cand, cur)
    (d / f"v{n:02d}.py.txt").write_text(code)
    if UNITS[unit][0] in INGAME and GLB_CAND.exists():
        shutil.rmtree(GLB_CUR); shutil.copytree(GLB_CAND, GLB_CUR)
        for other in OUT.glob("*/ingame_current.png"): other.unlink()
        if (d / "_ingame_cand.png").exists(): shutil.copy(d / "_ingame_cand.png", d / f"v{n:02d}_ingame.png")
    log({"unit": unit, "phase": "accept", "v": n, "coder": km, "critic_score": critique.get("score"), "votes": votes})
    return True


# ------------------------------------------------------------------ loop

def log(row: dict) -> None:
    row["t"] = time.strftime("%Y-%m-%d %H:%M:%S")
    with LOG.open("a") as fh:
        fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(json.dumps(row, ensure_ascii=False)[:300], flush=True)


def load_state() -> dict:
    return json.loads(STATE.read_text()) if STATE.exists() else {"round": 0, "units": {}}


def save_state(st: dict) -> None:
    STATE.write_text(json.dumps(st, indent=1))


def step(unit: str, st: dict) -> bool:
    us = st["units"].setdefault(unit, {"accepted": 0, "tries": 0, "fails": 0})
    d = OUT / unit
    d.mkdir(parents=True, exist_ok=True)
    cur = d / "current.png"
    if not cur.exists():
        render(unit, cur)
        shutil.copy(cur, d / "original.png")
    old_block = get_block(unit)
    try:
        cm, critique = ask(VISION, unit + ":critic", critic_prompt(unit), cur.resolve())
    except Exception as e:
        log({"unit": unit, "phase": "critic", "error": str(e)[:200]})
        return False
    us["tries"] += 1
    us["last_score"] = critique.get("score")
    try:
        km, reply = ask(CODERS, unit + ":coder", coder_prompt(unit, old_block, critique), None)
        code = str(reply.get("code", ""))
        if len(code) < 40:
            raise ValueError("empty code")
        ast.parse(code)
    except Exception as e:
        us["fails"] += 1
        log({"unit": unit, "phase": "coder", "error": str(e)[:200]})
        return False
    old_sizes = render(unit, d / "_before.png")
    put_block(unit, code)
    cand = d / "_cand.png"
    try:
        new_sizes = render(unit, cand)
        if {k: v[:2] for k, v in new_sizes.items()} != {k: v[:2] for k, v in old_sizes.items()}:
            raise RuntimeError(f"footprint changed {old_sizes} -> {new_sizes}")
        for k, v in old_sizes.items():                 # moving parts (flame, crystal, rune…) must survive
            lost = [x for x in v[2:] if isinstance(x, str) and x not in new_sizes.get(k, [])[2:]]
            if lost:
                raise RuntimeError(f"moving part group(s) {lost} removed from {k}")
    except Exception as e:
        put_block(unit, old_block)
        us["fails"] += 1
        log({"unit": unit, "phase": "apply", "coder": km, "error": str(e)[:300]})
        return True
    pair = side_by_side(cur, cand, d / "_pair.png")
    votes = []
    for _ in range(2):
        try:
            jm, verdict = ask(VISION, unit + ":judge%d" % len(votes), judge_prompt(unit), pair.resolve(),
                                    avoid={v[0] for v in votes})
            votes.append((jm, str(verdict.get("better", "A")).strip().upper()[:1], str(verdict.get("why", ""))[:160]))
        except Exception as e:
            votes.append(("none", "A", str(e)[:80]))
    if all(v[1] == "B" for v in votes) and UNITS[unit][0] in INGAME:
        try:                                  # user 9 Dec: the castle pieces are judged in the game camera too
            if not (GLB_CUR / "castle5_temple.glb").exists():
                put_block(unit, old_block)
                for u2, (f2, _, _) in UNITS.items():
                    if f2 in INGAME: export_glbs(u2, GLB_CUR)
                put_block(unit, code)
            cur_g = d / "ingame_current.png"
            if not cur_g.exists():
                ingame_shot(GLB_CUR, cur_g)
            if GLB_CAND.exists(): shutil.rmtree(GLB_CAND)
            shutil.copytree(GLB_CUR, GLB_CAND)
            export_glbs(unit, GLB_CAND)
            cand_g = ingame_shot(GLB_CAND, d / "_ingame_cand.png")
            gpair = side_by_side(cur_g, cand_g, d / "_ingame_pair.png")
            gvotes = judge_pair(unit, gpair, INGAME_JUDGE, "game")
            votes = votes + [("in-game " + v[0], v[1], v[2]) for v in gvotes]
        except Exception as e:
            votes.append(("in-game", "A", str(e)[:160]))
    if all(v[1] == "B" for v in votes):
        us["accepted"] += 1
        n = us["accepted"]
        shutil.copy(cand, d / f"v{n:02d}.png")
        shutil.copy(cand, cur)
        (d / f"v{n:02d}.py.txt").write_text(code)
        if UNITS[unit][0] in INGAME and GLB_CAND.exists():
            shutil.rmtree(GLB_CUR); shutil.copytree(GLB_CAND, GLB_CUR)
            for other in OUT.glob("*/ingame_current.png"): other.unlink()       # every castle unit's baseline changed
            if (d / "_ingame_cand.png").exists(): shutil.copy(d / "_ingame_cand.png", d / f"v{n:02d}_ingame.png")
        log({"unit": unit, "phase": "accept", "v": n, "coder": km, "critic_score": critique.get("score"),
             "notes": str(reply.get("notes", ""))[:200], "votes": votes})
        return True
    else:
        put_block(unit, old_block)
        log({"unit": unit, "phase": "reject", "coder": km, "critic_score": critique.get("score"), "votes": votes})
    return True


def run(hours: float, only: list[str]) -> None:
    st = load_state()
    end = time.time() + hours * 3600
    units = [u for u in UNITS if not only or any(o in u for o in only)]
    while time.time() < end:
        st["round"] += 1
        log({"phase": "round", "round": st["round"], "units": len(units)})
        answered = 0
        for u in units:
            if time.time() >= end:
                break
            try:
                answered += 1 if ref_step(u, st) else 0
            except RuntimeError as e:
                log({"unit": u, "phase": "stop", "error": str(e)[:200]})
                if "out of quota" in str(e):
                    save_state(st)
                    return
            save_state(st)
        if answered == 0:
            time.sleep(120)                   # no model answered this round: never spin


def setup() -> None:
    DESIGNS.mkdir(parents=True, exist_ok=True)
    for name, src in SOURCES.items():
        if not (DESIGNS / name).exists():
            shutil.copy(src, DESIGNS / name)
    for u in UNITS:
        get_block(u)                          # every block resolves
    print("units:", len(UNITS))


def report() -> None:
    st = load_state()
    lines = ["# Model loop — summary", "", f"rounds: {st['round']}", "",
             "| unit | accepted | tries | fails | last critic score |", "|---|---|---|---|---|"]
    for u, s in st["units"].items():
        lines.append(f"| {u} | {s['accepted']} | {s['tries']} | {s['fails']} | {s.get('last_score')} |")
    (LOOP / "summary.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["setup", "run", "report"])
    ap.add_argument("--hours", type=float, default=3.0)
    ap.add_argument("--only", nargs="*", default=[])
    a = ap.parse_args()
    {"setup": setup, "run": lambda: run(a.hours, a.only), "report": report}[a.cmd]()

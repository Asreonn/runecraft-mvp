"""Apply the merged structure critiques with Muse Ember (user, 10 Dec 2026: "apply the critiques to these models with
Muse Ember, carefully — edit them, do not rebuild them from scratch (except the castle mine, which is new)").

Each module gets its own cage folder work/struct_review/edit/<module>/ (glb_vox.py, voxedit.py, the installed GLB, its
merged edit list and review image). Muse Ember runs inside tools/oc_cage.sh, writes work/<module>.py, runs it and saves
out/<module>.glb + out/<module>.png + out/notes.md. Claude checks the change share and the in-game render, then installs.

    python3 tools/struct_apply.py run [--jobs 3] [--only a,b]   # every module that has an edit list
    python3 tools/struct_apply.py mine                           # the castle mine, from scratch
    python3 tools/struct_apply.py status
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import struct_review as SR  # noqa: E402

W = ROOT / "work/struct_review"
EDIT = W / "edit"
MUSE = ["opencode-go/muse-ember-1.1-free", "opencode/muse-ember-1.1-free"]
MAX_CHANGE = 0.30

API = (ROOT / "tools/voxedit.py").read_text().split('"""')[1]

EDIT_PROMPT = """You are a careful voxel artist editing ONE existing structure model of the game RuneCraft (bright fantasy
voxel tower defence, fixed 45-degree diagonal camera). THIS STRUCTURE IS: {intent}

Files here: models/{m}.glb (the installed model), renders/{m}.png (how it looks in the game now, two opposite corners),
edits/{m}.md (independent free-model reviews of it), voxedit.py (your editing API).

voxedit API:
{api}

TASK: apply the review findings in edits/{m}.md to the model, carefully: only issues both general reviewers report,
or that you clearly verify yourself in the preview / components(); first write work/plan.md listing the issues you
will fix and the ones you reject (and why).
1. Start with a python script work/inspect.py: load the model, print info() and components(), find() the colours of the
   parts the edits mention, save a preview work/before.png and LOOK at it to locate every part by coordinates.
2. Write work/{m}.py that loads models/{m}.glb, applies ONLY the listed edits with the smallest changes that fix them,
   then saves out/{m}.glb and out/{m}.png. Run it (python3 work/{m}.py) and LOOK at out/{m}.png; fix and rerun until
   the edits are done and nothing else broke.
RULES: do NOT rebuild or restyle the model; keep every part that is not mentioned exactly as it is; keep the footprint
(x and z size) — only grow_up() if an edit needs more height; reuse the model's own colours (info() lists them) for new
voxels; nothing may float — every new part rests on or attaches to something; chunky readable shapes (2+ voxels
thick), no single-voxel noise; change well under 25% of the voxels. If an edit is unclear or would need a rebuild,
skip it.
3. Write out/notes.md: each edit -> done / skipped (why), and the final changed % printed by save().
Work only in this folder."""

MINE_PROMPT = """You are a voxel artist building ONE new structure model for the game RuneCraft (bright fantasy voxel
tower defence, fixed 45-degree diagonal camera, a structure is ~150-300 px on screen).

THE PIECE: the castle's treasury MINE, a wing that stands next to the player's castle (same castle family: cream stone
walls, marble trims, royal-blue roof accents, gold, cyan rune magic). It must read in one second as a MINE: a big dark
mine mouth with a heavy timber frame cut into a rocky stone outcrop is the hero (front, facing the camera side x=0); a
rail track coming out of the mouth with a mine cart full of glowing cyan crystals and gold nuggets; a wooden winch or
headframe on top of the rock; a few crystal clusters growing from the rock; a lantern by the entrance. The castle
family colours must tie it to the castle (cream stone base course / marble trim around the mouth, a small blue banner
or roof on the winch, gold accents).

Files here: renders/castle5_mine_old.png (the OLD mine — the user wants a new one, do not copy it),
renders/family_castle.png (the castle family it must match), colours.txt (the castle family's own colours: use them),
voxedit.py (your API).

voxedit API:
{api}

BUILD IT FROM SCRATCH with m = voxedit.empty(84, 52, 80) (x 84, up 52, z 80 voxels = the old mine's footprint; one voxel
= 0.04 units; the castle is about 80 voxels tall, so keep this wing at most ~50 voxels tall). Write work/castle5_mine.py
that builds it with box()/carve()/paint(), saves out/castle5_mine.glb and out/castle5_mine.png; run it and LOOK at the
preview; improve it over several passes. RULES: chunky shapes (blocks of 4+ voxels, nothing thinner than 2 voxels),
nothing floats (components() must show no FLOATING parts), the whole footprint composed (rock mass at the back, the
mouth and rails in front, a small cobbled apron), at most four main colours plus wood and stone, the cyan glow only on
the crystals. Write out/notes.md describing the parts and their coordinates. Work only in this folder."""


def _prep(m: str, mine: bool = False) -> Path:
    d = EDIT / (m if not mine else "castle5_mine_new")
    for sub in ("models", "renders", "edits", "work", "out"):
        (d / sub).mkdir(parents=True, exist_ok=True)
    shutil.copy(ROOT / "tools/glb_vox.py", d)
    shutil.copy(ROOT / "tools/voxedit.py", d)
    if mine:
        shutil.copy(SR.CAGE / "renders/castle5_mine.png", d / "renders/castle5_mine_old.png")
        shutil.copy(SR.CAGE / "renders/family_castle.png", d / "renders/family_castle.png")
        sys.path.insert(0, str(d))
        import voxedit as ve  # noqa: E402
        cols = []
        for src in ("castle5", "castle5_temple", "castle5_booth_smith"):
            cols += [c for c, _ in ve.load(str(ROOT / f"assets/props/v2/{src}.glb")).colours(10)]
        (d / "colours.txt").write_text("castle family colours (most used first):\n" + "\n".join(dict.fromkeys(cols)) + "\n")
    else:
        shutil.copy(ROOT / f"assets/props/v2/{m}.glb", d / f"models/{m}.glb")
        shutil.copy(SR.CAGE / f"renders/{m}.png", d / f"renders/{m}.png")
        # the reviews themselves (two general reviews, plus the area reviews written before the quota ran out)
        revs = sorted((SR.CAGE / "reviews" / m).glob("*.md"))
        body = [f"# Reviews of {m} ({len(revs)} independent free-model reviews)\n",
                "Apply an issue when BOTH general reviewers (or several reviews) report it, or when you can clearly "
                "verify it yourself in the preview / components() (for example a FLOATING part). Ignore claims you "
                "cannot see; free reviewers sometimes hallucinate.\n"]
        for r in revs:
            body.append(f"\n## {r.stem}\n" + r.read_text())
        (d / f"edits/{m}.md").write_text("\n".join(body))
    return d


def _run(d: Path, prompt: str, out_glb: Path) -> bool:
    for model in MUSE:
        t0 = time.time()
        try:
            r = subprocess.run([str(SR.CAGE_SH), str(d), str(W / "cfg_edit"), model, prompt], capture_output=True,
                               text=True, timeout=3600)
            (d / "transcript.txt").write_text(r.stdout[-200000:] + "\n--- stderr ---\n" + r.stderr[-20000:])
        except subprocess.TimeoutExpired:
            pass
        SR.log({"apply": d.name, "model": model, "ok": out_glb.exists(), "s": round(time.time() - t0)})
        if out_glb.exists():
            return True
    return False


def apply_one(m: str) -> None:
    d = EDIT / m
    if (d / f"out/{m}.glb").exists():
        return
    d = _prep(m)
    prompt = EDIT_PROMPT.format(m=m, intent=SR.MODULES[m][1], api=API)
    _run(d, prompt, d / f"out/{m}.glb")


def cmd_run(jobs: int, only: list[str]) -> None:
    mods = [m for m in SR.MODULES if m != "castle5_mine"
            and len(list((SR.CAGE / "reviews" / m).glob("general__*.md"))) >= 2 and (not only or m in only)]
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        list(ex.map(apply_one, mods))
    cmd_status()


def cmd_mine() -> None:
    d = _prep("castle5_mine", mine=True)
    _run(d, MINE_PROMPT.format(api=API), d / "out/castle5_mine.glb")
    cmd_status()


def change_share(m: str) -> float | None:
    out = EDIT / m / f"out/{m}.glb"
    if not out.exists():
        return None
    import glb_vox
    import numpy as np
    a = glb_vox.load(str(ROOT / f"assets/props/v2/{m}.glb"))
    b = glb_vox.load(str(out))
    X, Y, Z = (min(p, q) for p, q in zip(a.solid.shape, b.solid.shape))
    sa, sb = a.solid[:X, :Y, :Z], b.solid[:X, :Y, :Z]
    extra = int(b.solid.sum() - sb.sum())
    diff = int((sa ^ sb).sum()) + extra
    both = sa & sb
    ca = np.nan_to_num(a.face[:X, :Y, :Z], nan=-1)
    cb = np.nan_to_num(b.face[:X, :Y, :Z], nan=-1)
    recol = int((both & ~np.all(np.isclose(ca, cb, atol=0.02), axis=(-1, -2))).sum())
    return (diff + recol) / max(1, int(a.solid.sum()))


def cmd_status() -> None:
    rows = {}
    for d in sorted(EDIT.glob("*")) if EDIT.exists() else []:
        m = d.name
        glb = d / "out" / f"{'castle5_mine' if m == 'castle5_mine_new' else m}.glb"
        rows[m] = {"done": glb.exists()}
        if glb.exists() and m != "castle5_mine_new":
            share = change_share(m)
            rows[m]["changed"] = round(share * 100, 1)
            rows[m]["accept_size"] = share <= MAX_CHANGE
    print(json.dumps(rows, indent=1))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "mine", "status"])
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    only = [s for s in a.only.split(",") if s]
    {"run": lambda: cmd_run(a.jobs, only), "mine": cmd_mine, "status": cmd_status}[a.cmd]()


if __name__ == "__main__":
    sys.exit(main())

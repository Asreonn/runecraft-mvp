"""Muse Ember implements refactor-plan batches in isolated copies (user, 11 Dec 2026: "if you think no more research is
needed, have it implemented"). Each batch has its own cage work/refactor_impl/b<N>/cage/ with a writable text copy of
the game (game/), the plan (inputs/REFACTOR_PLAN_v2.md) and the binary asset list. Muse edits only its copy; Claude
diffs it against work/refactor_impl/base_game, reviews, applies to the live tree and runs the tests. Deletions outside
the copy (binary assets, work/, _build/) are only LISTED by Muse (reports/delete_list.txt).

    python3 tools/muse_impl.py run 2,3,4 [--jobs 3]
    python3 tools/muse_impl.py status 2,3,4
"""
import argparse
import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/refactor_impl"
CFG = ROOT / "work/effect_muse/cfg"
MODEL = "opencode-go/muse-ember-1.1-free#max"

PROMPT = """You are the IMPLEMENTER of batch {b} of a reviewed refactor plan for the Godot 4 game RuneCraft. The plan
(inputs/REFACTOR_PLAN_v2.md, section "## Batch {b}") is already verified: implement it, carefully and completely.
./game is a WRITABLE text copy of the game (code, data, docs, tests, tools, rules/python, production scripts; binary
assets are not in it — inputs/assets_files.txt lists them). Read game/CLAUDE.md and game/AGENTS.md first.

RULES
- Change ONLY files inside ./game, and only what batch {b} items say. Do not touch items of other batches, gated /
  human-decision items (Batch 6, Batch 7, anything marked gated / NEEDS-CLAUDE / human decision), the never-delete
  guard list (plan §0), saves/migrations, map generators or generator flags.
- Before each item re-check its precondition in the code (references still zero, line still there). If it no longer
  holds, skip it and say why. Never delete something that still has a reference you can find.
- Do NOT edit game/TODO.md; list proposed TODO status changes in your report instead.
- When you delete a .gd / .gdshader file also delete its .uid / .import twin if present in ./game (list it otherwise).
- Deletions you cannot do inside ./game (binary assets, files under work/, _build/, production/exports …): write them
  to reports/delete_list.txt, one path per line, relative to the project root, with ` # <item id> <evidence>`.
- After code removals, update references in docs that point at removed files (docs/CODEMAP.md is regenerated later by
  Claude: do not hand-edit it).
- You cannot run tests. Be conservative; GDScript must still parse (no dangling references, no unused preloads you
  broke). Keep edits minimal and in the project's style.
REPORT: reports/impl_b{b}.md — table: item id | done / skipped (why) | files changed | tests Claude should run.
End with the line: REPORT COMPLETE"""


SIMPLE = """You are the IMPLEMENTER of the SIMPLEST items of a reviewed refactor plan for the Godot 4 game RuneCraft
(inputs/REFACTOR_PLAN_v2.md, Batches 3 and 4 only; inputs/unverified.md says which plan claims were refuted — skip
those). ./game is a WRITABLE text copy of the game. Read game/CLAUDE.md and game/AGENTS.md first.
Implement ONLY items that are ALL of: (a) a pure deletion, move, or removal of dead / redundant lines; (b) zero live
references, re-checked by you now with grep (show the pattern and result in the report); (c) about 20 changed lines or
fewer per item; (d) not touching any of these files (another agent is changing them): scripts/combat*.gd,
scripts/v3_artifacts.gd, scripts/artifacts.gd, scripts/artifact_effects.gd, scripts/meta/*, scripts/bazaar_v3.gd,
scripts/merchants*.gd, scripts/events.gd, scripts/structures.gd, scripts/game.gd, scripts/support/*, scripts/bodies.gd,
scripts/tower.gd, scripts/minis.gd, scripts/locale/*, data/artifacts_v3.json, data/meta/*, rules/python/*,
scripts/world/*, data/map_v3.json; (e) not gated / human-decision / save-related / generator-related. Everything else:
skip it and say why in one line.
Binary assets are not in ./game (inputs/assets_files.txt lists them): put deletions of binary files you verified
unreferenced into reports/delete_list.txt (`path # item id, grep pattern → 0 hits`). When you delete a .gd/.gdshader,
also delete its .uid twin if present. Do NOT edit game/TODO.md or docs/CODEMAP.md. You cannot run tests: be strict.
REPORT: reports/impl_simple.md — table: item id | done / skipped (why) | files changed | grep evidence | tests to run.
End with the line: REPORT COMPLETE"""


def done(b) -> bool:
    p = W / ("simple/cage/reports/impl_simple.md" if b == "simple" else f"b{b}/cage/reports/impl_b{b}.md")
    return p.exists() and "REPORT COMPLETE" in p.read_text(errors="ignore")


def run_one(b) -> None:
    if done(b):
        return
    cage = W / ("simple/cage" if b == "simple" else f"b{b}/cage")
    t0 = time.time()
    try:
        r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(cage), str(CFG), MODEL, SIMPLE if b == "simple" else PROMPT.format(b=b)],
                           capture_output=True, text=True, timeout=10800)
        (cage.parent / "transcript.txt").write_text(r.stdout[-200000:] + "\n--- stderr ---\n" + r.stderr[-10000:])
        rc = r.returncode
    except subprocess.TimeoutExpired:
        rc = "timeout"
    with open(W / "log.jsonl", "a") as f:
        f.write(json.dumps({"job": f"impl_b{b}", "rc": rc, "s": round(time.time() - t0), "done": done(b),
                            "t": time.strftime("%H:%M:%S")}) + "\n")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "status"])
    ap.add_argument("batches")
    ap.add_argument("--jobs", type=int, default=3)
    a = ap.parse_args()
    bs = [x if x == "simple" else int(x) for x in a.batches.split(",")]
    if a.cmd == "run":
        with ThreadPoolExecutor(max_workers=a.jobs) as ex:
            list(ex.map(run_one, bs))
    for b in bs:
        print(f"impl_b{b}: {'done' if done(b) else '-'}")


if __name__ == "__main__":
    sys.exit(main())

"""Muse Ember round 3 (user, 11 Dec 2026: "give Muse more work while we wait for GPT, run it full"). Review-only jobs
in the cage work/muse_r3/cage/ (game/ = live text copy after the 11 Dec merge, inputs/, reports/):
  code_review_1..4  — bug hunt in the merged review_fixes patch (inputs/review_fixes_partN.diff)
  ok_check_1..6     — second opinion on the effect-audit items the first reviewer marked OK (inputs/ok_group_N.md)
  claude_changes    — review of Claude's own 10–11 Dec changes (inputs/claude_changes.md)

    python3 tools/muse_round3.py run [--jobs 8]
    python3 tools/muse_round3.py status
"""
import argparse
import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/muse_r3"
CAGE = W / "cage"
CFG = ROOT / "work/effect_muse/cfg"
MODEL = "opencode-go/muse-ember-1.1-free"

HEAD = """A READ-ONLY text copy of the Godot 4 game RuneCraft (tower-defence roguelite; runes crafted into towers) is in
./game. Read game/CLAUDE.md, then game/docs/CODEMAP.md. game/docs/DECISIONS.md is the binding design record.
RULES: cite only file:line you actually opened; never guess from names; mark UNVERIFIED what you could not trace;
do not modify ./game; write ONLY to reports/{name}.md in English; start with a summary table; end with the line
REPORT COMPLETE.
"""

CODE_REVIEW = HEAD + """
TASK: code review. inputs/review_fixes_part{n}.diff is part of a bug-fix patch another agent wrote and that is now
merged into ./game (the + lines are live). Find bugs the patch INTRODUCED or left half-done: wrong conditions, null /
missing-key crashes, save/load breakage (old saves must still load; new fields need defaults), Godot ↔ Python parity
breaks (rules/python), double application, state not reset between maps/runs, regression tests that cannot fail.
For each finding: id | severity (P0 crash/softlock/save loss, P1 wrong gameplay, P2 minor) | file:line in ./game |
concrete scenario | suggested fix. Also list the hunks you checked and found correct (one line each)."""

OK_CHECK = HEAD + """
TASK: second opinion. inputs/ok_group_{n}.md lists run v3 artifacts and faith-tree nodes that a first reviewer judged
OK (they do what the text claims). Re-trace EVERY item yourself (data → where it is read: game/scripts/v3_artifacts.gd,
artifacts.gd, artifact_effects.gd, meta/faith_tree.gd, meta/build_mods.gd, combat*.gd, support/, bodies.gd, tower.gd,
minis.gd, bazaar_v3.gd, events.gd → what changes in play → whether a visible effect reaches the VFX call with the
changed size/count). Check: the filter context really matches at the call site; the live run v3 path (not only
classic/v1) uses it; ranks scale; numbers match the text; no cap/floor silently removes it.
Write a section `### <ITEM_ID>` for EVERY item with: verdict CONFIRMED-OK or PROBLEM (WEAK / NO-EFFECT /
VFX-MISMATCH / BROKEN) + evidence + fix. Table first: id | verdict | reason."""

CLAUDE = HEAD + """
TASK: review the changes described in inputs/claude_changes.md (read the code in ./game). Look for: gen 1/2 strip maps
no longer byte-identical (any change in RNG call order or output for gen < 3 is a save-breaking bug), detour barriers
that could block a road, cover a camp / castle / plateau stair / map element, or remove too many buildable cells;
tiles or props outside the generated rectangle; the visibility change opening cells without ground; the merchant gate
closing merchants an old save expects; the preview range differing from tower.gd range_tiles; field visual scale with
merged fields / growing fields; giant beetle scale on offspring; any crash risk. For each finding: id | severity |
file:line | scenario | fix."""


def jobs() -> dict:
    j = {}
    for n in range(1, 5):
        j[f"code_review_{n}"] = CODE_REVIEW.format(name=f"code_review_{n}", n=n)
    for n in range(1, 7):
        j[f"ok_check_{n}"] = OK_CHECK.format(name=f"ok_check_{n}", n=n)
    j["claude_changes"] = CLAUDE.format(name="claude_changes")
    return j


def done(name: str) -> bool:
    p = CAGE / "reports" / f"{name}.md"
    return p.exists() and "REPORT COMPLETE" in p.read_text(errors="ignore")


def run_one(name: str, prompt: str) -> None:
    for _ in range(2):
        if done(name):
            return
        t0 = time.time()
        try:
            r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(CAGE), str(CFG), MODEL, prompt],
                               capture_output=True, text=True, timeout=4800)
            (W / "transcripts").mkdir(exist_ok=True)
            (W / "transcripts" / f"{name}.txt").write_text(r.stdout[-150000:] + "\n--- stderr ---\n" + r.stderr[-10000:])
            rc = r.returncode
        except subprocess.TimeoutExpired:
            rc = "timeout"
        with open(W / "log.jsonl", "a") as f:
            f.write(json.dumps({"job": name, "rc": rc, "s": round(time.time() - t0), "done": done(name),
                                "t": time.strftime("%H:%M:%S")}) + "\n")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "status"])
    ap.add_argument("--jobs", type=int, default=8)
    a = ap.parse_args()
    if a.cmd == "run":
        with ThreadPoolExecutor(max_workers=a.jobs) as ex:
            list(ex.map(lambda kv: run_one(*kv), jobs().items()))
    for name in jobs():
        p = CAGE / "reports" / f"{name}.md"
        print(f"{name:16s} {'done' if done(name) else ('partial' if p.exists() else '-'):8s} {p.stat().st_size if p.exists() else 0}")


if __name__ == "__main__":
    sys.exit(main())

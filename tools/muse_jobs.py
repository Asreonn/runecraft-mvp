"""Second free-model review pass (user, 10 Dec 2026): Muse Ember turns the unfinished Subq Savant sessions into reports,
and a refactor/cleanup pass lists leftover work copies, legacy code and old script files as an implementation-ready
refactor list ("detaylı, uygulayıcıya sadece uygulama kalsın").

Cage work/muse_jobs/cage/ (built by Claude): game/ = read-only text copy of the game (+ production scripts),
trails/ = Subq session trails (tools/oc_trail_export.py), existing/ = the first Muse reports + Claude's README,
inventory/ = work-copy list, git status, tracked files, directory summary, code file list; reports/ = output.
Each job is one opencode session in tools/oc_cage.sh (bwrap, --standalone, no MCP, no key).

    python3 tools/muse_jobs.py run [--jobs 6] [--only name1,name2]
    python3 tools/muse_jobs.py status
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/muse_jobs"
CAGE = W / "cage"
CFG = W / "cfg"
CAGE_SH = ROOT / "tools/oc_cage.sh"
MODEL = "opencode-go/muse-ember-1.1-free"

# trail file -> matching first-pass report in existing/
TRAILS = {
    "runecraft_run_flow_v3_audit": "run_flow",
    "runecraft_castle_letters_and_court": "letters_castle",
    "enemy_and_wave_systems_audit": "enemies",
    "runecraft_crafting_and_runes_audit": "crafting_runes",
    "runecraft_towers_and_supporters_audit": "towers_support",
    "runecraft_poi_structures_audit": "structures",
    "skill_tree_and_meta_progression": "skill_tree",
    "runecraft_artifacts_packs_and_economy_audit": "artifacts_economy",
    "runecraft_player_facing_text_audit": "texts",
    "runecraft_architecture_refactor_audit": "architecture",
    "runecraft_decisions_vs_implementation": "decisions_audit",
}

COMMON = """A READ-ONLY text copy of the Godot 4 game RuneCraft (a tower-defence roguelite where runes are crafted into
towers) is in ./game: code in scripts/ and ui/, data in data/, design in docs/ (docs/DECISIONS.md is binding and
overrides older documents), the Python reference in rules/python/, tests/, tools/, and production/ (asset pipeline
scripts only). Read game/CLAUDE.md, then game/docs/CODEMAP.md (it maps every script with its header and functions).
RULES:
- Every claim must cite a file:line that you actually opened. If you could not verify something, mark it UNVERIFIED.
- Never guess from names alone. Do not modify anything outside ./reports.
- Write your report ONLY to {out}, in English markdown. Start it with a summary table.
- Prefer depth and correctness over volume.
- When finished, end the report with the line: REPORT COMPLETE"""

TRAIL_PROMPT = """You are a senior game-systems reviewer. Another reviewer investigated one area of the game for over an
hour and ran out of time before writing anything. Its investigation trail (every file it read and every search with
the first results) is in trails/{trail}.md. A first report on the same area by a different reviewer is in
existing/{existing}__muse.md, and existing/README.md lists what has already been verified and fixed.

YOUR JOB: follow the trail. Its searches show what the reviewer suspected; re-open those files, decide what it was
looking for, verify it, and write the report that reviewer would have written. Focus on findings that are NOT already
in existing/{existing}__muse.md (list overlaps only as one line each in an "Overlap" section). For each NEW finding:
id | type (spec mismatch / bug / text / tangled / test gap) | severity (P0 crash, softlock or save loss; P1 wrong
gameplay; P2 minor) | concrete scenario | file:line | suggested fix.
Also add a section "Disagreements" if you think a finding in existing/{existing}__muse.md is wrong, with evidence.

""" + COMMON

REFACTOR_PROMPT = """You are a senior engineer preparing a cleanup/refactor plan for RuneCraft. The plan goes to an
implementer who will ONLY implement: every item must be complete enough that no further investigation is needed.

Extra inputs in ./inventory: work_copies.txt (agent work copies under work/: name, size, date, STATUS line, files),
git_status.txt (git status --short: M modified, D deleted, ?? untracked), git_tracked.txt, dir_summary.txt (every
directory: file count, MB, newest file date), code_files.txt (every code file with date and size). The first
review's architecture report is existing/architecture__muse.md and Claude's summary existing/README.md.

YOUR SCOPE: {focus}

For every item give:
- id, title, category (delete / merge / move / simplify / rename / dead-code / dedupe);
- exact files and line ranges (file:line), and what references them (search for the file/function name across
  game/ and say where it is used, or "no references found" with the search you ran);
- the exact change (what to delete / move where / what to replace with what);
- risk (low/medium/high) and why; what could break;
- how to verify (which test files / commands; e.g. `bash tests/run.sh -- --only <name>`, `bash tests/python/run.sh`);
- order/dependencies between items.
End with a recommended order of batches (each batch small enough for one implementer session).
Do not propose rewriting systems that work; prefer removing dead weight and merging duplicates.

""" + COMMON

REFACTOR = {
    "refactor_leftovers": "Leftovers on disk: (1) work/ task copies in inventory/work_copies.txt — which are finished/"
                          "merged/abandoned and can be deleted, which still hold something not merged (say what, "
                          "and how to check with a diff against the game); NEVER propose deleting work/review_fixes, "
                          "work/muse_jobs or work/locks (active). (2) stray files in the project root and docs/ "
                          "(old session dumps, one-off reports, outdated plans superseded by DECISIONS), duplicated or "
                          "obsolete docs, images/captures no document or test uses (from dir_summary / git_status). "
                          "(3) _build/ and production/ leftovers that AGENTS.md says should not be there. "
                          "Respect AGENTS.md: never touch production/vox/user, production/vox/final, "
                          "production/approved_models.",
    "refactor_code": "Legacy and dead code in the game runtime (game/scripts, game/ui, game/shaders, game/data): "
                     "old v1/v2 paths still live next to run v3 (layout v1/v2, economy v1/v2, UI v8 leftovers, "
                     "classic-run code that v3 replaced), functions and files with no callers, data files nothing "
                     "loads, duplicated rules between files, the scripts/game.gd god object (concrete extraction "
                     "steps with exact functions to move), feature flags that are always on/off. Check "
                     "game/docs/REFACTORING_AUDIT.md and game/docs/CODE_REVIEW_2026-11-01.md items: done / still "
                     "valid / obsolete. Remember saves regenerate the map from the seed, so generator flags for old "
                     "saves (layout_v2, v3_map.gen) must stay; say when something must stay for save compatibility.",
    "refactor_tools": "Old and unused scripts in game/tools, game/tests, game/production (pipeline scripts) and "
                      "game/rules: one-off probes and migration scripts whose job is done, tools superseded by newer "
                      "ones (e.g. several versions of the same exporter/critic/probe), tests that test removed "
                      "systems or are not registered in the runner (check tests/run_all.gd and tests/run.sh), "
                      "duplicated helpers, scripts referencing paths that no longer exist. For each, say what "
                      "replaces it (if anything) and which docs mention it (docs/CODEMAP.md is regenerated by "
                      "tools/code_map.py).",
}

LOCK = threading.Lock()


def log(rec: dict) -> None:
    rec["t"] = time.strftime("%H:%M:%S")
    with LOCK:
        with open(W / "log.jsonl", "a") as f:
            f.write(json.dumps(rec) + "\n")


def jobs() -> dict[str, str]:
    out = {}
    for trail, ex in TRAILS.items():
        rep = f"reports/trail_{ex}__muse.md"
        out[f"trail_{ex}"] = TRAIL_PROMPT.format(trail=trail, existing=ex, out=rep)
    for name, focus in REFACTOR.items():
        out[name] = REFACTOR_PROMPT.format(focus=focus, out=f"reports/{name}__muse.md")
    return out


def report(name: str) -> Path:
    return CAGE / "reports" / f"{name}__muse.md"


def run_one(name: str, prompt: str) -> None:
    out = report(name)
    if out.exists() and "REPORT COMPLETE" in out.read_text(errors="ignore"):
        return
    t0 = time.time()
    try:
        r = subprocess.run([str(CAGE_SH), str(CAGE), str(CFG), MODEL, prompt], capture_output=True, text=True,
                           timeout=4800)
        (W / "transcripts").mkdir(exist_ok=True)
        (W / "transcripts" / f"{name}.txt").write_text(r.stdout[-300000:] + "\n--- stderr ---\n" + r.stderr[-20000:])
        rc = r.returncode
    except subprocess.TimeoutExpired:
        rc = "timeout"
    log({"job": name, "rc": rc, "s": round(time.time() - t0), "report": out.exists(),
         "complete": out.exists() and "REPORT COMPLETE" in out.read_text(errors="ignore")})


def cmd_status() -> None:
    for name in jobs():
        p = report(name)
        s = "-" if not p.exists() else ("done" if "REPORT COMPLETE" in p.read_text(errors="ignore") else "partial")
        print(f"{name:28s} {s:8s} {p.stat().st_size if p.exists() else 0:7d}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "status"])
    ap.add_argument("--jobs", type=int, default=6)
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    if a.cmd == "status":
        return cmd_status()
    only = [s for s in a.only.split(",") if s]
    # refactor jobs first: they are the longest
    todo = sorted(((n, p) for n, p in jobs().items() if not only or n in only), key=lambda t: not t[0].startswith("refactor"))
    with ThreadPoolExecutor(max_workers=a.jobs) as ex:
        list(ex.map(lambda t: run_one(*t), todo))
    cmd_status()


if __name__ == "__main__":
    sys.exit(main())

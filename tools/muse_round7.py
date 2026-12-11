"""Muse Ember round 7, max reasoning (user, 11 Dec 2026: "remove every old UI element — old grade indicators, old
components, everything not visible in the game"). Static reachability (tools/ui_reachability.py) found 1482 asset
files no reachable code or data names literally, and almost all UI code reachable through preloads. Muse verifies:
assets1..5 judge asset families (names are often built from parts: "moss%d", "f2d/portrait.body/%s_g%d"…);
ui_code traces which UI scripts/components are really SHOWN in the game. Review only; Claude deletes.

    python3 tools/muse_round7.py run
"""
import json, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/muse_r7"
CFG = ROOT / "work/effect_muse/cfg"
MODEL = "opencode-go/muse-ember-1.1-free#max"
HEAD = """./game is a READ-ONLY text copy of the Godot 4 game RuneCraft (binary assets are not in it; their paths are
listed in the inputs). Read game/CLAUDE.md and game/docs/UI_RULES.md first. Do not modify ./game. Write ONLY
reports/{name}.md; end with the line REPORT COMPLETE. Be careful: a wrong DELETE breaks the game."""
ASSETS = HEAD + """
TASK: inputs/families.md lists asset files (grouped by family) whose full name no reachable code or data contains
literally. For EACH family decide DELETE (no code path can load any of these files) or KEEP (some code builds the
name: format strings like "%s_g%d", string concatenation, dictionary lookups, skin keys without extension, factory
manifests read at runtime, tests are NOT enough to keep) or PARTIAL (list which files are loadable). Search
game/scripts, game/ui, game/data, game/shaders and any runtime manifest (JSON under assets is not in the copy:
search the code for the folder name). Evidence: the code line that builds the name (file:line) or the searches you
ran with their result. Table: family | DELETE / KEEP / PARTIAL | evidence. Then the exact file list to delete."""
UI = HEAD + """
TASK: find the UI code that is NOT SHOWN in the live game (run v3, current HUD/menus) even if it is still loaded.
inputs/reachability.md (static reachability) and inputs/legacy_ui.md (an earlier legacy-UI audit) are starting
points. For every candidate in game/ui (old v8 kit parts, Penpot-era skin paths, hidden containers like rune_tree,
old tree view meta_trees_view, loading_screen, bar.gd, old decision panels, old grade indicators, unused widgets
and style functions): trace whether it is instantiated and added to the visible scene in a run v3 game, only in
dev / classic / tutorial / old-save paths, or never. Verdict: REMOVE (never shown in run v3 or classic play; give
the exact files/functions, every caller to update and the tests to delete or change) / KEEP (shown; where) /
LEGACY-PATH (shown only for old saves or the classic run — keep). Include old grade indicator code (bead/numeral
drawing superseded by the current grade beads). Order the REMOVE list so it can be applied in small steps."""

def done(n): 
    p = W / n / "cage/reports" / f"{n}.md"
    return p.exists() and "REPORT COMPLETE" in p.read_text(errors="ignore")

def run_one(n, prompt):
    if done(n): return
    t0 = time.time()
    try:
        r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(W / n / "cage"), str(CFG), MODEL, prompt.format(name=n)],
                           capture_output=True, text=True, timeout=7200)
        (W / n / "transcript.txt").write_text(r.stdout[-150000:] + "\n--- stderr ---\n" + r.stderr[-10000:])
        rc = r.returncode
    except subprocess.TimeoutExpired:
        rc = "timeout"
    with open(W / "log.jsonl", "a") as f:
        f.write(json.dumps({"job": n, "rc": rc, "s": round(time.time() - t0), "done": done(n), "t": time.strftime("%H:%M:%S")}) + "\n")

def main():
    jobs = {f"assets{i}": ASSETS for i in range(1, 6)}
    jobs["ui_code"] = UI
    with ThreadPoolExecutor(max_workers=6) as ex:
        list(ex.map(lambda kv: run_one(*kv), jobs.items()))
    for n in jobs: print(n, "done" if done(n) else "-")

if __name__ == "__main__":
    sys.exit(main())

"""Muse Ember round 8 (user, 11 Dec 2026: remove old UI that the game never shows). Implements steps 1–3 of
work/muse_r7 ui_code report (zero-caller functions and dead branches, test-only files, hidden labels written but never
visible) in a writable copy; Claude diffs against work/muse_r8/base_game, reviews, applies and tests.
    python3 tools/muse_round8.py
"""
import subprocess, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/muse_r8/ui_rm"
PROMPT = """./game is a WRITABLE text copy of the Godot 4 game RuneCraft. Read game/CLAUDE.md and game/docs/UI_RULES.md.
inputs/ui_code.md is a verified audit of UI code the live game never shows. Implement ONLY its §1 Steps 1, 2 and 3,
item by item, exactly as written there (Step 1 zero-caller functions and dead branches, Step 2 test-only files, Step
3 hidden labels/controls written every refresh but never visible). For each item first re-check in ./game that it is
still true (callers still zero, control still hidden); skip it otherwise. Update every caller and test the audit lists
(drop the test checks that only exercised removed code; keep every other check). Watch the trap noted in Step 3
(`shop_count == null` guard in ui/hud.gd refresh): keep refresh guarded by something that still exists. Do NOT do
Steps 4–7. You cannot delete files: replace a removed file's content with nothing and list it in
reports/delete_list.txt (also its .uid twin). You cannot run Godot: keep every edited GDScript parseable (no dangling
names, preloads or vars). Write reports/ui_rm.md: table item → done / skipped (why) → files and lines. End with the
line REPORT COMPLETE."""
r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(W / "cage"), str(ROOT / "work/effect_muse/cfg"),
                    "opencode-go/muse-ember-1.1-free#max", PROMPT], capture_output=True, text=True, timeout=7200)
(W / "transcript.txt").write_text(r.stdout[-150000:] + "\n--- stderr ---\n" + r.stderr[-10000:])
rep = W / "cage/reports/ui_rm.md"
print("done" if rep.exists() and "REPORT COMPLETE" in rep.read_text(errors="ignore") else "not done")

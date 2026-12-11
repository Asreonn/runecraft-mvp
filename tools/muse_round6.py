"""Muse Ember round 6, max reasoning (user, 11 Dec 2026: "give the simple remaining todos — Duet's suggestions included —
to Muse; if the documents were not reorganised, give that to Muse too: TODO and the old mechanic documents").
Two writable text copies (work/muse_r6/{docs,simple}/cage/game); Claude diffs them against work/muse_r6/base_game,
reviews and applies. Deletions are only listed (reports/delete_list.txt).

    python3 tools/muse_round6.py run
"""
import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/muse_r6"
CFG = ROOT / "work/effect_muse/cfg"
MODEL = "opencode-go/muse-ember-1.1-free#max"

COMMON = """./game is a WRITABLE text copy of the Godot 4 game RuneCraft (code, data, docs, tests, tools; binary assets are
not in it). Read game/CLAUDE.md, game/AGENTS.md and the end of game/docs/DECISIONS.md (binding; newest sections last)
first. You cannot run anything and you cannot delete files: to remove or move a file, write the new copy and list
the old path in reports/delete_list.txt (`path # reason`). Write your report to reports/{name}.md; end it with the
line REPORT COMPLETE. Take your time; be careful and complete."""

DOCS = COMMON + """
TASK: reorganise the documentation so a reader (human or AI) finds the current truth fast. Change ONLY files under
game/docs/ and game/TODO.md (and docs links inside game/README.md / game/AGENTS.md / game/CLAUDE.md if a path moves).
1. TODO.md (Turkish; the user's request log — never lose a line): keep at the top the open work (`[ ]`, `[~]`, `[!]`)
   and everything from 2026-12-01 on, in the current order and wording. Move every older finished (`[x]`) block,
   verbatim, to game/docs/archive/TODO_HISTORY_2026-12-11.md (Turkish header explaining what it is and where the live
   file is). Add one line at the top of TODO.md pointing to the archive. Report the line counts before/after and a
   check that every original line exists in one of the two files (count them).
2. Old mechanic / design documents: for every document in game/docs/ (top level, design/, reports/, gameplay_v2/,
   ui_overhaul/ …) decide CURRENT (still describes the live game), SUPERSEDED (DECISIONS or a newer doc replaced it;
   cite the section) or HISTORICAL (finished plans, old reports). Move SUPERSEDED and HISTORICAL ones to
   game/docs/archive/<same sub-path> unless something live still references them (search game/scripts, ui, tools,
   tests, data, CLAUDE.md, AGENTS.md, README.md, DECISIONS.md and CODEMAP.md first; if referenced by docs only,
   update those links). Old mechanics docs (e.g. RUNE_MECHANICS.md, MECHANICS_V2.md, CRAFTING_V3.md, PACKS.md,
   ECONOMY_STACKING.md, UI_OVERHAUL.md, TOWERS_AND_PASSIVES.md) get a one-line "superseded by …" banner even if they
   stay. Never move docs/DECISIONS.md, docs/CODEMAP.md, docs/UI_RULES.md, docs/research/ (keep research where it is),
   docs/prompts/, docs/design/run_v3/, docs/design/supporter/.
3. Write game/docs/README.md: a map of the documentation (what each current doc is for, where history lives, the
   newest status entry docs/reports/STATUS_2026-12-11.md, the research folders of 10–11 Dec).
4. Update every link that pointed at a moved file. Report: table file → CURRENT / SUPERSEDED / HISTORICAL → action →
   evidence; the TODO line-count check; the list of updated links."""

SIMPLE = COMMON + """
TASK: implement only the VERY SIMPLE remaining work items. Sources of work items: game/TODO.md open items (`[ ]`,
`[~]`, `[!]`, newest first), the Duet suggestions and queued decisions at the end of game/docs/DECISIONS.md ("Duet
incelemesi sonrası kararlar"), game/docs/research/game_review_2026-12-10/*_REPORT.md "open / skipped" lists,
game/docs/research/refactor_v2_2026-12-11/REFACTOR_PLAN_v2.md batches 3–5, and
game/docs/research/refactor_v2_2026-12-11/text_*.md findings that are still open.
An item is VERY SIMPLE only if ALL hold: a text, data value, comment or one-function fix of about 15 lines or fewer; no
new mechanic, no design decision, no balance number change, no UI art, no save format, no map generator, no new
file except tests; you can verify it fully by reading the code. Do NOT implement the Duet items 1–3 (sawtooth, six
artifacts, three seal cards) — they are queued for a full implementation. Do NOT edit TODO.md or docs/.
For each item you implement, add or extend a regression check in the matching test file when it is code.
REPORT: table source item → done (files, lines) / skipped (why: not simple / design / balance / already done). List
the skipped items so Claude can plan them."""


def done(name: str) -> bool:
    p = W / name / "cage/reports" / f"{name}.md"
    return p.exists() and "REPORT COMPLETE" in p.read_text(errors="ignore")


def run_one(name: str, prompt: str) -> None:
    if done(name):
        return
    t0 = time.time()
    try:
        r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(W / name / "cage"), str(CFG), MODEL,
                            prompt.format(name=name)], capture_output=True, text=True, timeout=10800)
        (W / name / "transcript.txt").write_text(r.stdout[-200000:] + "\n--- stderr ---\n" + r.stderr[-10000:])
        rc = r.returncode
    except subprocess.TimeoutExpired:
        rc = "timeout"
    with open(W / "log.jsonl", "a") as f:
        f.write(json.dumps({"job": name, "rc": rc, "s": round(time.time() - t0), "done": done(name),
                            "t": time.strftime("%H:%M:%S")}) + "\n")


def main() -> None:
    with ThreadPoolExecutor(max_workers=2) as ex:
        list(ex.map(lambda kv: run_one(*kv), {"docs": DOCS, "simple": SIMPLE}.items()))
    for n in ("docs", "simple"):
        print(n, "done" if done(n) else "-")


if __name__ == "__main__":
    sys.exit(main())

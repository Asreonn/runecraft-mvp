"""Whole-game review by free opencode models (user, 10 Dec 2026: "have the free models read the system — how the game
works, structures, skill tree, castle letters, enemies, run, crafting, mechanics; are explanations missing, does
everything work as planned, is anything broken, does the code match what was asked, is it tangled; several model
sessions in parallel over the whole game, refactor options too; detailed reports").

Each (area, model) is one opencode session inside tools/oc_cage.sh (bwrap, --standalone, no MCP, no key). The cage
work/game_review/cage/ holds a READ-ONLY text copy of the game (game/: scripts, ui, data, docs, rules, tests, tools)
and reports/, the only place the models write. Claude verifies the findings and writes the summary report.

    python3 tools/game_review.py run [--jobs 6] [--only area1,area2] [--models muse,subq]
    python3 tools/game_review.py status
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
W = ROOT / "work/game_review"
CAGE = W / "cage"
CFG = W / "cfg"
CAGE_SH = ROOT / "tools/oc_cage.sh"
# Only free models that do not train on requests: iceman-contributor-free does ("contributor" = trains on the
# prompts), so it never sees the project (privacy rule).
MODELS = {"muse": "opencode-go/muse-ember-1.1-free", "subq": "opencode-go/subq-savant-1.4-free"}

AREAS = {
    "run_flow": ("Run flow (run v3)",
                 "From run start to run end: maps, waves and the double-wave rule, the countdown, seals, the boss, the "
                 "run end screen, campaign state, saves (maps regenerate from the seed plus modifiers), opt-in "
                 "generator flags. Key code: scripts/run_v3.gd, scripts/game.gd, scripts/campaign*.gd, save code. "
                 "Design: DECISIONS sections 'Koşu v3' (from about line 3002 on) and the playtest decision sections."),
    "letters_castle": ("Castle letters and the castle court",
                       "The run v3 letter groups / seal letters: what each letter is, how letters are earned and "
                       "spent, what each letter group unlocks (castle wings: temple, mine, bazaar...), events.gd, "
                       "scripts/castle_court.gd, scripts/bazaar_v3.gd, scripts/structures.gd where they meet letters, "
                       "and how the UI explains them. Design: DECISIONS 'Koşu v3' sections, castle court and merchants "
                       "v4 sections."),
    "enemies": ("Enemies, camps, armies and waves",
                "Enemy types and their abilities, commanders, champions, the director, camps and armies "
                "(scripts/enemy*.gd, scripts/enemy_camps.gd, director code, data/ enemy files), HP/speed/armor "
                "scaling (note DECISIONS 'Run v3 düşman canı: tek ölçek'), wave composition and release. Design: "
                "DECISIONS 'Enemies v3', 'Düşman hissi', run v3 sections."),
    "crafting_runes": ("Crafting and rune mechanics",
                       "Runes as data (data/rune_mechanics_v1.json), scripts/rune_lib.gd (recipes, compile), "
                       "scripts/combat.gd run_event (payload / propagator families), scripts/minis.gd (grafted "
                       "summons), grades, grafts, combine = grade, the craft UI, and parity with the Python "
                       "reference rules/python/ (resolver.py, sim.py). Design: docs/RUNE_MECHANICS.md, CRAFTING_V3.md, "
                       "DECISIONS 'Crafting Engine V4', 'Rune Kit vNext', poison/water sections."),
    "towers_support": ("Towers, bodies and supporters",
                       "Tower bodies and the attacker/supporter roles (scripts/bodies.gd, data/supporter_bodies_v1.json),"
                       " scripts/support/ (SupportProgram, amp / extensions / grants / vulnerability / Jolt), the "
                       "armory, tower slots, placing, selling, prices. Design: docs/design/supporter/SUPPORTER_V1.md, "
                       "DECISIONS 'Supporter sistemi v1', 'VN3', QOL-N."),
    "structures": ("World structures and decisions",
                   "POI structures (runestone, altar, cave, caravan, tribe, artifact offers, chests, curses, "
                   "merchants) in scripts/structures.gd (decision_view) and ui/structure_decision.gd, their outcomes, "
                   "stories and visible results, world placement (world_gen). Design: DECISIONS CURSES-V1, chests, "
                   "merchants v4, structures V2b, playtest 9 Dec rules (one close X, story + visible outcomes)."),
    "skill_tree": ("Skill trees and meta progression",
                   "The meta progression: player level and its curve, points per run, the skill/faith trees (İnanç "
                   "ağacı v2, Grace), what nodes grant and whether each grant really works in a run, locked-mid-run "
                   "rule, profile saves and migration, tree UI. Code: scripts/meta/, ui tree screens, data tree "
                   "files. Design: DECISIONS skill tree sections, 'Profile reset and level curve', 'Koşu v3 — İnanç "
                   "ağacı v2'."),
    "artifacts_economy": ("Artifacts, packs and the economy",
                          "data/artifacts_v1.json vs how each artifact is implemented (grants_effect, params), packs "
                          "(ui/pack_stage.gd, rarity), chests, wallet, income, prices, merchants and their tables. Do "
                          "the numbers in data match what the code applies? Design: docs/PACKS.md, "
                          "ECONOMY_STACKING.md, DECISIONS artifact / chest / merchant sections."),
    "texts": ("Player-facing explanations and texts",
              "Every player-facing description: scripts/locale/en.json and tr.json, generated descriptions from the "
              "mechanics (the description engine with {param} and $ tier references), tooltips, tutorial, first "
              "sighting introductions. Find missing keys, EN/TR mismatches, numbers in text that differ from the "
              "data, mechanics with no explanation at all, and texts that break DECISIONS UI rules (no helper "
              "subtitles / no explainer lines)."),
    "architecture": ("Architecture and refactor options",
                     "The whole code base: scripts/game.gd as the god object, coupling between subsystems, the "
                     "biggest files, duplicated rules (Godot vs Python, UI vs logic), legacy v1/v2/v3 paths still "
                     "live, dead code. Re-check docs/REFACTORING_AUDIT.md and docs/CODE_REVIEW_2026-11-01.md: which "
                     "items are done, still valid, or obsolete. Propose a prioritised refactor plan: each step with "
                     "benefit, risk, size and the tests that protect it."),
    "decisions_audit": ("DECISIONS vs implementation",
                        "Walk docs/DECISIONS.md from the newest section backwards (at least the last 40 sections, "
                        "starting near the end of the file) and check each concrete decision against the code and "
                        "data: implemented / partial / missing / contradicted, with file:line evidence."),
    "tests_quality": ("Test suite quality",
                      "tests/ (Godot invariant tests, ui/, world/, python/): what each big system is protected by, "
                      "tests that assert outdated behaviour, weak assertions, flaky patterns (timing, randomness), "
                      "mechanics with no test, Python parity coverage. Recommend the most valuable missing tests."),
}

PROMPT = """You are a senior game-systems reviewer auditing the Godot 4 game RuneCraft, a tower-defence roguelite in
which runes are crafted into towers. A full READ-ONLY text copy of the game is in ./game:
- code: scripts/ and ui/
- data specs: data/
- design documents: docs/ — docs/DECISIONS.md is the binding design record and overrides older documents
- Python reference simulator: rules/python/
- tests: tests/
- tools: tools/
Read game/CLAUDE.md first, then game/docs/CODEMAP.md, which maps every script with its header and functions. The
player's own words and the status of each request are in game/TODO.md (Turkish).

YOUR AREA: {title}
{focus}

Investigate thoroughly. Follow the real code paths and the data; do not rely on the documents alone. Then answer each
of these:
1. HOW IT WORKS NOW: a short walkthrough with file:line references.
2. SPEC vs IMPLEMENTATION: every place where the code does not do what DECISIONS or the design documents say. Give the
   quoted decision, file:line, and what the code actually does.
3. BUGS / BROKEN / FRAGILE: each with
   - a concrete scenario;
   - file:line;
   - a severity: P0 = crash, softlock or save loss; P1 = wrong gameplay; P2 = minor.
4. EXPLANATIONS: player-facing texts that are missing, wrong (numbers that differ from the data) or unclear; EN/TR
   mismatches.
5. TANGLED CODE: logic in the wrong place, duplicated rules, dead code, legacy paths still live.
6. REFACTOR OPTIONS: concrete proposals, each with benefit, risk and size.
7. TEST GAPS for this area.
RULES:
- Every claim must cite a file:line that you actually opened.
- If you could not verify something, mark it UNVERIFIED.
- Never guess from names alone.
- Do not modify anything under ./game.
- Write your report ONLY to reports/{area}__{model}.md, in English markdown.
- Start the report with a summary table (id | type | severity | title | file:line).
- Prefer depth and correctness over volume.
- When finished, end the report with the line: REPORT COMPLETE"""

LOCK = threading.Lock()


def log(rec: dict) -> None:
    rec["t"] = time.strftime("%H:%M:%S")
    with LOCK:
        with open(W / "log.jsonl", "a") as f:
            f.write(json.dumps(rec) + "\n")


def run_one(area: str, model: str) -> None:
    out = CAGE / "reports" / f"{area}__{model}.md"
    if out.exists() and "REPORT COMPLETE" in out.read_text(errors="ignore"):
        return
    title, focus = AREAS[area]
    prompt = PROMPT.format(title=title, focus=focus, area=area, model=model)
    t0 = time.time()
    try:
        r = subprocess.run([str(CAGE_SH), str(CAGE), str(CFG), MODELS[model], prompt], capture_output=True, text=True,
                           timeout=4200)
        (W / "transcripts").mkdir(exist_ok=True)
        (W / "transcripts" / f"{area}__{model}.txt").write_text(r.stdout[-300000:] + "\n--- stderr ---\n"
                                                                 + r.stderr[-20000:])
        rc = r.returncode
    except subprocess.TimeoutExpired:
        rc = "timeout"
    log({"area": area, "model": model, "rc": rc, "s": round(time.time() - t0), "report": out.exists(),
         "complete": out.exists() and "REPORT COMPLETE" in out.read_text(errors="ignore")})


def cmd_run(jobs: int, only: list[str], models: list[str]) -> None:
    tasks = [(a, m) for a in AREAS if not only or a in only for m in models]
    # interleave models so each model has about jobs/len(models) sessions at a time
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        list(ex.map(lambda t: run_one(*t), tasks))
    cmd_status()


def cmd_status() -> None:
    rows = []
    for a in AREAS:
        for m in MODELS:
            p = CAGE / "reports" / f"{a}__{m}.md"
            s = "-" if not p.exists() else ("done" if "REPORT COMPLETE" in p.read_text(errors="ignore") else "partial")
            rows.append(f"{a:18s} {m:7s} {s:8s} {p.stat().st_size if p.exists() else 0:7d}")
    print("\n".join(rows))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "status"])
    ap.add_argument("--jobs", type=int, default=6)
    ap.add_argument("--only", default="")
    ap.add_argument("--models", default="muse,subq")
    a = ap.parse_args()
    if a.cmd == "run":
        cmd_run(a.jobs, [s for s in a.only.split(",") if s], [s for s in a.models.split(",") if s])
    else:
        cmd_status()


if __name__ == "__main__":
    sys.exit(main())

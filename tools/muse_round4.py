"""Muse Ember round 4 at max reasoning (user, 11 Dec 2026: "polish the refactor plan and research whether old records /
code remain — long, detailed, max effort" + "also check the texts: are the numbers consistent, is it understandable").
Cage work/muse_r4/cage/: game/ (live text copy after the 11 Dec merges), inputs/ (REFACTOR_PLAN.md, round-2 refactor
reports, work-copy delete decisions, literal_numbers_in_texts.md), inventory/ (work copies now, assets file list, git
status / tracked, directory sizes, _build, production sizes), reports/.
Stage 1 (parallel): plan_b1..b5 (polish each batch), legacy_* (5 legacy hunts), text_* (5 text audits).
Stage 2: plan_merge writes reports/REFACTOR_PLAN_v2.md from the plan_* and legacy_* reports.

    python3 tools/muse_round4.py run [--jobs 8]
    python3 tools/muse_round4.py status
"""
import argparse
import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/muse_r4"
CAGE = W / "cage"
CFG = ROOT / "work/effect_muse/cfg"
MODEL = "opencode-go/muse-ember-1.1-free#max"

HEAD = """You are a meticulous senior engineer. Take your time: this job is meant to be long and exhaustive.
A READ-ONLY text copy of the Godot 4 game RuneCraft (tower-defence roguelite; runes crafted into towers) is in ./game
(code, data, docs, tests, tools, rules/python, production pipeline scripts; binary assets are listed in
inventory/assets_files.txt). Read game/CLAUDE.md, game/AGENTS.md, then game/docs/CODEMAP.md. game/docs/DECISIONS.md is
binding and overrides older documents. Saves regenerate maps from the seed + run modifiers, so generator flags and code
paths that old saves need must stay unless a safe migration replaces them.
RULES: cite only file:line you actually opened; for every "unused / dead" claim give the exact search you ran
(pattern + directories) and its result; mark UNVERIFIED what you could not prove; never guess from names; do not
modify ./game; write ONLY reports/{name}.md (English unless told otherwise); start with a summary table; end with the
line REPORT COMPLETE.
"""

PLAN = HEAD + """
TASK: polish batch {b} of the refactor plan (inputs/REFACTOR_PLAN.md, section "Batch {b}"; background in
inputs/refactor_*__muse.md). The plan was written before two bug-fix patches were merged and before 78 old work copies
were deleted (inputs/decisions_*.md; inventory/work_copies_now.txt is the current state), so parts are stale.
For EVERY item of batch {b}: re-verify against ./game today (still true? already done? line numbers moved?), then
rewrite it implementation-ready: exact files and line ranges, the exact change (code to delete / move / replace, with
the replacement), every reference to update, save-compatibility impact, risk, and the precise test commands
(`bash tests/run.sh -- --only <name>`, `bash tests/python/run.sh`, `python3 tools/verify_layout.py`,
`python3 tools/code_map.py`). Then search for items the plan MISSED in batch {b}'s scope ({scope}) and add them the
same way. Order the items so an implementer can apply them one by one with a test after each."""

SCOPES = {
    1: "leftover copies and files on disk: work/ copies still present, _build/, production/ leftovers, root and docs strays",
    2: "documentation moves, superseded documents, historical banners, broken doc links",
    3: "old / unused tools, probes, tests not registered or testing removed systems, duplicated helpers",
    4: "dead runtime code: functions / files / data with no callers, always-on or always-off branches",
    5: "simplifications and scripts/game.gd extractions (low/medium risk only, each with a protecting test)",
}

LEGACY = {
    "legacy_saves": "Old SAVE compatibility code: every migration, version check, legacy field and fallback in "
                    "scripts/save_system.gd, save_codec.gd, meta/account.gd, meta/slots.gd, unlocks.gd (pre-v3 "
                    "snapshots), merchants v1/v2 and bazaar_v3 migrations, campaign, artifacts, the classic 22x14 map. "
                    "For each: which save versions/dates need it, whether such saves can still exist (profiles, slots, "
                    "autosave), and a retirement option (a one-time migration that converts old saves so the old path "
                    "can be deleted) with risk. Produce a table of all legacy paths by age.",
    "legacy_flags": "Feature flags and run modifiers (layout_v2..v5, roads_v1, roads_rev, structure_spread_v1, run_v3, "
                    "new_runs_* statics in scripts/game.gd, crit, merchants v2, v3_map.gen, map templates, test runner "
                    "fresh_* defaults in tests/run_all.gd): which are always on for new runs, which branches only old "
                    "saves or tests reach, which are dead for everyone. For each: keep (why) / retire with migration / "
                    "delete, with exact code.",
    "legacy_data": "Data, text and asset leftovers: data/*.json files or keys nothing loads; locale keys "
                   "(scripts/locale/en.json + tr.json, ui section) no code or data references (keys may be built "
                   "dynamically: search for the prefix patterns too); assets in inventory/assets_files.txt no code, "
                   "data, scene (.tscn/.tres) or generated id references; shaders never loaded; .uid / .import orphans.",
    "legacy_ui": "Old UI code: screens, panels, kits and skins superseded by the Rune Language / v3 UI (ui/*v8*, "
                 "Penpot-era textures via ui/skin.gd, old decision panels, old tree views like meta_trees_view vs "
                 "faith_tree_view, unused themes/styles). For each: still reachable? from where? safe to remove?",
    "legacy_docs": "Documents that contradict or lag docs/DECISIONS.md: design docs in docs/ and docs/design/ whose "
                   "decisions were later changed (cite the DECISIONS section that supersedes them), README/CODEMAP "
                   "drift, TODO.md items marked open that the code shows done (and the reverse). Recommend banner / "
                   "move / update for each.",
}

TEXT_HEAD = HEAD + """
TASK: audit the player-facing texts of AREA: {area}
Texts are in game/scripts/locale/en.json and tr.json (mostly the "ui" section; rune descriptions are generated by
game/scripts/rune_describe.gd / rune_lib from game/data/rune_mechanics_v1.json; {{param}} and $tier placeholders are
filled from data at runtime). inputs/literal_numbers_in_texts.md lists every string with a literal number outside a
placeholder — those are the riskiest.
For every text in the area check: (1) every number shown equals what the code/data really applies (placeholders: is
the param name right and is it filled with the right value and unit — %, ×, seconds, tiles; literals: compare with the
data/code); (2) EN and TR say the same thing (numbers, conditions, units); (3) it is understandable to a player who
has not read the code (missing condition, wrong term, vague wording, jargon, inconsistent names for the same thing);
(4) it obeys the UI rules in DECISIONS (no helper subtitles / explainer lines in panels). Report a table:
key | problem type (NUMBER / EN-TR / CLARITY / TERM / RULE) | EN | TR | evidence file:line | proposed EN | proposed TR.
Write proposed texts in the game's tone (short)."""

TEXTS = {
    "text_artifacts": "run v3 artifacts (data/artifacts_v3.json en/tr fields + artifact_* keys of artifacts_v1 'keep' "
                      "entries, short texts, card texts)",
    "text_faith": "faith tree nodes (ft_* and ft_*_desc keys, data/meta/faith_tree_v1.json effects and ranks; per-rank "
                  "numbers; tree UI labels)",
    "text_runes": "runes, abilities, grafts, statuses, supporters (generated descriptions + templates, rune_describe.gd, "
                  "supporter texts, tooltips)",
    "text_world": "structures, events/letters, merchants/bazaar, chests/packs, seals, curses, castle (decision panels, "
                  "receipts, letter texts)",
    "text_meta": "enemies, waves, tutorial, intro/first sightings, menus, settings, run end, HUD, notifications",
}

MERGE = HEAD + """
TASK: write reports/REFACTOR_PLAN_v2.md — ONE implementation-ready plan merging reports/plan_b1..b5.md and
reports/legacy_*.md (read inputs/REFACTOR_PLAN.md for the original structure). Remove duplicates, resolve conflicts
(say which report you followed and why), keep every item's exact change / references / risk / tests, and order
everything into small batches an implementer can apply one by one (each batch: items, expected disk/code savings,
tests to run after). Start with a short TURKISH summary (what changed since v1, how many items per batch, what needs a
human decision). The rest in English. Do not drop details; this file replaces v1."""


def stage1() -> dict:
    j = {f"plan_b{b}": PLAN.format(name=f"plan_b{b}", b=b, scope=SCOPES[b]) for b in SCOPES}
    for k, v in LEGACY.items():
        j[k] = HEAD.format(name=k) + "\nTASK: " + v + "\nFor every finding give: id | what | where (file:line) | " \
            "evidence (search) | keep / migrate / delete | exact change | risk | tests."
    for k, v in TEXTS.items():
        j[k] = TEXT_HEAD.format(name=k, area=v)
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
                               capture_output=True, text=True, timeout=7200)
            (W / "transcripts").mkdir(exist_ok=True)
            (W / "transcripts" / f"{name}.txt").write_text(r.stdout[-150000:] + "\n--- stderr ---\n" + r.stderr[-10000:])
            rc = r.returncode
        except subprocess.TimeoutExpired:
            rc = "timeout"
        with open(W / "log.jsonl", "a") as f:
            f.write(json.dumps({"job": name, "rc": rc, "s": round(time.time() - t0), "done": done(name),
                                "t": time.strftime("%H:%M:%S")}) + "\n")


def status() -> None:
    for name in list(stage1()) + ["plan_merge"]:
        p = CAGE / "reports" / (("REFACTOR_PLAN_v2" if name == "plan_merge" else name) + ".md")
        ok = p.exists() and "REPORT COMPLETE" in p.read_text(errors="ignore")
        print(f"{name:16s} {'done' if ok else ('partial' if p.exists() else '-'):8s} {p.stat().st_size if p.exists() else 0}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "status"])
    ap.add_argument("--jobs", type=int, default=8)
    a = ap.parse_args()
    if a.cmd == "run":
        with ThreadPoolExecutor(max_workers=a.jobs) as ex:
            list(ex.map(lambda kv: run_one(*kv), stage1().items()))
        if not done("REFACTOR_PLAN_v2"):
            run_one("REFACTOR_PLAN_v2", MERGE.format(name="REFACTOR_PLAN_v2"))
    status()


if __name__ == "__main__":
    sys.exit(main())

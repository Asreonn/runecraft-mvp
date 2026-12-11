"""Muse Ember round 5 — research only, max reasoning (user, 11 Dec 2026: "if more research is needed, let it continue").
Reuses the round-4 cage (work/muse_r4/cage) and its HEAD rules; reports go to its reports/.
  unverified   — prove or refute every item of REFACTOR_PLAN_v2 §12 "UNVERIFIED register"
  decisions_b6 — facts + recommendation for each Batch 6 gated / human-decision item (G-01…G-18)
  save_migration — feasibility of Batch 7 (one-time converter of old saves so legacy save code can go)

    python3 tools/muse_round5.py run
"""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import muse_round4 as r4  # noqa: E402

JOBS = {
    "unverified": "Take inputs/REFACTOR_PLAN_v2.md §12 'UNVERIFIED register' (and every row marked UNVERIFIED in the plan). "
                  "For EACH item, try to prove or refute it with the game copy and the inventory files (searches with exact "
                  "patterns, files opened). Table: item | verdict PROVEN / REFUTED / STILL UNVERIFIED (what would settle it) | "
                  "evidence | effect on the plan (keep / drop / change).",
    "decisions_b6": "Take inputs/REFACTOR_PLAN_v2.md Batch 6 (G-01…G-18) and §10 'Human-decision register'. For EACH item: "
                    "what exactly is to be decided, the facts from the code/docs/TODO (file:line), options with pros/cons, "
                    "and your recommendation with reasons. Write the summary table first, then one section per item. Add a "
                    "short TURKISH summary at the top (the owner reads Turkish).",
    "save_migration": "Feasibility study of Batch 7 (LS-01…LS-70) in inputs/REFACTOR_PLAN_v2.md and reports/legacy_saves.md: "
                      "(1) which old save / profile / account formats can still exist on a player's disk (versions, dates, "
                      "where they are read: save_system.gd, save_codec.gd, meta/account.gd, meta/slots.gd, unlocks); "
                      "(2) a concrete design for a one-time converter (where it runs, what it rewrites, how it verifies, how "
                      "it backs up, how a failed conversion is handled); (3) exactly which legacy code paths could then be "
                      "deleted and which must stay (map generators stay: maps regenerate from seed + modifiers); (4) the test "
                      "plan (fixtures of each old format, round-trip checks); (5) effort, risk and a clear recommendation "
                      "(do it now / later / never) with reasons. TURKISH summary at the top.",
}


def main() -> None:
    prompts = {k: r4.HEAD.format(name=k) + "\nTASK (research only, change nothing): " + v for k, v in JOBS.items()}
    with ThreadPoolExecutor(max_workers=3) as ex:
        list(ex.map(lambda kv: r4.run_one(*kv), prompts.items()))
    for k in JOBS:
        print(k, "done" if r4.done(k) else "-")


if __name__ == "__main__":
    main()

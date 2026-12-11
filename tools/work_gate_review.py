"""Free-model decision on deleting old agent work copies (user, 11 Dec 2026: "beleş model kontrol etsin, ona göre sil").
Evidence comes from tools/work_gate.py (cage/evidence/<copy>.md). Muse Ember reads it with TODO.md and the refactor plan
and writes one line per copy: DELETE or KEEP with a reason. Claude deletes only copies marked DELETE.

    python3 tools/work_gate_review.py run [--per 10] [--jobs 5]
    python3 tools/work_gate_review.py decisions        # prints the merged table
"""
import argparse
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/gate_muse"
CAGE = W / "cage"
CFG = ROOT / "work/effect_muse/cfg"
MODEL = "opencode-go/muse-ember-1.1-free"

PROMPT = """You decide which old agent work copies of the Godot game RuneCraft can be DELETED. Deleting is permanent.
A work copy (work/<task>/) is a disposable copy an agent worked in; the project rule (AGENTS.md) is: delete a task copy
after its work has been reviewed and merged into the live game. For each copy you get an evidence file in
evidence/<copy>.md: size, newest date, top-level files, the tails of its REPORT / CLAUDE_RESOLUTION / CHANGES files, a
reverse-apply check of its .diff against the live tree, and for repo copies every file it changed with whether the
live game file equals the copy's version ("merged"), is missing, or differs (with the first diff lines).
Also read: TODO.md (the user's requests and their status, Turkish) and REFACTOR_PLAN.md (batch 1 gates).

YOUR COPIES: {names}

Decide for EACH copy:
- DELETE when its useful work is in the live game (files merged, or the live file contains the same change even if the
  file moved on since), or it was abandoned / superseded / failed and TODO says so, or it only holds research whose
  report already lives in the game's docs (say which doc if you can tell), or it is an empty stub.
- KEEP when it holds changes that are NOT in the live game and nothing says they were dropped on purpose, when it is
  recent (December 2026) and TODO shows its task still open (`[~]` / `[ ]` / `[!]`), or when you cannot tell.
When in doubt: KEEP. Never guess from the name alone.
Write ONLY reports/{out}.md: a table `| copy | DELETE or KEEP | reason (evidence: file / TODO line) |` with exactly one
row per copy listed above, nothing else before it. End with the line: REPORT COMPLETE"""


def run_one(group: list[str], idx: int) -> None:
    out = f"decisions_{idx:02d}"
    rep = CAGE / "reports" / f"{out}.md"
    if rep.exists() and "REPORT COMPLETE" in rep.read_text(errors="ignore"):
        return
    prompt = PROMPT.format(names=", ".join(group), out=out)
    r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(CAGE), str(CFG), MODEL, prompt], capture_output=True,
                       text=True, timeout=3600)
    (W / "transcripts").mkdir(exist_ok=True)
    (W / "transcripts" / f"{out}.txt").write_text(r.stdout[-100000:] + "\n--- stderr ---\n" + r.stderr[-10000:])


def decisions() -> dict:
    d = {}
    for f in sorted((CAGE / "reports").glob("decisions_*.md")):
        for m in re.finditer(r"^\|\s*`?([\w.\-]+)`?\s*\|\s*\**(DELETE|KEEP)\**\s*\|\s*(.*?)\s*\|?\s*$", f.read_text(), re.M):
            d[m.group(1)] = (m.group(2), m.group(3))
    return d


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "decisions"])
    ap.add_argument("--per", type=int, default=10)
    ap.add_argument("--jobs", type=int, default=5)
    a = ap.parse_args()
    names = sorted(p.stem for p in (CAGE / "evidence").glob("*.md"))
    if a.cmd == "run":
        groups = [names[i:i + a.per] for i in range(0, len(names), a.per)]
        with ThreadPoolExecutor(max_workers=a.jobs) as ex:
            list(ex.map(lambda t: run_one(*t), [(g, i + 1) for i, g in enumerate(groups)]))
    d = decisions()
    miss = [n for n in names if n not in d]
    for n in names:
        if n in d:
            print(f"{n:32s} {d[n][0]:6s} {d[n][1][:140]}")
    print(f"copies {len(names)}, decided {len(d)}, missing {miss}")


if __name__ == "__main__":
    sys.exit(main())

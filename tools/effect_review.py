"""Free-model effect audit (user, 10 Dec 2026: "are artifacts and the skill tree really effective? do area growths grow
the area — VFX and hitbox? everything that should have an effect — give the free model the full list, nothing may be
missed"). Every run v3 artifact and faith-tree node (tools/effect_items.py → cage/items/chunk_NN.md) is traced in the
code by Muse Ember: data → where it is read → what changes in play → what changes on screen (VFX), with file:line.

Cage work/effect_muse/cage/: game/ (read-only text copy), items/, pending/review_fixes.diff (Codex fixes not merged
yet), reports/ (output). One opencode session per chunk in tools/oc_cage.sh (bwrap, --standalone, no MCP, no key).
A chunk counts as done only when its report has a section for EVERY item id in the chunk; missing ids are re-run.

    python3 tools/effect_review.py run [--jobs 6]
    python3 tools/effect_review.py status
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/effect_muse"
CAGE = W / "cage"
CFG = W / "cfg"
MODEL = "opencode-go/muse-ember-1.1-free"

PROMPT = """You are auditing whether the run v3 ARTIFACTS and FAITH-TREE nodes of the Godot 4 game RuneCraft really do
what they claim. A READ-ONLY text copy of the game is in ./game (read game/CLAUDE.md, then game/docs/CODEMAP.md).
Key code: game/scripts/v3_artifacts.gd (v3 artifact hooks and build-mod entries), game/scripts/artifacts.gd and
game/scripts/artifact_effects.gd (artifacts_v1 effect code used by 'keep' entries), game/scripts/meta/faith_tree.gd,
game/scripts/meta/build_mods.gd (BuildMods.value/flat/has_entry/any), game/scripts/combat*.gd, game/scripts/support/,
game/scripts/bodies.gd, game/scripts/tower.gd, game/scripts/minis.gd, game/scripts/bazaar_v3.gd, game/scripts/events.gd,
game/scripts/vfx.gd + game/scripts/vfx/ (display only). pending/review_fixes.diff holds bug fixes another agent made that
are NOT in ./game yet: if an item is broken in ./game but fixed there, say so.

YOUR ITEMS: {chunk} ({n} items). For EVERY item in that file — none may be skipped — write a section headed exactly
`### <ITEM_ID>` containing:
1. Claim: what the description promises (numbers included).
2. Wiring: every place its data is read (file:line): the stat/hook/flag name, the filter/context it needs, and whether
   the caller really passes a context that matches the filter (a filter that never matches = no effect).
3. Gameplay: what actually changes in play, and whether the size matches the claim (e.g. "+25 % area": is the radius
   multiplied by 1.25, and is that radius the one used to pick targets?). Watch for: value read but result discarded,
   applied to a copy, applied only on a code path the live run v3 game never takes (classic/v1/v2 only), wrong
   direction, double application, cap that removes it, filter key mismatch, ranks not scaling.
4. Visual: if the effect changes something the player should SEE (area / ring / field / trail / aura size, more chain
   bounces, pierce, forks, extra meteors / fragments / splashes, longer durations, summon size or count, new status
   visuals), does the VFX call get the changed value (file:line of the vfx call and its size/count argument)? If the
   hitbox grows but the VFX does not (or the reverse), or the VFX call takes no size at all, say VFX-MISMATCH.
5. Verdict: one of OK / WEAK / NO-EFFECT / VFX-MISMATCH / BROKEN / FIXED-PENDING / UNVERIFIED, then a one-line fix
   suggestion when not OK.
RULES: cite only file:line you actually opened; never guess from names; mark UNVERIFIED when you could not trace it.
Write ONLY to reports/{name}.md (English). Start with a table: id | verdict | one-line reason. Then the sections. End
with the line: REPORT COMPLETE"""


def chunk_ids(path: Path) -> list[str]:
    return re.findall(r"^## (\S+) —", path.read_text(), re.M)


def missing(name: str, ids: list[str]) -> list[str]:
    rep = CAGE / "reports" / f"{name}.md"
    if not rep.exists() or "REPORT COMPLETE" not in rep.read_text(errors="ignore"):
        return ids
    text = rep.read_text(errors="ignore")
    return [i for i in ids if not re.search(r"^###\s+`?" + re.escape(i) + r"`?\s*$", text, re.M)]


def run_one(chunk: Path) -> None:
    name = chunk.stem.replace("chunk", "effects")
    ids = chunk_ids(chunk)
    for attempt in range(3):
        miss = missing(name, ids)
        if not miss:
            break
        target = chunk
        rname = name
        if attempt > 0 and len(miss) < len(ids):
            # re-run only the items the report skipped, into a separate report
            text = chunk.read_text()
            parts = re.split(r"(?m)^(?=## )", text)
            keep = [p for p in parts if any(p.startswith(f"## {i} —") for i in miss)]
            target = chunk.with_name(f"{chunk.stem}_rest{attempt}.md")
            target.write_text(f"# Effect items, {chunk.stem} remainder ({len(keep)} items)\n\n" + "".join(keep))
            rname = f"{name}_rest{attempt}"
        prompt = PROMPT.format(chunk=f"items/{target.name}", n=len(chunk_ids(target)), name=rname)
        t0 = time.time()
        try:
            r = subprocess.run([str(ROOT / "tools/oc_cage.sh"), str(CAGE), str(CFG), MODEL, prompt],
                               capture_output=True, text=True, timeout=4800)
            (W / "transcripts").mkdir(exist_ok=True)
            (W / "transcripts" / f"{rname}.txt").write_text(r.stdout[-200000:] + "\n--- stderr ---\n" + r.stderr[-20000:])
            rc = r.returncode
        except subprocess.TimeoutExpired:
            rc = "timeout"
        with open(W / "log.jsonl", "a") as f:
            f.write(json.dumps({"chunk": chunk.stem, "report": rname, "rc": rc, "s": round(time.time() - t0),
                                "t": time.strftime("%H:%M:%S")}) + "\n")
        if rname != name:
            # merge the remainder sections into the main report
            rest = CAGE / "reports" / f"{rname}.md"
            main = CAGE / "reports" / f"{name}.md"
            if rest.exists() and main.exists():
                main.write_text(main.read_text().replace("REPORT COMPLETE", "") + "\n\n" + rest.read_text())


def status() -> None:
    total = done = 0
    for ch in sorted((CAGE / "items").glob("chunk_??.md")):
        ids = chunk_ids(ch)
        miss = missing(ch.stem.replace("chunk", "effects"), ids)
        total += len(ids)
        done += len(ids) - len(miss)
        print(f"{ch.stem}: {len(ids) - len(miss)}/{len(ids)}" + (f"  missing {miss[:6]}" if miss else ""))
    print(f"TOTAL {done}/{total}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["run", "status"])
    ap.add_argument("--jobs", type=int, default=6)
    a = ap.parse_args()
    if a.cmd == "run":
        chunks = sorted((CAGE / "items").glob("chunk_??.md"))
        with ThreadPoolExecutor(max_workers=a.jobs) as ex:
            list(ex.map(run_one, chunks))
    status()


if __name__ == "__main__":
    sys.exit(main())

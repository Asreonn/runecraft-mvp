#!/usr/bin/env python3
"""Parallel free-model critique of design documents (isolated bundle outside the git tree; models never edit).

    python3 tools/fm_critique.py --bundle <scratch>/crit --docs a.md,b.md --out docs/research/gameplay_v2_critique \
        --models opencode/beam-free,opencode/big-pickle
The bundle gets fresh copies of --docs plus its own git root and a deny-all opencode.json. Claude verifies findings.
"""
import argparse
import shutil
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PROMPT = """You are a senior game designer and systems critic reviewing design documents for RuneCraft, a voxel
roguelike tower defense (rune crafting with nested grafts; new design: central castle, four roads, independent enemy
camps attacking in parallel, hidden schedule, no passive income, read-only combat). Read EVERY .md file in this folder.
Critique hard and concretely:
1. Contradictions between documents or inside one (quote both places).
2. Exploits and degenerate strategies the rules allow (step by step).
3. Missing cases / undefined behaviour an implementer will hit (save/load, edge timing, zero/one camp left, all
   fronts at once, empty road, champion leaks, merchant/structure interplay).
4. Decisions that will feel bad to a player, with the reason.
5. The 5 most important changes you would make, ranked.
No praise, no summary of the docs. English. Cite the file and section for every point."""


def run(model, bundle, out, log):
    for attempt in range(3):
        try:
            r = subprocess.run(["opencode", "run", "-m", model, PROMPT], cwd=bundle, capture_output=True, text=True, timeout=2400)
            text = r.stdout.strip()
        except subprocess.TimeoutExpired:
            text = ""
        with open(log, "a", encoding="utf-8") as f:
            f.write(f"\n===== {time.strftime('%H:%M:%S')} {model} try {attempt}\n{text[-20000:]}\n")
        body = text.split("\n", 1)[1].strip() if text.startswith(">") and "\n" in text else text
        if len(body) > 800 and "Error:" not in body[:200]:
            (out / f"{model.replace('/', '_').replace(':', '_')}.md").write_text(f"<!-- {model} -->\n{body}\n", encoding="utf-8")
            return model, len(body)
    return model, 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bundle", required=True)
    ap.add_argument("--docs", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--models", required=True)
    a = ap.parse_args()
    bundle = Path(a.bundle)
    if bundle.exists():
        shutil.rmtree(bundle)
    bundle.mkdir(parents=True)
    subprocess.run(["git", "init", "-q", str(bundle)], check=True)
    (bundle / "opencode.json").write_text('{"$schema":"https://opencode.ai/config.json","permission":{"edit":"deny","bash":"deny"}}')
    for d in a.docs.split(","):
        shutil.copy(d, bundle / Path(d).name)
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(4) as ex:
        for m, n in ex.map(lambda m: run(m, str(bundle), out, out / "critique.log"), a.models.split(",")):
            print(m, n, flush=True)


if __name__ == "__main__":
    main()

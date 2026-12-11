#!/usr/bin/env python3
"""Free-model clarity audit of every rune mechanic description (user 9 Dec 2026: "what does Water's hydrostatic head
even do — did you fix the descriptions of mechanics like this?"). Text only, through work/tower_forge/forge.py (its own
git sandbox, the tool-less `designer` agent). One call per rune with its five abilities (TR + EN), two models each;
findings go to docs/research/desc_audit/report.json — Claude verifies every flag before changing a text.

  python3 tools/desc_audit.py
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "work/tower_forge"))
import forge  # noqa: E402

OUT = ROOT / "docs/research/desc_audit"
MODELS = ["opencode/muse-ember-1.1-free", "opencode-go/beam-contributor", "opencode-go/iceman-contributor-free", "openrouter/meta/muse-ember-1.1:free", "opencode/subq-savant-1.4-free",
          "opencode/deepseek-v4.1-flash-free", "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free", "openrouter/particle-ai/particle-1:free"]

PROMPT = """You audit player-facing mechanic descriptions of a tower-defence game (RuneCraft). Do not use tools.
A player who never read a manual must understand from ONE description: what triggers it, what it does, how much (the
{placeholders} become numbers in game) and on whom. Flag ONLY real problems:
- jargon or a literal translation that means nothing to a player (example already found: Turkish "Hidrostatik Baş" / "baş
  başına" = literal "hydrostatic head", meaningless; fixed to "Su Basıncı");
- a term used but never explained anywhere in the rune (a counter, a resource, a state);
- missing trigger / missing amount / ambiguous target; contradictions between TR and EN; awkward Turkish.
Do NOT flag style preferences or length. For every flag give the exact ability id, the language, the problem and a
corrected sentence (keep every {placeholder} exactly).

RUNE: {rune}
{texts}

Reply with ONE JSON object only: {"flags": [{"ability": "...", "lang": "tr|en", "problem": "...", "fix": "..."}]}"""


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    tr = json.loads((ROOT / "scripts/locale/tr.json").read_text())
    en = json.loads((ROOT / "scripts/locale/en.json").read_text())
    forge._rr.setdefault("audit", 0)
    only = [a for a in sys.argv[1:]]
    report = json.loads((OUT / "report.json").read_text()) if (only and (OUT / "report.json").exists()) else {}
    for rid in tr["runes"]:
        if only and rid not in only:
            continue
        lines = [f"identity TR: {tr['runes'][rid].get('identity', '')}", f"identity EN: {en['runes'].get(rid, {}).get('identity', '')}"]
        for aid, a in tr["runes"][rid]["abilities"].items():
            e = en["runes"].get(rid, {}).get("abilities", {}).get(aid, {})
            lines.append(f"- {aid}\n  TR name: {a.get('name')}\n  TR desc: {a.get('desc')}\n  TR short: {a.get('short')}"
                         f"\n  EN name: {e.get('name')}\n  EN desc: {e.get('desc')}\n  EN short: {e.get('short')}")
        prompt = PROMPT.replace("{rune}", rid).replace("{texts}", "\n".join(lines))
        report[rid] = []
        used: set = set()
        for _ in range(2):
            try:
                m, j = forge.ask(MODELS, "audit", prompt, None, avoid=used)
                used.add(m)
                report[rid].append({"model": m, "flags": j.get("flags", [])})
            except Exception as ex:
                report[rid].append({"model": "none", "error": str(ex)[:200]})
        (OUT / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=1))
        print(rid, sum(len(r.get("flags", [])) for r in report[rid]), flush=True)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""UI rules audit by agents (user 30 Nov: "make my requests general rules and have some agents act as controllers").

Each capture is checked against docs/UI_RULES.md by free vision models. Every reported violation names the screen,
the element, the rule number, the evidence and a construction fix. The tool's own measured 1:1 audit
(`scale_audit.txt` from tools/ui_scale_audit.gd) is attached as ground truth. Free-model findings are
hypotheses: Claude verifies each one before acting on it (UI_RULES §6).

    python3 tools/ui_rules_audit.py TAG DIR [--models hungerg,hy4] [--only 22_,24_]
    -> tests/artifacts/ui_rules_audit/TAG_<model>.json + TAG_summary.txt
"""
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "work/tower_forge"))
import forge  # noqa: E402

MODELS = {"hungerg": "opencode-go/hungerg-free", "hy4": "opencode-go/hy4-flash-free"}
FORMAT = ('Reply with ONE JSON object only: {"violations": [{"element": "where on screen", "rule": "e.g. 2.1", '
          '"evidence": "what you see, with px estimates", "fix": "construction change"}], "clean": ["rules you checked '
          'that hold"]}')


def prompt(rules: str, screen: str) -> str:
    return ("You are a strict UI COMPLIANCE AUDITOR for the game RuneCraft. Check this in-game capture ('" + screen +
            "') against EVERY rule below. Report only concrete, visible violations (overlaps, stretched or blurry art, "
            "misaligned or asymmetric decor, inconsistent fonts for the same role, oversized titles/names, empty areas, "
            "off-centre groups, elements crossing borders, helper text). No praise, no generic advice. If unsure, leave "
            "it out.\n\n=== RULES ===\n" + rules + "\n\n" + FORMAT)


def main(argv):
    models = ["hungerg"]
    only = []
    if "--models" in argv:
        i = argv.index("--models"); models = argv[i + 1].split(","); argv = argv[:i] + argv[i + 2:]
    if "--only" in argv:
        i = argv.index("--only"); only = argv[i + 1].split(","); argv = argv[:i] + argv[i + 2:]
    tag, shots = argv[0], Path(argv[1])
    rules = (ROOT / "docs/UI_RULES.md").read_text()
    out = ROOT / "tests/artifacts/ui_rules_audit"
    out.mkdir(parents=True, exist_ok=True)
    imgs = sorted(p for p in shots.glob("*.png") if not only or any(p.name.startswith(o) for o in only))
    lines = []
    for mk in models:
        results = {}
        for img in imgs:
            r = {"error": ""}
            for attempt in range(2):
                try:
                    r = forge.extract_json(forge.call(MODELS[mk], prompt(rules, img.stem), img.resolve(), timeout=300))
                    break
                except Exception as e:  # noqa: BLE001
                    r = {"error": str(e)[:300]}
                    time.sleep(10)
            results[img.name] = r
            for v in r.get("violations", [])[:12]:
                lines.append(f"[{mk}] {img.stem} · §{v.get('rule')} · {v.get('element')}: {v.get('evidence')} → {v.get('fix')}")
            if r.get("error"):
                lines.append(f"[{mk}] {img.stem} · ERROR {r['error'][:120]}")
            (out / f"{tag}_{mk}.json").write_text(json.dumps(results, indent=1, ensure_ascii=False))
            (out / f"{tag}_summary.txt").write_text("\n".join(lines))
            print(f"{mk} {img.name}: {len(r.get('violations', []))} violations", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])

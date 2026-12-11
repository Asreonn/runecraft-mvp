#!/usr/bin/env python3
"""Ruthless free-model critique of UI screenshots (user 6 Dec: "yeni menüleri beleş modellerle iterasyonlardan geçir").
Each image goes to every critic model (vision, free) with the RuneCraft UI rules and the user's past complaints;
replies are JSON (score, flaws with WHERE + construction fix). Claude verifies every flaw on the PNG before applying —
harsh critics hallucinate.

Safety (2026-12-01 escape incident): opencode runs in a scratch directory OUTSIDE this git tree, the images are copied
there, and the models get no project path.

  python3 tools/ui_critic.py SHOTS_DIR TAG [--models a,b] [--only substr]
  -> docs/research/ui_critic/<TAG>/<shot>__<model>.json + summary.md
"""
import json, os, re, shutil, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MODELS = ["opencode/nemotron-3.5-super-vl-free", "opencode/hy4-flash-free", "opencode/mimo-v2.6-flash-free"]
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")

CTX = ("Game: RuneCraft, a bright fantasy voxel tower defence. The image is a REAL screenshot (1920x1080) of an "
       "out-of-game MENU screen (main menu, settings, pause menu, account). Visual language: dark granite stone panels "
       "with a cyan rune channel on the top edge, cyan corner studs and side pips; light-stone carved buttons (gold = "
       "primary, red = danger); Eczar serif for titles, Nunito for everything else. "
       "Rules the designer must follow: UI art at 1:1 pixel scale (no stretching), nothing overlaps, content keeps >= 12 px "
       "inside borders, rows share one left edge and one label column, no helper/explainer text (a panel is its title "
       "plus the decision), no large empty areas, lively colours, 'UI is a game, not a dashboard'. "
       "The user previously complained: 'the header looks cheap, titles too big', 'fonts are inconsistent', 'margins / "
       "padding issues in Settings', 'too much empty space', 'it looks like a dashboard, not a game', 'plain default "
       "controls look out of place'.")
RULES = ("Rules for you: NO praise, NO hedging, NO generic advice. Find AT LEAST 6 concrete flaws; each must name WHERE "
         "(e.g. 'the slider in the Camera speed row', 'right column of the settings panel') and WHAT is wrong (alignment in "
         "px, inconsistent component, contrast, empty area, hierarchy, readability, a control that looks like a stock "
         "widget). Score anchors: 3 = jam game, 5 = generic asset-store menu, 7 = shippable indie (name the shipped game "
         "whose menus it matches), 9 = best in class. For every flaw give ONE fix stated as a construction change "
         "(size/colour/spacing numbers, which component to use), not a mood.")
FORMAT = ('Reply with ONE JSON object only: {"score": n, "verdict": "ship|no-ship", "user_complaints": {"header": "...", '
          '"fonts": "...", "padding": "...", "empty_space": "...", "dashboard": "...", "stock_controls": "..."}, '
          '"flaws": [{"where": "...", "what": "...", "fix": "..."}], "top_fix": "..."}')
PROMPT = "\n\n".join([CTX, RULES, FORMAT])


def extract_json(text):
    for m in re.finditer(r"```(?:json)?\s*(\{.*?\})\s*```", text, re.S):
        try:
            return json.loads(m.group(1))
        except Exception:
            pass
    s, e = text.find("{"), text.rfind("}")
    while s != -1 and e > s:
        try:
            return json.loads(text[s:e + 1])
        except Exception:
            s = text.find("{", s + 1)
    raise ValueError("no JSON")


def call(model, img, scratch, timeout=300):
    err = ""
    for attempt in range(2):
        try:
            p = subprocess.run(["opencode", "run", "-m", model, "-f", str(Path(img).resolve()), PROMPT], cwd=scratch, env={**os.environ, "PWD": str(scratch)},
                               capture_output=True, text=True, timeout=timeout)
            out = ANSI.sub("", p.stdout + p.stderr)
            return extract_json(out)
        except Exception as e:
            err = str(e)[:200]
            time.sleep(10)
    return {"error": err}


def main():
    shots, tag = Path(sys.argv[1]), sys.argv[2]
    models, only = MODELS, ""
    a = sys.argv[3:]
    for i, x in enumerate(a):
        if x == "--models": models = a[i + 1].split(",")
        if x == "--only": only = a[i + 1]
    out = ROOT / "docs/research/ui_critic" / tag
    out.mkdir(parents=True, exist_ok=True)
    scratch = Path(os.environ.get("UI_CRITIC_SCRATCH") or tempfile.mkdtemp(prefix="ui_critic_"))
    scratch.mkdir(parents=True, exist_ok=True)
    imgs = sorted(p for p in shots.glob("*.png") if only in p.name)
    for p in imgs:
        shutil.copy(p, scratch / p.name)
    jobs = [(img, m) for img in imgs for m in models]

    def run(job):
        img, m = job
        r = call(m, scratch / img.name, scratch)
        (out / f"{img.stem}__{m.split('/')[-1]}.json").write_text(json.dumps(r, ensure_ascii=False, indent=1))
        return img.stem, m, r

    lines = [f"# UI critique {tag}", ""]
    with ThreadPoolExecutor(3) as ex:
        for stem, m, r in ex.map(run, jobs):
            lines.append(f"## {stem} — {m.split('/')[-1]} — score {r.get('score', '?')} {r.get('verdict', r.get('error', ''))}")
            for f in r.get("flaws", [])[:10]:
                lines.append(f"- **{f.get('where', '')}**: {f.get('what', '')} → {f.get('fix', '')}")
            if r.get("top_fix"): lines.append(f"- TOP: {r['top_fix']}")
            lines.append("")
    (out / "summary.md").write_text("\n".join(lines))
    print(out / "summary.md")


if __name__ == "__main__":
    main()

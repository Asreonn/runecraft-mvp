#!/usr/bin/env python3
"""Free-model Turkish translation loop for RuneCraft locale text (user 30 Nov: "English is final; let the free models
loop among themselves to translate it into Turkish — one translates, another critiques, another fixes").

For every in-scope English string (keys whose English changed since a base locale, names excluded — names are the
glossary), per batch:
  1. TRANSLATE  (model A) fresh from English, with the glossary and the style guide;
  2. CRITIQUE   (model B) each line: meaning, natural Turkish, length, terminology, placeholders;
  3. FIX        (model C) only the lines the critic or the validator rejected;
  repeat 2–3 up to --rounds times. A deterministic validator (placeholders, BBCode, card-line length) runs after
  every step and its failures go to the fixer as issues too.
Nothing is written into scripts/locale: the result is OUT/tr_candidates.json + OUT/REPORT.md for Claude to review.

    python3 tools/tr_loop.py --base <pre-rewrite-en.json> --out docs/research/tr_loop  # historical run 2026-11-30; work/text_v2 and work/tr_loop copies deleted
"""
import argparse
import concurrent.futures as cf
import json
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TRANSLATOR = "opencode/deepseek-v4.1-flash-free"
CRITIC = "opencode-go/hungerg-free"
FIXER = "opencode/mimo-v2.6-flash-free"
FALLBACK = ["opencode/beam-free", "opencode/hy4-flash-free"]

STYLE = """STYLE (the game owner's words: "understandable, never a wall of text, and not caveman language"):
- Natural, fluent Turkish a player reads at a glance: full sentences with proper suffixes and verbs; never telegraphic
  noun piles, never word-for-word calques of English structure.
- Same meaning and every number/condition of the English, nothing added, nothing dropped. Concise: about as long as
  the English, shorter when Turkish allows.
- Keys ending in "short" or "_short" are card lines: one short phrase, at most 64 characters after placeholders.
- Keep every {placeholder} exactly (same names, same count). Percent goes before the number in Turkish: "%{pct}".
  Keep ×{x} multipliers, BBCode tags ([b], [color=...], [/color] …) and leading/trailing spaces exactly.
- Seconds = "sn", tiles = "karo". Game terms are capitalised exactly as in the glossary when they name a status,
  rune, ability or relic (e.g. "Yanma", "Zincir sekmesi")."""

CORE_TERMS = {
    "graft": "aşı", "grafted": "aşılı", "host": "konak", "donor": "verici", "rune": "rün", "tower": "kule",
    "castle": "kale", "relic / artifact": "eser", "camp boss": "kamp şampiyonu", "Mana Stone": "mana taşı",
    "merchant": "tüccar", "pack": "paket", "armory": "cephanelik", "inventory": "envanter", "stack": "yığın",
    "tick": "tik", "tile": "karo", "ground field": "zemin alanı", "field": "alan", "Chain jump": "Zincir sekmesi",
    "jump (of a chain)": "sekme", "side branch": "yan dal", "fragment": "parça", "summon": "çağrı",
    "mini (summon)": "mini", "trigger": "tetik / tetiklenme", "power": "güç", "cooldown": "bekleme süresi",
    "control resistance": "kontrol direnci", "armor": "zırh", "shield": "kalkan", "wave": "dalga", "path": "yol",
    "preparation time": "hazırlık süresi", "grade": "derece (G1–G5)", "native attack": "doğal saldırı",
}


def flat(d, p=""):
    out = {}
    for k, v in d.items():
        kk = f"{p}/{k}" if p else k
        if isinstance(v, dict):
            out.update(flat(v, kk))
        elif isinstance(v, str):
            out[kk] = v
    return out


def is_name(key):
    return key.endswith("/name") or key.endswith("_name") or key.endswith("_role")


def glossary(en, tr):
    g = dict(CORE_TERMS)
    for k, v in en.items():
        if (is_name(k) or k.split("/")[0] in ("statuses", "elements")) and k in tr and len(v) < 40:
            g[v] = tr[k]
    return g


PH = re.compile(r"\{[a-zA-Z0-9_]+\}")
TAG = re.compile(r"\[/?[a-z_]+(?:=[^\]]*)?\]")


def validate(key, en, trv):
    issues = []
    if not isinstance(trv, str) or not trv.strip():
        return ["empty"]
    if sorted(PH.findall(en)) != sorted(PH.findall(trv)):
        issues.append(f"placeholders must be exactly {sorted(PH.findall(en))}, got {sorted(PH.findall(trv))}")
    if sorted(TAG.findall(en)) != sorted(TAG.findall(trv)):
        issues.append("BBCode tags must match the English exactly")
    if en.startswith(" ") != trv.startswith(" ") or en.endswith(" ") != trv.endswith(" "):
        issues.append("keep the English leading/trailing space")
    if (key.endswith("short") or key.endswith("_short")) and len(PH.sub("00", trv)) > 64:
        issues.append(f"card line too long ({len(PH.sub('00', trv))} > 64 chars)")
    if re.search(r"[a-z]{3,}", trv) and trv == en:
        issues.append("not translated")
    return issues


def ask(model, prompt, workdir, log, tries=3):
    models = [model] + [m for m in FALLBACK if m != model]
    for attempt in range(tries):
        m = models[min(attempt, len(models) - 1)]
        try:
            r = subprocess.run(["opencode", "run", "-m", m, prompt], cwd=workdir, capture_output=True, text=True,
                               timeout=420)
            text = r.stdout + ("\n[stderr] " + r.stderr[-800:] if not r.stdout.strip() else "")
        except subprocess.TimeoutExpired:
            text = ""
        with open(log, "a", encoding="utf-8") as f:
            f.write(f"\n===== {time.strftime('%H:%M:%S')} {m} attempt {attempt + 1}\n{text[-6000:]}\n")
        blocks = re.findall(r"```(?:json)?\s*(\{.*?\})\s*```", text, re.S)
        cands = blocks or re.findall(r"(\{.*\})", text, re.S)
        for c in reversed(cands):
            try:
                return json.loads(c), m
            except json.JSONDecodeError:
                continue
    return None, None


def batches(keys, size):
    groups = {}
    for k in keys:
        g = re.sub(r"_(desc|short|name)$", "", k.rsplit("/", 1)[0] if k.startswith("runes/") else k)
        groups.setdefault(g, []).append(k)
    cur = []
    for g in groups.values():
        if cur and len(cur) + len(g) > size:
            yield cur
            cur = []
        cur += g
    if cur:
        yield cur


def run_batch(i, keys, en, gl, rounds, work, out):
    log = out / f"batch_{i:03d}.log"
    src = {k: en[k] for k in keys}
    gl_text = "\n".join(f"- {a} = {b}" for a, b in gl.items())
    head = f"You translate UI text of RuneCraft, a cosy runic-fantasy tower-defence game, from English to Turkish.\n{STYLE}\n\nGLOSSARY (English = Turkish; use these exact terms):\n{gl_text}\n"
    res, m = ask(TRANSLATOR, head + "\nTranslate every value. Reply ONLY with one JSON object {key: turkish} in a ```json block.\n\n```json\n" + json.dumps(src, ensure_ascii=False, indent=1) + "\n```", work, log)
    cur = {k: (res or {}).get(k, "") for k in keys}
    history = [{"step": "translate", "model": m, "tr": dict(cur)}]
    verdict = {}
    for rnd in range(rounds):
        pairs = {k: {"en": src[k], "tr": cur[k]} for k in keys}
        crit, cm = ask(CRITIC, head + "\nYou are a strict Turkish editor. For each key judge the Turkish against the English and the style rules: meaning kept, natural fluent Turkish (not literal, not telegraphic), concise, glossary terms, placeholders. Reply ONLY with a ```json block {key: {\"ok\": true|false, \"issues\": \"short concrete fix instructions in English, empty if ok\"}}.\n\n```json\n" + json.dumps(pairs, ensure_ascii=False, indent=1) + "\n```", work, log)
        verdict = {}
        for k in keys:
            v = (crit or {}).get(k, {"ok": True, "issues": ""})
            iss = [v.get("issues", "")] if not v.get("ok", True) and v.get("issues") else []
            iss += validate(k, src[k], cur[k])
            verdict[k] = [x for x in iss if x]
        history.append({"step": f"critique{rnd + 1}", "model": cm, "issues": {k: v for k, v in verdict.items() if v}})
        bad = {k: {"en": src[k], "tr": cur[k], "issues": verdict[k]} for k in keys if verdict[k]}
        if not bad:
            break
        fix, fm = ask(FIXER, head + "\nRewrite ONLY these Turkish lines so every listed issue is fixed (keep what was already right). Reply ONLY with a ```json block {key: corrected turkish}.\n\n```json\n" + json.dumps(bad, ensure_ascii=False, indent=1) + "\n```", work, log)
        for k, v in (fix or {}).items():
            if k in bad and isinstance(v, str) and v.strip():
                cur[k] = v
        history.append({"step": f"fix{rnd + 1}", "model": fm, "tr": {k: cur[k] for k in bad}})
    final_bad = {k: validate(k, src[k], cur[k]) for k in keys}
    result = {"keys": keys, "tr": cur, "open": {k: v for k, v in final_bad.items() if v},
              "critic_open": {k: v for k, v in verdict.items() if v}, "history": history}
    (out / f"batch_{i:03d}.json").write_text(json.dumps(result, ensure_ascii=False, indent=1), encoding="utf-8")
    return i, result


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True, help="English locale before the rewrite (keys that changed are in scope)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--batch", type=int, default=24)
    ap.add_argument("--rounds", type=int, default=3)
    ap.add_argument("--workers", type=int, default=3)
    ap.add_argument("--limit", type=int, default=0, help="only the first N batches (trial)")
    ap.add_argument("--models", default="", help="translator,critic,fixer (free quotas run out; swap without editing)")
    ap.add_argument("--fallback", default="", help="comma-separated fallback models")
    a = ap.parse_args()
    global TRANSLATOR, CRITIC, FIXER, FALLBACK
    if a.models:
        TRANSLATOR, CRITIC, FIXER = a.models.split(",")
    if a.fallback:
        FALLBACK = a.fallback.split(",")
    en = flat(json.loads((ROOT / "scripts/locale/en.json").read_text(encoding="utf-8")))
    tr = flat(json.loads((ROOT / "scripts/locale/tr.json").read_text(encoding="utf-8")))
    base = flat(json.loads(Path(a.base).read_text(encoding="utf-8")))
    keys = [k for k in en if base.get(k) != en[k] and not is_name(k) and k in tr]
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    work = out / "cwd"          # opencode runs in an empty folder: it must not read or edit the project
    work.mkdir(exist_ok=True)
    gl = glossary(en, tr)
    todo = list(batches(keys, a.batch))
    if a.limit:
        todo = todo[:a.limit]
    print(f"{len(keys)} keys in {len(todo)} batches", flush=True)
    done = {}
    with cf.ThreadPoolExecutor(a.workers) as ex:
        futs = [ex.submit(run_batch, i, b, en, gl, a.rounds, work, out) for i, b in enumerate(todo)
                if not (out / f"batch_{i:03d}.json").exists()]
        for i, b in enumerate(todo):
            p = out / f"batch_{i:03d}.json"
            if p.exists():
                done[i] = json.loads(p.read_text(encoding="utf-8"))
        for f in cf.as_completed(futs):
            i, r = f.result()
            done[i] = r
            print(f"batch {i}: {len(r['keys'])} keys, open {len(r['open'])}, critic-open {len(r['critic_open'])}", flush=True)
    cand = {}
    rows = []
    for i in sorted(done):
        r = done[i]
        for k in r["keys"]:
            cand[k] = r["tr"][k]
            rows.append(f"| `{k}` | {en[k]} | {tr.get(k, '')} | {r['tr'][k]} | {'; '.join(r['open'].get(k, []) + r['critic_open'].get(k, []))} |")
    (out / "tr_candidates.json").write_text(json.dumps(cand, ensure_ascii=False, indent=1), encoding="utf-8")
    (out / "REPORT.md").write_text("# Free-model TR loop\n\nTranslator %s · critic %s · fixer %s · %d rounds max\n\n| key | English | current TR | loop TR | open issues |\n|---|---|---|---|---|\n%s\n" % (TRANSLATOR, CRITIC, FIXER, a.rounds, "\n".join(r.replace("\n", "⏎") for r in rows)), encoding="utf-8")
    print(f"wrote {len(cand)} candidates", flush=True)


if __name__ == "__main__":
    sys.exit(main())

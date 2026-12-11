#!/usr/bin/env python3
"""Player-text rewrite with DeepSeek on OpenCode credit (user 6 Dec: "açıklama satırlarını düzelttir, çoğu
anlaşılmıyor; anlatır gibi olsun" — credit use optimised).

Credit rules: one shared style header per call, ~30 items per call, the model returns only JSON, every answer is cached
by the item's text hash (a rerun never pays twice), items whose text did not change are never re-sent.
Safety: opencode runs in a scratch dir outside this git tree with a pure-text prompt (no project paths).

  python3 tools/desc_rewrite.py collect GROUP           -> docs/research/desc_rewrite/GROUP.items.json
  python3 tools/desc_rewrite.py run GROUP [--model M]   -> GROUP.proposals.json (validated; rejects listed)
  python3 tools/desc_rewrite.py apply GROUP             -> writes accepted proposals into scripts/locale/{en,tr}.json
GROUPS: abilities (rune identity + ability desc/short), artifacts (desc/short/desc_roads), tree_explain (new
"what it does" lines for skill-tree unlock nodes, drafted from given facts).
"""
import hashlib, json, os, re, subprocess, sys, tempfile, time
from collections import OrderedDict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/research/desc_rewrite"
CACHE = OUT / "cache.json"
EN, TR = ROOT / "scripts/locale/en.json", ROOT / "scripts/locale/tr.json"
MODEL = "opencode/deepseek-v4.1-flash"
BATCH = 30
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
PH = re.compile(r"\{[a-z_0-9]+\}")

STYLE = """You rewrite player-facing texts of RuneCraft, a fantasy tower-defence game (towers carry runes; runes have
abilities; enemies walk a road to the castle). Players say many texts are hard to understand. Rewrite each text so a
new player understands it at first read, like a friend explaining it: say WHAT HAPPENS in the game, in plain words,
short active sentences. Rules:
- Keep EVERY fact and number; add no new facts, no advice, no flavour, no hype. Never invent a number.
- Keep every {placeholder} exactly as written (same braces and name), each at least once. Keep [b]/[color] tags.
- Capitalised game terms stay as given (Burn/Yanma, Cold/Soğuk, Freeze/Donma, Wet/Islaklık, Chain/Zincir ...).
- "desc": at most 2 short sentences. "short": one line, at most 60 characters when placeholders are short numbers.
- Turkish: natural, everyday Turkish (not a word-for-word translation); "sn" for seconds, "%{x}" for percent, no
  anglicisms (no "aktif", "HP" -> "can", "hit" -> "isabet/vuruş"). English: plain British English.
- If a text is already perfectly clear, return it unchanged.
Return ONE JSON object only: {"<id>": {"en": "...", "tr": "..."}, ...} with exactly the ids you were given."""


def load(p):
    return json.loads(p.read_text(), object_pairs_hook=OrderedDict)


def dig(d, path):
    for k in path:
        d = d[k]
    return d


def put(d, path, v):
    for k in path[:-1]:
        d = d.setdefault(k, OrderedDict())
    d[path[-1]] = v


def collect(group):
    en, tr = load(EN), load(TR)
    items = []
    if group == "abilities":
        for fam, r in en["runes"].items():
            if "identity" in r:
                items.append({"id": f"runes.{fam}.identity", "kind": "rune summary", "en": r["identity"], "tr": tr["runes"][fam]["identity"]})
            for ab, a in r.get("abilities", {}).items():
                for f in ("desc", "short"):
                    if f in a:
                        items.append({"id": f"runes.{fam}.abilities.{ab}.{f}", "kind": f"{f} of ability '{a.get('name', ab)}' ({fam} rune)",
                                      "en": a[f], "tr": tr["runes"][fam]["abilities"][ab][f]})
    elif group == "artifacts":
        for k, v in en["ui"].items():
            m = re.match(r"artifact_([A-Z]\d+)_(desc|short|desc_roads)$", k)
            if m:
                items.append({"id": f"ui.{k}", "kind": f"{m.group(2)} of artifact '{en['ui'].get('artifact_%s_name' % m.group(1), '')}'",
                              "en": v, "tr": tr["ui"][k]})
    elif group == "tree_explain":
        items = json.loads((OUT / "tree_explain.facts.json").read_text())
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{group}.items.json").write_text(json.dumps(items, ensure_ascii=False, indent=1))
    print(len(items), "items")


def h(item):
    return hashlib.sha1(json.dumps([item["en"], item["tr"], item.get("kind", ""), item.get("facts", "")], ensure_ascii=False).encode()).hexdigest()[:16]


EXPLAIN = """You write one short explanation line for nodes of RuneCraft's skill tree (a fantasy tower-defence game). Each
node unlocks something; players do not understand what. Using ONLY the given facts, explain in plain words what the
player gets and how it changes their game, like a friend explaining it. 1-2 short sentences, at most 160 characters.
No numbers that are not in the facts, no hype, no advice. Turkish: natural everyday Turkish, "sen" form, no
anglicisms (tower = kule, rune = rün, relic = eser, graft = aşı, tower body = kule gövdesi, merchant = tüccar,
supporter = destekçi). Return ONE JSON object only: {"<id>": {"en": "...", "tr": "..."}, ...}."""


def call(model, items, scratch):
    if items and items[0].get("kind") == "explain":
        body = "\n".join(json.dumps({"id": it["id"], "node": it["node"], "facts": it["facts"]}, ensure_ascii=False) for it in items)
        prompt = EXPLAIN + "\n\nNODES (one JSON per line):\n" + body
    else:
        body = "\n".join(json.dumps({"id": it["id"], "what": it.get("kind", ""), "en": it["en"], "tr": it["tr"]}, ensure_ascii=False) for it in items)
        prompt = STYLE + "\n\nTEXTS (one JSON per line):\n" + body
    for attempt in range(3):
        try:
            p = subprocess.run(["opencode", "run", "-m", model, prompt], cwd=scratch, capture_output=True, text=True, timeout=600)
            out = ANSI.sub("", p.stdout)
            s, e = out.find("{"), out.rfind("}")
            return json.loads(out[s:e + 1])
        except Exception as ex:
            print("retry", attempt, str(ex)[:120], file=sys.stderr)
            time.sleep(8)
    return {}


def visible_len(s):
    return len(PH.sub("99", re.sub(r"\[/?[a-z]+[^\]]*\]", "", s)))


def check(it, prop):
    errs = []
    if it.get("kind") == "explain":
        for lang in ("en", "tr"):
            new = prop.get(lang, "")
            if not isinstance(new, str) or not new.strip():
                errs.append(f"{lang}: empty")
            elif len(new) > 200:
                errs.append(f"{lang}: too long ({len(new)})")
            elif PH.search(new):
                errs.append(f"{lang}: placeholder in a new line")
        return errs
    for lang in ("en", "tr"):
        new = prop.get(lang, "")
        if not isinstance(new, str) or not new.strip():
            errs.append(f"{lang}: empty"); continue
        old = it[lang]
        if sorted(set(PH.findall(new))) != sorted(set(PH.findall(old))):
            errs.append(f"{lang}: placeholders {sorted(set(PH.findall(old)))} -> {sorted(set(PH.findall(new)))}")
        if sorted(re.findall(r"(?<![{\w])\d+(?:[.,]\d+)?", PH.sub("", new))) != sorted(re.findall(r"(?<![{\w])\d+(?:[.,]\d+)?", PH.sub("", old))) and it.get("kind") != "explain":
            errs.append(f"{lang}: numbers changed")
        if re.findall(r"\[/?(\w+)", new) != re.findall(r"\[/?(\w+)", old):
            errs.append(f"{lang}: tags changed")
        if ".short" in it["id"] or it["id"].endswith("_short"):
            if visible_len(new) > 64:
                errs.append(f"{lang}: short too long ({visible_len(new)})")
    return errs


def run(group, model):
    items = json.loads((OUT / f"{group}.items.json").read_text())
    cache = json.loads(CACHE.read_text()) if CACHE.exists() else {}
    todo = [it for it in items if f"{model}|{h(it)}" not in cache]
    print(f"{len(items)} items, {len(todo)} to send in {(len(todo) + BATCH - 1) // BATCH} calls")
    scratch = Path(tempfile.mkdtemp(prefix="desc_rewrite_"))
    batches = [todo[i:i + BATCH] for i in range(0, len(todo), BATCH)]
    with ThreadPoolExecutor(3) as ex:
        for batch, res in zip(batches, ex.map(lambda b: call(model, b, scratch), batches)):
            for it in batch:
                if it["id"] in res:
                    cache[f"{model}|{h(it)}"] = res[it["id"]]
            CACHE.write_text(json.dumps(cache, ensure_ascii=False, indent=0))
    props, rejects, same = [], [], 0
    for it in items:
        p = cache.get(f"{model}|{h(it)}")
        if p is None:
            rejects.append({"id": it["id"], "why": ["no answer"]}); continue
        errs = check(it, p)
        if errs:
            rejects.append({"id": it["id"], "why": errs, "proposal": p}); continue
        if p["en"] == it["en"] and p["tr"] == it["tr"]:
            same += 1; continue
        props.append({"id": it["id"], "old": {"en": it["en"], "tr": it["tr"]}, "new": {"en": p["en"], "tr": p["tr"]}})
    (OUT / f"{group}.proposals.json").write_text(json.dumps({"accepted": props, "rejected": rejects, "unchanged": same}, ensure_ascii=False, indent=1))
    print(f"proposals {len(props)}, rejected {len(rejects)}, unchanged {same}")


def apply(group, skip=()):
    data = json.loads((OUT / f"{group}.proposals.json").read_text())
    en, tr = load(EN), load(TR)
    n = 0
    for p in data["accepted"]:
        if p["id"] in skip:
            continue
        path = p["id"].split(".")
        put(en, path, p["new"]["en"]); put(tr, path, p["new"]["tr"]); n += 1
    EN.write_text(json.dumps(en, ensure_ascii=False, indent=2) + "\n")
    TR.write_text(json.dumps(tr, ensure_ascii=False, indent=2) + "\n")
    print("applied", n)


if __name__ == "__main__":
    cmd, group = sys.argv[1], sys.argv[2]
    model = sys.argv[sys.argv.index("--model") + 1] if "--model" in sys.argv else MODEL
    {"collect": lambda: collect(group), "run": lambda: run(group, model), "apply": lambda: apply(group)}[cmd]()

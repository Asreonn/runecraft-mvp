"""Full checklist of every run v3 effect item (user, 10 Dec 2026: "give the free model the full list, nothing may be
missed"): v3 artifacts (data/artifacts_v3.json keep/new/start, keep = artifacts_v1 code with v3 params) and every
faith-tree node (data/meta/faith_tree_v1.json), each with its EN/TR name + description and its data (mods, hook, params,
effects, unlock). Output: JSON list + markdown chunks for parallel reviewers.

    python3 tools/effect_items.py OUT_DIR [--chunk 20]
"""
import argparse, json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--chunk", type=int, default=20)
    a = ap.parse_args()
    en = json.load(open(ROOT / "scripts/locale/en.json"))["ui"]
    tr = json.load(open(ROOT / "scripts/locale/tr.json"))["ui"]
    v1 = json.load(open(ROOT / "data/artifacts_v1.json"))
    v1a = v1.get("artifacts", v1)
    v3 = json.load(open(ROOT / "data/artifacts_v3.json"))
    ft = json.load(open(ROOT / "data/meta/faith_tree_v1.json"))
    items = []
    for sec in ("start", "keep", "new"):
        for aid, d in v3[sec].items():
            it = {"group": f"artifact_{sec}", "id": aid}
            if sec == "keep":
                base = v1a.get(aid, {})
                it["name_en"] = en.get(base.get("name_key", f"artifact_{aid}_name"), "")
                it["name_tr"] = tr.get(base.get("name_key", f"artifact_{aid}_name"), "")
                it["desc_en"] = en.get(base.get("desc_key", f"artifact_{aid}_desc"), "")
                it["desc_tr"] = tr.get(base.get("desc_key", f"artifact_{aid}_desc"), "")
                it["v1_data"] = {k: base.get(k) for k in ("kind", "params", "counter") if k in base}
            else:
                it["name_en"], it["desc_en"] = (d.get("en") or ["", ""])[:2]
                it["name_tr"], it["desc_tr"] = (d.get("tr") or ["", ""])[:2]
            it["data"] = {k: v for k, v in d.items() if k not in ("en", "tr", "icon")}
            items.append(it)
    for n in ft["nodes"]:
        if n.get("kind") == "root" and not n.get("effects") and not n.get("unlock"):
            continue
        nk = n.get("name_key", f"ft_{n['id']}")
        items.append({"group": f"faith_{n.get('region', '?')}", "id": n["id"], "name_en": en.get(nk, ""),
                      "name_tr": tr.get(nk, ""), "desc_en": en.get(nk + "_desc", ""), "desc_tr": tr.get(nk + "_desc", ""),
                      "data": {k: n.get(k) for k in ("kind", "ranks", "effects", "unlock", "arm") if n.get(k) is not None}})
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / "items.json").write_text(json.dumps(items, ensure_ascii=False, indent=1))
    chunks = [items[i:i + a.chunk] for i in range(0, len(items), a.chunk)]
    for ci, ch in enumerate(chunks, 1):
        lines = [f"# Effect items, chunk {ci:02d} ({len(ch)} items)", ""]
        for it in ch:
            lines.append(f"## {it['id']} — {it['name_en']} / {it['name_tr']}  ({it['group']})")
            lines.append(f"- claim EN: {it['desc_en']}")
            lines.append(f"- claim TR: {it['desc_tr']}")
            if it.get("v1_data"):
                lines.append(f"- artifacts_v1 entry: `{json.dumps(it['v1_data'], ensure_ascii=False)}`")
            lines.append(f"- data: `{json.dumps(it['data'], ensure_ascii=False)}`")
            lines.append("")
        (out / f"chunk_{ci:02d}.md").write_text("\n".join(lines))
    print(len(items), "items,", len(chunks), "chunks")


if __name__ == "__main__":
    main()

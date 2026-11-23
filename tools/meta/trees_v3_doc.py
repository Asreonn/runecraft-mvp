#!/usr/bin/env python3
"""ST3: print the two trees as a Markdown branch list (real node counts, costs, effects in Turkish from the same
locale templates the game uses). python3 tools/meta/trees_v3_doc.py > docs/design/skill_trees_v3_nodes.md"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
G = json.loads((ROOT / "data/meta/grace_v3.json").read_text())
S = json.loads((ROOT / "data/meta/spec_v3.json").read_text())
UI = json.loads((ROOT / "scripts/locale/tr.json").read_text())["ui"]


def t(k, **a):
    s = UI.get(k, k)
    for x, v in a.items():
        s = s.replace("{" + x + "}", str(v))
    return s


def word(k, v):
    return UI.get("st3_w_%s_%s" % (k, v), str(v))


def flt(f):
    parts = []
    for k in ("status", "element", "rune", "unit", "mechanic"):
        if k in f:
            vs = f[k] if isinstance(f[k], list) else [f[k]]
            parts.append(", ".join(word(k, x) for x in vs))
    if "dot" in f: parts.append(t("st3_w_dot") if f["dot"] else t("st3_w_hit"))
    if "native" in f: parts.append(t("st3_w_native") if f["native"] else t("st3_w_graft"))
    if f.get("summon"): parts.append(t("st3_w_summon"))
    return " (" + ", ".join(parts) + ")" if parts else ""


def pct(v):
    return ("%+d %%" % round(v * 100)) if abs(v * 100 - round(v * 100)) < 0.05 else ("%+.1f %%" % (v * 100))


def line(e):
    st, kind = e["stat"], e["kind"]
    f = flt(e.get("filter", {}))
    if kind == "unlock":
        return t("st3_un_" + e["category"], v=word(e["category"], e["value"]))
    if kind == "flag":
        if st == "effect_flag": return t("st3_flag_" + e["value"].replace(".", "_"))
        if st == "rune_pool_exclude": return t("st3_fx_rune_pool_exclude", v=word("tag", e["value"]))
        return t("st3_fx_" + st)
    if kind == "set": return t("st3_fx_%s_set" % st, v=e["value"]) + f
    if kind == "flat":
        v = float(e["value"])
        if st in ("crit_chance", "shop_first_discount"): return t("st3_fx_" + st, v=pct(v)) + f
        return t("st3_fx_" + st, v=("%+d" % round(v)) if abs(v - round(v)) < 1e-3 else "%+.2f" % v) + f
    s = pct(float(e["value"]))
    if kind == "more": s = t("st3_more", v=s)
    return t("st3_fx_" + st, v=s) + f


def dump(tree, head, title_key):
    out = ["## " + head, ""]
    by = {n["id"]: n for n in tree["nodes"]}
    for br in tree["branches"]:
        ns = [n for n in tree["nodes"] if n["branch"] == br]
        out.append("### %s (%d düğüm, %d puan)" % (t(title_key + br), len(ns), sum(n["cost"] for n in ns)))
        for n in ns:
            tier = n["tier"] if isinstance(n["tier"], str) else "kademe %d" % n["tier"]
            extra = []
            if n["start_open"]: extra.append("başlangıçta açık")
            if n.get("excludes"): extra.append("dışlama: " + n["excludes"])
            if n.get("eligibility"): extra.append("şart: " + json.dumps(n["eligibility"], ensure_ascii=False))
            if n.get("requirements"): extra.append("deneyim: " + ", ".join("%s ≥ %d" % (r["stat"], r["min"]) for r in n["requirements"]))
            out.append("- **%s** `%s` · %s · %d puan · önkoşul: %s%s — %s" % (t("st3_" + n["id"]), n["id"], tier, n["cost"],
                       " / ".join(n["prerequisites"]) or "—", (" · " + "; ".join(extra)) if extra else "",
                       "; ".join(line(e) for e in n["effects"]) or "—"))
        out.append("")
    return out


lines = ["# İki ağaç v3 — düğüm listesi (veriden üretildi: tools/meta/trees_v3_doc.py)", "",
         "Lütuf: %d düğüm (%d satın alınabilir, %d puan). Uzmanlık: %d düğüm, %d KRP toplam, tahsis tavanı %s." % (
             len(G["nodes"]), sum(1 for n in G["nodes"] if not n["start_open"]), sum(n["cost"] for n in G["nodes"] if not n["start_open"]),
             len(S["nodes"]), sum(n["cost"] for n in S["nodes"]),
             json.loads((ROOT / "data/meta/progression_v1.json").read_text())["spec"]["points_cap"]), ""]
lines += dump(S, "Uzmanlık (yukarı)", "st3_sector_")
lines += ["Köprüler (iki yönlü alternatif yollar): " + ", ".join("%s↔%s" % (a, b) for a, b in S.get("bridges", [])), ""]
lines += dump(G, "Lütuf (aşağı)", "st3_branch_")
print("\n".join(lines))

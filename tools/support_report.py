#!/usr/bin/env python3
"""Supporter system v1 report (2026-11-24): the 14 supporter bodies and the projection matrix of every rune ability in
both modes, straight from data/supporter_bodies_v1.json + data/support_projections_v1.json + data/rune_mechanics_v1.json
(the same operator table scripts/support/support_data.gd reads).

    python3 tools/support_report.py > docs/design/supporter/SUPPORTER_MATRIX.md
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SB = json.loads((ROOT / "data/supporter_bodies_v1.json").read_text())["bodies"]
PJ = json.loads((ROOT / "data/support_projections_v1.json").read_text())
SPEC = json.loads((ROOT / "data/rune_mechanics_v1.json").read_text())


def rune_tags(rid):
    r = SPEC["runes"][rid]
    out = [r.get("element", "physical")]
    for a in r["abilities"]:
        if a["grade"] == 1:
            for o in a.get("graft", {}).get("ops", {}).values():
                if o.get("family") == "ApplyStatus" and o.get("status") not in out:
                    out.append(o["status"])
    if r.get("kind") in ("volcano", "golem", "hive"):
        out.append("summon")
    return out


def status_of(a):
    for o in a.get("graft", {}).get("ops", {}).values():
        if o.get("family") == "ApplyStatus":
            return o["status"]
    return ""


def host_status(r, a):
    best, bg = "", -1
    for b in r["abilities"]:
        if b["grade"] < a["grade"] and b["grade"] > bg and status_of(b):
            best, bg = status_of(b), b["grade"]
    return best


def fam(a):
    for o in a.get("graft", {}).get("ops", {}).values():
        return o.get("family", "")
    return ""


def sub(v, env):
    if isinstance(v, str) and v.startswith("$"):
        return env.get(v, v)
    if isinstance(v, list):
        out = []
        for x in v:
            s = sub(x, env)
            for y in (s if isinstance(s, list) else [s]):
                if y and y not in out:
                    out.append(y)
        return out
    if isinstance(v, dict):
        return {k: sub(x, env) for k, x in v.items()}
    return v


def text(o):
    k = o["kind"]
    if k in ("amp", "vuln"):
        return "%s %s %+.0f%%%s" % (k, "/".join(o.get("tags", [])), 100 * o["pct"], " ×taban" if o.get("of_base") else "")
    if k == "extend":
        parts = ["%s %+d" % (p, v) for p, v in o.get("add", {}).items()] + ["%s ×%.2f" % (p, v) for p, v in o.get("mult", {}).items()]
        st = (" [%s]" % o["status"]) if o.get("status") else ""
        return "extend %s%s: %s%s" % (o["family"], st, ", ".join(parts), " · 0→1 grant" if o.get("grant") else "")
    if k == "status_patch":
        return "status_patch [%s] %s" % (o["status"], ", ".join("%s +%s" % kv for kv in o["patch"].items()))
    if k in ("speed", "slow", "armor_down", "heal_cut", "control_taken"):
        return "%s %+.0f%%" % (k, 100 * o.get("pct", 0))
    if k == "jolt":
        return "Sarsıntı (olay, %.1f sn bekleme)" % o.get("cooldown_s", 2.5)
    if k == "hop_refund":
        return "sekme hakkı korunur (2 → 2)"
    return k


lines = ["# Supporter v1 — gövde kataloğu ve projeksiyon matrisi (veriden üretildi: tools/support_report.py)", "",
         "Kaynak: `data/supporter_bodies_v1.json`, `data/support_projections_v1.json` (operatör tablosu), "
         "`data/rune_mechanics_v1.json`. Sayılar plan başlangıcıdır, ölçülmüş denge değildir.", "",
         "## 14 Supporter gövdesi", "",
         "| ID | TR | EN | Nadirlik | Kapsama | Saat | Etkinlik | Hedef politikası |", "|---|---|---|---|---|---|---:|---|"]
for bid, b in SB.items():
    cv = {k: v for k, v in b["coverage"].items() if k != "provider"}
    ck = {k: v for k, v in b["clock"].items() if k != "kind"}
    lines.append("| `%s` | %s | %s | %s | %s %s | %s %s | %.2f | %s |" % (bid, b["tr"], b["en"], b["rarity"], b["coverage"]["provider"],
                 json.dumps(cv, ensure_ascii=False), b["clock"]["kind"], json.dumps(ck) if ck else "", b["potency"],
                 json.dumps(b.get("target_policy", {}))))
lines += ["", "Derece etkinliği: %s. İlk graft donör derecesi ölçeği: %s." % (PJ["grade_potency"], PJ["donor_grade_scale"]),
          "Ana rün (derinlik 0): dost amp %s, düşman vuln %s (G1–G5, koşulsuz)." % (PJ["base"]["ally_pct"], PJ["base"]["enemy_pct"]), "",
          "## Projeksiyon matrisi (%d yetenek × 2 mod)" % sum(len(r["abilities"]) for r in SPEC["runes"].values()), "",
          "| Rün | G | Yetenek | Operatör | Etiketler | Dost | Düşman |", "|---|---:|---|---|---|---|---|"]
missing = []
for rid, r in SPEC["runes"].items():
    for a in r["abilities"]:
        op = a["v4"]["operator"]
        row = PJ["operators"].get(op)
        if row is None:
            missing.append("%s.%s" % (rid, a["id"]))
            lines.append("| %s | %d | %s | %s | — | **UNRESOLVED** | **UNRESOLVED** |" % (rid, a["grade"], a["id"], op))
            continue
        env = {"$rune": rune_tags(rid), "$family": fam(a), "$status": status_of(a), "$host_status": host_status(r, a)}
        al, en = sub(row["ally"], env), sub(row["enemy"], env)
        lines.append("| %s | %d | %s | %s | %s | %s | %s |" % (rid, a["grade"], a["id"], op, "/".join(sub(row.get("tags", []), env)), text(al), text(en)))
lines += ["", "Çözülmeyen: %s" % (", ".join(missing) if missing else "yok")]
print("\n".join(lines))

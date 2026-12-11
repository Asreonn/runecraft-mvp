#!/usr/bin/env python3
"""Rune / graft / mechanics review report from the one mechanics spec (data/rune_mechanics_v1.json).

    python3 tools/rune_report.py [--out docs/RUNES_REPORT.md]

Every number comes from the spec; nothing is typed by hand. Turkish, for the user's review (2026-11-09:
"rünleri, aşıları ve mekanikleri; her rünün kendi mekaniği, genel mekanikler; bir md rapor; bir elden geçireceğim").
"""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def num(v):
    if isinstance(v, bool):
        return "evet" if v else "hayır"
    if isinstance(v, (int, float)):
        s = f"{float(v):.3f}".rstrip("0").rstrip(".")
        return s.replace(".", ",")
    if isinstance(v, list):
        return ", ".join(num(x) for x in v)
    return str(v)


def fill(text, values):
    def rep(m):
        key = m.group(1)
        if key in values:
            return num(values[key])
        if key.endswith("_pct") and key[:-4] in values and isinstance(values[key[:-4]], (int, float)):
            return num(values[key[:-4]] * 100)
        return m.group(0)
    return re.sub(r"\{([a-z0-9_]+)\}", rep, text)


def template_values(spec, r, g):
    """The game's own description values (scripts/rune_lib.gd _tmpl)."""
    sec = spec.get("coefficients", {}).get("area_secondary_damage", 1.0)
    vals = {"freeze_immunity": spec.get("statuses", {}).get("cold", {}).get("reapply_immunity_s", 0.0)}
    for k, v in r.get("grades", {}).get(g, {}).items():
        if isinstance(v, (int, float)) and not isinstance(v, bool) and k in ("trail_dps", "pool_dps"):
            v = v * sec
        vals[k] = v
    for key, op in r.get("ops", {}).items():
        if op.get("family") == "AreaImpact" and isinstance(op.get("frac"), (int, float)):
            vals[key + "_frac"] = op["frac"] * sec
    return vals


def export_text(spec, export, values):
    fam_tr = spec.get("family_tr", {})
    parts = []
    for name, op in export.items():
        fam = op.get("family", "?")
        extras = []
        for k, v in op.items():
            if k == "family":
                continue
            if isinstance(v, str) and v.startswith("$"):
                v = values.get(v[1:], v)
            extras.append(f"{k} {num(v) if not isinstance(v, dict) else '…'}")
        parts.append(f"`{name}` → {fam_tr.get(fam, fam)} ({', '.join(extras)})")
    return "; ".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="docs/RUNES_REPORT.md")
    ap.add_argument("--check", action="store_true", help="Fail if the committed report differs from the current spec")
    args = ap.parse_args()
    spec = json.loads((ROOT / "data/rune_mechanics_v1.json").read_text(encoding="utf-8"))
    out = []
    w = out.append
    w("# RuneCraft — Rünler, aşılar ve mekanikler (inceleme raporu)")
    w("")
    w("Kaynak: `data/rune_mechanics_v1.json` (oyunun ve Python referansının okuduğu tek mekanik spec). "
      "Bütün sayılar spec'ten otomatik alındı (`python3 tools/rune_report.py`); elle yazılmış sayı yok. "
      "Karo = 2 birim; süreler saniye. Notlar/öneriler için her bölümün altında boş satır bırakıldı.")
    w("")
    w("## İçindekiler")
    w("1. Genel mekanikler — model, olaylar (taşıyıcılar), aşı kuralları, katsayılar, bütçeler, durumlar, etkileşimler, ekonomi")
    w("2. Rünler — her rünün kimliği, G1–G5 sayıları, yetenekleri ve aşıyla verdiği paket")
    w("")

    # ---------------------------------------------------------------- general
    w("## 1. Genel mekanikler")
    w("")
    w("### 1.1 Model (tek cümle)")
    w("Her yetenek bir **olay** üretir. Bir aşı o olaya abone olur; olay her olduğunda verici rün, **yalnız seçilmiş "
      "yeteneği ve onun alt ağacını** ev sahibinin elementine, durumuna, taşıyıcısına ve soyuna uyarlayarak uygular "
      "(seçimsiz eski verici her açık yeteneği ayrı seçim gibi taşır). Kodda rün çiftine özel kural yoktur; "
      "her rün bir JSON girdisidir.")
    w("")
    w("**İlkeler (spec `principles`):**")
    for p in spec.get("principles", []):
        w(f"- {p}")
    w("")
    ref = spec.get("reference", {})
    w(f"Referans: saldırı aralığı {num(ref.get('attack_period_s'))} sn, tik {num(ref.get('tick_s'))} sn, alan tiki "
      f"{num(ref.get('field_tick_s'))} sn, kule menzili {num(ref.get('tower_range_tiles'))} karo.")
    w("")

    w("### 1.2 Olaylar / taşıyıcılar")
    w("Aşı bir yeteneğin olayına takılır. Taşıyıcı yalnız **ne zaman** çalışacağını ve tetik sıklığını (N) belirler; "
      "vNext'te taşıyıcı katsayısı, taşıyıcı dışı azaltma ya da izin listesi yoktur: her mekanik her yuvada çalışır.")
    w("")
    w("| Taşıyıcı | Ne zaman |")
    w("|---|---|")
    for cid, c in spec.get("carriers", {}).items():
        w(f"| `{cid}` | {c.get('tr', '')} |")
    w("")

    w("### 1.3 Aşı kuralları (Rune Kit vNext)")
    vn = spec.get("vnext", {})
    pv = vn.get("pressure", {})
    w(f"- **Tek seçilmiş mekanik:** verici yalnız seçtiği yeteneği ve o yeteneğin alt ağacını taşır (`graft_pick_mode` = `{spec.get('graft_pick_mode')}`).")
    w("- **Bağlam mirası:** eklenen etkiler ev sahibinin elementini, hedefini, konumunu ve soyunu alır; dönüştürücüler (ör. Yığılma, Yoğunluk, Bulaşma) ev sahibinin mevcut durumunu değiştirir, yoksa `imprint` taşıyıcı durumu oluşur.")
    w(f"- **Güç:** R = max(1, N/N0) ({num(pv.get('window_s'))} sn pencere); temas başına hasar × R^-{num(pv.get('alpha'))} × {num(pv.get('depth_base'))}^(derinlik−1) × Q "
      f"(Q = 1 + {num(pv.get('quality_host_grade'))} × max(0, ev sahibi grade − verici grade)); ekonomi R^-{num(pv.get('economy_alpha'))}. Sayı, süre, yarıçap ölçeklenmez.")
    w(f"- **Gerçekleşen yoğunluk:** {pv.get('note', '')}")
    w(f"- **Kaldırılan sınırlar:** {', '.join(vn.get('removed_caps', []))}.")
    w(f"- **Soy (lineage):** {vn.get('lineage', '')}")
    ctl = vn.get("control", {})
    w(f"- **Kontrol doygunluğu:** {ctl.get('note', '')} (saniye başına +{num(ctl.get('resist_per_s'))}, en çok {num(ctl.get('resist_max'))}, {num(ctl.get('decay_after_s'))} sn sonra söner, boss tabanı {num(ctl.get('boss_base'))}).")
    w(f"- **Grade bütçeleri:** {', '.join(f'G{i+1} {num(x)}' for i, x in enumerate(vn.get('grade_budget', [])))} (referans 1,5 sn saldırı başına; yeteneklerce paylaşılır).")
    w("")
    w("### 1.4 Evrensel adaptörler")
    for k, v in vn.get("adapters", {}).items():
        w(f"- **{k}:** {v.get('note', '') if isinstance(v, dict) else v}")
    w("")

    w("### 1.5 Durumlar")
    w("| Durum | Tür | Not |")
    w("|---|---|---|")
    for sid, s in spec.get("statuses", {}).items():
        note = "; ".join(f"{k} {num(v)}" for k, v in s.items() if k not in ("tr", "kind") and not isinstance(v, (dict, list)))
        w(f"| {s.get('tr', sid)} (`{sid}`) | {s.get('kind', '')} | {note} |")
    w("")
    ep = spec.get("event_phases", {})
    if ep.get("order"):
        w(f"**Olay içi sıra:** {' → '.join(ep['order'])}. {ep.get('note', '')}")
        w("")

    w("### 1.6 Rünler arası etkileşimler")
    for it in spec.get("interactions", []):
        w(f"- **{it.get('id')}:** {it.get('tr', '')}")
    w("")

    w("### 1.7 Craft ekonomisi")
    e = spec.get("economy", {})
    for k, v in e.get("currencies", {}).items():
        w(f"- **{k}:** {v}")
    rb = e.get("rune_buy_g1_mana", {})
    w(f"- **Rün satın alma (G1):** {rb.get('default')} mana, çağırma rünleri {rb.get('summon')} mana.")
    cb = e.get("combine", {})
    w(f"- **Birleştirme:** {cb.get('rule', '')} Ücret: (hedef grade − 1) × {cb.get('fee_mana_per_target_grade_minus_1')} mana.")
    gf = e.get("graft_fee", {})
    w(f"- **Aşı ücreti:** {gf.get('formula')} mana (N = {gf.get('N')}); verici tüketilir; kurulum {gf.get('build_order')}.")
    gr = e.get("graft_remove", {})
    w(f"- **Aşı sökme:** {gr.get('returns', '')}; ücret {gr.get('fee', '')}.")
    w(f"- **Satış:** kule ödenen bedelin %{num(e.get('sell', {}).get('tower_refund_pct_of_paid', 0) * 100)}'i.")
    bal = spec.get("balance", {})
    if bal:
        w(f"- **Denge hedefi:** G1 DPS {num(bal.get('g1_dps'))}, grade başına ×{num(bal.get('per_grade'))}; roller "
          + ", ".join(f"{k} ×{num(v)}" for k, v in bal.get("roles", {}).items()) + f". {bal.get('why', '')}")
    w("")
    w("> Notlarım:")
    w("")

    # ---------------------------------------------------------------- runes
    w("## 2. Rünler")
    w("")
    runes = sorted(spec.get("runes", {}).items(), key=lambda kv: kv[1].get("order", 99))
    w("| # | Rün | Tür | Element | Rol | Kimlik |")
    w("|---:|---|---|---|---|---|")
    el_tr = spec.get("element_tr", {})
    for rid, r in runes:
        w(f"| {r.get('order')} | {r.get('tr', rid)} (`{rid}`) | {r.get('kind', '')} | {el_tr.get(r.get('element'), r.get('element', ''))} | "
          f"{r.get('balance', {}).get('role', '')} | {r.get('identity_tr', '')} |")
    w("")
    for rid, r in runes:
        grades = r.get("grades", {})
        w(f"### 2.{r.get('order')} {r.get('tr', rid)} (`{rid}`)")
        w(f"*{r.get('identity_tr', '')}*  ")
        w(f"Tür: {r.get('kind', '')} · element: {el_tr.get(r.get('element'), r.get('element', ''))} · rol: "
          f"{r.get('balance', {}).get('role', '')} · satın alma: {r.get('buy', '')}")
        w("")
        keys = []
        for g in grades.values():
            for k, v in g.items():
                if k not in keys and isinstance(v, (int, float, bool)):
                    keys.append(k)
        if keys:
            gs = sorted(grades, key=int)
            w("| Sayı | " + " | ".join(f"G{g}" for g in gs) + " |")
            w("|---|" + "---:|" * len(gs))
            for k in keys:
                w(f"| `{k}` | " + " | ".join(num(grades[g].get(k, "—")) for g in gs) + " |")
            w("")
        w("**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):")
        w("")
        for a in sorted(r.get("abilities", []), key=lambda a: a.get("grade", 0)):
            g = str(a.get("grade", 1))
            vals = template_values(spec, r, g)
            carrier = spec.get("carriers", {}).get(a.get("carrier", ""), {})
            vx = a.get("vnext", {})
            w(f"- **G{g} · {a.get('tr', a.get('id'))}** (`{a.get('id')}`, fiil `{vx.get('verb', '')}`, olay `{a.get('carrier')}` — {carrier.get('tr', '')})")
            gr = a.get("graft", {})
            if gr.get("mode") == "transform":
                w(f"  - Aşı: **dönüştürür** — ev sahibi durumuna {', '.join(f'{k} {num(v) if not str(v).startswith(chr(36)) else v}' for k, v in gr.get('patch', {}).items())} (durum yoksa `{gr.get('adapter', 'imprint')}`).")
            elif gr.get("ops"):
                w(f"  - Aşı: **ekler** — {export_text(spec, gr['ops'], vals)} (element ev sahibinden).")
            if gr.get("summon_patch"):
                w(f"  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: {', '.join(gr['summon_patch'].get('params', {}).keys()) or 'gelen hasar'}.")
            if a.get("source"):
                w(f"  - Kaynak: {a['source']}")
        w("")
        w("> Notlarım:")
        w("")
    rendered = "\n".join(out) + "\n"
    target = ROOT / args.out
    if args.check:
        if not target.exists() or target.read_text(encoding="utf-8") != rendered:
            raise SystemExit(f"stale rune report: {args.out}; run python3 tools/rune_report.py")
        print(f"current {args.out}: {len(runes)} runes")
        return
    target.write_text(rendered, encoding="utf-8")
    print(f"wrote {args.out}: {len(out)} lines, {len(runes)} runes")


if __name__ == "__main__":
    main()

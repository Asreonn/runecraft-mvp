#!/usr/bin/env python3
"""Render docs/VFX_COVERAGE_MATRIX.md from data/vfx_coverage_v1.json + data/rune_mechanics_v1.json.

  python3 tools/vfx_coverage_matrix.py           (from the project root)

The coverage JSON is the single source; tests/test_vfx_system.gd checks that every shipped ability, status,
enemy kind and tower class has a row. This script only formats it (no game data is changed).
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Pre-overhaul look of each hook (commit 268e5c2), for the "mevcut görsel" column.
BEFORE = {
    "projectile": "iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık",
    "beam": "düz şerit + Penpot parlama/kıvılcım spriteları",
    "link": "orta nokta kaydırmalı tek şimşek / düz şerit",
    "area": "Penpot halka sprite + impact_disc diski + 18 CPU parçacık",
    "status": "yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez",
    "tick": "4 küçük CPU parçacık + Penpot parlama",
    "death": "10 CPU parçacık + Penpot kıvılcım (donmuş/yanma/zehir rengi)",
    "field": "field_blob shader lekesi + 6 CPU parçacık",
    "freeze": "yarı saydam küp kabuk",
    "summon": "büyüme tween + 16 CPU toz",
    "meteor": "GLB kaya + gölge diski + iz",
    "none": "görsel yok",
}


def hook_before(hooks):
    text = " ".join(hooks).lower()
    if text.startswith("monitor status"):
        return BEFORE["status"]
    for key in ["meteor", "freeze", "field", "summon", "death", "tick", "area", "link", "beam", "projectile"]:
        if key in text:
            return BEFORE[key]
    if "monitor status" in text:
        return BEFORE["status"]
    return BEFORE["none"]


def main():
    cov = json.load(open(os.path.join(ROOT, "data", "vfx_coverage_v1.json")))
    spec = json.load(open(os.path.join(ROOT, "data", "rune_mechanics_v1.json")))
    out = []
    w = out.append
    w("# VFX kapsam matrisi")
    w("")
    w("Kaynak: `data/vfx_coverage_v1.json` (tek doğruluk kaynağı) — bu dosya `python3 tools/vfx_coverage_matrix.py` ile üretilir.")
    w("Kapsam testi: `tests/test_vfx_system.gd` (`vfx_system/coverage`) her rün yeteneği, durum, düşman türü ve kule sınıfı için satır ister.")
    w("Performans: `tools/vfx_bench.gd` (sahne başına GPU ms), sonuçlar `docs/VFX_PERFORMANCE.md`.")
    w("")
    w("Sütunlar: kaynak = mekaniğin tetiklendiği kod; tetik = taşıyıcı (carrier); mevcut görsel = 268e5c2 öncesi;")
    w("görsel bileşenler sütunu arşivdir, VFX 4 için [tasarıma](design/vfx/VFX_V4.md) bakın. Entegrasyon = `scripts/vfx.gd` giriş noktası / `vfx_monitor` gözlemi;")
    w("aşı ilişkisi = crafting v3 kompozisyon kuralı. Test: S = `test_vfx_sizes`, Y = `test_vfx_system`, G = GPU vitrin karesi (`tests/artifacts/vfx_showcase`).")
    w("")
    n = 0
    for rid, r in spec["runes"].items():
        w("## %s (`%s`, element `%s`)" % (r.get("tr", rid), rid, r["element"]))
        w("")
        w("| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |")
        w("|---|---|---|---|---|---|---|---|---|---|---|")
        for a in r["abilities"]:
            row = cov["abilities"].get(a["id"])
            n += 1
            if row is None:
                w("| `%s` | %d | %s | — | — | **EKSİK** | — | — | eksik | — | — |" % (a["id"], a["grade"], a["carrier"]))
                continue
            graft = "aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn)" if a["carrier"] in ("projectile_hit", "impact_hit", "dot_tick", "status_apply", "threshold") else "yayıcı: kendi görseli + taşıdığı yükün vurguları"
            if a["carrier"] in ("entity_attack", "spawn", "defense", "mark"):
                graft = "mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek"
            if a["carrier"] in ("field",):
                graft = "seçili alan (crafting v3) aynı field_start + ortam parçacıkları"
            probe = any(h.split(" ")[0] in ("projectile", "link", "area", "tick", "freeze", "shard", "stun", "mark", "push", "burst", "focus", "meteor", "mini_meteor", "field_start", "summon", "eruption", "lava_blob", "beam") for h in row["hooks"])
            w("| `%s` | %d | %s | %s | %s | %s | %s | %s | %s | %s | bench |" % (
                a["id"], a["grade"], row["trigger"], row["source"], hook_before(row["hooks"]),
                ", ".join(row["layers"]), ", ".join(row["hooks"]), graft,
                "uygulandı" if row["status"] == "implemented" else row["status"], ("S, " if probe else "") + "Y, G"))
        w("")
    w("## Durumlar (status)")
    w("")
    w("| durum | görsel | not |")
    w("|---|---|---|")
    for s in spec["statuses"]:
        txt = cov["statuses"].get(s, "**EKSİK**")
        w("| `%s` | %s | %s |" % (s, txt, "çalışma zamanında yok" if txt.startswith("NOT ACTIVE") else "monitor: düşmana bağlı, durum bitince biter"))
    for s in ["trailing", "support_buff", "haste"]:
        w("| `%s` | %s | Godot'a özgü durum |" % (s, cov["statuses"][s]))
    w("")
    w("## Düşmanlar ve şampiyon")
    w("")
    w("| tür | yetenekler | görseller | not |")
    w("|---|---|---|---|")
    for k, row in cov["enemies"].items():
        w("| `%s` | %s | %s | %s |" % (k, ", ".join(row["abilities"]) or "—", ", ".join(row["hooks"]), row.get("note", "")))
    w("")
    w("## Kule sınıfları")
    w("")
    w("| sınıf | saldırı görseli |")
    w("|---|---|")
    for k, txt in cov["tower_classes"].items():
        w("| `%s` | %s |" % (k, txt))
    w("")
    w("## Kompozisyon kuralları (crafting v3)")
    w("")
    for k, txt in cov["composition"].items():
        w("- **%s**: %s" % (k, txt))
    w("")
    w("Toplam: %d rün yeteneği, %d durum satırı, %d düşman türü, %d kule sınıfı." % (n, len(spec["statuses"]), len(cov["enemies"]), len(cov["tower_classes"])))
    path = os.path.join(ROOT, "docs", "VFX_COVERAGE_MATRIX.md")
    open(path, "w").write("\n".join(out) + "\n")
    print(path, n)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Render docs/VFX_PERFORMANCE.md from two tools/vfx_bench.gd result files (before / after).

  python3 tools/vfx_perf_report.py BEFORE.json AFTER.json [CPU_PROFILE.json]

BEFORE is the pre-overhaul measurement (commit 268e5c2 + the bench tool only), AFTER the current tree. Both must come
from the same device / renderer / viewport. CPU_PROFILE (optional) is a JSON list of tools/vfx_cpu_profile.gd rows
{"variant": "before"|"after", ...}.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    before = json.load(open(sys.argv[1]))
    after = json.load(open(sys.argv[2]))
    cpu = json.load(open(sys.argv[3])) if len(sys.argv) > 3 else []
    B = {(r["scenario"], r["preset"]): r for r in before["rows"]}
    out = []
    w = out.append
    w("# VFX performansı")
    w("")
    w("Ölçüm aracı: `tools/vfx_bench.gd` (gerçek renderer, gamescope başsız, VSync kapalı). Önce = commit 268e5c2 +")
    w("yalnız bench aracı (`work/vfx_overhaul/baseline_repo`); sonra = bu çalışma kopyası. Aynı cihaz/ayar:")
    w("**%s**, %s, %s. Her satır %d ölçüm karesi (ısınma: dalga %d, diğerleri %d kare)." % (
        after["device"], after["renderer"], after["viewport"], after["frames"], 420, after["warmup"]))
    w("")
    w("- `gpu` = `RenderingServer.viewport_get_measured_render_time_gpu` ortalaması / p95 (ms).")
    w("- `cpu` = simülasyon + VFX GDScript süresi (ms; dalga satırında savaş simülasyonu dahil).")
    w("- Senaryolar: `wave` gerçek W25 kum havuzu savaşı (14 kule: her rün ailesi, derin aşılar, her kule sınıfı);")
    w("  `attacksN` 48 düşmanlık donmuş kalabalıkta sürekli N uçan saldırı + vuruş + vurgu; `statuses` 48 düşman × 3 durum")
    w("  (+ donma/sersemleme); `aoe` 0,5 sn'de 12 alan + 18 yer alanı.")
    w("- `wave` izi (düşman konumu, HP, hasar, ölüm sayısı karma değeri) önce/sonra ve dört ön ayarda karşılaştırılır.")
    w("")
    w("| senaryo | ön ayar | GPU önce | GPU sonra | Δ ms | GPU p95 önce → sonra | CPU önce → sonra | düşman |")
    w("|---|---|---|---|---|---|---|---|")
    for r in after["rows"]:
        o = B.get((r["scenario"], r["preset"]))
        if not o:
            continue
        g0, g1 = o["gpu_ms"]["mean"], r["gpu_ms"]["mean"]
        w("| %s | %s | %.2f | %.2f | %+.2f | %.2f → %.2f | %.2f → %.2f | %s |" % (
            r["scenario"], r["preset"], g0, g1, g1 - g0, o["gpu_ms"]["p95"], r["gpu_ms"]["p95"],
            o["sim_vfx_cpu_ms"]["mean"], r["sim_vfx_cpu_ms"]["mean"], r.get("enemies", "")))
    w("")
    traces_b = {r.get("trace_sha256") for r in before["rows"] if r["scenario"] == "wave"}
    traces_a = {r.get("trace_sha256") for r in after["rows"] if r["scenario"] == "wave"}
    w("**Savaş izi:** önce %s, sonra %s → %s." % (
        ", ".join(sorted(t[:12] for t in traces_b)), ", ".join(sorted(t[:12] for t in traces_a)),
        "dört ön ayarda ve önce/sonra **aynı**" if traces_b == traces_a and len(traces_a) == 1 else "**FARKLI** (bkz. rapor)"))
    w("")
    if cpu:
        w("## VFX CPU dökümü (başsız, `tools/vfx_cpu_profile.gd`, µs/kare)")
        w("")
        w("| saldırı | sürüm | fırlatma | kit | monitor | mover | fx | şerit | toplam |")
        w("|---|---|---|---|---|---|---|---|---|")
        for r in cpu:
            tot = sum(int(r[k]) for k in ["launch_us", "kit_us", "monitor_us", "movers_us", "fx_us", "links_us"])
            w("| %d | %s | %d | %d | %d | %d | %d | %d | %d |" % (r["attacks"], r["variant"], r["launch_us"], r["kit_us"],
                r["monitor_us"], r["movers_us"], r["fx_us"], r["links_us"], tot))
        w("")
    w("## Uygulanan optimizasyonlar")
    w("")
    w("- Durumsuz GPU parçacıkları: 4 MultiMesh batch = 4 çizim çağrısı; canlı parçacığa CPU dokunmaz.")
    w("- Halka tamponu dolunca en eski parçacık ezilir (kontrollü bozulma). Kalite kapasiteleri 1536 → 6144.")
    w("- Kare bütçesi: `particles_per_frame` 600; bütçenin %60'ı aşılınca sürekli yayıcılar (iz, durum, alan ortamı,")
    w("  şarj) bekler; patlamalar seyrekleşir. Uzak yakınlaştırmada (kamera boyu > 30) parçacık ×0,6.")
    w("- AoE örtüşmesi: aynı element ve konumda 0,15 sn içindeki ikinci alan resmi tekrar kullanır; saniyede > 8 alanda")
    w("  ikincil katmanlar (kavrulma, mesh, ek desen) atlanır. Hasar/hedef etkilenmez.")
    w("- Şeritler toplu `ArrayMesh` (malzeme başına tek yüzey); 40'tan fazla iz varken çekirdek şerit atlanır.")
    w("- Durum tekilleştirme (düşman başına tek gözlem, kaliteye göre 1–3 tür), ekran dışı/sisli düşmanda efekt yok.")
    w("- Havuzlanan mesh düğümleri, element malzeme önbellekleri, örnek uniform'ları; mermi başına stil önbelleği.")
    w("- Mevcut görsel ayarlar (MSAA, SSAO, SSIL, gölge, glow) **düşürülmedi**; ölçümler aynı ön ayarlarla.")
    path = os.path.join(ROOT, "docs", "VFX_PERFORMANCE.md")
    open(path, "w").write("\n".join(out) + "\n")
    print(path)


if __name__ == "__main__":
    main()

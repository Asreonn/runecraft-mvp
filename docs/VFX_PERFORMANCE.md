# VFX performansı
> **SUPERSEDED — 13 Aralık 2026: VFX V4** (`docs/design/vfx/VFX_V4.md`, Astra). Bu belgedeki sprite/flipbook, paket (Binbun, Vefects, Gatekeeper), `vfx_styles_v1`, packfx ve uber parçacık hattı oyundan kaldırıldı; yalnız tarih için duruyor.

> Generated output of `tools/vfx_perf_report.py` (Nov 2026 before/after measurements): regenerate instead of hand-editing; current VFX state is in `docs/DECISIONS.md`.

Ölçüm aracı: `tools/vfx_bench.gd` (gerçek renderer, gamescope başsız, VSync kapalı). Önce = commit 268e5c2 +
yalnız bench aracı (`work/vfx_overhaul/baseline_repo`); sonra = bu çalışma kopyası. Aynı cihaz/ayar:
**NVIDIA GeForce RTX 4060 Laptop GPU**, forward_plus, (1920, 1080). Her satır 600 ölçüm karesi (ısınma: dalga 420, diğerleri 90 kare).

- `gpu` = `RenderingServer.viewport_get_measured_render_time_gpu` ortalaması / p95 (ms).
- `cpu` = simülasyon + VFX GDScript süresi (ms; dalga satırında savaş simülasyonu dahil).
- Senaryolar: `wave` gerçek W25 kum havuzu savaşı (14 kule: her rün ailesi, derin aşılar, her kule sınıfı);
  `attacksN` 48 düşmanlık donmuş kalabalıkta sürekli N uçan saldırı + vuruş + vurgu; `statuses` 48 düşman × 3 durum
  (+ donma/sersemleme); `aoe` 0,5 sn'de 12 alan + 18 yer alanı.
- `wave` izi (düşman konumu, HP, hasar, ölüm sayısı karma değeri) önce/sonra ve dört ön ayarda karşılaştırılır.

| senaryo | ön ayar | GPU önce | GPU sonra | Δ ms | GPU p95 önce → sonra | CPU önce → sonra | düşman |
|---|---|---|---|---|---|---|---|
| wave | low | 3.27 | 2.94 | -0.33 | 4.47 → 4.23 | 10.76 → 10.12 | 75 |
| wave | medium | 4.02 | 3.92 | -0.11 | 5.64 → 5.76 | 9.87 → 13.65 | 75 |
| wave | high | 4.94 | 4.09 | -0.84 | 6.66 → 6.05 | 9.09 → 13.82 | 75 |
| wave | ultra | 4.88 | 3.86 | -1.02 | 6.65 → 5.73 | 9.49 → 12.20 | 75 |
| attacks1 | low | 2.65 | 2.29 | -0.36 | 3.83 → 3.97 | 1.47 → 2.39 | 48 |
| attacks1 | medium | 3.17 | 2.93 | -0.25 | 5.36 → 4.84 | 1.48 → 2.38 | 48 |
| attacks1 | high | 3.99 | 3.83 | -0.16 | 5.76 → 5.30 | 1.50 → 2.71 | 48 |
| attacks1 | ultra | 4.85 | 3.11 | -1.74 | 6.63 → 4.70 | 1.49 → 2.77 | 48 |
| attacks10 | low | 2.69 | 2.15 | -0.54 | 3.74 → 3.71 | 2.13 → 3.50 | 48 |
| attacks10 | medium | 3.27 | 3.13 | -0.15 | 5.61 → 4.94 | 2.10 → 3.93 | 48 |
| attacks10 | high | 4.21 | 3.48 | -0.73 | 5.95 → 5.25 | 2.17 → 3.62 | 48 |
| attacks10 | ultra | 4.80 | 3.91 | -0.89 | 6.55 → 5.92 | 2.12 → 2.84 | 48 |
| attacks30 | low | 2.36 | 2.16 | -0.20 | 3.54 → 3.61 | 3.47 → 5.77 | 48 |
| attacks30 | medium | 3.34 | 2.98 | -0.36 | 5.10 → 4.84 | 3.45 → 5.13 | 48 |
| attacks30 | high | 3.98 | 3.63 | -0.35 | 5.93 → 4.83 | 3.29 → 4.71 | 48 |
| attacks30 | ultra | 4.45 | 4.24 | -0.21 | 6.45 → 5.33 | 2.90 → 6.41 | 48 |
| attacks50 | low | 2.52 | 2.34 | -0.19 | 3.86 → 3.85 | 3.46 → 5.79 | 48 |
| attacks50 | medium | 3.11 | 3.51 | +0.40 | 5.23 → 4.54 | 3.46 → 4.02 | 48 |
| attacks50 | high | 4.05 | 4.35 | +0.31 | 5.77 → 4.91 | 3.42 → 3.73 | 48 |
| attacks50 | ultra | 4.77 | 4.99 | +0.22 | 6.58 → 5.52 | 3.41 → 3.88 | 48 |
| attacks100 | low | 2.52 | 3.27 | +0.75 | 3.78 → 3.88 | 4.89 → 5.87 | 48 |
| attacks100 | medium | 3.03 | 3.79 | +0.76 | 5.07 → 6.35 | 4.88 → 5.71 | 48 |
| attacks100 | high | 4.39 | 4.63 | +0.25 | 6.35 → 4.97 | 4.80 → 5.84 | 48 |
| attacks100 | ultra | 4.73 | 5.04 | +0.31 | 6.57 → 5.49 | 4.73 → 5.99 | 48 |
| statuses | low | 2.35 | 3.41 | +1.06 | 3.48 → 4.05 | 1.26 → 1.32 | 48 |
| statuses | medium | 3.00 | 3.73 | +0.72 | 5.11 → 5.88 | 1.22 → 1.42 | 48 |
| statuses | high | 4.22 | 4.25 | +0.02 | 5.94 → 4.91 | 1.20 → 1.45 | 48 |
| statuses | ultra | 4.82 | 4.87 | +0.04 | 6.65 → 5.46 | 1.21 → 1.56 | 48 |
| aoe | low | 2.67 | 3.39 | +0.73 | 3.92 → 3.96 | 1.34 → 1.45 | 48 |
| aoe | medium | 3.15 | 3.59 | +0.44 | 5.03 → 5.88 | 1.36 → 1.53 | 48 |
| aoe | high | 3.99 | 4.39 | +0.39 | 5.87 → 5.03 | 1.35 → 1.59 | 48 |
| aoe | ultra | 4.66 | 4.92 | +0.26 | 6.47 → 5.50 | 1.31 → 1.69 | 48 |

**Savaş izi:** önce 9ea15b2dee6f, sonra 9ea15b2dee6f → dört ön ayarda ve önce/sonra **aynı**.

## VFX CPU dökümü (başsız, `tools/vfx_cpu_profile.gd`, µs/kare)

| saldırı | sürüm | fırlatma | kit | monitor | mover | fx | şerit | toplam |
|---|---|---|---|---|---|---|---|---|
| 10 | before | 45 | 1 | 0 | 147 | 200 | 155 | 548 |
| 10 | after | 74 | 27 | 546 | 468 | 1 | 450 | 1566 |
| 50 | before | 186 | 2 | 1 | 1312 | 393 | 774 | 2668 |
| 50 | after | 349 | 30 | 650 | 2355 | 2 | 1139 | 4525 |
| 100 | before | 307 | 2 | 0 | 1374 | 328 | 1253 | 3264 |
| 100 | after | 472 | 23 | 422 | 2931 | 1 | 1428 | 5277 |

## Uygulanan optimizasyonlar

- Durumsuz GPU parçacıkları: 4 MultiMesh batch = 4 çizim çağrısı; canlı parçacığa CPU dokunmaz.
- Halka tamponu dolunca en eski parçacık ezilir (kontrollü bozulma). Kalite kapasiteleri 1536 → 6144.
- Kare bütçesi: `particles_per_frame` 600; bütçenin %60'ı aşılınca sürekli yayıcılar (iz, durum, alan ortamı,
  şarj) bekler; patlamalar seyrekleşir. Uzak yakınlaştırmada (kamera boyu > 30) parçacık ×0,6.
- AoE örtüşmesi: aynı element ve konumda 0,15 sn içindeki ikinci alan resmi tekrar kullanır; saniyede > 8 alanda
  ikincil katmanlar (kavrulma, mesh, ek desen) atlanır. Hasar/hedef etkilenmez.
- Şeritler toplu `ArrayMesh` (malzeme başına tek yüzey); 40'tan fazla iz varken çekirdek şerit atlanır.
- Durum tekilleştirme (düşman başına tek gözlem, kaliteye göre 1–3 tür), ekran dışı/sisli düşmanda efekt yok.
- Havuzlanan mesh düğümleri, element malzeme önbellekleri, örnek uniform'ları; mermi başına stil önbelleği.
- Mevcut görsel ayarlar (MSAA, SSAO, SSIL, gölge, glow) **düşürülmedi**; ölçümler aynı ön ayarlarla.

## Okuma notları (dürüst)

- GPU sayıları ±0,5 ms mertebesinde gürültülüdür (dizüstü GPU saat durumları; ör. önce satırlarında ultra < high).
  Tek tek satırlar değil eğilim okunmalı: normal savaşta (wave, 1–30 saldırı) sonra ≈ önce veya daha düşük;
  50–100 eşzamanlı saldırı, 48 düşman × 3 durum ve sürekli AoE'de +0,2 … +1,1 ms (en kötü: statuses/low +1,06).
- Daha düşük GPU'lu satırlar efektin "daha ucuz" olduğunu kanıtlamaz: eski sistem her parçacık patlaması için ayrı
  CPUParticles3D + sprite düğümleri çiziyordu; yeni sistem 4 batch'te topluyor. Kesin karşılaştırma için aynı
  makinede birden çok tekrar gerekir (yapılmadı; tek koşu).
- CPU (GDScript, sim + VFX): wave'de +0 … +4,7 ms (savaş simülasyonu dahil 10–14 ms), saldırı stresinde +1 … +3 ms.
  Başsız VFX dökümünde 100 saldırıda 3,3 → 5,3 ms; ana kalemler mover güncellemesi (iz parçacıkları + yön) ve
  monitor (48 düşman, ~0,4–0,6 ms). Kontrollü bozulma 100 saldırıda devrede: kare bütçesi aşılınca sürekli
  yayıcılar bekletilir (bench'te 5 sn'de 348 / 877 / 2442 / 3564 bekletilen parçacık, low → ultra).
- iGPU (karar 17'deki 65 → 45 fps cihaz) bu görevde ölçülmedi: host kapısı.

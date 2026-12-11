> ARCHIVED 2026-12-11: moved from `docs/VFX_IMPLEMENTATION_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX uygulama raporu (2026-11-08/09, `work/vfx_overhaul`)
> **Dated report:** Counts below (13 runes / 47 abilities / 7 enemies / 6 classes) are the 8–9 Nov snapshot. VFX was rebuilt 22 Nov–3 Dec (DECISIONS); current counts live in `data/vfx_styles_v1.json` / `data/vfx_coverage_v1.json`. Kept as dated history.

Ayrıntılı görev raporu, test toplamları ve açık maddeler: `work/vfx_overhaul/REPORT.md`. Bu belge kalıcı özettir.

## 1. Kurulan / kullanılan araçlar
Blender 5.2.3 CLI (mesh kiti), Python numpy/Pillow (gürültü atlası), Godot 4.7.2 (shader, runtime, GPU testleri),
gamescope (başsız GPU), ImageMagick (yalnız test temas tabakaları). Blender MCP bağlanamadı; Material Maker 1.8
değerlendirildi, başsız çöktüğü ve CLI dışa aktarımı olmadığı için kullanılmadı. Ayrıntı: `docs/VFX_TOOLCHAIN.md`.

## 2. Açık kaynak sistemler
Hiçbir üçüncü taraf kod veya varlık projeye alınmadı. VFEZ / spellbook-gd (MIT) fikir kaynağı (şekil + gürültü
aşındırma, mod tabanlı uber shader). GDQuest VFX varlıkları CC-BY-NC-SA → ticari risk, alınmadı.

## 3. Kapsam
13 rün, **47 yetenek** (hepsi `data/vfx_coverage_v1.json`'da "implemented"), 15 spec durumu (13 aktif + `static`,
`ramp` çalışma zamanında yazılmıyor → görsel icat edilmedi) + 3 Godot durumu (`trailing`, `support_buff`, `haste`),
7 düşman türü, 6 kule sınıfı. Matris: `docs/VFX_COVERAGE_MATRIX.md` (üretilmiş).

## 4. Üretilen efektler (veri tarifleri, `data/vfx_styles_v1.json`)
- 12 element paleti (hot/core/mid/dark/smoke/body); tarifler: 8 element mermi başı (+ onaylı lav topu ve meteor
  GLB'leri), 9 iz parçacığı (wake) + 9 şerit modu, 7 namlu flaşı, 12 vuruş, 11 alan, 11 durum aurası, 9 başlangıç
  (onset) vurgusu, 2 alan ortamı (ateş, lav), zincir temas, bulaşma yayı, su itmesi, volkan fışkırması, meteor
  iniş uyarısı, kalkan kırılması, ışık ışını.
- 8 ölüm tarifi (toz, kül, parçalanma, erime, kıvılcım, kan, kristal, şampiyon), 14 olay (doğuş, şampiyon gelişi,
  kale vuruşu, çağrı/çağrı sonu, yumruk, golem hasarı, destek dalgası/iyileşme/bastırılmış iyileşme, tuzak
  kurma/tetik, nova halkası, şarj). Büyücü aurası `vfx_aura` shader'ıyla doğrudan çizilir. Kule kurma halkası ve kamp
  yıkım tozu bilinçli olarak eski `ring()` / `particles()` yolunda kaldı (`game.gd` / `enemy_camps.gd` paylaşılan
  dosyalarına dokunulmadı; testler bu kayıtları sabitliyor).
- Parçacık şekilleri 11 + 4 yumuşak; zemin desenleri 11 + 4 yumuşak; mix gövde varyantları her şekil için.

## 5. Crafting kompozisyonu
Aşılı her yük kendi elementinin vurgu yolunu kullanır; yoğunluk hasarın maks HP payına bağlıdır (derinlik/genişlik
düşüşü görsele kendiliğinden yansır); aynı düşman+element 0,09 sn içinde birleşir; yayıcılar (zincir, delme, alan,
parça, çoklu meteor) kendi görsellerini ve taşıdıkları yükün vurgularını üretir; mini çağrılar aynı çağrı kancaları;
seçili alanlar aynı `field_start`. Crafting v3 seçmeli aşı mekanizması değişmedi; M09 giriş/çıkış altyapısına abone
yetenek olmadığı için görsel eklenmedi; M02 geri getirilmedi.

## 6. Sahneler ve shader'lar
Sahne: `tests/visual/vfx_showcase.tscn` (gerçek `main.tscn` üzerinde; seçim, tekrar, otomatik döngü, hız, zoom,
eşzamanlılık 1–100, kalite, FPS/CPU/GPU/parçacık/düğüm göstergesi; `--shots` ile deterministik çekim).
Shader'lar (`shaders/vfx/`): parçacık (add/soft + ortak gövde), zemin (add/soft), şerit (add/mix), enerji (add/mix),
parıltı, aura, ortak gürültü kütüphanesi. Mevcut `field_blob`, `impact_disc` korunur.

## 7. Performans (özet; tablo `docs/VFX_PERFORMANCE.md`)

RTX 4060 Laptop, Forward+, 1920×1080, `tools/vfx_bench.gd`, önce = 268e5c2. GPU ortalama ms (önce → sonra):
W25 savaş low 3,27 → 2,94 · medium 4,02 → 3,92 · high 4,94 → 4,09 · ultra 4,88 → 3,86; 100 eşzamanlı saldırı
low 2,52 → 3,27 · high 4,39 → 4,63 · ultra 4,73 → 5,04; 48 düşman × 3 durum low 2,35 → 3,41 · ultra 4,82 → 4,87;
sürekli AoE high 3,99 → 4,39. Gürültü ±0,5 ms, tek koşu. W25 savaş izi önce/sonra ve dört ön ayarda aynı
(`9ea15b2dee6f`). VFX CPU (başsız, 100 saldırı) 3,3 → 5,3 ms/kare.

## 8. Test sonuçları

- `bash tests/run.sh`: **13 973 / 13 973**, harness rc 0 (yeni `test_vfx_system` 73, `test_vfx_sizes` 146 dahil).
- `bash tests/python/run.sh`: rc 0 — derleyici paritesi 2254/2254, seçili 171/171, alan 29/29, aşı modları
  3 × 491, eser paritesi 13/13, monotonluk 403 eklemede 0 düşüş.
- `tools/sandbox.sh docs/sandbox/user_combo.json`: sonuç dosyası 268e5c2 ile **58 değerin 58'inde aynı**.
- `tools/import_check.sh`: rc 0, 0 hata satırı. `tools/verify_layout.py`: `errors: []` (git-dışı `production/vox`,
  `production/approved_models` main'den salt-okur bağlantıyla).
- GPU: `tools/vfx_bench.gd` 37/37 kontrol; vitrin 140 + 33 kare, betik hatası yok; `tests/rendered.sh` →
  `work/vfx_overhaul/REPORT` / görev çıktısı.

## 9. Kalan gerçek eksikler

- Kullanıcı görsel onayı yok; özellikle tek hedef vuruşları oyun yakınlaştırmasında hâlâ küçük (boyut kuralı
  kararı: `budget.target_extent_scale`, şu an 1,75).
- Blender MCP bağlanamadı (CLI kullanıldı); Material Maker kullanılamadı.
- Boss saldırısı/faz/telgrafı oyunda yok → üretilmedi (meteor iniş uyarısı tek telgraf).
- Ekran-uzayı bozulma (ısı dalgası) yok; bozulma shader içi gürültü UV'siyle yapıldı.
- Mesafe LOD yalnız yakınlaştırma eşiği (ortografik kamera); iGPU / GL Compatibility (mobil) ölçülmedi.
- Kule kurma halkası ve kamp yıkım tozu eski `ring()` / `particles()` yolunda (paylaşılan dosyalara dokunulmadı).
- VFX CPU maliyeti arttı (100 saldırıda +2 ms); GPU ±1 ms; çoklu tekrar ve iGPU ölçümü yapılmadı.
- Canlı savaş kareleri (bench `wave`, vitrin `live_combo`) çatışmayı kamp kenarında gösteriyor; GPU yükü için
  geçerli, görsel değerlendirme için vitrin kareleri esas alınmalı.

## 10. Ekran görüntüleri

`tests/artifacts/vfx_showcase/high/` (140; temas tabakaları `high_sheets/`), `tests/artifacts/vfx_showcase/low/`
(33, alanlar Low), `tests/artifacts/vfx_bench/after_shots/` ve
`work/vfx_overhaul/baseline_repo/tests/artifacts/vfx_bench/before_shots/` (8 senaryo × 4 ön ayar önce/sonra),
`tests/artifacts/visual_v1/` (`rendered.sh`).

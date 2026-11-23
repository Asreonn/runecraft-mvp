# VN3-6 — VFX / kare maliyeti denetimi (20 Kas 2026)

`tools/vfx_bench.gd` (gerçek renderer, RTX 4060 Laptop, 1920×1080, 600 kare, gamescope headless), düşük ve yüksek ön ayar,
VFX overhaul sonrası ölçümle (`tests/artifacts/vfx_bench/after.json`) karşılaştırma. Ham çıktı
`tests/artifacts/vfx_bench/vn3.json`, kareler `tests/artifacts/vfx_bench/vn3_shots/`. Bench kontrolleri 11/11.

| ön ayar · senaryo | kare p50 / p95 ms (önce → şimdi) | GPU ort. ms | CPU sim+VFX ort. ms |
|---|---|---|---|
| düşük · wave (W25 savaşı, 14 kule, 74 düşman) | 16,8 / 24,9 → 16,7 / 18,3 | 2,94 → 3,03 | 10,12 → 8,86 |
| yüksek · wave | 18,2 / 32,9 → 16,7 / 18,6 | 4,09 → 4,61 | 13,82 → 8,87 |
| düşük · 30 saldırı | 16,7 / 17,6 → 16,7 / 18,0 | 2,16 → 2,48 | 5,77 → 3,56 |
| yüksek · 30 saldırı | 16,7 / 17,6 → 16,6 / 18,4 | 3,63 → 4,36 | 4,71 → 3,54 |
| düşük · durumlar | 16,7 / 17,8 → 16,7 / 18,0 | 3,41 → 2,69 | 1,32 → 1,79 |
| yüksek · durumlar | 16,7 / 17,9 → 16,7 / 18,1 | 4,25 → 4,45 | 1,45 → 1,91 |
| düşük · alan | 16,7 / 17,8 → 16,7 / 18,1 | 3,39 → 2,53 | 1,45 → 1,95 |
| yüksek · alan | 16,7 / 17,9 → 16,7 / 18,2 | 4,39 → 4,33 | 1,59 → 2,03 |

- Her senaryo vsync'te 60 fps (p50 16,7 ms). Gerçek savaşta p95 takılmalar azaldı (yüksek: 32,9 → 18,6 ms).
- GPU, gerçek savaşta +0,5 ms (gövde modelleri ve rün parlaması); bütçe içinde.
- `wave` iz karması öncekiyle farklı: VFX overhaul'dan beri oyun kuralları değişti (gövdeler, F7 düğümleri). Bu bir VFX
  farkı değil; bench'in iz kontrolü aynı koşu içinde ön ayarlar arasında yapılıyor ve geçti.
- Görsel gözlem (`wave_high.png`): kule rünleri ve alan etkileri okunuyor. Kalabalık bir grupta hasar sayıları üst üste
  biniyor; ayarlardan kapatılabiliyor, değiştirilmedi.

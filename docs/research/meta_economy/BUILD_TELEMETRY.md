# ST3 yapı telemetrisi — gerçek oyun çalışma zamanı (23 Kas 2026)

`python3 tools/meta/build_telemetry.py --report docs/research/meta_economy/BUILD_TELEMETRY.md` — `tools/sandbox.gd` (gerçek sahne/savaş, sonsuz akış, kale düşmez, kritik açık), deney başına 75 s (ilk 10 s ısınma), hız 3×, düşman HP 220, aralık 0.55 s.

| Deney | Yapı | gerçek DPS | ×kök | öldürme | kaçan | kritik (vuruş/zar) | uygulanan kritik | aşıdan hariç | DoT tik | zincir | alan/zemin mod |
|---|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|
| dot_base | DoT kuleleri, kök yapı | 374.3 | 1.00× | 0 | 0 | 32/456 | 37 | 0 | 1577 | 0 | 0/0 |
| dot_tick | Tik Ustalığı + Derin Yara + Zehir Baskısı | 621.9 | 1.66× | 5 | 0 | 23/456 | 27 | 0 | 2034 | 0 | 0/0 |
| dot_rapid | Hızlı Çürüme anahtar taşı | 721.1 | 1.93× | 1 | 0 | 29/456 | 34 | 0 | 4487 | 0 | 0/0 |
| dot_heavy | Ağır Çürüme anahtar taşı | 587.4 | 1.57× | 1 | 0 | 27/455 | 31 | 0 | 1375 | 0 | 0/0 |
| area_base | alan kuleleri, kök yapı | 48.8 | 1.00× | 2 | 0 | 9/187 | 42 | 0 | 0 | 0 | 0/0 |
| area_build | Alan Mimarisi + Uzun İz + Geniş Yıkım | 61.7 | 1.26× | 2 | 0 | 11/187 | 64 | 0 | 0 | 0 | 247/0 |
| crit_base | Avcı/Delici, gövdenin kendi kritiği | 153.5 | 1.00× | 34 | 0 | 26/326 | 138 | 0 | 0 | 0 | 0/0 |
| crit_build | kritik dalı + Tam Kritik | 161.8 | 1.05× | 29 | 0 | 68/325 | 336 | 0 | 0 | 0 | 0/0 |
| crit_steady | Sabit El (kritik yok, +%12) | 178.3 | 1.16× | 38 | 0 | 0/326 | 0 | 0 | 0 | 0 | 0/0 |
| chain_base | zincir kuleleri, kök yapı | 173.1 | 1.00× | 73 | 0 | 18/344 | 414 | 0 | 0 | 2808 | 0/0 |
| chain_build | Ek Halka + Sekme Rotası + Fırtına Ağı | 205.6 | 1.19× | 119 | 0 | 11/306 | 465 | 0 | 0 | 5914 | 0/0 |
| crown_many | 7 kule, kök yapı | 89.9 | 1.00× | 6 | 0 | 31/646 | 59 | 0 | 0 | 0 | 0/0 |
| crown_few | Tek Taç: 4 kule | 94.9 | 1.06× | 3 | 0 | 26/368 | 52 | 0 | 0 | 0 | 0/0 |
| crown_few_base | 4 kule, kök yapı | 51.9 | 1.00× | 1 | 0 | 18/368 | 36 | 0 | 0 | 0 | 0/0 |

Okuma: ×kök = aynı kulelerle kök yapıya oranı (Tek Taç satırı 7 kuleli köke göre). Kritik sayaçları her saldırıda tek zar atıldığını (`crit.roll` ≈ saldırı sayısı) ve sekme/delme/zincir hedeflerinin aynı anlık görüntüyü kullandığını gösterir.

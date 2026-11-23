# VN3-7a — Dalga kompozisyonu ölçümü (2026-11-19, Claude)

Araç: `tools/vn3/wave_mix.gd` (oyunun gerçek `wave_plan` takvimi; 3 seed × 3 harita × 30 dalga = 270 dalga). Ham veri `tests/artifacts/vn3_wave_mix.json`.

| Harita | Toplam düşman | normal | fast | brute | shielded | mage | support | boss |
|---|---|---|---|---|---|---|---|---|
| 1 | 5960 | 31.4% | 34.7% | 29.6% | 1.7% | 0.9% | 1.3% | 0.3% |
| 2 | 6427 | 31.9% | 33.9% | 30.3% | 1.5% | 0.8% | 1.2% | 0.3% |
| 3 | 7001 | 32.8% | 33.9% | 29.8% | 1.4% | 0.8% | 1.1% | 0.3% |

## Bulgular

1. **Uzman tehditler neredeyse yok:** zırh/kalkanlı (shielded), kontrole dirençli büyücü (mage) ve iyileştirici destek (support) her biri dalgaların %1–2'si. Oyuncuyu farklı build'e iten düşmanlar pratikte görünmüyor; normal/hızlı/iri (brute) üçlüsü ~%96.
2. **Haritalar arası fark yok:** 2. ve 3. harita aynı oranları taşır (3. haritada hızlı/iri yalnız 2–3 dalga erken). Biyom kimliği dalga profilinde yok.
3. **İlk görünüş:** büyücü 9., kalkanlı 11., destek 16. dalgada; boss her 5. dalga.

## Öneri (uygulanmadı — denge ölçümü ister)

- Kamp başına bir **tehdit teması** (`army.camp_patterns`): ör. kalkan kampı, şifacı kampı, hızlı sürü kampı; temalı kampta uzman payı %15–25. Böylece aynı build her kampta en iyi olmaz.
- Biyoma göre ağırlık: 2. harita zırh/kalkan, 3. harita kontrol direnci + şifacı.
- **Sonraki dalga önizlemesi** (VN3-7a UI): gelecek dalganın ana 2–3 düşman türü ikon + sayı; uzman türler öne çıkar.
- Yeni düşman türü eklenmez (kullanıcı kararı).

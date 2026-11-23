# VN3-7b — Ödül havuzları ve yapılar: rol analizi (2026-11-19, Claude)

Kaynak: `data/structures_v1.json` (`pools`, `pools_by_depth`, `rewards`), `scripts/structures.gd`. Değerler mağaza eşdeğeriyle kabaca karşılaştırıldı (V2 birim fiyatları: G1 rün 60 taş, Common G1 gövde 100 taş; mana ↔ taş kuru henüz ölçülmedi).

| Yapı | Ödül karışımı (ağırlık) |
|---|---|
| caravan | mana 22%, stones 22%, rune 20%, passive 15%, body 15%, trap 6% |
| cave | empty 22%, mana 25%, stones 25%, rune 15%, passive 10%, artifact_token 3% |
| runestone | mana, stones, rune (eşit) |

Tutarlar: mana 160, taş 24, tuzak −50 mana, rün G1 (rastgele aile), gövde Common, mağara derinlik bedeli 40→130 mana + 8→26 taş.

## Rollere göre durum

| Rol | Bugün | Sorun |
|---|---|---|
| Güvenilir temel ilerleme | mana/taş (kervan %44, mağara %50) | iyi; ama ödüllerin çoğu düz para |
| Mevcut build'i güçlendirme | rastgele aile G1 rün | oyuncunun ailesine bakmıyor; G1 geç oyunda değersiz |
| Eksik mekanizmayı tamamlama | yok | hedefli seçim (2'den 1) yok |
| Yeni build denemeye teşvik | Common gövde (kervan %15) | gövde sistemi değişti → 14 gövde havuzu + nadirlik roll'u kullanılmalı |
| Hedefli satın alma | yalnız tüccar | doğru yer (V2 tüccarlar) |
| Riskli ama yüksek potansiyel | mağara (boş %22, derinlik bedeli artar), kervan tuzağı %6 | mağara derinliği kaliteyi artırmıyor: aynı G1 havuzu, yalnız bedel artıyor |

## Öneriler (uygulanmadı — VN3-2b/VN3-4 birleştirmesinden sonra, ölçümle)

1. **Pasif ödülü kalkar** (VN3-2b): kervan/mağara `passive` payı aynı beklenen taş değerine çevrilir (GLM görevi).
2. **Kervan = küçük seçim:** rün/gövde ödülü tek eşya yerine `2→1` seçim (`scripts/quality.gd open_pack`, pack_quality Common) → 'eksik mekanizmayı tamamlama' rolü.
3. **Mağara derinliği kaliteyi büyütsün:** derinlik d → `pack_quality` (0–1 Common, 2–3 Uncommon, 4–5 Rare, 6+ Epic); bedel artışı gerçek potansiyelle eşleşir (push-your-luck). Gizli sonuç kararları korunur (oran gösterilmez).
4. **Rün ödülleri oyuncunun ailelerine eğilsin** (`unlocks.pool_focus.owned_weight`): sahip olunan aileler ×2 ağırlık; yeni aile şansı sürer.
5. **Gövde ödülü 14 gövde havuzundan** (kilit filtresi + `tower_base_rarity` roll'u); 'yeni build' rolü.
6. Ölçüm: aynı seed'lerde 30 dalgalık bot koşusu, ödül başına taş eşdeğeri ve sonraki 5 dalgada DPS değişimi.

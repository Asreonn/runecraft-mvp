# RuneCraft — Artefakt (Efsanevi Eşyalar) ve Lanetler Analiz Raporu

## 1) Nasıl Çalışıyor

Artefaktlar **çalışma süresince (run)** Kazanılan, **8 yuvalık** bir kemereye (belt) yerleştirilen pasif güçlendirmelerdir. `data/artifacts_v1.json:4` `slots: 8`. Nadirlik: **Common (27)**, **Rare (23)**, **Epic (10)**, **Legendary (5)** — toplam **63** eser. `artifacts_v1.json:5-10`

**Kaynaklar:** Kamp şampiyonları (`boss` 1–5. derinlikte artan nadirlik), final şampiyon (`boss_final` legendary %15), caravan, mağara (derinlik 5'te legendary %30), tapınak (`altar` rare/epic), bekçi (`keeper` epic/legendary), ve E04 eseriyle tetiklenen ek ödül (`E04` common/rare/epic). `artifacts_v1.json:1057-1171`

**Efekt Çeşitleri:**
- **Ekonomi (9):** Mana/taşı veren (C01, C04, R06, S02), fiyat indirimi (C02, R01, R05), cephane/kule yuvası (S01), paket seçenek (R08), pasif mana (S05), şampiyon başına eser (E04).
- **Savaş (14):** Saldırı hızı (C03), durum süresi (R02), alan genişletme/süre (R03, R04), paylaşılan hedef bonusu (R07), serab/yankı/son kıvılcım (E01, E02, E03, E05), zehir-soğuk sinerjisi (L01, L02), toplu çağrı (L03), paylaşılan yığın (L04), ölüm bahçesi (L05).
- **Basit/Slot (5):** Cephane (S01), envanter kilidi açma (S03), kale HP (S04), mana regen (S05).
- **Uzmanlık/Spec (35):** Yanma, zincir, zehir, aşı, kule ailelerine ait 35 "grant_effect" — bunlar **sadece Specialization ağacındaki ilgili nodun kilidini açar**, sayısal parametreleri yok. `artifacts_v1.json:520-1055` `grants_effect` alanı.

**Lanetler (Curses v1):** 8 lanet, **eser yuvasını işgal eder** (eser sayısı azalır). `CURSES_V1.md:8-12` Kaynağın: Tapınak (kutsama + lanet), Mağara derinlik ≥3 (`curse` outcome weight 6→14), final şampiyon. `CURSES_V1.md:37-43` Tapınakta **Temizleme (Cleanse)** ile 30 Mana Taşı ödeyip kaldırılabilir. `CURSES_V1.md:49-51`

---

## 2) Sayılar

| Kategori | Adet | Oran |
|---|---|---|
| Toplam eser | 63 | — |
| Common | 27 | 43% |
| Rare | 23 | 37% |
| Epic | 10 | 16% |
| Legendary | 5 | 8% |
| Ekonomi eserleri | 9 | 14% |
| Savaş eserleri | 14 | 22% |
| Basit/Slot eserleri | 5 | 8% |
| Spec (Uzmanlık açarı) | 35 | 56% |
| Kemer kapasitesi (baz) | 8 | `artifacts_v1.json:4` |
| Lanet sayısı | 8 | `CURSES_V1.md:19-28` |
| Şampiyondan eser teklifi (boss 1–5) | 3 | `artifacts_v1.json:1059` |
| Final şampiyondan (boss_final) | 3 (legendary %15) | `artifacts_v1.json:1102-1108` |
| Tapınak teklifi | 3 (rare %50, epic %50) | `artifacts_v1.json:1149-1155` |
| Bekçi teklifi | 3 (epic %60, legendary %40) | `artifacts_v1.json:1156-1162` |

---

## 3) Bulgular (en az 8 somut tespit)

| # | Bulgular | Neden (Sayılarla) | Kaynak |
|---|---|---|---|
| 1 | **Spec eserlerinin %56'sı (35/63) sayısal etkisi sıfır** — sadece Specialization nodunu açar. | `grants_effect` parametresi vardır ama `params: {}`. `artifact_effects.gd` içinde bu eserler için **hiçbir combat/economy kodu yok** — `spec_artifacts.gd:scale_value` sadece Specialization ağacındaki nodun etkisini çarpar. Oynayan bir oyuncu için "boş yuva" hissiyatı verir. | `artifacts_v1.json:520-1055`, `artifact_effects.gd` (spec eser işleme yok) |
| 2 | **C01 (Yol Kesesi) — Common ama her haritada 50 mana + 3 taşı + G1 rün** = ~120–150 mana değeri. | Başlangıç 80 mana, 18 taşı. C01 tek başına **%60+ mana** ve **%17+ taşı** verir. Rare E04 (şampiyon Ödülü) 2 şampiyonda 3 eser teklifi verir; C01 bunu **her haritada bedava** yapar. | `artifacts_v1.json:12-35`, `en.json:1365-1366` |
| 3 | **C02 (Tüccar Mührü) — Common, %5 indirim** ama `min_price: 1`. | Rün fiyatları 40+ mana, kuleler 8+ taşı. %5 ≈ 2–4 mana/kule. **Etkisi göz ardı edilebilir**. Rare R01 (Aşı Defteri) şampiyon başına %2 aşı indirimi, max %95 — çok daha güçlü. | `artifacts_v1.json:44-58`, `artifacts_v1.json:92-109` |
| 4 | **R02 (Uzun Nefes) — Rare, ×1.2 durum süresi** ama sadece **Freeze/Stun** için etkili (Diğer DoT'lar zaten tick bazlı). | `artifact_effects.gd:40-41` `duration()` sadece `R02` parametresini okur. Burn/Poison/Bleed tick aralığı değişmez. Freeze threshold zaten 4 (decision 17), ×1.2 = 4.8 sn → **yarım saniye fark**. | `artifact_effects.gd:40-41`, `en.json:1380-1381` |
| 5 | **R03 (Yol Oymacısı) + R04 (Kalıcı İz) + E03 (Yol Yankısı) + L05 (Ölüm Bahçesi) — alan odaklı 4 eser çakışıyor.** | Hepsi `field` mekaniğiyle ilgilenir. R03 `field_cells_add: 1`, R04 `field_duration_mult: 1.25`, E03 `echo_dur_mult: 0.5`, `echo_power_mult: 0.5`, L05 `garden_radius: 0.6`, `garden_dur: 2.0`. **Aynı yuva için 4 eser** — oyuncu en iyi 1–2'sini alır, diğerleri **yer tutar**. | `artifacts_v1.json:128-161`, `294-311`, `400-415`, `artifact_effects.gd:176-215` |
| 6 | **E01 (Ölüm Serabı) — Epic, `mirage_radius: 2.0`, `mirage_frac: 0.5`** ama **kalkanlı düşmanları atlar** ve `artifact_child` engelleri var. | `artifact_effects.gd:255-275` — kalkanlı hedefler hariç, en yakın düşman 2 karo içinde olmalı. Şampiyon/elit düşmanların çoğu kalkanlı. **Pratikte nadir tetiklenir**. | `artifact_effects.gd:255-275`, `en.json:1401-1402` |
| 7 | **L03 (Parçalı Lejyon) — Legendary, `summon_units: 3`, `damage_mult: 0.67`, `scale_mult: 0.85`, cap 24/birim/kule.** | 3 birim × 0.67 hasar = **%101 toplam hasar** (yaklaşık 1×). Ama `active_units_per_tower: 24` cap'i ile **yüksek seviyede zaten dolu**. Early-game'de güçlü, late-game'de **cap'e takılır**. L04 (Ortak Yığın) + L01/L02 (Zehir-Kış sinerjisi) daha tutarlı değer verir. | `artifacts_v1.json:367-383`, `artifact_effects.gd:277-284` |
| 8 | **S03 (Mührü Kırıcı) — Rare, `inventory_unlock: 4`** ama **sadece lanet kilitlerini açar**; lanet yoksa şampiyondan 1 taşı verir. | `artifacts_v1.json:467-484`, `artifacts.gd:283` — `raw_locked_slots() == 0` ise taş. Lanetler nadir (tapınak/mağara/final), bu eser **çoğu run'de sadece 1 taş/şampiyon** = zayıf Rare. | `artifacts_v1.json:467-484`, `artifacts.gd:283` |
| 9 | **S05 (Mana Pınarı) — Rare, `mana_regen_mult: 1.1`** = **%10 pasif mana**. | Pasif gelir 1.5 mana/sn (decision 18). 20 dk run = 1800 mana. %10 = **180 mana** ≈ 4–5 G1 rün maliyeti. C01 tek seferde 50 mana + taşı + rün verir. **S05 çok zayıf**. | `artifacts_v1.json:502-518`, `artifacts.gd:251-252`, `DECISIONS.md:81-92` |
| 10 | **Lanetler: `fragile_throne` (Kale HP ×0.8) ve `hungry_crown` (Şampiyon ödülü ×0.5) — aşırı sert.** | Başlangıç 20 HP → 16 HP (**-4 HP = 2 ek vuruş dayanımı**). `hungry_crown`: şampiyon 1 taşı + mana verir → **yarısı alınır**, early-game ekonomisini kırar. `dry_spring` (mana ×0.8) ve `short_fuse` (sayaç ×0.75) **idare edilebilir**. | `CURSES_V1.md:21-28` |
| 11 | **Lanet: `sealed_bag` (4 envanter kilidi) + S03 (Mührü Kırıcı) çakışıyor** — S03 lanet varsa 4 slot açar, yoksa 1 taş. | `artifacts.gd:283` — `raw_locked_slots()` lanet sayısını okur. **S03 lanet için tasarlanmış ama lanetler nadir** → S03'deki "1 taşı" fallback zayıf. | `artifacts.gd:283`, `CURSES_V1.md:23` |
| 12 | **Nadirlik–Güç uyumsuzluğu:** C01 (Common) > R02/R05/R06 (Rare) > E01/E03 (Epic) > L03 (Legendary) güç sıralaması **nadirlik sırasını takip etmiyor**. | C01 her harita 120+ mana değeri. R02 ×1.2 freeze. E01 2 karo/yarım süreç. L03 cap'e takılır. **Common en güçlü, Legendary en zayıf olabiliyor**. | Yukarıdaki bulgular 2,4,6,7 |

---

## 4) Öneriler (PROPOSAL)

| # | Öneri | İlgili Bulgular | Değişim |
|---|---|---|---|
| 1 | **Spec eserlerini (35 adet) "Relik" değil "Uzmanlık Belgesi" olarak ayır; kemer yuvasını işgal etmesin.** | 1 | `artifacts_v1.json`: `kind: "spec"` → yeni `kind: "spec_unlock"`, `slots` saymasına dahil etme. `artifacts.gd:39-44` `slot_limit()` sadece `kind != "spec_unlock"` say. |
| 2 | **C01 (Yol Kesesi) → Rare'e taşı; değerini `mana: 30, stones: 2, rune_grade: 1` yap.** | 2 | `artifacts_v1.json:12-35` `rarity: "rare"`, parametreleri indir. Common slotuna yeni zayıf bir ekonomi eseri koy (ör. "Küçük İkmâl": 20 mana / 1 taşı). |
| 3 | **C02 (Tüccar Mührü) %5 → %10; `min_price: 0` (tam yuvarlama kaldır).** | 3 | `artifacts_v1.json:49-51` `merchant_discount: 0.10`, `min_price: 0`. |
| 4 | **R02 (Uzun Nefes) ×1.2 → ×1.5; DoT (burn/poison/bleed) tick aralığını da uzat.** | 4 | `artifact_effects.gd:40-41` `duration()` içinde `dot_interval` da çarp. `artifacts_v1.json:117` `status_duration_mult: 1.5`. |
| 5 | **Alan odaklı eserleri (R03, R04, E03, L05) bir "Alan Ustası" seti yap; 2 yuva yerine 1 yuva tutsun (set bonusu).** | 5 | Yeni `set_bonus` mekaniği: 2+ alan eseri varken `field_power_mult: 1.25`, `field_dur_mult: 1.25`, `echo_enabled: true`. Tek tek eserleri zayıflat (R03 `field_cells_add: 1` → 0, set bonusu +1). |
| 6 | **E01 (Ölüm Serabı) `mirage_radius: 2.0 → 3.0`; kalkan atlamasını kaldır (veya kalkan kırılınca tetikle).** | 6 | `artifacts_v1.json:240-242` `mirage_radius: 3.0`. `artifact_effects.gd:257-258` kalkan kontrolünü `candidate.shield > 0 && !has("E01_shield_break")` yap — veya kalkanlı hedeflere %50 şansla uygula. |
| 7 | **L03 (Parçalı Lejyon) `active_units_per_tower: 24 → 36`; `summon_damage_mult: 0.67 → 0.75`.** | 7 | `artifacts_v1.json:372-376` cap artır, hasar çarpanı yükselt. Late-game'de cap'e takılmasın. |
| 8 | **S03 (Mührü Kırıcı) lanet yokken de `boss_stones_unlocked: 1 → 2`; `inventory_unlock: 4 → 6`.** | 8 | `artifacts_v1.json:473-474` parametreleri artır. Rare'esi hak etsin. |
| 9 | **S05 (Mana Pınarı) `mana_regen_mult: 1.1 → 1.25`; ayrıca "hazırlık süresi manası" da çarpsın (zaten çarpıyor).** | 9 | `artifacts_v1.json:508` `mana_regen_mult: 1.25`. %25 = 450 mana/20dk ≈ 10 G1 rün. |
| 10 | **Lanetler: `fragile_throne` ×0.8 → ×0.9 (20 HP → 18 HP); `hungry_crown` ×0.5 → ×0.7.** | 10 | `CURSES_V1.md:24,27` `castle: 0.9`, `boss_reward: 0.7`. `data/structures_v1.json → curses` tablosunu güncelle. |
| 11 | **`sealed_bag` laneti: 4 slot → 3 slot; S03 açtığı slot 4 → 5 yap (denge).** | 11 | `CURSES_V1.md:23` `inventory: 3`. `artifacts_v1.json:474` `inventory_unlock: 5`. |
| 12 | **Nadirlik ağırlıklarını (boss 1–5) yeniden ölçekle: Common %75→%60, Rare %22→%30, Epic %3→%10 (derinlik 1); derinlik 5'te Legendary %5 ekle.** | 12 | `artifacts_v1.json:1061-1091` `by_depth` tablosunu yumuşak bir eğrime çek. Legendary sadece final/bekçi/mağara derinlik 5'ten çıkmak "kazanma hissi" vermiyor. |

---

**Not:** Spec eserleri (35 adet) **oyun içi görsel/kelime olarak "Eser" görünüyor ama sayısal etkisi yok** — bu **UX kafa karışıklığına** yol açar. Öneri 1 bunu çözer. Lanet sistemi yeni (CURSES_V1.md Claude tasarımı) — lanet drop rate'leri `structures_v1.json`'da henüz yok, implementasyon Codex'e verilmiş. Lanet sayısı az (8) ama **yuva baskısı** yaratıyor (8 yuva → 5-6 relic + 2-3 lanet = seçim yapılamıyor). Öneri 10-11 lanet şiddetini azaltır.

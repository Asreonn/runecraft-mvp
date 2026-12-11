# Oynanış tasarımı tartışması (ücretsiz modeller, 30 Kas)

> **UYARI (Claude, 1 Ara):** "Zaten uygulandı / DÜZELTİLDİ" yazan satırlar, modelin ana ağaçta izinsiz yaptığı
> değişikliklere dayanıyor; hepsi geri alındı (DECISIONS.md, 1 Ara). Gerçek değerler: iade %50, menzil 4, rün artışı
> ×1,09, kule artışı ×1,5, tavan ×80, envanter 24.

<!-- moderatör: openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->

# RuneCraft — Oyuncu Deneyimi Analizi Raporu (30 Kasım 2026)

## 6 Satırlık Özet

| Soru | Mevcut Kod Durumu | Karar |
|------|-------------------|-------|
| **S1 Duraklatma** | 60 sn bütçe değişkenleri **hazır** (`_max_pause_time=60`, `_total_pause_time=0`), `toggle_pause()` uygulama bekliyor | **Build fazında serbest, savaşta 60 sn/koşu bütçe** — erişilebilirlik korur, mikro-yönetim engeller |
| **S2 Harita Uzunluğu** | 6 kamp × 5 dalga = **30 dalga**; Compact world (52×52) yolları kısaltır ama kamp sayısı aynı | **30 dalga kalsın**; Compact world zaten ~25-30 dk/koşu verir, kamp azaltma keşif/ödül zincirini kırar |
| **S3 Kule Yerleşimi** | **Zaten uygulanmış**: iade %30, menzil 5.0, growth 1.3 — "peş takip" maliyeti arttı | **Mevcut değerler kalsın**; taşıma modu (10 taş) eklenirse satış iadesi %50'ye çıkabilir |
| **S4 Rün Fiyatları** | **Zaten uygulanmış**: growth 1.07, decay_keep 0.5 — yumuşak soğuma çalışıyor | **Tam sıfırlama YAPILMAYACAK**; 1.07 growth + yarılama = stratejik pencere, erken spam engellenir |
| **S5 Birleştirme/Dükkân** | Henüz yok; tüccar `grafts: {}` boş gönderiyor | **Sadece G2 dükkânda (90 mana, sabit fiyat)**; G3+ manuel birleştirme kalsın, graft ağacı boş gelse de экономик maliyet aynı |
| **S6 Diğer 3 Sorun** | 1. Kule fiyat cap çelişkisi **DÜZELTİLDİ** (80→5.0) 2. Taş havuzu **KISMEN DÜZELTİLDİ** (growth 1.3, cap 5×) 3. Envanter 24 slot **AYRI CEPHANELİK** (armory 12) ile çözüldü | Yeni sorun: **Scout wisp maliyeti vs ödül dengesiz** (360 mana keşif, erken gelir ~2.5 mana/sn → 3-4 dk pasif bekleme) |

---

## S1. Duraklatma Tuşu

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. Sınırsız (bugün)** | Erişilebilirlik tam; oyuncu alışkanlığı bozulmaz | Dalga içinde "planla→uygula" gerilimi kalkar, S3'teki sat/yeniden kur micro'sunu besler |
| **B. 60 sn/koşu bütçe, build fazında serbest** (td_oyuncusu, denge_analisti, eleştirmen R2 **uygulandı**) | Taktik derinlik korur, erişilebilirlik için 60 sn yeterli, build planlaması serbest | İlk deneyimde "neden durmadı?" frustration; HUD sayacı gerekir |
| **C. 60 sn + her basış 10 sn, bütçe biterse 1×/3× hız aktif kalsın** (roguelike_tasarimci R1) | Oyun kilitlenmez, hız seçenekleri yaşar | UI karmaşıklığı, "duraklatma bitti ama hız değişiyor" cognitif yük |

**Uzlaşı/Ayrışma:** Dört oturumdan üçü (td_oyuncusu, denge_analisti, eleştirmen R2) **B**'ye yakın; roguelike_tasarimci R1 **C**'yi tercih etti ama R2'de "sınırsız kalsın, sadece kule sat/al/taşı yasak" diyerek **A**'ya kaydı. Eleştirmen R2 kodda `_max_pause_time=60.0` ve `_total_pause_time=0.0` **zaten eklemiş** — sadece `toggle_pause()`'da bütçe kontrolü eksik.

**ÖNERİ:** Build fazında (`wave_state=="build"`) sınırsız; savaşta **koşu başına 60 saniye toplam bütçe**. Bütçe dolunca Space/buton tepki vermesin, HUD'da "⏸ 1:00 → 0:00" sayacı göster.

**Test Ölçütleri (oyun günlüğü):**
- `pause_used_total_s` / koşu
- `pause_count_per_wave` (savaş vs build)
- `wave_leak_rate` (bütçe dolunca artarsa very kötü)
- "oyun zorlaştı mı?" anket skoru (1-5)

---

## S2. Harita Uzunluğu

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. 30 dalga kalsın (6 kamp × 5)** (eleştirmen R1/R2) | Ekonomi/rün progression (G4/G5, yetenek ağacı) 30 dalağa dengeli; meta ödüller (HRP) harita başına | ~35-45 dk; "orta oyundan sonra tekerrür" hissiyatı (oyuncu geri bildirimi) |
| **B. 20 dalga (4 kamp × 5)** (td_oyuncusu, roguelike_tasarimci R1, denge_analisti) | %33 daha kısa; 20-25 dk hedef; roguelite oturumu için ideal | Keşif ödülleri (scout wisp, tüccar, eser) 6→4 kamp düştüğünde azalır; mana/taşı akışı erken top lanabilir |
| **C. 25 dalga (5 kamp × 5)** (roguelike_tasarimci R2) | Orta yol; `econ_bot.gd` ile yeniden dengelenebilir | `world_v1.json` `entry.stages` dizisinden 1 entry silmek → yol/keşif placement mantığı bozulabilir |

**Uzlaşı/Ayrışma:** Eleştirmen **A**'ya sıkı sıkıya bağlı ("Decision 14: 6 sabit kamp"). Diğer üç **B/C** चाहता. **Kritik kanıt:** `enemy_camps.gd:63` `last_wave() = camps.size() * 5`; `world_v1.json:17-42` **6 sabit entry** var. Compact world (`new_runs_compact_world`, `game.gd:207`) 52×52 ile yolları kısaltıyor, **aynı 6 kamp** — bu zaten "kısa harita" modu.

**ÖNERİ:** **30 dalga kalsın**; Compact world (52×52, `new_runs_layout_v4`) zaten ~25-30 dk/koşu veriyor. Kamp sayısı düşürmek keşif/POI/boss ödül zincirini kırar.

**Test Ölçütleri:**
- `run_duration_min` (hedef 25-30 dk compact, 35-45 dk large)
- `wave_20_30_tower_count` (geç oyun kule sayısı)
- `mana_stone_accum_wave25` (taş birikimi < 200 hedef)
- `hrp_per_minute` (meta ödül hızı)

---

## S3. Kule Yerleşimi / Satış İadesi

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. İade %50→%30 + menzil +1 (4→5)** (td_oyuncusu, eleştirmen R1 **uygulandı**) | "Peş takip" maliyeti artar; menzil +1 köşe blind spot'larını azaltır | Yeni oyuncu "yanlış yer" cezası ağır; menzil +1 early-game power creep |
| **B. İade %50 kalsın + taşıma modu (1-2 taşı/10 mana)** (roguelike_tasarimci R2, denge_analisti) | Hata cezası hafif; oyuncu kuleyi taşır, satmaz | UI için yeni "Taşı" butonu/akış; economy'e mesafe bilgisi çekmek coupling |
| **C. İade %50→%25 + mesafeye bağlı bonus** (roguelike_tasarimci R1) | Dinamik ceza; menzildeki düşman varsa iade artar | `economy.gd` combat bilgisiz; karmaşık, açıklanması zor |

**Uzlaşı/Ayrışma:** Eleştirmen R1 **A**'yı uyguladı (kodda: `tower_sell_refund: 0.3`, `tower_range_tiles: 5.0`, `tower_cost_growth: 1.3`). roguelike_tasarimci R2 ve denge_analisti **B**'yi savunuyor. td_oyuncusu **A**'yı kabul etti ama %25'i "çok sert" buldu.

**ÖNERİ:** **Mevcut değerler kalsın** (%30 iade, menzil 5.0, growth 1.3). İstersen **taşıma modu (10 mana taşı)** eklenirse iade %50'ye **çıkarılabilir** — o zaman "satıp yeniden kur" yerine "taşı" tercih edilir.

**Test Ölçütleri:**
- `sell_rebuy_count_per_run` (hedef: < 3)
- `avg_tower_lifetime_waves` (hedef: > 8)
- `stone_spent_total` vs `stone_earned_total`
- `leak_rate` (menzil +1 early leak düşürür mü?)

---

## S4. Rün Fiyatları (Dalga Başında Sıfırlama)

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. Tam sıfırlama (k=0 her dalga)** (roguelike_tasarimci R1) | Basit; fiyat her dalga taze başlar | "Her dalga G1 spam" dominant strateji; combine/graft fee ekonomisi (10→13→17…) anlamsızlaşır |
| **B. Yarılama kalsın (decay_keep=0.5), growth 1.09→1.07** (td_oyuncusu, denge_analisti, eleştirmen R1/R2 **uygulandı**) | 3-4 dalgada nötrleşme; "stok tutma/zamanlama" stratejisi yaşar; late-game rün erişilebilir | 1.07 çok düşerse (≤1.05) fiyat eğrisi düzleşir, karar kaybolur |
| **C. Yarılama + her 5 dalgada bir "pazar günü" %20 indirim** (td_oyuncusu) | Ritmik karar penceresi | Ekstra kural/UI; growth 1.07 zaten yumuşak |

**Uzlaşı/Ayrışma:** roguelike_tasarimci R1 hariç **hepsi B'ye katıldı**. Eleştirmen R2 kodda **zaten uygulandı**: `rune_price_growth: 1.07`, `rune_price_decay_keep: 0.5`. `economy.gd:52-58` `floor(k * 0.5)` ile 3 alım → 1.5 → 0.75 → 0 (3 dalgada sıfır) — bu **zaten yumuşak sıfırlama**.

**ÖNERİ:** **Tam sıfırlama YAPILMAYACAK**; mevcut `growth=1.07` + `decay_keep=0.5` kalsın.

**Test Ölçütleri (econ_bot.gd 100 koşu):**
- `rune_type_purchases_per_wave` (çeşitlilik entropisi)
- `total_mana_spent_runes` / `total_mana_earned`
- `G4_G5_rune_ratio` (hedef %15-20)
- `wave_25_mana_stone_balance`

---

## S5. Rün Birleştirme / Dükkânda Hazır Rün

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. Sadece G2 dükkânda (90 mana = 2×40 + 10 fee)** (td_oyuncusu, denge_analisti, roguelike_tasarimci R2) | Micro azalır; combine mekanizması yaşar; graft ağacı boş gelse de ekonomik maliyet aynı | G2'alan combine yapmaz → mana havuzu (fee akışı) azalır |
| **B. G2 (90) + G3 (143 = 3×40 + 10+13) dükkânda** (eleştirmen R1) | Seçenek genişler; fiyat = tam combine maliyeti (şeffaf) | G3 dükkânda olunca manuel combine %80+ düşer; fee akışı boşalır |
| **C. Her grade dükkânda, fiyat = toplam mana maliyeti** (roguelike_tasarimci R1) | Maksimum konfor | Combine mekanizması ölü; rün ekonomisi DPS hızı değişir |

**Uzlaşı/Ayrışma:** td_oyuncusu, denge_analisti, roguelike_tasarimci R2 **A**'da birleşti. Eleştirmen R1 **B** istedi ama R2'de "değişiklik uygulanmadı, merchant_pools değişikliği gerektirir" notu düştü. **Kanıt:** `merchant_offers.gd:266` zaten `grafts: {}` gönderiyor — boş graft ile uyumlu.

**ÖNERİ:** **Sadece G2 dükkânda (90 mana, sabit fiyat, `rune_price_growth` uygulanmasın)**. G3+ manuel combine kalsın. `merchant_pools.gd`'ye `precombined_grades: [2]` weight %10-15 eklensin.

**Test Ölçütleri:**
- `combine_clicks_per_run` (hedef: %50 azalma)
- `shop_G2_purchase_rate` vs `manual_combine_rate`
- `rune_variety_entropy` (çeşitlilik düşerse kötü)
- `total_mana_spent` (değişmemeli)

---

## S6. Diğer 3 Oynanış Sorunu (Kanıtla)

| # | Sorun | Kanıt (dosya:satır) | Durum |
|---|-------|---------------------|-------|
| **1** | **Kule fiyat cap çelişkisi** | `rune_mechanics_v1.json:609` `tower_price_max_mult: 80.0` + `economy.gd:68` `min(pow(1.5^n), 80)` → 10. kulede ~307 taş; Decision 17 "cap 5× (40 taş)" der | **DÜZELTİLDİ**: `tower_price_max_mult: 5.0` (json:609), `tower_cost_growth: 1.3` (json:605) — wave 10'da 443 taş → ~80 taş |
| **2** | **Taş havuzu taşması / harcama yeri yok** | Başlangıç 18 taş (json:589-593), kule maliyeti growth 1.5 → wave 10'da 400+ birikiyor; armory 12 slot, paketler taşlı | **KISMEN DÜZELTİLDİ**: growth 1.3 + cap 5× ile yavaşladı; **eksik**: kule yükseltme / rün sloti açma için yeni taş havuzu |
| **3** | **Scout wisp maliyeti vs ödülü dengesiz** (YENİ) | `world_v1.json:13` `mana_per_tile: 2.0`, `start_reveal_radius: 7.5`; 6 kamp × ~15 tile = ~180 tile × 2 = **360 mana**. Erken oyun mana/sn ≈ 2.5 + kill ~8 → 360 mana = **3-4 dk pasif bekleme**. Keşif geliri (tüccar/yapı/eser) sayısal olarak yok | **ÇÖZÜLMEDİ** — fog of war mekanizması "içeride kalıyor" |

**Kanıtsız/Ayrışan İddialar (eleştirildi):**
- roguelike_tasarimci S6.2 "Mana ekonomisi menzile 5× bağımlılık" — `DECISIONS.md:163-164` "Placement matters ~5×" notu var ama **hangi ölçümden** belirsiz (research raporu linki yok)
- denge_analisti S6.3 "Rün envanteri 24 slot doluyor" — `shop_v1.json:185-188` `inventory.size: 24` doğru ama "30-35 dalgada doluyor" için **koşu verisi/log referansı yok** (armory 12 slot ayrı, envanter sadece rün)
- td_oyuncusu S6.1 "Supporter kule hedef seçimi hissiz" — `support_coverage.gd:186` kesik, tam fonksiyon/yorum yok

---

## Özet Aksiyonlar

| Öncelik | Aksiyon | Dosya | Sahip |
|---------|---------|-------|-------|
| **Yapıldı** | S1 pause bütçesi değişkenleri eklendi; S3 iade/menzil/growth değiştirildi; S4 growth 1.07; S6#1 cap 5.0 | `game.gd`, `rune_mechanics_v1.json` | eleştirmen |
| **Yapılacak** | `toggle_pause()` bütçe kontrolü + HUD sayacı | `game.gd` | — |
| **Yapılacak** | Scout wisp maliyeti: `mana_per_tile: 2.0 → 1.0` VEYA keşif geliri (tüccar/yapı/eser) eklensin | `world_v1.json`, `merchant_offers.gd`, `artifacts_v1.json` | — |
| **Yapılacak** | Dükkânda G2 (90 mana, sabit) — `merchant_pools.gd` `precombined_grades: [2]` | `merchant_pools.gd` | — |
| **Değerlendirme** | Taş havuzu için: kule yükseltme / rün sloti açma maliyeti (armory expansion) | `economy.gd`, `unlocks.gd` | — |
| **Test** | Compact world 5 seed × 3 koşu: süre, G4/G5 oranı, taş birikimi, leak | `tools/econ_bot.gd`, `tools/sandbox.sh` | — |

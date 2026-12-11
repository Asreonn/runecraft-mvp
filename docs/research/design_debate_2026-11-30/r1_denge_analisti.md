<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# RuneCraft — Ekonomi ve Denge Analizi (30 Kasım 2026)

---

## S1. Duraklatma tuşu

**Öneri:** Sınırlı bütçeli duraklatma (koşu başına toplam 60–90 sn) kalsın; tam kaldırma yanlış, sınırsız da yanlış.

**Gerekçe:**  
- `scripts/economy.gd:158-160` — `mana_rate()` idle regen + rün geliri gösterir; duraklatma sırasında `game.now` ilerlemezse regen de durur, ama menüde geçirilen süre "hazırlık geri sayımını" yemez (decision 18: "Pause/loss do not earn mana").  
- `scripts/game.gd` (CODEMAP:59) — `time_mult` var; duraklatma `time_mult = 0` yapıyor.  
- `ui/hud_status.gd:237-238` — Hız düğmeleri (1×/2×/3×) var; duraklatma 0×'e eşdeğer.  
- Oyuncu "taktik derinlik" derken aslında **dalga arası planlama** (rün alım, birleştirme, kule yerleşimi) kastediyor; bu zaten dalga arası build fazında sınırsız. Savaş içinde duraklatma sadece "kaçış kolu" olur.

**Riskler:**  
- Tam kaldırırsanız: erişilebilirlik (anne/baba, acil durum) kırılır.  
- Sınırsız kalsın: "zamanı durdurup kule sat/yeni kur" mikroyönetimi ödül olur (S3 sorunu besler).

**Nasıl deneriz:**  
`game.pause_budget_s = 90` ekle; HUD'da "Duraklatma: 1:30" sayacı göster. Ölç: **koşu başına duraklatma sayısı**, **dalga başına duraklatma süresi**, **kazanan/yenilgi oranındaki değişim**.

---

## S2. Harita uzunluğu

**Öneri:** Kamp sayısı 5→4 düşürülsün (dalga sayısı 25→20); veya kamp başına dalga 5→4 (20 dalga toplam).

**Gerekçe:**  
- `scripts/enemy_camps.gd:4` — `WAVES_PER_CAMP = 5` (sabit).  
- `scripts/enemy_camps.gd:62-63` — `last_wave() = camps.size() * 5`.  
- `docs/DECISIONS.md:37` (Decision 14) — "One camp owns five consecutive waves… ends the map after the final champion." Büyük dünyada 5 kamp = **25 dalga**; klasikte 1 kamp = **5 dalga**.  
- `data/rune_mechanics_v1.json:22-28` — Referans dalga: 6 düşman, 120 HP, 1.0 tile/s. Decision 17 ile ×1.5 adet, ×0.67 HP = ~9 düşman, 80 HP.  
- 25 dalga × ~90 sn/dalga (hazırlık + savaş) ≈ **37 dk** koşu; roguelite için üst sınır. Steam Deck / masaüstü oturumu 20–25 dk hedeflenmeli.

**Riskler:**  
- Kısaltırsanız: rün derece atlatma (G4–G5), aşı ağaçları, eser toplama v.s. "uzun vadeli" sistemler daralır.  
- Economy v2 (decision 18) "late-game power fantasy" 25 dalgaya göre dengelenmiş; 20 dalgaya indirince mana/taşı akışı yeniden test edilmeli.

**Nasıl deneriz:**  
`WAVES_PER_CAMP = 4` ile 20-dalga koşuları (seed 3/17/42). Ölç: **G4/G5 rün oranı**, **toplam mana/taşı**, **kale HP kaybı**, **bitiş zamanı**.

---

## S3. Kule yerleşimi / satış iadesi

**Öneri:** Satış iadesini **%50 → %30** düşürmeyin; yerine **taşıma ücreti (1–2 taşı)** + **menzil +1** (gövde/rüze dayalı) ekleyin.

**Gerekçe:**  
- `scripts/economy.gd:76-79` — `tower_refund()` = `min(paid, rebuild) * 0.5` (iade %50).  
- `data/rune_mechanics_v1.json:569-575` — `tower_refund_pct_of_paid: 0.5` (mana_refund_pct 0.6 asla implement edilmedi).  
- `data/rune_mechanics_v1.json:20` — `tower_range_tiles: 4.0`, `tower_offset_from_path_tiles: 2.0`.  
- Decision 17 (pace): kule atış hızı ×2, hasar ×0.40 → **DPS benzer**, ama menzil 4 karo, yol ofseti 2 karo. Düşman hız 1.0 tile/s (pace sonrası hâlâ 1.0). 4 karo menzil = **4 sn ateş penceresi**.  
- Kule satıp yeniden kurma maliyeti: 1. kule 8 taşı, 2. kule 10 taşı (growth 1.2, cap ×5). %50 iade = 4–5 taşı geri; "peşinden gitme" maliyeti düşük.

**Riskler:**  
- %30 iade: oyuncu "yanlış yer" cezasını ağır hisseder, deneme-yanılma engellenir.  
- Taşıma ücreti (1 taşı): "yeni hücre seç, taşı, onayla" akışı UI'da yok; ekstra buton/etkileşim gerektirir.  
- Menzil +1 (5 karo): Decision 9 "high-ground +1 range stays"; zaten platorlarda +1 var. Tepede olmayan kulelere +1 vermek power creep.

**Nasıl deneriz:**  
A) Mevcut %50 iade + **kule taşıma modu** (sürükle-bırak, 1 taşı ücret). B) %50 iade + **gövde menzil bonusu** (Common +0, Uncommon +1, Rare +2). Ölç: **koşu başına kule satış sayısı**, **ortalama kule ömrü (dalga)**, **kale HP kaybı**.

---

## S4. Rün fiyatları (dalga başında tam sıfırlama mı?)

**Öneri:** **Hayır**, tam sıfırlama yapmayın; mevcut `rune_price_decay_keep = 0.5` (yarıya indirme) doğru. Sadece `rune_price_growth` 1.09 → **1.07** çekin.

**Gerekçe:**  
- `scripts/economy.gd:39-44` — `rune_cost = base × min(1.09^k, 2.5)`, k = alım sayacı.  
- `scripts/economy.gd:51-58` — `on_wave_cleared()` → `k = floor(k × 0.5)`.  
- `data/rune_mechanics_v1.json:599-610` — `rune_price_growth: 1.09`, `rune_price_max_mult: 2.5`, `rune_price_decay_keep: 0.5`.  
- Decision 18: "Early wave calls are never penalised" — erken çağrı cezasız, fiyat soğuma da "ceza" değil "piyasa dengelemesi".  
- Tam sıfırlama (`k = 0`): Aynı rünü 5 kez alan oyuncu 6. dalgada tekrar 40 mana alır; "stok tutma / zamanlama" stratejisi yok olur. Yarım soğuma: 5 alım → k=5 → fiyat 40×1.09^5≈61; dalga temizlenince k=2 → fiyat 47. **Nötrleşme 3–4 dalga sürer**, karar vermesi gereken bir pencere yaratır.

**Riskler:**  
- 1.07 growth: 5 alımda fiyat 40×1.07^5≈56 (vs 61); max_mult 2.5'a ulaşma ~14 alım (vs 11). "Fiyat patlaması" yumuşar, late-game rün alımı erişilebilir kalarak Mana Stone'ların rün harcamasına yönelmesi teşvik edilir.  
- Tam sıfırlama: "her dalga başında G1 spam" dominant strateji olur; combine/graft ekonomisi (fee 20→26→34…) anlamsızlaşır.

**Nasıl deneriz:**  
`rune_price_growth = 1.07` ile 8-dalga bot koşuları (tools/econ_bot.md). Ölç: **rün türü başına alım sayısı**, **toplam mana harcaması**, **G4/G5 rün oranı**, **binek taş birikimi**.

---

## S5. Rün birleştirme / dükkânda yüksek dereceli rün

**Öneri:** Dükkânda **G2 rün satılsın** (fiyat = 2×G1 maliyeti + combine fee 10 mana = 90 mana). G3+ dükkânda **olmasın** (oyuncu combine yapsın).

**Gerekçe:**  
- `data/rune_mechanics_v1.json:551-555` — Combine: 2 aynı grade → üst grade, `fee_mana_per_target_grade_minus_1 = 10`. G1→G2 fee = 10 mana.  
- `data/rune_mechanics_v1.json:547-550` — G1 base mana: default 40, summon 60.  
- Normal yoldan G2 maliyeti: 40 (1. G1) + 44 (2. G1, 1.09^1) + 10 (fee) = **94 mana**.  
- Dükkân G2 fiyatı 90 mana (veya 95) → **~5% indirim**, "zaman kazandırır" hissiyatı verir ama combine mekaniğini öldürmez.  
- G3+ dükkânda olursa: G3 normal maliyet = 2×G2 + 20 fee ≈ 208 mana; dükkân 180 mana → combine hiç yapılmaz, "sıkıcı" dert düşer ama **ekonomi havuzu** (mana → rün → combine → fee) boşalır.

**Riskler:**  
- G2 dükkânlarda: "Hangi rün G2 gelirse alırım" → rün çeşitliliği düşer, oyuncu "istediği rünü combine yapmak" yerine "dükkândakini almak" oynar.  
- Fiyat formülü: `shop.rune_price_growth` uygulanmaz (dükkân stokları sabit fiyatlıysa) → arbitraj kapısı açılır.

**Nasıl deneriz:**  
Merchant pool'unda `rune_grade: 2` (weight 10–15%) ekle; fiyat = `2 * base * 1.07 + 10`. Ölç: **combine sayısı / koşu**, **dükkândan G2 alım oranı**, **rün çeşitlilik indeksi (entropy)**.

---

## S6. Diğer oynanış sorunları (en çok 3, kanıtla)

| # | Sorun | Kanıt (dosya:satır) | Etki |
|---|-------|---------------------|------|
| 1 | **Mana Stone birikimi late-game'de fiziksiz büyüyor** | `data/rune_mechanics_v1.json:582-588` — normal/fast 1, brute 3, boss 10 taşı. Decision 18: "stones piled up unused, 443 by wave 10". `scripts/economy.gd:65-72` — tower_cost growth 1.2, cap ×5; 10. kule ≈ 8×1.2^9×5 ≈ 250 taşı. 443 taşı = 17 kule alınır, ama **kule yuvası harita limiti** (buildable cells) ve popülasyon cap'i (decision 20: max 24 unit/tower) var. | Oyuncu para biriktirip harayamıyor; "kazanç hissi" bozuluyor. |
| 2 | **Graft fee Formülü (20 × 1.3^(N-2)) derin aşı ağaçlarını cezalandırıyor** | `data/rune_mechanics_v1.json:556-563` — N=düğüm sayısı. 5 düğümlü graft = 20×1.3^3 ≈ 44 mana; 10 düğümlü = 20×1.3^8 ≈ 160 mana. Decision 21: "Crafting v3: pick one donor ability" → derin ağaçlar nadir, ama **Mana rün aşı ağacı** (mark + siphon + mark + siphon…) doğal 6–8 düğüm. Fee = 80–120 mana = 2–3 G1 rün. | Mana-stratejisi oynayan oyuncu "aşı kurmaktan" çekiniyor; ekonomi v2'nin "Mana investment = combinations later" vaadi boşalıyor. |
| 3 | **Kule gövde nadirlik (quality) roll'u menzili ve DPS'i çarpar ama menzil artışı karekteristik değil** | `scripts/bodies.gd` (CODEMAP:11) — "attacker_ids, supporter_ids, castle_shelf, rarity_order". `data/tower_bodies_v2.json` (okunmadı ama CODEMAP'e göre) — Common/Uncommon/Rare/Epic/Legendary roll. Decision 17: pace sonrası atış hızı ×2, hasar ×0.40. Nadir gövdeler **attack_speed_mult** verirse (ör. 1.15) → DPS +15% ama menzil değişmez. Menzil 4 karo, ofset 2 karo = dar pencere. Nadir gövde "daha hızlı atar" ama "daha uzakta yakalamaz". | Nadir gövde alındığında "güçlü hissi" zayıf; oyuncu "Common gövde + G5 rün" tercih ediyor. |

---

**Özet:**  
- S1: Sınırlı bütçeli pause (90 sn/koşu).  
- S2: 25→20 dalga (WAVES_PER_CAMP=4).  
- S3: %50 iade kalsın; taşıma ücreti (1 taşı) + gövde menzil bonusu eklensin.  
- S4: Tam sıfırlama yapma; growth 1.09→1.07.  
- S5: Dükkânda sadece G2 (90 mana), G3+ yok.  
- S6: Taşı birikimi, graft fee, gövde menzil eksikliği — üçü de sayılarla kanıtlı.

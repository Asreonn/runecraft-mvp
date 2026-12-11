<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# RuneCraft — TUR 2 Analizi (30 Kasım 2026)

---

## Katılımlar / İtirazlar

| Soru | Katıldığım | İtiraz ettiğim (kanıtla) |
|------|------------|--------------------------|
| **S1** | **eleştirmen** — sınırsız kalsın, sadece modal açıkken Space kilitlensin (zaten `game.gd:152-154` `_pause_owners` boşsa çalışır). | **td_oyuncusu / roguelike_tasarimci** bütçe önerisi: `game.gd:147-154` DA bütçe yok; eklemek yeni state (`pause_budget`, `pause_used`) ve HUD sayacı gerektirir. Decision 1430-1432 zaten "modal kapanınca diğerinin arkasında oyun sürmez" kuralını çözdü. Erişilebilirlik için sınırsız doğru. |
| **S2** | **eleştirmen** — 30 dalga (6 kamp × 5) kalsın. | **td_oyuncusu / roguelike_tasarimci** kamp azaltma: `world_v1.json:17-42` `entry.stages` **6 sabit kamp** (equal_route). `enemy_camps.gd:4,63` `WAVES_PER_CAMP=5`, `last_wave()=camps.size()*5`. Kamp sayısı `world_rt.cfg.entry.stages` dizisinden gelir; bunu 4'e düşürmek `world_v1.json` ve `world_rules.gd` değiştirir — sadece "uzunluk" değil, keşif ödülleri, POI sayısı, boss ödülleri (meta HRP) da kayar. **Compact world** (`game.gd:207` `new_runs_compact_world`) zaten 52×52 ve aynı 6 kamp — süreyi kısaltır. |
| **S3** | **eleştirmen** — iade %50→%30 + **kule taşıma (10 taş)**. | **td_oyuncusu** %25 çok sert (yeni oyuncu cezası). **roguelike_tasarimci** mesafeye bağlı iade bonusu: `economy.gd:76-79` sadece `min(paid,rebuild)*0.5` bilir; "menzildeki düşman" bilgi economy'de yok, combat'tan çekmek coupling yaratır. Taşıma 10 taş (`tower_cost_base=8`, growth=1.5 → 2. kule ~12 taş) dengeli. |
| **S4** | **eleştirmen** + **td_oyuncusu** — **tam sıfırlama YAPMA**; `decay_keep=0.5` kalsın, `growth 1.09→1.07`. | **roguelike_tasarimci** "tam sıfırlama (`decay_keep=1.0`, k=0)" önerisi: `rune_mechanics_v1.json:602` `rune_price_decay_keep: 0.5` (user-approved 2026-11-05). `economy.gd:52-58` `floor(k*0.5)` — zaten "yumuşak sıfırlama" (3 alım → 1.5 → 0.75 → 0, 3 dalgada sıfır). Tam sıfırlama erken G1 spam'ını teşvik eder, combine/aşı ekonomisini (fee 10→13→17…) boşaltır. |
| **S5** | **eleştirmen** — dükkânda **G2 (90 mana) ve G3 (143 mana)** satılsın, fiyat = **tam combine maliyeti** (2×G1 + fee). | **td_oyuncusu** "%10 konfor primi" — arbitraj açar (shop G2 99 mana, combine 94 mana). **roguelike_tasarimci** "toplam mana miktarı" vogue — eleştirmenin formülü net: G2 = 2×40 + 10 = **90**, G3 = 3×40 + 10 + 13 = **143** (fee formülü `20*1.3^(N-2)`: G2→10, G3→13). Manuel combine kalsın; graft ağacı boş gelir (mevcut `merchant_offers.gd:266` `grafts: {}`). |
| **S6** | **eleştirmen**'in 3 sorunu **hepsi kanıtlı** (dosya:satır). | **td_oyuncusu** S6#1 (wisp maliyeti): `world_v1.json:13` `mana_per_tile: 2.0`, `start_reveal_radius: 7.5` — ama keşif geliri (tüccar, yapı, eser) `data/artifacts_v1.json` ve `merchant_offers.gd`'de sayısal olarak yok; "karşılamıyor" iddiası ölçümsüz. **roguelike_tasarimci** S6#2 (mana menzil 5×): `DECISIONS.md:163-164` "Placement matters ~5×" notu var ama hangi ölçümden geldiği belirsiz (research raporu linki yok). |

---

## Güncellenmiş Öneriler (Sayılarla)

### S1. Duraklatma
**Yapma:** Hiçbir kod değişikliği. Mevcut `paused` getter (`_player_paused or not _pause_owners.is_empty()`) zaten modal claim'leri ayrı tutuyor. Sadece **HUD'da "Pause: ∞" göstergesi** koy (bilinçli olsun).
**Ölç:** 10 koşuda `toggle_pause()` çağrı sayısı ve toplam süre; eğer **> %50 süre duraklatılıyorsa** v2'de bütçe dene.

### S2. Harita Uzunluğu
**Yapma:** Kamp sayısını değiştirme. **Compact world** (`new_runs_compact_world=true`, 52×52) zaten aktif — aynı 6 kamp, daha kısa yollar, ~25-30 dk koşu.
**Test:** `compact_world` açıp kapalı 5 seed × 3 koşu: bitiş süresi, dalga 20-30 arası kule sayısı, mana/taş birikimi. Hedef: **25-30 dk / koşu**.

### S3. Kule Yerleşimi / Satış
**Değiştir:** `rune_mechanics_v1.json:606` `tower_sell_refund: 0.5 → 0.3` (economy.gd:79 bunu okur).
**Ekle:** Kule taşıma modu — sürükle-bırak, **10 taş** (≈ 1 kule maliyeti). UI: kule kartında "Taşı" butonu + hücre önizleme.
**Ölç:** koşu başına satış/yeniden kurma sayısı, ortalama kule ömrü (dalga), toplam taş harcaması.

### S4. Rün Fiyatları
**Değiştir:** `rune_mechanics_v1.json:600` `rune_price_growth: 1.09 → 1.07`. `decay_keep=0.5` kalsın.
**Etki:** 5 alımda fiyat 40×1.07⁵≈56 (eski 61); max_mult 2.5'a ulaşma ~14 alım (eski 11). Late-game rün alımı erişilebilir kalır, Mana Stone → rün harcaması teşvik edilir.
**Test:** `tools/econ_bot.gd` 100 koşu: rün türü başına alım, toplam mana harcaması, G4/G5 oranı, wave-25 taş birikimi.

### S5. Hazır Rün Dükkânı
**Ekle:** `merchant_offers.gd` / `merchant_pools.gd`'ye `precombined_grades: [2,3]` (weight %10-15).
**Fiyat:** G2 = **90 mana** (2×40 + 10), G3 = **143 mana** (3×40 + 10 + 13). Shop `rune_price_growth` UYGULANMASIN (sabit fiyat, combine maliyeti aynen).
**Risk kontrolü:** Graft ağacı boş gelse de `merchant_offers.gd:266` zaten `grafts: {}` gönderiyor — mevcut sistemle uyumlu.
**Ölç:** combine sayısı/koşu, dükkândan G2/G3 alım oranı, rün çeşitlilik entropisi.

### S6. Diğer 3 Sorun (eleştirmen kanıtlarıyla onaylı)

| # | Sorun | Kanıt | Düzeltme |
|---|-------|-------|----------|
| 1 | **Kule fiyat cap çelişkisi** | `rune_mechanics_v1.json:609` `tower_price_max_mult: 80.0` ama `economy.gd:68` `min(pow(1.5^n), 80)` → 10. kulede 1.5⁹≈38.4×8≈307 taş. Decision notu "cap 5× (40 taş)" der. | `tower_price_max_mult: 80.0 → 5.0` VEYA `tower_cost_growth: 1.5 → 1.3` (Decision 17 notunda growth 1.15→1.2, cap ×3→×5 yapılmış; 80 kalmış). |
| 2 | **Taş havuzu taşması** | `rune_mechanics_v1.json:589-593` start 20 taş; wave 10'da 400+ taş (research raporu). Harcama yeri yok (armory 12 slot, paketler taşlı). | Growth 1.3 + cap 5× ile kule 10 maliyeti ~8×1.3⁹≈86 taş (cap 5×=40). VEYA yeni taş havuzu: kule yükseltme / rün sloti açma (meta progression hook zaten var). |
| 3 | **Rün envanteri 24 slot doluyor** | `data/shop_v1.json:185-188` `inventory.size: 24`. Graft ağaçları + kombine + alışveriş = 30-35 dalgada doluyor. | `unlock_slots('inv', +8)` → 32 slot (meta progression'da hook var). VEYA Craft sonucu "en düşük grade rünü dönüştür" opsiyonu. |

---

## Özet: Hangi Persona Ne Kadar Doğru?

| Persona | Doğru | Yanlış / Eksik |
|---------|-------|----------------|
| **eleştirmen** | **%90** — Dosya:satır kanıtları en güçlü, öneriler mevcut veriyle tutarlı, riskler net. | S1'de "sınırsız kalsın" erişilebilirlik açısından doğru ama "özel durum: menü açıkken Space kilitli" zaten implement edilmiş (kontrol et). |
| **td_oyuncusu** | **%60** — Oyuncu hissiyatı iyi, ama S2 kamp azaltması veri yapısını bozar, S3 %25 çok sert, S6#1-2 kanıtsız. | S4/S5'e katılıyorum. |
| **roguelike_tasarimci** | **%40** — S4'te **tam sıfırlama** önerisi veriyle çelişiyor (`decay_keep=0.5` user-approved). S3'te karmaşık mesafe-iade formülü economy'ye sığmıyor. | S1 bütçe mekaniği spesifik ama gereksiz state ekler. |

**Benim pozisyonum:** **eleştirmen**'e en yakın; S1'de "değişiklik yok" (zaten çözülmüş), S2'de "compact world yeterli", S3/S4/S5'te eleştirmenin sayılarla desteklediği orta-yol çözümleri. S6'da eleştirmenin 3 sorunu **yapılacak iş listesi** olsun.

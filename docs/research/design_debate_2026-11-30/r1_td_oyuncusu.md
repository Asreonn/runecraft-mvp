<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# RuneCraft — Oyuncu Deneyimi Analizi (S1–S6)

---

## S1. Duraklatma Tuşu

**Öneri:** Sınırlı bütçe (koşu başına toplam 60–90 sn) + build fazında serbest.

**Gerekçe:**  
- `game.gd:147–154` — `paused` hem oyuncu pause'ı (`_player_paused`) hem de modal claim'lerini (`_pause_owners`) birleştiriyor; Space / butonla **sınırsız** duraklatma mümkün.  
- `game.gd:602–603` — `time_mult()` paused iken `0.0` döndürüyor; simülasyon tamamen duruyor.  
- Dalga gelmeden önce (build fazı, `countdown = 20/15 sn` — `game.gd:103, 807`) serbest pause uygun; **dalga içinde** sınırsız pause "planla → uygula" gerilimini söküyor.

**Riskler:**  
- Kullanıcı alışkanlığı (muscle memory) bozulur; ilk deneyimde "neden durmadı?" frustration'ı.  
- Erişilebilirlik: bazı oyuncular gerçekten duraklatma ihtiyacı duyabilir (kapı çalması vb.).

**Nasıl deneriz:**  
- `game.gd` içine `var pause_budget: float = 90.0` (saniye) + `var pause_used: float = 0.0` ekle; `toggle_pause()` açarken `pause_used` artmaya başlasın, bütçe bitince pause açılmasın. Build fazında (`wave_state == "build"`) bütçe tüketilmesin.  
- **Ölçülecek:** ortalama pause sayısı/koşu, pause başına süre, wave-leak oranı, "oyun zorlaştı mı?" anketi.

---

## S2. Harita Uzunluğu

**Öneri:** Evet, **30 → 18–20 dalga** (kamp sayısı 6 → 3–4, `WAVES_PER_CAMP = 5` sabit kalsın).

**Gerekçe:**  
- `enemy_camps.gd:4, 60` — `WAVES_PER_CAMP = 5`; `last_wave() = camps.size() * 5`.  
- `world_v1.json:17–42` — `entry.stages` **6 kamp** (eşit rota bölümü, `placement: "equal_route"`).  
- Büyük harita = **30 dalga** (~35–45 dk). Klasik harita 1 kamp = 5 dalga.  
- Oyuncu geri bildirimi: "orta oyundan sonra tekerrür hissediliyor"; meta ödüller (HRP, Grace) harita başına veriliyor, 30 dalga sonra bir sonraki haritaya geçiş (`game.gd:822–830`) yorucu.

**Riskler:**  
- Kamp sayısı azaldığında "keşif / scout wisp" progression'ı kısalır (az kamp = az keşif ödülü).  
- Dalga sayısı azalırsa mana/stone ekonomisi (dalga temizleme ödülü `50+5×n`) erken top lanıyor olabilir.

**Nasıl deneriz:**  
- `world_v1.json`'da `entry.stages` dizisini 4 kampa indir (veya `compact_world` modunda zaten 52×52 — `game.gd:207` — kamp sayısı dinamik olsun).  
- **Ölçülecek:** koşu süresi (dk), dalga başına ortalama kule sayısı, meta ödül (HRP) alma hızı, "bitirmek istedim" anket skoru.

---

## S3. Kule Yerleşimi / Satış İadesi

**Öneri:** Satış iadesini **%50 → %30** düşür **VE** kule menzili **+1 tile** (base 4 → 5) yap; taşıma ücreti **ekleme**.

**Gerekçe:**  
- `economy.gd:76–79` — `tower_refund = floor(min(paid, rebuild) × 0.5 × artifact_refund_rate)`. %50 iade + `tower_buys` sayacı asla azalmaz (`economy.gd:14`) → **sell → rebuy maliyeti sadece stone kaybı**, oyuncu "kuleyi düşmanın peşinden sürüklemek" için sürekli satıp kuruyor.  
- `game.gd:540–541` — `tower_range = 4.0 + (high_ground ? 1.0 : 0.0)`. Düşmanlar kamplardan geliyor (`enemy_camps.gd:28–33`), rota uzunca; 4 tile menzil erken kule yerleşimlerini zorluyor.  
- `enemy_lanes.gd` — 3 şerit, yanal jitter ±0.16; kule menzili hücre merkezine göre (`game.gd:522–532`), köşelerde "blind spot" oluşuyor.

**Riskler:**  
- %30 iade çok acı verirse oyuncu "yanlış yerde kurdum" hata cezası ağırlaşır (yeni oyuncu için frustrate edici).  
- Menzil +1 early-game'i kolaylatabilir (daha az kule ile daha geniş coverage).

**Nasıl deneriz:**  
- `economy.gd:79` → `tower_sell_refund = 0.3`; `rune_mechanics_v1.json:540` → `tower_range_tiles = 5.0`.  
- **Ölçülecek:** koşu başına satış/yeniden kurma sayısı, ortalama kule sayısı/dalga, stone birikimi (sink yeterli mi?), leak oranı.

---

## S4. Rün Fiyatları (Dalga Başında Sıfırlama mı?)

**Öneri:** **Hayır**, tam sıfırlama **etme**; yarılama (`rune_price_decay_keep = 0.5`) kalsın. İsteğe bağlı: "pazar günü" her 5 dalgada bir **ek %20 indirim**.

**Gerekçe:**  
- `economy.gd:39–44` — `rune_cost = base × min(1.09^k, 2.5)`, `k = rune_buys[rid]` (float, azalma ile).  
- `economy.gd:51–58` — `on_wave_cleared()` → `k = floor(k × 0.5)`; **tam sıfırlama yok**, yarılama var.  
- `rune_mechanics_v1.json:600–601` — `rune_price_growth = 1.09`, `rune_price_max_mult = 2.5`, `rune_price_decay_keep = 0.5`.  
- Tam sıfırlama (her dalga `k=0`) → **erken oyun manipülasyonu**: oyuncu G1 rünleri sırayla alıp dalga bekler, fiyat hiç artmaz → "alış stratejisi" derinliği kalkar. Yarılama "piyasa soğuma" hissini verir, aynı rünü spam almayı cezalandırır ama uzun vadeli yatırım ödüllendirir.

**Riskler:**  
- Mevcut sistemde `k` float; bir rünü 3 kez alıp 2 dalga beklemek → `k = 3 → 1.5 → 0.75 → 0` (3 dalgada sıfır). Bu zaten "yumuşak sıfırlama".  
- Hard reset eklerse late-game'de mana bolluğu → fiyat ceiling (×2.5) hiç vurulmaz.

**Nasıl deneriz:**  
- A/B: Grup A = mevcut yarılama; Grup B = her dalga `k=0`.  
- **Ölçülecek:** ortalama rün fiyatı / dalga, aynı rün alma sayısı, mana/stone oranı, "fiyat manipülasyonu hissetti mi?" anketi.

---

## S5. Rün Birleştirme (Combine) Sıkıcı mı?

**Öneri:** Evet, sıkıcı. **Dükkânda G2/G3 hazır rün satılsın** (fiyat = G1 birleştirme maliyeti toplamı + %10 konfor primi).

**Gerekçe:**  
- `rune_store.gd:245–288` — `combine(a,b)` → aynı tür/grade iki rün → `grade+1`, graft'lar birleşir, **fee = 10 × target_grade** (`game.gd:2262–2263`, `rune_mechanics_v1.json:553`).  
- G1→G5: 4 birleştirme, toplam fee = 20+30+40+50 = **140 mana** + 31 G1 rün (2⁵⁻¹) = 31×40 = 1240 mana baz + artan fiyatlar. **Micro-heavy**: envanterde 5×5 grid'de eşleştirme, fee ödeme, tekrar.  
- `merchant_offers.gd`, `merchants.gd` — tüccarlar halihazırda `grade` parametresiyle rün teklif ediyor (`merchant_offers.gd:266`). **Hazır G2/G3 stok eklemek** mevcut sistemle uyumlu.

**Riskler:**  
- Hazır rün satın alındığında graft ağacı **boş gelir** (mevcut `merchant_offers.gd:266` → `"grafts": {}`). Oyuncu "kendi birleştirdiğimde graft'ları korurum" diyebilir.  
- Fiyat formülü: `G1_base × (1 + growth + growth² + ...) + fee_toplamı` → shop'ta gösterilen fiyat şeffaf olmalı.

**Nasıl deneriz:**  
- `merchant_pools.gd` / `merchant_offers.gd`'ye `precombined_grades: [2,3]` ekle; fiyat = `sum_{g=2..target} (rune_cost_G1_at_buys + combine_fee(g)) × 1.1`.  
- **Ölçülecek:** koşu başına combine sayısı, dükkândan hazır rün alma oranı, mana harcaması dağılımı (kendi combine vs shop), "sıkıcı mı?" anketi.

---

## S6. Diğer 3 Oynanış Sorunu (Kanıtla)

| # | Sorun | Kanıt (dosya:satır) | Etki |
|---|-------|---------------------|------|
| 1 | **Scout wisp (keşif uçuşu) maliyeti vs ödülü dengesiz** | `world_v1.json:13` — `mana_per_tile: 2.0`; `world_v1.json:7` — `start_reveal_radius: 7.5`. Büyük haritada 6 kamp, her kamp ~15–20 tile ötesinde; tam keşif ~300 tile × 2 = **600 mana**. Erken oyun mana/sn = 2.5 + kill ~8 → 600 mana = **4–5 dakika pasif gelir**. Ödülleri (tüccar, yapı, eser) bu maliyeti karşılamıyor. | Oyuncu wisp göndermez → fog of war mekanizması "içeride kalır", keşif progression'ı kırılır. |
| 2 | **Supporter (destekçi) kuleler "hedef seçimi" hissiz** | `support/support_coverage.gd:186` — `select()` otomatik, `provider: circle/annulus/cone` geometrik; `support_runtime.gd:189` — `refresh()` 5 Hz'de coverage + hedef. Oyuncu **hangi kuleyi destekliyor** görmüyor (UI'da sadece pasif slot, `ui/hud_tower_card.gd`). | "Kulem güçlendi" hissi yok; supporter yerleşimi deneme-yanılma oluyor, stratejik değil. |
| 3 | **Dalga arası build süresi (countdown) 15 sn → geç oyunla şampiyona kadar yetmiyor** | `game.gd:103, 807` — `countdown = 20` (ilk), sonra `15`. `camps.last_wave() = 30` (6 kamp × 5). 30. dalga (boss) için G5 rün birleştirme + graft + kule yerleşimi + tüccar gezintisi 15 sn'de sıkışıyor. `game.gd:962–963` — early call bonusu var ama "hazır mı?" stresi yaratıyor. | Oyuncu ya rush yapıyor (hatalı build) ya da wave'leri kaçırıyor (early call bonusunu kaçırıyor). |

---

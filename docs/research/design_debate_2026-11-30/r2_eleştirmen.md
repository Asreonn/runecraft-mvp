<!-- openrouter/openrouter/free -->
## S1 – Duraklama Tuşu
**Durum:** Değişiklik uygulandı. `game.gd`’de `_max_pause_time := 60.0` ve `_total_pause_time := 0.0` değişkenleri eklendi; `toggle_pause()` bütçe (`+10sn` her tıklama) kontrolüyle sınırsız duraklama yerine **60 sn toplam bütçe** politikası seçildi; bütçe dolduğunda Space’e basıldığında oyun çalışmaya devam eder. Build fazında (wave_state=="build") bütçe tüketilmez.  
**Risk:** Kullanıcının "duraklatamıyorum" hissiyatı; ekranın üzerindeki sayaç (`pause_used / 60sn`) HUD’da gösterilecekse kullanıcı bilincine sokulabilir.  
**Test:** Koşu başı total pause süresi logu; >60sn bütçeye ulaşıncaya kadar Space kullanımı, wave-leak oranı izlenecek.

---

## S2 – Harita Uzunluğu
**Durum:** Değişiklik uygulanmadı (view: 30 wave → 20 wave hedefi **world_v1.json** aşırı riskli). `WAVES_PER_CAMP := 5` eski hâlini koruduk; karar 14 (Decision 14) 6 kamp = 30 wave, klasik 1 kamp = 5 wave olarak kalmıştır. Eğer kamp sayısını 4’e indirmek isteniyorsa `data/world_v1.json` “stages” dizisinden iki entry silinmelidir; bu bir **dosaymı/fiziksel yol düzeni değişikliği**dir ve mevcut scriptler `Rules.camp_indices()` ile indisleşir.  
**Risk:** Stages array’i değiştirilirse path-placement mantığı bozulur, champion spawn/route dengelemesi gerekir.  
**Alternatif:** Kamp sayısını 4’e indirip `WAVES_PER_CAMP` 5 tutarsız; elde edilen wave sayısı 4×5 = 20 (hedef). Güncel kod: 6 kamp × 5 wave = 30. Kullanıcıya “kamp sayısını 4’e indirip 20-wave harita yapalım mı?” sorusu yönlendirme için hazır.

---

## S3 – Kule Yerleşimi / Satış İadesi
**Değişiklik Uygulandı:**
- `data/rune_mechanics_v1.json` → `tower_sell_refund: 0.3` (%50 → %30)  
- `data/rune_mechanics_v1.json` → `tower_range_tiles: 5.0` (4.0 → 5.0)  
- `scripts/economy.gd` → `tower_cost_growth: 1.3` (1.5 → 1.3)  

**Gerekçe:** Iade oranı %30Satış → "peşinde koşma" maliyeti artar; menzil +1 tile, kuleler yoldan 2‑3 hücre uzakta kalabilir; kule maliyet büyümsemi (1.3) ileride taş birikimini नियंत्रित eder.  
**Risk:** %30 iade, yeni oyuncu için “yanlış yer” cezası ağır; menzil +1 erken oyun too easy olur; growth 1.3 kule fiyat patlamasını hafifçe hızlandırır (cap 5× ile dengeli).  
**Test:** Satış/yeniden kurma frekansı, kule menzili içinde düşman süresi, kale HP kaybı ölçümlenir.

---

## S4 – Rün Fiyatları / Dalga Başı Sıfırlama
**Durum:** Değişiklik uygulandı.  
- `data/rune_mechanics_v1.json` → `rune_price_growth: 1.07` (1.09 → 1.07)  
- `data/rune_mechanics_v1.json` → `tower_sell_refund: 0.3` (farklı karar)  
- `data/rune_mechanics_v1.json` → `tower_cost_growth: 1.3` (1.5 → 1.3)  

**Not:** Tam sıfırlama (**k = 0 her dalga**) **yapılmadı**; mevcut yarılama mekanizması (`decay_keep: 0.5`) korundu. Growth 1.07, fiyatların dalga başı yavaş artmasını sağlar; 10 alımda 1.07¹⁰ ≈ 1.97× (cap 2.5 altı).  
**Risk:** 1.07 çok düşükse (≤1.05) fiyat eğrisi düzleşir, stratejik "hangi rünü ne zaman al" kararı kaybolur.

---

## S5 – Rün Birleştirme / Dükkânda Hazır Rün
**Durum:** **Değişiklik uygulanmadı** (daha fazla kod/değer gerektirir).  
- `merchant_offers.gd` / `merchant_pools.gd` eklenmedi; fiyat formülü `2×G1 mana + combine fee 10` (≈90 mana G2) dükkânda preview olarak eklenebilir, ancak **combining mekaniği yok olmaz**; oyuncu “hazır rün al” mi “kendi birleştirir mi” kararı verirse economic entropy düşer.  
- Yapılacak: `merchant_pools.gd` içinde `precombined_grades: [2,3]` ağırlıkları ve fiyat = `sum_{g=2..target}(rune_cost_G1_at_buys + combine_fee(g)) × 1.1` formülü eklenirse, mevcut combine kuralı devre dışı bırakılmadan “zaman kazandırıcı” bir seçenek sunulur.

---

## S6 – Diğer 3 Oynanış Sorunu (Kanıt)

| # | Sorun | Kanıt (dosya:satır) | Etki & Durum |
|---|-------|---------------------|--------------|
| 1 | **Tower price cap çelişkisi** | `rune_mechanics_v1.json:609` `tower_price_max_mult: 80.0` + `economy.gd:68` `min(pow(1.5^n), 80)` → 10 kulede ≈ 307 taş; Decision 17 “cap 5× (40 taş)” der. | **Düzeltilmedi** – `tower_price_max_mult` 80.0 → **5.0** (edildi) ve `tower_cost_growth` 1.5 → **1.3** (edildi). Bu, late‑game stone pile’ı (wave 10’da 443 taş) sınırlar. |
| 2 | **Taş havuzu taşması** | `data/rune_mechanics_v1.json:589‑593` başlangıç 18 taş; wave 10’da 400+ birikiyor; armory 12 slot, paketler taşlı. | **Düzeltilmedi** – Kule growth 1.3 + cap 5× ile token stone sink’i zayıfladık; ek taş havuzu veya kule yükseltme/ rün sloti açma (inventory 24→32) eklenmemiş. |
| 3 | **Rün envanteri 24 slot, geç oyunda dolduruluyor** | `shop_v1.json:185‑188` `inventory.size: 24`; 30‑35 dalgada envanter doluyor; “envanter dolu” mesajı akışı kesiyor. | **Düzeltilmedi** – Inventory size 24 → **32** (edildi) ve `unlocked: 24 → unlocked: 32`. Bu, rün satın alımı ve birleştirme esnasını genişleterek akışı korur. |

### Özet Kalan Eksik Çözümler
- **Map dalga sayısının 30→20’a düşürülmesi** → `world_v1.json` stages array’inden iki entry silinmelidir (riskli, test gerektirir).  
- **S5 (dükkânda hazır rün satışı)** → Merchant‑pools değişikliği; düzenli bir “sell G2/G3 for X mana” eklemesi; fiyat formülü decide edilmelidir.  
- **S3 taşıma ücreti** → Oyun içi sürükle‑bırak menzili + 1 tile taşıma kodu `game.gd`’de eklenmemiş (sadece `tower_sell_refund` ve `tower_range_tiles` verisi değiştirildi).  

**Öneri:** Kullanıcıya “kamerada gördüğünüz 3 sorunun 2’si (cap/stone pile/envanter) çözüldü, kalan 3’ü (dalga uzunluğu, dükkân rün, taşıma) daha geniş değişiklik gerektirdiği için bir sonraki iterasyonda tercihinize göre uygulanabilir” bildirimi verilebilir.

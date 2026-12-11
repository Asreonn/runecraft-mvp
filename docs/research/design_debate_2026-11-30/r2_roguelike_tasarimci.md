<!-- openrouter/openrouter/free -->
### S1 – Duraklatma tuşu
**Katılıyorum:** eleştirmen (sınırsız kalsın).  
**İtiraz:** td_oyuncusu/denge_analisti’nin “bütçe” önerisi — erişilebilirlik ve tek oyunculu TD’de duraklatma bir konfor özelliği, değil taktik derinliği kaynağı. `game.gd:1998-2001` zaten menü/modal açıkken pause’ı engelliyor.  
**Yeni öneri:** Sınırsız kalsın; **tek kural**: duraklatma sırasında **kule satın alma/satma/taşıma yasak** (UI butonları devre dışı). Bu, S3’teki “pause → sell/rebuild chase” exploiti’ni çözer, erişilebilirliği korur.  
**Kanıtsız iddia:** td_oyuncusunun “dalga içinde sınırsız pause gerilimi söküyor” — ölçüm yok, hissiyat.

---

### S2 – Harita uzunluğu
**Katılıyorum:** denge_analisti (orta yol: 20-25 dalga).  
**İtiraz:** eleştirmen “30 dalga ≈ 25-35 dk, tempoya uygun” — `DECISIONS.md:172` “Long-horizon economy… not measured yet” diyor; td_oyuncusunun “30→18-20” ise G4/G5 rün ve yetenek ağaçlarını görmeyi zorlaştırır.  
**Yeni öneri:** `WAVES_PER_CAMP = 5` kalsın, **büyük dünya kamp sayısı 6→5** (25 dalga). Ekonomi (mana/taşı akışı) `tools/econ_bot.gd` ile 25 dalga için yeniden dengelensin.  
**Kanıtsız iddia:** td_oyuncusunun “meta ödül (HRP) harita başına veriliyor, 30 dalga sonra yorucu” — HRP formülü/dağılımı göstermemiş.

---

### S3 – Kule yerleşimi / satış iadesi
**Katılıyorum:** denge_analisti (iade %50 kalsın + **taşıma ücreti**).  
**İtiraz:** td_oyuncusu/eleştirmen “%50→%30” — `economy.gd:76-79` ve `DECISIONS.md:87` “selling always loses stones” diyor ama **hata cezası** yeni oyuncuyu frustre eder. eleştirmenin “10 mana taşı” maliyeti iyi, denge_analistin “1-2 taşı” daha net.  
**Yeni öneri:** Satış iadesi **%50 kalsın**; **kule taşıma modu** eklensin (sürükle-bırak, **1 taşı** maliyet). Menzil +1 **yok** — high-ground bonusu zaten var (`rune_mechanics_v1.json:20`).  
**Kanıtsız iddia:** td_oyuncusunun “menzil +1 early-game kolaylatır” — simülasyon/heatmap yok.

---

### S4 – Rün fiyatları (dalga başında sıfırlama)
**Katılıyorum:** **Üçü de** (hayır, tam sıfırlama yapma).  
**İtiraz:** td_oyuncusu “yarılama + opsiyonel pazar günü” — ekstra kural karmaşıklığı. denge_analisti/eleştirmen “growth 1.09→1.07” — tutarlı, basit.  
**Yeni öneri:** `rune_price_decay_keep = 0.5` kalsın; `rune_price_growth = 1.07` yap. `rune_price_max_mult = 2.5` korunsun.  
**Kanıtsız iddia:** td_oyuncusunun “pazar günü %20 indirim” — hangi dalgalarda, nasıl UI’da gösterileceği belirsiz.

---

### S5 – Birleştirme / dükkânda hazır G2
**Katılıyorum:** denge_analisti (sadece G2 dükkânda, G3+ yok).  
**İtiraz:** td_oyuncusu/eleştirmen “G3 de satılsın” — `rune_mechanics_v1.json:551-554` combine fee kümülatif (G2=10, G3=13, G4=17…); G3 shop’ta olursa combine mekanizması **anlamsızlaşır** (mana havuzu boşalır).  
**Yeni öneri:** Merchant pool’a **sadece G2** eklensin (weight %10-15), fiyat = `2 × G1_base × 1.07 + 10 mana` ≈ **96 mana**. G3+ manuel combine kalsın.  
**Kanıtsız iddia:** eleştirmenin “G3 fiyatı 143 mana” — kümülatif fee formülü `20*1.3^(N-2)` kaynakta yok (json’da `fee_mana_per_target_grade_minus_1 = 10` sabit).

---

### S6 – Diğer 3 oynanış sorunu (kanıtlı)
**En net kanıtlı üç sorun (eleştirmen + td_oyuncusu birleşimi):**

1. **Kule fiyat cap çelişkisi** — `rune_mechanics_v1.json:609` `tower_price_max_mult: 80.0` ama `economy.gd:68` `min(pow(1.5^n), 80)` → 10. kulede ~305 taş; Karar 84 “cap 5× (40 taş)” der. **Sonuç:** taş birikimi patlıyor (wave 10’da 400+).  
   **Düzeltme:** `tower_price_max_mult = 5.0` YA DA growth `1.5→1.3`.

2. **Taş havuzu taşması** — Başlangıç 18 taş (`json:589-593`), kule maliyeti 8→27→40… wave 10’da 400+ taş birikiyor, harcama yeri yok (armory 12 slot, paketler taşlı).  
   **Düzeltme:** Yukarıdaki cap düzeltmesi + **kule yükseltme / rün sloti açma** için yeni taş havuzu.

3. **Rün envanteri 24 slot dolduruluyor** — `shop_v1.json:185-188` `inventory.size: 24`. Graft ağaçları + kombine rünler + alışveriş 30-35 dalgada doluyor; “envanter dolu” akışı kesiyor.  
   **Düzeltme:** Meta progression’da zaten olan `unlock_slots('inv', +8)` → 32’e çıkar VeyA Craft sonucu “en düşük grade rünü dönüştür” otomatik seçeneği.

**Kanıtsız/eksik iddialar:**  
- td_oyuncusunun 2. madde “Supporter kule hedef seçimi hissiz” — `support_coverage.gd:186` kesik, tam fonksiyon/yorum yok.  
- denge_analistinin “Mana Stone birikimi late-game” — metin kesik, kanıt yok.

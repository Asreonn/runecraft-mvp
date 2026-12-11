<!-- openrouter/openrouter/free -->
**S1 – Duraklatma tuşu**  
**Öneri:** Sınırsız kalsın; tek kısıt: menü/karar paneli açıksa Space çalışmasın (zaten öyle).  
**Gerekçe:** `scripts/game.gd:1998‑2001` – `toggle_pause` sadece `_pause_owners` boşsa çalışır; oyuncu duraklatması (`_player_paused`) herhangi bir bütçe/cooldown yok. TD türünde tek oyunculu, mikro‑yönetim isteyen oyuncular için duraklatma bir konfor/erişilebilirlik özelliği, taktik derinliği zaten dalga planlaması ve kule yerleşimindedir.  
**Riskler:** Hiçbiri; sınırlama eklerse “oyun beni bekletmiyor” hissiyatı bozulur, erişilebilirlik düşer.  
**Test:** 10 koşuda “toplam duraklatma süresi / koşu süresi” oranı ve “dalga başına Space basım sayısı” loglansın; > %50 süre duraklatırlarsa bir sonraki iterasyonda bütçe denesin.

---

**S2 – Harita uzunluğu**  
**Öneri:** Büyük dünya 30 dalga (6 kamp × 5) kalsın; klasik 5 dalga (1 kamp) korunsun.  
**Gerekçe:** `scripts/enemy_camps.gd:4,63` – `WAVES_PER_CAMP = 5`; `last_wave()` `camps.size()*5` döndürür. `placement_entries` (satır 32‑42) büyük dünyada 6 sabit kamp yerleştirir (Karar 14). 30 dalga ≈ 25‑35 dk; tempoyla uyumlu.  
**Riskler:** Kısaltırsanız (ör. kamp başına 3 dalga) ekonomi ve rün yükseltme penceresi daralır; uzatırsanız son dalgalarda FPS/tekrarlama sorunu büyür (Karar 17: iGPU 45 fps).  
**Test:** 5 seed × 3 koşu ile “ortalama bitiş süresi”, “dalga 20‑30 arası kule sayısı”, “mana/taş birikimi” ölçülsün; hedef 25‑30 dk / koşu.

---

**S3 – Kule yerleşimi / satış iadesi**  
**Öneri:** Satış iadesini %50 → **%30** düşür; ekstra olarak **kule taşıma** (mevcut kuleyi 1 hücre öteleme) **10 mana taşı** maliyetli bir eylem olarak ekle.  
**Gerekçe:** `scripts/economy.gd:76‑79` – `tower_refund = floor(min(paid, rebuild) * 0.5)`. Oyuncu düşman menziline gelene kadar satıp yeniden kuruyor; iade yüksek olduğu için maliyetsiz “peş takip” oluyor. Menzil: `data/rune_mechanics_v1.json:20` → `tower_range_tiles = 4.0`; 3 şeritli yolda (AM9) kuleler yoldan 2‑3 hücre uzakta kalabiliyor. Taşıma maliyeti churn’u cezalandırır, menzil/rota tasarımını bozmaz.  
**Riskler:** %30 çok düşükse erken oyunda hata yapma cezası ağırlaşır; taşıma maliyeti 10 taş (≈ 1 kule) dengeli başlangıç.  
**Test:** “Satış/yeniden kurma sayısı / koşu”, “ortalama kule menzili içindeki düşman süresi”, “toplam taş harcaması” karşılaştırılsün (önce/sonra).

---

**S4 – Rün fiyat sıfırlaması**  
**Öneri:** **Hayır, tam sıfırlama yapma**; mevcut `rune_price_decay_keep = 0.5` (her temizlenen dalgada alım sayısı yarılanır) kalsın; sadece `rune_price_growth` **1.09 → 1.07** çekilsin.  
**Gerekçe:** `data/rune_mechanics_v1.json:600‑602` – growth 1.09, cap 2.5×, decay_keep 0.5. Tam sıfırlama (k=0) erken oyunda rün spam’ını teşvik eder, “piyasa soğuma” mekanizmasını ortadan kaldırır ve geç dalgalarda fiyat baskısını kaldırır. Growth 1.07 ile 10 alımda 1.07¹⁰ ≈ 1.97× (cap 2.5 altındayken) daha yumuşak büyür; yine de dalga başı yarılanma ile uzun vadeli kontrol sağlanır.  
**Riskler:** Growth çok düşürülürse (≤1.05) fiyat eğrisi neredeyse düzleşir, stratejik “hangi rünü ne zaman al” kararı kaybolur.  
**Test:** `tools/econ_bot.gd` ile 100 koşu: “rün türü başına alım sayısı”, “toplam mana harcaması”, “G4/G5 rün oranı”, “wave‑25 mana/taş birikimi” loglansın; hedef: G4/G5 oranı %15‑20 arası, taş birikimi < 200.

---

**S5 – Birleştirme sıkıcılığı / dükkânda hazır G2**  
**Öneri:** **Evet, dükkânda “birleştirilmiş” G2 (ve G3) rün satılsın**; fiyatı = 2× G1 mana maliyeti + birleştirme ücreti (10 mana) = **90 mana** (G1=40, 2×40+10). G3 = 3×40 + 10+13 = **143 mana** (kümülatif ücret formülü `20*1.3^(N-2)`). Bu seçenek *ekstra* olarak sunulsun, manuel birleştirme kalsın.  
**Gerekçe:** `data/rune_mechanics_v1.json:551‑554` – combine kuralı: aynı tür/grade ikisi → üst grade, ücret `fee_mana_per_target_grade_minus_1 = 10` (G2 için 10, G3 için 13, …). Oyuncu her seferinde Craft masasında 2‑3 tıkla birleştiriyor; dükkânda hazır alım microtick’i azaltır, ekonomik maliyet aynı kalır (mana taşı cinsinden ödeme yok, mana ile).  
**Riskler:** Hazır rün çok ucuzsa (ör. 2×G1 mana’sı) manuel birleştirme anlamsızlaşır; fiyat formülü yukarıda aynen aynen yansıtılmalı.  
**Test:** “Manuel birleştirme tıklama sayısı / koşu”, “dükkândan alınan hazır rün oranı”, “toplam mana harcaması” A/B ile ölçülsün.

---

**S6 – Diğer 3 oynanış sorunu (kanıtla)**  

1. **Kule fiyat cap çelişkisi** – `data/rune_mechanics_v1.json:609` `tower_price_max_mult: 80.0` ama `scripts/economy.gd:68` `min(pow(1.5^n), 80)` → 10. kulede 8×1.5⁹ ≈ 305 taş; ancak Karar 84 notunda “cap 5× (40 taş)” yazıyor. Gerçekte 80 kullanılıyor → taş birikimi patlıyor (wave 10’da 443 taş, `docs/research/freemodel_reports_2026-11-30/economy.md#1`). **Düzeltme:** `tower_price_max_mult` 5.0 yap veya growth 1.5 → 1.3 çek.  

2. **Taş havuzu taşması** – Başlangıç 18 taş (`data/rune_mechanics_v1.json:589‑593`), kule maliyeti 8→27→40… wave 10’da 400+ taş birikiyor (yukarıdaki rapor). Harcama yeri yok (armory 12 slot, paketler taşlı). **Düzeltme:** Ya kule maliyeti growth 1.3 + cap 5×, ya da yeni taş havuzu (ör. kule yükseltme / rün sloti açma) eklensin.  

3. **Rün envanteri 24 slot, geç oyunda dolduruluyor** – `data/shop_v1.json:185‑188` `inventory.size: 24`. Graft ağaçları + kombine edilen rünler + alışveriş rünleriyle 30‑35 dalgada doluyor; “envanter dolu” mesajı akışı kesiyor. **Düzeltme:** `unlock_slots('inv', +8)` ile 32’e çıkar (meta progression’da zaten hook var) veya Craft sonucu otomatik “en düşük grade rünü dönüştür” seçeneği eklensin.

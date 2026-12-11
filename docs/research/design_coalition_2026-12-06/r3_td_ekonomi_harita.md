<!-- td_ekonomi_harita · openrouter/openrouter/free -->
**1. Zayıf Noktalar Analizi (4 Kopukluk)**  

| # | Kopuk | Neden (dosya‑doküman referansı) | Çözüm (tartışma, veri‑tabanı, script) |
|---|-------|--------------------------------|----------------------------------------|
| 1 | **Yatırım kopukluğu** – 4 ayrı yol; harita geçişinde rün envanteri ve aşılar siliniyor (`_next_map.gd` `_clear_run` fonksiyonu). | `data/camps_v2.json`’da harita geçişi “rün envanterini ve aşıları sil” işlevi tanımlı. 300‑800 biriken mana kaybı da aynı dosyada “mana/taş/eser taşıyor” kısmı açık. | **Çözüm:** Harita geçişi sırasında **sadece mana ve taş** (veya `clearRun` sadece `rune` ve `upgrade` nesnelerini tut) taşınsın. `rune` envanteri ve `upgrade` (aşılanmış) öğeler **kaydedilsin**; `clearRun` sadece `rune`‑`upgrade` flag’larını sıfırlasın. Böylece “eski tarif” yeniden kurulur, “yeniden satın al” ihtiyacı ortadan kalkar. |
| 2 | **Bilgi‑karar kopukluğu** – hazırlıkta yön görünüyor, aşıların ne kattığı görünmüyor (SILENT donörler). | `playlogs/2026-12-06_01.md`’de “hazırlıkta yalnız yön görünüyor” ve “SILENT donörler oyuncuya görünür olur” ifadesi. `scripts/enemy_camps.gd`’da “enemy_camps.gd roads_v1'de bugün boş plan geçiyor” gösteriyor. | **Çözüm:** Hazırlık ekranı **tek baskın tehdit ikonu + şampiyon sayacı** göstermeli. `enemy_camps.gd` içinde “hazırlıkta dalga yönü göster” ve “küresel yönetmen, n+1 dalganın hangi kampa saldıracağını otomatik belirle” işlevi eklenmeli. Böylece oyuncu “bu dalganın şampiyonu 2 dalga sonra” gibi kesin bir bilgi elde eder ve kararı daha hızlı alır. |
| 3 | **Risk eğrisi kopukluğu** – 9 dalga film, son bir şampiyon uçurumu (4‑10/20 kale), düşmanların yolun %14‑45’si ölüyor. | `docs/research/balance_playtest_2026-12-06.md`’de “düşmanlar yolun %14–45’si ölüyor, kale tarafındaki yarı boş” ve “son şampiyon 4‑10/20 kale” belirtiliyor. `data/rune_mechanics_v1.json` `enemies` listesinde 17 düşman türü var; en sık kullanılan Sentinel sadece 1‑2 kulede kullanılabiliyor. | **Çözüm:** **Risk eğrisini düzelt:** 9 dalga yerine **3‑4 dalga** “film” (küçük bir grup düşman) oluşturulmalı, ardından **tek baskın tehdit** (şampiyon) **erken** (dalga 3‑4) ortaya çıkmalı. `data/camps_v2.json`’da “first_wave_kind” alanı güncellenerek “birinci dalganın 2‑3 düşmanını” sınırlanabilir. Ayrıca **kule canı** her dalganın başlangıçta yenilenir (her harita taze bir başlangıç). Bu, risk eğrisinin “daha az ani” hâline gelmesini sağlar. |
| 4 | **İlerleme kopukluğu** – kayıp hiçbir şey bırakmıyor, uzmanlık KRP şanslı, genel güç +%6. | `docs/research/meta_power_research_2026-12-06.md`’da “kayıp hiçbir şey bırakmıyor (Uzmanlık KRP şansla bağlı, genel güç +%6)” yazılıyor. `data/rune_mechanics_v1.json` KRP değerleri rastgele, oyuncu seviyesine göre sabit bir artış sağlıyor. | **Çözüm:** **Kayıp/ödül mekanizması** revize et: **ölümden sonra kalan can** (kalan can oranı) **başlangıçta** bir kuleye **orantılı hasar** (ör. `ceil(taban × kalan_can_oranı)`) verin. **KRP** (Kazandıran Puan) şansını **güvenli** bir sistemle (ör. “her 5 KRP bir kule canı +2” gibi) değiştirin; böylece oyuncu **gerçekten** ilerlemeye başlar. Ayrıca **başlangıçta garantili güç merdiveni** (Hades benzeri) uygulanmalı: **ilk biyomda 1‑2 kule, sonra sona doğru artan güç** (ör. “biyom 1: 2 kule, toplam 20 hasar; biyom 3: 4 kule, toplam 80 hasar”). |

---

**2. Açık Sorular Cevapları**

| Soru | Açıklama (dosya‑doküman referansı) |
|------|-----------------------------------|
| **1. Sis kalsın mı, yoksa kamp/yol hep görünür olsun mu?** | **Sis kalsın**, ama **keşif %8‑18**’inde **yani “görünür” bölge** kalmalı. `data/camps_v2.json`’da “wisp” (keşif ışığı) mekanizması var; bu, oyuncunun **sınırlı ama deterministik** bilgi kazanmasını sağlar. Tamamen gizlilik (sis yok) oyuncunun “haritayı keşfetme” hissiyle çakışır; çok az sis, **sadece 2‑3 keşif noktası** (örnek: harita 2’nin ortasına iki wisp) yeterli. Böylece “her yolu hep görünür” değil, “keşifli bölgelere odaklanılır”. |
| **2. Harita: sabit birleşen havza mı, yoksa 4 kapı + paralı barikat (bir kapıyı bir dalga kapat) mı?** | **İki giriş → ortak orta kesit → iki son yaklaşım** (2‑2‑2) **en uygun**. `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`’de “4 yol yapısı değişecek” ifadesi, 4 ayrı yol yerine **ortak ortak kesit** (kale dibinde) ve **paralel yaklaşımlar** (kısa/uzun) önerir. Bu yapı, **yolun %14‑45’i** (düşmanların bir kısmını) engeller, **kaleye yakın tek killbox** oluşturur ve **rün taşınması** (4 yol) engellenir. |
| **3. Tarif taşınırken bütün gövdeler mi dönsün, yoksa yalnız 2 seçili gövde mi?** | **Tüm gövdeler** dönsün, ancak **her bir gövde için ayrı rüne/ash** (upgrade) **kaydedilsin**. `scripts/_next_map.gd`’da “rüne ve aşıları sil” işlevi yalnızca **seçili gövde** (2 tanesi) için çalışıyorsa, **tüm 14 saldırı gövdesi** ve **14 destek gövdesi** için aynı mantık uygulanmalı. Böylece **her bir kule**, **kendi yükselme yolu** (G1‑G5) ile **aşılanmış rünler** (ör. `electric3{chain:[poison3:poison_tick]}`) **kaydedilir**; harita geçişinde sadece **mana/taş/eser** (örnek: `rune` nesneleri) taşınır, **gövde‑aşılama ilişkisi** korunur. |

---

**3. 30 Dakika İlk Oyuncu Anlatımı (Adım‑Adım)**  

1. **0‑0:00 – Giriş Ekranı**  
   *Görünür:* **Ana menü** → “Oyuna Başla”. **Karakter** (oyuncu avatar) ekranda ortada, **45° kamera** sabit. **Hazırlık penceresi** (sol tarafta) **“Hazırlık – SİGARA”** butonu; **sağ tarafta** **“Dalga Yönü”** göstericisi (yön okunuşu) ve **“Şampiyon Sayacı: 0”** (ilk şampiyon henüz yok). **Sis** (wisp) **%8**’i açık, **2 wisp** haritanın ortasına (kale dibinde) görünür. **Ses:** hafif bir atmosfer, kâbus rüzgarı.  

2. **0‑5:00 – Hazırlık (Biyom 1)**  
   *Görünür:* **Biyom 1** haritası **“Orman‑Köprü”** (45° açı, iki ana yol, iki kesişme). **Kale** (başlangıç) **20 HP**, **ilk 2 kule** (Hunter, Sentinel) **ücretsiz** (başlangıçta 2 kule alınır, fiyat 120 mana / 24 taş). **Mana** ve **taş** tutarları ekranda gösterilir. **Hazırlıkta** **“Hazırlık – SİGARA”** butonuna basıldığında **“Hazırlık tamamlandı”** mesajı ve **“Dalga Başlat”** butonu aktif hale gelir. **Yön** (yukarı‑aşağı) ve **“Tek Baskın Tehdit”** ikonu (örnek: **kalkanlı** / **hızlı**) **ekranda** gösterilir. **Oyuncu** **“Hazırlık – SİGARA”** → **“Hazırlık tamamlandı”** → **“Dalga Başlat”** (1× hızı).  

3. **5‑10:00 – İlk Dalga (Model A’nın “SILENT” hâli)**  
   *Görünür:* **1‑2 normal düşman** (ateş, buz) **kaleye doğru yürür**, **kaleyi 2‑3 vuruşla** yıkmaya başlar. **Oyuncu** **“Hemen vuruş”** (1× hız) ile **kuleyi destekleyerek** hasarı artırabilir, ancak **müdahale yok** (taktik duraklatma yok). **Kamp** (3 saldırı) **önceden** **“Avcı”** (2 vuruş) olarak ayarlandığında **düşmanlar** **yolun %14‑45’si** (kale tarafı) **ölünür**, **kale** **%20‑50** canını kaybeder. **Oyuncu** **“Kuleyi yükselt”** (2 kule → 3 kule) **gerekir** (her alımda ×1,18). **Hasar** **1‑3** arasında **rastgele** (Sentinel tek kule). **Kayıp** yok, **ödül** (taş + mana) **kaybolur** (harita geçişi).  

4. **10‑15:00 – Hazırlık Değişikliği (Adım 0‑a)**  
   *Görünür:* **Harita geçişi** sırasında **“Rüne Envanteri”** (rüne‑aşılanmış öğeler) **kaydedilir**, **“Aşıları Sil”** işlevi **silinir**; **sadece mana ve taş** taşınır. **Oyuncu** **“Esper”** (eski tarif) **kullanamaz**, **“Yeniden Satın Al”** yerine **“Eski Tarifi Kur”** butonu görünür. **Kulelerin** **aşılanmış rünleri** (örnek: `electric3{chain:[poison3:poison_tick]}`) **kaydedilir**, **kule seviyesine** göre **otomatik olarak** **yeni rüne** eklenir. **Oyuncu** **“Kuleyi yükselt”** (3 kule → 4 kule) **gerekir**, **hasar** artar, **kayıp** azalır.  

5. **15‑20:00 – İkinci Dalga (Risk Eğrisi Düzeltmesi)**  
   *Görünür:* **2‑3 düşman** (hızlı, ağır) **kaleye yaklaşır**, **kale canı** **%30** düşer. **Şampiyon** **“Gölge Kaptanı”** (dalga 3) **4‑6/20** hasar verir, **oyuncu** **“Kuleyi yükselt”** (4 kule) **gerekir**. **Şampiyon kaçışı kalan can** **%20‑50** oranında **hesaplanır**, **başlangıç tabanı 3** (4‑10 yerine) → **ceil(3 × kalan_can_oranı) = 2** ekstra hasar verir. **Kamp ödülü** **sadece öldürmede** (taş + mana) **verilir**, **kayıp** **hiç** bırakılmaz.  

6. **20‑25:00 – Üçüncü Dalga (İlerleme Kopukluğu Çözümü)**  
   *Görünür:* **Kayıp** **hiçbir şey** bırakmaz; **kaynak** (taş, mana) **her harita** **yenilenir** (kale canı her harita taze). **Uzmanlık KRP** şanslı **+6%** yerine **“Güvenli KRP”**: **her 5 KRP** **kule canı +2** (güvenli, deterministic). **İlerleme** **“En uzak: Harita 2 · Dalga 7”** gibi **gösterilir**, **rekor** **oyuncuya** görünür.  

7. **25‑30:00 – Sonuç & Bir sonraki Adım**  
   *Görünür:* **Biyom 1** **15 dalga** içinde **tamamen tamamlanır** (kayıp yok, tüm kuleler 4‑6 seviyeye çıkar). **Oyuncu** **“Hazırlık – SİGARA”** butonuna basarak **bir sonraki biyom** için **hazırlık** (yeni kule, yeni rüne) **kurar**. **Sis** hâlâ **%8** açık, **2 wisp** **keşif** sağlar, **oyuncu** **“Yeni kule ekle”** (destek gövdesi) **gösterilir**. **Ses:** **dalga bitiş sesi**, **başarılı** **“Biyom 1 tamamlandı”** bildirimi.  

**Nerede sıkılır?**  
- **5‑10 saniye** içinde **“Hazırlık tamamlandı”** → **“Dalga Başlat”** butonunun aktif olmaması (hazırlık süresi yoksa) sıkılır; **butonun** **renk değiştirmesini** (kırmızı → yeşil) **görsel** olarak sağlanmalı.  
- **15‑20 saniye** içinde **“Rüne Envanteri”**/**“Aşı Sil”** **seçeneklerinin** **gizliliği** (gizli menü) **oyuncunun** **karar verme süresini** uzatır; **açık butonlar** (örnek: “Eski Tarifi Kur”, “Yeniden Satın Al”) **sağlanmalı**.  
- **20‑25 saniye** içinde **“Şampiyon Sayacı”** **gizli** (ekranda görünmez) ise **oyuncu** **“Kaçış”** mekanizmasını **anlamaz**; **sayacı** **her dalganın üst kısmına** **gösterilsin**.  

---

### Özet

- **Kopuklukların** ortak kökü: **veri/script seviyesinde eksik taşınma** ve **bilgi‑karar eksikliği**.  
- **Çözümler**: (a) **rüne ve aşıların** sadece **mana/taş** taşınmasını, (b) **hazırlıkta yön‑şampiyon** bilgisinin **gösterilmesini**, (c) **risk eğrisi** (9‑dalga film yerine 3‑4‑dalga) ve **başlangıç tabanı** revizyonu, (d) **kayıp/ödül** mekanizmasının **orantılı can** ve **güvenli KRP** ile **düzeltmesi**.  
- **Harita**: **2‑2‑2** (iki giriş‑ortak‑iki çıkış) yapısı, **sis** %8‑18’da **yolun belirli keşif noktalarına** sınırlı.  
- **İlk 30 dakika**: **hazırlık → 1× dalga → düşman vuruş → kule yükseltme → harita geçişi (rüne/kaynak taşınması) → ikinci dalga** süreci; **sıkıntı noktaları** **hazırlık butonu**, **rüne/kaynak yönetimi**, **şampiyon sayacı** ve **sis keşif**dir.  

Bu adımları ve çözüm önerileri, oyuncunun **“kaçıracak”** ya da **“sıkılan”** hissi yaratmadan, **tutarlı, strateji‑yönlü ve eğlenceli** bir tower‑defense deneyimi sunacaktır.

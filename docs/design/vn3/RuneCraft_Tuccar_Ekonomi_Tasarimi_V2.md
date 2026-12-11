# RuneCraft — Tüccarlar, Seçmeli Paketler ve Ortak Nadirlik Sistemi V2
> **SUPERSEDED IN PART:** (1) Kumarbaz boş riski ödeme öncesi **gösterilmez** — gizli oran kullanıcı tercihiyle kalıcı kuraldır (`DECISIONS.md`, gizli oran bölümü). (2) v3 sandık/kumar ağaç tavanının üstünde G5 açabilir (`DECISIONS.md`, 9 Ara sandık bölümü). (3) Hesap/KRP + önkoşul (F2/F3) ve koşu sonu paneli (F5) uygulandı. Aşağıdaki görünür-risk / "G5 çıkmaz" satırları tarih olarak kalır.
**Durum:** tasarım spesifikasyonu; fiyat/olasılık test edilmemiş başlangıç değerleridir. 2026-11-18.  
**V1'in yerini alır.** V1'deki sabit “3 G1 al” paketleri ve Kumarbazın yalnız iki tip tek-ödüllü paketi geçersizdir.

## 0. Kesinleşen ürün kararları
1. **Dört tüccar:** **Rün Taciri**, **Kule Mimarı**, **Eser Sahafı**, **Kumarbaz**; ayrı Simyacı yok.
2. **Mana Taşı:** bütün tüccarlarda tek ticaret para birimi. **Mana şişesi:** rün geliştirme/aşı, büyü/craft; alışverişe karıştırılmayacak. Yapı/keşif tüketimleri mevcut sistemle ayrıca incelenir.
3. Rün, kule, eser tüccarlarının her biri **tekli ürün + 2/3/4/5 seçenekli paketler** satar. Paket açılınca **1 veya 2 ürün seçilip tutulur**, diğerleri kaybolur. 2 adaydan 1 seçmek en ucuz **paket** formatıdır; doğrudan tekli ürün ayrı fiyatlanır.
4. **Paket formatı hangi tüccar seviyesinde geldiğine bağlıdır**; 5 adaydan 2 seçme (`5→2`) yalnız en yüksek seviyelerde, çok nadir ve pahalıdır. 2 adaydan 2 seçme de geçerli bir ara pakettir.
5. Her tüccarda **seviye L1–L5** ve ayrı **arka plan nadirliği (`merchant_rarity`: Common–Legendary)** vardır. Aynı tüccar türünün bulduğun farklı örnekleri farklı seviye/nadirlikte olabilir. Bu özellikler mağazada görünür; kaleye katılınca tutarlı biçimde kaydedilir.
6. **Kule gövdelerinin doğuştan sabit `base_rarity` değeri vardır (Common, Uncommon, Rare, Epic, Legendary).** Rünlerin var olan G1–G5 dereceleri korunur. Kulelerde gövde rarity ve gövde G ayrı, bağımsız kavramlardır; Grade başka, rarity başka.
7. **Aynı kalite olasılığı fonksiyonu** rün Grade'i, kule gövde rarity'si ve kule Grade'i için yeniden kullanılır. Paket kalitesi ve satıcı arka plan rarity'si hepsinde aynı mantıkla olasılığı eğecek; rune ve kule ayrı, rastgele, gizli drop algoritmaları kullanmaz.
8. **Kumarbaz yalnız kumar teklifleri satar:** normal tekli rün/gövde/eser yok. Hem **tek seçeneklik bahis** hem de **tamamı boş çıkabilen riskli 2–5 adaylı paketler** vardır. Paket boş olursa hiçbir seçim gösterilmez, para iade edilmez.
9. İlk erişilebilir rünler **Ateş/Su/Elektrik/Buz**; diğer rünler, derin graft ve eserler gelecekteki Lütuf Ağacı açılma bayraklarına bağlı. Başlangıçta **en fazla tek aşı katmanı**, kutsal eserler tamamen kilitli. Hiçbir tüccar kilitli öğe üretmez.
10. Fiyatlar ve oranlar bu dokümanda **ilk balans denemesi** olarak verilmiştir, mevcut taş geliri ve VN2 sonuçlarıyla kalibre edilecektir.

## 1. Dört tüccarın işlevi ve satışı
| Satıcı | Doğrudan tekli satış | 2/3/4/5 seçmeli paket havuzu | Ayrıştırıcı rol |
|---|---|---|---|
| **Rün Taciri** | Açık rün ailelerinden belli **G** seviyeli tek rün; ürünün G'si ve fiyatı görünür | Rünlerden 1 veya 2 seç | Graft için hedefli rün bulmak |
| **Kule Mimarı** | Açık özel kule `body_id` (sabit Common–Legendary) ve G1–G5 derecesi; rarity ve G görünür | Gövdelerden 1 veya 2 seç | Kule sinerjisi, aynı gövdeyi G birleştirmek |
| **Eser Sahafı** | Açık kutsal eserler | Eserlerden 1 veya 2 seç | Build'i bütünüyle değiştiren eser seçimi; başta kilitli |
| **Kumarbaz** | **Tek Zar** kumarı yalnız (garantili tekli item satışı yok) | Riskli Rün Paketi, Riskli Gövde Paketi; açılışta **tamamen boş** çıkabilir | Nadir jackpot ama negatif/denetimli beklenen getiri |

Eser Sahafının normal teklifleri kutsal eser açılana dek hiç üretilmez; tüccar çekilişinden de geçici çıkarılır. Kumarbazın “Yabani Aşı” isimli olası bir gelecekteki teklifinin fikri saklanır, **V2'de uygulanmaz**, çünkü derinlik kilidini bypass edemez.

## 2. Paket biçimleri ve seviye dağıtımı
**Gösterim:** `N→K` = pakette N aday gösterilir ve K tanesi seçilip alınır. Örneğin `5→2` beş aday arasından yalnız iki ürün verir; 5 ürünün tümü alınmaz. Aynı satışta bir adaya iki kez tıklanamaz. Aday seçimi satın alma sonrası yapılır ve işlemin tamamı tek kayıtta atomiktir.

| Paket | Alınan ürün | Fiyat çarpanı¹ | Asgari tüccar seviyesi | Açıklama |
|---|---:|---:|---:|---|
| **2→1** | 1 | **1.10×** | L1 | En ucuz paket, sınırlı seçim |
| 2→2 | 2 | 1.85× | L2 | İki ürün, yalnız iki aday |
| 3→1 | 1 | 1.35× | L2 | Daha iyi seçme şansı |
| 3→2 | 2 | 2.25× | L3 | Çifte ödül, üç aday |
| 4→1 | 1 | 1.60× | L3 | Güçlü tek ürün avı |
| 4→2 | 2 | 2.75× | L4 | İki kaliteli ürün arama |
| 5→1 | 1 | 1.90× | L4 | Geniş aday havuzu |
| **5→2** | **2** | **3.40×** | **L5** | **Özel nadir teklif**, çok değerli ama pahalı |

¹ `Paket fiyat çarpanı`, seçilen ürünlerin **ortalama baz birim fiyatına** uygulanır; ürünlerin garanti nadirliği anlamına gelmez. Ayrıca paket kalite/fiyat sınıfı çarpanı vardır. Tekli ürünlerde paket çarpanı kullanılmaz.

### Her seviyenin paket teklif frekansları (örnek yüzdeler)
| Tüccar | 2→1 | 2→2 | 3→1 | 3→2 | 4→1 | 4→2 | 5→1 | 5→2 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **L1** | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| **L2** | 60 | 15 | 25 | 0 | 0 | 0 | 0 | 0 |
| **L3** | 30 | 15 | 25 | 15 | 15 | 0 | 0 | 0 |
| **L4** | 20 | 10 | 20 | 18 | 12 | 12 | 8 | 0 |
| **L5** | 12 | 8 | 16 | 20 | 12 | 15 | 15 | **2** |

Her satırın toplamı **100**. Tüccar tipi için ortak format matematiği kullanılabilir; normal tüccarlar ve Kumarbaz kendi teklif tipleriyle çalışır. L5'te `5→2` toplam paket tekliflerinin yalnız %2'sidir (opsiyonel satın alma teklifinin üretilme şansı; tüm ziyaretler için global %2 değildir). L5 tüccarın Common arka planlı olması `5→2` formatını mümkün kılabilir ama içindeki nadir öğelerin şansını otomatik yükseltmez.

### Merchant seviyesinden bağımsız paket kalite/rarity etiketi
Paketin kendi `pack_rarity` etiketi de **Common / Uncommon / Rare / Epic / Legendary** olur. Bu, **paketin kalite bütçesini/çekiliş ağırlıklarını** ifade eder; "Legendary paket içinden kesin Legendary gövde çıkacak" anlamına gelmez. UI'da `Paket kalitesi` olarak yazılır ve G/rarity aralıkları veya yüzdeleri gösterilir. Kalite etiketinin kendi fiyat etkisi vardır; iki tane bağımsız zorunlu "legendary" katı oluşmaz.

| Paket kalitesi | Fiyat kalite çarpanı | Ortak örnek ağırlık çarpanı (`q`) |
|---|---:|---:|
| Common | 1.00× | 1.00 |
| Uncommon | 1.30× | 1.12 |
| Rare | 1.75× | 1.27 |
| Epic | 2.40× | 1.45 |
| Legendary | 3.30× | 1.65 |

`pack_rarity` seçimi ayrıca satıcı seviye/arka plan rarity'siyle aynı `roll_quality` mekanizmasından yapılır. **Paket formatının fiyatı** (`N→K`) ile **paketin kalite fiyatı** farklı çarpanlardır.

## 3. Ortak nadirlik hesabı — tek formül, üç kullanımı
`roll_quality(kind, merchant_level, merchant_rarity, pack_quality, biome, unlocks)` işlevi kullanılır. 5 kategori rank = 0..4.

1. **Rün için:** `kind=grade`, rank Common/Uncommon/Rare/Epic/Legendary → **G1/G2/G3/G4/G5** olarak yorumlanır. Bu, rüne ikinci bir kalıcı rarity statı eklemez.
2. **Kule için:** `kind=tower_base_rarity`, rank → **gövdenin sabit Common/Uncommon/Rare/Epic/Legendary** sınıfı. Bu kategoriyle eşleşen, kilidi açık gövde türü seçilir. Sonra aynı fonksiyon `kind=grade` ile **kule G'sini** roll eder. Yani G1 Legendary kule mümkündür; G5 Common kule de mümkündür.
3. **Paket kalitesi için:** `kind=pack_rarity` ile aynı formül, ancak kendisine kalite çarpanı tekrar uygulanmaz; RNG recursion yoktur. Satıcı seviyesi ve arka plan rarity'si etkiler.

### İlk ağırlık tabloları (tüccar bonussuz, bütçe Common, late-game gate açık varsayımı)
| Roll edilen | Common / G1 | Uncommon / G2 | Rare / G3 | Epic / G4 | Legendary / G5 | Toplam |
|---|---:|---:|---:|---:|---:|---:|
| **G (rün ve kule için aynı)** | **89.00%** | 9.50% | 1.30% | 0.19% | **0.01%** | 100% |
| **Kule `base_rarity`** | 55.00% | 28.00% | 12.00% | 4.50% | 0.50% | 100% |
| **Paket `pack_rarity`** | 60.00% | 26.00% | 10.00% | 3.50% | 0.50% | 100% |

**Aynı formül kullanılıyor, fakat Grade ile gövdenin sabit nadirlik havuzunun temel oranları ayrı**: aksi durumda G5 gereğinden sık gelir veya Legendary kule hiçbir zaman görünmez. Rün ile kule **Grade çekilişi birebir aynı** baseline'dan ve tüccar/kalite parametrelerinden geçer; gizli ayrı roll yoktur.

Ağırlık formülü:

```text
w[r] = base_weights[kind][r]
       * background_bias[merchant_rarity][r]
       * (1 + 0.08 * (merchant_level - 1) * r)
       * (quality_q ** r)
       * eligibility[r](biome, unlocks, offer_type)
P[r] = w[r] / sum(w)                    # eligible sonuçlarda normalize edilir
```

Arka plan rarity'si satıcıya bağlı sabit bir özellik; satıcının türü değildir:

| Satıcının arka plan rarity'si | Common | Uncommon | Rare | Epic | Legendary |
|---|---:|---:|---:|---:|---:|
| Common | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| Uncommon | 1.00 | 1.10 | 1.30 | 1.60 | 2.00 |
| Rare | 1.00 | 1.20 | 1.70 | 2.40 | 4.00 |
| Epic | 1.00 | 1.40 | 2.20 | 4.00 | 9.00 |
| Legendary | 1.00 | 1.60 | 3.00 | 7.00 | 20.00 |

**G5 özel sınırlama:** kilitsiz geç oyunda bile normal tekli satış veya normal seçmeli pakette G5 *teklif başına* en fazla **%0,5**; kumarbaz için V2'de G5 devre dışı. G5, L5 ve en az 3. biome / ilgili unlock olmadan **sıfır**. `0.5%` tavana yaklaşıldığında fazla olasılık G1–G4'e oranlı dağıtılır. Bu, "çok nadir G5" kararını korur. `base_rarity=Legendary` ise ayrı bir kısıttır: gövdenin kilitli olması dağılımdan çıkarır; açıksa yukarıdaki tablo işler. Tüm rarity/grade bantları fiyatı, satıcı arka planı ve leveliyle değişir, fakat gate atlanmaz.

**Önemli güvenlik:** Filtrelemeden sonra eligible küme boşsa aynı ürüne zorla rarity yükseltme veya kilitli öğe üretme **yok**: açık hata/teklif üretmeme veya izin verilen en düşük grade ile yeniden seçim. "Kilidi açık tek kule = Legendary kule her pakette çıkar" hatası önlenmeli: önce eligible sınıfların ağırlıkları normalize edilir fakat sınıfın tür havuzu azsa ek envanter/offer limitleri devreye girer; oyun içinde hangi sınıfların açık olduğu görünür. Aynı pakette tekrar aynı item çıkması açık bir kurala bağlanacak (öneri: **paket içi aynı `item_id + grade` tekrarı yok**, farklı grade'ler olabilir; 4 açık rün ile 5 adaydan oluşan pakette 5. aday gerekiyorsa farklı grade kullanılır veya o format gösterilmez).

## 4. G / rarity / paket maliyeti
**Tüm sayılar Mana Taşıdır; ekonomi ölçümüne göre değiştirilecek başlangıç fiyatlarıdır.** Tüccarın seviyesi/kökeni şansı yükselttiğinde fiyat da yükselmeli. Yalnızca nadirlik görsel boyama olarak kalmamalı.

### Doğrudan tekli ürünler (oyuncu ne aldığını görür)
| Ürün | Common / G1 çıplak baz fiyat | Nadirlik etkisi | Grade etkisi |
|---|---:|---|---|
| Rün | **60** | Ründe ayrı gövde rarity'si yok | Grade multiplier |
| Kule gövdesi | **100** | Sabit `base_rarity` multiplier | Grade multiplier |
| Kutsal eser | **240** | Mevcut eser rarity'si varsa, ayrı stat yaratmadan fiyat seviyesinde değerlendirilecek | Eser G'si varsayılmıyor |

| `base_rarity` (kule) | Common | Uncommon | Rare | Epic | Legendary |
|---|---:|---:|---:|---:|---:|
| Kule fiyat çarpanı | 1.00 | 1.25 | 1.65 | 2.40 | 3.75 |

| Grade | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| Fiyat çarpanı | 1.00 | 1.85 | 3.40 | 6.40 | 12.00 |

**Tekli satış:** `price_single = ceil(basePrice × rarityMultiplier × gradeMultiplier × smallMerchantMarkup)`. `smallMerchantMarkup` 1.00–1.15 arasında tasarım parametresi; aynı satıcıda keyfi/sürpriz artış yok. Örnek: G1 Common Nöbetçi = 100, G1 Legendary Cellat = 375, G3 Rare Sekme = `100×1.65×3.40 = 561` taş. Bu değerler mevcut gelir bilinmeden final değildir.

### Normal paket fiyatı (ürün görünmeden fiyat ve kalite etiketi gösterilir)
`price_pack = ceil(basicUnitPrice × packFormatMultiplier[N→K] × packQualityPriceMultiplier × merchantMarkup × assortmentModifier)`.
- `basicUnitPrice`: rün 60, kule 100, eser 240; kule paketleri tür rarity karması sebebiyle `assortmentModifier` ilk etapta **1.20×**, diğerleri **1.00×**. Kalite bütçesi bu pakette daha yüksek rarity/G odds üretir.
- Örnek (Common L1 kalite, markup 1.0): **Rün 2→1 = 66 taş**, **Kule 2→1 = 132 taş**, **Eser 2→1 = 264 taş**. Üçü de aynı aile içindeki diğer paket formatlarından ucuz.
- Örnek (Epic kalite, markup 1.0): Rün `5→2`: `60×3.40×2.40 = 489.6` → **490 taş**; kule `5→2`: `100×3.40×2.40×1.20 = 979.2` → **980 taş**. `5→2` zaten yalnız L5'te %2 teklif. Ödülün seçimi ve potansiyel yüksek G/rarity, fiyatta ödenir.
- **Eşya çıkınca sonradan sürpriz fiyat eklenmez.** Belirlenen paket fiyatı önceden sabittir; oyuncu hangi ürünü seçerse seçsin ayrıca ücret ödemez. Başarılı seçimden sonra **tam 1/2 ürün** envantere verilir, seçilmeyenler gider.
- İlk testte paketlerin nominal beklenen değeri, doğrudan seçilebilir ürünlerle kıyaslanır; 5→2'nin zorunlu tercih olmaması için **%60–100 civarı kullanılabilir değer / fiyat** hedefi yalnız başlangıç hipotezidir. Olasılıklar ve stok fiyatları VN2 sonrası kalibre edilir.

## 5. Tüccar stok sistemi ve kale katılımı
| Merchant seviyesi | Tekli görünür ürün | Paket teklifi slotu | Yüksek paket sınırı |
|---|---:|---:|---|
| L1 | 1 | 1 | 2→1 |
| L2 | 2 | 1 | 3→1 |
| L3 | 2 | 2 | 4→1 |
| L4 | 3 | 2 | 5→1 |
| L5 | 3 | 3 | 5→2 (%2 format) |

- Bunlar ziyaret başına stoktur; stok satın alındığında tükenir. Bedelsiz sınırsız refresh yok. Her kamp sonunda/ziyaret tetikleyicisinde stok yenileme varsa kayıtla deterministik olmalı.
- Haritada tüccar bulununca **Ziyaret Et** veya **Kaleye Katıl** seçilebilir. Ön tasarım: en fazla **2 aktif tüccar**; katılım bedeli 150 taş (fiyat simülasyonla değişebilir). Yeni gelen eskisini değiştirebilir; katılmış satıcıda arka plan nadirliği ve level kaybolmaz.
- Aynı tür tüccarın iki kopyası ücretsiz iki stok havuzu oluşturmasın; tekil tür/tek stok ilkesi önerilir.
- Tüccar seviye yükseltmesinin kaynağı henüz oyunda tasarlanmamıştır: şimdilik **harita/kamp progressiyle daha iyi satıcı bulma** ve (varsa) katılımcı ilerlemesi parametre olarak tutulur. Bedava L5 yetiştirme sistemi uydurulmaz.
- Arka plan nadirliği görüldükten sonra paket içeriği garanti verilmez; her şeyde yüzdeler/gate görünür. Tüccarın gerçek rarity'si ve paket kalitesi ayrı etiketlenir.

## 6. Kumarbaz — tek seçeneklik kumar VE tamamen boş olabilen paket
Kumarbazdan normal ürün alınamaz; **yalnız bahis/pack** alınır. Kumarda da aynı `roll_quality` kullanılır, fakat **ayrı riske bağlı `no_reward` olayı** kalite roll'undan önce gelir. `no_reward` tek başına %100 paketin boş olmasını sağlayabilir; adaylardan seçim yapma aşamasına geçilmez. Kumarbazın hiçbir tekli teklifi "G1 garanti" olarak sunulmaz.

| Kumar teklifi | Ücret örneği (taş) | Tamamen boş çıkma | Boş çıkmazsa sonuç |
|---|---:|---:|---|
| **Tek Zar: Rün** | 45 | **%45** | 1 rastgele kilidi açık rün, tek seçenek, otomatik kazanılır |
| **Tek Zar: Kule** | 75 | **%45** | 1 rastgele kilidi açık gövde, tek seçenek, otomatik kazanılır |
| **Çarpık Rün Paketi 2→1** | 57 | **%30** | 2 rün adayı, 1'ini alırsın |
| **Kırık Gövde Paketi 2→1** | 113 | **%30** | 2 kule adayı, 1'ini alırsın |
| **Çarpık Rün Paketi 3→1 / 3→2** | Formül | **%34** | 3 adaydan 1 veya 2 |
| **Çarpık / Kırık Paket 4→1 / 4→2** | Formül | **%38** | 4 adaydan 1 veya 2 |
| **Çarpık / Kırık Paket 5→1 / 5→2** | Formül | **%42** | 5 adaydan 1 veya 2; 5→2 hâlâ L5 ve %2 tekliftir |

- Kuma(r) paketleri de merchant level ve arka plan rarity'sinden etkilenir; **kayıp şansı kalite fiyatıyla gizlice sıfırlanmaz.** Bu, talep edilen “paket direkt boş çıkabilir” davranışıdır.
- `Tek Zar` **bir seçeneklik kumardır**, seçilecek ikinci alternatif yoktur; sonuç ya boş ya da tek ürün. Oyuncu ödemeden önce boş çıkma oranını görür.
- Kumarbaz paketlerinin fiyatı normal formülün **0.85× riski indirimi** ile hesaplanabilir; gerçek EV açık simülasyonla kontrol edilmelidir. Örneğin 2→1 Common rün `ceil(60×1.10×0.85) = 57` taş, kule `ceil(100×1.10×1.20×0.85) = 113` taş olur; **uygulamada fiyat yalnız tek `price_pack_gambler()` fonksiyonundan hesaplanmalı**. Bu tablodaki sayılar aynı formüle göre hesaplanmış ilk referanslardır.
- İstenen G5 çok nadirliği için **Kumarbazda G5 çıkmaz** (en yüksek G4 ve yalnız ilgili biome/seviye/flag açılırsa). Legendary body türü ise kilidi açık ve yeterli kalite varsa nadiren çıkabilir. Kulelerin Legendary `base_rarity` ile G4 derecesini birbirine karıştırma.
- Kumarbazın riskini artıran `blank` olayına ek ikinci gizli kayıp RNG'si, ücretsiz yeniden roll veya gerçek para/bahis bulunmaz.
- Öneri: en az 1.000, tercihen 100.000 örneklik Monte Carlo ile boş sonuç, satın alma değeri, G3–G4 jackpot, slot başına kaynak getirisi ve avantaj/zarar ölçülür. Özellikle 5→2'nin tüm paketi boş geldiğinde oyuncuya risk açıkça anlatılmalı.

## 7. Ödül havuzu, unlock ve crafting sınırları
- **Rune unlock:** başlangıçta yalnız Ateş, Su, Elektrik, Buz. Farklı aileler ileride Lütuf Ağacı ile. `available_loot_pool` bütün kaynaklar için ortak.
- **Craft unlock:** yalnız 1 aşı katmanı; G5 rün/gövde bu limiti aşmaz. Daha fazla graft derinliği tree açılımı bekler.
- **Artifact unlock:** başlangıçta kapalı; Eser Sahafı ve eser paketleri etkin olmaz. Açılmadan `artifact` roll'u yok.
- **Kule body rarity unlock:** ilk açılmış kule havuzu game design'da ayrıca kesinleştirilecek; başlangıç için Avcı/Sekme/Prizma/Nöbetçi yalnız öneri. Legendary body id kilitliyse paket rarity=Legendary olsa dahi sonuç item üretmez.
- **Mekanik kısıt:** rün aşıları, kuleyle tetikleme, aura/echo/chain recursion ve kaynak attribution kuralları VN2-A baseline'ından bağımsız doğrulanır.
- **Yapı risk havuzları, dalga düşman kalibrasyonu, koşu sonu özet, Lütuf Ağacı UI** sonraki iş paketleridir; bu belge bunları hemen uygulama işine dönüştürmez.

## 8. UI ve görünürlük kararları
- Normal tüccar tekli teklif: resim, ürün adı, sabit kule rarity'si (varsa), G değeri, Mana Taşı fiyatı. Normal paket: **N aday / K seçim**, paket kalite etiketi, satıcı L ve arka plan rarity'si, fiyat, mevcut unlock aralığı; ödeme sonrası N farklı aday gösterilir ve K tanesi seçilip verilir. Adaylar satın almadan **önce** kesin gösterilmez, yoksa ücretsiz reroll ve seçilmemiş rarity araması olur.
- Kumarbaz: bunlara ek **bütün paketin boş çıkabileceği riskin net yüzdesi** görünür; boş pakette seçim ekranı açılmaz. Tek Zar'da tek sonuç ya kazanılır ya kaybedilir.
- Boş/uygunsuz havuz: "bu paket satılamaz" görünür, Mana Taşı alınmaz. Aday sayısı mevcut unique havuzla sağlanamıyorsa paket formatı stok üretimine dahil edilmez.
- **HUD hasar:** hiçbir şey inspect edilmiyorsa sol altta isteğe bağlı dalga/koşu toplamı hasarı, ilk 3 kule (genişletince 6). Dalga başı sadece wave hasarı sıfırlanır.
- **Inspect:** bir kule seçilirse sol altta kule inspect'i hasar listesinin yerini alır. **Ekstra Detaylar** ekran ortasında tam panel; gövde rarity, G, saldırı hızı, baz hasar, ana/destek rün, graft, gerçek damage/DoT/echo katkıları gösterilir. Zorunlu wave sonu pop-up yok.
- Low-poly sade görsellik; rarity rozetleri aydınlatmayı/efektleri boğmaz, gövde silüetlerini birbirine benzetmez.

## 9. Uygulama kabul testleri
1. Paket seviye tablosundaki her satır %100; **L5 `5→2` yalnız %2**, `2→1` her seviyede mevcut; tekli satış + paket aynı satıcıda, Kumarbaz yalnız riskli bahis.
2. Paket UI ödenen N→K kadar ürün **tam olarak** verir; `2→2` ve `5→2` de aynı mantık; boş kumarbaz paketinde 0 ürün ve 0 iade.
3. `roll_quality` Grade için rün ve kulede aynı dağılımı kullanır; tüccar bg rarity, fiyat/kalite, level beklenen yönde dağılımı kaydırır; **G5 en fazla %0.5 ve yalnız L5 3. biome**.
4. Kule sabit rarity'si ve kule G birbirinden ayrı kalır; Common G5 ve Legendary G1 testlenir. Açılmamış body/rün/eser hiçbir kaynakla üretilmez.
5. Satıcı katılımı, `merchant_rarity`, merchant level, paket stokları save/load sonrası değişmez; fiyat ile görünen offer tier tutarlı kalır.
6. G/yükseltilmiş kule baz hasar, APS, yetenek sayısı her türde **ayrı** değer kullanır; eski evrensel büyüme tablosu ve eski pasifler çalışmaya devam etmez; save migrasyonu veri kaybetmez.
7. Gerçek mana/taş gelirleriyle pack satın alma oranı, rare offer etkisi, G5 nadirliği, körlemesine tek kule spam vs. karma stratejilerin kazanma oranları test edilir. 1000+ seed ve ileri aşamada kullanıcı davranışı ölçülür.
8. Kumarbazın fiyatları, olasılıkları ve normal seçmeli paketlerin nominal EV/taş oranı Monte Carlo raporuyla hesaplanmadan canlı ekonomik kesinlik iddiası yapılmaz.

## 10. Not: Sonraki adım
Bu V2 dosyası ve `RuneCraft_Kule_Govdeleri_Kodeksi_V2.md` **uygulama talimatı değil**. Kullanıcı "prompt yaz" dediğinde kod incelemesi, migration, simülasyon sırası, tüccar upgrade, odds/UI, kule tanımları ve regresyon testleri tek iş planına çevrilecek.

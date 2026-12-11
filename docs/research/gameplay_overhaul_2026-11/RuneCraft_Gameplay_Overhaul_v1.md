> SUPERSEDED 2026-12-11: history only. Binding: docs/DECISIONS.md + docs/gameplay_v2/.

# RuneCraft — Gameplay Overhaul v1

**Alt başlık:** Tanrı Himayeleri, Kutsal Eserler, Seraph yapıları, keşif, alanlar ve durum yığınları  
**Tarih:** 4 Kasım 2026  
**Belge türü:** Oynanış tasarım dokümanı — **ajan promptu veya uygulanmış kod raporu değildir.**  
**Durum:** Kullanıcının belirlediği kurallar temel alınmıştır; denge rakamları ve ayrıca işaretlenen varsayımlar oynanış testleriyle kesinleşecektir.  
**Bağımlılık:** Devam eden AP savaş dengesi tamamlanıp birleştirildikten sonra bu belgedeki kapsamlı yığın/alan değişiklikleri entegre edilmelidir.

---

## 0. Tasarımın hedefi

RuneCraft'ın eğlencesi, basit görünen kurallardan **çok güçlü ve beklenmedik kombinasyonlar** çıkarabilmek olmalı. Oyuncu zehir uygulayıp üzerine soğuk eklerse ne olacağını sezebilmeli; iki Legendary Kutsal Eser bir araya geldiğinde oyunun dengesini kısmen kıran bir sonuç elde etmek de mümkün olmalı. Ancak güçlü etki, sahte sonsuz tetikler veya anlaşılmayan gizli hesaplar üzerinden oluşmamalı.

- **Kolay anlaşılır:** Eşya açıklaması bir veya iki net cümlede ne yaptığını açıklar. Karmaşık muhasebe ipucunun ayrıntı kısmında bulunur.
- **Yapı kurmaya değer:** Rünler, kuleler, pasifler, alanlar ve eserler birbirini destekler. Tek bir rüne mecbur eden sıradan +hasar eşyaları ilk havuzun odağı değildir.
- **Keşif gerçekten kazandırır:** Sisteki sabit POI'ler para, eşya, bilgi ve riskli karar üretir. Bir kampı bitirmek başka bir gizli yapının yerini öğrenme fırsatı verir.
- **Risk ödüllendirilir:** Seraph yapısını denemek bütün ödülü kaybettirebilir veya iki ödül kazandırabilir. Zaman Tanrısı himayesi kalan bütün kamp dalgalarını birleştirip ödülleri ikiye katlar.
- **Yol geometrisine uyar:** Kalıcı zemin etkileri tek karo genişliğindeki yola göre, grid hücreleri üzerinde işler. Üç şeritli düşman dizilişinin tamamı yol karosunun içindedir.
- **İlerleme kontrolü:** Kule kıdemi, Kadim Rün ve ticaret gibi himayeler oyuncuya farklı oyun tarzları sunar; element seçmek zorunda bırakmaz.

### Bu belgeye dahil olmayan işler

Lütuf Ağacı, kalıcı skill point ekonomisi, kalıcı araştırma kilitleri, yeni biyoma özel 3D karo setleri ve tam hikâye kampanyası **bu pakete dahil değildir**. İlk kit varsayılan olarak erişilebilir; ilk koşu ücretsiz/otomatik Legendary Kutsal Eser içermez. İlk koşuda Tanrı Himayesi seçimi zorunlu değildir. İleride ağaçla açılma kararı ayrıca ele alınacaktır.

### Mevcut projeyle ilişkisi

- Altı kule sınıfı, kule nadirlikleri, pasif rünler, Crafting v3'ün **donörden tek yetenek seçimi**, olay bütçesi ve çağrı sınırları korunur.
- Kamp bossları ve son kampdan sonra yeni haritaya geçiş, kullanıcının güncel bildirimine göre **tamamlanmıştır**. Bu belgede yeniden tasarlanan şey ödüller, keşif ve yeni ek kurallardır.
- Savaş hasarı, birikim eşikleri, atış aralıkları ve sayısal güç ayarları AP çalışmasında hâlen dengelenmektedir. Aşağıdaki örnek saniyeler nihai savaş denge rakamı değildir.
- **Mana** ve **Mana Taşı** koşu kaynaklarıdır; adları değişmez. Kalıcı para birimi bu sürüme eklenmez.

---

## 1. Ortak terimler ve oynanış katmanları

| Terim | Oyundaki görevi |
|---|---|
| **Tanrı Himayesi** | Koşu başında seçilebilen, bütün koşuda geçerli bir oynanış kuralı. Kutsal Eser yuvası kullanmaz. |
| **Kutsal Eser** | Koşu boyunca bulunan, genel mekanikleri değiştiren artefakt. Harita geçişinde korunur. |
| **Tanrı Laneti** | Güçlü olay/ödül karşılığında alınan olumsuz koşul. Normal eser yuvasını kullanmaz. |
| **Kadim Rün** | Mevcut rün ailesinin özel, güçlü varyantı; G6 değildir ve Crafting v3 kısıtını kaldırmaz. |
| **POI / keşif yapısı** | Harita üretiminde tohumla yerleştirilen, kalıcı kimlikli mağara, kabile, sunak, kervan vb. |
| **Seraph** | Her uygun yapıda düşük olasılıkla görülen özel risk varyantı. Kullanıldığında %50 yapı kaybolur, %50 iki ödül fırsatı verir. |
| **Gerçek yığın (stack)** | Düşmana saldırı/alan gibi gerçek kaynaklardan gelen ve ayrı ayrı saklanan durum birikimi. |
| **Etkili yığın** | Bazı eserlerin hesaplamada kullandığı, gerçek yığınlardan türetilen geçici toplam; gerçek yığın yazılmaz. |

**Temel ayrım:** Tanrı Himayesi *oyuncunun nasıl ilerlediğini*, Kutsal Eser *mekaniklerin nasıl çalıştığını*, POI ve olaylar *neleri keşfedip risk aldığını* değiştirir.

---

## 2. Dünya ve kamp döngüsü

### 2.1 Temel akış

1. Oyuncu boş/sisli çevrede kale savunmasına başlar. Başlangıçta haritadaki POI'ler ücretsiz açığa çıkmaz.
2. Aktif kamp dalgalarını gönderirken oyuncu keşif ışığıyla haritayı araştırır, crafting yapar ve tüccarlarla ilgilenir. Bunlar dalgaların arasında ayrı zorunlu süreler oluşturmaz.
3. Her kampın son dalgası boss dövüşüdür. Boss yenilip kamp yıkılınca normal kaynak/ödül işlemleri tamamlanır.
4. **Her kampın yenilmesinden sonra oyuncuya o haritada hâlihazırda bulunan, henüz ortaya çıkmamış POI havuzundan en fazla üç seçenek sunulur.** Birini seçer; ilgili yapı ve küçük çevresi siste açılır.
5. Oyuncu o yapıya gidip gitmemeye kendisi karar verir. **Yerini öğrenmek, içindeki ödülü otomatik vermek değildir.**
6. Son kamp bitince sonraki farklı haritaya geçilir. Koşu kaynakları, Kutsal Eserler, himaye durumu ve ilgili özel ilerleme korunur. Aynı biyom karo setiyle yeni harita tohumu bu aşamada yeterlidir.

### 2.2 Kamp sonrası keşif seçimi

**Arayüz:** Üç kompakt kart. Yalnızca **yapı türü/adı** görünür: "Gizemli Mağara", "Kadim Sunak", "Terk Edilmiş Kervan", "Göçebe Kabile", "Kutsal Rün Taşı". Kuzey Ormanı gibi gerçekte olmayan bölge adları üretilmez; koordinat/mesafe keşif sürprizini tamamen kaldıracak kadar açık gösterilmez.

**Seçme algoritması:**

- Kaynak, haritanın kayıtlı `poi_id` listesidir. Yeni bir yapı spawn edilmez.
- Aktif, keşfedilmemiş, daha önce gösterilmemiş ve kullanılmamış noktalar adaydır.
- Aynı üç teklifte mümkünse üç farklı tür seçilir; yeterli çeşit yoksa tekrara izin verilir.
- Yapıların ödül içeriği, Seraph sonucu ve tuzak sonucu önceden oyuncuya açıklanmaz.
- Aday sayısı iki veya birse yalnızca o kadar kart çıkar. Uygun POI yoksa seçim ekranı çıkmaz; sahte konum sunulmaz.
- Haritada kamp sayısı POI sayısından fazlaysa kalan bosslar normal ödüllerini vermeye devam eder.
- Seçim ve açığa çıkan sis save/load'da aynı kalır; aynı boss tekrar kullanılarak seçim yenilenemez.

**Göçebe Kabile ile farkı:** Kamp bossu sonrası **bir ücretsiz yapı bilgisi** açılır. Göçebe Kabile ise aynı mevcut POI havuzundan **ücret karşılığı** bir yapı gösterir. İkisi de aynı yeri iki defa bilgi diye satmamalı.

### 2.3 Zaman Tanrısı — Son Hücum

Normal **Dalgayı Başlat** düğmesinin yanında **Hücum Et** görünür (yalnız bu himayede).

- Hücum Et, aktif kampın henüz tamamlanmamış **bütün dalgalarını ve bossunu tek bir birleşik hücumda** sevk eder.
- Normal dalgalar arası bekleme, kamp bitene kadar kalkar. Üç şerit ve düzenli ordu formasyonu korunur; hepsi aynı dünyasal noktaya üst üste bindirilmez. Gerçekten tek yoğun hücum hissi korunurken spawn/çizim işlenmesi GPU'yu kilitlememelidir.
- Kamp ortasında seçilmişse yalnız kalan dalgalardan kazanılacak ödüller iki katıdır; daha önce alınmış ödüller geriye dönük değişmez.
- Başarılı tamamlanan hücumdaki **dalga/öldürme kaynak ödülleri, mana taşı, boss kaynak ödülleri ve boss seçilebilir ödülleri ×2** olur. Boss seçiminde yalnızca seçenek sayısı değil, **alınan seçim hakkı** iki olur.
- Pasif mana/sn ve Mana rününün kendi üretimi bir "kamp ödülü" olmadığı için tekrar çarpılmaz. Ölüm/kaçak normal sonuçlarını doğurur; kalenin düşmesi koşuyu bitirir.
- Aynı boss ödülü hem Son Hücum hem başka eser üzerinden artıyorsa ayrı haklar açıkça sayılır; mükerrer ödül ödeme hatası engellenir.
- Boss sonrası POI yeri gösterimi **normalde bir kez** yapılır; Son Hücum ×2 kuralı keşif seçimini de iki kez yapacak mı konusu ayrıca ölçülebilir; ilk uygulamada ödül çoğaltma kaynak/eşya haklarını kapsar, POI reveal tek kalır (**tasarım varsayımı**).

---

## 3. Tanrı Himayeleri — ilk altı oynanış stili

| Himaye | Oyuncuyu yönlendirdiği davranış | Kesin/çekirdek kural |
|---|---|---|
| **Kayıp Yollar** · Yol Tanrısı | Keşif ve risk alma | Her haritada üç farklı tür POI tamamlanınca ek ödül seçimi; keşif ışığının hareket maliyetinde küçük indirim. |
| **Ebedî Nöbet** · Muhafız Tanrısı | Uzun ömürlü kule ordusu | Tüm kulelerin başlangıç nadirliği +1; öldürme ilerleme çubuğuyla seviye kazanırlar. Legendary → **Kıdemli**; kıdemlide uzmanlık ve haritalar arası taşıma. |
| **Kadim Zanaat** · Bilgi Tanrısı | Çeşitli crafting deneyleri | **Her 3 farklı ve savaşta gerçekten tetiklenmiş aşı deneyi** sonrası 3 Kadim Rün'den 1'ini seç. Önceki 5 deney koşulu **kaldırıldı**. |
| **Kızıl Sefer** · Savaş Tanrısı | Kalabalık savaş / yüksek ödül | Haritada bir ek kamp; uygun ölçüde daha kalabalık ordular; **her kamp bossunda** ilave ödül. |
| **Altın Lonca** · Bereket Tanrısı | Tüccar ağı ve stok yönetimi | Katılan her gezgin tüccar +1 stok yenileme hakkı ve örnek %3 kümülatif indirim. Kale tüccarı + en fazla 3 gezgin = **4 toplam tüccar** sınırı bütün oyun için geçerli. |
| **Son Hücum** · Zaman Tanrısı | Yüksek riskli birleşik kamp savaşı | Hücum Et ile kalan kamp dalgaları birleşir, tamamlanan hücum ödülleri ×2. |

### 3.1 Ebedî Nöbet'in kule ayrıntısı

- Kale tüccarının normalde Common sunduğu temel kuleler **Uncommon** görünür; üst dereceler aynı şekilde bir basamak yükselir.
- Kule gövdesinin nadirliği artar; takılan rünlerin G1–G5 dereceleri otomatik artmaz.
- Öldürme çubuğu görünür; oyuncu “şu kule ilerliyor” hissini açıkça görür. Son vuruş odaklı haksızlığı azaltmak için hasar/etki katkısından sınırlı ilerleme verilebilir (**ölçülecek**).
- Kıdemli kule uzmanlık seçimi yapar. İlk örnekler: daha seri atış, daha uzak menzil, boss avcılığı. Aynı kulede uzmanlık kalıcıdır.
- **Kıdemli kule harita geçişinde kaybolmaz; gövdesi, rün ağacı, pasifleri, ilerlemesi ve seçimiyle taşınır.** Yeni haritada güvenli bir yeniden yerleştirme adımı gerekir. Kullanıcı henüz taşıma limiti kararlaştırmadığı için kesin limit yazılmaz; oyun dengesiyle ölçülür.
- Normal kule gövdesi sisteminde **gövde yükseltme işlemi yoktur**: Oyuncu eski gövdeyi satar, yeni gövde satın alır. Bu nedenle bütün eserler de gerçek satış/alış sistemine göre tanımlanır.

### 3.2 Kadim Zanaat'ın deney tanımı

1. Oyuncu Crafting v3 ile donörden **tek seçilen yetenek** aktarır; bu kural değişmez.
2. Bir tarif kombinasyonu, o koşuda ilk kez oluşturulmuş ve savaşta ilgili aşı **gerçekten tetiklenmişse** geçerli deney sayılır.
3. Aynı tarifi söküp yeniden yapmak veya farklı kule üzerinde birebir yeniden kurmak ekstra ilerleme vermez. Tarifi farklı kılan seçilmiş yetenek yolu / olay zinciridir; yalnız rün kimliklerinin yeniden sıralanması yeni deney değildir.
4. **3 başarılı farklı deney = 3 Kadim Rün teklifi, 1 seçim.** Sayaç 3 harcanarak sıfırlanır, aşan ilerleme varsa korunur.
5. Kadim Rün oyunda bilinen temel rün ailesinin özel sürümüdür. Daha güçlüdür, ama G6 yaratmaz ve graft maliyetlerini ücretsiz yapmaz.
6. İlk Kadim Rün aday havuzu sınırlı başlatılabilir; seçim için en az üç farklı geçerli aday sunulur. Havuz küçükse aynı eşya iki kartta gösterilmez.

### 3.3 Altın Lonca'nın tüccar sınırı

Kale tüccarı sürekli bulunur. Haritada keşfedilen gezginlerden **en fazla üçü kaleye alınabilir**; bu limit Altın Lonca dışında da aynıdır. Dördüncü gezgin bulunursa yerinde ticaret edilebilir veya mevcut üçten biriyle değiştirme kararı verilir. Değiştirme işlemi, eski tüccarın satın alınmış mallarını silmez. Altın Lonca indirimi aktif bağlı gezgin sayısına göre belirlenir ve azami %9 örnek hedefi aşmaz.

---

## 4. Kutsal Eser sistemi — yeniden dağıtılan 18 eşya

**Tasarım ilkesi:** Çoğu eser tek rüne özel değil; süre, alan, status, kule, mana, satım, seçim ve crafting ekonomisi gibi genel sistemlere etki eder. Zehirli Kış ve Mutlak Kış gibi iki mekaniği bağlayan özel Legendary'ler **bilinçli istisnadır**.

Başlangıçta bedava Legendary yok. Eserler boss ödülleri, mağara, sunak, kervan ve özel tekliflerle elde edilir. Mevcut 8 artefakt yuvası bir başlangıç sınırı olarak kullanılır; yeni eser gelince değiştirme/ret seçimi sunulur. Eserler haritalar arasında taşınır. Aksi yazılmadıkça aynı kimlikli eserin etkisi iki kopya ile sınırsız birikmez.

### 4.1 Common (4)

| ID / ad | Oyunda görülen kısa açıklama | Çalışma kuralı |
|---|---|---|
| C01 **Sefer Kesesi** | "Her haritada bir kez küçük bir ikmal seç." | **Envanter yuvası eklemez.** Eseri aldıktan sonra her haritada bir kez açılan küçük ikmal penceresinde 3 seçenekten 1'i alınır: ufak mana, küçük mana taşı veya normal rün. Eser yeni haritada da tekrar kullanılabilir. İlk alındığı haritada da bir kez hakkı vardır. |
| C02 **Esnaf Mührü** | "Bütün tüccarlar %5 daha ucuz." | Para türleri karışmadan, gerçek satın alma fiyatına tek indirim uygulanır. Alışveriş bonusları fiyatı sıfıra indirmez. |
| C03 **Artçı Çekiç** | "Her haritada kurduğun ilk kule %10 daha hızlı vurur." | O haritanın ilk yerleştirilen kulesinin statına bağlanır; kule satılırsa bonus yeni kuleye bedavaya transfer olmaz. Kule türü ve rün ailesi seçmez. |
| C04 **Kırık Kadeh** | "Kamp bossları biraz ek Mana Taşı bırakır." | Kamp başına tek defalık küçük taş bonusu. Tam sayı AP sonrası ekonomiyle belirlenir. Son Hücum'un ödül ×2 hesabına dahil olabilir. |

**Sefer Kesesi revizyonu:** Eski “+4 kullanılabilir envanter yuvası” tamamen kaldırıldı. Yeni etki oyuncuya duruma göre küçük ikmal seçimi sağlar; çanta kapasitesini veya eşya güvenliğini değiştirmez.

### 4.2 Rare (5)

| ID / ad | Oyunda görülen kısa açıklama | Çalışma kuralı |
|---|---|---|
| R01 **Rün Bakiyesi** | "Her kamp bossundan sonra aşı maliyetleri %2 azalır. İndirim koşu boyu birikir." | Bu indirim **yeni haritada sıfırlanmaz**. Eser eldeyken yenilen her kamp bossu +2 yüzde puan verir. 4 boss = −%8, 10 boss = −%20; aynı boss iki kez sayılmaz. İndirim tek fiyat katmanında hesaplanır. En düşük aşı ücreti ve aşırı uzun koşu üst sınırı ekonomi testinde kesinleşecek; ilk taslakta keyfî erken sıfırlama yoktur. |
| R02 **Uzun Soluk** | "Bütün süreli düşman etkilerin %20 daha uzun sürer." | Chill, yanma, zehir, kanama, ıslaklık, yavaşlatma, donma gibi **süreli** durumların geçerli süre bileşenini uzatır. Stack tavanını veya uygulama başına stack sayısını doğrudan yükseltmez. Kademeli stack çözülme sisteminde `grace` süresi uzar; hızlı düşüşün tick aralığı değişmez. |
| R03 **Yol Oymacısı** | "Kalıcı alanların yol üzerinde +1 hücre uzar." | Grid yolundaki bir sonraki rota karosu; dönemeçte takip eder. Yol dışı 3×3 genişleme zorunlu değildir. |
| R04 **Kalıcı İz** | "Zeminde kalan bütün alanların süresi %25 artar." | Ateş, lav, buz, zehir ve gelecekteki kan alanları dahil **alan nesnesinin kalış süresini** artırır; durum etkisi süresi ayrı hesaplanır. |
| R05 **Gezgin Dökümcü** | "Kuleleri satarken daha çok Mana Taşı geri al." | **Usta Çekici'nin yerine.** Gerçek oyundaki kule satışı geri ödeme oranını örneğin %50'den %70'e çıkarır; ödenmiş uygun tabanı aşmaz. Kule gövdesini yükseltme işlemi varsaymaz. |

**Nadirlik değişiklikleri:** Rün Bakiyesi koşu boyunca birikebildiği için Common'dan Rare'e taşındı. Bütün süreli durumları etkileyen Uzun Soluk da Common yerine Rare oldu.

### 4.3 Epic (4)

| ID / ad | Oyunda görülen kısa açıklama | Çalışma kuralı |
|---|---|---|
| E01 **Ölümün Mirası** | "Birden fazla durum taşıyan düşman ölürse rastgele bir etkisi yakındaki düşmana geçer." | **Aktarılan durum rastgele seçilir**; güçlüden seçme yok. Yalnız mevcut, uygun bir gerçek durum aktarılır. Aktarılan etkiden doğan ölüm yeni Miras tetiklemez; en yakın geçerli yol hedefi aranır. Aktarım mevcut güç/süre oranıyla sınırlıdır (ilk deneme: kalan yığının yarısı, yukarı yuvarla). |
| E02 **Yankı Tohumu** | "Her kulenin üçüncü başarılı aşı tetiklemesi bir kez daha çalışır." | **Önceki 5'te 1 kaldırıldı; artık kule başına 3'te 1.** Sayaç kayıtta korunur. Tek tekrar, aynı olay bütçesinden harcar. Tekrarlanan aşı tekrar Yankı Tohumu sayacını doldurmaz. Güç katsayısı AP denge ölçümünde belirlenir. |
| E03 **Yolun Hafızası** | "Alan sona erince sonraki yol hücresinde daha kısa bir iz bırakır." | Aynı alan türünün kısa ömürlü, azaltılmış bir kopyası bir sonraki geçerli yol hücresinde doğar. **Kopya yeniden kopya yaratamaz.** Yol dönemeçlerini takip eder. |
| E04 **Ödül Terazisi** | "Yendiğin her iki kamp bossundan sonra bir ek ödül seç." | **Her 2 bossda 1** ekstra seçim hakkı. Sayaç koşu boyunca 0→1→ödül→0 şeklinde ilerler; harita geçişinde sıfırlanmaz. Aynı boss birden fazla kez sayılamaz. |

### 4.4 Legendary (5)

| ID / ad | Oyunda görülen kısa açıklama | Çalışma kuralı |
|---|---|---|
| L01 **Zehirli Kış** | "Her yeni zehir yığını Chill verir. Zehir tavanı artar ama dondurmak biraz zorlaşır." | Yeni **gerçek zehir stack uygulaması** Chill üretir. Zehir DoT tikleri kendiliğinden yeni Chill doğurmaz. Zehrin gerçek azami stack tavanına örnek +2; donma eşiğine +1. |
| L02 **Mutlak Kış** | "Chill ayrıca soğuk yükü biriktirir." | Gerçek Chill uygulamasından soğuk yük doğabilir. Soğuk yeterli olursa normal donma mekanizması çalışır. Kendiliğinden tekrar tetik yaratmaz. |
| L03 **Kırık Lejyon** | "Her çağırma olayı üç küçük birim çıkarır." | **2 yerine 3 birim.** Bireysel can/hasar/ölçek düşer. Üçü de ayrı görsel birimdir; mini çağrı ve toplam aktif summon sınırları korunacak şekilde etkin çağrı bütçesi tanımlanır. Bu kopyalar kendi kendilerini tekrar üçe bölmez. |
| L04 **Ortak Yazgı** | "Bir düşmandaki farklı durumların yığınları, birbirlerinin gücüne de sayılır." | **Eski Çakışma Mührü'nün yerine yeni üst nadirlik mekanik eseri.** Zehir 5 + soğuk 3 ise zehir **8 etkili yığın** gibi zarar verebilir; soğuk **8 etkili yığın** gibi donma eşiğini kontrol edebilir. Gerçek zehir=5 ve gerçek soğuk=3 ayrı saklanır. Ayrıntılı kural §5.4'te. |
| L05 **Ölüm Bahçesi** | "Durum etkili düşman ölünce o yol hücresinde kısa bir etki alanı bırakır." | Ölenin taşıdığı uygun durumlardan biri alanın periyodik tikleriyle aktarılır. Kök alan bir kez doğar; bu alandan etkilenen düşmanın ölümüyle yeniden alan üretilemez. Grid ve olay bütçesi korunur. |

**Katalogdan çıkanlar:** Eski Rare *Çakışma Mührü* (iki status üzerine anlık küçük hasar) kaldırıldı; yerine çok daha kuvvetli **Ortak Yazgı**, Legendary olarak eklendi. Gerçek kule gövdesi yükseltmesine dayanan *Usta Çekici* kaldırıldı; Rare *Gezgin Dökümcü* onun yerini aldı. *Kader Parası* ve *Üçlü Mühür*, ilk 18 eşyanın tekrar eden/yer kaplayan etkilerini azaltmak için bu v1 havuzuna alınmadı; ileride yeniden değerlendirilebilir.

### 4.5 Örnek eser birleşimleri

- **Zehirli Kış + Mutlak Kış:** `gerçek zehir +1 → Chill +1 → soğuk +1 → donma eşiği`. Zehir tavanı artarken dondurma eşiği +1 olduğu için erken donma biraz zorlaşır. Yine de iki Legendary birlikte son derece güçlü olabilir.
- **Ortak Yazgı + Zehirli Kış:** Zehir ile soğuk aynı hedefte büyüdükçe iki etkinin etkili yığın sayısı birbirini besler. Aynı yığın iki kez gerçek stack yazılmaz.
- **Uzun Soluk + Kalıcı İz:** Alan daha uzun kalır, alanın uyguladığı durum da daha geç çözülmeye başlar. Bunlar ayrı sürelerdir.
- **Yol Oymacısı + Yolun Hafızası + Ölüm Bahçesi:** Uzun yol alanları ve ölümden doğan yeni kısa alanlar; yeniden doğurma bayrağı sayesinde sonsuz zincir yoktur.
- **Kırık Lejyon + Yankı Tohumu:** Çok yoğun çağrı ve aşı etkileşimi; bütçe/ICD koruması korunur, performans stres testi gerekir.
- **Rün Bakiyesi + Kadim Zanaat:** Oyuncu ilerleyen kamp bosslarıyla daha ucuza graft yaparken üç farklı deneyle Kadim Rün kazanır.

---

## 5. Savaş sistemi overhaul: yığınlar, eşikler, süreler

> **Bu bölüm ilk büyük mekanik değişikliktir.** O an süren AP balansındaki rakamları körlemesine ezmez. AP sonuçları üzerine kurulacak ortak statü yaşam döngüsünü tarif eder.

### 5.1 Hedeflenen his

- Düşmanlar yeterince dayanır ki zehir, yanma, soğuk ve kanama gibi yığınlar gerçekten **birikebilsin**; tek vuruşta kaybolan hedeflerde bütün etkiler boşa gitmesin.
- Birikim **nispeten yavaş** olur: normal saldırı veya geçerli bir alan tiki bir gerçek yığın ekler; güçlü özel yeteneklerin farklı miktar vermesi veriyle tanımlanır.
- Yeni stack gelmediğinde önce kısa bir bekleme dönemi olur. Sonra yığınlar **hızlı hızlı, birer birer** azalır. Hepsi aynı anda silinmez.
- Yeni bir yığın eklenirse o durum ailesinin çözülme sayacı sıfırlanır ve bekleme yeniden başlar.
- Kontrol etkileri hedefe yığılıp hiç çözülmeden kalmamalı; güçlü Legendary birleşimlerinin çalışması da engellenmemeli.

### 5.2 İki farklı statü kategorisi

**A — Gerçek yığın tutan birikimli durumlar:** Zehir, soğuk/Chill birikimi, yanma birikimi, kanama birikimi ve AP katalogunda stack mantığına sahip diğer aileler. Her aile `actual_stacks`, `max_stacks`, `last_applied_at`, `grace`, `decay_interval`, `next_decay_at` bilgileri tutar.

**B — Süreli ama yığın olmayan sonuçlar:** Donmuş olma, ıslaklık (mevcut spec gerçekten stack tutmuyorsa), sersemleme, işaret ve benzeri durum bayrakları. Bunlar ayrı süre/etki şiddeti tutar; sırf bu overhaul yüzünden sahte 8'li stack yapılmaz. Bir yetenek sonradan böyle bir statüye stack tanımlarsa A kategorisine girer.

*Not:* Var olan Godot ve Python katalogunda hangi durumun zaten stack tuttuğu uygulamadan önce envanterlenir; yukarıdaki örnek aile listesi bütün mevcut yetenekleri otomatik yeniden tanımlama talimatı değildir.

### 5.3 Birikim → bekleme → hızlı çözülme

**Önerilen ilk deneme zamanları (simülasyon saniyesi, nihai değil):**

- `decay_grace = 1,5 sn` — son **gerçek stack uygulamasından** sonra çözülmenin başlamasına kadar.
- `decay_tick = 0,5 sn` — çözülme başladıktan sonra her 0,5 sn'de **1 gerçek stack** silinir.
- Saldırı başına kazanım tipik olarak `+1 gerçek stack`; alan için geçerli etki tikinde tipik olarak `+1`.
- Aileler farklı `grace`, `decay_tick` ve tavan değerlerine sahip olabilir; AP balansında bunun gerekçesi ölçülür.

**Örnek — 5 zehir stack:**

| Son uygulamadan geçen süre | Gerçek zehir stack |
|---|---:|
| 0,0 sn | 5 |
| 1,0 sn | 5 |
| 1,5 sn'den hemen sonra ilk çözülme tiki | 4 |
| +0,5 sn | 3 |
| +1,0 sn | 2 |
| +1,5 sn | 1 |
| +2,0 sn | 0 |

Yani önce biraz tutunur, sonra hızla çözülür. Bu sırada yeni bir gerçek zehir yığını gelirse `last_applied_at` yenilenir ve çözülme saati yeniden başlar. Bir başka ailenin stack eklemesi zehrin saatini otomatik sıfırlamaz.

**Simülasyon hızı:** 1×/2×/3× savaş hızı süreleri simülasyon zamanına göre ilerletir; UI animasyonları gerçek zamanda kalır. Kaydet/yükle geri döndüğünde durumlardan bir anda birkaç stack silinmemeli veya bedava stack kazanılmamalıdır.

**Uzun Soluk ile:** Birikimli statüde `grace` +%20 uzatılır, hızlı çözülme aralığı aynı kalır. Ayrı süreli donma/ıslaklık/yavaşlatma gibi etkilerin geçerli bitiş süreleri +%20 uzar. Statünün toplam ekran süresi iki defa çarpılmaz.

### 5.4 Ortak Yazgı Legendary: gerçek ve etkili stack ayrımı

**İstenen örnek:** Düşmanda **5 zehir + 3 soğuk** var. Eser takılıysa her iki sistem de **8 toplam etkili stack** üzerinden kendi sonuçlarını değerlendirebilir.

- Zehirin gerçek stack'i **5**, soğuğun gerçek stack'i **3** kalır. Eser hiçbir aileye 3 sahte stack yazmaz.
- Her mevcut, birikimli aile için `shared_total = ilgili etkin gerçek yığınların toplamı` hesaplanır. O aileye ait hasar/eşik hesabında `effective_stacks = shared_total` kullanılabilir.
- **Etki yoktan yaratılmaz:** Düşmanda soğuk yoksa 8 zehir, kendiliğinden buz/soğuk etkisini başlatmaz. İlgili ailede en az bir gerçek stack veya geçerli mevcut etki bulunmalıdır.
- Örnek: `zehir=5, soğuk=3 → ortak toplam=8`; zehir hasarı 8 etkili yığın olarak, soğuk donma eşiği 8 etkili yığın olarak kontrol edilir. Bu tasarım gereği güçlüdür. Normal stack tavanları **gerçek yığın eklemesini** sınırlar; bu eser etkili hesapta cap üstüne geçebiliyorsa sayısal hasar uçları ayrıca ölçülür (**ilk öneri:** etkili hasar, ilgili ailenin veri tavanıyla sınırlansın; eşikler tam ortak toplamla sınansın).
- Gerçek yığınların çözülmesiyle `shared_total` da anında düşer. Bir aile biterse o ailenin etkisi durur.
- Bir eşiğin **yeniden gerçekleşmesi** için yeni bir gerçek uygulama olayı gerekir; yalnızca hesap yenilemek veya bir DoT tikinde etkili sayının yüksek olması sonsuz donma/elektrik patlaması üretmez.
- Donma oluştuğunda AP'deki soğuk tüketme/sıfırlama davranışı korunur. Yeniden donmada kısa bağışıklık veya tekrar şartı gerektiği kontrollü testlerle belirlenir. Zehirli bir düşmana sonradan yeni gerçek soğuk uygulamak elbette yeniden donma olanağı verebilir.
- Etki sahipliği ve mana/kill muhasebesi gerçek kaynaklara bağlı kalır. Ortak toplam 8 diye zehir ve soğuk ayrı ayrı 8 hayali uygulama üretmez.

**UI:** Düşman üzerinde iki gerçek simge/sayı görülür: `Zehir 5`, `Soğuk 3`; Ortak Yazgı varsa ayrıntıda `Etkili: 8` gösterilir. Ekranın tamamında sürekli 8/8 sayıları uçuşmaz.

### 5.5 Hasar ve tetik denetimi

- Zehirin DoT hasarı `effective_stacks` üzerinden ölçeklenebilir; kanama varsa yürüdüğü hücre başına hasarı, yanma varsa süreli hasar tikleri kendi aile kurallarını uygular.
- Statü eşiği yalnız gerçek yeni uygulama/uygun olay sırasında kontrol edilir; her görsel karede, DoT tikinde veya decay tikinde yeniden patlamaz.
- Kilitli yetenekler sırf ortak toplam büyük diye açılmaz. Crafting v3'te seçilmemiş donor yetenekleri gizli biçimde etkinleşmez.
- Status tavanı, eşik, donma tüketimi, elektrik zinciri, Yankı, çağrı ve mana dönüşümü için Godot ↔ Python eşdeğerliği korunur.

---

## 6. Grid alan overhaul: sürekli temas, periyodik stack

### 6.1 Yerleşim ve yol şekilleri

- Bütün kalıcı alan örnekleri bir veya daha fazla **grid yol hücresine** bağlıdır. O karonun içindeki **üç düşman şeridi de** alanın hedefidir.
- Yol yalnız bir karo genişliğinde olduğu için 3×3 ve artı şeklin yanındaki boş zemin karolarını gereksiz yere boyamak güç kazandırmaz.
- Yol boyunca alan gerekiyorsa şekil `başlangıç hücresi + n ardışık rota hücresi` olarak tutulur. Dönemeçlerde rotayı takip eder. `Yol Oymacısı` gibi eserler yol uzunluğunu artırır.
- Yol dışı yerlerde (ör. gerçekten geniş alanlı dünya etkileşimleri) 2D grid şekilleri kullanılabilir; yol üzerindeki alan saldırıları otomatik 3×3 yapılmaz.
- Alanın görsel karoları ile mantıksal etkilediği hücreler birebir aynı olmalı. Sisli yol/keşif kısıtı korunur.

### 6.2 Alana girince yalnızca bir defa değil, alanda kaldıkça tekrar

**Çekirdek kural:** Düşman ateş, buz, zehir veya mevcut/gelebilecek kan alanının üzerinde durduğu/yürüdüğü sürece **belirli tik aralıklarıyla** durum uygulaması alır.

- Ateş alanı: uygun tikte gerçek **yanma stack** ve/veya alanın kendi tanımlı ısı hasarı.
- Buz alanı: uygun tikte gerçek **soğuk stack**; varsa normal Chill yavaşlatması.
- Zehir alanı: uygun tikte gerçek **zehir stack** ve/veya zehir tik hasarı.
- Kan/kanama alanı: böyle bir alan yeteneği tanımlıysa uygun tikte gerçek **kanama stack**; henüz mevcut olmayan rün/alan yeteneği uydurulmaz.
- Lav veya başka alan: hangi status ailesini uygulayacağı **alan verisindeki payload** ile belirlenir. Her element her statüyü otomatik uygulamaz.

**Önerilen ilk ayar:** `area_contact_tick = 0,75–1,0 simülasyon sn` (alan türü ve gücü başına veri tanımı). İlk temas bir uygulama yapabilir, ardından geçerli temas tiklerinde yeniden uygular. Böylece iki saniye duran hedef, girişte tek uygulama alıp kalmaz. Çok kısa süreli alandan geçen hedefte en az ilk temas etkisi vardır.

**Örnek:** Üç yol hücresi boyunca devam eden zehir alanında bir düşman 2,6 simülasyon sn kalıyorsa, 0,8 sn'lik düzenle giriş + 0,8 + 1,6 + 2,4 sırasında **4 gerçek zehir stack** alabilir (tavan ve direnç kontrolüyle). Alan dışına çıkınca yeni uygulama gelmez, §5.3 çözülme başlar.

### 6.3 Alanlar çakışınca

- Her alan örneğinin kalıcı `field_id`, sahibi, alan hücreleri, yaratılma zamanı, süre bitişi ve status payload'ı vardır.
- Aynı hedefe aynı anda üç alan bindirildiğinde üç kez etki uygulamanın istenip istenmediği, ayrı alan/sahip kaynakları üzerinden **ölçülür**. İlk öneri: geçerli farklı alan örnekleri ayrı katkı verir; aynı örnek tek tikte aynı hedefi iki kez işlemez.
- Bir hedefin aynı hücreden üç şeritte ayrı kopya olarak sayılması engellenir.
- Yeni stack gelmesi decay beklemesini sıfırlar. Alan tiksizleşince ya da hedef dışına çıkınca stack'ler §5.3'e göre azalır.
- `field_enter`/`field_exit` M09 altyapısı korunur. **Periyodik alan tiki M09 giriş/çıkış olayı değildir.** Her alanı zorla yeni bir M09 event zincirine dönüştürmeyiz. Bu tasarım, mevcut alanlara periyodik status uygulaması eklenmesi bakımından önceki “mevcut alanları değiştirme” kararının **yeni kullanıcı isteğiyle güncellenmiş hâlidir**.

### 6.4 Gösterim

- Alan karosu görünür ama aşırı parlak beyaz kare olmaz; alanın rengi/simgesi hangi etkiyi uyguladığını bildirir.
- Düşman üstünde bütün durumlar için ayrı ayrı çok sayıda patlayan metin yerine kompakt durum ikonları ve stack sayıları kullanılır.
- Üç şeritte yoğun ordu sırasında bile yol, düşman siluetleri, can barları ve alan sınırları ayrışır.

---

## 7. Seraph — bütün keşif yapıları için risk varyantı

**Seraph**, POI'nin özel kutsanmış/istikrarsız sürümüdür. Kullanıcı yapıyı haritada gördüğünde sıradan hâlinden farklı ama sade bir işaretle bunu anlayabilir. Seraph yapısı ile etkileşmek **isteğe bağlıdır**; dokunmadan normal yoluna devam edebilir.

### 7.1 Doğuş ve 50/50 sonuç

- Harita üretiminde **her uygun keşif yapısı** Seraph olma olasılığıyla işaretlenir. Oran ilk test için örneğin **%10–15**, kesinleşmiş karar değildir.
- Seraph yapısına tıklayıp işlemi onaylayınca **%50 olasılıkla yapı kaybolur ve hiçbir ödül vermez**; **%50 olasılıkla yapı iki ödül hakkı / iki seçim kullanımı sağlar**.
- Sonuç ilk etkileşimde tek kez belirlenir ve kayıt dosyasına yazılır. Oyunu yükleyip aynı yapıdan tekrar tekrar sonuç zar atılamaz.
- Seraph başarısı **ödül hakkını ikiye katlar**; aynı seçenek ekranından iki bağımsız hakla seçim yapılabilir. İki seçim rastgele teklif edilirse iki kez geçerli ödül alınabilir.
- Sürekli/sonsuz kullanılan yapı, kritik kale altyapısı veya boss kapısı Seraph kumarı nedeniyle kalıcı olarak silinmez; Seraph uygulaması **isteğe bağlı harita POI'leri** kapsamındadır.

### 7.2 POI türüne göre Seraph kazancı

| Seraph yapı | %50 kaybolursa | %50 kazanırsa |
|---|---|---|
| Göçebe Kabile | Kabile ortadan kaybolur, bilgi alınmaz. | Haritadaki mevcut POI havuzundan **iki farklı konum seçilip açılır**. Bilgi bedeli ilk Seraph aktivasyonunda bir kez uygulanır (test varsayımı). |
| Kadim Sunak | Sunak söner; rün güçlendirme yapılamaz. | **İki ayrı sunak kutsaması** seçilir. Her ödülün kendi bağlı lanet bedeli korunur; bedel ücretsiz ikiye katlanmaz. |
| Terk Edilmiş Kervan | Kervan boş çıkar/kaybolur. | **İki bağımsız ganimet** alınır; ikincisi de tuzak sonucu içerebilir. |
| Gizemli Mağara | Giriş çöker, keşif yapılamaz. | İndikçe **iki ödül sonucu** üretilir; mana her kata bir kez ödenir. İstediğin anda çıkma kuralı korunur. |
| Kutsal Rün Taşı | Taş kırılıp kaybolur. | **İki ayrı rün/kaynak ödülü** seçilebilir. Lütuf Ağacı bu sürümde yoktur. |

**Tüccar yapısı varyantı:** Gezgin tüccarlar da isteğe bağlı POI kabul edilirse Seraph için %50 kaybolma / %50 **iki özel tek seferlik teklif** alma kuralı kullanılabilir. Sonsuz satılan bütün stok kalemleri ücretsiz x2 yapılmaz. Bu alt tür, tüccar katılımı ve 4 tüccar sınırıyla test edilmelidir; varsayılan ilk kitte zorunlu değildir.

### 7.3 UI ve dürüst risk sunumu

- Seraph ikonunda küçük, karakterli bir melek/mühür motifi; sürekli ışın/neon yok.
- Üzerine gelince: **“Seraph — %50 kaybolur / %50 iki ödül”**. Sonuç saklı ama olasılık açık.
- Bir kez onaylandıktan sonra sonuç kısa (~0,6–1 sn) animasyonla gösterilir; dünya oyunu gereksiz yere uzun süre durmaz.
- Aynı POI ile normal ve Seraph etkileşim tek defa arasında seçim/yanlış tıklama oluşmaması için açık onay kullanılır.

---

## 8. Dünya keşif kiti — ilk beş yapı

### 8.1 Göçebe Kabile

Haritada **zaten üretilmiş** ve henüz keşfedilmemiş üç gerçek yapının türü gösterilir; birini mana ödeyerek seçersin. Seçilen yapının bulunduğu hücre ve küçük çevresi siste açılır. Eşya veya ödül doğrudan verilmez. Aynı POI ikinci kez bilgi olarak satılmaz. Seraph başarı sonucunda iki farklı bilgi hakkı vardır.

### 8.2 Kadim Sunak

Seçilen rünün ana rün etkisi ve bağlı aşılarından gelen uygun hasar bir kez örnek **×1,5** çarpan alır. Karşılığında rastgele **Tanrı Laneti** alınır. Katman katman her aşıya ayrı ×1,5 çarpılarak üstel hasar doğmaz. Lanet, inventory işlemini geçersiz kılacaksa o lanet teklif edilmez veya güvenli işlem yapılır. Seraph başarısında iki bağımsız kutsama alınabilir; iki ayrı bedel doğar.

### 8.3 Terk Edilmiş Kervan

Bir etkileşimde rastgele mana, Mana Taşı, normal rün, pasif, kule sözleşmesi veya tuzak bulunur. Tuzak mana kaybettirebilir. Dolu envanterde eşya silinmez; alma reddi/ödül rezervasyonu gerekir. Seraph başarısında iki ayrı sonuç alınır.

### 8.4 Gizemli Mağara

Küçük mağara modeli; ayrı oynanabilir mağara haritası yok. En fazla **5 soyut derinlik**. Her yeni kata inmek mana tüketir. Her katta boş oda, kaynak, rün, pasif veya nadir Kutsal Eser sonucu bulunabilir. **İlk katta da** çok düşük ihtimalle iyi eşya çıkabilir; son katta da garanti Legendary yoktur. İstediğin anda çıkılır ve kazanılmış ganimet korunur. İlerleme/kost/sıra kayıtlıdır.

### 8.5 Kutsal Rün Taşı

İlk sürümde mana, Mana Taşı veya rün ödülü verir. **Kutsal Rün Kırığı** ve kalıcı skill ekonomisi, Lütuf Ağacı ertelendiği için şimdi üretilmez. Seraph başarı sonucu iki ayrı ödül hakkı verir.

### 8.6 Gelecek biyomlar

İleride her biyomun kendine özgü küçük POI modelleri ve olay havuzu olabilir. Ama temel beş mekanik aynı kullanılabilir; sırf biyom farklı diye ikinci bir mağara sistemi yazılmaz.

---

## 9. Kale içi kısa olaylar (8 çekirdek olay)

Bu olaylar haritada yeni büyük NPC/yerleşim sistemi gerektirmez. Keşifte **yapılan eylemler** olay bayrakları oluşturur; belirli kamp sonunda veya güvenli uygun zamanda kalede kısa bir anlatı bildirimi açılır. Oyun yoğun savaşta zorunlu modal ile durdurulmaz.

| Olay | Tetikleyici | Basit seçim/sonuç |
|---|---|---|
| **Derinlerden Gelen Ses** | Mağarada derine inip önemli ödül almadan çıkmak | İncele / mühürle / önemseme → bilgi, küçük kaynak veya gelecekte olay bayrağı. |
| **Kaybolan Rehber** | Kabileden öğrenilen POI'ye ulaşmak | Rehbere ödeme / yardım / yola devam → ufak ödül veya sonraki POI bağlantısı. |
| **Kervanın Sahibi** | Tuzaklı veya çok değerli kervanı açmak | Ganimeti koru / iade et / takas et. |
| **Lanetin Yankısı** | Sunaktan lanet almak | Bedel ödeyip zayıflatmayı temizlemeyi dene / ek ödülle laneti tut. |
| **Lonca Konseyi** | Kaleye 3 gezgin tüccar katmak | Bir tüccarın özel stoğunu yenile / indirimli ürün gör. |
| **Taşların Fısıltısı** | Çok sayıda summon kullanmak | Çağrı odaklı geçici destek / kaynağı başka ödüle çevir. |
| **Tanrıların Gözü** | Kamp bossunu kale hasarı almadan yenmek | Riskli ek meydan okuma / güvenli küçük ödül. |
| **Talihsiz Gezgin** | Birden çok keşifte kötü sonuç alıp ilerlemek | Şans telafisi olarak küçük garanti ödül veya yeni riskli teklif. |

Olay zincirleri en fazla 2–3 bölümle başlar. Sonuçlar bazen kötü olabilir. Olayların ilk sürümde ayrı uzun hikâye/quest sistemi oluşturmaması esastır.

---

## 10. Tanrı Lanetleri — ilk dört

| Lanet | Etki | Güvence |
|---|---|---|
| **Açgözlülüğün Bedeli** | Tüccar fiyatları örnek +%20 | Fiyatlar tek merkezde birleşir; negatif/sonsuz fiyat yok. |
| **Ağır Büyü** | Aşı maliyeti örnek +%25 | Rün Bakiyesi ile sırayı açık ve deterministik hesapla. |
| **Mühürlü Çanta** | Normal rün çantasının 4 yuvası geçici kilitli | Mevcut eşyalar silinmez, işlem gerekirse atomik reddedilir. |
| **Kırılgan Taht** | Kale azami canı örnek −%20 | Can mutlak sayı ve yüzde gözüken UI ile senkronize edilir. |

Lanetler ayrı bir listede tutulur; normal sekiz Kutsal Eser yuvasını işgal etmez. Aynı laneti tekrar alma ve temizleme ekonomisi ilk saha denemelerinde sınırlandırılmalıdır.

---

## 11. Durum etkisi, eser, ödül hesaplama sırası

1. **Gerçek olay oluşur:** kule isabeti, çağrı vuruşu, alan kontağı veya gerçek aşı tetiklemesi.
2. **Kaynak etkiler uygulanır:** ilgili aile gerçek stack ekler veya süreli etki başlatır. Gerekli yetenek kilidi ve ICD kontrol edilir.
3. **Gerçek stack ve süre saatleri güncellenir:** sadece ilgili aile için yeni uygulama sayacı sıfırlanır.
4. **Kutsal Eser modifiyerleri hesaplanır:** Uzun Soluk süreyi değiştirir; Ortak Yazgı etkili toplamı okur; Zehirli Kış/Mutlak Kış açıkça tanımlı dönüşüm yapar. Tekrar olaylar ayrı kök sayılmaz.
5. **Eşik değerlendirilir:** gerçek yeni olay sırasında bir kez; gereken soğuk, elektrik veya diğer eşik karşılanıyorsa ilgili sonuç doğar.
6. **Hasar/ölüm/ödül muhasebesi:** gerçek hasar, killer, mana dönüşümü, summon ve kamp ödülleri ayrı muhasebeleştirilir.
7. **Alan ve durum süreleri işler:** oyun simülasyon tikinde alanlar uygun hedeflere temas tiki uygular; son gerçek stack'ten sonra grace ve decay çalışır.
8. **Görsel geri bildirim:** yalnız önemli sonuçlar ve anlamlı statü sayaçları çizilir; yoğun düşman içinde okunabilirlik korunur.

**Çift çarpma uyarısı:** Kutsal Eserler Godot ve Python ortak spec üzerinden tek kez hesaplanmalı; aynı bonus `combat` ve `field` katmanında kazara iki defa uygulanmamalıdır.

---

## 12. Kabul testleri — özellikleri bitmiş saymak için

### A. Genel durum stack testi

- [ ] Saldırıyla gelen zehir 5 gerçek stack biriktirir; son uygulamadan sonra kısa süre korunur ve sonra 5→4→3→2→1→0 şeklinde çözülür.
- [ ] Yeni zehir uygulaması yalnız zehrin decay beklemesini sıfırlar; soğuğun saatini rastgele uzatmaz.
- [ ] 1× ve 3× hızda **simülasyon sonucu** aynı; gerçek zaman algısı hızla değişir.
- [ ] Save/load stack değerlerini, grace süresini ve decay saatini korur.
- [ ] Uzun Soluk, bütün uygun süreli statülere tek kez yansır ve stack tavanını değiştirmez.
- [ ] Birden fazla kule ve durum altında stackler açıklamadaki hızda birikir; hiç etkinleşmeden dağılan build'ler ayrıca denge raporuna girer.

### B. Alan testi

- [ ] Tek yol hücresi üç düşman şeridindeki hedefleri de kapsar.
- [ ] Bir düşman ateş/buz/zehir alanında kaldığı sürece periyodik status stack alır; girişte yalnız bir kez tetiklenip bitmez.
- [ ] Hedef alanı terk edince yeni stack gelmez; eski stackler §5.3'e göre çözülür.
- [ ] Yol Oymacısı alanı gerçek bir sonraki yol hücresine uzatır; dönemeçte boş çime taşmaz.
- [ ] Kalıcı İz, alan nesnesinin yaşam süresini uzatır; Uzun Soluk status ömrünü ayrı uzatır.
- [ ] Ölüm Bahçesi / Yolun Hafızası yavru alanları ikinci nesil alan üretmez.
- [ ] M09 `field_enter/exit` ayrı davranış olarak korunur; mevcut alanların kontağını tek giriş-çıkışa indirgemez.

### C. Ortak Yazgı testi

- [ ] 5 gerçek zehir + 3 gerçek soğuk → her iki uygun hesapta etkili toplam 8; gerçek sayaçlar 5 ve 3.
- [ ] 8 zehir + 0 soğuk → hiç soğuk yoktan yaratılmaz.
- [ ] Gerçek bir zehir stack çözülürse ortak toplam 8→7 düşer, hayali zehir/soğuk stack yazılmaz.
- [ ] Eşik yalnız gerçek yeni başlatıcı olayla tetiklenir; tek kaynak yüzünden her kare donma tekrarlanmaz.
- [ ] Zehirli Kış + Mutlak Kış + Ortak Yazgı birlikte çalışır; sonsuz döngü, çift Mana veya çift ölüm ödülü üretmez.

### D. Eser ve himaye testi

- [ ] Rün Bakiyesi **aynı koşunun sonraki haritalarında** sıfırlanmadan sürer; boss başına tam +2 yüzde puan.
- [ ] Kadim Zanaat 3 farklı ve tetiklenmiş craft deneyinde 3 teklif/1 seçim verir; aynı tarif spam'lenemez.
- [ ] Kırık Lejyon çağırma başına **3** birim oluşturur; sınırlar ve FPS testleri geçer.
- [ ] Yankı Tohumu **her 3.** gerçek aşı tetiklemesinde çalışır, kendi tekrarını tekrar saymaz.
- [ ] Ölümün Mirası uygun mevcut durumlar arasından **rastgele** birini aktarır; no infinite propagation.
- [ ] Ödül Terazisi boss sayaçlarında **her 2 bossda 1** ek hak verir ve harita geçişinde korunur.
- [ ] Gezgin Dökümcü gerçek **satış** iadesini iyileştirir; olmayan gövde-yükseltme metoduna dokunmaz.
- [ ] Son Hücum kalan bütün kamp dalgalarını/bossunu birleştirir, ilgili hak ve kaynakları bir defa ×2 hesaplar.
- [ ] Ebedî Nöbet Kıdemli kuleleri, rün ağacı ve pasifleri korunarak haritalar arası taşır.

### E. Keşif ve Seraph testi

- [ ] Her kamp bossundan sonra gerçek, henüz gizli POI listesinden en fazla üç yapı gösterilir; bir tanesi reveal edilir.
- [ ] Göçebe Kabile de aynı gerçek listeyi kullanır; yeni sahte yapılar oluşturmaz.
- [ ] Seraph'ın %50 yok/%50 çift ödül sonucu tek kez seçilir; save/load ile tekrar zar atılmaz.
- [ ] Başarılı Seraph kervanı iki ayrı ganimet üretir; başarılı mağara iki ödül sonucu sunar; başarılı sunakta her kutsamanın bedeli korunur.
- [ ] Keşif yapısı tıklanmadan normal işleyişini/ödülünü kaybetmez. Oyuncu Seraph riskini önceden görür.
- [ ] Envanter doluluğunda eşya, rün veya eser kaybolmaz; ödül seçim işlemleri atomiktir.

### F. Performans ve görsel kabul

- [ ] Kalabalık ordu + üç şerit + birden çok alan + 3'lü Kırık Lejyon + Ortak Yazgı birlikte NVIDIA ve iGPU ayrı ölçülür.
- [ ] Simülasyon bütçesi, `field × enemy × frame` kör taramaya dönüşmez: hücre üyeliği / etkin hedef listesi kullanılır.
- [ ] HUD/Kutsal Eser açıklamaları, POI seçimleri, Seraph onayı ve durum sayaçları hedef 5 çözünürlükte taşmaz.
- [ ] Godot/Python paritesi, kayıt migrasyonu ve otomatik testler tamamlanmadan bütün kapsam “bitti” sayılmaz.

---

## 13. Uygulama sırası ve çakışma yönetimi

1. **AP savaş dengesi kabulü:** Can, hasar, sıklık ve mevcut yığın/eşik değerleri son hâline getirilsin. Bu belge AP'yi sessizce ezmesin.
2. **Yığın yaşam döngüsü:** Gerçek stack + süre/çözülme sistemi, UI ve Godot/Python eşdeğerliği.
3. **Grid alan tikleri:** Kalıcı alanların üç şeritte sürekli temas ve stack üretimi; yol boyunca genişleme ve M09 uyumu.
4. **Eser etki motoru:** Önce genel Common/Rare, sonra Epic, en son Legendary Ortak Yazgı/Ölüm Bahçesi. Eser/lanet save formatı.
5. **POI ve Seraph:** Mevcut harita POI listesi, her boss sonrası üç konum seçimi, Seraph risk kuralı, beş yapı, kısa hikâye olayları.
6. **Tanrı Himayeleri:** Önce Kayıp Yollar/Kadim Zanaat/Altın Lonca; ardından Ebedî Nöbet (kule taşınması) ve Son Hücum (yoğun ordu), Kızıl Sefer (ek kamp).
7. **Tam koşu testi:** Üç harita, artan zorluk, çoklu eserler, Seraph sonuçları, satış ve tüccar limitleri, yükleme ve UI kabulü.

### Kesin kullanıcı değişikliklerinin kısa kaydı

| Konu | Yeni karar |
|---|---|
| Kadim Zanaat | **5 değil, 3 farklı başarılı aşı deneyi** |
| Rün Bakiyesi | **Harita bazında sıfırlanmaz**: Aynı koşu boyunca indirim korunur; her boss −2 yüzde puan |
| Sefer Kesesi | **Envanter kapasitesi artırmaz**, seçilebilir ikmal sağlar |
| Çakışma Mührü | Eski küçük hasar efekti kaldırıldı; **Ortak Yazgı** üst nadirlikte ortak etkili stack hesabı getirir |
| Usta Çekici | Yok olan gövde yükseltmesi yerine **Gezgin Dökümcü**, kule satış iadesini iyileştirir |
| Kamp bossu | **Her boss sonrası** 3 gerçek gizli POI'den 1 konum açılır |
| Seraph | Her uygun yapıda özel olasılık; tıklanınca **%50 kayıp / %50 çift ödül ve çift seçim** |
| Ölümün Mirası | Aktarılacak durum **rastgele** seçilir |
| Yankı Tohumu | **5'te 1 yerine 3'te 1** |
| Ödül Terazisi | **Her 2 kamp bossu** bir ek ödül |
| Kırık Lejyon | **2 yerine 3** küçük çağrı |
| Alanlar | Grid yol karolarında, temas sürdükçe **periyodik stack uygular** |
| Statüler | Yavaş birikir, son stack sonrası kısa bekler, ardından hızlı şekilde **birer birer azalır** |
| Lütuf Ağacı | **Bu pakette yok**, ayrı gelecek tasarım aşaması |

---

## 14. Denge kararına bırakılan sayılar

Bunlar üzerinde henüz “onaylandı” denmemeli: Seraph yapılarının toplam görülme oranı; alan kontakt tik saniyesi; status grace/decay sürelerinin aile bazlı değerleri; etkili yığının hasar tavanı; Kırık Lejyon'un bireysel hasar/can katsayısı; Kadim Rün havuzundaki özel güçler; Sefer Kesesi'nin ikmal değerleri; Gezgin Dökümcü'nün satış oranı; Rün Bakiyesi'nin uzun koşu fiyat tabanı; Son Hücum'un yüksek yoğunluk FPS sınırları; Kıdemli kulelerin harita geçişinde sayısal limiti. Bunlar mekanikler oyun içinde çalıştıktan sonra **eski → yeni**, gerçek dalga/sandbox ve ekonomi verileriyle belirlenecek.

**Belgenin ana ilkesi:** Kuralları koru, etkileşimleri görünür kıl, oyuncunun şaşırtıcı derecede güçlü kombinasyonlar yapmasına izin ver; bunu sahte sonsuz döngü, gizli bedel veya anlaşılmaz istisna üzerine kurma.

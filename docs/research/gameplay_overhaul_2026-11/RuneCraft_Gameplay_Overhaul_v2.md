> SUPERSEDED 2026-12-11: history only. Binding: docs/DECISIONS.md + docs/gameplay_v2/.

# RuneCraft — Gameplay Overhaul v2

**Alt başlık:** Tanrı Himayeleri, Kutsal Eserler, Seraph yapıları, keşif, alanlar ve durum yığınları  
**Tarih:** 5 Kasım 2026 · v1 temel belge 4 Kasım 2026  
**Belge türü:** Oynanış tasarım dokümanı — **ajan promptu veya uygulanmış kod raporu değildir.**  
**Durum:** Kullanıcının belirlediği kurallar temel alınmıştır; denge rakamları ve ayrıca işaretlenen varsayımlar oynanış testleriyle kesinleşecektir.  
**Bağımlılık:** Devam eden AP savaş dengesi tamamlanıp birleştirildikten sonra bu belgedeki kapsamlı yığın/alan değişiklikleri entegre edilmelidir.

**v2 ekleri (5 Kasım):** §15–23 rün aileleri, düşmana bağlı kristal, Ruh/Buz işaretleri, yola önceden kurulan tuzaklar, beş yeni kule sınıfı, kule nadirlik dağılımı, dört yeni Kutsal Eser ve keşif yapısı varyantlarını kapsar. Önceki §1–14 korunmuştur. **Yeni karar/çelişki varsa v2 ekleri geçerlidir.** V2 kapsamı da bir tasarım önerisidir; uygulandığı iddia edilmez.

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

---

# EK PAKET — 5 Kasım 2026: Rün, Kule, Kutsal Eser ve Keşif Genişlemesi

## 15. Kapsam, kaynak gerçekleri ve onay durumu

Bu kısım v1'e eklenen **oynanış içeriği tasarımıdır**. Mevcut kodda bu özelliklerin bulunduğu, değiştirildiği veya testlerinin geçtiği anlamına gelmez. Savaş dengesi ve kayıt sistemi doğrulanmadan sayısal katsayılar kesinleşmez.

**Kullanıcının bu turdaki net kararları:**

- **Zaman Rünü** ve **Kristal Rünü** yeni rün fikirleri olarak korunsun; **Kristal tuzak değildir**, **düşmanın üzerinde birikir ve düşman ölünce şarapnel saçar**.
- **Rüzgâr Rünü iptal**; bunun yerine yol hücrelerine **önceden tuzak yerleştirme** ortak mekanik altyapısı ve bu sistemi kullanan yeni rünler tasarlansın.
- **Ruh Rünü bir işaret (mark) rünü** olsun. Ruh işareti ölümde dost ruh çağırır; Buz işareti ise işaretli düşman donunca çevresine donma yayabilir. İşaretleri tek kullanımlık olaylarla tetikleyelim.
- Yeni kulelerde **Delici, çift atış, Sekans, Çatal ve Aura** davranışları bulunsun. Sınıf, **her rün ailesiyle** kullanılabilsin. Delici'nin doğrultusu konumlandırmayla önemli olsun; Çatal'da sınırlı yönlendirme olabilir.
- Kalıcı ilerleme yalnız Legendary kilidini değil **Common–Epic dahil tüm kule gövdesi nadirlik dağılımını** değiştirsin. Legendary'nin başlangıçtaki *doğal düşme/teklif ihtimali sıfır* olsun.
- Genişleme Kutsal Eserlerinde **İkinci Nefes** ve **Ortak Hedef** kalsın; **Son Kıvılcım** son gerçek stack bitince ilgili kule bekleme süresini sıfırlasın; **Kutsal Pazarlık** tek bir tüccarda değil **her tüccarda** çalışsın. **Kader Dokuyucusu çıkarılsın**; yakın benzer mekanik var.
- **Yıkık Demirhane**, tek gövdeyi rastgele başkasına çeviren yapı olmasın: **aynı nadirlikte 3 kule gövdesi ver → 1 üst nadirlikte 1 gövde al**. **Kıdemli** üretmesin. Aynı fikrin **normal rün ve pasif rün** varyantları da keşif yapılarına eklensin.
- Lütuf Ağacı'nın tam düğüm, maliyet ve UI tasarımı **şimdilik kapsam dışı**. Yeni ailelerin/sınıfların ileride açılabilir olması bir havuz önerisidir; uygulamaya yeni ağacı eklemez. **Yapılar şimdilik ağaçla kilitlenmez.**

**Mevcut sistemle uyum:** Altı mevcut sınıf **Uzakgöz, Yaylım, Kuşatma, Dalga, Kavur, Kapan**; G1–G5 normal rün dereceleri, T1–T5 pasif dereceleri, kule gövdesi Common–Legendary nadirliği, Crafting v3 (tek donör yeteneği), M09 giriş/çıkış taşıyıcıları ve önceki §5–6 gerçek stack/alan kuralları korunur. Yeni beş kule sınıfıyla hedef **6 + 5 = 11 sınıftır**. Eski sınıfların kod kimlikleri ve ikonları kendiliğinden yeniden adlandırılmaz.

## 16. Yeni rünler ve üç ayrı etki ortamı

Rünler artık birbirinden farklı üç ortamda çalışabilir. Bunlar **yeni kalite/nadirlik seviyesi değildir**:

| Ortam | Etkinin konumu | Oyuncunun sezdiği davranış | Örnek |
|---|---|---|---|
| **Düşman üzerindeki etki** | Belirli düşman kimliği | Üzerine birikir; ölüm veya koşul tetikler | **Kristal, Ruh İşareti, Buz İşareti, Zaman Borcu** |
| **Yol hücresine yerleştirilen tuzak** | Geçerli yol karosu ve yerleştiren kule | Önceden döşenir; düşman gelince patlar / etkinleşir | **Pusu, Diken, Eşik** (yeni öneriler) |
| **Kalıcı zemin alanı** | Bir veya daha fazla yol hücresi | İçinden geçerken/periyodik tikte tekrar status uygular | Mevcut ateş/buz/zehir alanları, §6 |

**Tuzak ≠ kalıcı alan:** Tek kullanımlık mayın **girişte bir kez patlar ve tüketilir**; uzun ömürlü zemin alanı **temas sürdükçe periyodik tik** üretir. Aynı hücre üyeliği indeksini paylaşabilirler ama aynı olay davranışını paylaşmaları zorunlu değildir. M09 `field_enter/exit` desteğiyle çakışılmaz.

### 16.1 Zaman Rünü — gecikmeli bedel

**Oyuncu açıklaması:** *"Vurduğun düşmanda Zaman Borcu bırak. Süre dolunca birikmiş borç tek darbede patlar."*

- Her geçerli isabet, hedef üzerindeki `time_debt` havuzuna az miktar gerçek zarar/potansiyel zarar kaydeder; bu **ayrı, yeni bir zaman durumu**, tüm DoT'lardan alınan ücretsiz ikinci hasar değildir.
- İlk uygulama kısa süreli bir saat başlatır. Yeni isabetler borca eklenir; **saat sonsuza dek sıfırlanmaz**. Süre bittiğinde bir kez patlar, borç havuzu temizlenir.
- Hedef önce ölürse **tüketilemeyen borç kaybolur** veya özel olarak seçilmiş G-yeteneği ile aktarılır; temel rün kendiliğinden iki yerde patlamaz.
- Oyuncu büyük tek patlama için aynı düşmana odaklanabilir; hızlı farklı hedefler için küçük birikimler kurabilir. Birden fazla kulenin katkısı kaynak kimliğiyle kaydedilir.
- Önerilen G-yetenek yönleri: **Geç Patlama** (yüksek hasar, uzun gecikme), **Erken Tahsil** (daha erken küçük patlama), **Paylaştırma** (patlayan hasarın küçük kısmı yakındaki ikinci hedefe; olay bütçesiyle). Bunlar **taslak**, şu an onaylı 47 yeteneğin değişikliği değil.
- Godot/Python paritesi, 1×/3× hız tutarlılığı ve bekleyen saatlerin save/load'u gereklidir.

### 16.2 Kristal Rünü — düşmanda birikim, ölümde şarapnel

**Oyuncu açıklaması:** *"Kristal yığınları düşmanda birikir. Kristalli düşman öldüğünde çevresine şarapnel saçar."*

- Her geçerli Kristal isabeti hedefin üstüne **gerçek `crystal_stacks`** ekler. Kristal **yola yerleştirilmez ve tuzak sistemi kullanmaz**.
- İlk öneri: şarapnel sayısı/şiddeti gerçek kristal yığınına göre artar. Parçalar **yakındaki geçerli düşmanları** hedefler; üç şeritli yoğun orduda sonuç görülebilir olmalı. Iskalayan parçalar dünya dışında sonsuza uçmaz.
- Şarapnel fiziksel/oyun içi bir saldırı olayıdır: başka rün graft'lerini tetikleme hakkı yalnızca gerçekten tarifte bağlıysa vardır; hiçbir gizli bedava donor yeteneği açılmaz.
- **Bir düşmanın ölümünden yalnızca bir şarapnel kök olayı** çıkar. Şarapnelle ölen başka kristalli hedef kendi hak edilmiş bir kere ölüm etkisini çalıştırabilir; mevcut nesil sınırı ve olay bütçesi korunur. Sonsuz zincir yoktur.
- Stack'lerin doğal çözülmesi §5.3'e tabi olabilir. Ölüm tetiklenince kalan gerçek stack okunur, sonra hedef temizlenir; stack ölüm sonrası iki kez harcanmaz.
- Örnek yeni yetenek yolları: **İnce Şarapnel** (daha çok zayıf parça), **Ağır Parça** (az ama sert), **Yankılı Kırılma** (şarapnelin seçili tek graft etkisini taşıması).
- **Görsel:** Düşman üzerinde giderek artan küçük kristal dikenleri/ikon, ölümde kısa parçalanma. Kalabalıkta gösterişten çok okunabilirlik.

### 16.3 İşaret (Mark) ailesi — tetik koşuluna bağlı tek seferlik etki

**Genel oyuncu kuralı:** *"İşaretli düşmanda belirli bir olay olursa işaret tetiklenir ve kaybolur."* İşaretlerin ayrı görünür ikonları, sahibi, tetik olayı ve tüketilme durumu bulunur.

| İşaret | Tetikleyici | Sonuç |
|---|---|---|
| **Ruh İşareti** — Ruh Rünü'nün çekirdeği | İşaretli **gerçek düşman ölür** | Düşmanın ruhundan **dost minyon** doğar; düşmanlara saldırır, sınırlı süre yaşar |
| **Buz İşareti** — Buz ailesi için yeni yetenek adayı | İşaretli hedef **gerçekten donar** | Hedefin yakınındaki diğer düşmanlara kısa donma yayılır; donma olayı hak sahibinden **bir kez** oluşur |

**Ruh Rünü:** Ana saldırı öncelikle ruh işareti uygular; hasar ikincil olabilir. İşaretli düşman öldüğünde mevcut summon sistemini kullanan dost ruh ortaya çıkar. Ruhun saldırısı normal minyon/summon kapsamındadır; Kırık Lejyon gibi artefaktlarla üçlü çağrı mümkün olabilir, ama **aktif birim kotası ve performans sınırları** geçerlidir. Oyuncunun ruh minyonları tekrar öldürülen düşman gibi işaret tetiklemez.

**Buz İşareti:** Yeni bir buz rün yeteneği/işaret varyantı olarak düşünülsün; **ayrı Buz rün ailesinin yerine geçmez**. İşaretli düşman donarsa `aynı/komşu yol hücrelerinde` bulunan yakındaki gerçek düşmanlar azaltılmış donma süresiyle etkilenir. Yol bir hücre genişliğinde olduğu için sadece dünya yarıçapı değil, `hedef hücresi ±1 yol indeksi` ve o hücrelerin üç şeridi değerlendirilir. Bir donmanın kendi ürettiği yeni donmalar **aynı işareti zincirleme yeniden tetiklemez**; olay bütçesi korunur.

**İşaret davranış güvenlikleri:**

1. İşaretin geçerli tetik koşulu var; yalnız herhangi bir DoT tikinde, başka mark'ın etkisinde veya status decay'inde rastgele çalışmaz.
2. Mark'ı uygulayan kule/owner, bitiş süresi, tek seferlik kullanımı ve summon sahipliği saklanır. Mark zaman aşımında sessizce kaybolabilir; farklı tür mark aynı hedefte bulunabilir.
3. Aynı tip işaretin birden fazla kule tarafından eklenmesi **sınırsız çoğalma** değildir. İlk taslakta aynı tip için bir aktif işaret ve yalnız son/geçerli sahibin kaydı uygulanır; çoklu işaret politikası ayrı denge kararıdır.
4. **Mevcut Mana işareti ve pasif Mühür** ile isim/olay çakışması yaratılmaz: her mark'ın benzersiz `mark_type`, `trigger_event`, `payload_id` alanları olur.
5. Boss bağışıklığı/direnci soğuk ve donma için mevcut mekanikten alınır; Buz İşareti bu kuralları gizlice atlamaz.

### 16.4 Yeni yol tuzağı altyapısı — düşmandan önce yer seçmek

**Oyuncu açıklaması:** *"Bazı rünler düşmana ateş etmek yerine, dalga sürerken yoldaki hücrelere tuzak döşer. Düşman geldiğinde tetiklenir."*

- Tuzak sahibi **kule**, pozisyonu **grid yol karosu**, hedefi doğrudan belirli bir düşman değildir. Tuzakları döşemek için **ayrı yol-hücresi hedefleme (placement) politikası** gerekir.
- Tuzak yerleştirme özellikle **aktif dalga sırasında** çalışır; düşmanlar henüz o karoya gelmemiş olabilir. Bunun oyuna yeni bir hazırlık/öngörü stratejisi kattığı açıkça hissedilmeli.
- Otomatik kulelerin ilk aday algoritması: `(1) kule erişimindeki keşfedilmiş/geçerli yol hücrelerini bul → (2) düşmanın önündeki boş/uygun hücreleri seç → (3) yaklaşmakta olan en çok hedefin geçeceği ve sahiplenilmemiş hücreyi önceliklendir → (4) geçerli yer yoksa kule bekler`. Rastgele her yere mayın basmaz. Kule yerleştirilirken yol üzerinde **öngörülen yerleştirme menzili** gösterilir.
- Bir karoda en fazla bir aynı-tür/aynı-sahip tuzak; bir kule için örnek `max_active_traps = 3` ve kurma aralığı vardır. Çoklu kulelerin farklı tuzakları bilinçli kombinlenebilir; toplam dünya sayısı performans için sınırlandırılır.
- **Anlık tuzak:** İlk geçerli düşman karoya girdiğinde tek kez patlar; o hücredeki uygun üç şeritteki düşmanları etkiler, tüketilir. Hareket/teleport/geri itme yeniden girişinde tek tuzak iki kere çalışmaz.
- **Süreli tuzak:** İlk temasla açılır ve kısa süreli grid alanına dönüşür; ardından §6'nın periyodik status stack uygulaması devreye girer. Bunun bir kez patlayan mayından farklı olduğu UI'da belirtilir.
- Gövde/sınıfın saldırı geometrisiyle çakışma kuralı §17.6'da. Mevcut **Kapan** sınıfı bu yerleştirme yaklaşımıyla güçlü olabilir fakat yeni rünler **yalnız Kapan'a özel değildir**.

**Tuzak rünü önerileri — ilk taslak, adlar değişebilir:**

| Yeni rün | Görünür etki | Neden farklı? |
|---|---|---|
| **Pusu Rünü** | Yaklaşan ordunun önüne tek kullanımlık mayın; ilk temasla patlar | Önceden doğru yol karesini doldurma, yoğun orduyu bekletmeden karşılama |
| **Diken Rünü** | Döşenmiş diken kapanı açılır, içinden geçenlere **periyodik kanama yığını** verir | Bir kere patlamaz; düşman o karoda kaldıkça/giderken mekanik biriktirir |
| **Eşik Rünü** | Üzerinden geçen düşmanları sayan mühür; belirli geçiş sayısında bir kez patlar | Tek hızlı düşman yerine **kalabalık dalgayı** zamanlama stratejisi |

Bu üç yeni aile için G1–G5 ve aşı dalları daha sonra tasarlanır. Şimdilik isimler ve tetik platformu öneridir. Rüzgâr Rünü **listeden çıkarılır**. Kristal tuzak ailesine **eklenmez**.

### 16.5 Farklı rün ailelerinin birbirini tamamlaması

- **Pusu + Kristal:** Mayınla vurulan kristalli düşman ölürse üzerinde **zaten** birikmiş kristal şarapnel doğurabilir; mayın kendiliğinden kristal yaratmaz.
- **Buz İşareti + Kristal:** Kristal şarapneli donmuş işaretli hedefi öldürürse normal ölüm ve donma sırası korunur; işaret tetikleri kendi gerçek olaylarını dinler.
- **Ruh İşareti + Kırık Lejyon:** İşaretli düşmanın ölümü dost ruh doğurur; Legendary çağrı sayısını üçe çıkarabilir. Minyon sayısı dünya/birim bütçesini aşmaz.
- **Diken + kanama + Uzun Soluk:** Tuzaktan doğan alan periyodik stack verir; durumun `grace` süresi uzar; sadece girişte bir defa etki yapmaz.
- **Zaman Borcu + iki hızlı vuruş:** İkinci vuruş borcu büyütebilir; zamanlayıcı her vuruşta sonsuza uzamaz.

## 17. Kule sınıfı genişlemesi: mevcut 6 + yeni 5 = 11

**Temel kullanıcı kararı:** Her kule sınıfı **bütün rün ailelerini** kullanabilir. Rün mekanik içerik taşır, kule sınıfı bunun uygulanma sıklığı, doğrultusu ve hedef seçimi gibi davranışını belirler. Kullanıcı yeni sınıfların **daha karakterli fakat okunabilir** adlarını istiyor. Aşağıdaki yeni adlar *taslak*; mevcut altı sınıfın oyun içindeki kimliği tek taraflı değiştirilmiyor.

### 17.1 Yeni beş sınıfın adı ve bir cümlelik kimliği

| Tasarım adı | Yeni önerilen kısa ad | Saldırı kimliği | Oynanış farkı |
|---|---|---|---|
| Delici | **Mızrak** | Sabit çizgisel atış; birden çok hedefi deler | **Konum + yön** en kritik |
| İkiz / çift atış | **Çift Darbe** | Arka arkaya iki daha zayıf isabet | Yığın birikimi ve on-hit tetikleri |
| Sekans | **Kadans** | Güçlü-yavaş ve hafif-hızlı saldırı fazları | Zamanlama, eşik ve tempo |
| Çatal | **Çatallanma** | İlk isabetten sonra sınırlı yönlendirmeli ikinci vuruş | Konum önemli, **Delici kadar katı değil** |
| Aura | **Hâle** | Kulenin çevresindeki geçerli hedeflere düzenli etki yayar | Yakın yol kavşakları/konum, çoklu hedef sürekliliği |

**İsim dili:** Kule kartında **"Mızrak — düz çizgide deler"**, **"Kadans — saldırı ritmi değişir"**, **"Hâle — çevresine yayar"** gibi kısa alt açıklama gösterilir. Daha havalı ad uğruna anlaşılabilirlik feda edilmez. Mevcut altı isim **Uzakgöz/Yaylım/Kuşatma/Dalga/Kavur/Kapan** şimdilik aynı kalır; tamamının sonradan tek isim geçişiyle revizyonu ayrıca yapılabilir.

### 17.2 Mızrak — sabit yönlü doğrusal delme

- Kule yerleştirilirken **yön (ör. 4 ana grid yönü)** seçilir. Etkin menzil bu yönde düz bir ışın/kulvar şeklinde gösterilir.
- Kule **dönemeçten sonra otomatik kıvrılıp düşmana yönelmez**. Doğrultusunda gerçekten bulunan ilk düşmana isabet eder; ardından aynı ışın üzerinde sonraki geçerli düşmanları daha az hasarla delebilir.
- **Konumlandırma çok önemlidir:** Düz yol boyunca kule kurmak veya köşenin uygun tarafına koymak gerçek avantaj sağlar. Yanlış baktığı tarafta isabet edecek hedef yoksa bekler.
- Kule/rün saldırıları mevcut yığın/işaret sahipliğini ve olay bütçesini korur. Çizgiyi delerek vuran saldırının her isabeti geçerli hedef olayıdır, fakat tek global proc kotası sınırsız çoğalmaz.
- Yerleştirme/taşıma sırasında doğru yöndeki menzil çizgisi ve ulaşılabilir yol hücreleri açıkça önizlenir. Bu bir kontrol zorluğu değil, anlamlı stratejik seçimdir.

### 17.3 Çift Darbe — art arda iki atış

- Tek saldırı döngüsünde **iki ayrı, daha zayıf isabet** çıkar; ikincisi kısa gecikmeyle gider. Toplam baz hasar tek atışlı kuleyle eşit veya dengeye yakın tutulur.
- İlk hedef ölürse ikinci atış aynı menzilde uygun başka hedefe geçebilir. Varsayılan olarak tek hedefi iki kez vurur; yapay ikinci hedef zorunluluğu yoktur.
- Gerçekten iki isabet olduğu için **stack uygulama fırsatı** artabilir. On-hit etkiler ve mana üretimi genel işlem bütçesini/ICD'yi korur; iki isabet = ücretsiz iki kat mana değildir.
- Kristal biriktirme, Zaman Borcu ve işaret uygulama ile farklı çalışır; bu fark hasar miktarından daha önemlidir.

### 17.4 Kadans — güçlü ve hızlı saldırı fazları

- Kule **iki faz** arasında döner: örneğin *3 ağır/güçlü ve nispeten yavaş atış*, ardından *4 hızlı/hafif atış*. Faz bitince döngü başa döner.
- Oyuncu hızlı fazı yoğun orduya, ağır fazı boss'a denk getirebilir. Uygun hedef yokken faz sayacının boşa akıp akmaması ayrıca seçilir; ilk öneri **yalnız başarılı saldırılar fazı ilerletsin**.
- Bu sınıf basitçe sürekli +%30 DPS değildir: farklı fazlar yığın/birikim eşiği ile gecikmeli etkilerde avantaj sağlar.
- Save/load fazı korur. Fazın animasyonu ve dünya üstü küçük ritim göstergesi yeterlidir; yeni büyük UI paneli gerekmez.

### 17.5 Çatallanma — ikinci hedefe kısa yönlendirme

**Tercih edilen çözüm: Hafif yönlendirme + sınırlı konum etkisi.** Tam otomatik sınırsız sekme yaparsak Yaylım/Sekme pasifinin kopyası olur; tamamen doğrultusuz bırakıp Mızrak kadar katı yaparsak da iki sınıf örtüşür.

- İlk atış normal menzil ve hedefleme kuralıyla bir düşmana değer. **İsabet ettikten sonra** kısa mesafede/ön yarım konide bulunan ikinci geçerli düşmana küçük takip saldırısı ayrılır.
- İkinci hedef otomatik seçilir; oyuncu manuel hedef göstermeye zorlanmaz. Ancak ikincil menzil sınırlı olduğu için kule **köşe veya yoğun yol bölgesi yakınında** daha verimlidir.
- Aynı hedef ikinci kez otomatik vurulmaz; ikinci uygun hedef yoksa takip saldırısı oluşmaz. Bir takip saldırısı başka takip saldırısını doğurmaz.
- **Mızrak:** düz çizgiyi korur, hedeflerin hizalanmasına bağımlı. **Çatallanma:** ilk isabetten sonra bir kere yön değiştirebilir; yakın ikinci düşmana bağımlı.

### 17.6 Hâle — çevresel aura (üç şeritle uyumlu)

- Kulenin dünya koordinatları çevresinde belirli yarıçap içinde kalan **geçerli yol hücreleri** belirlenir. Yolu takip ederek sonsuza ulaşmaz; kule merkezinden gerçek mesafe ölçülür.
- O hücrelerde bulunan düşmanlara düzenli **aura tiklerinde** takılı rünün etkisi uygulanır. Her görsel karede ayrı attack event yoktur; örnek tik `0,75–1,0 sim sn` ölçüme açıktır.
- Aynı yol karosunun üç düşman şeridi kapsanır. İki farklı yol segmenti kulenin çevresinden geçiyorsa ikisine de ulaşabilir; böylece köşede güçlüdür.
- **Buz/zehir/ateş:** ilgili gerçek stack veya durum tikleri uygular; §5 decay ile birlikte çalışır. **Kristal/Ruh:** düşman üzerindeki birikim/mark uygun tikte uygulanabilir. **Mana:** gerçek hasar veya oyun izinli dönüşüm üzerinden gelir üretir; sırf auranın varlığı için sınırsız mana vermez.
- **Tuzak rünleriyle:** Hâle aynı anda sınırsız trap yağdırmaz; aura kapsama alanındaki uygun yol hücrelerine, rünün **kurma aralığı ve aktif tuzak sınırı** kadar tuzak yerleştirir. Bu, rün ve sınıfı birlikte oynatır.
- Hâle çevresel **sürekli kule etkisidir**, yere döşenen **kalıcı alan** ile aynı şey değildir. Alan nesnesi yaratılması ancak rün payload'ı bunu söylüyorsa olur.

### 17.7 Rün × kule etkileşiminin ortak kuralı

| Rün yaklaşımı | Mızrak | Çift Darbe | Kadans | Çatallanma | Hâle |
|---|---|---|---|---|---|
| Düşmanda biriken Kristal | Doğrultudaki birçok düşmanda birikim | İki isabetle hızlı birikim | Güçlü/hızlı fazlara göre birikim | Yakın iki ayrı düşmana birikim | Aura tikleriyle içindeki düşmanlarda birikim |
| Ruh/Buz İşareti | Çizgideki hedeflere işaret | İkinci gerçek vuruşta uygun işaret yenileme | Faz zamanlamasında işaret | İki ayrı düşmana işaret | Aura içindeki geçerli hedeflere işaret, ICD ile |
| Tuzak rünü (Pusu vb.) | Yönündeki uygun yol hücresine tuzak kurar | Sırayla iki zayıf/az ömürlü tuzak (kurma kotasıyla) | Fazına göre hızlı/sert tuzak kurar | İlk hücre + yakın ikinci uygun hücre | Alanındaki uygun yol hücrelerine limitli tuzak kurar |
| Normal isabet rünü | Düz çizgide deler | İki zayıf atış | Fazlı atış | Takip hedefi | Periyodik aura etkisi |

Bu tablo **uyumluluk hedefidir**, onaylı sayısal katsayı listesi değildir. Amaç “Pusu sadece Kapan'a takılır, Ruh sadece Hâle'ye takılır” gibi sert yasaklar üretmemek. İşlevsiz kombinasyonlar sessiz bırakılmaz, basit uyarlama tooltip'te açıklanır.

## 18. Kule gövdesi nadirliği: bütün dağılımın kalıcı gelişimi

### 18.1 Başlangıç kuralı ve örnek ilerleme

**Legendary kule gövdesinin doğal mağaza/paket/ödül düşme olasılığı başlangıçta kesin `%0`.** Lütuf Ağacı'nda daha sonra açıldığında oran pozitif olur. Araştırma yalnız Legendary'yi değil **Common/Uncommon/Rare/Epic olasılıklarını da kademeli değiştirir.** Bu bölüm *gelecekteki kalıcı ilerleme için veri tablosudur*; bu sürümde skill tree ekranı yapılmaz.

| Aşama | Common | Uncommon | Rare | Epic | Legendary |
|---|---:|---:|---:|---:|---:|
| **Başlangıç** | **%60** | %25 | %12 | %3 | **%0** |
| İlk nadirlik lütfu | %54 | %27 | %14 | %5 | **%0** |
| Legendary havuzu açılmış | %48 | %28 | %17 | %6 | **%1** |
| İleri lütuf | %42 | %29 | %19 | %8 | **%2** |

**100 birimlik görsel örnek (her blok ≈ %5):**

```text
Başlangıç   CCCCCCCCCCCC UUUUU RRR E          L yok
İlk lütuf   CCCCCCCCCCC  UUUUU RRRE          L yok
Legendary   CCCCCCCCCC   UUUUUU RRR E       L %1
İleri       CCCCCCCC     UUUUUU RRRR EE     L %2

C Common · U Uncommon · R Rare · E Epic · L Legendary
(Not: bloklar yaklaşık, kesin oranlar üstteki tabloda.)
```

- Dağılım **ilk rastgele gövde üretildiği yerde** tek kez uygulanır. Kule mağazası, kule paketi, boss gövde ödülü gibi kaynaklar aynı kilitli nadirlik kurallarını kullanır; kaynak bazlı sapmalar ayrıca açıklanır.
- **Kader/artefakt/nadirlik lütfu** dağılımı değiştiriyorsa tek merkezde yeniden ağırlıklandırır. Legendary henüz açılmadıysa hiçbir ek Rare/Epic ağırlığı onu pozitif yapmaz; kilit açıldığında farklıdır.
- **Ebedî Nöbet istisnası:** Himaye bir **üretilmiş gövdeyi +1 nadirlik dönüştürebilir**, örneğin Epic→Legendary; bu, sıfır olan **doğal drop oranını** değiştirmez. Legendary→Kıdemli de bu himayenin özel mekanizmasıdır. Bunun dışında atlama yolları ayrı onay ister.
- **Kıdemli, rastgele sandık/mağaza nadirliği değildir.** Yalnız Ebedî Nöbet gibi özel ilerleme mekanizmaları üzerinden oluşur. Normal kule olasılık tablosuna altın üstü yeni bir satır eklenmez.
- Tüm oranlar **örnek denge sayıları**. Gövde ekonomisi, teklif sıklığı ve üç harita boyunca toplanan kulelerle bot testi yapılmadan sabitlenmez.

### 18.2 Sınıf erişimi / kule havuzu

Mevcut **6 sınıfın** oyun içinde çalıştığı kabul edilir. Yeni **5 sınıf** için önerilen erişim sırası sonraki Lütuf Ağacı aşamasında belirlenecek. Şimdilik tüm yeni sınıflar bir **genişleme havuzu**, mevcut altı sınıfı silme/yeniden kilitleme kararı **yok**. Böylece sonradan yeni sınıflar eklenince kalıcı açılım anlamlı olur ama ilk oyunun temel sistemleri eksik hissettirilmez.

## 19. Kutsal Eser genişlemesi: ilk 18'e dört yeni eser

Aşağıdaki eserler §4'teki 18 eserlik kataloğa **eklenir**; önceki 18'in etkileri bu turda değiştirilmez. Böylece şu anki **tasarım havuzu 22 eserdir (4 Common + 8 Rare + 5 Epic + 5 Legendary)**. (Rare: önceki 5 + 3; Epic: önceki 4 + 1.) Yeni eserlerin değerleri ölçülecek taslaktır.

| ID / adı | Nadirlik | Kısa oyuncu açıklaması | Gerçek işleyiş |
|---|---|---|---|
| **R06 İkinci Nefes** | Rare | "Her kamp bossundan sonra kale biraz iyileşir." | Yalnız **bossun geçerli, tek seferlik yenilgisi** sonrasında mevcut/azami can sınırı içinde iyileşme. Tamir sayısı dengeye bağlı; aynı boss/yeniden yükleme ile çift iyileşme yok. |
| **R07 Ortak Hedef** | Rare | "İki farklı kule aynı düşmana vurursa ikinci kule daha güçlü vurur." | Kısa bir zaman penceresinde ilk kule `owner A`, ikinci farklı kule `owner B` ise **ikinci kulenin isabetine** küçük hasar bonusu. Tek kule iki kez vurarak tetiklemez; hızlı proc ve summon suistimali için ICD/üst sınır. |
| **R08 Kutsal Pazarlık** | Rare | "Her tüccardaki ilk paket bir ek seçenek sunar." | **Sadece kale tüccarında değil, bütün tüccarlarda**: o tüccar örneğinden ilgili harita ziyaretindeki **ilk paket teklifinde** +1 seçim alternatifi. Ayrı tüccarların her biri hakkını verir. Yeniden katma/refresh/aynı tüccarı tekrar açma ücretsiz hak çoğaltmaz. Tüccarın envanterinde paket yoksa sahte paket oluşturmaz. |
| **E05 Son Kıvılcım** | Epic | "Bir düşmandaki son gerçek durum yığını söndüğünde o etkiyi son uygulayan kulenin atış beklemesi sıfırlanır." | **Doğal decay ile bir status ailesinin `actual_stacks` değeri 1→0 inerse** son gerçek uygulayıcı kule bulunur; hâlâ mevcutsa **o kulenin normal saldırı cooldown'u sıfırlanır**. Hedefin ölümü, lanet temizleme, sahte etkili yığın, buff'un yeniden hesaplanması bu hakkı vermez. Aynı düşman+status için bir kez ve kule başına kısa koruma aralığı; reset yeni sınırsız reset zincirine dönüşmez. |

**Neden Son Kıvılcım Epic?** Doğru kurulmuş stack/decay build'iyle kule saldırı ritmini sıfırlamak sıradan bir Rare hasar bonusundan çok daha güçlüdür. Son yığın doğal olarak yok olmalı; status'u sürekli 1→0 yapmaya yönelik suistimal, tek hedef/tek aile ve kule ICD'siyle sınırlandırılır. Güçlü bir kombo olduğunda tamamen iptal edilmez.

**Listeden çıkarılan aday:** **Kader Dokuyucu** bu genişlemeye alınmaz; durum aktarımı yapan mevcut etki ve **Ölümün Mirası** ile rolü fazla benzeşiyor. Geçmişte anılan Savaş Korosu, İlahi Tekrar, Tanrıların Korosu gibi fikirler de **bu tur onaylı 22'lik havuzun parçası değildir**; ileride ayrıca değerlendirilebilir.

**Artefaktların kilit durumu:** Bu sürümde yeni ağaç yapılmaz. İleride bazı rünler/kuleler/eserler Lütuf Ağacı'yla açılabilir; **hangi 22 eserin kilitli olacağı henüz nihai karar değil**. Aynı eserin oyunda hem açık hem gizli kopyası bulunmaz.

## 20. Keşif yapısı genişlemesi: üçlü feda/dönüştürme ocakları

**Mevcut §8'deki beş yapı korunur.** Gelecekteki biyomlarda küçük farklı görseller kullanılabilir. Yeni yapı türleri şimdilik **Lütuf Ağacı'na kilitlenmez**; gerçek dünya tohumu/POI havuzuyla bulunur. Her yapı kimliklidir; Seraph kuralları §7'ye göre çalışabilir, ancak eşya tüketimi olan ocaklarda §20.4'teki güvence geçerlidir.

### 20.1 Yıkık Demirhane — 3 aynı nadirlik kule → 1 üst nadirlik kule

**Oyuncu açıklaması:** *"Aynı nadirlikte üç kule gövdesi feda et. Bir üst nadirlikte yeni bir gövde kazan."*

- Üç ayrı, oyuncuya ait **kule gövdesi** gerekir. **Nadirlikleri aynı** olmalı; **sınıfları aynı olmak zorunda değil**. Gövdeler satın alınmış/enventerdeki gerçek öğelerdir; hayali kopya kabul edilmez.
- Çıktı **tam olarak bir adet** ve **bir basamak üst nadirlikte** gövdedir: Common→Uncommon, Uncommon→Rare, Rare→Epic, Epic→Legendary (**Legendary açık ise**).
- **Legendary→Kıdemli dönüşümü YOK**. Legendary gövdeler bu yapıya kurban verilemez. Kıdemli, normal forge dönüşümü ile üretilmez.
- Legendary havuzu kalıcı ilerlemede henüz açılmadıysa Epic→Legendary işlemi de kilitlidir; Legendary doğal doğmama kuralı arkadan delinmez. Ebedî Nöbet'in kendi +1 dönüşümü ayrı istisnadır.
- Çıktının sınıfı, oyuncunun açmış olduğu normal kule sınıfı havuzundan **rastgele** seçilir; bu rastgelelik dönüşüm başlamadan önce açıkça söylenir. **Çıktı nadirliği garantilidir, sınıfı değildir.** İleride sınıf seçmeli varyant eklenebilir; ilk sürüm için zorunlu değil.
- Aktif kuledeki rün/pasiflerin kazara silinmemesi için **yalnız çıkarılabilir/depolanan boş gövdeler** kabul edilir. Yerleştirilmiş/işleyen kuleyi doğrudan feda etmek yok; oyuncu önce normal güvenli toplama/sökme akışını kullanır.
- Üç girdiyi silme ve çıktı ekleme **atomik** olmalı. Kapasite sorunu varsa üçü de korunur. Normal kule gövdesi yükseltme menüsü yaratılmaz; bu **tek POI işlemi**dir.

### 20.2 Rün Ocağı — 3 aynı derecede normal rün → 1 üst derece normal rün

**Oyuncu açıklaması:** *"Aynı derecede üç normal rün feda et. Bir üst derece rastgele normal rün kazan."*

- Normal rünlerin kademesi **G1–G5**'tir; **Common/Rare/Legendary kule gövdesi nadirliğiyle karıştırılmaz**.
- Üç **aynı G derecesinde** rün verilir, **aileleri farklı olabilir**. Çıktı tek normal rün ve `G+1` olur: G1→G2, G2→G3, G3→G4, G4→G5. **G5→G6 yok**.
- Rün ailesi, oyuncunun **açık rün aileleri havuzundan** rastgele gelir. Üç farklı istenmeyen rünü daha iyi dereceye çevirme yolu olduğu için mevcut **aynı aile/kademe standart birleştirmesinin birebir kopyası değildir**.
- Aşılı rünlerin ağaç içeriği sessizce yok edilmez; ilk sürümde yalnız **kök, aşısız, depodaki normal rünler** girdi olabilir. İleri sürümde aşılı rünün güvenli atomik sökümü ayrıca tasarlanabilir.
- Seraph veya başka ödül tekrarları, 3 girdiyle birden fazla ücretsiz G5 üretmez; ücret/girdi muhasebesi açık olmalı.

### 20.3 Pasif Rün Ocağı — 3 aynı kademe pasif → 1 üst kademe pasif

**Oyuncu açıklaması:** *"Aynı kademede üç pasif rün feda et. Bir üst kademe rastgele pasif kazan."*

- Pasifler **T1–T5** derece kullanır. Üç giriş aynı T seviyesindedir; türleri farklı olabilir.
- Sonuç tek **T+1** pasiftir; **T5 bu yapıda yükselmez**. Çıktı türü açık pasif aileleri arasından rastgele belirlenir.
- Pasifler deterministik kademe değerleriyle gelir; bu yapı pasiflere rastgele hasar zarı eklemez.
- Takılı pasifler doğrudan feda edilmez; envanterde bulunur, dolu envanterde işlem atomik yapılır.

### 20.4 Bu üç yapı için Seraph + kayıt kuralı

Seraph §7'deki %50 kayıp / %50 çift ödül kuralı bu POI'lerde **kaynak suistimali üretmemeli**:

- Seraph sonucu **feda edilmeden önce** açıklığa kavuşur. %50 olasılıkla yapı çöker, eşya **verilmez/kaybedilmez**; %50 başarıda oyuncu **tek 3'lü feda işlemi yaparak iki ayrı üst derece çıktı** kazanabilir. Bu özel varyant çok güçlü olduğu için **dengeleme hipotezidir** ve normal 3→1 garantisini bozmaz.
- İşlemi onayladıktan sonra save/load tekrar %50 zar attırmaz. Feda ve ödüller tek transaction; ara aşamada kapanma veri kaybı üretmez.
- Seraph sonuçları, açılmamış Legendary/kapalı rün ailelerini gizlice vermez; ürün havuzu normal filtrelerinden geçer. Kıdemli yine çıkmaz.

### 20.5 Önceden önerilen diğer küçük yapı tipleri — korunan adaylar

| Yapı | İlgili karar | Neden keşfe değer? |
|---|---|---|
| **Unutulmuş Arşiv** | Üç normal rün teklifinden birini seç; mana karşılığı bir kez yenile | Rün tipi seçme fırsatı; **Rün Ocağı'ndaki G yükseltmeden farklı** |
| **Harap Gözetleme Kulesi** | Etkileşildiğinde kulenin yakın çevresindeki sis açılır | Başlangıçta bedava gösterilmez; ancak bulununca keşif bilgisi ödülü |
| **Ruh Çeşmesi** | Kale canı, mana veya lanet temizleme arasında tek seçim | Duruma göre iyileştirme; aynı anda hepsini almaz |
| **Eski Savaş Meydanı** | Sonraki kampın tehlikesini artır ve ek ödül al ya da küçük güvenli ganimeti seç | Bilinçli risk karşılığı ödül |
| **Kader Aynası** | Bir Kutsal Eser'i feda ederek aynı nadirlikte üç yeni eserden birini seç | Build yenileme; Legendary kilidini otomatik aşmaz |
| **Mühürlü Mahzen** | Birkaç rünü feda edip tek rastgele daha değerli ödül aç | Kumar ve kaynak dönüşümü; standart rün birleştirme değildir |

**Yapı sayısı:** v1'deki 5 çekirdek + **Yıkık Demirhane, Rün Ocağı, Pasif Rün Ocağı** + bu tablodaki 6 küçük yapı adayı = **14 potansiyel yapı tipi**. Bu sayı tek bir haritada 14 yapının tamamı çıkacak demek değildir. Türlerin spawn ağırlığı/biome görselleri ayrı ayarlanır. Kullanıcı henüz bütün adayları onaylamadığı için altı yapı **aday** olarak işaretlidir.

### 20.6 Yapı bilgi havuzu ve boss sonrası keşif

- §2.2 kamp bossu keşif seçimleri ve §8.1 Göçebe Kabile **harita tohumunda gerçekten oluşmuş mevcut `poi_id` havuzunu** okur; yeni 3+6 aday tür de ancak **o haritada spawn edilmişlerse** listede görünebilir.
- Aynı isimden iki farklı POI varsa her biri farklı kimliktir; tamamlanmış olan yeniden bilgi olarak satılmaz. Bilgisi açılmış fakat ziyaret edilmemiş yapı doğru şekilde işaretlenir.
- Dünya başlangıcında ücretsiz POI konumu gösterilmez. **Harap Gözetleme Kulesi** kendi bulunduğunda verdiği görme ödülüdür; yeni bir bedava başlangıç işareti yaratmaz.
- Biyomlara özel küçük model/dekorasyon olabilir; **yapı tipi Lütuf Ağacı'na bağlanmaz**.

## 21. Nadirlik, içerik ve kalıcı ilerleme ilişkisi — ağaç tasarlamadan

Bu sürümün amacı ağacın UI/düğüm/maliyetlerini üretmek değil, ileride hangi **içerik ailelerinin açılabilir** olduğunu ayırmak.

| İçerik | Şimdiki durum / ilerideki karar |
|---|---|
| **Mevcut 13 rün ailesi** | Mevcut oyuncu deneyimi incelenerek bir kısmı başlangıç havuzunda, bir kısmı ileride açık havuzda olabilir; **bu tur hangisinin kilitleneceği kesinleşmedi**. |
| **Zaman, Kristal, Ruh; Pusu/Diken/Eşik** | Yeni içerik önerileri. Oyuna girince bir bölümünün kalıcı ilerlemeyle açılması uygun; tam sıralama daha sonra. **Rüzgâr iptal**. |
| **Mevcut 6 kule sınıfı** | Çalışan temel altılı korunur. Başlangıçta bunları yeniden kilitleme kararı henüz yok. |
| **Yeni 5 kule sınıfı** | Mızrak, Çift Darbe, Kadans, Çatallanma, Hâle gelecekte açılabilir. Ortak kullanımlı bütün rün desteği gerekli. |
| **Kule gövdesi nadirliği** | Legendary doğal teklif **%0** başlar. Kümülatif lütuflar tüm dağılımı iyileştirir (§18). **Bu, yalnız Legendary bonusu değildir.** |
| **18 + 4 Kutsal Eser** | Havuz 22; bazıları ileride kilitlenebilir. Tam kilit listesi henüz belirlenmedi. |
| **Keşif yapıları** | **Ağaçta yok**. 5 çekirdek + 3 feda ocağı + 6 aday POI başlangıçta dünya içerik havuzunda bulunabilir. |
| **Lütuf Ağacı** | Tek ortak merkez ve ortak kaynak daha sonraki ayrı tasarım. **Bu belgede gerçek skill tree eklenmez.** |

**Tasarım riski:** Rün ailesi/artefakt/kule sınıfı havuzu açıldıkça rastgele teklifler genişler. Gelecekte sınırlı ağırlık/öncelik hakkı ayrı incelenebilir; bu ek pakette bedava yeni seçici veya ikinci başlangıç sistemi yaratılmaz.

## 22. Yeni mekanikler için uygulama/QA kabul koşulları

### 22.1 Savaş ve etkiler

- [ ] Kristal stack yalnız **düşmanda** tutuluyor. Düşman ölünce **tek** kök şarapnel doğuyor; trap/ground field yaratmıyor. Üç şeritli dalgada doğru hedefleri buluyor.
- [ ] Zaman Borcu ek isabetlerle büyüyor; normal atk/per-tick ile saat sonsuza uzamıyor; tek sürede bir kez patlıyor ve kayıtta korunuyor.
- [ ] Ruh işaretli gerçek düşman ölünce dost minyon çıkıyor; minyon düşmanlara saldırıyor; minyon ölümü aynı işareti spam'lemiyor.
- [ ] Buz işareti gerçek donmada komşu yol indeksi/üç şeritteki hedefleri dondurabiliyor; yayılma ikinci nesil donma zincirini otomatik üretmiyor.
- [ ] Pusu/Eşik tipi mayın düşman gelmeden **aktif dalgada öne** yerleştiriliyor, girişte tek kez tetikleniyor. Diken tipi süreli trap, uygun temas tiklerinde gerçek stack veriyor.
- [ ] Tuzaklar gizli/keşfedilmemiş/yol dışı karo üzerine kendiliğinden yerleşmiyor. Düşman/kule sahibi/kimlik/süre/kota kayıtta korunuyor.
- [ ] Tüm rünlerle 11 kule sınıfının hedefleme sonucu **anlaşılır ve fonksiyonel**; seçilen kule sınıfı için yetenek tamamen boşa gitmiyor. Per-attack ve per-aura olay bütçesi korunuyor.

### 22.2 Kule pozisyonu ve nadirlik

- [ ] Mızrak sabit doğrultuda deliyor, **köşede otomatik dönmüyor**; yerleştirme önizlemesi gerçek vuruş çizgisiyle birebir.
- [ ] Çatallanma ilk hedeften sonra yalnız bir yakın **farklı** ikinci hedefi izliyor; sonsuz seek/sekme yok. Pozisyon önemini koruyor.
- [ ] Çift Darbe iki ayrı zayıf isabet üretiyor ama bedava iki kat mana üretmiyor; Kadans fazı save/load'da korunuyor.
- [ ] Hâle, gerçek dünya mesafesi içindeki yol karolarındaki üç şeridi periyodik etkiliyor; her kare yeni hit veya sınırsız mana oluşturmuyor.
- [ ] Legendary gövdenin açılmadan önceki doğal şansı **%0**; Common/Uncommon/Rare/Epic oranları diğer lütuf aşamalarında gerçekten değişiyor; her aşama toplamı **%100**.
- [ ] Ebedî Nöbet'in +1 dönüşümüyle elde edilen Legendary doğal %0 kuralına gizlice yeni drop üretmiyor; Kıdemli yalnız uygun özel yolla doğuyor.

### 22.3 Kutsal Eser ve POI

- [ ] Son Kıvılcım sadece **son gerçek stack doğal decay ile sıfıra indiğinde**, uygun son sahibin normal atk cooldown'unu sıfırlıyor; ölüm veya Ortak Yazgı sahte stack'i tetiklemiyor.
- [ ] Kutsal Pazarlık her ayrı tüccarda ilk paket teklifini +1 seçenekle güçlendiriyor; tekrar açma/yer değiştirme/refresh hakkı aynı POI'yi çift kullanmıyor.
- [ ] İkinci Nefes kamp bossu başına tek can iyileştiriyor; Ortak Hedef en az iki farklı kule gerektiriyor.
- [ ] Yıkık Demirhane 3 eşit nadirlik gövde → 1 üst gövde; Legendary→Kıdemli yok ve kilitli Legendary atlanmıyor.
- [ ] Rün Ocağı G1–G4 x3 eşit kademeyi 1 üst G'ye, Pasif Ocağı T1–T4 x3'ü 1 üst T'ye çeviriyor; G6/T6 yok; farklı tür input kabul ediliyor.
- [ ] Fedalarda envanterde bulunan üç gerçek öğe tek atomik işlemde tüketiliyor; save/load exploit, eşyaların silinmesi veya aktif kuleden gizli sökme yok.
- [ ] Seraph %50 başarısında iki çıktının stok/kapasite ve özel nadirlik kontrolleri korunuyor; %50 kaybolmada fedalık eşyalar oyuncuda kalıyor.
- [ ] Göçebe Kabile ve boss sonrası seçim yalnız haritada **zaten var olan**, gizli POI'leri gösteriyor. Yapı türleri Lütuf Ağacı'na kilitlenmiyor.

### 22.4 Denge ve performans

- [ ] Yeni sınıf × yeni rün test matrisi: **5 yeni kule × 6 önerilen yeni rün ailesi** artı seçilmiş eski aileler; Godot/Python tetik paritesi.
- [ ] Aktif tuzak + Hâle + 3 şeritli yoğun hücum + Kırık Lejyon (üç minyon) birlikte GPU/iGPU yükünde ayrı ayrı ölçülüyor.
- [ ] Kristal death splash, Ruh mark death summon, Buz mark freeze spread, Son Kıvılcım cooldown reset etkileşimleri olay bütçesine uyuyor; loop/gizli ekstra mana yok.
- [ ] Mevcut AP dengeleme tamamlanmadan yeni rünlerin hasar/kule hızını rastgele rakamlarla eski sisteme ezme yok; testte **mekanik çalışıyor mu** ve **oyun eğlenceli hissediyor mu** ayrılıyor.

## 23. v2 karar özeti

| Konu | Son uygulama hedefi |
|---|---|
| Rüzgâr | **Çıkarıldı**; yerine Pusu/Diken/Eşik türlerinde önceden yol döşeme yaklaşımı |
| Kristal | **Düşman üstünde stack**; ölümde şarapnel; tuzak olarak kullanılmaz |
| Ruh ve Buz İşareti | Ruh ölümde dost ruh çağırır; buz donmada komşu düşmanları dondurur; mark başına tek tetik |
| Zaman | Gecikmeli, biriken Zaman Borcu patlaması |
| Yeni kuleler | **Mızrak, Çift Darbe, Kadans, Çatallanma, Hâle** — mevcut altı sınıfın üstüne beş ek; hepsi bütün rünlerle kullanılabilir |
| Delici ve Çatal farkı | Delici sabit yön/doğrusal, Çatal bir isabetten sonra kısa menzilli **tek** yönlendirmeli takip |
| Nadirlik | Legendary doğal %0 başlangıç; kalıcı ilerleme **tüm rarity oranlarını** iyileştirir; Kıdemli rastgele drop değil |
| Eserler | **İkinci Nefes, Ortak Hedef, Kutsal Pazarlık (her tüccar), Son Kıvılcım (cooldown reset)** eklendi; **Kader Dokuyucu çıkarıldı** |
| Yıkık Demirhane | Aynı nadirlikten 3 kule gövdesi → 1 üst nadirlikte yeni kule; Kıdemli üretilemez |
| Rün/Pasif Ocağı | Üç eşit G/T kademeli, farklı türde olabilen girdiler → bir üst derece rastgele çıktı |
| Skill tree | Şimdi uygulanmaz; ileride tek ortak Lütuf Ağacı olarak düşünülür |
| Yapılar | **Skill tree'ye kilitli değil**, küçük harita POI'leri olarak çeşitlenir |

**v2'nin tasarım ilkesi:** Basit karar, görünür sonuç, pozisyonun önemli olduğu kule sınıfları, şaşırtıcı ama anlaşılır rün/artefakt kombinasyonları. Yeni mekanikler son haliyle uygulandı denebilmesi için ilgili save/migrasyon, Godot–Python paritesi, savaş/eşya/POI testleri ve gerçek koşu değerlendirmeleri gerekir.


# RuneCraft — Lütuf Ağacı, Uzmanlık Ağı ve Kutsal Rün Parçası

> **GAME DESIGN DOCUMENT · Sürüm 1.1 · 20 Kasım 2026** (v1.0: 19 Kasım 2026)  
> **Durum:** Onaylı tasarım. Uygulanan: veri + doğrulama (F1), kalıcı hesap + KRP cüzdanı (F2), KRP ödülleri (F3). Denge değerleri ölçülmedi (F8).  
> **Amaç:** Godot 4.x ekibine direkt uygulanabilecek iki büyük ağaç, tek kalıcı currency, ekonomi, bağlantı kuralları, data modeli, UI ve test tasarımı vermek.


> **Katalog kapsamı (v1.1):** Lütuf Ağacı **143 düğüm** (GDD v1'in 139 düğümü + v1.1'de eklenen 4: DR23 Mana, DR24 Volkan, DT20 Hasat, DT21 Bozucu); tam tamamlanma maliyeti **178 KRP** (v1: 183; başlangıçtan açık 6 düğüm −9, eklenen 4 düğüm +4). Uzmanlık Ağı **202 düğüm**, teorik tam maliyet **357 puan**, hesap tavanı **48 puan**. Her oyuncu tüm Lütuf + 48 kapasite için toplam **226 KRP** harcar. Düğüm durumları ve gerçek içerik eşlemesi: `data/meta/meta_registry_v1.json` (üretici `tools/meta/build_registry.py`).

### v1.1 revizyonu (kullanıcı, 20 Kasım 2026)

- **Para birimi kesinleşti:** Türkçe **Kutsal Rün Parçası (KRP)**, İngilizce *Holy Rune Piece (HRP)*, kod kimliği **`hrp`**. Kamp bossları ve yapı ödül havuzlarından kazanılır; iki ağacın ortak kaynağıdır. Kutsal Rün Taşı (keşif yapısı) ayrı içeriktir, adı değişmez.
- **Gelecek içerik silinmez, yeri ayrılır:** her düğümün `implementation_status` değeri vardır — `available` (içerik oyunda var), `start_open` (başlangıçtan açık, bedelsiz), `scheduled` (bu planın fazlarında yapılacak sistem/efekt), `planned` (henüz oyunda olmayan içerik: satın alınamaz, sahte işlev üretilmez, kilitli/“Yakında” görünür). Hazır olmayan bir önkoşul, hazır düğümlere ulaşmayı **engellemez** (atlanır); içerik gelince yalnız tanım + efekt eklenip düğüm etkinleşir, önceden alınmış düğümler geri kilitlenmez.
- **Başlangıç kilitleri:** rün ve gövdede **G1–G3 açık**; G4/G5 Lütuf'tan (DR13/DR14, DT10/DT11). Rare ve epic gövde erişimi açık kalır. DR11, DR12, DT08, DT09, DT12, DT13 bedelsiz `start_open` temeldir; yerleri ve bağları korunur. Crafting V3 ve başlangıçtaki tek aşı aynen.
- **Gerçek kimlik eşleme:** 13 rün ailesi, 14 gövde, 27 eser, 5 yapı, 4 tüccar türü gerçek oyun kimlikleriyle eşlenir; karşılığı olmayan tasarım (Rüzgâr, Gölge, Alan Mühürleri, yeni gövde sınıfları dışındakiler, yeni POI'ler, katalizörler, eser aileleri, endgame) `planned` kalır ve başka içerikle ikame edilmez.
- **Hücum Et:** ×2 kamp ödülü kuralı (KRP dahil) tasarımda korunur; mekanik sonraki aşamada uygulanır.
- **Kodlama standardı (proje geneli):** kod, değişken, JSON anahtarı, kimlik, tag ve teknik adların hepsi İngilizcedir (`hrp`, `cost_hrp`, `wallet.hrp`, `grace_owned`, `spec_capacity` …). Oyuncuya görünen metin EN/TR yerelleştirmesinden gelir.
- **Geliştirme muafiyeti (merkezi kural, `data/meta/meta_rules_v1.json` → `policy`):** 143 Lütuf ve 202 Uzmanlık düğümünün konumu, kimliği, bağı ve nihai önkoşulları korunur. `channel = development` iken uygulanmamış (`planned` / yayımlanmamış `scheduled`) bir ara önkoşul atlanır; atlama canlı hesaplanır, nedeniyle loglanır, ebeveyni “sahip olunmuş” yazmaz ve düğümü bedava yapmaz (KRP yine ödenir). `channel = release` her önkoşulu tam denetler; doğrulayıcı bugün release'te bekleyen 24 düğümü listeler. Developer Mode / testlerin ayrı **geliştirici katmanı** hazır bir düğümü (G5 gibi) deneyim şartı, bedel ve önkoşul olmadan yalnız o oturum için etkinleştirebilir; hesaba hiçbir kalıcı unlock veya ücretsiz satın alma yazmaz. `planned` düğüm hiçbir yoldan satılmaz ve sahte işlev sunmaz. Her düğüm için ayrı istisna yazılmaz.
- **Grade ilerlemesi:** G1–G3 başlangıçta açık; G4/G5 Lütuf'tan, KRP + hesap genelinde birikmiş deneyim şartıyla. Rün G4 (DR13): başlangıç dışı en az bir rün ailesini savaşta kullanmak. Rün G5 (DR14): en az üç farklı aileyi savaşta kullanmak + farklı aileler arasında başarılı bir craft. Kule G4 (DT10): üç farklı gövdeyi savaşta kullanmak + üç kamp bossu. Kule G5 (DT11): beş farklı gövde + sekiz kamp bossu. Ağaçtaki bağlar korunur (DR06, DF18, DT04, DT07 çizimde bağ olarak kalır) ama belirli bir aile/gövde satın almak veya henüz olmayan bir katalizörü bitirmek şart değildir. Şartlar mevcut oyun telemetrisiyle (dalga hasarı, craft, kamp) ölçülür.
- **POI KRP kartı:** yapının kendi seçenekleri aynen kalır, KRP kartı yanlarına **eklenen bir alternatiftir** (gizli ek para yok). Kartı almak o yapının kendi seçiminin tükettiğini tüketir. Sunulan kartı reddetmek başarısız drop sayılmaz.

## 0. Terminoloji ve değiştirilemez kararlar

- **Kalıcı currency:** **Kutsal Rün Parçası** (KRP; İngilizce *Holy Rune Piece*, HRP; kod kimliği `hrp`). Ad kullanıcı tarafından kesinleştirildi (20 Kasım 2026). **Kutsal Rün Taşı** ise halihazırdaki ayrı bir **harita keşif yapısıdır**; bunları aynı nesne sanma.
- **Kalıcı içerik ağacı:** **Lütuf Ağacı**. Nihayetinde tamamı açılabilir; bu ağacın node'ları içerik, tarif, erişim veya seçenek açar; anlamsız +%2 hasar düğümleri içermez.
- **Sınırlı uzmanlık ağacı:** **Uzmanlık Ağı** (UI'da *Kader Ağı* alt başlığı kullanılabilir). Aynı anda sadece puan bütçesine sığan bağlı alt ağacın etkileri aktiftir. Farklı build'ler kaydedilir, her run baştan kurulmaz.
- **Tek kaynak, iki harcama:** 1 KRP = 1 kalıcı harcama kredisi. Lütuf düğümleri maliyetleri kadar KRP tüketir. Uzmanlıkta KRP **harcanabilir uzmanlık puanı kapasitesi** satın alır: 1 KRP = +1 aktif dağıtım puanı (üst sınır 48); profilde düğüm seçmek/sıfırlamak tekrar KRP harcatmaz. Böylece farklı build'lere geçiş yeni para gerektirmez.
- **Run içi para:** Mana ve Mana Taşı aynen ayrı kalır. Haritalar arası aynı run içinde taşınma kuralları korunur; KRP'ye çevrilemez, KRP da run içi alışverişte kullanılamaz.
- **Başlangıç içeriği:** Ateş, Su, Elektrik, Buz; temel kule, temel crafting ve en fazla bir aşı; rün ve gövdede G1–G3 (v1.1). Diğer rün aileleri ve kutsal eserlerin başlangıç kilitleri proje kararına göre açılır. Mevcut yapılara erişimi yeniden kilitleme.
- **Crafting V3:** Donörden yalnız **tek seçili açık yetenek** + onun **bağlı alt ağacı** aktarılır; seçilmeyen kollar atomik iade edilir; iç içe graft korunur; derinlik/olay bütçesi bypass edilmez. Eski kayıt ve reçeteler korunur.
- **Mekanik fusion:** Status/DoT/tick/sekme gibi olayları gerçek mekanik seviyesinde birleştirme hedeflenir; yalnız fazladan status ekleme değildir. Yeni graft her zaman geçerli olay modelinde çalışır. İç içe graft sonsuz tetik zinciri yaratamaz.
- **M09:** Alan giriş/çıkış olayı ancak buna uygun **yeni** alan yeteneğinde/tarifte kullanılır; mevcut Ateş/Buz alanlarını sessizce değiştirme. **M02 sonsuz otomatik ölüm zinciri yasak**. Zehir G5'in halihazırdaki güncel cap/threshold ayrımını değiştirme; uygulamadaki güncel veri tek kaynak olarak alınır.
- **Artifaktlar:** İlk koşuda varsayılan erişim yok; Lütuf ilerleyişiyle açılır. Mevcut sekiz yuva tasarım kapasitesidir.
- **Tüccarlar:** Mevcut dört tüccar türünü gerçek `merchant_type_id` üzerinden eşleştir; bilinmeyen tür kimliğini/isimlerini uydurarak veri migrasyonu yapma.
- **Kamp:** Boss, mevcut kamp dalgası/ganimet sistemi üzerinden ödül üretebilir. `Hücum Et`, kampın tüm kalan dalgalarını birleştirir; kazanılan kamp ödülleri iki kat kuralı **KRP dahil** korunur. Düşme olasılığı değil, başarıyla üretilen sonuç miktarı katlanır.
- **Harita:** Yapılar yol ve mevcut grid/POI kurallarına uygun yerleşir. Tasarım dili sade voxel/low-poly olarak korunur. Lanet Atlası sonradan açılan ayrı zorluk ekranıdır.

### 0.1. Çekirdek fikir

**Lütuf Ağacı** “bir sonraki oyunda hangi oyuncaklar havuza girebiliyor?” sorusunu; **Uzmanlık Ağı** “bulduğum oyuncaklarla nasıl bir savunma kuracağım?” sorusunu yanıtlar. İki ağacın etkileri aynı anda yürür; aynı etki iki ağaçta tekrarlanmaz. Kalıcı içerik açılımları veya keşiflerde aktif rota şartı bulunmaz. Aktif rota, Run öncesi `Build Profili` ile tek tık seçilir. Bu belge kapsamındaki yeni boss varyantı, tüccar ürünü veya yapı, mevcut oyunda varmış gibi sunulmaz; `feature_ready` olana dek kilitli/gelecek içerik olarak işaretlenir.

## 1. KRP ekonomisi: edinme, harcama, ilerleme

### 1.1. Kaynaklar ve kazanım anı

| Kaynak | Tetik | Sonuç | Tekrarlama engeli |
|---|---|---|---|
| Kamp bossu (normal) | Boss ölür **ve** kamp tamamlanmış sayılır | Biyom tablosuna göre 0 / 1 / 2 KRP | `run_id + map_id + camp_id + boss_reward_version` başına bir kez |
| Kamp bossu (Hücum Et) | Hücum başarıyla tamamlanır | **Düşmüşse** KRP miktarı ×2 | Aynı kamp ödül kaydı; normal ödül ikinci kez verilmez |
| Yapı ödül havuzu | Oyuncu POI seçeneğini çözer/ödemesini yapar | Yapı ödüllerinden biri olarak KRP; her POI farklı olasılık | `run_id + poi_instance_id + option_id` bir kez |
| İlk boss öğretici garantisi | Hesapta ilk kez bir kamp bossu tamamlanır | İlk KRP mutlaka verilir; normal tablo yerine 1 KRP, Hücum uygulanıyorsa ×2 | `account.first_boss_meta_granted` |
| Özel endgame etkinliği | Gelecekte Lanet Atlası karşılaşması | Önceden ilan edilmiş ek KRP fırsatı; normal boss havuzuna saklı çarpan eklenmez | Event kimliği; sonuç loglanır |

> **Yapı havuzuna ekleme** mevcut structure seçimlerinin tüm ödüllerini KRP'ye çevirmek değildir. `reward_entries` içine yeni kategori olarak ekle; yapı ödül kimliği, olayın işlevi ve tema korunur. Özellikle Göçebe Kabile'nin harita gösterimi ve Gizemli Mağara'nın kat mekaniğini bozma.

### 1.2. İlk dengeleme sayıları (öneridir, telemetriyle ayarlanacak)

| Kaynak / koşul | KRP için önerilen ağırlık/şans | KRP miktarı | Niyet |
|---|---:|---:|---|
| 1. biyom kamp bossu | %40 | 1 | İlk koşuda gelişme görme |
| 2. biyom kamp bossu | %55 | 1 | Orta ilerlemede güvenilirlik |
| 3. biyom kamp bossu | %70 | %80:1, %20:2 | İleri biyom ödüllendirici olsun |
| Göçebe Kabile alternatif ödülü | %12 | 1 | Harita bilgisi seçeneğinin yerine KRP alabilme |
| Kadim Sunak alternatif kutsama | %16 | 1 | Mevcut kutsamadan vazgeçerek kalıcı ilerleme |
| Terk Edilmiş Kervan ganimeti | %20 | 1 | Keşif riski/ödül tercihi |
| Gizemli Mağara nadir hazine | %18 | 1 | Mağara katına göre sonuç, en fazla 10 kat kuralı korunur |
| Kutsal Rün Taşı armağanı | %18 | 1 | Armağan seçeneklerinin yanına KRP kartı (v1.1: eklenir, armağan eksilmez) |
| Seraph risk olayı | **ilk sürümde kapalı** | — | İlgili artifact/endgame keşfi açılmadan aktive edilmez |

**Çekiliş semantiği:** POI'larda tablo, bağımsız ek para düşürme olasılığı değil, **ödül seçimindeki KRP seçeneği ağırlığının** başlangıç hedefidir. Üç kartlı yapı ekranında KRP, kartlardan birinin yerini alabilir; aynı olaydan hem eski ödül hem gizli ekstra KRP verilmez. Boss oranı ise bağımsız boss drop şansıdır. RNG seed'i `run_id + instance_id + loot_table_version` temelinde deterministiktir; save/load tekrar zar attırmaz.

### 1.3. Anti-farm, pity, adalet

- Bir oyuncu ilk başarılı kamp bossundan mutlaka KRP alır; sonraki kamp bosslarında art arda üç başarısız denemeden sonra dördüncü boss **en az 1 KRP** verir. Pity, kamp tamamlaması sayar; bozulan/yarım kalan savaşları saymaz.
- Hiç KRP çıkmayan **dört tamamlanmış POI seçeneğinden sonra** sıradaki uygun POI'de KRP seçeneği garanti olur; oyuncu yine alternatif ödülü seçebilir. KRP gelmedi diye otomatik korumalı ödemeye dönmez. POI pity, boss pity'den ayrıdır. **v1.1:** sunulan ve görülen KRP kartını reddetmek yeni bir başarısız drop sayılmaz (drop gerçekleşmiş sayılır, sayaç sıfırlanır); kartsız tamamlanan POI bir kaçırma sayar. Kart, POI örneği başına bir kez, deterministik zarla belirlenir ve hesaba yazılır (yeniden yükleme yeniden zar attırmaz).
- Çok kolay ilk harita tekrarı ile sınırsız farm yerine, aynı run seed'inde tüm kaynaklar tekil kaydedilir; yeni seed ile tekrar oynama normal progression'dır. Ayrıca “günlük kazanç üst sınırı” yoktur: oyuncu zamanı yapay cezalandırılmaz.
- KrK, oyuncu başarısız olsa bile **kazanıldığı anda kalıcı hesaba atomik yazılır**. Oyun kapanışı/ölüm sonrası ödeme tekrarı yok; UI pop-up ödülü iki kere yazamaz.
- Boss öldürmeden kampı başka yolla temizleme, seçim iptali, yapı ödül penceresi kapanması, ağ/uygulama crash'i gibi durumlar için idempotent işlem kimliği gerekir.
- `Hücum Et` ödül ×2 kuralı tutulur. Pity/ilk boss garantisi Hücumdan önce normal taban KRP sonucunu oluşturur, ardından ×2 uygulanır. Meta ödülü çiftleyen bir başka pasif **yapılmayacak**.

### 1.4. Harcama modeli ve hedef süre

- Lütuf **satın alınabilir** düğümü `cost_hrp ∈ {1,2,3}` (temel UI/diagnostik altyapı kökleri ücretsiz `0`). Normal içerik keşfi 1; büyük içerik/özel tarif 2; büyük endgame özelliği 3. 2–3 maliyetli düğümler **önkoşul ağının bypass edilmesine izin vermez**.
- Uzmanlık puanı kapasitesi başlangıçta **0**; ilk boss + ilk temel Lütuf akışının ardından oyuncu 1–2 puan yatırabilir. Uzmanlık kapasitesi **48**'de durur; başlangıç yemini oyun başlangıcı bonusudur, puan vermez. 1 KRP'ye +1 kalıcı kapasite; profiller arasında paylaşılan 48 puan tavanı.
- Uzmanlık düğüm maliyeti aktif puan cinsinden: Yol=1, Notable=2, Keystone=3. Aynı node'ı başka profile koymak **KRP harcatmaz**.
- Uzmanlık ağındaki tüm node'ların toplam etkin puan maliyeti 48'i çok aşar; dolayısıyla aynı anda hepsini almak imkânsız. Lütuf düğümleri ise hepsi zamanla satın alınabilir.
- UI'da **Harcanabilir KRP**, **Toplam KRP**, **Uzmanlık Puanı: 31/48 açıldı**, **Profilde kullanılan: 28/31** ayrı gösterilsin.

**Pacing başlangıç hedefleri (ölçülmeden kesin denge sayılmaz):** ilk 1–3 run'da ilk içerik keşfi + birkaç uzmanlık puanı; 5–10 run'da ilk belirgin build; 15–25 run'da iki farklı gelişkin build; yaklaşık 45–70 başarılı/yarım run'da tüm Lütuf düğümleri ve 48 kapasite. Oyuncunun gerçek ortalama KRP/run'ı ve toplam GDD maliyeti script ile doğrulanıp bu hedefe göre yüzdeler ayarlanmalı. En az üç simülasyon tipi: yeni oyuncu, orta oyuncu, Hücum odaklı deneyimli oyuncu.

**İlerleme tıkanmasını önleme:** İlgili içeriğin `feature_ready=false` olması halinde düğüm satın alınamaz; hiçbir hazır özellik yalnızca hazır olmayan düğümün arkasında tek yola sıkışmamalı. Tam ağaç tamamlandığında KRP düşmeye devam eder ama depo limiti/ödül dönüştürme ile sonsuz güç kazanımı sağlamaz; örneğin kozmetik arşiv harcamaları daha sonra eklenebilir. KRP'yi mana/taşa çevirmeye izin verme.

## 2. İki ağacın UX ve bağlantı sözleşmesi

### 2.1. Lütuf Ağacı

- Yalnızca **satın alma**. Düğüm kalıcıdır, geri alma yoktur; bütün düğümler tamamlanabilir. Kök tek noktadan beş ana bölgeye, oradan crafting ve endgame'e açılır; farklı bölümlerin köprüleri bulunur.
- `parents`: **AND** ile bağlanan zorunlu önkoşullar. Birden çok alternatif olduğunda parantezli `A / B` (OR) kullanılır. Tek satırda `A+B` her ikisi gerekli anlamındadır.
- `cost_hrp` harcandıktan sonra özellik `account_unlocks` içine atomik olarak yazılır; *aynı satın alma iki kez* mümkün değildir. Düğümün ilerlemeyi zorlayacak bir “tüm önceki düğümleri satın al” şartı yoktur.
- Başlangıçta kilitli içerikler: 4 ilk rün dışı rünler, yüksek grade'ler, ileri crafting, yeni kule gövdeleri/rarity, kutsal eserler. **Mevcut oyun özellikleri asla geriye dönük kilitlenmez**: sürüm migrasyonu açık flag'leri korur.
- `feature_ready` ve `content_registry_id` doğrulanır. Uygulanmamış yeni içeriklerin node'ları “Gelecek” ikonu taşır, harcama yapılamaz.

### 2.2. Uzmanlık Ağı

- Düğümler **bağlı aktif altgraf** kurar. `edges` yönsüzdür; sahneye yansıyan kök `start_origin` olarak seçili **Başlangıç Yemini** noktasıdır. `U00` **1 puanlık çapraz geçiş düğümü**; seçili yeminin kökü ücretsiz aktif, başka yeminin başlangıç düğümü satın alınamaz. Kökten merkez ve farklı kümelere geçiş yolları özel rotadır; diğer yeminler **eşzamanlı başlangıç buffı** vermez.
- Bir node etkinleşebilmek için aktif köke en az bir aktif komşu üzerinden bağlanmalıdır. Node kaldırıldığında bağı kopan çocuklar otomatik silinmez: oyun kaldırmayı reddeder veya oyuncuya bağlı alt ağacın da sıfırlanacağını gösteren onay penceresi sunar.
- `road` düğümleri 1; `notable` 2; `keystone` 3 aktif puan tüketir. Her düğüm tek sefer seçilir, aynı düğüm tekrar istiflenemez. **Birbirini dışlayan** üçlüler (`exclusive_group`) aktif edilirse önce eski seçim kaldırılır.
- Keşif gerektiğinde `required_unlocks` kontrol edilir. Oyuncunun kaydedilmiş profili daha sonra uygunsuz hale gelirse otomatik farklı node koyma; profil `needs_review` olur, son geçerli build ile girme seçeneği ve onarım arayüzü çıkar.
- Profil oynanış boyunca sabitlenir; run bitiminde düzenleme/switch ücretsiz. En az 6 kayıtlı profil; profil kopyala, adlandır, favori, çıkışta seçili profili hatırla, yeni kapasite puanını harcamadan bırak, sonraki rotayı “hayalet düğüm” olarak planla, tek tıkta eldeki puanla plana sırayla yatırım yap.
- Varsayılan preset: her yemin için bir **önerilen basit başlangıç rotası**. Oyuncu hiç ağacı açmadan da bir run başlatabilir. `U00` uzmanlıklar arasında 1 puanlık merkez geçididir; **kök/yemin değişiminde yeni para istemez**.
- POE tarzı dev ağaç: zoom/minimap, filtre (sahip olunan, satın alınabilir, hedeflenen, mekanik, stat etiketi), node üzerine gelince açık etki ve bedel, gösterilebilir rota; doğru kontrol/oyunpad/klavye desteği. 5 yemin çevresel, merkez ve çapraz köprülerle bağlı; ağaç görsel bağlantısı ile gerçek graph aynı JSON'dan çizilir.

### 2.3. İki ağaç arasındaki kesin iş ayrımı

| Özellik | Lütuf | Uzmanlık |
|---|---|---|
| Yeni rün ve grade elde etme hakkı | Evet | Hayır |
| Crafting tarifinin kilidini açma | Evet | Hayır |
| Crafting etkinliğini/routing'i değiştirme | Hayır | Evet |
| Yeni kule sınıfı veya Legendary düşme olasılığı >0 | Evet | Hayır |
| Kule hedefleme/yerleşim kuralını değiştirme | Hayır | Evet |
| Yeni tüccar ürün kategorisi | Evet | Hayır |
| Tüccar stratejisi ve teklif dönüşümü | Hayır | Evet |
| POI tipi/boss varyantı açma | Evet | Hayır |
| Harita risk yönetimi/keşif bilgisi | İçerik | Tercih biçimi |
| Artifact bulunabilirliği / slot / kategori | Evet | Hayır |
| Artifactlar arası çalışma mantığı | Hayır | Evet |
| KRP kazanma çarpanı | Hayır | Hayır |

### 2.4. Başlangıç Yemini (kalıcı sınıf değil)

`oath_rune`, `oath_tower`, `oath_merchant`, `oath_explorer`, `oath_artifact`: herkes zamanla tüm yeminleri açar; run öncesi **yalnızca biri** seçilir. Rün yemini bir başlangıç rünü/özel seçim; kule yemini erken kale mimarisi; tüccar yemini erken teklif; kâşif yemini harita bilgisi; artifact yemini **artifact içeriği açıldıktan sonra** Common eser seçimi sunar. Başlangıç güçleri simüle edilerek eşdeğer tutulur. Aynı specialist ağaçta farklı başlangıç yolunu seçmek otomatik respec **değildir**; yemin/profil çiftleri saklanır.

## 3. Lütuf Ağacı — TAM DÜĞÜM KATALOĞU

**Okuma:** `Önkoşul` düğümleri belirtilen sırada tamamlanır. `+` aynı anda iki şart, `/` alternatif şart anlamına gelir. Her satır ayrı bir gerçek keşif/menü/oynanış içeriği açar. Kodlar sabit save anahtarıdır. Düğüm açıklamalarında "yeni" denilen içerikler mevcut oyunda otomatik mevcut değildir; data-driven feature gate gerekir. **`D00` sıfır maliyetli köktür**.

### 3.1. Merkez / Uzun Vadeli Keşif

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `D00` | 0 | `—` | **Lütuf Çekirdeği** | Kamp sonrası meta menü ve bu iki ağaca erişim; mevcut özellikleri geriye dönük kilitlemez. |
| `D01` | 0 | `D00` | **Kutsal Arşiv** | Açılan içerik ve henüz bulunmamış ödülleri kaydeden kalıcı keşif defteri. |
| `D02` | 0 | `D00` | **Rota Hafızası** | Run öncesi build profillerini saklama ve seçili profili koruma arayüzü. |
| `D03` | 1 | `D01` | **Kamp Kronikleri** | Yenilen boss tipleri, zayıflık ipuçları ve önceden görülen düşman arketipleri arşivi. |
| `D04` | 1 | `D02` | **İkinci Yemin** | Rün yemini dışındaki ikinci başlangıç yeminini seçebilme. |
| `D05` | 1 | `D04` | **Yemin Meclisi** | Tüm başlangıç yeminlerinin araştırma şubelerini açar; ilgili içerik kilitleri ayrıca geçerlidir. |
| `D06` | 0 | `D01` | **Eser Kitaplığı** | Keşfedilmiş kutsal eserlerin istatistik ve etiket sözlüğünü ücretsiz altyapı olarak ekler. |
| `D07` | 0 | `D03` | **Yeniden Doğuş Kaydı** | Önceki run'ları yapı, kamp, boss, build ve kayıp nedenleriyle karşılaştırır. |
| `D08` | 2 | `D05+D07` | **Hazırlık Masası** | Yemin, uzmanlık profili ve ödül yönelimini tek run öncesi menüde birleştirir. |
| `D09` | 0 | `D07` | **Strateji Taslakları** | Keşfedilen düşmanlara karşı önceki başarılı/başarısız savunma düzenlerini arşivler. |
| `D10` | 0 | `D08` | **Kalıcı Şablonlar** | Farklı yeminler için uzmanlık profili kopyalama, etiketleme ve favoriye alma. |
| `D11` | 2 | `D03+D09` | **Savaş Atlası** | Bilinen düşman rolleri için savunma hazırlığı bilgilerini biyom ekranına ekler. |
| `D12` | 3 | `D11+DE05` | **Kadim Zamanın Kapısı** | İlk tam 3-biyom zaferinden sonra Lanet Atlası erişimi; zorluk seçenekleri ayrı yönetilir. |

### 3.2. Rünler ve Grade Erişimi

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DR01` | 1 | `D00` | **Rün Çalışmaları** | İlk dört rünün dışında kilitli rün aileleri için keşif dalını gösterir. |
| `DR02` | 1 | `DR01` | **Zehir Geleneği** | Zehir rün ailesini elde edilebilir havuza ekler; başlangıçta garanti rün vermez. |
| `DR03` | 1 | `DR01` | **Toprak Külliyatı** | Toprak/taş mekaniği olan ve içerik kaydında hazır bulunan rün ailesini açar. |
| `DR04` | 1 | `DR01` | **Rüzgâr Külliyatı** | İtme/akış davranışlarına sahip, içerik kaydında hazır bulunan rün ailesini açar. |
| `DR05` | 1 | `DR02` | **Kan ve Çürüme** | DoT/bozunma temalı mevcut veya gelecekteki rune-family ID'lerini ödül havuzuna alır. |
| `DR06` | 1 | `DR03` | **Meteor Yazıtları** | Meteor/kuşatma tipi yetenek tariflerine sahip rün ailesinin ödül erişimini açar. |
| `DR07` | 1 | `DR04` | **Alan Mühürleri** | Hazır olduğunda kalıcı alan oluşturma odaklı yeni rün ailesini ödül havuzuna ekler. |
| `DR08` | 1 | `DR05` | **Gölge Öğretisi** | Hedef işaretleme/gecikmeli etki mekaniği bulunan yeni rün ailesinin erişimi. |
| `DR09` | 1 | `DR06` | **Işık Öğretisi** | Korumacı/destekleyici mekanik rün ailesinin erişimi. |
| `DR10` | 1 | `DR07` | **Çağrı Yazıtı** | Kısıtlı çağrı davranışlı rün ailelerini (**Golem**, **Kovan**) ödül havuzuna ekler; sınırsız summon doğurmaz. |
| `DR11` | 0 | `DR01` | **Grade II** | **v1.1: başlangıçtan açık.** Rün G2 oyunda zaten açıktır; düğüm bedelsiz temel olarak yerini ve bağlarını korur (eski bedel 1). |
| `DR12` | 0 | `DR11+D03` | **Grade III** | **v1.1: başlangıçtan açık.** Rün G3; bedelsiz temel (eski bedel 2). DR13 (G4) zinciri buradan sürer. |
| `DR13` | 2 | `DR12+DR06` | **Grade IV** | G4'e erişim; rün kayıtlarının ilgili grade alanlarını açar. **v1.1:** önkoşul DR12; DR06 bağ olarak kalır; şart: başlangıç dışı ≥1 rün ailesini savaşta kullanmak. |
| `DR14` | 3 | `DR13+DF18` | **Grade V** | G5'e erişim; son yetenekler yalnız ilgili rün/grade bulunduğunda çalışır. **v1.1:** önkoşul DR13; DF18 bağ olarak kalır; şart: ≥3 aile savaşta + ≥1 aileler arası craft. |
| `DR15` | 1 | `DR11` | **Rün Seçki Belgesi** | İlk rün ödülü seçerken bir kez aynı erişilebilir havuzdan alternatif kart yenileme hakkı; yüksek grade garantisi yok. |
| `DR16` | 1 | `DR15` | **Element Yönelimi** | Run başında tek element etiketi seçerek ödül ağırlığını küçük oranda yönlendirme hakkı. |
| `DR17` | 1 | `DR15` | **Tetik Odaklı Seçki** | DoT, zincir, alan, vuruş vb. mekanik tag'iyle ödül yönelimi seçebilme. |
| `DR18` | 2 | `DR16+DR17` | **Odak Dengesi** | İki yönelimi birlikte kullanma; ağırlık toplamı sabit tutulur, hiçbir aile sıfırlanmaz. |
| `DR19` | 1 | `DR12` | **Rün Kimlik Atlası** | Her açılmış rün ailesi için özel keşif görevi havuzunu açar; gerçek grade/yetenek bilgisi normal UI'da ücretsiz kalır. |
| `DR20` | 2 | `DR19` | **Nadir Rün İpuçları** | Tamamlanmış rün keşif görevlerinden sonra nadir rün içeren özel karşılaşma/ödül seçeneklerini açar; otomatik drop bonusu yok. |
| `DR21` | 2 | `DR08+DR09` | **İkiz Kökenler** | Farklı rün aileleri arasındaki özel keşif görevlerini ve ödül havuzunu açar. |
| `DR22` | 2 | `DR10+DR21` | **Kadim Rün Envanteri** | Çağrı, alan ve hibrit rün keşiflerini kapsayan gelecekteki ayrı ödül kategorisini açar. |
| `DR23` | 1 | `DR01` | **Mana Öğretisi** | **v1.1 eklendi.** Mana rün ailesini (sifon, mana işareti, yankı, kristalleşme) havuza ekler. Gölge (DR08) ayrı bir mekaniktir, onun yerine geçmez. |
| `DR24` | 1 | `DR06` | **Volkan Yazıtı** | **v1.1 eklendi.** Volkan rün ailesini (lav topu, geniş patlama, ısınan krater, lav havuzu) havuza ekler. Alan Mühürleri (DR07) ayrı, yeni bir ailedir. |

### 3.3. Crafting Teknolojileri

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DF01` | 0 | `D00` | **Aşı Kılavuzu** | Mevcut tek seçili donör yeteneği ve alt ağacı kuralını anlatan görsel tarif/olay önizlemesi. |
| `DF02` | 0 | `DF01` | **Aşı Kimliği** | Her graft'ı hangi donör yeteneğinden geldiğine göre etiketleyen işçilik kayıtları. |
| `DF03` | 1 | `DF01` | **İkinci Aşı Lisansı** | Başlangıçtaki en fazla bir aşı limitinin üzerine yeni graft işlemi hakkı; olay bütçesine bağlı. |
| `DF04` | 2 | `DF03` | **Derin Aşı Lisansı** | Uygun rünlere üçüncü aşılama adımını açar; her işlem yine tek yetenek seçer. |
| `DF05` | 0 | `DF02` | **Tarif Defteri** | Başarılı fusion etkileşimlerini tekrar üretilebilir reçete olarak ücretsiz saklar; içerik açılımı değildir. |
| `DF06` | 0 | `DF05` | **Uyum Haritası** | Host event ↔ donor ability etkileşimlerini craft öncesi geçerli/geçersiz gösterir. |
| `DF07` | 1 | `DF05` | **Simya Katalizörü** | Gelişmiş tariflerde tüketilen katalizör malzemesi kategorisini ödül havuzuna ekler. |
| `DF08` | 1 | `DF07` | **İletken Çekirdek** | Sekme/zincir event'ini başka bir geçerli mekanik event'ine bağlayan katalizör tarifleri. |
| `DF09` | 1 | `DF07` | **Süreklilik Özü** | Tick/süreli durum mekaniklerini dönüştüren özel katalizör tarifleri. |
| `DF10` | 1 | `DF07` | **Rezonans Kristali** | İki farklı status/elementin etkileşim koşulunu değiştiren özel tarifler. |
| `DF11` | 2 | `DF08+DR11` | **Zincir Mühendisliği** | Zincir üzerindeki tetik konumu ve hedef sınırı bulunan tarif sınıfını açar. |
| `DF12` | 2 | `DF09+DR11` | **Periyodik Simya** | DoT tick ↔ graft olayları için ek tarif sınıfını açar. |
| `DF13` | 2 | `DF10+DR12` | **Element Dönüşümü** | Hasar tipi dönüşüm şablonlarını açar; status otomatik dönüşmez. |
| `DF14` | 0 | `DF06` | **Güvenli Bağlama** | Graft sonucundaki kayıp/iade ve çakışan olayları gösteren işlem önizlemesi. |
| `DF15` | 0 | `DF14` | **Katman Görünümü** | Nested graft ağacını zoom ve döngü/derinlik göstergesiyle gösterir. |
| `DF16` | 1 | `DF06` | **Alan Olayları Protokolü** | M09 giriş/çıkış event'ini sadece bu event'i tanımlayan **yeni** yetenek tariflerinde açar. |
| `DF17` | 2 | `DF16+DF12` | **Alana Tepki Tarifleri** | Alan giriş/çıkış olayları için tekrar tetiklenme korumalı katalizör tarifleri. |
| `DF18` | 2 | `DF04+DF13` | **Kadim Bağ Teknikleri** | Yüksek-grade rünlerle çalışabilen özel, olay bütçeli çok aşamalı tarifleri açar. |
| `DF19` | 0 | `DF15` | **Savaşta Ölçüm** | Craft önizlemesinde tetik/damage-source grafiğini DevMode telemetrisiyle ilişkilendirir. |
| `DF20` | 2 | `DF19+DF18` | **Simya Laboratuvarı** | Gelişmiş reçeteleri risksiz simülasyonda karşılaştırma sahnesi ve test araçları açar. |
| `DF21` | 2 | `DF11+DF12` | **Bileşik Reaksiyon Atlası** | İki ayrı olay ailesinin tarif eşleşme tablolarını ve yanlış kombinasyon uyarılarını açar. |
| `DF22` | 3 | `DF17+DF21` | **Büyük Simya** | Nadir katalizör kullanarak açıkça tanımlı tek özel graft dönüşümü yapabilen tarif grubunu açar. |

### 3.4. Kuleler ve Mimari

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DT01` | 0 | `D00` | **Kule Çizimleri** | Yeni kule türleri için şema ağını ve karşılaştırmalı sınıf kartlarını gösterir. |
| `DT02` | 1 | `DT01` | **Nişancı Gövdesi** | Hedef önceliği/menzil konseptli ilk yeni kule sınıfı (`tower_class_id` registry'den). |
| `DT03` | 1 | `DT01` | **Bastion Gövdesi** | Kale çevresi dayanım/alan kontrolü konseptli kule sınıfı. |
| `DT04` | 1 | `DT01` | **Reaktör Gövdesi** | Periyodik veya alan etkili rünler için uygun kule sınıfı. |
| `DT05` | 1 | `DT02` | **İşaretçi Gövde** | Hedef işaretleme ve tek hedef destek amaçlı kule sınıfı. |
| `DT06` | 1 | `DT03` | **Gözetmen Gövde** | Komşu kulelere etki/alan görüşü sunan kule sınıfı. |
| `DT07` | 1 | `DT04` | **İletken Gövde** | Zincir/rezonans etkileri için taşıyıcı kule sınıfı. |
| `DT08` | 0 | `DT01` | **Kule Grade II** | **v1.1: başlangıçtan açık.** Gövde G2; bedelsiz temel (eski bedel 1). |
| `DT09` | 0 | `DT08+DT02` | **Kule Grade III** | **v1.1: başlangıçtan açık.** Gövde G3; bedelsiz temel (eski bedel 2). |
| `DT10` | 2 | `DT09+DT04` | **Kule Grade IV** | Gövde G4 havuzu ve görev/biome koşulları. **v1.1:** önkoşul DT09; DT04 bağ; şart: ≥3 gövde savaşta + ≥3 kamp bossu. |
| `DT11` | 3 | `DT10+DT07` | **Kule Grade V** | Gövde G5 havuzu; yeni yapılandırma sınırları kaynak kaydından alınır. **v1.1:** önkoşul DT10; DT07 bağ; şart: ≥5 gövde savaşta + ≥8 kamp bossu. |
| `DT12` | 0 | `DT01` | **Rare Mimari** | **v1.1: başlangıçtan açık.** Başlangıç gövdeleri Sekme ve Prizma rare'dir; rare erişimi kapatılmaz (eski bedel 1). |
| `DT13` | 0 | `DT12+DT09` | **Epic Mimari** | **v1.1: başlangıçtan açık.** Mevcut oynanışta epic gövdeler (Çan, Rezonans) açıktır; ölçülmeden kapatılmaz (eski bedel 2). |
| `DT14` | 3 | `DT13+DT11` | **Legendary Mimari** | Başlangıçta **%0** olan Legendary drop ağırlığını >0 yapar; hiçbir kesin drop garantisi yoktur. |
| `DT15` | 1 | `DT02` | **Nişan Talimatları** | Gövde sınıflarına özel hazır hedefleme politikalarını kule UI'sine ekler. |
| `DT16` | 0 | `DT03` | **Çevre Ölçümleri** | Kule yerleşiminin komşuluk/range görsel önizlemesini açar. |
| `DT17` | 0 | `DT04` | **Yük Analizörü** | Kulelerin tetik/saldırı yükünü combat telemetry HUD'da görünür yapar. |
| `DT18` | 2 | `DT05+DT06` | **İkiz Kule Projeleri** | İki kule sınıfı arasında özel ortak yapı kartlarını ödül havuzuna ekler. |
| `DT19` | 2 | `DT07+DT14` | **Efsanevi Mimarlık Defteri** | Legendary kulelerin olası sinerjilerini ve ihtiyaçlarını arşive ekler. |
| `DT20` | 1 | `DT04` | **Hasat Gövdesi** | **v1.1 eklendi.** Ölüm dalgası bırakan Hasat gövdesini havuza ekler. |
| `DT21` | 1 | `DT05` | **Bozucu Gövde** | **v1.1 eklendi.** Zırh bozan Bozucu gövdesini havuza ekler. |

### 3.5. Tüccarlar ve Ödül Havuzları

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DM01` | 0 | `D00` | **Ticaret Sicili** | Mevcut dört merchant ID'sinin envanter profili ve teklif türleri için arşiv açar. |
| `DM02` | 1 | `DM01` | **Kale Pazarı Arşivi** | Mevcut kale tüccarının ileride eklenebilen yeni ürün listesini araştırmaya açar; paket kuralı korunur. |
| `DM03` | 1 | `DM01` | **Gezgin Ticaret Defteri** | Gezgin tüccarların özel ürün/seyahat olaylarını açar. |
| `DM04` | 1 | `DM01` | **Tılsım Ustalığı** | `charm_seller` gibi mevcut id eşleştirmesinden doğrulanan tılsım/pasif satış havuzu genişletmeleri. |
| `DM05` | 1 | `DM01` | **Dördüncü Lonca** | Mevcut dördüncü merchant ID'si için gerçek konfigürasyondaki özel ürün havuzu genişletmesi. |
| `DM06` | 1 | `DM02` | **Rün Pazarı** | Rune-family/grade etiketli özel merchant tekliflerini açar. |
| `DM07` | 1 | `DM03` | **Kule Fuarı** | Kule gövdeleri ve sınıf kombinasyonlarına özgü teklif türlerini açar. |
| `DM08` | 1 | `DM04` | **Kutsal Eser Tezgâhı** | Yalnız eserler açılmışsa özel eser satışı havuzunu ekler. |
| `DM09` | 1 | `DM05` | **Malzeme Kervanı** | Katalizör/özel crafting malzemeleri için alışveriş havuzu açar. |
| `DM10` | 1 | `DM06` | **Nadir Teklifler** | Erişilebilir Rare öğelerin merchant havuzuna girebilmesi için ağırlık katmanı. |
| `DM11` | 2 | `DM10+DT13` | **Destansı Açık Artırma** | Erişilebilir Epic öğeler için sınırlı bir özel teklif kategorisi. |
| `DM12` | 2 | `DM11+DT14` | **Efsanevi Broker** | Legendary ürünü uygun koşullarda gösterebilen nadir merchant seçeneği; drop kilidini aşamaz. |
| `DM13` | 1 | `DM07` | **Sipariş Panosu** | Tüccarın sunduğu koşullu takas/görev teklif kartlarını ekler. |
| `DM14` | 2 | `DM08+DA09` | **Koleksiyon Seçkisi** | Kutsal eser ailelerinin eksik parçalarına yönelik teklif türleri. |
| `DM15` | 2 | `DM09+DF07` | **Usta Tedarikçi** | Crafting katalizörleri için çeşitlendirilmiş paket kategorisi. |
| `DM16` | 3 | `DM12+DM15` | **Kara Pazar Sözleşmesi** | Yüksek riskli, görünür bedelli ileri tüccar olaylarını açar; zorunlu değil. |

### 3.6. Yapılar, POI ve Karşılaşmalar

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DS01` | 0 | `D00` | **Keşif Defteri** | Mevcut POI tipleri ve sonucunu loglayan kayıt; eski yapı kilitlerini değiştirmez. |
| `DS02` | 1 | `DS01` | **Kabile Bağlantısı** | Göçebe Kabile'nin harita gösterme/ödeme sistemine ek alternatif karar kartı havuzu. |
| `DS03` | 1 | `DS01` | **Sunak Yazıtları** | Kadim Sunak'ın mevcut kutsama seçeneğine alternatif ödül kartları. |
| `DS04` | 1 | `DS01` | **Kervan İzleri** | Terk Edilmiş Kervan'ın olay/ganimet çeşidini artırır. |
| `DS05` | 1 | `DS01` | **Mağara Mührü** | Gizemli Mağara'nın en fazla 10 kat mekaniğini koruyan yeni karşılaşma/ödül şablonları. |
| `DS06` | 1 | `DS01` | **Rün Taşı Vahyi** | Mevcut Kutsal Rün Taşı üçlü kutsal seçim ekranına yeni armağan kategorileri. |
| `DS07` | 1 | `DS02` | **Gözetleme Noktası** | Haritada yeni bir düşman bilgisi POI türünün çıkabilmesi. |
| `DS08` | 1 | `DS03` | **Unutulmuş Dövmehane** | Haritada tek kullanımlık crafting/repair imkânı olan POI türü. |
| `DS09` | 1 | `DS04` | **Harabe Mezarı** | İsteğe bağlı elit karşılaşması bulunan arkeolojik POI türü. |
| `DS10` | 1 | `DS05` | **Yeraltı Odaları** | Mağaranın belirli katlarında farklı karar/ganimet şablonlarını açar. |
| `DS11` | 1 | `DS06` | **Lanetli Yazıt** | Seçime bağlı sonraki kamp şartını değiştiren küçük yapı olayı. |
| `DS12` | 2 | `DS07+DS09` | **İz Sürücü Olayları** | Gözetleme bilgisiyle harabe/elit avı bağlantılı mini görev zinciri. |
| `DS13` | 2 | `DS08+DF07` | **Gezgin İşçilik Ocağı** | Craft malzemesi karşılığında geçici özel atölye açan nadir yapı. |
| `DS14` | 2 | `DS10+DS11` | **Kadim Geçit** | Özel rota/alternatif risk sunan yeni harita olay türü; grid erişimi doğrulanmalı. |
| `DS15` | 1 | `DS09` | **Hazine Nöbetçisi** | Ödülü önceden gösterilen, savaşla kazanılan yapı ganimeti seçeneği. |
| `DS16` | 1 | `DS02+DM03` | **Kervan İstasyonu** | Tüccar ziyaretiyle ilişkili yapı olayı; mevcut tüccar NPC'si alanı kapanmaz. |
| `DS17` | 2 | `DS12+DS13` | **Mühürlü Araştırma** | Belirli POI kombinasyonlarını tamamlayınca ortaya çıkan tekil keşif olayları. |
| `DS18` | 2 | `DS14+DS15` | **Yitik Krallık** | İleri biyomda çevresel risk ve bir adet seçmeli özel karşılaşma ekler. |
| `DS19` | 3 | `DS17+DS18` | **Kutsal Kapılar** | Gelecekteki özel endgame yapı havuzunu açar; etkileşim basit stat bonusu değildir. |

### 3.7. Kutsal Eserler ve Slotlar

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DA01` | 2 | `D00+D03` | **İlk Kutsal Eser** | İlk başarının ardından Common kutsal eserleri ödül havuzuna ekler; ilk run şartını korur. |
| `DA02` | 1 | `DA01` | **Eser Taşıyıcısı** | İlk iki artifact slotunu kullanıma açar; sekiz slot görselde görülebilir. |
| `DA03` | 1 | `DA02` | **Üçüncü Yuva** | Üçüncü eseri taşıma hakkı. |
| `DA04` | 1 | `DA03` | **Dördüncü Yuva** | Dördüncü eseri taşıma hakkı. |
| `DA05` | 2 | `DA04` | **Beşinci Yuva** | Beşinci eseri taşıma hakkı; güçlü eserler için uyum bütçesi izlenir. |
| `DA06` | 2 | `DA05` | **Altıncı Yuva** | Altıncı eseri taşıma hakkı. |
| `DA07` | 2 | `DA06` | **Yedinci Yuva** | Yedinci eseri taşıma hakkı. |
| `DA08` | 2 | `DA07` | **Sekizinci Yuva** | Sekizinci eseri taşıma hakkı; bedelsiz sınırsız güç yoktur. |
| `DA09` | 1 | `DA01` | **Eser Aileleri** | Kutsal eserleri temalara göre sınıflandıran ayrı ödül havuzları. |
| `DA10` | 1 | `DA09` | **Savunma Eserleri** | Kale/yerleşim temalı yeni artifact ailesinin ödül erişimi. |
| `DA11` | 1 | `DA09` | **Simya Eserleri** | Rün etkileşim temalı yeni artifact ailesinin ödül erişimi. |
| `DA12` | 1 | `DA09` | **Ticaret Eserleri** | Tüccar/ekonomi temalı yeni artifact ailesinin ödül erişimi. |
| `DA13` | 1 | `DA09` | **Keşif Eserleri** | Harita/POI temalı yeni artifact ailesinin ödül erişimi. |
| `DA14` | 1 | `DA10` | **Rare Eser Arşivi** | Rare artifact havuzunu açar; ödül maliyet/rarity verisini kullanır. |
| `DA15` | 2 | `DA14+DA11` | **Epic Eser Arşivi** | Epic artifact havuzunu açar; düşük rarity'leri havuzdan atmaz. |
| `DA16` | 3 | `DA15+DA08` | **Legendary Eser Arşivi** | Legendary artifactları uygun boss/POI havuzuna katar. |
| `DA17` | 2 | `DA12+DA13` | **Set Hikâyeleri** | Birbiriyle ilişkili eserleri açan görev/kolleksiyon ödül kategorisi. |
| `DA18` | 2 | `DA17+DA16` | **Tanrıların Mirası** | Tanrı temalı yüksek riskli eser senaryolarını endgame havuzuna ekler. |

### 3.8. Endgame ve Sistem Genişlemeleri

| ID | KRP | Önkoşul | Düğüm | Kalıcı olarak açtığı işlev |
|---|---:|---|---|---|
| `DE01` | 1 | `D03` | **Kamp Arketipleri** | İleri kamp boss rolü/özelliği arşivini açar; mevcut kampları kapatmaz. |
| `DE02` | 2 | `DE01+DS12` | **Değişken Kuşatma** | Gelecekte yeni formasyon/mekanik sunan opsiyonel kamp varyantları. |
| `DE03` | 2 | `DE01+DR12` | **İkinci Biyom Arşivi** | Yeni biyom düşman rolü ve karşı oyun bilgisi açılımları. |
| `DE04` | 2 | `DE03+DT09` | **Üçüncü Biyom Arşivi** | İleri biyom boss/elite davranış çeşitlerini açabilen ödül kayıtları. |
| `DE05` | 2 | `DE04+DA01` | **İblis Tanrısı Kaydı** | İlk üç biyomun son karşılaşmasının ilerleme dönüm noktası kaydı. |
| `DE06` | 1 | `D12` | **Lanet Sicili** | Lanet Atlası için koşul, geçmiş en iyi derece ve ödül kontrol ekranları. |
| `DE07` | 2 | `DE06` | **Kamp Lanetleri** | Atlas'ta kamp düzeni/dalga davranışı değiştiren endgame seçenekleri. |
| `DE08` | 2 | `DE06` | **Ekonomi Lanetleri** | Atlas'ta ticaret, hazine ve mana yönetimini değiştiren seçenekler. |
| `DE09` | 2 | `DE07+DE08` | **Boss Lanetleri** | Atlas'ta boss mekaniği değiştiren ve özel başarı ödülleri sunan seçenekler. |
| `DE10` | 3 | `DE09+DS19` | **Kadim Kıyamet** | Üst seviye seçmeli tehdit kombinasyonları; kendi kalıcı KRP drop çarpanı yok. |

### 3.9. Lütuf için yan bağlar ve önkoşul kuralları

**Ücretsiz `0 KRP` kök/arayüz/diagnostik düğümleri otomatik etkinleşir; bunlar ücretli “boş düğüm” değildir.** **v1.1:** önkoşullar tek merkezi kuralla değerlendirilir (bkz. v1.1 revizyonu, “Geliştirme muafiyeti”): geliştirme kanalında uygulanmamış ara önkoşul loglanarak atlanır, release kanalında tam denetlenir; grade düğümleri deneyim şartıyla açılır (DF18 artık şart değil, bağ). Bu katalogdaki `parents` bağlantılarından **yönlü** bir ağ elde edilir. Farklı bölgelere açılan AND düğümleri özellikle `DR14 (Rune G5) ← DF18`, `DF13 ← DR12`, `DT14 ← DT13 + DT11`, `DM14 ← DA09`, `DS13 ← DF07`, `DE05 ← DA01`, `D12 ← DE05` örnekleriyle ayrı bölümleri bir araya getirir. Tamamlanma algoritması topolojik sıralamayla yürür; grafikte döngü olmamalı. Kullanıcıya mutlaka "bu keşif şu yeni şeyi açacak" önizlemesi gösterilir. Yan bağlantı sırf çizgiyi kalabalıklaştırmak için boş bir düğüm gerektirmez.

## 4. Uzmanlık Ağı — TAM DÜĞÜM KATALOĞU

**Okuma:** `Komşu(lar)` ağacın çizgileridir; `,` ile ayrılmış komşulardan bir aktif yol yeterli. `+` **her iki belirlenen komşunun aktif olması gereken** özel hibrit köprüdür. `Keşif kapısı`, ancak belirtilen Lütuf düğümleri satın alınmışsa node'a aktif puan koyulabileceği anlamına gelir. Kısaltmalar: `Y`=yol (1 puan), `N`=Notable (2 puan), `K`=Keystone (3 puan), `0`=yalnızca seçili yemin için ücretsiz giriş; ortak `U00` geçidi 1 puandır. Sayısal tuning değil, **kendine özgü bir event, hedefleme veya tercih mekaniği** tasarlanmıştır. Etki metinleri uygulamada typed event/key'lere bağlanacaktır.

### 4.1. Merkez, Profiller ve Yemin Kapıları

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `U00` | Y | `—` | `—` | **Kader Geçidi** | Seçili başlangıç bölgesinden başka bir uzmanlık sektörüne geçiş hakkı verir; ilk çapraz uzmanlık event'inin hedef önceliğini değiştirme seçeneği sunar. |
| `U01` | 0 | `U00` | `D00` | **Rün Uyanışı Kapısı** | Rün yemini seçilince burası ücretsiz başlangıç kökü olur; bir başlangıç rünü seçimi run kuralındadır. |
| `U02` | 0 | `U00` | `D04` | **Mimarın Yemini Kapısı** | Kule yemini için ücretsiz başlangıç kökü; erken kule kurulum avantajı yemin kuralındadır. |
| `U03` | 0 | `U00` | `D04` | **Kervan Yemini Kapısı** | Tüccar yemini için ücretsiz başlangıç kökü; erken teklif avantajı yemin kuralındadır. |
| `U04` | 0 | `U00` | `D05` | **Kâşifin Yemini Kapısı** | Keşif yemini için ücretsiz başlangıç kökü; kısmi keşif bilgisi yemin kuralındadır. |
| `U05` | 0 | `U00` | `D05+DA01` | **Eser Muhafızı Kapısı** | Eser yemini için ücretsiz başlangıç kökü; artifact kilidi açılmadan kullanılamaz. |
| `U06` | Y | `U00` | `—` | **Açık Hesap** | İlk karşılaşmadan sonra bir kere hedef önceliği stratejisi seçebilme; sonraki dalgalarda bu strateji varsayılan olur. |
| `U07` | Y | `U06` | `—` | **Dikkatli Hazırlık** | Yaklaşan kampın daha önce öğrenilmiş baskın düşman rolüne göre ilk kule hedefleme ayarını otomatik önerip seçme. |
| `U08` | N | `U07` | `—` | **Geriye Dönük Takti̇k** | Önceki kayıp türünü (kaleye kaçan, elit, sürü) seçip ilk savunma dalgasında buna karşı tekil hazırlık modu alma. |
| `U09` | Y | `U00` | `—` | **Tek Hat Savunması** | İlk kule kurulduğunda kalenin ön veya arka savunma hattını öncelik olarak seçer; o run ilk dalga hedef politikası buna göre başlar. |
| `U10` | N | `U09` | `—` | **Çoklu Tehdit Analizi** | Birden çok tür düşmanın aynı anda saldırdığı anlarda hedefleme politikasını geçici yeniden düzenleme hakkı sağlar. |
| `U11` | N | `U07,U09` | `—` | **Taktik Değişimi** | Bir dalga öncesi seçili kulelerin hedef öncelik setini bir defa topluca değiştirme; savaş devam ederken spam yok. |

### 4.2. Rün — Ateş ve Yanma

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UF01` | Y | `U01` | `—` | **Köz İzleri** | Yanma süresi bitmeden hedef başka bir alan etkisine girerse kayıtta bir ısı izi işaretler; tek hedef başına sınırlıdır. |
| `UF02` | Y | `UF01` | `—` | **Kor Alev** | Yanmakta olan hedefe yapılan ateş vuruşları süre uzatmak yerine ilk darbeye kısa bir etki penceresi bırakır. |
| `UF03` | Y | `UF01` | `—` | **Yakıt Seçimi** | Yanma uygulayan kule, aynı anda birden çok yanma kaynağı varsa en yeni yerine en güçlü kaynak kaydını korur. |
| `UF04` | N | `UF02` | `—` | **Sönmeyen Yol** | Mevcut Ateş İzi yeteneği varsa, iz süresi bitiminde kısa bir kül izi bırakır; diğer ateş alanlarını değiştirmez. |
| `UF05` | Y | `UF03` | `—` | **İlk Tutuşma** | Uzun süre yanmamış hedefe uygulanan ilk yanma ile mevcut yanmayı yenilemek farklı işlenir; ilkine öncelik verilir. |
| `UF06` | N | `UF03,UF04` | `—` | **Yanıcı Geçiş** | Bir hedefin yanma alanını terk etmesi, o alandaki en yakın düşmana bir defalık kıvılcım etkisi taşır. |
| `UF07` | Y | `UF04` | `—` | **Kül Tacı** | Yanma altında ölen düşmanın pozisyonu kısa süreli çizimle işaretlenir; tekil ölüm tetikleyicisi yeniden ölüm olayı doğurmaz. |
| `UF08` | N | `UF06` | `—` | **Karşı Ateş** | Aynı hedefte buz/soğuk mekanizması görüldüğünde, iki mekanikten yalnız birine öncelik veren geçiş seçeneği açar. |
| `UF09` | N | `UF07,UF08` | `—` | **Alev Dalgası** | Aynı kule yakın sürede çok sayıda farklı hedefi tutuşturduğunda sonraki ateş izi bir defa genişler. |
| `UF10` | K | `UF09` | `—` | **Külün Mirası** | Yanmayla öldürülen düşmanlar kısa bir kül alanı bırakabilir; buna karşılık kulelerin ilk doğrudan ateş vuruşu zayıflar. |
| `UF11` | K | `UF08+UC14` | `DF13` | **Ters Sıcaklık** | Ateş hasarının bir bölümü soğuk hasara dönüşür; yanma odaklı güç azalır. Hasar dönüşümü tek başına Chill/Freeze uygulamaz. |
| `UF12` | N | `UF09,UF11` | `—` | **Ateş Nöbeti** | Ateş kullanan kuleler son tutuşturdukları konuma kısa süre öncelik tanır; hedef yoksa normal davranışa döner. |

### 4.3. Rün — Buz, Chill ve Donma

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UI01` | Y | `U01` | `—` | **Soğuk Sayacı** | Chill biriktirmeyi hedefin hızını düşürme veya freeze eşiğine ulaşma şeklinde önceliklendirme; iki hedef aynı anda ücretsiz güçlenmez. |
| `UI02` | Y | `UI01` | `—` | **Dondurucu Mesafe** | Kule menzilinin dışına çıkan dondurulmuş hedef için son bir kontrol penceresi tanımlar; yeni dondurma üretmez. |
| `UI03` | Y | `UI01` | `—` | **Parçacık Hafızası** | Bir hedefin Chill durumu kalkınca kısa süre yeniden Chill alabilen hedef işareti kalır; eski stack geri verilmez. |
| `UI04` | N | `UI02` | `—` | **Buz Çemberi** | Bir freeze olayı gerçekleştiğinde yakındaki en fazla iki düşmana zayıf Chill yayılır; ikinci yayılım kök olayı oluşturmaz. |
| `UI05` | Y | `UI03` | `—` | **Kırılma İşareti** | Freeze çözülürken hedef yeni bir hız kontrolüne girerse o durum daha kolay tanınır; otomatik freeze üretmez. |
| `UI06` | N | `UI04` | `—` | **Kısmi Çözülme** | Büyük düşmanlar freeze'den çıktıklarında tamamen normal yerine kısa bir kontrollü yavaş geçiş yaşar. |
| `UI07` | Y | `UI05` | `—` | **Kilitli Hedef** | Aynı hedefe aralıksız freeze denemesi yapan kuleler yeni hedefe öncelik verebilir. |
| `UI08` | N | `UI06,UI07` | `—` | **Soğuk Siper** | Kale yakınındaki kısa süreli freeze, hedefin ilerleyişini durduran son savunma etkisi kazanır; aynı hedefte cooldown. |
| `UI09` | N | `UI08` | `—` | **Buzun Ritmi** | Bir hedef çözüldükten hemen sonra yeniden donarsa tekrar donma yerine güçlendirilmiş Chill uygulama tercihi. |
| `UI10` | K | `UI09` | `—` | **Ebedi Kış** | Freeze süresi/kontrol kapasitesi artar; donmuş hedefe doğrudan zarar veren rünlerin etkinliği azalır. |
| `UI11` | K | `UI08+UC21` | `DF13` | **Termal Çatlama** | Dondurulmuş hedefte uygun yanma miktarı oluşursa donmayı tüketip bir alan reaksiyonu tetikler; reaksiyon aynı olayı yeniden başlatamaz. |
| `UI12` | N | `UI09,UI11` | `—` | **Kristal Hat** | Freeze çözülmesi ile diğer kulelerin hedef önceliğine kısa ve tekil bir işaret gönderilir. |

### 4.4. Rün — Elektrik ve Zincir

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UE01` | Y | `U01` | `—` | **Akım Haritası** | Elektrik zinciri hedef seçimini en yakın düşman veya henüz vurulmamış düşman arasında seçebilir; sekme sayısı değişmez. |
| `UE02` | Y | `UE01` | `—` | **İlk İletken** | İlk sekme doğrudan vuruştan farklı bir damage-source işareti taşır; graft etkileri hangi olaya bağlı olduğunu bilir. |
| `UE03` | Y | `UE01` | `—` | **Dengeleyici Kıvılcım** | Zincirin aynı hedefe ikinci kez yönelmesini kısıtlar; mevcut doğrudan hedefleme davranışını bozmaz. |
| `UE04` | N | `UE02` | `—` | **Köprü Atlama** | İlk zincir hedefi yoksa kule tek defalık alternatif yakın hedef araması yapar; zincir sonsuza uzamaz. |
| `UE05` | Y | `UE03` | `—` | **Yük Takibi** | Zincir üstündeki ilk vurulmamış hedef, tekrar vurulmuş hedeften öncelikli seçilebilir. |
| `UE06` | N | `UE04` | `—` | **Dağıtılmış Akım** | Kalabalık gruba yönelen zincir daha çok farklı hedefe yayılır; tekil hedef üzerindeki güç payı azalır. |
| `UE07` | N | `UE05` | `—` | **Odaklanmış Akım** | Zincir daha az hedef arar; son hedefe aktarılan etki daha iyi korunur. |
| `UE08` | Y | `UE06,UE07` | `—` | **Sekme Mührü** | Yalnız zincir üzerinde izin verilen graft olaylarının işaretlerini aktarır; özgün graft event limitini geçmez. |
| `UE09` | N | `UE08` | `—` | **Kıvılcım Gecikmesi** | Zincir sonunda uygun graft patlaması hemen değil gecikmeli sıraya alınabilir; görsel ve hedef sırası netleşir. |
| `UE10` | K | `UE06+UE08` | `—` | **Fırtına Ağı** | Ek zincir hedef fırsatı, ancak her sekmeden sonra kalan etki bütçesi azalır; önceden vurmaya devam edilen hedeflere döngü yok. |
| `UE11` | K | `UE07+UC19` | `DF11` | **Göğün Çekici** | Daha az zincir hedefi ve daha uzun tetik aralığı karşılığında büyük tekil son-vuruş reaksiyonu. |
| `UE12` | N | `UE09,UE10` | `—` | **İletken Savunma** | Birden fazla kule aynı zincir hedefini işaretlediğinde gereksiz tekrar yerine farklı hedefe yönelme seçeneği. |

### 4.5. Rün — Su, Islaklık ve Akış

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UW01` | Y | `U01` | `—` | **Akış İzleyicisi** | Su rünleri uygun olduğunda hedefi yoldan uzaklaştıran kontrol ile aynı yerde tutan kontrol hedefleme modundan birini seçer. |
| `UW02` | Y | `UW01` | `—` | **Kenar Akıntısı** | Su alanı kenarından geçen hedefler için alan giriş olayını görselleştirir; M09 tarif kilidi gerektiğinde ayrıca aranır. |
| `UW03` | Y | `UW01` | `—` | **Derinlik Ayrımı** | Su yeteneklerini doğrudan etki ve kalıcı alan olarak ayrı hedefleme profilinde seçebilir. |
| `UW04` | N | `UW02` | `DF16` | **Taşkın Kapısı** | M09 destekleyen **yeni su alanı** girişinde tekil itme/yavaşlatma reaksiyonu; eski alanların davranışı değişmez. |
| `UW05` | Y | `UW03` | `—` | **Akış Rotası** | Su etkisinde hedeflenen düşman grubu, en öndeki düşman yerine kümeye göre seçilebilir. |
| `UW06` | N | `UW04` | `—` | **Geri Akış** | Su alanından çıkan düşman kısa süre aynı alanın tekrar giriş tetiklerini bastırır; spam kontrolü sağlar. |
| `UW07` | N | `UW05` | `—` | **Sığ Geçit** | Su etkisi, kaleye en yakın olan hedefin yoluna göre farklı hedefleme önceliği alır; yol genişliği değişmez. |
| `UW08` | Y | `UW06,UW07` | `—` | **Damla Zinciri** | Elektrik ile craft edilmiş uygun su mekaniklerinde sadece ilk akış olayını zincire bağlama fırsatı. |
| `UW09` | N | `UW08` | `—` | **Basınç Odası** | Su ile donma birlikte kullanılınca hızlı freeze yerine yoğun kontrollü yavaşlatma yönünde optimize eder. |
| `UW10` | K | `UW09` | `—` | **Taşkın Ustası** | Geniş su alanlarının kontrolü artar ama alan dışı doğrudan su vuruşları zayıflar; yeni alan gerektirir. |
| `UW11` | K | `UW08+UC22` | `DF13` | **Buhar Çemberi** | Ateş ve su uyumlu graft edildiğinde kısa görüş/işaret/alan reaksiyonu oluşturur; yanma/ıslaklık otomatik üretilmez. |
| `UW12` | N | `UW09,UW11` | `—` | **Nehrin Hafızası** | Aynı düşman farklı su etkilerine arka arkaya yakalanırsa ikinci etki yeni bir rota göstergesiyle öncelik kazanır. |

### 4.6. Rün — Zehir ve DoT

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UP01` | Y | `U01` | `DR02` | **Toksin İzleri** | Zehir kullanan kuleler threshold'a yakın hedef veya yeni hedef arasında öncelik seçer; cap/threshold değeri değişmez. |
| `UP02` | Y | `UP01` | `DR02` | **İlk Damla** | Henüz zehirlenmemiş hedefe ilk zehir uygulaması için ayrı olay etiketi oluşturur. |
| `UP03` | Y | `UP01` | `DR02` | **Birikim Koruyucu** | Aynı hedefteki farklı kaynakların zehir durumunu kaynak bilgisiyle takip eder. |
| `UP04` | N | `UP02` | `DR02` | **Toksik Giriş** | Zehirli hedef yeni bir alan etkisine girdiğinde yalnız uyumlu tarif varsa ek bir reaksiyon penceresi açılır. |
| `UP05` | Y | `UP03` | `DR02` | **Kritik Eşik** | Stack threshold'a yaklaşan hedefleri belirler; **max_stacks** değerine dokunmaz. |
| `UP06` | N | `UP04` | `DR02` | **Bulaşıcı Son** | Zehirli ölümde en yakın tek düşmana zayıflatılmış bir kopya taşıma; kopya kendi ölümüne yeni kopya hakkı doğurmaz. |
| `UP07` | N | `UP05` | `DR02` | **Yoğunlaştırma** | Yeni hedefe dağıtmak yerine var olan zehirli hedefin uygulama tutarlılığına odaklanır; alan yayılımı zayıflar. |
| `UP08` | Y | `UP06,UP07` | `DR02` | **DoT Kaynak Ayrımı** | Tick vuruşu ve tetiklenmiş status uygulaması combat log'da ayrı görünür; optimize edilmiş hedef seçimine veri sağlar. |
| `UP09` | N | `UP08` | `DR02` | **Zehirli Saat** | Belirli aralıkla gerçekleşen uygun tick reaksiyonlarının sırası daha öngörülebilir hale gelir; kök event artmaz. |
| `UP10` | K | `UP09` | `DR02` | **Salgın Doktrini** | Zehirli ölümde yayılım kapasitesi kazanılır, fakat doğrudan zehir hasarı azalır; her ölüm olayı tek jenerasyon. |
| `UP11` | K | `UP07+UC15` | `DR02+DF12` | **Yavaş Zehir** | Daha seyrek DoT tick fakat her uygun tick üzerinde daha güçlü tek graft; toplam olay bütçesi sabit. |
| `UP12` | N | `UP09,UP11` | `DR02` | **Temiz Çürüme** | Zehir stack tavanına dayanmış hedefler, fazladan stack denemesi yerine başka hedefe aktarım önceliği kazanır. |

### 4.7. Crafting — Olay Grafiği ve Simya

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UC01` | Y | `U01,U00` | `—` | **Olay Okuyucu** | Craft öncesinde geçerli host event konumu arasından tek etkin tetik noktası seçilebilir; seçilen donör yeteneği değişmez. |
| `UC02` | Y | `UC01` | `—` | **Kaynak Damgası** | Aşılanmış event'in ilk kaynak kimliğini koruyarak birden çok donörün aynı zararı çift saymasını engeller. |
| `UC03` | Y | `UC01` | `—` | **İlk Bağ** | Aynı grafikte iki geçerli host event varsa en erken veya en seyrek event'e graft önceliği verme seçeneği. |
| `UC04` | N | `UC02` | `—` | **Olay Çapa** | Tek graft, kaynak hedef öldüğünde boşa düşerse uygun başka hedefe bir defalık bağlanabilir. |
| `UC05` | Y | `UC03` | `—` | **Gecikmeli Uyarı** | Gecikmeli graft tetikleri anında işlem yerine kısa bir reaksiyon penceresine alınabilir; olay sıklığı buna göre sınırlandırılır. |
| `UC06` | N | `UC04` | `—` | **Kökten Gelen** | Zincirlenmiş grafikte host kök olayının etki taşıma verimi artar; alt event tekrarı sınırlanır. |
| `UC07` | Y | `UC05` | `—` | **İkinci Vuruşun Yeri** | Aynı hedefe iki vurma olayı varsa graft tetik önceliğini hedef değiştirme şartına bağlama seçeneği. |
| `UC08` | N | `UC06` | `—` | **Bağlayıcı Eşik** | Graft yeteneği, belirli status stack threshold'u geçince işleme girebilir; alt event sınırsız üretilemez. |
| `UC09` | Y | `UC07` | `—` | **Tekrar Filtresi** | Aynı hedefte peş peşe gelen aynı kaynak event'leri kısa pencerede birleştirerek gereksiz graft tüketimini önler. |
| `UC10` | N | `UC08` | `—` | **İki Evreli Tetik** | İlk uygun olay bir işaret kurar, ikinci uygun olay tek bir daha kuvvetli graft reaksiyonu yürütür. |
| `UC11` | Y | `UC09` | `—` | **Akış Sırası** | Aynı tick'te gelen farklı graft olayları için sabit deterministik öncelik uygular; etki sayısını artırmaz. |
| `UC12` | N | `UC10` | `DF03` | **Karmaşık İz** | İç içe graft zincirinde seçili tek dalın event izini derinlemesine optimize eder; bağlanmamış dalı aktaramaz. |
| `UC13` | N | `UC11` | `—` | **Zamanlı İletim** | Seçilmiş bir graft event'i kısa gecikmeyle kuyruğa alınabilir; karşılığında tetik frekansı azalır. |
| `UC14` | N | `UC12,UC13` | `DF13` | **Element Köprüsü** | Hazır dönüşüm tariflerinde hasar tipi dönüşümünü doğru olay basamağına taşır; status değişimi otomatik değildir. |
| `UC15` | N | `UC12` | `DF12` | **Periyodik Yolak** | Tick kaynaklı graftların etki verimi artar, doğrudan hit graft verimi azalır. |
| `UC16` | Y | `UC15` | `DF12` | **DoT Ritmi** | Tick tetikleri biriken duruma göre değil event önceliğine göre sıraya alınabilir; damage tick çifte sayılmaz. |
| `UC17` | N | `UC16` | `DF12` | **Yan Etki İzleği** | Tick üzerinde uygulanan ikincil status, kaynak yetenek kimliği ve bağlı alt-ağaç sınırını korur. |
| `UC18` | N | `UC17` | `DF21` | **Bileşik Hesap** | İki farklı mekanik family birlikteyse aynı düşmana her reaksiyonda ayrı bütçe yerine paylaşılan tek bütçe kullanılır, verim iyi dağılır. |
| `UC19` | N | `UC14` | `DF11` | **Zincir Mimarı** | Sekme üzerinde graftın ilk, orta veya son geçerli olayda tetiklenmesini seçebilme (tarifin izin verdiği konumlarda). |
| `UC20` | Y | `UC19` | `DF11` | **Hedef Defteri** | Zincir graftı gerçek vuruş hedeflerini tekrar vurmadan önce ziyaret edilmiş hedef listesini kullanır. |
| `UC21` | N | `UC18` | `DF13` | **Reaksiyon Tartısı** | Ateş/buz veya diğer gerçek fusion çiftlerinde iki status'u tüketme sırası açık seçilebilir; tarif buna izin vermeli. |
| `UC22` | N | `UC19` | `DF13` | **Dönüşüm Kapısı** | Dönüşüm tariflerinde hangi etki yüzdesinin hangi hasar türüne geçeceğini yalnız sabit seçenekler arasından belirler. |
| `UC23` | N | `UC20,UC21` | `DF18` | **Derinlik Disiplini** | Graft derinliği fazla olan ründe ilk iki reaksiyona daha çok verim, sonrakilere daha az verim paylaştırır; toplam bütçe değişmez. |
| `UC24` | Y | `UC23` | `DF15` | **Graft Haritacısı** | Nested graft'ta ilk uygun donör alt dalını önceliklendirme; seçili dal dışındaki graftlar etkinleşmez ve bütçe değişmez. |
| `UC25` | N | `UC23` | `DF17` | **Alan Kapıcısı** | M09 destekli **yeni** alan graftında giriş/çıkış event'lerinin hangisini ana tetik yapacağını seçer. |
| `UC26` | K | `UC18+UC23` | `DF18` | **Yaşayan Mekanizma** | En az iki farklı geçerli event family kullanan graftın kombinasyon etkinliği yükselir; her ek bağın bireysel katsayısı düşer. |
| `UC27` | K | `UC19+UC25` | `DF22` | **Usta Simyacı** | Tarif ve katalizör uygunsa tetik konumu + element dönüşüm koşulunu birlikte seçebilir; tek graft, aynı olay bütçesi. |
| `UC28` | K | `UC15+UC08` | `DF12` | **Kusursuz Döngü** | Periyodik zincirdeki mekanik paylaşımı verimli olur, ancak doğrudan vuruş olaylarının graft etkinliği azalır; sonsuz recursion yok. |

### 4.8. Kule — Savunma Mimarisi

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UT01` | Y | `U02,U00` | `—` | **Kule Saha Planı** | İlk yerleştirilen kuleye bütün dalga boyunca sabit öncelikli savunma rolü atanabilir; ilk kule değersizse rol sonraki dalgada değiştirilebilir. |
| `UT02` | Y | `UT01` | `—` | **Dış Hat** | Kaleden uzak kurulan kuleler ilk karşılaşma hedefini belirlemek için daha geniş rota ipucu kullanır. |
| `UT03` | Y | `UT01` | `—` | **İç Hat** | Kaleye yakın kuleler kritik yaklaşan düşmanı ayrı işaretler; her zaman en yakına saldırmak zorunlu değildir. |
| `UT04` | N | `UT02` | `—` | **Yol Kesici** | Uzun zikzak yol üzerindeki uygun kuleler, aynı düşmana iki ayrı noktadan vurma fırsatını hedeflemede kullanır. |
| `UT05` | N | `UT03` | `—` | **Son Siper** | Kaleye yaklaşan elit için en yakın iki kule kısa süre tek bir savunma hedefinde birleşebilir. |
| `UT06` | Y | `UT02` | `—` | **Uzun Nişan** | Menzil sınırındaki hedefler kaybolunca kule vuruşunu boşa tüketmek yerine sıradaki geçerli hedefi bulabilir. |
| `UT07` | Y | `UT03` | `—` | **Nokta Savunması** | Saldırıların çoğu belirli hücreye yöneliyorsa kuleler hedef önceliğini o konuma kilitleyebilir. |
| `UT08` | N | `UT04` | `—` | **Çapraz Ateş** | Aynı düşmanı farklı açılardan vuran iki kule, tekil kısa işaret üzerinden etkileşir; doğrudan düz hasar bonusu yok. |
| `UT09` | N | `UT05` | `—` | **Kale Muhafızı** | Son savunma hattında kontrol rünlerinin tekrar hedef seçme süresi iyileşir; uzak kulelerin erken hedefleme esnekliği azalır. |
| `UT10` | Y | `UT06` | `—` | **Boş Atış Yasağı** | Kule vuruşu menzilden çıkan hedef yüzünden boşa gidecekse mümkünse başka geçerli hedefe yönlenir. |
| `UT11` | N | `UT08` | `—` | **Kardeş Kuleler** | İki uygun farklı kule sınıfı aynı hedef işaretini paylaşabilir; bağımsız hasar kaynakları çifte sayılmaz. |
| `UT12` | N | `UT09` | `—` | **Geri Çekilme Planı** | Hedef tipi kritik değiştiğinde seçili kuleler dalga arasında alternatif öncelik düzenini otomatik önerir. |
| `UT13` | Y | `UT10` | `—` | **İlk Tehdit Uyarısı** | İlk elit görülünce tek kule hedefini geçici yüksek önceliğe almak için tek seferlik işaret verir. |
| `UT14` | N | `UT11` | `DT06` | **Komuta Merkezi** | Destek kule sınıfı varsa komşu kulelere yalnız mevcut destek işaretlerini iletir; graft event'leri yeniden tetiklemez. |
| `UT15` | N | `UT11,UT12` | `—` | **Birleşik Savunma** | Yakın konumlu farklı kule tipleri aynı hedefte mekanik iş birliği kurar; tek tür kule yığınına bonus vermez. |
| `UT16` | N | `UT04,UT13` | `—` | **Dağıtık Gözcü** | Birbirinden uzak kuleler aynı düşman kümesine gereksiz saldırmayı azaltır; komşuluk sinerjileri zayıflar. |
| `UT17` | Y | `UT14` | `—` | **Destek Bandı** | Support rün kaynağı ve ana saldırı rünü kaynakları ayrı kanalda işlenir, destek sonsuz çoğalmaz. |
| `UT18` | N | `UT15` | `—` | **Döngüsel Hedef** | Yakın kuleler tek güçlü hedefi durmaksızın vurmak yerine daha az vurulmuş hedeflere dönüşümlü geçebilir. |
| `UT19` | N | `UT16` | `—` | **Geniş Savunma** | Farklı yol bölümlerine yerleşmiş kuleler, grupları sırayla kontrol edecek hedefleme koordinasyonu kurar. |
| `UT20` | N | `UT17` | `DT04` | **Alan Üssü** | Alan taşıyan kule sınıfının etkin alanını komşu kule yerleşimine göre optimize etme seçeneği. |
| `UT21` | N | `UT18` | `DT05` | **İşaretçi Okçu** | İşaretçi kuleye öncelikli hedef veren diğer kuleler, hedef değişimini kontrollü izler. |
| `UT22` | K | `UT15+UT20` | `—` | **Tek Taç** | Aktif kule sınırı düşer; ana rün taşıyan az sayıda kulenin tekil etkileri güçlenir. Güç kaynağı sayısı artmaz. |
| `UT23` | K | `UT16+UT19` | `—` | **Dağıtık Krallık** | Uzak savunma hatları kendi hedefleme koordinasyonunu iyileştirir; yakın kule destek sinerjilerinin etkinliği azalır. |
| `UT24` | K | `UT17+UT21` | `DT06` | **Ortak Rezonans** | Seçili destek etkisi bir komşuya zayıflatılmış biçimde iletilir; iletilmiş etki tekrar iletilemez/yeniden graft başlatamaz. |

### 4.9. Tüccar — Ekonomi ve Teklif Stratejisi

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UM01` | Y | `U03,U00` | `—` | **Fiyat Hafızası** | **v1.1:** oyunda tekrar alımda fiyat artışı yoktur; bunun yerine her tüccar ziyaretindeki ilk alım 1 Mana Taşı ucuzdur (en az 1). |
| `UM02` | Y | `UM01` | `—` | **Pazar İncelemesi** | İlk tüccar ziyaretinde bir teklif satırını mevcut erişilebilir ürün havuzundan yeniden çekme; yeni rarity açılmaz. |
| `UM03` | Y | `UM01` | `—` | **Erken Sipariş** | İlk görülen tüccarda tek bir uygun teklifi sonraki ziyarete rezerve etme hakkı; bedel/koşul önceden görünür. |
| `UM04` | N | `UM02` | `—` | **Küratör** | Teklif sayısı azalırken farklı sınıf/ürünlerden en az birer temsilci tutmaya çalışan seçim havuzu. |
| `UM05` | N | `UM03` | `—` | **Kervan Ortaklığı** | Bir merchant'ı seçince sonraki ilgili merchant karşılaşmasında koşullu takip teklifi açılır. |
| `UM06` | Y | `UM02` | `—` | **Teklif Etiketi** | Bir yeniden çekimde iki ürün etiketinden birinin garanti temsil edilmesini seçebilme; ürün sayısı artmaz. |
| `UM07` | Y | `UM03` | `—` | **Fiyat Sabitleme** | Tek seçilen teklifi sabitleyince tekrar satın alma çarpanı yalnız bu işlem için önceden bildirilir; sınırsız sabitleme yok. |
| `UM08` | N | `UM04` | `DM10` | **Nadir Koleksiyoncu** | Rare erişimi açıksa merchant seçiminde daha az yaygın, ama uygun ürünü yüksek önceliğe alır; bilinmeyen rarity garantilenmez. |
| `UM09` | N | `UM05` | `—` | **Takas Defteri** | İki ürün kategorisini birbiriyle takas edebilen mevcut hazır sözleşme tekliflerini öne çıkarır; meta para kullanılmaz. |
| `UM10` | Y | `UM06` | `—` | **Eksiği Gör** | Eksik rün mekanik etiketini bir sonraki yasal tüccar teklif dağılımında öne alma; kapalı rün havuza girmez. |
| `UM11` | N | `UM07` | `—` | **Kısa Pazarlık** | Bir pahalı teklifi kabul etmeyip başka açık ürünü alırsan sonraki ziyarette küçük tekil pazarlık olayı tetiklenebilir. |
| `UM12` | N | `UM08` | `DM11` | **Yüksek Seçki** | Epic erişimi varsa yüksek rarity teklifleri için daha az teklifli fakat daha niş bir havuz kullanır. |
| `UM13` | Y | `UM09` | `—` | **Ürün Kaydı** | Teklif edilmeyen ürün yerine vazgeçilen bir ürünün fiyatını bir sonraki tek ziyarete kadar sabitleme; ürünün gelmesi garanti değil. |
| `UM14` | N | `UM10` | `—` | **Dar Uzmanlık** | Seçilen iki ürün tag'ine ağırlık verilerek build uyumu artar; diğer tag'ler tamamen dışlanmaz. |
| `UM15` | N | `UM11,UM12` | `DM13` | **Sözleşme Pazarı** | Koşullu satın alma görevlerini run içerisinde daha görünür kılar; başarı olmadan ödül verilmez. |
| `UM16` | K | `UM14+UM15` | `—` | **Pazar Hâkimiyeti** | Tüccar tekliflerine dayanan build'de ürün seçimi güçlenir, karşılığında normal savaş ödüllerinin bazıları düşer; KRP etkilenmez. |
| `UM17` | K | `UM12+UM15` | `DM16` | **Kara Pazar** | Riskli sözleşmelerin en özel seçki biçimini açar; alınan bedel görünür ve seçmelidir. |
| `UM18` | N | `UM14,UM17` | `—` | **Kervan Dedektifi** | Merchant gelişini kesinleştirmeden, görülen farklı merchant tiplerinden bir sonraki ziyarette eşleşen ticaret sözleşmesi önceliği elde etme. |

### 4.10. Yapılar — Keşif ve Kamp Okuma

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `US01` | Y | `U04,U00` | `—` | **Keşif Çerçevesi** | İlk keşfedilen POI etrafındaki birkaç erişilebilir hücreyi sis üzerinden açma; düşman kampını otomatik temizlemez. |
| `US02` | Y | `US01` | `—` | **Yolun Kokusu** | Keşfedilmiş patika üzerinde seçilen tek yöne POI keşfi ipucu sağlama; bütün yapıları otomatik açmaz. |
| `US03` | Y | `US01` | `—` | **Kamp İzi** | Daha önce öğrenilmiş düşman rolünün mevcut kamp içinde bulunup bulunmadığını sınırlı erken keşif bilgisiyle belirleme. |
| `US04` | N | `US02` | `—` | **Harabe Okuyucusu** | Harabeye girerken karşılaşma mı ödül mü olduğu konusunda tek ek ipucu gösterir. |
| `US05` | N | `US03` | `—` | **Düşman Kâşifi** | Önceden karşılaşılan düşman arketiplerinden yaklaşan dalga bileşimindeki baskın rolü belirtir. |
| `US06` | Y | `US02` | `—` | **Kabile Dili** | Göçebe Kabile'den harita gösterme hizmeti alınırsa kapsadığı alanın içindeki tek en yakın POI girişini ayrıca gösterir. |
| `US07` | Y | `US03` | `—` | **Mağara Haritacısı** | Gizemli Mağara'da kat sınırı, risk ve olası ödül sınıfını görünür kılar; maksimum 10 kat. |
| `US08` | N | `US04` | `—` | **Güvenli Keşif** | Gizli tehlike içeren POI'de ilk seçenek için daha açıklayıcı uyarı verir; ödül katlamaz. |
| `US09` | N | `US05` | `—` | **Tehdit Senaryosu** | Kamp arketipinden birine karşı dalga başlamadan savunma hedefleme preset'i önerebilir. |
| `US10` | Y | `US06` | `—` | **Gözlem Notu** | Kabilenin açtığı yeni alanda görülen rün/merchant/POI işaretlerini arşive ekler. |
| `US11` | N | `US07` | `—` | **Derinlik Kararı** | Mağarada bir kat daha ilerlemeden tahmini risk bandı gösterir; yeni kat limiti yaratmaz. |
| `US12` | N | `US08` | `—` | **Kadim Anlaşma** | Kadim Sunak'ta alternatif fayda/bedeli net gösteren özel karar kıyas ekranı kullanılır. |
| `US13` | N | `US09` | `—` | **Savunma Keşfi** | Bir kampın elit rolü belli olduğunda seçili kule sınıflarının uygun konumlarını önizler. |
| `US14` | N | `US10,US11` | `—` | **Gezgin Tarihçi** | Keşif zinciri sonunda içerik açılmış yeni POI türü görülürse birbirine bağlı olası sonuçları gösterir. |
| `US15` | N | `US12` | `—` | **Lanet Okuyucu** | Lanetli yazıt veya riskli yapıdan önce bir sonraki kampın hangi kuralının değişeceğini açıklar. |
| `US16` | K | `US13+US14` | `DS12` | **Tehlike Avcısı** | Gönüllü elit/özel yapı karşılaşmalarını daha sık seçilebilir hale getirir; karşılığında sıradan POI ödüllerinin seçenek sayısı azalır, KRP oranı artmaz. |
| `US17` | K | `US14+US15` | `DS14` | **Kadim Rehber** | Harita başlangıç bilgisi genişler; ilk savaşların run içi kaynak kazanımı azalır, meta KRP oranı sabit. |
| `US18` | N | `US16,US17` | `—` | **Patika Stratejisti** | Haritada yeni açılmış yol ayrımı seçeneklerini ilerleme ve savunma maliyetine göre karşılaştırır. |

### 4.11. Artifact — Eser Kombinasyonları

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UA01` | Y | `U05,U00` | `DA01` | **Eser Sözlüğü** | Aktif tek esere uygun rün/kule etiketi taşıyan savunma birimi varsa eserin ilk ilgili olayını o birime yönlendirme tercihi. |
| `UA02` | Y | `UA01` | `DA01` | **Etiket Köprüsü** | Aynı mekanik etiketi olan eser ve rün, bir defalık kaynak-etiket uyuşması olayı kazanır; efekt kendini tetiklemez. |
| `UA03` | Y | `UA01` | `DA01` | **Bütçe Göstergesi** | Takılan ilk eseri öncelikli veya gecikmeli tetikleme pozisyonuna alma; toplam uyum bütçesi değişmez. |
| `UA04` | N | `UA02` | `DA01` | **Çifte Uyum** | İki farklı eserin benzer etiket taşımaması durumunda tamamlayıcı etki için tekil bonus doğar. |
| `UA05` | N | `UA03` | `DA01` | **Odak Eseri** | Bir eseri baş eser seçerek bazı etkileşimleri ona önceliklendirir; diğer eserler tamamen kapanmaz. |
| `UA06` | Y | `UA02` | `DA01` | **Savaş Eseri Kaynağı** | Eser kaynaklı mekanikler, zaten işlenmiş aynı rün kaynağı olayını yeniden üretmek yerine farklı hedefe yönlenebilir. |
| `UA07` | Y | `UA03` | `DA01` | **Yuva Esnekliği** | Eser tetik sırası slot yerine önceden seçilen bir öncelik düzenine göre yürütülebilir; daha çok slot vermez. |
| `UA08` | N | `UA04` | `DA09` | **Koleksiyon Yankısı** | Farklı tema ailesinden iki eser birlikteyse aralarındaki uyum etkileşiminde bir defalık event doğar. |
| `UA09` | N | `UA05` | `DA09` | **Tek Eser Rotası** | Tek bir esere odaklanınca sıradan diğer eserlerden gelen yardımcı etkilerin bir kısmını ona bağlar. |
| `UA10` | N | `UA06` | `DA11` | **Rün Rezonansı** | Mekanik tag'i eşleşen eser, graft sonucuna küçük tekil utility event ekleyebilir; graft zincirine yeniden girmez. |
| `UA11` | N | `UA07` | `DA10` | **Kale Mührü** | Kale koruma etiketli eserler savunma hattının son bölümündeki kule hedeflemeye koşullu destek sağlar. |
| `UA12` | N | `UA08` | `DA17` | **Eser Hikâyesi** | Uyumlu set temaları bir aradaysa özel görev etkisi seçilebilir; kapalı eseri doğurmaz. |
| `UA13` | N | `UA09` | `DA01` | **Asil Yalnızlık** | Sadece bir eser takılıyken onun cooldown'lu temel mekanik etkisi farklı bir çalışma modu kazanır. |
| `UA14` | N | `UA10` | `DA11` | **Simya Bağışçısı** | Eserle ilişkilendirilmiş rün etiketi özel bir graft önceliğine yol açar; kalıcı crafting tarifini açmaz. |
| `UA15` | N | `UA11,UA12` | `DA09` | **Kutsal Hiyerarşi** | Eserlerin tetik sırası oyuncunun seçtiği iki öncelik grubuna göre düzenlenir; aynı event iki kere işlemez. |
| `UA16` | K | `UA13+UA14` | `DA01` | **Tek Kutsal Eser** | Kullanılabilir eser sayısı önemli ölçüde azalır; seçilen bir eserin sınıfına özgü mekanik modu güçlenir. |
| `UA17` | K | `UA12+UA15` | `DA17` | **Kırık Panteon** | Birbiriyle farklı aileden eserler birlikteyken çapraz reaksiyonlar kazanılır; aynı aile bonusları kısılır. |
| `UA18` | N | `UA15,UA17` | `DA01` | **Tanrıların Yankısı** | Aynı anda iki eser olayı tetiklenirse yalnız birini ana olay, diğerini sınırlı ikincil olay olarak uygular. |

### 4.12. Çapraz Kümeler — Hibrit Keystone ve Köprüler

| ID | Tür | Komşu(lar) | Keşif kapısı | Düğüm | Aktif etki / kural |
|---|:---:|---|---|---|---|
| `UX01` | N | `UC14+UT15` | `DF13` | **Büyülü Mühendis** | Fusion ile oluşan mekanik etiketleri, uyumlu kule sınıfının hedefleme kararını bir kez değiştirebilir. |
| `UX02` | N | `UC19+UE09` | `DF11` | **Fırtına Atölyesi** | Zincir sonunda üretilen uygun graft, farklı hedefe yönlendirilirse tetik zamanını değiştirir; event bütçesi aynı. |
| `UX03` | N | `UP09+US15` | `DR02+DF12` | **Çürümenin Saati** | Lanetli ya da keşfedilmiş kamp düşmanında zehir tikleri periyodik olayları biriktirir; nadir tek büyük reaksiyon zamanlanabilir. |
| `UX04` | N | `UI08+UF12` | `—` | **Donmuş Siper** | Donmuş düşmanı ateş eritmeden önce kale yakınındaki kuleler sırayla hedef önceliği alır; donma ve yanma aynı anda harcanmaz. |
| `UX05` | N | `UF08+UI08` | `—` | **Mevsim Çatışması** | Ateş ve buz kulelerinin aynı hedefe yönelik reaksiyon tercihi build'e göre seçilebilir. |
| `UX06` | N | `UW08+UE08` | `DF16` | **Su İletkenliği** | Yeni su alanı event'leri elektrik graftına yalnız geçerli katalizör varsa zincir kaynağı olabilir. |
| `UX07` | N | `UM14+UA08` | `DA09` | **Eser Antikacısı** | Tüccarda eser ararken eksik tag'leri vurgular; yeni eşya drop havuzu açmaz. |
| `UX08` | N | `UM05+US14` | `—` | **Gezginin Rotası** | Keşfedilmiş POI rotalarıyla merchant ziyaret kararlarını entegre eder; spawn garantisi vermez. |
| `UX09` | N | `US09+UM15` | `—` | **Kamp Stratejisti** | Kamp dalga rolü biliniyorsa sonraki tüccar teklifinde o role karşı bir savunma etiketi bir kez öne çıkar. |
| `UX10` | N | `UA11+UT21` | `DA01` | **Sur Emaneti** | Kale savunma eseri, kale yakınındaki özel savunma olayında yalnız bir sonraki işaretli hedefe tetik avantajı verir. |
| `UX11` | N | `UM09+UA14` | `DF18` | **Usta Alışverişi** | Tüccardan alınan hazır katalizör ya da eser, aynı run'daki tarif planına bağlanır ve eksik malzemeyi işaretler. |
| `UX12` | N | `UC22+UE12` | `DR14+DF13` | **Kadim Element** | G5 rün ile conversion tarifinin uyumlu reaksiyon etkisini daha iyi dağıtır; elde olmayan G5'i doğurmaz. |
| `UX13` | N | `UF10+UW09` | `—` | **Buhar Topçusu** | Ateş izi ıslak zeminde buhar alanına döner; alanlar birikince tek kontrollü alan seçilir, tüm yanmalar aynı anda patlamaz. |
| `UX14` | N | `UI06+UP07` | `DA11` | **Kırağı Damarı** | Donma çözülünce hedefteki zehir bir kez yoğunlaşır; sınırlı kontrol işareti, tekrar tetiklenmez. |
| `UX15` | N | `UE10+UW12` | `—` | **Uzak Fırtına** | Islak hedefler üzerinden giden zincirler, uzak kulelerin hedef listelerini tekrar etmemek için ortak öncelik etiketi kullanır. |
| `UX16` | N | `UP06+US13` | `DR02` | **Zehir Avı** | Zehir bulaşmış elit, keşfedilmiş kamp tehlike rolüne karşı kulelerin hedef önceliğini etkiler. |
| `UX17` | K | `UC26+UT22` | `DF18` | **Tek Simya Kalesi** | Az kule, derin mekanik fusion. Kule üst sınırı ve graft toplam olay bütçesi azalır; kalan birleşimler özel tetik verimi kazanır. |
| `UX18` | K | `UM16+UA17` | `DA17` | **Kutsal Pazaryeri** | Eser-temalı ticaret odaklı build daha niş ürün seçer; savaşın sıradan mana/taş ödülleri azalır, KRP değişmez. |
| `UX19` | K | `US16+UP10` | `DS12` | **Salgın Avcısı** | İsteğe bağlı elit karşılaşmalarında zehir salgını elitten bir kez daha yayılır; karşılığında sıradan POI'lerde zehir eşiği geç dolar. |
| `UX20` | K | `UF11+UW11` | `DF13` | **Buhar Fırtınası** | Su+ateş dönüşüm tariflerinden gelen uygun alan reaksiyonları güçlü kontrol sağlar; doğrudan hasar potansiyeli düşer. |
| `UX21` | K | `UI11+UP11` | `DR02+DF13` | **Soğuk Zehir** | Freeze tabanlı tetik ile yavaş DoT graftı özel bir kontrollü reaksiyona dönüşür; saldırı sıklığı düşer. |
| `UX22` | K | `UE11+UC27` | `DF22` | **Gök Simyası** | Gecikmeli az sayıda dev elektrik/meteor graft reaksiyonu; tek hedef odaklanma ve yüksek kaynak maliyeti. |
| `UX23` | N | `UA15+UT24` | `DA09` | **Kutsal Ağ** | Bir eserin destek etiketini komşu kuleye iletir; tekrar iletme ve zincir graft olayına sokma yasak. |
| `UX24` | N | `US18+UM18` | `—` | **Bilgili Kervan** | Görülen bir POI rotasını merchant sözleşmesine bağlayarak o run'da tek seferlik takas seçeneği tetikleyebilir; yeni tüccar spawn garantisi yok. |

## 5. Uzmanlık Ağacı bağlantı haritası, rekabet ve keystone çakışmaları

**v1.2 (20 Kas, kullanıcı: "dallar rastgele bağlı gibi, PoE2 gibi düzgün olsun"):** Uzmanlık Ağı halka düzeninde sektör sırası Ateş → Buz → Zehir → Yapılar → Tüccar → Eser → Kule → Crafting → Elektrik → Su (beş rün sektörü yan yana); hibrit köprüler yalnız **komşu** sektörleri bağlar. Komşu olmayanları bağlayan 10 hibrit, temasını taşıyan sektör korunarak komşuya yeniden bağlandı (UX03, UX04, UX09, UX10, UX11, UX12, UX13, UX14, UX15, UX19; eski önkoşullar `tools/meta/revisions.py` HYBRIDS_V12). Konumlar veride: `data/meta/specialization_layout_v1.json` (`tools/meta/spec_layout.py`).

**Topoloji:** Başlangıç yeminleri çevrede, `U00` ücretli ortak merkezde. Rün dalları kendi arasında `UC14/UC19/UC21/UC22` crafting merkezinden; kule `UT15/UT17/UT20`, tüccar `UM14/UM15`, yapı `US13/US14`, eser `UA10/UA15` üzerinden hibrit `UX01–UX24` çemberine uzanır. `UX` düğümleri yalnız “iki etkiden +%5” değildir; **iki bağımsız mekanik önkoşulunu** birleşik bir davranışa dönüştürür. Hibrit düğümler bağlantı bakımından AND koşulludur: biri sökülürse hibrit de pasif kalır ve profil onarım ister.

### 5.1. Aynı anda seçilemeyen ana doktrinler

| Exclusive group | Düğümler | Rekabet konusu |
|---|---|---|
| `tower_doctrine` | `UT22` Tek Taç / `UT23` Dağıtık Krallık | Az-dev kule vs uzaktaki çok kule |
| `electric_doctrine` | `UE10` Fırtına Ağı / `UE11` Göğün Çekici | Yayılım vs seyrek çok büyük reaksiyon |
| `cold_doctrine` | `UI10` Ebedi Kış / `UI11` Termal Çatlama | Kontrolü tutmak vs freeze tüketmek |
| `merchant_doctrine` | `UM16` Pazar Hâkimiyeti / `UM17` Kara Pazar | Güvenilir ekonomi vs bedelli yüksek risk |
| `artifact_doctrine` | `UA16` Tek Kutsal Eser / `UA17` Kırık Panteon | Tek eseri güçlendirmek vs çoklu aile |
| `fusion_doctrine` | `UC26` Yaşayan Mekanizma / `UC28` Kusursuz Döngü | Heterojen event grafiği vs özel DoT grafiği |
| `poison_doctrine` | `UP10` Salgın Doktrini / `UP11` Yavaş Zehir | Yayılım vs az, güçlü tick |

**Not:** Birtakım `UX` keystone'ları bu doktrinlerden birini önkoşul ister; o keystone seçilmişse aynı ana doktrinin alternatifini seçmek için bağımlı `UX` düğümü de kaldırılmalıdır. `UI11` ve `UF11` gibi element dönüşümleri, `feature_ready` olmayan tarif üstünde aktive edilemez. Active buffları aynı isimli run içi `tower_passive` ile çifte ölçeklemeye sokma; kendi ayrı `modifier_origin` alanı olsun.

### 5.2. Puan maliyeti ve kilitlenme denetimi

```text
profile.active = {selected_origin, optional U00, paid_nodes...}
profile.used_points = Σ active_cost(node), where only selected_origin cost 0
assert used_points <= account.specialization_capacity <= 48
assert all active non-root nodes reachable from selected_origin via active edges
assert all required_unlocks owned AND content feature_ready
assert for each (+) hybrid link BOTH referenced neighbor nodes active
assert at most 1 node per exclusive_group
```

Yemin değiştiğinde eski profil **silinmez**, seçilen yemine uygun profil yüklenir. `respec` yalnız run dışında ve ücretsizdir; başka yeminle uyumsuz var olan profil için **otomatik ücretli onarım yoktur**. Bir node fiyatı, KRP değil **profilde kullanılan uzmanlık kapasitesidir**. Her yeni kazanılan +1 kapasite bütün profillerde kullanılabilir; eski profillere otomatik düğüm atılmaz.

### 5.3. Beş somut, oynanışça farklı 48 puan rotası

| Profil | Başlangıç | Hedef keystone | Ana oynanış | Zayıf olduğu durum |
|---|---|---|---|---|
| **Fırtına Atölyesi** | Rün | `UE10` + `UX15` | Yaygın hedefleme, zıplayan zincirin kuleler arasında senkronu | Çok kalın tek boss / düşük hedef sayısı |
| **Donduran Kale** | Mimar | `UI10` + `UT22` | Kale yakınında az kuleyle uzun kontrol | Freeze dirençli elitler ve geniş eşzamanlı cephe |
| **Saf Simyacı** | Rün | `UC28` + `UP11` | Seyrek fakat güçlü tick-graft; doğru status hazırlığı | Hızlı ve kısa ömürlü düşman sürüleri |
| **Gezgin Pazar** | Kervan | `UM16` + `UX08` | Ticaret/ekonomi, ihtiyaç duyulan ürünleri seçme | Erken kamp baskısı, kısıtlı mana taşı |
| **Kadim Avcı** | Kâşif | `US16` + `UT23` | Harita bilgisiyle isteğe bağlı elitlerden güç kazanma | Erken bilgi azlığı, dağınık yerleşime uygun alan yokluğu |

**Önemli:** Bu satırlar otomatik hazır build dağılımı değil tasarım arketipidir. Gerçek 48 puanlı Node ID dizileri topluluk/playtest sonrası çıkarılmalı; erişilebilirlik testinde her belirtilen keystone'a seçilen kökten 48 puanın altında yol olup olmadığı doğrulanmalı. Örnek arketiplerin nerede üstün veya zayıf kaldığı combat telemetry ile desteklenmeli.

## 6. Crafting: ayrıntılı mekanik sözleşmesi ve örnek tarifler

### 6.1. Crafting'in üç katmanı

| Katman | Neyi değiştirir? | Örnek |
|---|---|---|
| **Lütuf** | Özelliğin/tarifin bulunabilirliğini açar | `DF11` zincir mühendisliği tarifi, `DF13` dönüşüm tarifleri |
| **Uzmanlık** | Açılmış tarifin olay yolu, risk/etki dağılımı veya hedef seçim kuralını değiştirir | `UC19` ilk/orta/son sekme, `UC15` periyodik odak |
| **Run içi crafting** | Gerçek rün, grade, donör seçimi, malzeme ve yetenek ağacını kullanır | Seçilmiş Meteor yeteneğini elektrik host'un uygun olayına graft etmek |

### 6.2. Crafting V3 için değişmeyen invariants

1. Host rününün kendi temel kimliği ve ana saldırı mekaniği korunur. Donör seçerken **bir** açık `ability_id` seçilir; yalnız ona bağlı aktif alt ağaç graft edilir.
2. Seçilmeyen donör kolları envantere atomik biçimde iade edilir; envanter kapasitesi ve başarısız craft rollback kontrolü çalışır. Başarısız işlemlerde eşya dupesi yoktur.
3. İç içe graft yapılabilir. Donör içindeki alt graftlar kaybolmaz, fakat seçilen yeteneğin bağı altında değillerse taşınmazlar.
4. Her graftın `source_event_id`, `root_event_id`, `generation`, `source_tower_id`, `ability_id`, `status_id` kimliği kayıtlıdır. Bir event kendisini root olarak yeniden başlatamaz.
5. Temel denge katsayısı `depth_power_factor` (mevcut sürümde kaynak modelde **0.72^depth**) ve event/chain limitleri atlanamaz. Uzmanlık düğümleri bu katsayıyı gizlice 1'e çıkaramaz; erişim ve etkinlik bütçesiyle çalışır.
6. Status `threshold` ve `max_stacks` **ayrı** alanlardır; Zehir G5'e dair mevcut güncel veri ve karar korunur. Bir uzmanlık pasifi stack cap'i sessizce değiştiremez.
7. Aynı tetik kaynakları iki kez hasar yazmamalı. `hit`, `dot_tick`, `status_apply`, `area_enter`, `area_exit`, `chain_hit`, `kill`, `freeze_enter`, `freeze_end` gibi event tipleri registry'de açık tanımlanır.
8. M09 (`area_enter/exit`) yalnız tarifte destekleniyorsa kullanılabilir. Eski Ateş İzi / Buz alanları otomatik yeniden davranışlandırılmaz.
9. Karmaşık crafting build'i tek kuleye tüm oyunu çözmemeli. Her aşılama için işlem maliyeti, kademe, event budget ve test edilmiş DPS oranı kaydedilir.

### 6.3. Yeni katalizörlerin örnek kontratları

| Katalizör | Lütuf koşulu | Girdisi | Çıktısı | Kullanım sınırı |
|---|---|---|---|---|
| **İletken Çekirdek** | `DF07+DF08+DF11` | Geçerli `chain_hit` event'li host, uyumlu donör | Graft'ın sekme sırasında izin verilen tek bir konuma bağlanması | Aynı kaynakta tek seçili konum; ekstra graft kopyası yok |
| **Süreklilik Özü** | `DF07+DF09+DF12` | `dot_tick` event'i olan host, geçerli donör | Periyodik reaksiyonun seyrek/yoğun modu | Toplam olay ve etkinlik bütçesi sabit |
| **Rezonans Kristali** | `DF07+DF10+DF13` | Farklı element/hasar tipi etiketleri | Açık dönüşüm şablonu | Hasar tipi ≠ otomatik status kazanımı |
| **Alan Mührü** | `DF16+DF17` | Yeni `area_enter/exit` event'i tanımlı yetenek | Alan giriş/çıkışa bağlı graft modu | Giriş/çıkış spam debounce; eski alan yeteneklerinde yok |
| **Kadim Bağ Özü** | `DF18+DF22` | Hazır yüksek-grade rün + özel reçete | Tek bir ileri dönüşüm | Yeni donör yetenek eklemez, mevcut bütçe korunur |

### 6.4. Somut birleşimler ve uzmanlık farkı

**(A) Ateş Yanması + Zehir G1/G2:** Temel mekanik fusion, doğru donör yeteneği seçilmişse burn tick üzerinde Zehir G1 uygulayabilir. G2'nin dönüşüm tarifi yanma tick/stack davranışını dönüştürüyorsa status overlay ile karıştırılmaz. `UC15` tick kaynaklı yolu güçlendirir; `UP11` seyrek ama büyük reaksiyon tercihidir; `UC28` doğrudan hasardan fedakârlık ederek periodik graft'ı öne alır. **Zehir G5 cap/threshold değişmez.**

**(B) Elektrik Sekmesi + Meteor:** Uygun `chain_hit` üzerinde donorun seçili meteor yeteneği graft edilir. `UC19` yalnız **tarifin izin verdiği** ilk/orta/son sekme noktasını seçtirir; `UE10` yaygın zincirleme, `UE11` güçlü son çarpma rolüne yöneltir. Bir zincirde her hedefe meteor çıkarmak serbest değil: *event bütçesi + meteor internal cooldown + kök kaynak dedupe* uygulanır.

**(C) Donma + Ateş İzi + Chill:** Buz/Freeze host üzerinde Ateş İzi donör yeteneği seçilip graft edilir, sonra ikinci işlemde (açılmışsa) uygun Chill graft eklenebilir. Mevcut crafting V3'te her işlem tek yetenek aktarır. `UI11` freeze tüketen farklı bir reaksiyon modu açabilir; `UF11` hasar tipini dönüştürür fakat status'u otomatik yaratmaz.

**(D) Su alanı + Elektrik:** Sadece **yeni M09 event'li alan** recipe hazırsa `area_enter` → elektrik graft reaksiyonu olur. `UW04`, `UW06`, `UX06` ile reaksiyon sırası/debounce ayarlanır. Mevcut Ateş/Buz alanlarına yeni entrance event'i uydurulmaz.

**(E) Saf tek yetenekli rün vs kompleks graft:** `UC26` çok farklı mekaniklerle tekil kural etkileşimi sağlarken bu karmaşıklığın maliyetini artırır; `UC28` Tick graftını derinleştirirken hit gücünden feragat ettirir. Az graft kullanan kulelerin avantajı `UT22` gibi kule sınırlı keystone'larla sağlanır; tek “bütün hasar bir kulede” metası olmamalı.

### 6.5. Denge bütçesi / olay örnek pseudo-kodu

```gdscript
# İLLUSTRATİF — mevcut API isimleri olmak zorunda değil.
func resolve_graft(root: CombatEvent, graft: GraftRecipe, profile: SpecialistProfile) -> void:
    if not graft.host_event_types.has(root.event_type): return
    if not account_unlocks.has_all(graft.required_discovery_ids): return
    if root.generation >= current_combat_event_generation_cap: return
    if event_budget.remaining(root.root_event_id) <= 0: return
    if event_dedupe.seen(root.root_event_id, graft.graft_instance_id, root.target_id): return
    if not is_recipe_event_compatible(graft, root): return
    event_dedupe.mark(root.root_event_id, graft.graft_instance_id, root.target_id)
    var effect := apply_profile_to_valid_recipe(graft, profile)
    # apply_profile must not add a new donor ability or change status max_stacks.
    event_budget.spend(root.root_event_id, effect.estimated_cost)
    event_queue.enqueue(effect)
```

**Deney protokolü:** Her katalizör/keystone için sıradan düşman, elit, tek boss, 100 düşmanlık sürü, bir adet yüksek-tier kule ve maksimum derin graft senaryolarında `damage_done`, gerçek kaynak `hit_count`, `dot_tick_count`, `event_queue_peak`, `invalid_graft_count`, `status_cap`, CPU/GPU frame time, ekonomik maliyet ölçülsün. Ortalama DPS kadar **gerçek dalgada öldürülen düşman**, boss TTK ve overkill de raporlansın. Açık combat log/source bilgisi olmadan yeni karmaşık fusion “başarılı” sayılmaz.

## 7. Yapı ödül havuzu entegrasyonu: mevcut dünyayla uyum

**Kritik:** Bu bölüm yeni yapı inşası istemiyor. Mevcut POI'ların ödül çözümleyicisine KRP kategorisi ekliyor. Yapı isimleri oyun prototipindeki gerçek isimlerden türetilmiştir; Seraph ayrı kilitli geleceğe aittir.

| Mevcut yapı | Mevcut temel rol korunur | KRP önerilen entegre yöntemi | Yapılmayacak şey |
|---|---|---|---|
| Göçebe Kabile (`nomad_clan`) | Mana Taşı karşılığı harita göstermek | Alternatif ücretli karar: harita bilgisi yerine küçük KRP ihtimali | Mevcut harita gösterme hizmetini kaldırma |
| Kadim Sunak (`ancient_altar`) | Seçmeli kutsama/ileride artifact | 3-kartlı seçenekte bir KRP armağanı opsiyonu | Mevcut ×1,5 kutsamayı sebepsiz silme |
| Terk Edilmiş Kervan (`abandoned_caravan`) | Keşif ganimeti | Riskli sandık/ganimet kartlarından birinde KRP | Aynı kartı tekrar tekrar toplama |
| Gizemli Mağara (`mystery_cave`) | En fazla 10 kat, risk artışı | Kat/karar ödül havuzunda düşük KRP şansı | Kat sınırını artırma, eski loot'u yok etme |
| Kutsal Rün Taşı (`holy_rune_stone`) | Tanrıların üç armağanından seçim | Üç armağandan **biri** KRP olabilir | Taşın kendisini meta para gibi envantere koyma |
| Seraph işaretli risk POI | Şimdilik artifact/endgame sonrası | Ancak ilgili keşif ve `feature_ready` olunca özel KRP yerine gelen kozmetik/tema havuzları düşünülebilir | Erken run'a varsayılan Seraph veya map boss koyma |
| Yeni gelecek POI'lar (`DS07–DS19`) | Her birinin kendine özgü karar mekaniği | Yalnız açık `reward_hrp` outcome varsa | Tekrar eden “sadece para veren kutu” oluşturmama |

### 7.1. Yeni loot table uygulama örneği

```json
{
  "poi_pool_id": "ancient_altar_reward_v2",
  "feature_ready": true,
  "existing_outcomes": "KEEP_UNCHANGED_FROM_REGISTRY",
  "new_outcome": {
    "id": "ancient_altar_sacred_shard_choice",
    "type": "meta_currency_choice",
    "currency_id": "hrp",
    "quantity": 1,
    "weight_target_percent": 16,
    "exclusive_choice_group": "altar_three_choices",
    "required_account_unlocks": [],
    "max_claim_per_poi_instance": 1,
    "persistent_claim_ledger": true
  }
}
```

`weight_target_percent` yeni havuz normalize edilirken **eski ödül ağırlıklarına göre** hedeflenir; doğrudan var olan JSON'a körlemesine yüzde ekleyip %100'ü aşırma. POI 3 karta sahip ise aynı outcome ID'sini üç kartın hepsine birden koyma. Endgame KRP ağırlıklarını doğrudan artıran uzmanlık yoktur; yapı uzmanlığı daha iyi risk bilgisi veya alternatif ödül fırsatı sağlayabilir ama garantili ücretsiz para üretmez.

### 7.2. Kamp bossu drop örneği

```json
{
  "table_id": "camp_boss_meta_v1",
  "drop_rolls": 1,
  "by_biome": {
    "1": {"chance": 0.40, "quantity": [[1, 1.0]]},
    "2": {"chance": 0.55, "quantity": [[1, 1.0]]},
    "3": {"chance": 0.70, "quantity": [[1, 0.8], [2, 0.2]]}
  },
  "first_account_boss_guarantee": 1,
  "boss_pity_failures": 3,
  "reward_multiplier_eligible": true,
  "claim_scope": "account_once_per_run_map_camp_boss"
}
```

1. Boss'un kendi drop tablosu roll edilir (ilk hesap garantisi / pity uygulanır). 2. Kamp reward pipeline bu tekil sonuç kaydını alır. 3. Hücum Et başarıyla tamamlandıysa `camp_reward_multiplier=2` **quantity** üzerine uygulanır; olasılık tekrar zar atmaz. 4. Meta wallet işlemi *tek txn* ile yapılır. 5. Görsel ödül penceresi txn ID'yi okuyup doğru miktarı gösterir. 6. `run_end` cüzdanı tekrar kredilendirmez.

### 7.3. Düşük oran / zorluk ilişkisi

Lanet Atlası ve uzmanlıklar, KRP üretiminde “zor zorluğu seçen tek verimli build” tuzağı yaratmamalı. Lanet Atlası ilk defa tamamlanan büyük başarılar için **sabit tekil KRP ödülü** verebilir; tekrar eden bonuslar düşük ve kontrollüdür. Uzmanlıkları “+KRP %20” şeklinde tasarlamıyoruz. Savaş zorluğu ne kadar artıyorsa normal run içi ödüller bir ölçüde gelişir; meta ağacı açmak için her defasında ölümcül laneti seçmek zorunlu değildir.

## 8. Zorluk ve endgame: Lanet Atlası iki ağaçtan ayrı

`D12` bir keşif **erişim kapısıdır**. Lanet Atlası'nın kendi zorluk seçenekleri / tehdit puanları bulunur; fakat KRP ile her lanete tek tek stat satın alma zorunluluğu yoktur. Atlas ilk üç-biyom tamamlamadan sonra açılır. `DE06–DE10` yeni **türler/karşılaşma aileleri** açar; ana Uzmanlık Ağı'nın %48 vs düşman HP gibi sonsuz çarpanlarını eklemez.

| Lanet ailesi | Gerçek oynanış değişikliği | Denge sınırı |
|---|---|---|
| Kalabalık Saldırı | Daha çok eşzamanlı düşman ve yol yoğunluğu | Sadece HP katsayısı değil; spawn CPU sınırına saygı |
| Seçkin Kamp | Belli kamplarda elit rolü ve davranışı | Erken biyomda zorunlu değil |
| Kıtlık | Run içi mana/taş ödülü alternatifleri | KRP drop tablosu şeffaf kalır |
| Tüccar Pazarlığı | Yüksek fiyat ve özel riskli teklif | Oyuncu merchant kullanamaz hale gelmez |
| Karanlık Harita | Gözetleme/keşif bilgisi kısıtlı | Yapıların tamamen yok olmasını sağlamaz |
| Kadim Boss | Yeni telegraphed boss davranışı | Aynı boss'u görünmez/önlenemez yapmaz |
| Son Siper | Kale dayanımı/risk kuralı değişimi | Tek vuruş haksız kayıp olmaz |
| Çifte Kuşatma | Dalga zamanlamasıyla farklı baskı | `Hücum Et` için çarpanları sonsuzlaştırma |

**Ödül disiplini:** Her lanetin ek özel ödülü UI'da açık görünür. Toplam meta gelir simülasyonu ayrı yapılır. Üç biyomun toplam süresi uzarsa alternatif boss rotaları, elit görevleri, yapı seçimleri veya daha sert ama hızlı run varyantları düşünülebilir; aynı üç haritayı her zaman sonsuz farm yaptırmak zorunda değiliz.

## 9. Teknik mimari / veri modelleri

### 9.1. Mantıksal servisler

| Modül | Tek sorumluluk | Arayüz |
|---|---|---|
| `MetaWallet` | KRP toplam/harcanan/mevcut, idempotent txn defteri | `grant_once(txn_id, amount)` / `spend_once(txn_id, cost)` |
| `DiscoveryCatalog` | Lütuf node'ları ve dependency DAG doğrulama | `can_unlock(id)` / `purchase(id)` |
| `SpecializationCatalog` | Uzmanlık graph + maliyet + exclusive + gate | `validate_profile(profile, account)` |
| `BuildProfileStore` | 6+ profil, oath, aktif ID'ler, planlanan rota | `select(profile_id)` / `copy` / `reset` |
| `MetaRewardResolver` | Kamp bossu ve POI havuzu KRP üretimi | `roll_deterministic(source_context)` |
| `LootEligibilityFilter` | Rün/kule/artifact/merchant havuzları için kalıcı unlocklar | `is_eligible(entry, account)` |
| `ModifierPipeline` | Uzmanlık etkilerini gerçek combat event'ine uygular | `modify_event(event, loadout_snapshot)` |
| `CraftRecipeRegistry` | V3 seçili donör + katalizör/tarif/graft gate | `list_compatible(host, donor, event)` |
| `ProgressionMigrator` | Eski kayıtların yeni meta katmana güvenli geçişi | `migrate(save_version)` |

### 9.2. Save veri örneği

```json
{
  "meta_progression_version": 1,
  "currency": {
    "hrp": {"earned_total": 12, "spent_total": 8, "balance": 4}
  },
  "discovery_unlocked": ["D00", "D01", "D02", "D03", "DR01", "DR02"],
  "specialization_capacity": 5,
  "selected_profile_id": "rune_chain_v1",
  "profiles": [{
    "id": "rune_chain_v1",
    "name": "Fırtına Atölyesi",
    "oath_id": "oath_rune",
    "active_node_ids": ["U00", "U01", "UE01", "UE02", "UC01", "UC02"],
    "planned_node_ids": ["UE04", "UC04"],
    "validation_state": "valid"
  }],
  "reward_claims": ["run1:map1:camp2:boss:meta_v1"],
  "first_boss_meta_granted": true,
  "boss_pity_failures": 0,
  "poi_pity_misses": 1
}
```

**Bu JSON yalnız şema örneğidir.** Örnekteki `specialization_capacity=5`, `U00` geçidi + 4 adet 1 puanlık node ile tutarlıdır. Yalnız seçili yemin girişi (`U01`) ücretsizdir. Oyun save'ine gerçek `run_id`, txn, seeded RNG ve yapı claim ledger eklenir. `earned_total - spent_total = balance` invariantı korunur. KRP ile +1 kapasite işlemi `specialization_capacity` ve `spent_total` alanlarını tek transaction'da günceller.

### 9.3. Veri tanımları ve registry eklentileri

```yaml
currency:
  id: hrp
  persistence: account
  tradable: false
  shared_between_discovery_and_specialization: true
  icon_role: golden_rune_fragment
  drop_sources: [camp_boss, poi_reward_choice, first_time_achievement]

discovery_node:
  id: DF13
  cost_hrp: 2
  parents_all: [DF10, DR12]
  required_achievement: null
  feature_ready: false   # gerçek dönüşüm tarifleri uygulanmadan satın alınamaz
  grants: [recipe_group:element_conversion]

specialization_node:
  id: UC14
  active_cost: 2
  neighbors_any: [UC12, UC13]
  required_discovery_all: [DF13]
  exclusive_group: null
  effects: [event_router:element_conversion_bridge]

build_profile:
  selected_oath: oath_rune
  selected_origin: U01
  active_ids: [U00, U01, UC01, UC02]
  used_points: 3
  planned_route: [UC04, UC06]
```

Gerçek düzende Lütuf `parents_all` ve `parents_any` ayrı, Uzmanlık `neighbors_any` ve `requires_active_all` ayrı alan olmalı. `U00` merkez geçidi **1 uzmanlık puanına mal olur**; sadece seçili origin ücretsiz köktür. Kodu katalog tablosundaki açıklama metnini `if contains("poison")` gibi parse ederek yapma; her event'in **typed effect id / parameters / cooldown / restriction** kaydı olsun.

### 9.4. Alt sistemlerden örnek integration noktaları

- **Run başlangıcı:** `oath_id`, `profile_id`, `active_specialization_ids`, erişilebilir discovery snapshot, rune reward focus, difficulty modifiers; bu snapshot run boyunca immutabledır.
- **Loot oluşturma:** `discovery_unlocked` → `content_id` eligibility → rarity roll → kullanıcıya seçenek. Kilitli Legendary kule ihtimali **0**; geçiş sonrası >0. Shop açık olmayan ürünü gösterebilmez.
- **Combat:** effect pipeline kaynak sıralaması `base ability → grade data → graft v3 → tower passive → specialization rules → artifact rules → enemy mitigation → combat log`; bazı event hook'ları özel sıralama gerektirdiğinde typed priority ile çöz. Çifte etkiler kayda alınır.
- **Camp end:** boss sonucu önce tekil şans hesabından, sonra Hücum ×2 miktar çarpanından geçer; KRP anında meta wallet'a tek kez ödenir.
- **POI:** seçim UI reward outcome ID'sini `MetaRewardResolver`a iletir; UI kapanınca değil, kararlaştırılmış outcome event'inde tek kez ödeme yapılır.
- **Save migrations:** Eski oyuncuların elinde mevcut olan content ID'ler yeni Lütuf kilidine takılmasın; old saves içindeki sahip olunan şeyler `legacy_unlocked_content` olarak tanınır. `passive tree` config ID sabittir; rename yalnız locale key'de yapılır.

## 10. Tasarım diyagramları (Mermaid; koddan üretilebilir)

### 10.1. Lütuf — kalıcı keşif alanları

```mermaid
flowchart LR
  D00((Lütuf Çekirdeği)) --> R[Rün aileleri ve grade'ler]
  D00 --> F[Crafting teknolojileri]
  D00 --> T[Kule gövdeleri ve rarity]
  D00 --> M[Tüccar ve ürün havuzları]
  D00 --> S[Yapılar / POI]
  D00 --> A[Kutsal eserler]
  D00 --> E[Endgame]
  R -->|DR12| F
  F -->|DF18| R
  T -->|DT14| M
  A -->|DA09| M
  F -->|DF07| S
  S -->|DS19| E
  A -->|DA01| E
  E -->|DE05| D12[Lanet Atlası kapısı]
```

### 10.2. Uzmanlık — beş giriş, karmaşık çapraz bağlantılar

```mermaid
flowchart TB
  U00((Kader Geçidi / 1 puan)) --- U01[Rün başlangıcı]
  U00 --- U02[Kule başlangıcı]
  U00 --- U03[Ticaret başlangıcı]
  U00 --- U04[Keşif başlangıcı]
  U00 --- U05[Eser başlangıcı]
  U01 --- F[Ateş / Buz / Su / Elektrik / Zehir]
  U01 --- C[Olay ve Crafting]
  U02 --- T[Kule mimarisi]
  U03 --- M[Merchant seçimi]
  U04 --- S[POI / kamp keşfi]
  U05 --- A[Artifact etkileşimi]
  F --- X[Hibrit 24 büyük düğüm]
  C --- X
  T --- X
  M --- X
  S --- X
  A --- X
  X --- Y[Köprülerle yeni build rotası]
```

Diyagramlar anlaşılır yüksek seviye özetlerdir; **gerçek bağlantı verisi** Bölüm 3–4'teki düğüm tablolarıdır. Godot UI edge'leri oradan türetilmiş JSON kaydından çizer; diyagram ve runtime graph ayrı hardcode edilmez.

## 11. UI ve oyuncu akışı

### 11.1. Metagame ana ekranı

- İki büyük sekme: **Lütuf Ağacı** (altın/krem) ve **Uzmanlık Ağı** (mavi/gümüş). Sol üstte KRP bakiyesi, kazanma kaynakları tooltip'i ve run sonu ödül özeti. Bu renkler kullanıcı arayüzündeki mevcut cozy, sade estetiğe uydurulur; çok detaylı gotik PoE arayüzü kopyalanmaz.
- Keşif sekmesinde her node'un simgesi somut açılımı gösterir: rün, grade mührü, kule gövdesi, tüccar teklifi, yapı/POI, eser, özel tarif. “+%2” yazılı gereksiz küçük node yok.
- Uzmanlıkta pasif node ikonları küçük; Notable daha görünür; Keystone büyük gravür halkası. Yalnız seçili profildeki aktif yol ışıklanır; alınamayan rota mat kalır. Hover paneli **hangi olayın nasıl değiştiğini** örnekle anlatır, bedel/önkoşul görürsün.
- Zoom, odak butonu, minimap, bölge filtresi, gerektiğinde açılabilen node arama. Görsel yoğunluk oyun kamerasına değil, bağımsız tam ekran meta görünümüne konur.
- Başlangıç seçimi ekranında önce **Yemin + Profil + Ödül yönelimi + Zorluk (açıksa)** gösterilir. Aynı yapılandırmayla tekrar başlatmak için bir **Tekrar Oyna** aksiyonu bulunur; ağaca her seferinde girme zorunluluğu yok.

### 11.2. Kullanıcı yolculukları

**İlk başarısızlık:** İlk run biter, ilk KRP kazandıysa hesabında kalır. “Lütuf Ağacı'nda neyi keşfedeceksin?” kartı gösterilir; bir önerilen node üzerinde oyun açıklama yapar. Oyuncu direkt tekrar başlatabilir.

**İlk başarılı boss:** İlgili KRP garantisi ekranda kaynağıyla görünür. Yeni gelen puanı Lütuf keşfi veya Uzmanlık kapasitesi için kullanabilir; yanlış harcama korkusu varsa profil değişimleri ücretsiz olduğu özellikle gösterilir.

**Deneyimli oyuncu:** Menüde kayıtlı profil `Donmuş Kale` seçili kalır. Run biter, “Tekrar Oyna” ile **hiç node tıklamadan** aynı profil yüklenir. Yeni kurgu istediğinde profil kopyalar, yalnız ilgili 5–10 pasifi değiştirir.

**İçerik keşfi:** Lütuf'tan Legendary kule mimarisi açılır. Aynı run henüz başlamadıysa yeni içerik yeni run'ın loot eligibility snapshot'ına girer. Önceki run'ın RNG/loot havuzu geriye dönük değiştirilmez.

### 11.3. Bildirimler ve hata durumları

- `KRP +2 — Kamp Bossu, Hücum Et` gibi drop kaynağı açıkça yazılır. `+2` bir kez para yazılmalıdır.
- `Bu düğüme ulaşmak için önce DF13 gerekli`, `Uzmanlık kapasitesi 36/48`, `Seçili yeminle bağlantılı yol yok` gibi açıklayıcı kilit tooltip'leri.
- İçerik hazır değilse `Yakında` ve farklı simge göster; harcanabilen KRP maliyeti gösterip satın almaya izin verme.
- Respec dalı bağlantıyı koparıyorsa “Bu değişiklik 5 ilişkili node'u da devre dışı bırakacak (12 puan geri verilecek)” şeklinde etkisini net belirt.
- Cüzdan write başarısızsa pop-up gösterilmiş diye para kazanılmış kabul edilmez; txn state ile retry yapılır ve aynı reward tekrar iki kez kredilenmez.

## 12. QA, metrikler, kabul kriterleri

### 12.1. Otomatik içerik doğrulama

1. **Lütuf DAG testi:** Bütün parent ID'ler mevcut; döngü yok; her hazır node kökten erişilebilir; satın alma önkoşulları tam; `feature_ready=false` node para tüketemez.
2. **Uzmanlık graph testi:** Tüm edge ID'ler mevcut; kökten ulaşılabilir olmayan node yok; `AND` hibrit önkoşulları kontrol edilir; hiçbir profilde 48 sınırı aşılmaz; exclusive gruplar doğru çalışır.
3. **Profil testi:** 6+ profil oluştur/kopyala/adlandır/kaydet/yükle, yemin değiştir, oyun kapat-aç, crash recovery, respec ve planned route; her durumda eskisi korunur.
4. **Lütuf/loot filtre testi:** İlk dört rün görünür; kilitli diğer aile/G5/Legendary kule/artifact görünmez; keşif alınca doğru havuz açılır; eski save'in hazır eşyası kilit yüzünden silinmez.
5. **KRP deterministik testi:** Aynı run ve boss ID'si tekrar roll edilmez; duplicate callback, save/load, reload, ölüm, Hücum için tam tekil ledger; earned−spent=balance.
6. **Pity testi:** İlk boss garantisi, 3 başarısız boss sonrası garanti, 4 uygunsuz POI sonrası teklif; reset koşulları; önceki pity durumları saved persist.
7. **POI testi:** Mevcut 5 POI temel davranışı korunur; KRP yalnız açık outcome olabilir; POI ödül seçimiyle farkında olmadan ekstra para düşmez. Gizemli Mağara 10 kat sınırı korunur.
8. **Hücum Et testi:** Normal boss drop miktarı `x`; Hücum başarısında `2x`; şans tekrar roll edilmez, boss ödülü ikinci kez verilmez. Boss 0 çıkarsa Hücum için 0 kalır (ilk garantisi/pity hariç).
9. **Crafting invariants:** Donör tek seçili yetenek + bağı; iade atomik; V3 legacy; geçersiz event reddi; M09 yalnız yeni tarifte; status cap/threshold ayrımı; recursion sonlu ve event queue tavanı korur.
10. **Ekonomi testi:** Uzun dönem simülasyonda ortalama KRP/run, ilk keşfe ulaşma süresi, 48 puan kapasitesine süre, tüm Lütuf'a süre, Hücum odaklı ile normal oyuncu farkı, reset savunması.
11. **Performans testi:** 100+ düşman, alan ve DoT etkileşimleri, çoklu kule; event queue_peak, frame time, hafıza, combat log kaynak bütünlüğü.
12. **Erişilebilirlik testi:** 85% UI scale, küçük ekran, mouse/klavye/gamepad, renk körlüğü, kilit ikonu, zoom ve tooltip pozisyonları.

### 12.2. Telemetri event'leri

| Event | Önemli alanlar | Neyi ölçer? |
|---|---|---|
| `meta_currency_granted` | source_type, amount, original_amount, doubled, run_id | KRP nereden/kaç çıktı, Hücum farkı |
| `meta_currency_spent` | tree, node_or_capacity, cost, balance | Oyuncular neye yatırım yapıyor |
| `discovery_node_purchased` | node_id, previous_count, run_count | İlk keşif ve içerik ilerleme temposu |
| `specialization_profile_selected` | oath, profile_id, active_nodes, used_points | Her seferde sıfırdan yapıyor mu? |
| `specialization_respec` | nodes_removed, nodes_added, before_after_power | Respec kullanımı ve ağacı değiştirme yoruculuğu |
| `craft_result` | host, donor_pick, nested_depth, catalysts, event_budget | Crafting derinliği/başarısı |
| `combat_effect_fired` | root_id, source_id, type, damage, target_count | Gerçek mekanik fusion ve hasar kaynağı doğruluğu |
| `camp_completed` | boss, rush_flag, waves_merged, rewards | Hücum riski/ödül dengesi |
| `poi_choice_resolved` | poi_type, offered, selected, wallet_txn | Yapı havuzu kullanım ve KRP ekonomik katkı |

### 12.3. Denge kabul sınırları (ilk hedef, tasarım hipotezi)

- İlk 3 run içerisinde hesapların büyük çoğunluğunun en az bir anlamlı Lütuf keşfi ve bir anlamlı uzmanlık tercihi görmesi hedeflenir.
- Aynı biyom/tehdit seviyesi altında beş yemin profilinin hepsi oyunu bitirebilmeli; tek meta profilin tam hâkimiyeti dengelenmeli. Her build'in güçlü ve zayıf düşman rolü olmalı.
- Hazır yeni mekanikleri açmak *run içi* rün bulma/crafting önemini ortadan kaldırmamalı. Legendary kule erişimi, tüm run'larda otomatik Legendary kule demek değildir.
- KRP elde etmek için zorunlu tek kaynak veya tek yapı tipi olmasın. Yapı vs boss dağılımı ve pity ölçülsün; Hücum ödülü cazip ama deneyimsiz oyuncuyu oyundan soğutacak zorunlu meta farm yoluna dönüşmesin.
- Combat olay sayısı, rün/tower dmg grafiği ve oyunda gerçekten öldürülen düşman sayısı aynı telemetride izlenmeli. Yeni bir pasifin tanımda yazan etkisi combat log'da görülemiyorsa başarı olarak işaretleme.

## 13. Uygulama sırası (sistem hazır olmadan bütün node'ları açma)

| Sprint | Uygulama | Geçiş koşulu |
|---|---|---|
| P0: Altyapı | Currency ID, güvenli wallet/ledger, boss/POI hook, drop UI, deterministik RNG, save migrasyonu | Çifte grant yok; eski ekonomi bozulmuyor |
| P1: Lütuf Çekirdeği | Kök, 4–5 ana içerik dalı, gerçek registry feature gate, ilk 25–35 **hazır** node | Kilitli içerik loot'a girmiyor; oyuncu ilk run'larda keşif görüyor |
| P2: Uzmanlık V1 | Graph motoru, 5 yemin, 6 profil, 48 kapasite, ilk 50–65 oynanabilir node ve 6 keystone | Run'lar arası yeniden inşa zorunlu değil; her başlangıç geçerli |
| P3: Crafting Derinliği | DF katalizör/tarifleri, UC event router, özel element fusion, DevMode telemetry | V3 testleri ve event-budget testleri geçiyor |
| P4: İçerik Havuzları | Gerçek mevcut rune/tower/merchant/structure/artifact ID eşleme ve hazır içerik açılımı | 4 tüccar, 5 POI, 8 eser yuvası; feature-ready tutarlılığı |
| P5: Dev Ağaç | Tam katalog graph verisi ve hazır mekanikler, hibrit keystone'lar, çoklu build backtest | Hiç ölü/bağlantısız düğüm yok; başlıca build'ler denenmiş |
| P6: Endgame | Lanet Atlası, boss varyantları, ileri yapılar ve tehdit dengesi | Tekrarlı farm ve günlük grind zorunlu değil |

**Geliştirme prensibi:** Belgedeki her düğüm bir **tasarım hedefi**. Yeni oyun mekanikleri tamamlanmadan sırf ağaç büyük görünsün diye tıklanabilen boş node koyulmaz. `feature_ready` bayrağı, oyuncuya henüz uygulanmamış bir şeyin KRP ile satın aldırılmasını engeller. Önce iki farklı rün build'i ve bir kule/economy build'i oyun içinde gerçekten farklı hissettirmeli; sonra tüm ağacı genişlet.

## 14. Kesinleşen kurallar ve tasarım parametreleri

**Bu belgeyle önerilen sabit davranışlar:** Tek kalıcı currency KRP; iki ayrı ağaç; Lütuf %100 tamamlanabilir; Uzmanlık 48 puanla sınırlı ama profiller kalıcı; ücretsiz profil değiştirme; bir kez satın alınan uzmanlık kapasitesi tüm profillerde ortak; KRP boss ve mevcut yapı ödül havuzlarından; ilk boss garantisi; deterministik drop, pity, bir kez grant; Hücum'da KRP dahil ödül miktarı ×2; mevcut Mana ve Mana Taşı korunur; V3 tek seçili donör yeteneği, event/stack bütçeleri korunur.

**Playtest gerektiren parametreler:** Drop yüzdeleri, ilk boss garantisi dışındaki pity eşikleri, 48 uzmanlık tavanı, node maliyetleri, başlangıç yemin güçleri, keystone güç/bedel oranları, slot uyum bütçesi, KRP/run hedef süresi ve combat event zamanlamaları. Bu sayılar ilk sürüm denge önerisidir; mevcut oyunun ölçülmüş sonuçları değildir.

**Ürün kararı:** Uzmanlık ağacı her run sıfırlanmayacak. Oyuncu isterse yüzlerce node arasından karmaşık yeni rota çizer; istemezse kaydettiği beş farklı build'den birini seçip tek tıkla tekrar oynar. Kalıcı KRP kaynağı yalnız yeni imkânlar açar, sonsuz doğrudan DPS çarpanına dönüşmez. RuneCraft'ta gerçek güç, run sırasında kurulan kule + rün + mekanik crafting + artifact + harita bilgisi bileşiminden gelir.


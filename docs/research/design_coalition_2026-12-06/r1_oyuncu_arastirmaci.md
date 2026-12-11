<!-- oyuncu_arastirmaci · codex c1 gpt-6-luna -->
# S1. TEŞHİS — En önemli 6 sorun

1. **Harita yatırımı bölünmüş: dört yol dört ayrı savunma istiyor.**  
   Kanıt: yolların ana kolları arasında en az 3 karo bırakılıyor ve ölçümde hiçbir hücre iki ana yolu aynı anda görmüyor; kamplar en az üç yola dağıtılıyor (`docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md:50-67`; brief’teki yol ölçümü).  
   **Oyuncu bunu şöyle yaşar:** Bir yola yaptığı yatırım ötekine yardım etmediği için kale savunmak yerine dört ayrı küçük savunma kuruyormuş gibi hisseder.

2. **Oyuncu kule kuruyor ama hasarı birkaç kule veriyor.**  
   Kanıt: üç gerçek koşuda 4–6 kuleden yalnızca 1–3’ü hasar veriyor; Sentinel baskın, kalan kuleler başka yolda, menzil dışında veya rünsüz kalıyor (`docs/research/balance_playtest_2026-12-06.md:16-22`). Destek gövdeleri saldırmıyor; örneğin Çekirdek ve Nabız saldırı yerine güçlendirme sağlıyor (`data/supporter_bodies_v1.json:1-25`).  
   **Oyuncu bunu şöyle yaşar:** “Canavar kule + iki destek” en mantıklı düzen olunca diğer kuleler yatırım değil, masraf gibi görünür.

3. **Zorluk birkaç boss sızıntısına sıkışmış.**  
   Kanıt: normal dalgalarda oyuncu düşmanların tamamını öldürüyor; boss kaçağı 4–10 kale canı, yani kalenin %20–50’sini götürebiliyor. Bazı erken şampiyonlar canlarının yalnızca %8–67’si alınmışken kaçmış (`docs/research/balance_playtest_2026-12-06.md:11-18`).  
   **Oyuncu bunu şöyle yaşar:** İyi giden savunma tek bir rota veya menzil hatasıyla bir anda kayıp durumuna döner; ustalık ile sonuç arasındaki bağ bulanıklaşır.

4. **Model A savaş gerilimini azaltıyor; hazırlık kararları bu boşluğu doldurmuyor.**  
   Kanıt: savaşta inşa, satın alma, aşı, yer değiştirme ve politika değişikliği yok; düşman bileşimi değil yalnızca gelecek dalganın yönü gösteriliyor (`docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md:27-37,117-127`).  
   **Oyuncu bunu şöyle yaşar:** Dalga başladıktan sonra izler; sonraki hazırlıkta da yeni bilgi gelmediyse aynı kurulumu sürdürür.

5. **Ekonomi önce kıtlık gibi hissediyor, sonra karar olmaktan çıkıyor.**  
   Kanıt: başlangıç 120 mana / 24 taş; G1 rün fiyatları satın alımla yükseliyor. Buna rağmen geç dalgalarda 300–800 mana ve 50–180 taş elde kalıyor (`data/camps_v2.json:298-309`; `docs/research/balance_playtest_2026-12-06.md:19-22`). Kule maliyetleri de satın alma sayısıyla çarpanlı artıyor.  
   **Oyuncu bunu şöyle yaşar:** Başlangıçta istediği kuleyi ve aşıyı aynı anda alamaz; ileride ise parası vardır ama onu anlamlı kapsama kararına çeviremez.

6. **Sistem sayısı, oyuncunun görebildiği strateji sayısından fazla.**  
   Kanıt: 14 saldırı gövdesi, 14 destek gövdesi, 14 rün ailesi, 68 eser, lanetler, keşif yapıları ve üç ayrı ilerleme katmanı var (brief; `docs/research/meta_power_research_2026-12-06.md:13-20`). Uzmanlık’ta 84 taş/145 KRP bulunuyor; genel hasar artışı yalnızca +%6 ve para kazanımı rastlantısal (`docs/research/meta_power_research_2026-12-06.md:13-17`).  
   **Oyuncu bunu şöyle yaşar:** Çok seçenek görür ama seçeneklerin çoğunun hangi gerçek sorunu çözdüğünü öğrenemeden oyunun ana döngüsünde tek bir güçlü kuleye geri döner.

Bu teşhisin oyuncu tarafındaki karşılığı da net: Bir Rogue Tower Steam incelemesi “yavaş ve uzun sürünme” ile az kişilik hissinden söz eder; başka bir inceleme hızlı ileri sarma olmamasının oyunu yavaş ve grind gibi yaptığını belirtir. Bunlar tekil yorumlar, evrensel oyuncu uzlaşısı değil; ama RuneCraft’ın uzun otomatik savaş ve tekrar eden açılış riskini ciddiye almaya yeterli sinyaller. [Steam inceleme örneği](https://store.steampowered.com/app/1843760/Rogue_Tower/?curator_clanid=38624426), [Steam topluluk incelemeleri](https://steamcommunity.com/app/1843760/reviews?browsefilter=toprated)

# S2. HEDEF KİMLİK — Kafa yormadan strateji

**Önerdiğim kimlik:** “Kısa bir hazırlıkta tek bir savunma problemi seç, onu rün ve harita düzeniyle çöz; sonra sonucu izle ve bir sonraki problemi öğren.” Oyuncunun ezberlemesi gereken onlarca kural değil, birkaç net rol olmalı: sürü temizle, şampiyonu erit, hattı yavaşlat, iki cepheyi bağla.

- **Thronefall’dan alın:** gündüz/ gece kadar anlaşılır iki faz; dalga türlerini önceden gösterip oyuncuya hazırlıkta bir ekonomi-savunma tercihi yaptırması. Oyuncu geceleri yalnız izlemesin: RuneCraft’ın uzun dönemli savaşları daha kısa ve sonucu okunur olmalı. Thronefall’ın sade faz ve görünür düşman bilgisi, hazırlık otomatik savaşa bağlandığında neye yaradığını gösteriyor. [Thronefall’ın faz ve dalga önizlemesi](https://www.predygames.com/en/media/games/thronefall/), [inceleme](https://www.siliconera.com/review-thronefall-is-a-beautifully-simplistic-rts-game/)
- **Emberward’dan alın:** rünü yalnız hasar sayısı değil, yerleşim kararına bağlaması; rün, blok kartına ve yol kurulumuna anlam katıyor. RuneCraft’ın karşılığı, aşıyı tek kuleye daha çok güç eklemek yerine ortak hatta veya kapsama ağına değerli kılmak. [Emberward Steam sayfası](https://store.steampowered.com/app/2459550/Emberward/)
- **Hades’ten alın:** her başarısız koşunun öngörülebilir bir kalıcı ilerleme bırakması; Ayna yükseltmeleri koşu dışı gücü görünür kılıyor. [Supergiant’ın Ayna güncellemesi](https://www.supergiantgames.com/blog/hades-the-nighty-night-update-patch-notes/)
- **Almayın:** Hades’in hızlı aksiyon refleksini; RuneCraft savaş sırasında müdahale etmiyor. Monster Train’in deste kurma ve çok katmanlı kart seçimlerini de kopyalamayın; zaten rün, gövde, eser, yapı ve aşı aynı anda yarışıyor.

**Her dakika sorulacak soru:** “Bir sonraki gösterilmiş tehditte hangi hattım açık kalacak; kaynaklarımı kule, rün veya rota değişikliğinden hangisine yatırmalıyım?” Her dalga arasında hedef **2 önemli karar, en fazla 1 isteğe bağlı ince ayar** olsun. Koşu süresi için başlangıç hedefim **30–40 dakika**; bunun 24–30 dalgası otomatik savaş, kalanı hazırlık ve harita geçişi. Bu tahmindir, ölçülmüş süre değildir. Oyuncu sınırsız hazırlıkta daha uzun kalabilmeli; oyun onu hızlandırmaya zorlamamalı.

**Yeni hesap kararındaki çelişki:** “İlk biyomda kaybetmesi kasıtlı” kararını geri alırdım. En son istek olan “hardcore olmayan, kafa yormayan” hedefi daha iyi tanımlıyor. İlk koşu haritanın tamamını bitirmek zorunda değil; fakat dalga 1–2’de adil bir öğrenme sağlamalı ve ilk biyomda anlamlı ilerleme göstermeli. Yeni hesabın harita 1’i 0/57 bot koşusunda temizlemesi, insan oyuncunun kesin davranışı değildir ama mevcut zorluk hedefi için ciddi alarmdır. Hedef: ilk koşuda erken biyomda ilerleme, harita 1’i çoğu oyuncunun **2–4 koşuda** bitirmesi; bunun gerçek oyuncu testiyle doğrulanması.

# S3. “TEK CANAVAR KULE” DÖNGÜSÜ — Kök neden ve çözüm

**Kök neden tek bir güçlü rün değil; harita geometrisi, kule ekonomisi ve destek sisteminin birlikte konsantrasyonu ödüllendirmesi.** Dört yol ayrık; saldırmayan destek gövdeleri bir saldırganı güçlendiriyor; Sentinel kale yakınında daha etkili; gerçek koşularda kulelerin çoğu boşa düşüyor. Sonuçta en verimli hamle, birkaç kuleyi tek bir hasar kaynağının etrafına yığmak. İkinci bir kule ancak ilk çözüm yetişmediğinde kuruluyor (`docs/research/balance_playtest_2026-12-06.md:16-22`; `data/supporter_bodies_v1.json:1-25`).

Model A’yı bozmadan hazırlık kararlarını derinleştirecek üç değişiklik:

1. **Ortak savunma alanı kurun.** Dört ayrı yol yerine, iki veya üç giriş yolu son bölümde ortak bir savunma hattına bağlansın. Bir kule birden fazla tehdide katkı verebildiğinde oyuncu “hangi kuleyi kopyalayayım?” yerine “bu alan sürü mü boss’u mu karşılasın?” diye düşünür.
2. **Gelecek dalgayı karar vermeye yetecek kadar açın.** Sonraki dalganın yönüne ek olarak tehdit sınıfını ve şampiyon işaretini gösterin; tam düşman listesini değil. Hazırlıkta oyuncu saldırı kulesini yeniden konumlandırma, rün aşısı veya rota yatırımı arasında seçim yapsın. Savaş boyunca seçimin sonucu değişmeden izlenebilsin.
3. **Gücü tek gövdeye değil, ortak kapsama yatırın.** Mana fazlası ham hasar seviyesi satın almasın; bir kavşağa veya birleşen hatta erişim, tek seferlik yeniden yerleştirme ya da ikinci bir hattı kapsayan ağ yatırımı alsın. Böylece 300–800 mana boşa kalmaz ve en iyi hamle sürekli “ana kuleye bir buff daha” olmaz.

Gemini’nin iki önerisini şöyle değerlendiririm:

- **Kule susturan düşman:** RuneCraft’ta fikir zaten uygulanmış: 4 Aralık kararında yeni düşman davranışları arasında kule yavaşlatma/durdurma bulunuyor (`docs/DECISIONS.md:2990-2995`; `scripts/enemy_v3_runtime.gd`). Yeni bir susturucu eklemek aynı işi çoğaltır. Mevcut davranış kalacaksa önceden okunur, kısa süreli yumuşak baskı olmalı; tek ana kuleyi uzun süre devre dışı bırakıp otomatik savaşı izleyici cezasına çevirmemeli.
- **Soğuma/aşırı yük:** Otomatik savaşta oyuncunun düğmeye basamayacağı bir anda kuleyi cezalandırır; hazırlık kararına dönüşmüyorsa eklemeyin.
- **Kuleler arası kombo:** Doğru yön, ama zorunlu zincirler ve çok sayıda istisna oyunu yine ağırlaştırır. Birleşen hat veya iki farklı kule rolü için basit, görsel olarak açıklanabilir bir “ortak hedef” bonusuyla sınırlayın.

# S4. HARİTA VE KOŞU YAPISI — Dört yola alternatif

**Tek, dev harita ya da gece-gündüz ve üs-sefer arasında gidip gelme önermiyorum.** Bunlar yeni modlar ve geçiş yükü ekler. Üç biyomlu koşu kalsın; asıl değişiklik haritanın topolojisi ve dalga sayısı olsun.

- Her biyomda **2–3 giriş**, sonra **ortak ana savunma hattı**. Girişler ayrı kaynakları zorlamasın; oyuncu aynı yatırımı birden fazla tehdide karşı kullanabilsin.
- Üç biyomun her biri **8–10 dalga** olsun. Mevcut 15/15/16 dalga ve 8/9/10 kamp düzeniyle üç harita toplamı uzun ve açılışta fazla tekrar riski taşıyor (`docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md:140-142`; `data/camps_v2.json:313-320`).
- Düşman tanıtımı **biyom başına bir yeni davranış** çevresinde olsun: ilk karşılaşmada o davranışı tek başına gör, sonraki iki dalgada tanıdık düşmanlarla karışımını gör, biyom sonuna doğru onu sınayan şampiyon veya kompozisyonla karşılaş. Yeni düşmanların ilk dalga kayıtları zaten `data/camps_v2.json` içindeki `kind_first_wave` alanında; 17 türü aynı anda oyuncuya açmayın.
- **Aşıya zaman açın, ekonomiye yeni yük eklemeyin.** Her biyomun başında iki hazır rünü koruyup bir aşılı rün seçeneği verin; biyom sonunda da yeni bir hazır tarif veya donör yeteneği seçin. İlk biyomda deney, sonraki biyomlarda o deneyi düzeltme fırsatı olsun. Koşuyu rün toplamak için ayrı haritaya bölmek, savunma ve zanaatı iki ayrı oyun gibi hissettirme riski taşır.

# S5. EKONOMİ VE İLERLEME — Kıt açılıştan anlamlı harcamaya

**İlk sorun yalnızca “para az” değil:** Başlangıç cüzdanı, kule gövdesi ve rün satın alımını aynı karar alanına koyuyor; sonra kule fiyat artışı ve yetersiz harcama alanı kaynakları gereksizleştiriyor. Güncel başlangıç 120 mana ve 24 taş; `tower_cost_growth` 1.26, kule fiyatı da 1.18 çarpanıyla artıyor (`data/camps_v2.json:298-309`).

**Ölçerek deneyeceğim başlangıç ayarı:**

- **170 mana, 32 taş.** Amaç ilk dalgada üç saldırı kulesini ve her birine bir G1 rünü yerleştirebilmek; bütün başlangıcı tek G3 kuleye harcamak zorunda bırakmamak. Bu sayılar öneridir, mevcut fiyat akışında botla doğrulanmalı.
- **İlk biyomun 2. dalgası sonunda iki seçenekli hazır bir aşılı rün** verin. Oyuncu bir rün ailesi ve donör yeteneği görsün; G3 erişimi koşunun geri kalanında hâlâ kazanılsın. Böylece zanaat kimliği ilk anda görünür, ilk satın alma eğrisine sıkışmaz.
- Geç oyunda mana artıyorsa, bunu kule başına sınırsız +hasara çevirmeyin. Örnek test fiyatı: **40 mana ile bir dalga için bir kuleyi taşımak** veya **60 mana ile iki giriş arasındaki bağlantıyı etkinleştirmek**. Böyle bir harcama kapsama ve esneklik satın alır.

**Kalıcı ilerleme: sadeleştir ama kaldırma.**

- **Lütuf:** kalsın; yeni rün aileleri, gövdeler ve sistemleri açan çeşitlilik ağacı olsun.
- **Uzmanlık:** 84/145’lik geniş, rastlantısal KRP akışını 12–16 net seçeneğe indirin; her koşu ilerlemeye garanti bir katkı versin ve puanlar iade edilebilsin. Bugünkü uzmanlık genel hasarda +%6 ile sınırlı, KRP’si ise boss/yapı ödülüne bağlı (`docs/research/meta_power_research_2026-12-06.md:13-17`).
- **Oyuncu seviyesi:** üçüncü bir harcama ağacı olarak değil, ilerleme göstergesi ve içerik açma eşiği olarak kalsın. İki ayrı puan ekonomisini daha anlaşılır kılar.

Yeni hesap ilerleme hedefi olarak **beş koşuda yaklaşık %15–20 toplam kalıcı güç artışı** denerdim; 2.2× hasar gibi büyük bir merdiven değil. Zor biyomları oyuncu öğrendikçe aşmalı, ama aynı açılışı tekrar ederek değil. Sonuç ölçüsü yalnızca kazanma yüzdesi değil: her koşunun dalga rekoru ve seçilen bir kalıcı yükseltme görünür olmalı.

# S6. KARMAŞIKLIK BÜTÇESİ — Ne kalsın, ne sadeleşsin?

- **Rün aileleri:** İlk biyomda 5 aileyi görünür tutun; kalanları biyom ilerledikçe açın. 14’ünü kaldırmayın, aynı anda seçilebilir havuz yapmayın. Mana rünü ileride ekonomi tercihi olarak gelsin; ilk ekranın zorunlu hesabı olmasın.
- **Gövde havuzu:** 14 saldırı + 14 destek gövdesini run başında komple göstermeyin. Seçilebilir başlangıç yükü 4 saldırı, 2 destek olsun; kalanları lütuf ve biyom ödülleriyle açın. Bu, mevcut çeşitliliği silmeden oyuncunun ilk seçim yükünü azaltır.
- **Aşı:** sınırsız iç içe derleyici oyunun kimliği, kalsın. Normal akışta bir donör yeteneği ve tek alt dalı kolay anlaşılır biçimde önerin; ileri oyuncu derin aşıyı tarif ekranında inceleyebilsin. İlk oturumda oyuncuya ağaç biçimli reçete dili öğretmek zorunda kalmamalı.
- **Eserler:** 68’lik havuzun tamamını ilk koşu ödül havuzuna koymayın. Başlangıç havuzunu yaklaşık 20–24 belirgin etkiye indirin; ilk koşuda 2–3 eser yuvası açın. 6 yuva ve büyüyen havuz birlikte karar sayısını şişiriyor.
- **Yapılar, sis, tüccarlar, lanetler:** her biyomda üç yapı türü seçin; kamp/yol bilgisi ve keşif ödülünü aynı ekrana yığmayın. Sis yalnızca yan ödül ve alternatif yapı keşfini saklasın; tehdit yönü, şampiyon işareti ve kule menzili okunaklı kalsın. Lanetleri temel koşudan çıkarıp isteğe bağlı zorluk seçeneği yapın.
- **Üç ilerleme katmanı:** Uzmanlık’ı daraltın; Lütuf’u içerik açılışına bırakın; oyuncu seviyesini ayrı harcama ağacı yapmayın.

# S7. PLAN — Öncelik sırası, ölçüm ve risk

| Öncelik | Değişiklik | Nasıl ölçülür | Başlıca risk |
|---|---|---|---|
| 1 | Dört ayrık yolu, iki veya üç girişten ortak savunma hattına çevir | 100+ seed’de kulelerin dalga başına hasar payı; kule başına aktif dalga oranı; kaç farklı ön hattın aynı yatırımı kullandığı | Hat fazla güçlü olursa Sentinel ve destek yığma yeni zorunlu çözüm olur |
| 2 | Şampiyon hasar uçurumunu yumuşat; düşman ve şampiyon sınıfını önceden göster | Gerçek koşularda kaçan şampiyon sayısı, kaçak başına kale hasarı, oyuncunun dalga öncesi yaptığı anlamlı savunma değişikliği | Boss baskısı kaybolursa biyom sonları etkisizleşir |
| 3 | Açılış bütçesini 170 mana / 32 taş deneyin; ilk biyomda hazır aşı ödülü verin | Yeni hesap botlarında ilk biyom ilerlemesi, üç aktif kule oranı, ilk aşıya kadar geçen dalga | Erken güç artışı sonraki haritaları otomatikleştirebilir |
| 4 | Geç mana/taş fazlasına kapsama ve rota harcaması ekleyin | Dalga 8’den sonra kalan kaynak, bu kaynakla açılan yeni kapsama, eski kulelerin aktif kalma süresi | Taşımak çok ucuzsa yerleşim kararı önemsizleşir |
| 5 | Biyomları 8–10 dalgaya indirin; her biyomda tek yeni davranış tanıtın | Koşu süresi, oyuncunun biyom başına tekrar deneme isteği, ilk karşılaşmada düşman tanıma ve sonraki dalgaya adaptasyon | İçerik seyrek hissedilebilir; biyomlar birbirine benzeyebilir |
| 6 | İlk ekrandaki rün, gövde, eser ve ağaç seçeneklerini kademeli açın | İlk 2 saatte hangi sistemlerin kullanıldığı, yanlış/boş kule ve rün oranı, oyuncunun seçimini kendi cümlesiyle açıklayabilmesi | Erken çeşitlilik merakını azaltabilir; kilitler fazla uzun sürmemeli |

**Kesinlikle YAPMAYIN:**

1. Erken şampiyonun tek kaçışta kalenin %20–50’sini götürmesini korumayın; yenilgiyi birkaç menzil/rota hatasına bağlamayın.
2. Bir “susturucu” daha, savaş içi soğuma mikro yönetimi veya taktik duraklatma eklemeyin. Model A seçimi nihai ve mevcut durdurma etkisi zaten oyunda.
3. İlk koşuyu kasıtlı biçimde biyom 1 kaybına kilitlemeyin. İlerleme verin; oyuncuya kaybın nedenini ve bir sonraki koşuda neyi değiştireceğini gösterin.

**Dış oyuncu geri bildirimi notu:** Topluluk örneklerinde tekrarın ve yavaş açılışın oyuncuyu düşürdüğü, bazı oyuncuların roguelite’ı “aynı dövüşleri tekrar etme” olarak yaşadığı görülüyor; Reddit başlıkları örneklem olarak ele alınmalı, türün kesin anketi gibi değil. [Roguelite oyuncularının tekrar ve yavaş erken oyun hakkındaki yorumları](https://www.reddit.com/r/roguelites/comments/1xglalw/whats_the_one_thing_that_makes_you_instantly_lose/), [Minos hakkındaki oyuncu eleştirileri](https://www.reddit.com/r/roguelites/comments/1u29zov/what_is_the_worst_roguelite_you_have_ever_played/)

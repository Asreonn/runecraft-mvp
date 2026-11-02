# Pasif v2 — Yankı tasarım teklifi ve Çatlak zehir A/B

Tarih: 2026-11-02. Kaynak: `TASK.md`, `repo/AGENTS.md`, öncelikli
`repo/docs/DECISIONS.md`; passive v1 raporu ve mevcut gerçek oyun kodu.
Godot 4.7.2, GL Compatibility/headless. **Ölçüm, öneri ve kullanıcı kararı aşağıda ayrı tutulur.**

## Sonuç ve karar bekleyenler

- **Ölçülen:** Yankı T2 ve T3 aynı etkiyi verir: 30 saldırıda aynı altı tetik,
  aynı 36 aşı yürütmesi ve 199,68 gerçek HP hasarı. **Öneri:** diğer tier'leri
  koruyup T3'e dönüşümlü 5/4 saldırı ritmi; daha basit tam sayı seçenekleri de aşağıda.
- **Ölçülen:** Yankı ile ilk kurulan yanma/zehir/kanama, normal yenilemelerle
  ilk çift aşı programını doğal ömrünün ötesine taşır. 10 s boyunca tek ilk E,
  10 yerine 20 aşı çalıştırdı. **Öneri:** kalıcı program normal kalsın; yalnız
  ilgili saldırıdan kalan, süreli ve biriktirilmeyen tek ek aşı hakkı kullanılsın.
- **Ölçülen:** Çatlak'ın yığın tavanı cezası kaldırılınca G3 kontrollü doygun DoT
  +%20; üç tohumdaki gerçek dalga HP hasarı +%12,10…14,19. Her G3 kurulumunda
  üç tohum toplamı +1 öldürme / −1 sızma; her tohumda kazanç garantisi yok.
  **Öneri:** erken eşik korunarak tavan cezasını kaldırma yönü destekleniyor;
  bu matris cezaya ihtiyaç gösteren bir taşma üretmedi. Genel denge kanıtı değildir.
- **Uygulanmadı:** Yankı tier/DoT önerileri ve Çatlak deney kolu oyuna alınmadı.
  `repo_base/` ile karşılaştırılan 2.067 mevcut dosya/bağ girdisinin tamamı aynı;
  yalnız 10 yeni araç/test dosyası var (`runs/source-audit.json`). Git kullanılmadı.

## G5 sözleşme uyuşmazlığı — değiştirilmedi

`TASK.md` ve `DECISIONS.md` karar 19, T02 kapalı: **G5 taban azami yığın 5 kalır**.
Buna karşılık teslim alınan **hem repo_base hem repo** mekanik JSON'unda
`runes.poison.grades.5.max_stacks=8`; G3 değeri 5. Scale v1 raporu §ölçek tablosu
G5 için 5→8'i kaydediyor; karar 17 de yığınların ×1,5 ölçeklenmesini anlatıyor.
Bu kopyada 8 doğrudan kaynak verisidir; deneyde ayrıca 5→8 dönüştüren bir katman yok.

Bu çalışma çelişkiyi sessizce düzeltmedi, G5'e veya başka üretim sayısına dokunmadı;
T02'yi yeniden açmıyor. Aşağıdaki **G5 ölçümleri mevcut 8 tavanlı kopyaya aittir**;
karardaki 5 tavanlı G5 için ölçülmüş denge sonucu sayılmaz. Asıl güçlü öneri kanıtı
uyuşmazlık içermeyen G3 kollarıdır. Sonraki üretim uygulamasından önce bu kaynak/karar
uyuşmazlığı ayrı olarak uzlaştırılmalı; mevcut fark dosyası bunu değiştirmez.

## Yankı T2 / T3: doğrulama ve ilerleme seçenekleri

**Ölçülen:** T2 ve T3 bugün işlevsel olarak aynı. `data/towers_v1.json` içindeki
`echo.every=[6,5,5,4,3]`; `Towers.value()` en yüksek takılı tier'i seçer,
`tower.root_ctx()` yalnızca `attacks % every == 0` koşulunu kullanır. `Towers.apply()`
Yankı için ek tier katsayısı uygulamaz. İki aynı pasifi takmak etkileri toplamaz.

Gerçek derleyici/combat ile, tek epic Sharpshooter, nötr attack/power/range roll,
zırhsız 1.000.000 HP hedef ve `light1{light_beam:[fire1]}` tarifiyle 30 saldırı:

| Ölçüt | T2 | T3 |
|---|---:|---:|
| Yankı saldırıları | 5,10,15,20,25,30 | 5,10,15,20,25,30 |
| Uygun kök olayı | 6 | 6 |
| Aşı yürütmesi | 36 | 36 |
| Host Işık gerçek HP hasarı | 96 | 96 |
| Aşı Ateş gerçek HP hasarı | 103,68 | 103,68 |
| Toplam gerçek HP hasarı | 199,68 | 199,68 |

Karşılaştırma görsel `graft_burst` sayacını dışarıda tutar: VFX'in duvar saatiyle
sınırlandırılan pulse önbelleği dövüş sonucu değildir. Hasar, saldırı sınırları,
aşı sayıları ve uygunluk birebir eşittir. T3 eşya kimliği/yükseltme girdisi olarak
farklıdır; T4'e birleşim yolunda ilerler. Bu, T3'ün takılınca daha güçlü olduğu anlamına gelmez.

Aşağıdakiler **öneridir; uygulanmadı**. Sıklık yüzdeleri uzun dizide ICD/bütçe
sınırına takılmayan aşılar için teorik fazladan tekrar oranıdır; toplam kule DPS artışı değildir.

| Seçenek | T1 / T2 / T3 / T4 / T5 | Artı / bedel |
|---|---|---|
| A: tam sayı basamakları | N=6/5/4/3/2 | En kolay anlatım; oran %16,67/20/25/33,33/50. T3–T5'i güçlendirir; özellikle T5'in tekrar sıklığı %50 artar. Yeni dalga dengesi ister. |
| B: üst tier'leri koru | N=7/6/5/4/3 | Her tier farklı; T3/T4/T5 korunur. T1 ve T2 zayıflar; ilk edinim cazibesi azalır. |
| C: T3'e ara ritim | N=6/5/(5,4 dönüşümlü)/4/3 | Mevcut diğer tier'ler korunur. T3 dokuz saldırıda iki kez (%22,22), T2 %20 ve T4 %25 arasına gelir. T3 açıklaması/sayaç sunumu karmaşıklaşır. |
| D: T3 ikinci tekrar gücü | N aynı; T3'ün yalnız ek kopyası ×1,10 güç | T3'ün güç aşısı ortalaması %22; saf kontrol/ICD'li mini tariflerinde yine etkisiz fark olabilir. Bütün tariflere temiz ilerleme sağlamaz. |

**Önerim C:** diğer dört tier'i oynatmadan T3'ü ayırmak için deterministik 5/4 ritmi.
Örnek T3 sınırları 5,9,14,18…; hedef yokken ilerlemez. Denge yerine daha basit metin
öncelikliyse A açık bir alternatiftir. Bu seçim kullanıcı kararı bekler; veri aynı bırakıldı.

## Yankı–DoT: mevcut davranışın ölçümü

`tools/passive_v2_echo.gd` oyun sahnesini duraklatıp gerçek derleyici ve runtime'a
kontrollü isabet/tik/mesafe verir. Tek kule, zırhsız yüksek HP; adım 0,01 s;
kanama için 1 karo/s ve aktif süre boyunca hareket. N=normal, E=Yankı sınırındaki
saldırı (T5 için sayaç 3). E doğrudan `root_ctx()` ile üretilir; tahmini hasar modeli yoktur.

`combat._echo_ops()` host statünün altındaki aşı slotunu ikiye çıkarır.
`apply_status()` ilk kurulumda bu op'yu saklar; sonraki burn/poison/bleed
uygulamaları `cur.op` alanını değiştirmez. Tik/hareket ve yanma izi daha sonra
saklanan op'yu kullanır. Sorun yalnız ilk doğal ömürle sınırlı değildir:
**normal isabetlerle yenilenen bir statü, ilk E programını süresiz taşıyabilir.**

İsabet hasarı dışarıda; son uygulamadan sonra eşit 2 s / 2 karo:

| Tarif | N→E: aşı / gerçek HP | E→N: aşı / gerçek HP | E olmayan doğal DoT hasarı |
|---|---:|---:|---:|
| `fire3{burn:[light1]}` | 2 / 8,052 | 4 / 12,084 | İki kolda Ateş 4,02 |
| `poison3{poison_tick:[light1]}` | 2 / 13,422 | 4 / 17,454 | İki yığınla Zehir 9,39 |
| `blood3{bleed:[light1]}` | 2 / 14,033 | 4 / 18,641 | İki yoğunlukla Kan 9,425 |

N, E, NE, EN, NEN, ENE olmak üzere her statüde altı sıra denendi: ilk harf N ise
iki aşı, E ise dört aşı. Zehir yığını/kanama yoğunluğu uygulama sayısıyla arttığı için
tek uygulamalı satırlar ile iki uygulamalı satırların toplam HP'si doğrudan karşılaştırılmaz.
Karşılaştırmadaki NE ve EN doz sayısı ve son yoğunluğu aynıdır. Host DoT ikiye katlanmaz;
fark aşı Işık hasarıdır.

Tek kurulumun bütün doğal ömrü; yenileme ve ilk isabet hasarı dışarıda:

| Statü | Süre / mesafe | Normal: tik, aşı, HP | E ilk kurulum: tik, aşı, HP |
|---|---|---|---|
| Yanma | 3 s | 3, 3, 12,078 | 3, 6, 18,126 |
| Zehir | 4 s | 4, 4, 20,584 | 4, 8, 28,648 |
| Kanama | 4 s / 4 karo | 4, 4, 24,296 | 4, 8, 33,512 |

İlk N veya E'den sonra 2/4/6/8. saniyelerde **yalnız normal** yenileme verildi:
10 s sonunda üç statü de hâlâ canlı ve N/E aşı sayıları 10/20. İlk E'nin doğal
3/4 s süresi çoktan bitmesine rağmen çift aşı devam ediyor. Süre gerçekten dolup
kayıt silindikten sonra yeni normal kurulum tekrar tek aşı; yeni E kurulum çift aşı.
Süre dolumu ve taze uygulama altı ayrı kolda doğrulandı.

Ayrımlar:

- **Yanma izi de kalıtılıyor:** `fire3{fire_trail:[light1]}` için NE ve EN sonrasında
  birer yeni iz alanı oluştu; alan `subs` sayıları 1 ve 2. Yalnız burn tick'i
  düzeltmek iz taşıyıcısındaki aynı sorunu bırakır.
- **Eşik olayı farklı:** Zehir son uygulamada eşiği aşınca `apply_status()` gelen
  güncel `o.slots.threshold` programını çalıştırır. Normal kurulmuş statüde son doz
  N/E olduğunda eşik birer kez oluştu, aşı 1/2, HP 5,76/11,52. Saklanan tik
  programı bu sırada normal kaldı. Bu olayın geçici saldırı bağlamı zaten çalışıyor.
- **Mini çağrısı:** `light1{light_beam:[golem1{golem_punch:[fire3{burn:[light1]}]}]}`
  ile iki kolda birer Golem; E'de ikinci çağrı ICD'de reddediliyor. Mini'nin kendi
  `attack_ctx` bağlamında Yankı yok ve kule sayacı ilerlemiyor. E/N doğumdan
  sonraki izole mini saldırısının hasarı ikisinde 5,9904; oluşturduğu yanmanın
  iki tik hasarı 2,0870784 ve aşı sayısı 2. Mini doğdu diye tüm yaşam boyu çift
  saldırı yapmıyor. Ana saldırıdaki izinli eşlik eden payload yine tekrarlanabiliyor.
- Per-tower/per-UID statü sahipliği, yayılımın ilk tik kuralı, uygulama bütçesi ve
  mini/off-carrier ICD mevcut kodda korunuyor. Aşı sayısı teslim edilen/ICD'den
  geçmiş yürütmedir; yalnız uygunluk sayacı değildir.

Nihai ham kanıt: `runs/echo/final/controlled.json` (48 gözlem), aynı dizindeki
`manifest.json`, `run.log`, `engine.log`. Son koşu **66/66 kontrol**, 0 script/parse hatası, rc=0. RenderDummy
kapanış uyarıları/RID sızıntı tanıları log ve manifestte saklanır; GPU doğrulaması değildir.
`attempt1` eski test karşılaştırmasında kozmetik pulse farkını hata saymıştı;
oyun hatası değildi. `attempt2` sayısal süre sınırında fazladan 0,01 karo hareket
üreten örnekleyiciyi düzeltmeden önceki başarılı koşudur. Nihai verinin kaynağı
`runs/echo/final/controlled.json` ve aynı dizindeki güncel harness hash'li `manifest.json` dosyalarıdır.

Yeniden üretim (proje/task dizininden):
`timeout --kill-after=5 110 python3 -B repo/tools/passive_v2_echo_run.py --out-dir runs/echo/reproduction`.
Python sarmalayıcı `tools/bg.sh start/wait` kullanır; somut PID, 90 s sonlandırma
sınırı, komut, kaynak hash'leri, kontroller ve kapanış tanılarını kaydeder.

## Yankı–DoT için önerilen tasarım — kullanıcı onayı bekler

**Öneri: statü programını kalıcı çoğaltmak yerine saldırıya ait tek kullanımlık,
süresi uzatılamayan Yankı hakkı.** Bu bir tasarım teklifidir; uygulanmış sonuç/DPS
iddiası değildir. Normal statü op'su her zaman derleyicinin kanonik programı olur.
İlk yaratılış ve sonraki yenileme aynı kurala tabi tutulur.

Burada kanonik program, **Yankı ile genişletilmemiş, diğer takılı pasiflerin normal
değişikliklerini içeren** programdır. Hak, host statüyü yeniden uygulamaz; doğrudan
bir aşı `ApplyStatus` işleminin mevcut anlık Yankı tekrarı ayrı kalır. Aynı saldırının
aynı üreticiye yinelenen uygulamaları iki ertelenmiş hak yaratmaz. Hakkın son süresi
o uygulamanın gerçek, etkileşimlerle düzeltilmiş süresinden hesaplanır; normal
yenilemelerle uzatılmaz. Bu ayrıntılar da öneridir, ölçülmüş yeni davranış değildir.

1. Yankı kök olayı doğrudan aşı alt ağacını bugün olduğu gibi bir kez tekrarlar.
   Kalıcı üretici içine kopyalanmış çift program saklanmaz. Her kayıt sahibini,
   kaynak düğümünü ve özgün `attack_id` bilgisini korur; yeni bağımsız kule saldırısı
   sayılmaz ve içeride tekrar Yankı üretmez. Daha önce anlık tekrarlanmış bir aşı
   alt ağacının torunları yeniden tekrarlanmaz (iç içe ×4/×8 yok).
2. Host kalıcı üreticinin ertelenmiş aşı taşıyıcısı için, E uygulaması bir sonraki
   doğal olaya **bir** ek tekrar hakkı bırakır. Kimlik: kule + hedef + üretici
   UID + taşıyıcı slotu. Her kimlikte en çok bir bekleyen hak; doluyken yeni E
   biriktirmez ve son kullanma zamanını uzatmaz. Bu bilinçli tavan, hızlı saldırıyla
   geleceğe sınırsız bonus kuyruğu kurmayı önler.
3. Hak yalnız ilgili E uygulamasının kendi normal bitiş zamanına kadar yaşar;
   normal yenilemelerin uzattığı statü ömrüne taşınmaz. Ölüm/silme/rune değişimi
   veya sürenin dolması siler. Tüketilmeyen hak geç gelmiş başka bir statüye geçmez.
4. Sonraki doğal tik/hareket/iz olayı önce normal aşıyı, ardından bu bir ekstra
   denemeyi yürütür ve hakkı tüketir. Host DoT'nin taban hasarı, yığın/yoğunluk,
   süresi veya saat fazı bu yüzden tekrar uygulanmaz. Yeni tik/mesafe yoksa anlık
   sahte tik oluşturulmaz. Mini/off-carrier ICD veya bütçe reddi hakkı da harcar;
   hakkı saklayıp sonradan ICD atlama avantajı sağlamaz.
5. Ek tekrar aynı kaynak UID/tower ICD'sini, doğal olayın mevcut ortak uygulama
   bütçesini/nesil sınırını, hedef görünürlüğünü ve gerçek HP/ekonomi arbitrajını
   kullanır. Çağıran saldırının zamanı ve kaynağı gözlenebilir kalır. Ertelenmiş
   olayın bütçesi uygulama anından itibaren doğal olaya aittir; hak bunu yeni bir
   ikinci bütçeyle genişletmez. Zehir bulaşmasına/ölümde taşınan programa hak
   kopyalanmaz.

Beklenen etkiler:

| Taşıyıcı | Önerilen davranış / ilk kurulum ve yenileme |
|---|---|
| Yanma | Sonraki doğal burn tikinin aşıları bir kez ek yürür; tüm kalan tikler normaldir. NE ve EN sırası artık ömür boyu fark yaratmaz. Ateş DoT DPS'si/dur değişmez. |
| Yanma izi | Ayrı `trail` hakkı sonraki doğal iz bırakımında tüketilir. Alanın kalıcı `subs` programı normal kalır; yalnız o bırakımın ilk uygun alan tesliminde bir ek aşı denemesi. Sonraki alan tikleri ve diğer izler normal. Hiç iz oluşmazsa hak düşer. |
| Zehir | Sonraki poison tik aşısı bir kez ek yürür; taban DoT ve yığınlar tekrar sayılmaz. Eşik zaten o E dozunda aşılmışsa eşik aşısı o an tekrar eder; ileride başka saldırının eşiği için saklı E hakkı bırakılmaz. |
| Kanama | Sonraki tam hareket-aşı eşiğinde bir ek tekrar; doğal/itilmiş hareket aynı mesafe saati sözleşmesini izler. Duran hedefte bonus yok, hakkın süresi dolar. Yoğunluk ve mesafe başına taban hasarı değişmez. |
| Mini çağrı | Çağrı denemesi iki kez, aynı düğüm ICD'si nedeniyle çoğu zaman tek mini. Mini'nin sonraki saldırıları kendi normal bağlamında kalır; doğumdaki E bütün yaşamı güçlendirmez. Mini saldırısı daha sonra kendi E sayacı olan yeni bir mekanik kazanmaz. |
| Yenileme / taze uygulama | Normal→E ve ilk E aynı biçimde tek hak verir. Normal yenileme hakkı çoğaltmaz/uzatmaz/silmez; yalnız doğal statüyü yeniler. Hak doluyken gelen E ek birikim yapmaz. Statü bittikten sonra taze uygulama tamamen yeni kayıttır. |

Yanma izi için daha sade alternatif, E uygulamasında mevcut hedefte anlık bir ekstra
`trail` aşısı çalıştırmaktır; fakat henüz bırakılmamış izin taşıyıcı konumunu ihlal
eder. Önerilen sonraki doğal bırakım + ilk teslim kuralı bunu korur. Alan başına
ilk teslimde çok hedef varsa **tek doğal alan olayının** tüm uygun hedefleri aynı
hakla kapsanır; ilk hedefte tüketip hedef sırasına bağlanmaz. Hak, kopya alan/mini
veya yeni DoT statüsü üretmez; yalnız ilgili aşı denemesini tekrarlar.

Bu tasarım onaylanırsa Godot ve pasifleri modelleyen test katmanı birlikte değişmeli;
Python rune compiler referansında kule pasifleri halen yoktur. Kabul örnekleri:
NE/EN sonraki iki tikte aşı sayısı 3/3; tek E'nin üç/dört tiklik yaşamda aşı sayısı
bugünkü 6/8 yerine 4/5; on saniye normal refresh ile tek E toplam aşı 11;
her seferinde ICD kabulü, hareket yokluğu/expiry, çok hedef, ölüm/bulaşma, rune
çıkarma ve bütçe tükenmesi ayrıca doğrulanmalı. Bunlar önerinin hesaplanan hedef
sonuçlarıdır; yeni davranış bu çalışmada uygulanmadı veya ölçülmüş gibi sunulmadı.

## Çatlak zehir: iki kolun tanımı ve deney geçerliliği

**A = mevcut:** `Towers.apply()` zehrin `max_stacks` değerini 1 düşürür;
`combat.apply_status()` aynı değeri hem tavan hem eşik olarak kullanır.
Çatlak eşik aşısı bonusu T1'de ×1, T5'te ×1,4.

**B = yalnız deney:** aynı düşürülmüş değer eşik olarak kalır, tavan ise aynı
reçetenin pasif uygulanmadan önceki gerçek derleyici çıktısından alınır.
G3 A: tavan/eşik 4/4; B: 5/4. Mevcut G5 A: 7/7; B: 8/7.
Hasar katsayısı, süre, tik saati, eşik aşı programı, sahiplik, yayılım/ICD ve bütçeler aynı.

B, `tools/passive_v2_combat.gd` alt sınıfında yalnız zehir uygulama yoludur;
A tüm uygulamaları doğrudan üretim `super.apply_status()` yoluna verir.
`passive_v2_sandbox.gd` mevcut sandbox'a yalnız bu adaptörü yerleştirir. Birbirini
çağıran üretim scriptleri/sahne bunu yüklemez. Kaynak JSON, Towers ve Combat dosyaları
byte olarak aynı. Poison G1'in eşiği 1'e inince her yeni uygulamada tekrar tetikleme
özel durumu iki kolda da mevcut davranış olarak korunur.

Yöntem:

- **Kontrollü gerçek runtime:** duraklatılmış oyun, gerçek compiler, zırhsız
  1.000.000 HP hedef, nötr tek kule, Çatlak T5. G1–G5 için A/B; G2+ eşik slotunda
  Işık G1. 0,25 s arayla 12 uygulama, sonra 2 s doygun tik; ardından tam sona erme
  ve yeniden eşik. 0,01 s adım, aynı uygulama takvimi. G1'de eşik aşısı kilitli.
- **Akış:** classic, tohumlar 3/7/19, tek epic Sharpshooter, `at=6`, warmup 0,
  hız 3, 40 simülasyon saniyesi. Her 1,5 s üç normal düşman, paket aralığı 0,15 s,
  HP girdisi 800, hareket ×0,5. Her koşuda 81 doğum; çoğu ölmeden ölçüm biter.
- **Gerçek dalga:** aynı kurulum ve tohumlar, gerçek spawner `mode=waves`, `from=12`,
  break 0, 100 s. Tür, zırh, HP ve paket zamanları gerçek oyun kodundan; düşman/spec
  override yok. Her kolda 45 doğum, dalga 12. G3 kolları sonunda 9, G5'te 7 yaşayan
  düşman kalır. Bu **tam dalga veya oyun kazanımı değil**, eşit süreli gerçek dalga penceresidir.
- Tarifler: `poison3` + T5; `poison3{toxic_stack:[light1]}` + T1 ve T5;
  `poison5{toxic_stack:[light1]}` + T5. Aynı tohumda kule hücresi, sınıfı,
  rarity, rolled stats, reçete, pasif, süre ve doğum sayısı eşlenir. Değişken yalnız kol.
- 4 tarif/tier × 3 tohum × 2 mod × 2 kol = **48 ana koşu / 24 çift**.
  Ayrıca 4 A koşusu üretim sandbox'ıyla tüm oyun sonuçlarında birebir aynı
  (yalnız `v2.*` ölçüm sayaçları hariç); A/B için 2 bağımsız tam JSON tekrarı birebir.
  Toplam **54/54 geçerli koşu, 0 script/parse hatası**. `runs/fracture/manifest.json`
  somut timeout PID'lerini, komutları, süreleri ve dönüş kodlarını saklar.

Hasar = **gerçek kaldırılan HP**; istenen/overkill hasarı değildir.
Uptime/zehir aktifliği = en az bir zehir taşıyan canlı düşman saniyesi / bütün canlı
ve sızmamış düşman saniyesi. Her gerçek runtime tikinde entegre edilir; adım içindeki
son süre `min(dt, left)` ile kesilir. Ortalama yığın, zehirli statü-saniyesiyle ağırlıklıdır.
Bu oran bütün haritadaki hiç vurulmamış hedefleri de paydaya alır; kulenin isabet
oranı veya yalnız zehirlenmiş hedefin süresi diye okunmamalı. Ölüm daha erkense maruziyet
ve payda da değişir. %0,01 düzeyinde sonuç yuvarlaması ham sayaçlardan gelir.

### Kontrollü sonuçlar

A→B. Eşik slotu olan G2+ her ilk yaşamda bir, sona erip yeniden kurulduğunda bir
olay verir; doygun yenilemeler yeni eşik doğurmaz. Eşik zaman çizelgeleri iki kolda
birebir aynı. Tablo toplam HP'si bütün kontrollü takvimi ve taze eşik aşısını içerir;
2 s doygun sütunu yalnız o aralığı içerir.

| Grade | Tavan A→B | Eşik (aynı) | 2 s doygun HP A→B | Artış | Tüm takvim HP A→B | Eşik A→B | Zehir aktif s A→B |
|---|---:|---:|---:|---:|---:|---:|---:|
| G1 | 1→2 | 1 | 4,460→6,690 | %50 | 11,150→16,725 | 13→13 | 5,75→5,75 |
| G2 | 4→5 | 4 | 12,300→14,760 | %20 | 53,028→59,178 | 2→2 | 6,75→6,75 |
| G3 | 4→5 | 4 | 15,650→18,780 | %20 | 63,078→70,903 | 2→2 | 6,75→6,75 |
| G4 | 5→6 | 5 | 22,980→26,810 | %16,67 | 94,643→106,133 | 2→2 | 7,75→7,75 |
| G5, kaynak tavanı 8 | 7→8 | 7 | 39,280→44,190 | %12,50 | 146,243→160,973 | 2→2 | 7,75→7,75 |

Her kontrollü kolda **0 öldürme, 0 sızma**; hedef yüksek HP ile duraklatılmıştır.
Bunlar tasarım gereği stres/DPS ölçümüdür, savunma sonucu değildir. G1'de 13 olay,
12 ilk uygulama + süre bitimi sonrası tek yeni uygulamadır; G1 eşik 1 davranışı
bu görevde yeniden tasarlanmadı.

Formül neden sonucu açıklıyor: zehir tik hasarı
`dps × (1 + 0,5 × (stacks − 1))`. G3'te doygun çarpan 2,5→3,0 = +%20;
G5 mevcut kopyada 4,0→4,5 = +%12,5. Eşik bonusu değiştirilmeden bu fark oluşur.
Ham uygulama/eşik zamanları: `runs/fracture/controlled.json`; **47/47 kontrol**,
standart test keşfine eklenen `tests/test_passive_v2.gd` ile de çalıştırıldı.

### Akış ve gerçek dalga

Aşağıdaki her satır tohum 3/7/19 toplamıdır; uptime, toplam zehir-saniyesinin toplam
canlı düşman-saniyesine oranıdır (yüzdelerin basit ortalaması değil). T1/T5 pasif tier'idir.

| Senaryo (3 tohum toplamı) | HP hasarı A→B | Değişim | Eşik A→B | Ölüm A→B | Sızma A→B | Zehir aktifliği A→B |
|---|---:|---:|---:|---:|---:|---:|
| g3-pure-t5-stream | 670.60→763.40 | %+13.84 | 4→4 | 0→0 | 0→0 | %2.53→%2.53 |
| g3-pure-t5-waves | 1651.80→1851.70 | %+12.10 | 20→21 | 6→7 | 102→101 | %4.64→%4.62 |
| g3-threshold-t1-stream | 691.10→784.20 | %+13.47 | 4→4 | 0→0 | 0→0 | %2.53→%2.53 |
| g3-threshold-t1-waves | 1744.30→1990.80 | %+14.13 | 20→22 | 7→8 | 101→100 | %4.64→%4.68 |
| g3-threshold-t5-stream | 699.50→792.40 | %+13.28 | 4→4 | 0→0 | 0→0 | %2.53→%2.53 |
| g3-threshold-t5-waves | 1766.70→2017.40 | %+14.19 | 20→22 | 7→8 | 101→100 | %4.64→%4.68 |
| g5-threshold-t5-stream | 1591.80→1708.90 | %+7.36 | 5→4 | 1→1 | 0→0 | %2.74→%2.74 |
| g5-threshold-t5-waves | 3970.80→4065.40 | %+2.38 | 21→22 | 30→31 | 84→83 | %6.13→%6.04 |

**Yorum:** G3'te saf zehirde de cezanın kaldırılması işe yarıyor; eşik donörü
olmadan tavan cezası erken olay karşılığında hiçbir eşik hasarı kazandırmıyordu.
T1 ve T5'in benzer göreli kazanımı, ana farkın eşik bonusundan değil sürekli
zehir hasarından geldiğini gösterir. Üç gerçek dalga G3 düzeninde de toplam
öldürme +1 / kaçak −1; ancak sızıntılar hâlâ yüksek ve hedefler sınırlı menzilde.

G3 T5 akışında eşik sayısı 4→4, tik sayısı 119→119 ve aktif zehir süresi
125,50→125,50 düşman-saniyesidir. Zehir HP hasarı 670,45→763,41; Işık eşik
hasarı 29,04→29,04. Böylece hasar artışı için daha çok eşik veya daha uzun süre
varsaymak gerekmiyor. Gerçek dalgada aynı tarifte zehir HP 1.630,34→1.862,98,
Işık 136,35→154,43; tik 319→320, aktif süre 327,55→328,60 s. Daha erken ölümler
ve hedef değişimi sonrasında eşikler de 20→22 oluyor.

G5 akışında eşik 5→4'e inmesine rağmen HP artıyor: daha güçlü DoT bir hedefi
sonraki eşikten önce öldürebilir. Gerçek dalga G5'te yalnız seed 3'te HP artışı
var; seed 7 ve 19'da toplam HP birebir aynı, öldürmeler de aynı. Sırf daha az tik
veya daha az uptime görmek zehrin zayıfladığı anlamına gelmez: G5 gerçek dalgada
386→377 tik ve 387,20→378,25 zehir-saniyesiyle 30→31 öldürme var.

**Öneri, henüz karar değil:** Çatlak zehirde erken eşiği ve tier'in mevcut eşik
hasar bonusunu koruyup yığın tavanı cezasını kaldırma yönünü öneriyorum. Bu matris,
cezanın gerekli bir güvenlik freni olduğunu göstermedi; G3'te pasifi saf zehir
üzerinde anlamlı hale getiriyor. Bunun kalıcı olarak uygulanması için kullanıcı
onayı ve ayrı üretim yaması gerekir. G1'de doygun artışın %50 oluşu, G5 kaynak
uyuşmazlığı, çok kuleli bulaşma/mini/aşırı saldırı hızı düzenlerinin burada geniş
taranmaması, bütün katalog için dengeli olduğu sonucunu engeller. ICD/bütçe ve
aynı yaşamda eşik tekrarını koruyan genel davranış birlikte korunmalı.

Bu araştırmada ekonomi ücretsiz, kale yenilmez; satın alma verimliliği, rarity/tier
edinim olasılığı ve gerçek oyunda hayatta kalma süresi ölçülmedi. Başka sınıflar,
büyük dünya, farklı yerleşim veya tüm dalgalar için evrensel üstünlük iddiası yok.
Tam seed tablosu ve element/uptime ayrımı `runs/fracture/analysis.json` içindedir.

## Kabul ve test satırları

| Denetim | Ölçülen sonuç | Kanıt |
|---|---|---|
| Değişiklik öncesi Godot | rc=0; 3017/3017 | `runs/acceptance/baseline.log` |
| İstenen `bash tests/run.sh` | **rc=0; 3066/3066** | `runs/acceptance/godot.log` |
| Kontrollü Çatlak | rc=0; 47/47 | `runs/fracture/controlled.log` |
| Güncel Yankı aracı | rc=0; 66/66, 48 gözlem | `runs/echo/final/manifest.json`, `run.log` |
| Çatlak eşlenik doğrulama | 54/54 koşu, 24 çift, 4 üretim eşliği, 2 tam tekrar | `runs/fracture/analysis.json` |
| Python | rc=0; mekanik 202/202, v3 10/10, alan 13/13; monotonluk 403 ekleme / 0 düşüş | `runs/acceptance/python.log` |
| Derleyici paritesi | 2185/2185; test alan spec'i 29/29 | aynı Python logu |
| Sandbox smoke | rc=0; geçerli JSON, 52 s ölçüm, 709,3 gerçek HP | `runs/acceptance/sandbox-smoke.json`, `sandbox.log` |
| Rendered | **GEÇMEDİ**, rc=1; gamescope fiziksel Vulkan cihazı bulamadı; 10 UI/world suite'inden 0 tamamlandı | `runs/acceptance/ui-1920x1080.log` |
| Editör importu | **GEÇMEDİ**, rc=1; soket açma/listen reddi, 4 engine ERROR | `runs/acceptance/import.log` |
| Klasör denetimi | **GEÇMEDİ**, rc=1; `production/specs/asset_manifest.json` iki kopyada da eksik | `runs/acceptance/layout.log` |

Ham test satırları:

```text
3017/3017 checks passed          # değişiklik öncesi
3066/3066 checks passed          # bash tests/run.sh, rc=0
47/47 checks passed              # kontrollü Çatlak aracı
66/66 checks passed              # güncel Yankı aracı
202/202 passed
Ran 10 tests ... OK              # mechanics v3
Ran 13 tests ... OK              # field events
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
compiler parity: 2185/2185 recipes passed
field compiler parity (test-only spec): 29/29 recipes passed
PASS: 54 runs, 24 pairs, 4 native exact matches, 2 exact repeats
PASS: 10 tools/tests files; 2067 existing entries unchanged
```

**Tanılar saklandı:** Godot öncesi/sonrası iki koşuda da 5 engine ERROR, 70 WARNING,
0 script/parse hatası; aynı PagedAllocator/RID kapanış aileleri ve 274 ObjectDB
sızıntısı. Mevcut `tests/run.sh` bu bilinen kapanış tanılarını ayrı tutar;
rc=0 bunları giderdik demek değildir. `runs/acceptance/diagnostics.json` satırları
karşılaştırır. Host GPU/import kapıları ve eksik layout girdisi geçmediği için tam
proje kabulü veya klasör swap'ı tamamlandı diye sunulmuyor. İstenen başsız test yeşildir.
Kabul sarmalayıcısının rc=0 olması altı kapının geçtiği anlamına gelmez: her kapının
asıl dönüş kodu `runs/acceptance/manifest.json` içinde ayrı tutulur.

## Tekrar üretim ve dosyalar

Tüm komutlar bu görev klasöründe başlar; yeni çıktılar mevcut kanıtın üzerine yazmaz:

```bash
# Yankı; sarmalayıcı 90 s timeout + bg.sh PID makbuzu yazar.
timeout --kill-after=5 110 python3 -B repo/tools/passive_v2_echo_run.py --out-dir runs/echo/reproduction

cd repo
# Çatlak 54 koşu; her Godot süreci ayrıca 80 s timeout altındadır.
bash tools/bg.sh start passive-v2-reproduce 900 -- python3 -B tools/passive_v2_experiments.py --out-dir ../runs/fracture/reproduction --jobs 2
bash tools/bg.sh wait passive-v2-reproduce 900
python3 -B tools/passive_v2_analyze.py --runs ../runs/fracture/reproduction
# Aynı kabuk/PTY çağrısında start + wait çalıştırılmalı; sandbox çıkışında süreç bırakılmaz.

# İstenen test dahil altı kabul kapısı; alt kapı dönüş kodlarını ayrı manifestte tutar.
bash tools/bg.sh start passive-v2-acceptance-repeat 900 -- python3 -B tools/passive_v2_acceptance.py
bash tools/bg.sh wait passive-v2-acceptance-repeat 900
# Bu son komut runs/acceptance dosyalarını tekrar üretir; eski kanıtı önce görev içinde saklayın.

cd ..
python3 -B repo/tools/passive_v2_delivery.py --base repo_base --candidate repo --patch passive_v2.diff --receipt runs/source-audit.json
```

Kabul sarmalayıcısındaki gerçek komutlar: `bash tests/run.sh`,
`bash tests/python/run.sh`, `bash tests/rendered.sh`,
`bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json`,
`bash tools/import_check.sh`, `python3 tools/verify_layout.py`.
Her biri sonlu timeout ve somut PID ile kaydedildi. `pgrep -f` veya Git çalıştırılmadı.

- `REPORT.md`: Türkçe ölçümler, öneriler, karar/kabul sınırları.
- `passive_v2.diff`: `repo_base` → `repo`, yalnız 10 eklenen araç/test dosyası;
  `.godot`, `tests/artifacts`, `*.uid`, `__pycache__` ve `.git` hariç.
- `runs/fracture/`: 54 girdi/çıktı/engine/stdout kaydı, kontrollü zaman çizelgesi,
  manifest, kullanılan kaynak hash'leri, eşlenik analiz ve toplu tablo.
- `runs/echo/final/`: güncel araçla 66/66 kontrol, 48 gözlem, timeout/PID/hash makbuzu.
  `runs/echo/` kökündeki önceki denemeler geçmiş kanıt olarak korunur.
- `runs/acceptance/`: altı kapının komut/PID/timeout/rc manifesti, önce/sonra loglar,
  gerçek sandbox sonucu ve tanı dökümü.
- `runs/source-audit.json`: bütün karşılaştırma ve yama hash'i; üretim davranışının,
  mekanik JSON'un, kararların ve mevcut `repo/TODO.md` dosyasının değişmediği kanıtı.
- Görev isteği/durumu yalnız görev kökü `TODO.md` içindedir; böylece repo yaması
  istenen araç/test sınırını aşmaz. Claude incelemesi/merge/swap yapılmadı.

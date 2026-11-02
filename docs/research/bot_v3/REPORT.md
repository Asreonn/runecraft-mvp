# Bot v3 — zanaatkâr politikası ve kontrollü aşı deneyi

**2026-11-02.** Bu çalışma bot politikasını ve araştırma araçlarını değiştirir. Oyun kuralları, fiyatları, kule/gelir/dalga sayıları ve **0,72 derinlik katsayısı değiştirilmedi**. Kaynak koruma denetimi [source-audit.json](runs/source-audit.json) içindedir. Git işlemi yapılmadı.

## Crafter düzeltmeleri

Eski `crafter` sürümü korunur; yeni sürüm `crafter_v2` ve [persona_crafter_v2.gd](repo/tools/persona_crafter_v2.gd) içindedir. Tarif planlayıcısı, envanterin kopyasında sahip olunan eş tarifi veya çıplak rün derecesini önce ayırır; aynı malzemenin iki kere tüketilmesini rezervasyonla önler. Kule kökü tarif değişiminden önce bu havuza katılır. Eksikler gerçek G1 satın alma ve birleştirmelerle tamamlanır; uygulanan her işlemin fiyatı planla eşleşmek zorundadır. Tarifler bitince kalan eski kökler gerçek aşı donörüne dönüşür.

Her düşünmede çıplak eş rünler ve eş tier pasifler gerçek `combine` ile birleştirilir; yazılmış aşı ağaçları korunup tam eşleşmede yeniden kullanılır. Paket ancak boş bir pasif yuvası, ikiden az takılmamış pasif ve en az sekiz boş envanter yuvası varken alınır. Bu eşikler bot tercihidir. Oyunda rün/pasif satma veya çöpe atma API'si bulunmadığından eşya doğrudan silinmez. Dolu envanterde eldeki donörü aşılamak, socket takası → eski kökü masaya taşıma → donörü çıkarıp ekleme → üretim yoluyla yer açar.

**Ölçüm:** üç tohumda üçer eski rün kullanımı; üretim dahil en yüksek envanter **6/24**, sonda **1/1/0** eşya; alınan paket **3/3/1**. Eski crafter'ın toplam 101 paketine karşı yeni sürümde toplam 7 paket alındı. Tamamlanan dalgalar eski **20/22/20 → yeni 21/22/21**, mana harcaması **10.054/10.083/7.890 → 8.169/8.329/8.094**. Tohum 42'de daha çok mana gerçekten savunmaya harcanabildi. Bu, politika paketinin sonucu; tek başına pasif kısıtının veya yeniden kullanımın nedensel etkisi ayrılmadı.

[Dolu envanter probu](runs/crafter-policy-probe.json) gerçek kazanılmış W10 kaydından başlar, 24 yuvayı ücretli alımlarla doldurur: **8/8 kontrol** geçti; doluyken donör aşısı, yuva açılması, tekrar dolum, 12 gerçek birleştirme ve eski kök + donörün tarifte kullanımı doğrulandı. Doğal üç koşuda bakım birleştirmesi gerekmemiştir; birleştirme kanıtı bu probdur. [Tohum 3 tam tekrarı](runs/crafter-determinism.json) bütün sonuç JSON'u için birebirdir.

**Sınır:** genel tarif/yükseltme planı çalışma yuvası gerektirir; sırf kullanılamaz benzersiz pasiflerle doldurulmuş keyfi bir kaydın kurtarılması garanti edilmez. Yeni politika böyle stok oluşmasını önler. Yeni crafter için `commands` üzerinden replay bakım işlemlerini tam temsil etmez; tekrar üretim aynı tohumla tam koşudur. Eski persona davranışı ve replay akışı korunmuştur.

## Beş profil — tek karşılaştırma tablosu

V2 kopyasında ayrıntılı `runs/accepted-*.json` dosyaları yoktu; korunmuş dalga CSV'si vardı. Dört değişmeyen profili yeniden çalıştırdık: **12/12 koşu v2 `accepted` kohortuyla dalga bazında eşleşti, sıfır metrik farkı**. Eski crafter satırlarının yerine `crafter_v2` eklendi. Tüm 15 süreç makbuzu geçerli, çalışma zamanı/veri hash'leri ortak, yeni politika hash'leri kaynakla eşleşir. Kesin sayılar, pasiflerin kule/yuva/tier atamaları ve tüm sayaçlar [comparison.json](runs/comparison.json) içindedir.

Başlangıç 80 mana / 6 taş / 20 can. Mana ve taş sütunları **kazanılan / harcanan** değerlerdir; başlangıç kaynaklarını içermez. Gerçek DPS = HP'den kaldırılan toplam hasar / toplam simülasyon süresi; hazırlık ve kayıp dalgası da dahildir. Koşuların yaşam süresi ve harcaması farklıdır; bu tablo eşit bütçeli güç sıralaması değildir. Derinlik son takılı kule tariflerinin maksimumu / aritmetik ortalamasıdır; kule sayısıyla ağırlıklıdır. `status.*` sayıları uygulama/yenileme çağrılarıdır, benzersiz düşman veya etki süresi değildir. `graft_trigger` çalışan graft op'larını, `graft_burst` kule + donör ailesi başına 0,25 sn aralığında gruplanan görünür tetikleri sayar. `tower:0` mana harcaması, taş ücretinin diğer sütunda olduğu anlamına gelir.

| Profil / tohum | Tamamlanan / kayıp W | Can kaybı | Öldürme / kaçak | Gerçek DPS | Mana kazanım / harcama | Taş kazanım / harcama | Harcama türü (mana) | Son sınıflar | Takılı pasifler (tier) | Son derinlik maks / ort | Aşı tetik / burst | Status uygulamaları | V2 denetimi |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| simple / 3 | 21 / W22 | 20 | 822 / 20 | 82.190 | 12301.50 / 9497.00 | 1154 / 55 | combine:2080, rune:7417, tower:0 | volley×8 | — | 0 / 0.00 | 0 / 0 | charge:40839, cold:9615, slow:9466 | MATCH |
| simple / 17 | 21 / W22 | 20 | 799 / 20 | 65.426 | 12701.90 / 9690.00 | 1115 / 55 | combine:2080, rune:7610, tower:0 | volley×8 | — | 0 / 0.00 | 0 / 0 | charge:34920, cold:12891, slow:12837 | MATCH |
| simple / 42 | 19 / W20 | 20 | 707 / 20 | 41.956 | 11674.98 / 9809.00 | 965 / 55 | combine:2080, rune:7729, tower:0 | volley×8 | — | 0 / 0.00 | 0 / 0 | charge:12101, cold:17053, slow:16783 | MATCH |
| builder / 3 | 25 / — | 0 | 1007 / 0 | 110.438 | 16276.90 / 15767.00 | 1428 / 103 | combine:2850, equip_passive:0, graft:240, passive_combine:156, passive_pack:1600, rune:10921, tower:0 | focus×2, nova×2, sharpshooter×2, siege×2, trapper×2, volley×2 | blood_oath T4×1, chain_master T2×1, expanse T4×1, soul_tether T2×1, soul_tether T3×1, swift_decay T3×1 | 1 / 1.00 | 93111 / 6901 | burn:9914, charge:1011, cold:34718, poison:1225, slow:34833, wet:29943 | MATCH |
| builder / 17 | 25 / — | 0 | 1007 / 0 | 144.438 | 15290.75 / 14955.00 | 1428 / 103 | combine:2700, equip_passive:0, graft:240, passive_combine:152, passive_pack:1600, rune:10263, tower:0 | focus×2, nova×2, sharpshooter×2, siege×2, trapper×2, volley×2 | blood_oath T3×1, harvest T1×1, harvest T3×1, lingering T3×1 | 1 / 1.00 | 102946 / 9265 | blind:13431, burn:5362, charge:4619, cold:15775, lit:5705, poison:2465, slow:15609, wet:30195 | MATCH |
| builder / 42 | 25 / — | 0 | 1007 / 0 | 110.324 | 16266.05 / 15833.00 | 1428 / 103 | combine:2850, equip_passive:0, graft:240, passive_combine:192, passive_pack:1600, rune:10951, tower:0 | focus×2, nova×2, sharpshooter×2, siege×2, trapper×2, volley×2 | blood_oath T1×1, momentum T1×1, momentum T4×1 | 1 / 1.00 | 102004 / 8918 | blind:1895, burn:5497, charge:1942, cold:21266, lit:1658, poison:2872, slow:21048, wet:34098 | MATCH |
| greedy / 3 | 23 / W24 | 20 | 907 / 20 | 121.343 | 26917.99 / 12968.00 | 1642 / 67 | combine:2340, equip_passive:0, passive_combine:156, passive_pack:1600, rune:8872, tower:0 | focus×1, nova×1, sharpshooter×1, siege×1, trapper×1, volley×4 | blood_oath T4×1, harvest T4×1, soul_tether T2×1, soul_tether T3×1, swift_decay T3×1 | 0 / 0.00 | 0 / 0 | blind:5661, burn:3192, charge:8583, cold:3280, lit:5661, mana_mark:9864, poison:1377, slow:3267 | MATCH |
| greedy / 17 | 20 / W21 | 20 | 780 / 20 | 82.142 | 21226.40 / 12914.00 | 1312 / 67 | combine:2340, equip_passive:0, passive_combine:152, passive_pack:1600, rune:8822, tower:0 | focus×1, nova×1, sharpshooter×1, siege×1, trapper×1, volley×4 | blood_oath T2×1, blood_oath T3×1, harvest T3×1, lingering T3×1 | 0 / 0.00 | 0 / 0 | blind:1861, burn:920, charge:10724, cold:2926, lit:1861, mana_mark:8666, poison:740, slow:2919 | MATCH |
| greedy / 42 | 20 / W21 | 20 | 782 / 19 | 67.574 | 21511.98 / 13067.00 | 1384 / 67 | combine:2340, equip_passive:0, passive_combine:192, passive_pack:1600, rune:8935, tower:0 | focus×1, nova×1, sharpshooter×1, siege×1, trapper×1, volley×4 | blood_oath T1×1, momentum T4×1 | 0 / 0.00 | 0 / 0 | blind:1960, burn:3213, charge:12133, cold:2315, lit:1960, mana_mark:7597, poison:220, slow:2293 | MATCH |
| novice / 3 | 19 / W20 | 20 | 725 / 21 | 69.420 | 10550.58 / 9521.00 | 1010 / 55 | combine:2080, rune:7441, tower:0 | focus×1, sharpshooter×2, siege×1, trapper×1, volley×3 | — | 0 / 0.00 | 0 / 0 | burn:2647, charge:4695, cold:772, poison:1879, shred:6102, slow:744, stun:5043, wet:2825 | MATCH |
| novice / 17 | 23 / W24 | 20 | 911 / 20 | 103.744 | 13867.20 / 10794.00 | 1267 / 67 | combine:2340, rune:8454, tower:0 | focus×1, nova×3, sharpshooter×1, volley×4 | — | 0 / 0.00 | 0 / 0 | burn:6704, charge:38098, cold:3197, poison:1570, shred:12056, slow:3180, stun:11739, wet:4534 | MATCH |
| novice / 42 | 19 / W20 | 20 | 715 / 20 | 52.301 | 11011.63 / 9715.00 | 994 / 55 | combine:2080, rune:7635, tower:0 | focus×1, sharpshooter×1, siege×1, trapper×2, volley×3 | — | 0 / 0.00 | 0 / 0 | burn:1055, charge:591, cold:395, poison:2720, shred:8913, slow:363, stun:7803, wet:3391 | MATCH |
| crafter_v2 / 3 | 21 / W22 | 20 | 816 / 20 | 85.783 | 12063.07 / 8169.00 | 1121 / 27 | combine:1590, equip_passive:0, graft:216, passive_pack:120, reuse:0, rune:6243, tower:0 | focus×1, nova×1, siege×1, trapper×1, volley×1 | blood_oath T1×1, momentum T1×1 | 3 / 1.40 | 59556 / 3738 | burn:25534, charge:974, cold:8912, poison:712, slow:9430, wet:5564 | n/a |
| crafter_v2 / 17 | 22 / W23 | 20 | 876 / 20 | 92.666 | 13356.97 / 8329.00 | 1230 / 27 | combine:1620, equip_passive:0, graft:216, passive_pack:120, reuse:0, rune:6373, tower:0 | focus×1, nova×1, siege×1, trapper×1, volley×1 | breaking_point T1×1, momentum T2×1 | 3 / 1.40 | 88512 / 6217 | burn:31511, charge:5055, cold:12850, poison:222, slow:12648, wet:8609 | n/a |
| crafter_v2 / 42 | 21 / W22 | 20 | 812 / 19 | 68.924 | 12763.15 / 8094.00 | 1125 / 27 | combine:1590, equip_passive:0, graft:216, passive_pack:40, reuse:0, rune:6248, tower:0 | focus×1, nova×1, siege×1, trapper×1, volley×1 | momentum T1×1 | 3 / 1.40 | 62032 / 4118 | burn:24957, charge:1769, cold:9893, poison:111, slow:9655, wet:5418 | n/a |

## Kontrollü deney tasarımı

**Tek müdahale tarif yapısıdır.** Her seed için normal oyunda sekiz gerçek kule ve G2 kökleri satın alınıp W10 bitirilir; bundan sonra aynı public save dosyası üç kola açılır. Başlangıç haritası classic, hücreler, kule kimlikleri, sınıflar, rarity ve bütün stat rolları, kök türleri, mevcut can/taş/mana, mağaza sayaçları ve başlangıç envanteri birebirdir. Pasif yoktur. Kaynak, ücretsiz ekipman veya kale bağışıklığı verilmez.

**Bütçe takvimi:** W10 sonunda her kola mevcut kazanılmış cüzdandan **1.600 mana yatırım hakkı**; W11–25 boyunca, W15 ve W20 kontrol noktaları dahil, **ek alışveriş hakkı 0**. Bütün alışveriş aynı W10 sınırında yapılır ve sonrasında kurulum dondurulur. Savaşta gelir üretimi devam eder ve ölçülür, fakat yeniden yatırılmaz. Böylece mana donörünün farklı geliri sonraki ekipmanı değiştiremez. Tohumlar arasında farklı harita/gelir olabilir; kaynak eşitliği her seed'in eşlenik kolları arasındadır.

- **Kök (`root`):** graft yok; bütçe mevcut kök derecelerine gider. Yeni kule/sınıf/pasif alınmaz.
- **Sığ (`shallow`):** ilk üç G2 gövdenin ilk yeteneğine üçer çıplak donör; maksimum derinlik 1.
- **Derin (`deep`):** aynı gövdeler, aynı donör türleri ve dereceleri; her dal bir sonraki donörü ilk yeteneğinde taşır, maksimum derinlik 3.

Sığ/derin ilk üç kule malzemeleri: Electric2 + [Ice3, Water2, Volcano2]; Fire2 + [Electric2, Ice3, Mana2]; Ice2 + [Electric2, Water2, Volcano2]. Diğer beş kule aynıdır. Örneğin ilk kule sığda `electric2{electric_hit:[ice3,water2,volcano2]}`, derinde `electric2{electric_hit:[ice3{ice_hit:[water2{water_hit:[volcano2]}]}]}` olur. Tam tarifler her ham JSON'un `setup` alanındadır.

**Sığ ve derin arasında malzeme çokluğu, dereceleri ve gerçekleşen mana harcaması da tam eşittir.** Kök kolunda aynı izinli element havuzu korunur, fakat adet/derece tahsisi kullanıcı isteği gereği kök yükseltmesine dönüşür. Bu kol tahsis politikasını kıyaslar; sığ–derin eşleştirmesi kadar sıkı bir özdeş malzeme karşılaştırması değildir. Oyun değişmeden şekli değiştirmek; taşıyıcıyı, alt olayın zamanını, tetik fırsatını ve derinlik düşüşünü birlikte değiştirir. Deney bunları birbirinden ayırmaz; yalnız 0,72 katsayısının tekil etkisini ölçmez.

Tohumlar **3, 17, 42, 1, 7, 11, 23, 31, 59, 73**. Küçük örneklemde denge hükmü vermemek için genişletilmiş matrisin on tohumu önceden sabitlendi ve tamamı çalıştırıldı. Aşağıdaki yayılım karşılaştırması ilk üçe niçin son hüküm bağlanmadığını sayısallaştırır. Sabit 50 ms simülasyon adımı, oyun hızı 1; sadece duvar süresi hızlandırılır. Her çocuk GNU `timeout 180` ve somut PID makbuzuyla, matris ayrıca `bg.sh` altında 1.500 saniye sınırla çalışır. Süreç adı deseniyle bekleme yoktur.

Her dalgada can kaybı, kaçak/öldürme, gerçek hasar/DPS, gerçekleşen toplam mana ve ortak bütçe başına DPS, bütün `graft_*`, `status.*`, `prop.*`, donma/frozen kill/shard sayaçları, **mini oluşumları ile mini saldırıları ayrı**, dönüşen HP ve gerçekten ödenen dönüşüm manası tutulur. Son düğüm derinliğine göre malzeme ve aşı ücretleri işlem defterinden çıkarılır. `tool.mini_spawn.*`, mevcut `combat.minis.spawned` tanı sayacının araç tarafından okunmasıdır; oyun kodu değişikliği değildir.

## Kontrollü sonuçlar — 10 tohum

**40/40 süreç geçerli:** 10 ortak başlangıç + 30 devam kolu. **260/260 kontrol geçti**, sıfır doğrulama hatası, sıfır timeout ve sıfır script hatası. Kontroller aynı checkpoint/cüzdan/bütçe, map/path, sınıf/hücre/rarity/stat rolları, ortak runtime hash'leri, koşu boyunca değişmeyen kaynaklar, aynı sığ/derin kök ve donörler, eşit gerçekleşen graft harcaması, pasifsizlik, gerçek maliyet ve hasar/mana/mini sayaç korunumu içerir. Ham kanıt: [manifest](runs/graft-accepted-manifest.json), [analiz](runs/graft-accepted-analysis.json), [305 dalgalık devam dökümü](runs/graft-accepted-analysis.waves.json). Devam satırlarının 275'i tamamlanan, 30'u kayıp dalgasıdır; ayrıca 100 ortak başlangıç dalgası vardır.

### Hayatta kalma

Aşağıda her hücre `tamamlanan / kayıp W; W10 sonrası öldürme / kaçak` gösterir. Bütün kollar W10'da 20 canla başladı ve sonunda düştü; toplam son can kaybı her kolda 20'dir. Fark, bu kaybın hangi dalgada oluştuğudur. Kaçaklar ile can kaybı boss nedeniyle her zaman aynı değildir.

| Tohum | Kök | Sığ | Derin |
| --- | --- | --- | --- |
| 3 | 16 / W17; 314 / 20 | 21 / W22; 562 / 19 | 19 / W20; 452 / 20 |
| 17 | 17 / W18; 337 / 21 | 23 / W24; 658 / 20 | 21 / W22; 551 / 19 |
| 42 | 15 / W16; 268 / 20 | 21 / W22; 545 / 21 | 19 / W20; 436 / 20 |
| 1 | 15 / W16; 249 / 20 | 22 / W23; 616 / 20 | 20 / W21; 515 / 19 |
| 7 | 16 / W17; 288 / 20 | 22 / W23; 605 / 19 | 20 / W21; 516 / 19 |
| 11 | 16 / W17; 294 / 20 | 22 / W23; 596 / 20 | 20 / W21; 512 / 19 |
| 23 | 15 / W16; 266 / 20 | 21 / W22; 551 / 23 | 19 / W20; 474 / 20 |
| 31 | 16 / W17; 307 / 20 | 22 / W23; 609 / 20 | 21 / W22; 554 / 20 |
| 59 | 16 / W17; 293 / 20 | 22 / W23; 614 / 20 | 20 / W21; 502 / 19 |
| 73 | 15 / W16; 266 / 21 | 22 / W23; 606 / 20 | 21 / W22; 535 / 19 |

Tamamlanan dalga ortalaması ± örneklem standart sapması: **kök 15,7 ± 0,675; sığ 21,8 ± 0,632; derin 20,0 ± 0,816**. Sığ, derinden her tohumda 1–2 dalga fazla yaşadı (ortalama **+1,8**); kökten 5–7 dalga fazla yaşadı (ortalama **+6,1**). Derin de kökten her tohumda 3–6 dalga fazla yaşadı (ortalama **+4,3**). Hiçbir kol W25'e ulaşmadı.

### Ortak W11–15: gerçek DPS, kaynak verimi ve savunma

Bütün 30 kolun **tamamladığı ortak beş dalga** kullanılır. DPS değerleri koşu başına hasar/süre hesabının on tohum ortalamasıdır; ortalama oran, havuzlanmış oran değildir. Mana paydası ortak başlangıçtaki satın alımları da içerir: ödenen = başlangıç harcaması + kol yatırımı; bütçe = başlangıç harcaması + 1.600. Tablo okunabilirliği için mana verimleri 1.000 ile çarpıldı. Terminal dalgaların kısa süreleri bu karşılaştırmaya girmez.

| Kol | Gerçek DPS ort. ± SS | 1.000 × DPS / ödenen mana | 1.000 × DPS / mana bütçesi | Öldürme ort. | Kaçak / can kaybı ort. |
| --- | --- | --- | --- | --- | --- |
| Kök | 58.386 ± 6.173 | 25.075 | 24.600 | 235.2 | 2.8 / 2.8 |
| Sığ | 64.240 ± 7.717 | 27.901 | 27.067 | 238.0 | 0.0 / 0.0 |
| Derin | 61.278 ± 6.426 | 26.614 | 25.818 | 238.0 | 0.0 / 0.0 |

Sığ ve derin bu pencerede aynı düşmanları kaçaksız öldürür; sığ bunu daha yüksek gerçek DPS ile tamamlar. Her eşlenik çiftin kendine ait daha uzun ortak tamamlanmış penceresinde DPS farkları ayrıca analizde tutulur: sığ−kök **+8,322 ± 3,817**, derin−kök **+4,308 ± 2,627**, derin−sığ **−11,559 ± 6,340**. Bu farklı pencereleri W11–15 ortalamalarıyla karıştırmayın.

İlk 3/17/42'nin ortak W11–15 penceresinde sığ–derin ortalama DPS farkı **4,022** iken tohumlar arası max−min yayılım sığda **16,879**, derinde **14,797** idi. Bu, üç tohumla genel denge hükmünü desteklemez; istenen genişletme yapıldı ve on tohum tamamlandı. [İlk üç tohum karşılaştırması](runs/three-seed-extension.json). On tohumdaki tutarlı yön, bu tarif setinin sonucu için daha güçlü kanıttır; popülasyon geneli veya bütün tarifler için istatistiksel garanti değildir.

### Aynı dalgalarda mekanikler

Aşağıdaki sayılar **10 tohum × ortak W11–15 toplamlarıdır**; tam yaşam süresi toplamları daha uzun yaşayan kola fazladan maruziyet sağlar ve bu tabloya karıştırılmadı. Aynı dalgaların süreleri değişebilir; saniye başına oranlar analizde `fixed_horizon_combat_counter_per_s` alanındadır. Status sayaçları yenilemeleri de sayar. Donma sayısı, donuk kalınan süre değildir.

| Sayaç | Kök | Sığ | Derin |
| --- | --- | --- | --- |
| `graft_trigger` | 0 | 271035 | 404957 |
| `graft_burst` | 0 | 22484 | 27592 |
| `freeze` | 1790 | 9502 | 15346 |
| `freeze_nova` | 0 | 0 | 0 |
| `kill_frozen` | 280 | 1428 | 1606 |
| `shard` | 0 | 0 | 0 |
| `shard_miss` | 0 | 0 | 0 |
| `tool.mini_spawn.volcano` | 0 | 570 | 715 |
| `tool.mini_spawn.hive` | 0 | 0 | 0 |
| `tool.mini_spawn.golem` | 0 | 0 | 0 |
| `tool.mini_spawn.meteor` | 0 | 0 | 0 |
| `mini_payload.attack` | 0 | 794 | 1082 |
| `conv.hp` | 0 | 50,785.952 | 49,177.917 |
| `conv.late` | 0 | 0 | 0 |
| `prop.AreaImpact.run` | 0 | 8980 | 12559 |
| `prop.ChainTransfer.hit` | 25325 | 12884 | 17069 |
| `prop.ChainTransfer.no_target` | 3466 | 2677 | 2906 |
| `prop.ChainTransfer.run` | 15559 | 15561 | 19975 |
| `prop.Pierce.run` | 8281 | 0 | 0 |
| `status.blind` | 14338 | 6605 | 7401 |
| `status.burn` | 4750 | 5808 | 6553 |
| `status.charge` | 26271 | 0 | 0 |
| `status.cold` | 8169 | 32622 | 50367 |
| `status.poison` | 10889 | 8053 | 9397 |
| `status.slow` | 8057 | 46010 | 69174 |
| `status.wet` | 8845 | 45758 | 68859 |
| Gerçekten ödenen dönüşüm manası | 0.000 | 5304.706 | 3819.172 |

Bu pencerede derin daha çok graft tetiği, donma ve mini üretmesine rağmen daha yüksek DPS veya daha uzun yaşam sağlamadı. Tetik sayısını hasara eşitlemek doğru değildir: taşıyıcı, zamanlama, düşük derinlik gücü, hedef fırsatı ve tekrar uygulamalar etkilidir; bunların tek tek payı bu deneyle ayrılmaz. **Shard = 0**, çünkü bu sabit tariflerde Ice G3 donörleri vardır; shard yeteneğinin açıldığı G4/G5 kullanımı denenmedi. Mini donör yalnız Volcano'dur; Hive/Golem/Meteor için görülen sıfır, katalog etkisizliği kanıtı değildir. Dönüşüm manası harcanmadığı için ekonomik çarpan ilerleyen dalgalarda ek ekipman yaratmaz.

### Maliyet ve derinlik

Bütün tohumlarda ek yatırım bütçesi 1.600; kök **1.555** harcar, **45** bırakır; sığ ve derin tam **1.529** harcar, **71** bırakır. Kök−graft harcama farkı **26 mana**dır; bölünemeyen gerçek yükseltmeler nedeniyle tam eşit harcama deneyi diye sunulmaz. Ortak başlangıç harcaması tohuma göre 769 veya 774 mana ve **55 taş**tır; üç kol içinde eşittir, müdahalede ek taş harcanmaz. W10 cüzdanları 3.081,425–3.486,150 mana olduğundan bütçe gerçek kazançla karşılanır.

Aşağıdaki derinlik maliyetleri **yalnız W10 ek yatırımı**, final düğüm yerleşimine göre malzeme ve işçilik makbuzlarıdır. Graft ücreti maliyetin alt kümesidir, toplamla tekrar toplanmaz.

| Kol | Derinlik 0 | Derinlik 1 | Derinlik 2 | Derinlik 3 | Toplam | Graft ücreti alt kümesi | Tarif maks / kule ort. derinliği |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Kök | 1555 | 0 | 0 | 0 | 1555 | 0 | 0 / 0.000 |
| Sığ | 0 | 1529 | 0 | 0 | 1529 | 240 | 1 / 0.375 |
| Derin | 0 | 522 | 563 | 444 | 1529 | 240 | 3 / 1.125 |

Tam fiyat/düğüm/donör dökümü [analizin `costs` alanında](runs/graft-accepted-analysis.json). Pasif kullanımı bütün kollarda sıfırdır. Sığ–derin tariflerinde aynı dokuz donör ve aynı dokuz graft işlemi vardır; bütün malzeme ve toplam graft bedeli eşittir.

## Neyi kanıtlar / neyi kanıtlamaz

**Desteklenen ölçüm:** düzeltilmiş crafter stok engelini yeni doğal koşularda önler ve mevcut rünleri kullanır. Bu sabit gövdeler, hücreler, donörler, yetenek bağları ve W10 bütçesi altında sığ tarifler on tohumda derinden daha uzun dayanmıştır; her iki graft tahsisi de kök yükseltme tahsisinden daha uzun dayanmıştır. Daha çok derin tetik/donma tek başına üstün savunma anlamına gelmemiştir.

**Desteklenmeyen hüküm:** bütün derin graftler zayıftır/gereksizdir, bütün sığ graftler iyidir, 0,72 değiştirilmelidir veya graft fiyatı değiştirilmelidir. Bu deney belirli üç tarif ailesini, tek yatırım sınırını, classic haritayı ve volley/sharpshooter gövdelerini kapsar. Altı sınıfın tümü, çoklu geç bütçe basamakları, derinlik 2'nin ayrı kolu, G4/G5 shard tarifleri, diğer mini türleri, pasif etkileşimleri, geniş dünya/fog ve gerçek oyuncu arayüzü denenmedi. Save normal oyun formatıdır; dalga ortası mermi/alan/summon taşınmaz. Yalnız aynı W10 kaydından açılan kollar birbiriyle karşılaştırılır. Başlangıç ve sonraki hücreler/sınıflar optimize edilmedi. Bu bir optimum strateji araması değildir.

**Sonraki adım — öneri, karar değil:** kuralları koruyarak W15/W20'de aynı ek bütçe basamaklarını açan eşlenik satın alma deneyi; ayrı depth-2 kolu, G4/G5 shard ve diğer mini donörleri; sonra farklı sınıf/hücre setleri ve bağımsız tohumlar. Daha geniş denge kararı ancak bu kapsam genişlemesi ve host görsel kabulünden sonra değerlendirilebilir. Bu görevde yeni denge sayısı önerilmedi veya uygulanmadı.

## Kabul ve teslim

- `bash tests/run.sh`: **2.943/2.943 geçti**, çıkış 0.
- `bash tests/python/run.sh`: **202/202** mekanik senaryo + **10/10** mechanics-v3 + **13/13** alan testi; monotonluk **403 ekleme / 0 düşüş**; compiler parity **2.185/2.185**, alan parity **29/29**; çıkış 0.
- Sandbox: gerçek [sonuç JSON'u](runs/acceptance/sandbox-smoke.json), `SANDBOX_RESULT_OK`, çıkış 0.
- Rendered: **host kapısı**, ilk gamescope koşusunda Vulkan fiziksel aygıt bulunamadı; **0/10** görsel suite tamamlandı, çıkış 1. [Ham log](runs/acceptance/gamescope-first-suite.log).
- Import: **host kapısı**, editör `_sock == -1` / `ERR_CANT_CREATE`, çıkış 1.
- Layout: **kaynak teslim kapısı**, `production/specs/asset_manifest.json` hem kopyada hem repo_base'de yok, çıkış 1. Tahmini manifest yazılmadı.
- Araç statik taraması: **0 hata**, önceden var olan `tools/fog_demo.gd` çıktı yoluna ilişkin **1 uyarı**; yeni Python araçları AST parse kontrolünden geçti.

[Kabul logları ve dönüş kodları](runs/acceptance/). Üç açık kapı başarı sayılmaz. 55 ana araştırma koşusunun motor loglarında **275 adet** mevcut Dummy renderer kapanış `ERROR` satırı var (her süreçte PagedAllocator + dört RID ailesi); script hatası yoktur. Uyarılar/ObjectDB/dependency sızıntı tanıları ham dosyalarda korunur; bu çalışma bunları düzelttiğini iddia etmez. Kontrollü 40 süreçte ayrıca **3.162 WARNING** satırı bulunur. Hesap/maliyet/hash/doğrulama hatası sayısı sıfırdır; GPU sunum kabulü ayrıdır.

**Son teslim denetimi:** seçili 57/57 süreç makbuzu geçerli (15 profil + 40 kontrollü + tekrar + envanter probu); en büyük gerçek hasar atıf farkı **1,601×10⁻⁷ HP**. Kaynak diff dry-run kontrolü **11/11 dosyada** uygulamaya uygun bulundu: [dry-run logu](runs/diff-dry-run.log).

Teslim: [bot_v3.diff](bot_v3.diff), [ham koşular](runs/), [son doğrulama](runs/delivery-validation.json), [kaynak koruma ve diff SHA256](runs/source-audit.json). Diff `repo_base → repo` yönündedir; `.godot`, `tests/artifacts`, `*.uid`, `__pycache__` ve Git metaverisi hariçtir. Yalnız araçlar, araç belgesi ve Türkçe TODO durumu değişti. Korunan runtime/veri/UI/asset/üretim alanlarından 429 dosya/bağlantı karşılaştırması değişiklik göstermedi. Deneysel/yarım pilotlar `runs/README.md` ile ayrılmıştır; ana istatistiklere katılmazlar.

Tekrar üretmek için görev kökünden `cd repo` sonrası:

```bash
bash tools/bg.sh start persona-v3 1800 -- env PYTHONDONTWRITEBYTECODE=1 python3 tools/run_personas.py --tag v3 --personas simple builder greedy novice crafter_v2 --jobs 3
bash tools/bg.sh wait persona-v3 1800
python3 tools/analyze_bot_v3.py
bash tools/bg.sh start graft-v3 1500 -- env PYTHONDONTWRITEBYTECODE=1 python3 tools/run_graft_control.py --tag graft-accepted --jobs 2
bash tools/bg.sh wait graft-v3 1500
python3 tools/analyze_graft_control.py --tag graft-accepted
python3 tools/bot_v3_delivery.py
```

Klasör değişimi veya ana projeye birleştirme yapılmadı; Claude incelemesi ve AGENTS.md'deki swap/host kabulü ayrı kalır.

# RuneCraft — oyuncu kombo defterim

50 farklı fikir denedim: 13 saf rün, sığ aşılar, üç kat derinlik, çağrı donörleri ve iki/üç kuleli takımlar. Kod ve mekanik değerlerini değiştirmedim. Bu defter, tek haritada kısa oyuncu denemeleridir; genel denge hükmü veya istatistiksel çalışma değildir.

**Okuma anahtarı ve ölçüm sınırı.** Ana 50 koşu ve taban çizgilerinin tamamı `classic`, seed 3, 150 sn, warmup 5 sn, speed 3, gerçek paketli dalgalar ve `break:3` kullanır. Ölçüm 145 sn; `mini_summons` bunun dışında başlangıçtan itibaren birikimli 150 sn sayımıdır. `spawned` ve son canlı da tüm koşunun durumudur; warmup sırasında olan öldürmeler delta sayaçlarına katılmaz. Kuleler yolun 8 / 11 / 14 noktasına en yakın yapılabilir hücrelerde: `[0,8]`, `[0,5]`, `[2,3]`; taban çizgisiyle hücreler aynıdır. Taban çizgisinde kule sayısı ve tariflerdeki en yüksek grade eşittir; mana bütçesi eşit değildir. Özellikle saf rün karşılaştırmaları farklı oyun tarzlarını karşılaştırır, aşı kazancı izole etmez.

**D\*** = sandbox `damage.dps`, zırh sonrası **overkill dahil** hasar / ölçülen süre. Gerçek can azaltma DPS'i **ölçülemedi**: mevcut sandbox, `combat.damage_real` değerini dışa aktarmıyor. Kaynak kontrolü `dmg.*` ve `tower.*` sayaçlarının hasarı canla sınırlamadan topladığını doğruladı ([combat.gd](repo/scripts/combat.gd), [sandbox.gd](repo/tools/sandbox.gd)). Bu yüzden aşağıdaki DPS yüzdeleri ve DPS/maliyet oranları **D\*** oranlarıdır; gerçek DPS farkı değildir. Her koşuda gerçek DPS için yalnız `0 ≤ gerçek DPS ≤ D*` diyebilirim. JSON'da eksik gerçek DPS alanlarını `null` bıraktım. Düzeltilmesi gereken raporlama: başlangıç/bitiş `damage_real` farkını ve kule başına gerçek hasarı kaydetmek; uygulamadım.

`Ö` öldürme, `K` kaçan; oklar **taban → kombo**. Aşama başlangıç→ulaşılan dalga, `T` tabanın ulaştığı dalga. Dalga bitişi öldürme/kaçışa bağlı olduğundan aynı sürede daha güçlü kurulum daha çok düşmanla karşılaşabilir. Öldürme farkı ve “önlenen kaçak” bu zaman penceresindeki farktır; birebir aynı düşmanların eşleştirilmiş sonucu değildir. Özellikle canlı sonu ve farklı dalgaya erişim dikkate alınmalı.

Maliyet = rapordaki toplam **nominal mana / kule taşı**; satın alma, birleştirme ve aşı ücretleri dahildir. Dinamik dükkân zamları bu statik rune değerine dahil değildir; gerçek alışveriş daha pahalı olabilir. Taş maliyeti sırasıyla 4, 5, 6; 1/2/3 kule toplamı 4/9/15. Yargılar bu nominal bedele ve denenen aşamaya göre oyuncu kanaatimdir. “Ucuz” güçlü bir aday anlamındadır; kesin bir nerf önerisi değildir.

Headless mod görsel çizmez: **hiçbir satırda animasyonu gördüğümü veya fiziksel oyun hissini doğruladığımı iddia etmiyorum.** His sütunu sonuçların ve tooltip'teki neden-sonucun bende oluşturduğu oyuncu beklentisidir. Olay sayısı benzersiz düşman sayısı değildir; `prop.*.run` başarılı isabet değildir; `shard` parça denemesi, `shard_miss` hedef bulamayanıdır. Bir sayacın yokluğu, özellikle brood/rupture için, mekaniğin oyunda eksik olduğunu tek başına kanıtlamaz.

## 1. Kısa özet: seçtiğim beşer kombo

**En eğlenceli adaylar**

- **#50, tasarruflu süper kovan üçlüsü:** 25'ten başlayan koşuda 34 öldürme / 0 kaçan; itme, zırh kırma, ışık ve kanama aynı orduda birleşti, bir düşman hâlâ canlı.
- **#44, kanatan su + buzlu lav:** 138 donma ve 677 nova uygulaması, alanı kontrol makinesine çevirdi; 27 kaçak yüzünden zafer değil.
- **#39, ateşe üç küçük elektrik:** 329 zincir isabeti ve 65 öldürme / 0 kaçan, kardeş donörlerle paket temizleme fikrini ödüllendirdi.
- **#31, buz yumruklu golem:** 4 donmuş öldürme sonunda 12 parça denemesini açtı; 10'u hedef bulamadı.
- **#37, yanma→zehir→ölüm yıldırımı→buz:** üç kat derinlikteki son halkaya ulaşıp bir kez dondurması, gerçekten domino kurduğum hissini verdi.

**En güçlü bulduklarım — kendi aşamaları ve tabanları içinde, çapraz dalga sıralaması değil**

- **#50:** geç oyun 25'te 150 sn'de 34/0, ek 180 sn kontrolünde 35/0 ve 26'ya geçiş; nominal 10.632 mana / 15 taş.
- **#49:** geç oyun 25'te 34/1; aynı sade taban 1/34, fakat 14.832 mana ile #50'den pahalı ve bu pencerede daha çok kaçırdı.
- **#47:** 15'te üç zehirli meteor 34/1; üç sade meteor 10/25, 6.420 mana / 15 taş.
- **#25:** 13'te tek zehirli meteor 43/5; sade meteor 0/32, 2.140 mana / 4 taş.
- **#39:** 8'de tek üç-elektrikli ateş 65/0; sade ateş 16/16, 1.580 mana / 4 taş.

**En hayal kırıklığı yaratanlar**

- **#17:** buz parçalarının altına iki kat zincir kurdum; donmuş ölüm sıfır olunca 446 ek mana sonuç üretmedi.
- **#15:** zehir eşiğindeki ateşe 220 mana verdim; öldürme ve kaçak sade zehirle aynı kaldı.
- **#34:** donmadan üç mini kovan çıktı ama 300 ek mana savunma sonucunu değiştirmedi.
- **#35:** meteor yağmurundaki mini volkan 2 kez doğdu; toplam 2.460 manaya 0 öldürme / 35 kaçan kaldı.
- **#45:** 5.786 manalık üç kuleli büyük plan 20'de yalnız 1 düşman öldürdü; buz parçası kolu yine hiç açılmadı.

## 2. Bütün kombo denemeleri

Tarifler kule sırasındadır. Her deney bağlantısı altında giriş, gerçek çıktı, taban çizgisi ve denemeden önce alınan tooltip bulunur. Eksik/“ne gerekir” sütununda tetik koşulunu yakalayamamak ile gerçek eksik mekaniği ayırdım.

| # | Fikir (oyuncu dilinde) | Tarif(ler) / kuleler | Aşama | Çalıştı mı? | Kanıt | Performans (taban → kombo) | Maliyet mana / taş (taban) | Güç/maliyet | Eksik mekanik / ne gerekir | Oyuncu hissi | Deney dosyası |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 01 | Tek ucuz ateşle başlasam? | 1: `fire1` | 3→4 (T→4); son canlı 5 | evet | `dmg.fire`=322 | Ö 7→7 (+0); K 14→14 (+0); D* 2.13→2.22 (+4.2%) | 40 / 4 (40 / 4) | adil | Eksik saptamadım; tek hedefli başlangıç savunması. | Ucuz ve doğrudan; fazladan hasar daha az kaçak getirmedi. | [giriş](runs/p01.json) · [çıktı](runs/p01.out.json) · [taban](runs/b_w3_6305ab6ec2.out.json) · [tip1](runs/tooltip_d20705e05c999cd5.txt) |
| 02 | Saf buz üç vuruşu bekleyebilir mi? | 1: `ice3` | 3→4 (T→4); son canlı 7 | kısmen | `freeze`=6; `status.cold`=32 | Ö 13→11 (-2); K 8→8 (+0); D* 3.57→2.96 (-17.1%) | 200 / 4 (200 / 4) | pahalı | Donma için aynı hedefte üç isabet; erken düşman bunu beklemiyor. | Kontrol fikrini anlıyorum ama ateşe göre öldürme kaybettim. | [giriş](runs/p02.json) · [çıktı](runs/p02.out.json) · [taban](runs/b_w3_fcc5ad8b86.out.json) · [tip1](runs/tooltip_480018ae0fe9dca1.txt) |
| 03 | Paketleri sade yıldırımla zincirlesem? | 1: `electric3` | 3→4 (T→4); son canlı 4 | evet | `prop.ChainTransfer.hit`=47; `prop.ChainTransfer.no_target`=28 | Ö 13→15 (+2); K 8→7 (-1); D* 3.57→4.04 (+13.2%) | 200 / 4 (200 / 4) | ucuz | Eksik saptamadım; komşu gerektiriyor. | Küçük bir pakete bir mermi göndermek şimdiden değerli. | [giriş](runs/p03.json) · [çıktı](runs/p03.out.json) · [taban](runs/b_w3_fcc5ad8b86.out.json) · [tip1](runs/tooltip_c882ce294c1c58dc.txt) |
| 04 | Zehri üst üste koyup beklesem? | 1: `poison3` | 8→9 (T→9); son canlı 17 | kısmen | `status.poison`=51; `dmg.poison`=1012.9 | Ö 4→4 (+0); K 24→25 (+1); D* 6.95→6.99 (+0.6%) | 200 / 4 (200 / 4) | pahalı | Zehir var; bu konum ve G3, orta dalgayı tutmuyor. | Bekledim; zehir çalıştı ama sürüyü durdurmadı. | [giriş](runs/p04.json) · [çıktı](runs/p04.out.json) · [taban](runs/b_w8_fcc5ad8b86.out.json) · [tip1](runs/tooltip_8b41dc63ff662188.txt) |
| 05 | Suyla düşmanı geri yollasam? | 1: `water3` | 3→4 (T→4); son canlı 5 | evet | `push`=28; `status.wet`=28 | Ö 13→11 (-2); K 8→10 (+2); D* 3.57→2.94 (-17.6%) | 200 / 4 (200 / 4) | pahalı | İtme var; tek başına bitirme hasarı az. | Geri itmek anlaşılır, fakat kaleyi ateşten iyi korumadı. | [giriş](runs/p05.json) · [çıktı](runs/p05.out.json) · [taban](runs/b_w3_fcc5ad8b86.out.json) · [tip1](runs/tooltip_4c8e1dc0a1c88d70.txt) |
| 06 | Taşı parçalatıp zırh kırsam? | 1: `stone3` | 8→9 (T→9); son canlı 18 | evet | `prop.SpawnFragments.run`=35; `status.shred`=92 | Ö 4→5 (+1); K 24→23 (-1); D* 6.95→9.13 (+31.4%) | 200 / 4 (200 / 4) | adil | Parçaların ayrı isabet sayacı yok. | Küçük bütçede daha tok bir vuruş; az da olsa kaçak kurtardı. | [giriş](runs/p06.json) · [çıktı](runs/p06.out.json) · [taban](runs/b_w8_fcc5ad8b86.out.json) · [tip1](runs/tooltip_93f084b4d25242bd.txt) |
| 07 | Işıkla paketi delip herkesi aydınlatsam? | 1: `light5` | 8→9 (T→9); son canlı 12 | kısmen | `prop.Pierce.run`=60; `status.lit`=151; `status.blind`=151 | Ö 16→18 (+2); K 13→16 (+3); D* 15.23→15.29 (+0.4%) | 900 / 4 (900 / 4) | adil | Işık işareti var; destek kule olmayınca takım katkısı sınanmadı. | Parlak bir destek fikri; tek başına daha fazla kaçırdı. | [giriş](runs/p07.json) · [çıktı](runs/p07.out.json) · [taban](runs/b_w8_45000d5557.out.json) · [tip1](runs/tooltip_fd87191f882b18b2.txt) |
| 08 | Kanama, yürüdükçe öldürse? | 1: `blood5` | 8→9 (T→9); son canlı 11 | evet | `status.bleed`=51; `dmg.blood`=1667.51 | Ö 16→21 (+5); K 13→14 (+1); D* 15.23→11.50 (-24.5%) | 900 / 4 (900 / 4) | adil | Rupture ayrı sayaçta yok; kan hasarı tek başına patlamayı kanıtlamaz. | DPS düşük görünürken daha çok öldürmesi şaşırttı. | [giriş](runs/p08.json) · [çıktı](runs/p08.out.json) · [taban](runs/b_w8_45000d5557.out.json) · [tip1](runs/tooltip_5903b76437b6dc9d.txt) |
| 09 | Tek büyük meteor yeter mi? | 1: `meteor5` | 8→9 (T→9); son canlı 1 | evet | `prop.AreaImpact.run`=30; `prop.MultiImpact.run`=24; `prop.SpawnFragments.run`=30 | Ö 16→30 (+14); K 13→15 (+2); D* 15.23→22.00 (+44.5%) | 1220 / 4 (900 / 4) | adil | Alan/yağmur çalıştırması ayrı gerçek isabet demek değil. | Tok darbe isteğimi karşılıyor; tek meteor yine çok kaçırıyor. | [giriş](runs/p09.json) · [çıktı](runs/p09.out.json) · [taban](runs/b_w8_45000d5557.out.json) · [tip1](runs/tooltip_852cca836910e579.txt) |
| 10 | Yolu yanardağlara bıraksam? | 1: `volcano5` | 8→9 (T→9); son canlı 13 | kısmen | `dmg.lava`=2338.83; `prop.AreaImpact.run`=35 | Ö 26→15 (-11); K 10→18 (+8); D* 18.79→16.13 (-14.2%) | 1220 / 4 (1220 / 4) | pahalı | Havuzun alan hasarı ayrı sayaçta yok; konuma bağımlı. | Yanardağ fikri büyük, tek başına golemden zayıf kaldı. | [giriş](runs/p10.json) · [çıktı](runs/p10.out.json) · [taban](runs/b_w8_3aa6e4f149.out.json) · [tip1](runs/tooltip_ba8a85a54898225c.txt) |
| 11 | Golem yumruğu ve üçüncü vuruş şoku? | 1: `golem5` | 8→9 (T→9); son canlı 10 | kısmen | `dmg.physical`=2725 | Ö 16→26 (+10); K 13→10 (-3); D* 15.23→18.79 (+23.4%) | 1220 / 4 (900 / 4) | adil | Yumruk hasarı var; üçüncü vuruş slam için ayrı kanıt yok. | Yürüyen savunma işe yarıyor; özel vuruşu kayıttan seçemiyorum. | [giriş](runs/p11.json) · [çıktı](runs/p11.out.json) · [taban](runs/b_w8_45000d5557.out.json) · [tip1](runs/tooltip_3aa6e4f14940e67f.txt) |
| 12 | Böcek ordusu kendini çoğaltsa? | 1: `hive5` | 8→9 (T→9); son canlı 1 | kısmen | `dmg.physical`=2558.7 | Ö 26→32 (+6); K 10→13 (+3); D* 18.79→17.65 (-6.1%) | 1220 / 4 (1220 / 4) | adil | Brood çoğalma ve ortak hedef için ayrı sayaç yok. | Böcekler çok öldürdü; çoğalma fantezisini bu çıktı doğrulamıyor. | [giriş](runs/p12.json) · [çıktı](runs/p12.out.json) · [taban](runs/b_w8_3aa6e4f149.out.json) · [tip1](runs/tooltip_96583f92f3df61d8.txt) |
| 13 | Mana kazanırken savunabilir miyim? | 1: `mana5` | 8→9 (T→9); son canlı 16 | kısmen | `status.mana_mark`=44; `dmg.arcane`=986.7 | Ö 16→8 (-8); K 13→22 (+9); D* 15.23→6.80 (-55.4%) | 900 / 4 (900 / 4) | pahalı | İşaret var; kazanılan mana ve kristal taşları sandbox dışa aktarmıyor. | Gelir kulesini savaş kulesi gibi yargılamak eksik; tek savunma olarak zayıf. | [giriş](runs/p13.json) · [çıktı](runs/p13.out.json) · [taban](runs/b_w8_45000d5557.out.json) · [tip1](runs/tooltip_88c03fb21fa54528.txt) |
| 14 | Yanan adama bir de zehir damlasa? | 1: `fire3{burn:[poison3]}` | 8→9 (T→9); son canlı 12 | evet | `status.burn`=49; `status.poison`=94; `dmg.poison`=807.91 | Ö 4→19 (+15); K 24→15 (-9); D* 6.95→12.15 (+74.8%) | 420 / 4 (200 / 4) | adil | Ölüm bulaşması G3 zehirde kilitli; eksiklik değil. | Yanık üstüne zehir ucuz bir tarifle gözle görülür sonuç farkı vaat ediyor. | [giriş](runs/p14.json) · [çıktı](runs/p14.out.json) · [taban](runs/b_w8_fcc5ad8b86.out.json) · [tip1](runs/tooltip_a96bdf45b0163c5e.txt) |
| 15 | Zehir yığını her eşiğinde ateş saçsa? | 1: `poison5{toxic_stack:[fire3]}` | 8→9 (T→9); son canlı 8 | kısmen | `status.poison`=78; `status.burn`=2; `dmg.fire`=23.76 | Ö 31→31 (+0); K 7→7 (+0); D* 17.96→17.90 (-0.3%) | 1120 / 4 (900 / 4) | pahalı | Ateş sadece iki kez yanma uyguladı; eşiğe güvenmek pahalı. | Aşıya para verdim, sade zehirle aynı öldürme ve kaçağı aldım. | [giriş](runs/p15.json) · [çıktı](runs/p15.out.json) · [taban](runs/b_w8_d6f75ab7f0.out.json) · [tip1](runs/tooltip_a6f26fbd43b80806.txt) |
| 16 | Buzun donmasına su taksam? | 1: `ice5{freeze:[water3]}` | 8→9 (T→9); son canlı 18 | kısmen | `freeze`=6; `freeze_nova`=6; `push`=6; `status.wet`=6; `kill_frozen`=0 | Ö 10→10 (+0); K 18→18 (+0); D* 8.01→8.03 (+0.2%) | 1120 / 4 (900 / 4) | pahalı | Su donmadan sonra geliyor; ilk donmayı hızlandıran ön hazırlık değil. | Donunca itiyor ama savunma sonucum değişmedi. | [giriş](runs/p16.json) · [çıktı](runs/p16.out.json) · [taban](runs/b_w8_e81b470d6f.out.json) · [tip1](runs/tooltip_279e0f5b3f8964b6.txt) |
| 17 | Ölen buzdan yıldırım, yıldırımdan tekrar buz? | 1: `ice5{ice_shards:[electric3{chain:[ice3]}]}` | 13→14 (T→14); son canlı 33 | hayır | `freeze`=14; `kill_frozen`=0; `shard`=0; `prop.ChainTransfer.hit`=0 | Ö 4→4 (+0); K 29→29 (+0); D* 9.40→9.40 (+0.0%) | 1346 / 4 (900 / 4) | pahalı | Donmuş ölüm yok: parça ve altındaki elektrik/buz hiç başlayamadı. | Harika görünen zincirin ilk kapısı kapalı kaldı; aşı bütçesi boşa gitti. | [giriş](runs/p17.json) · [çıktı](runs/p17.out.json) · [taban](runs/b_w13_e81b470d6f.out.json) · [tip1](runs/tooltip_1a9e6aa53f57a490.txt) |
| 18 | Zincir yıldırım önce hedefleri ıslatsa? | 1: `electric5{chain:[water3]}` | 8→9 (T→9); son canlı 4 | evet | `prop.ChainTransfer.hit`=155; `status.wet`=136; `push`=136; `dmg.water`=380.53 | Ö 10→26 (+16); K 17→16 (-1); D* 14.44→20.79 (+44.0%) | 1120 / 4 (900 / 4) | adil | Aynı vuruşta ıslatmanın elektrikten önce olduğunu sayaç kanıtlamıyor. | Zincirin suyu pakete taşıması çalıştı; G3 donör tatlı bir yatırım. | [giriş](runs/p18.json) · [çıktı](runs/p18.out.json) · [taban](runs/b_w8_5b7ff4a61c.out.json) · [tip1](runs/tooltip_37f4dd77affa6cd1.txt) |
| 19 | Islatma olayının içine yıldırım koysam? | 1: `water5{wet:[electric5]}` | 8→9 (T→9); son canlı 13 | evet | `status.wet`=84; `prop.ChainTransfer.hit`=201; `status.charge`=274 | Ö 9→27 (+18); K 18→6 (-12); D* 10.00→18.48 (+84.8%) | 1820 / 4 (900 / 4) | adil | Şok boşalması ayrı sayaçta yok. | Önce ıslat, sonra elektrik: okunması kolay ve kaçakta belirgin kazanç. | [giriş](runs/p19.json) · [çıktı](runs/p19.out.json) · [taban](runs/b_w8_629d474b1f.out.json) · [tip1](runs/tooltip_a044f90ebb1f2110.txt) |
| 20 | Suyun ittiği düşman kanasa? | 1: `water5{push:[blood5]}` | 8→9 (T→9); son canlı 1 | evet | `push`=108; `status.bleed`=102; `dmg.blood`=2119.35 | Ö 9→44 (+35); K 18→1 (-17); D* 10.00→23.15 (+131.5%) | 1820 / 4 (900 / 4) | ucuz | Kanama ve itme kanıtlı; hareket hasarı ile rupture payları ayrışmıyor. | İtmenin artık hasara dönüşmesi çok tatmin edici bir fikir; 1 kaçak! | [giriş](runs/p20.json) · [çıktı](runs/p20.out.json) · [taban](runs/b_w8_629d474b1f.out.json) · [tip1](runs/tooltip_ce118ceef4306517.txt) |
| 21 | Kanayanı kendi kanaması geri itse? | 1: `blood5{bleed:[water5]}` | 8→9 (T→9); son canlı 14 | kısmen | `status.bleed`=48; `push`=77; `dmg.water`=392.49 | Ö 21→20 (-1); K 14→12 (-2); D* 11.50→11.75 (+2.2%) | 1820 / 4 (900 / 4) | pahalı | Taşıyıcı dışı itme 2 sn sınırı; sonsuz kanama-itiş döngüsü yok. | Ters yöndeki tarif aynı sihri üretmedi; iki kat manayı hak etmiyor. | [giriş](runs/p21.json) · [çıktı](runs/p21.out.json) · [taban](runs/b_w8_5903b76437.out.json) · [tip1](runs/tooltip_9caae3e9ec43a418.txt) |
| 22 | Yanmaya su takmak ateşi söndürür mü? | 1: `fire5{burn:[water3]}` | 8→9 (T→9); son canlı 14 | kısmen | `status.burn`=45; `status.wet`=79; `push`=31 | Ö 16→19 (+3); K 16→13 (-3); D* 12.96→13.27 (+2.4%) | 1120 / 4 (900 / 4) | pahalı | Islaklık yanma süresini kısaltır; söndürme miktarı/süresi raporlanmıyor. | Ateş-su birbirini bütünüyle iptal etmedi, ama küçük kazanç verdi. | [giriş](runs/p22.json) · [çıktı](runs/p22.out.json) · [taban](runs/b_w8_22d22dff26.out.json) · [tip1](runs/tooltip_1c760e8ed614146a.txt) |
| 23 | Yanan hedefi suyla daha sert geri itsem? | 1: `water5{push:[fire5]}` | 13→14 (T→14); son canlı 31 | evet | `push`=144; `status.burn`=144; `dmg.fire`=2714.24 | Ö 1→8 (+7); K 31→26 (-5); D* 8.94→29.12 (+225.7%) | 1820 / 4 (900 / 4) | adil | Yanık hedefe büyüyen itiş mesafesi ayrı kaydedilmiyor. | İtmenin üstüne ateş eklemek işe yaradı; sinerji miktarını ayıramıyorum. | [giriş](runs/p23.json) · [çıktı](runs/p23.out.json) · [taban](runs/b_w13_629d474b1f.out.json) · [tip1](runs/tooltip_d7b93723f82e505a.txt) |
| 24 | Lav havuzu düşmanı içeride geri itse? | 1: `volcano5{lava_pool:[water5]}` | 13→14 (T→14); son canlı 34 | kısmen | `push`=37; `status.wet`=94; `dmg.water`=188.53 | Ö 1→1 (+0); K 31→31 (+0); D* 14.41→16.46 (+14.2%) | 2140 / 4 (1220 / 4) | pahalı | Havuzdan su/itme var; alan içinde kalma süresi yok. | Düşmanı lavda tutmak istedim, tek öldürme değişmedi. | [giriş](runs/p24.json) · [çıktı](runs/p24.out.json) · [taban](runs/b_w13_ba8a85a548.out.json) · [tip1](runs/tooltip_eb89e5fe5d203662.txt) |
| 25 | Meteor bütün paketi zehirlese? | 1: `meteor5{meteor_area:[poison5]}` | 13→14 (T→14); son canlı 18 | evet | `prop.AreaImpact.run`=31; `status.poison`=203; `dmg.poison`=5646.37 | Ö 0→43 (+43); K 32→5 (-27); D* 28.75→67.49 (+134.7%) | 2140 / 4 (1220 / 4) | ucuz | Zehir bulaşması için ayrı aktarım sayacı yok; alan zehri kesin. | Meteorun sadece çarpmayıp paketi zehirlemesi asıl sıçrama oldu. | [giriş](runs/p25.json) · [çıktı](runs/p25.out.json) · [taban](runs/b_w13_852cca8369.out.json) · [tip1](runs/tooltip_9101171d4cbe3a3e.txt) |
| 26 | Bulaşan zehir ölümde meteor yağdırsa? | 1: `poison5{contagion:[meteor5]}` | 13→14 (T→14); son canlı 31 | evet | `status.poison`=62; `mini_summons.meteor`=7; `dmg.impact`=794.35 | Ö 7→9 (+2); K 28→26 (-2); D* 17.30→23.71 (+37.1%) | 2140 / 4 (900 / 4) | pahalı | Ölüm gerektiriyor; ilk öldürmeye yardım etmiyor, mini çağrı beklemeli. | Zehir ölüsünden meteor çıktı; güzel ama pahalı bir kuyruk etkisi. | [giriş](runs/p26.json) · [çıktı](runs/p26.out.json) · [taban](runs/b_w13_d6f75ab7f0.out.json) · [tip1](runs/tooltip_9d4e6d4985806b73.txt) |
| 27 | Elektrik aşırı yüklenince paket donsa? | 1: `electric5{overload:[ice5]}` | 13→14 (T→14); son canlı 32 | kısmen | `status.charge`=235; `status.cold`=60; `freeze`=0; `dmg.ice`=961.27 | Ö 0→2 (+2); K 32→31 (-1); D* 15.58→22.79 (+46.3%) | 1820 / 4 (900 / 4) | pahalı | Buz yükleri var ama donma yok; tekrar vuruş eşiği aşılamadı. | Aşırı yükte buz geliyor, beklediğim donmuş paket gelmiyor. | [giriş](runs/p27.json) · [çıktı](runs/p27.out.json) · [taban](runs/b_w13_5b7ff4a61c.out.json) · [tip1](runs/tooltip_f30f6d9a0101b634.txt) |
| 28 | Donma halkası zehri etrafa yaysa? | 1: `ice5{frost_nova:[poison5]}` | 13→14 (T→14); son canlı 33 | kısmen | `freeze`=14; `freeze_nova`=29; `status.poison`=29; `kill_frozen`=0 | Ö 4→4 (+0); K 29→29 (+0); D* 9.40→15.09 (+60.5%) | 1820 / 4 (900 / 4) | pahalı | Nova zehir uyguluyor ama ek öldürme/kaçak kazancı sıfır. | Sayaçlar doluyor, savunma sonucu dolmuyor. | [giriş](runs/p28.json) · [çıktı](runs/p28.out.json) · [taban](runs/b_w13_e81b470d6f.out.json) · [tip1](runs/tooltip_24fa6a745b2aa00d.txt) |
| 29 | Taş parçaları yıldırım taşısa? | 1: `stone5{fragments:[electric5]}` | 13→14 (T→14); son canlı 34 | kısmen | `prop.SpawnFragments.run`=37; `prop.ChainTransfer.hit`=195; `status.charge`=264 | Ö 0→1 (+1); K 32→31 (-1); D* 16.90→22.14 (+31.0%) | 1820 / 4 (900 / 4) | pahalı | Zincirler var; bu aşamada bitirme gücü hâlâ az. | Çok elektrik isabetine rağmen sadece bir öldürme: gösteri tek başına yetmiyor. | [giriş](runs/p29.json) · [çıktı](runs/p29.out.json) · [taban](runs/b_w13_45000d5557.out.json) · [tip1](runs/tooltip_4ab2255a875491e8.txt) |
| 30 | Delen ışık herkese zehir sürse? | 1: `light5{pierce:[poison5]}` | 13→14 (T→14); son canlı 23 | evet | `prop.Pierce.run`=66; `status.poison`=152; `status.lit`=189 | Ö 0→28 (+28); K 32→15 (-17); D* 17.66→47.06 (+166.5%) | 1820 / 4 (900 / 4) | ucuz | Delişin zehir taşıması açık; ölüm bulaşması ayrı kanıtlanmıyor. | Hızlı bir destek ışınını paket zehirleyiciye çevirmek değerli. | [giriş](runs/p30.json) · [çıktı](runs/p30.out.json) · [taban](runs/b_w13_fd87191f88.out.json) · [tip1](runs/tooltip_7678b73a1314e10d.txt) |
| 31 | Golem yumrukları düşmanı dondursa? | 1: `golem5{golem_punch:[ice5]}` | 13→14 (T→14); son canlı 28 | evet | `freeze`=10; `kill_frozen`=4; `shard`=12; `shard_miss`=10 | Ö 7→14 (+7); K 28→23 (-5); D* 28.86→23.35 (-19.1%) | 2140 / 4 (1220 / 4) | adil | 12 parça denemesinin 10 u hedef bulmadı; komşu ve ölüm zamanlaması gerekiyor. | Golem sonunda buzun ölüm kapısını açtı; parça yağmurunun çoğu boşa gitti. | [giriş](runs/p31.json) · [çıktı](runs/p31.out.json) · [taban](runs/b_w13_3aa6e4f149.out.json) · [tip1](runs/tooltip_b3d208639be3ecb4.txt) |
| 32 | Her böcek zehir enjekte etse? | 1: `hive5{beetle_bite:[poison5]}` | 13→14 (T→14); son canlı 24 | evet | `status.poison`=307; `dmg.poison`=2200.18 | Ö 15→25 (+10); K 23→17 (-6); D* 17.57→31.95 (+81.8%) | 2140 / 4 (1220 / 4) | adil | Brood ayrıca doğrulanamıyor; ısırıkların zehir taşıdığı açık. | Böcekleri küçük enjektörlere çevirmek zahmetsiz bir güç artışı. | [giriş](runs/p32.json) · [çıktı](runs/p32.out.json) · [taban](runs/b_w13_96583f92f3.out.json) · [tip1](runs/tooltip_34a586dac5ce43b4.txt) |
| 33 | Ateş mermisinden küçük golem çıksa? | 1: `fire5{fire_hit:[golem3]}` | 8→9 (T→9); son canlı 12 | evet | `mini_summons.golem`=10; `dmg.physical`=501.53 | Ö 16→20 (+4); K 16→14 (-2); D* 12.96→14.97 (+15.5%) | 1200 / 4 (900 / 4) | adil | Mini golem tam golem değil; kısa ömür ve bekleme var. | Mermiden yardımcı çıkması fikri çalıştı; kazanç ölçülü. | [giriş](runs/p33.json) · [çıktı](runs/p33.out.json) · [taban](runs/b_w8_22d22dff26.out.json) · [tip1](runs/tooltip_97faec7b75715967.txt) |
| 34 | Dondurduğum yerden böcekler çıksa? | 1: `ice5{freeze:[hive3]}` | 8→9 (T→9); son canlı 18 | kısmen | `freeze`=5; `mini_summons.hive`=3; `dmg.physical`=37.8 | Ö 10→10 (+0); K 18→18 (+0); D* 8.01→8.13 (+1.5%) | 1200 / 4 (900 / 4) | pahalı | Donma seyrek: sadece üç mini kovan; öldürme/kaçak değişmedi. | Böcekler doğdu, ama donma olayına bağlamak doğumlarını kısıtladı. | [giriş](runs/p34.json) · [çıktı](runs/p34.out.json) · [taban](runs/b_w8_e81b470d6f.out.json) · [tip1](runs/tooltip_9a1df335793a5114.txt) |
| 35 | Meteor yağmuruna minik yanardağlar eklesem? | 1: `meteor5{meteor_shower:[volcano5]}` | 15→16 (T→16); son canlı 8 | kısmen | `prop.MultiImpact.run`=11; `mini_summons.volcano`=2; `dmg.lava`=97.94 | Ö 0→0 (+0); K 35→35 (+0); D* 16.49→17.17 (+4.1%) | 2460 / 4 (1220 / 4) | pahalı | Mini volkan yalnızca iki kez doğdu; öldürme zinciri başlamadı. | Meteor yağmurundan volkan çıkması pahalı bir havai fişek gibi kaldı. | [giriş](runs/p35.json) · [çıktı](runs/p35.out.json) · [taban](runs/b_w15_852cca8369.out.json) · [tip1](runs/tooltip_5f829a431e313276.txt) |
| 36 | Donma suyu itsin, su kanatsın? | 1: `ice5{freeze:[water3{push:[blood3]}]}` | 13→14 (T→14); son canlı 32 | kısmen | `freeze`=15; `push`=14; `status.bleed`=14; `kill_frozen`=1; `shard`=3; `shard_miss`=3 | Ö 4→5 (+1); K 29→29 (+0); D* 9.40→9.99 (+6.3%) | 1346 / 4 (900 / 4) | pahalı | Zincir çalıştı ama çıkan üç parçanın üçü de hedefsiz. | Don-sula-kanat fikri okunuyor; yalnız bir ek öldürme getirdi. | [giriş](runs/p36.json) · [çıktı](runs/p36.out.json) · [taban](runs/b_w13_e81b470d6f.out.json) · [tip1](runs/tooltip_c0444eb425277426.txt) |
| 37 | Yanma zehri, ölüm yıldırımı, zincir buzu doğursa? | 1: `fire5{burn:[poison4{contagion:[electric4{chain:[ice3]}]}]}` | 15→16 (T→16); son canlı 8 | evet | `status.poison`=87; `prop.ChainTransfer.hit`=12; `status.cold`=12; `freeze`=1 | Ö 0→6 (+6); K 35→29 (-6); D* 11.05→21.35 (+93.2%) | 2040 / 4 (900 / 4) | adil | Derindeki buza çok az olay kaldı; G3 buzda parçalar kilitli. | Dört rünlü domino gerçekten son halkaya ulaştı, yalnızca bir kez dondurdu. | [giriş](runs/p37.json) · [çıktı](runs/p37.out.json) · [taban](runs/b_w15_22d22dff26.out.json) · [tip1](runs/tooltip_03082ada1cfb07fd.txt) |
| 38 | Zincirden dalga, dalgadan kan, yırtılmadan zehir? | 1: `electric5{chain:[water5{wave:[blood5{rupture:[poison5]}]}]}` | 15→16 (T→16); son canlı 8 | evet | `prop.ChainTransfer.hit`=105; `prop.AreaImpact.run`=18; `push`=159; `status.bleed`=78; `status.poison`=8 | Ö 0→6 (+6); K 35→29 (-6); D* 9.95→34.39 (+245.6%) | 3680 / 4 (900 / 4) | pahalı | Zehir 8 kez ulaştı; rupture sayacı yok, son halkanın atfı tarife dayanıyor. | Dört katlı mekanik kule çalışıyor; sığ tarifler kadar ekonomik değil. | [giriş](runs/p38.json) · [çıktı](runs/p38.out.json) · [taban](runs/b_w15_5b7ff4a61c.out.json) · [tip1](runs/tooltip_627e12a35c0f2ae0.txt) |
| 39 | Aynı mermiye üç elektrik kardeş taksam? | 1: `fire5{fire_hit:[electric3,electric3,electric3]}` | 8→10 (T→9); son canlı 8 | evet | `prop.ChainTransfer.hit`=329; `prop.ChainTransfer.run`=216; `status.burn`=356 | Ö 16→65 (+49); K 16→0 (-16); D* 12.96→39.46 (+204.5%) | 1580 / 4 (900 / 4) | ucuz | Kardeş zayıflaması var ama birden çok sekme taşıyıcısının toplam getirisi çok yüksek. | Üç küçük elektrik büyük tek donörden daha cazip göründü: hiç kaçırmadı. | [giriş](runs/p39.json) · [çıktı](runs/p39.out.json) · [taban](runs/b_w8_22d22dff26.out.json) · [tip1](runs/tooltip_6f04ccb4d5d52fc6.txt) |
| 40 | G1 elektrik donma eşiğinde iş görür mü? | 1: `ice3{freeze:[electric1]}` | 8→9 (T→9); son canlı 22 | evet | `freeze`=11; `dmg.electric`=58.32; `prop.ChainTransfer.hit`=0 | Ö 2→4 (+2); K 21→20 (-1); D* 3.88→4.28 (+10.3%) | 260 / 4 (200 / 4) | adil | G1 elektrik sekmesi kilitli; yalnız ek elektrik hasarı beklenmeli. | Bütçe aşısı az da olsa öldürme ve kaçak iyileştirdi; mucize beklemem. | [giriş](runs/p40.json) · [çıktı](runs/p40.out.json) · [taban](runs/b_w8_480018ae0f.out.json) · [tip1](runs/tooltip_1d40c0d9160fb306.txt) |
| 41 | Önde su, arkada yıldırım birlikte çalışsa? | 1: `water5`<br>2: `electric5` | 13→14 (T→14); son canlı 32 | evet | `status.wet`=131; `push`=131; `prop.ChainTransfer.hit`=171 | Ö 2→7 (+5); K 31→27 (-4); D* 31.96→28.65 (-10.4%) | 1800 / 9 (1800 / 9) | adil | Birlikte etki var; eşit maliyette iki elektriğe göre DPS düştü ama kaçak azaldı. | Daha düşük DPS ile daha iyi savunma: destek kulesi seçmek anlam kazandı. | [giriş](runs/p41.json) · [çıktı](runs/p41.out.json) · [taban](runs/b_w13_bf53e18d9e.out.json) · [tip1](runs/tooltip_629d474b1fda7cd2.txt) / [tip2](runs/tooltip_5b7ff4a61c0f4515.txt) |
| 42 | Buz paketi tutsun meteor bitirsin? | 1: `ice5`<br>2: `meteor5` | 15→15 (T→16); son canlı 1 | kısmen | `freeze`=13; `kill_frozen`=0; `shard`=0; `prop.MultiImpact.run`=23 | Ö 3→2 (-1); K 32→32 (+0); D* 33.10→21.30 (-35.6%) | 2120 / 9 (2440 / 9) | pahalı | Donma var, donmuş ölüm yok; meteorla öldürme zamanları örtüşmedi. | Biri tutsun diğeri kırsın fikri bu yerleşimde çalışmadı. | [giriş](runs/p42.json) · [çıktı](runs/p42.out.json) · [taban](runs/b_w15_6daadc9cc6.out.json) · [tip1](runs/tooltip_e81b470d6f8d7a56.txt) / [tip2](runs/tooltip_852cca836910e579.txt) |
| 43 | Işık ve taş böcek ordusunu desteklese? | 1: `light5`<br>2: `stone5`<br>3: `hive5` | 15→15 (T→15); son canlı 0 | evet | `status.lit`=119; `status.shred`=87; `status.stun`=87; `prop.Pierce.run`=52 | Ö 3→10 (+7); K 31→25 (-6); D* 37.25→40.79 (+9.5%) | 3020 / 15 (2700 / 15) | adil | Körlük/sürünün savunma katkısı ayrı ölçülmüyor. | İşaret, zırh kırma ve böcekler birlikte daha çok düşman bitirdi. | [giriş](runs/p43.json) · [çıktı](runs/p43.out.json) · [taban](runs/b_w15_f8a07c7536.out.json) · [tip1](runs/tooltip_fd87191f882b18b2.txt) / [tip2](runs/tooltip_45000d55574bf3d8.txt) / [tip3](runs/tooltip_96583f92f3df61d8.txt) |
| 44 | Kanatan su, donduran lav havuzuyla çalışsa? | 1: `water5{push:[blood5]}`<br>2: `volcano5{lava_pool:[ice5]}` | 20→20 (T→20); son canlı 1 | evet | `freeze`=138; `freeze_nova`=677; `kill_frozen`=5; `shard`=15; `push`=174; `status.bleed`=173 | Ö 0→7 (+7); K 34→27 (-7); D* 33.56→117.31 (+249.6%) | 3960 / 9 (2120 / 9) | adil | 677 nova uygulaması 677 ayrı düşman değil; 27 kaçak hâlâ büyük. | Lav buzu, kanatan suyu besledi: en ilginç kontrol birikimim. | [giriş](runs/p44.json) · [çıktı](runs/p44.out.json) · [taban](runs/b_w20_ea59443571.out.json) · [tip1](runs/tooltip_ce118ceef4306517.txt) / [tip2](runs/tooltip_5717df4990132c86.txt) |
| 45 | Buz-yıldırım-su, zehirli meteor ve ışık birleşse? | 1: `ice5{ice_shards:[electric5{chain:[water5]}]}`<br>2: `meteor5{meteor_area:[poison5]}`<br>3: `light5` | 20→20 (T→20); son canlı 1 | kısmen | `freeze`=14; `kill_frozen`=0; `shard`=0; `prop.ChainTransfer.hit`=0; `status.poison`=74 | Ö 0→1 (+1); K 34→33 (-1); D* 35.47→56.25 (+58.6%) | 5786 / 15 (3020 / 15) | pahalı | Buzun parçaya bağlı elektrik/su kolu yine kilitli: donmuş ölüm yok. | Üç kuleye çok para gömdüm, yalnız bir düşman öldü. | [giriş](runs/p45.json) · [çıktı](runs/p45.out.json) · [taban](runs/b_w20_2f963bc39d.out.json) · [tip1](runs/tooltip_131f78bdbf5dda6c.txt) / [tip2](runs/tooltip_9101171d4cbe3a3e.txt) / [tip3](runs/tooltip_fd87191f882b18b2.txt) |
| 46 | Islatan elektrikli böcekler, zehirli golem ve mana? | 1: `hive5{beetle_bite:[electric5{chain:[water5]}]}`<br>2: `golem5{ground_slam:[poison5]}`<br>3: `mana5` | 25→25 (T→26); son canlı 1 | kısmen | `prop.ChainTransfer.hit`=363; `push`=437; `status.poison`=80; `status.mana_mark`=53 | Ö 0→3 (+3); K 35→31 (-4); D* 37.55→114.53 (+205.0%) | 6106 / 15 (3340 / 15) | pahalı | Çağrı-elektrik-su açık; golem zehri açık; mana geliri ve kristal kazancı yok. | 437 itme bile geç sürüyü silmedi; ekonomi ayağını hesaplayamıyorum. | [giriş](runs/p46.json) · [çıktı](runs/p46.out.json) · [taban](runs/b_w25_415f2a82c3.out.json) · [tip1](runs/tooltip_eb9f1d0273cee789.txt) / [tip2](runs/tooltip_092d269a6177a000.txt) / [tip3](runs/tooltip_88c03fb21fa54528.txt) |
| 47 | Üç zehirli meteorla boss dalgasını silebilir miyim? | 1: `meteor5{meteor_area:[poison5]}`<br>2: `meteor5{meteor_area:[poison5]}`<br>3: `meteor5{meteor_area:[poison5]}` | 15→16 (T→16); son canlı 8 | evet | `prop.AreaImpact.run`=72; `status.poison`=290; `prop.MultiImpact.run`=51 | Ö 10→34 (+24); K 25→1 (-24); D* 51.28→75.40 (+47.0%) | 6420 / 15 (3660 / 15) | adil | Bir kaçak ve sekiz canlı sonu var; kesintisiz dalga zaferi iddiası değil. | Üç zehirli meteor geç oyunda temizleme hissine en yakın sade kurulum. | [giriş](runs/p47.json) · [çıktı](runs/p47.out.json) · [taban](runs/b_w15_5ac5ecc4f4.out.json) · [tip1](runs/tooltip_9101171d4cbe3a3e.txt) / [tip2](runs/tooltip_9101171d4cbe3a3e.txt) / [tip3](runs/tooltip_9101171d4cbe3a3e.txt) |
| 48 | Para sınırı olmasa bütün mekanikleri üç kulede yığsam? | 1: `meteor5{meteor_area:[poison5],meteor_fragments:[electric5{chain:[water5]}],meteor_shower:[volcano5]}`<br>2: `meteor5{meteor_area:[poison5],meteor_fragments:[electric5{chain:[water5]}],meteor_shower:[volcano5]}`<br>3: `hive5{beetle_bite:[water5{wave:[blood5]},light5,stone5]}` | 25→25 (T→26); son canlı 1 | kısmen | `prop.Pierce.run`=362; `status.shred`=1139; `status.lit`=1139; `push`=1201; `mini_summons.volcano`=5 | Ö 0→16 (+16); K 35→18 (-17); D* 49.66→425.18 (+756.2%) | 15460 / 15 (3660 / 15) | pahalı | İki süslü meteorun toplam katkısı az; asıl hasarı üçüncü kovan yaptı. | Her şeyi eklemek kazandırmadı; bütçenin büyük kısmı gösterişli tarafta kaldı. | [giriş](runs/p48.json) · [çıktı](runs/p48.out.json) · [taban](runs/b_w25_fac975622b.out.json) · [tip1](runs/tooltip_f1e93e7ee9c5dd79.txt) / [tip2](runs/tooltip_f1e93e7ee9c5dd79.txt) / [tip3](runs/tooltip_3a486bcdc9b6ac8c.txt) |
| 49 | Asıl işi kovan yapıyorsa üç süper kovan kursam? | 1: `hive5{beetle_bite:[water5{wave:[blood5]},light5,stone5]}`<br>2: `hive5{beetle_bite:[water5{wave:[blood5]},light5,stone5]}`<br>3: `hive5{beetle_bite:[water5{wave:[blood5]},light5,stone5]}` | 25→26 (T→26); son canlı 8 | evet | `prop.AreaImpact.run`=546; `prop.Pierce.run`=514; `push`=1879; `status.bleed`=957; `status.stun`=1879 | Ö 1→34 (+33); K 34→1 (-33); D* 46.10→563.84 (+1123.1%) | 14832 / 15 (3660 / 15) | adil | Bir kaçak var; G5 su dalgası daha ucuz sürümden iyi sonuç getirmedi. | Üç kontrol ordusu gerçek bir güç fantezisi, fakat pahalı. | [giriş](runs/p49.json) · [çıktı](runs/p49.out.json) · [taban](runs/b_w25_745fb9507b.out.json) · [tip1](runs/tooltip_3a486bcdc9b6ac8c.txt) / [tip2](runs/tooltip_3a486bcdc9b6ac8c.txt) / [tip3](runs/tooltip_3a486bcdc9b6ac8c.txt) |
| 50 | Süper kovanda su ve kanı G3 alıp tasarruf etsem? | 1: `hive5{beetle_bite:[water3{push:[blood3]},light5,stone5]}`<br>2: `hive5{beetle_bite:[water3{push:[blood3]},light5,stone5]}`<br>3: `hive5{beetle_bite:[water3{push:[blood3]},light5,stone5]}` | 25→25 (T→26); son canlı 1 | evet | `prop.Pierce.run`=776; `prop.SpawnFragments.run`=776; `push`=2171; `status.bleed`=2169; `status.stun`=2171 | Ö 1→34 (+33); K 34→0 (-34); D* 46.10→570.98 (+1138.6%) | 10632 / 15 (3660 / 15) | ucuz | Dalga 25 bitmedi: bir canlı var; boss öldürüldü ve sonsuza dek kaçaksız deneme diyemem. | Tasarruflu kontrol ordusu: 34 öldürme, sıfır kaçak; son düşmanı bekliyorum. | [giriş](runs/p50.json) · [çıktı](runs/p50.out.json) · [taban](runs/b_w25_745fb9507b.out.json) · [tip1](runs/tooltip_c9a3a712ab86a293.txt) / [tip2](runs/tooltip_c9a3a712ab86a293.txt) / [tip3](runs/tooltip_c9a3a712ab86a293.txt) |

## 3. Oyuncu olarak anlamadığım / şaşırdığım şeyler

- **“DPS” gerçekten can eksiltme mi?** Değilmiş; bu rapordaki en önemli ölçüm sürprizi. #31'in D*'ı %19,1 düşerken öldürme 7→14 ve kaçak 28→23 oldu. #41'de D* %10,4 düştü, kaçak 31→27 oldu. Kontrol, hedef seçimi, overkill ve farklı maruz kalınan düşmanlar bu ayrışmayı açıklayabilir; paylarını bu çıktı ayırmıyor.
- **Su donmayı hızlandırıyor diye donma yuvasına su taktım (#16).** Tooltip aslında suyun “eşikte” geleceğini söylüyor. İlk donmayı hızlandıracak ıslatma henüz yok; uygulama donduktan sonra geliyor. 6 donma / 6 itme var, fakat Ö10/K18 sonucu değişmedi.
- **Donma, parçalanma demek değil (#17/#42/#45).** Tooltip “donmuşken öldürülürse” diyor. #17'de 14 donma ve 29 nova, ama sıfır donmuş ölüm; parça ve elektrik sıfır. Bu, alt ağacın bozuk olduğunu göstermez. #31'de aynı tür kapı gerçekten açıldı.
- **12 parça gördüğüm sayaç, 12 isabet değil (#31).** 12 deneme, 10 hedefsiz; #36'da 3 denemenin tamamı hedefsiz. Oyuncu ekranında “parça çıktı ama boşa uçtu” farkı anlaşılmalı.
- **Elektrik G1 bana sekme vermedi (#40).** Tooltip bunu açıkça kilitli gösteriyor; yalnız 58,32 elektrik hasarı geldi, zincir isabeti sıfır. Grade kilidi hata değil, alışveriş kararının parçası.
- **Ateşe su koymak tamamen söndürmedi (#22).** 45 yanma, 79 ıslaklık, 31 itme var; Ö16→19, K16→13. Islaklığın yanmayı kısaltmasıyla ek su/itmenin getirisi aynı anda var olabilir; süre ve sönme sayacı olmadığı için net antagonizma miktarını ölçemedim.
- **Elektrik aşırı yüküne buz koyunca hemen donmadı (#27).** 60 soğuk uygulaması var ama donma sıfır. Tooltip hâlâ aynı hedefte soğuk eşiğini istiyor; toplam uygulama sayısı aynı hedefte birikim değildir.
- **Sınırsız aşı, sınırsız olay demek değil.** #21'de taşıyıcı dışı itme 2 sn sınırında; mini çağrılar kısa ömürlü ve beklemeli. #33'te 10 mini golem, #34'te 3 mini kovan, #35'te 2 mini volkan geldi; donör normal ana kuleye eşit değil.
- **Kardeşlerin zayıflaması toplamı mutlaka zayıf yapmıyor (#39).** Tooltip elektrik hasarını 7,2→5,4→4,0 düşürüyor, yine de her kardeş sekme getiriyor. 329 zincir isabetiyle 65 öldürme / sıfır kaçak, bu denemelerde en iyi tek kule paket temizliğiydi; farklı grade veya tek büyük elektrik donörüyle eşit bütçe A/B yapmadım.
- **Daha üst grade otomatik daha iyi savunma değil (#49/#50).** Ucuz sürüm sadece hasarı azaltmıyor: G3 su dalgayı, G3 kan rupture'ı da kaybediyor, aşılama noktası `wave` yerine `push` oluyor. #50'nin 150 sn penceresindeki kaçak avantajı “G3 her zaman G5'ten iyi” demek değil; olay şekli ve dalga ilerleyişi değişti. 180 sn kontrolünde pahalı #49 daha fazla öldürdü; ucuz #50 ise hiç kaçırmadan 25'i bitirdi.
- **Mana rünü okumak ile gelirini ölçmek farklı (#13/#46).** `mana_mark` var; elde edilen mana, crystallize taşı ve geri ödeme süresi bu sandbox raporunda yok. Bu yüzden “gelir üretmedi” demiyorum ve bunu ucuz ilan etmiyorum.

## 4. Tekrar eden eksik mekanikler / eksik görünürlük

**Bu 50 koşudan kesin “oyunda uygulanmamış” diye damgalayabileceğim bir combat mekaniği çıkmadı.** Tekrarlayan sorunların çoğu koşulu yakalayamamak veya rapor görünürlüğü:

| Tekrarlayan engel | Kombolar | Gördüğüm | Ne gerekir? |
|---|---|---|---|
| Donmuş ölüm kapısı | #16, #17, #28, #42, #45 | Donma var, donmuş ölüm yok; ölüme bağlı dal boşa bekliyor. | Ölümün donma penceresine denk gelmesi; hedef önceliği veya ikinci bitiriciyle okunabilir eşleştirme. Böyle bir ayarı eklemedim. |
| Parçaya komşu kalmıyor | #31, #36 | 12/10 ve 3/3 parça/ıskalama. | Donmuş ölümü kalabalığın içinde üretmek; arayüzde hedefsiz parçayı anlaşılır göstermek. |
| Eşik/ölüm/çağrı düşük sıklıkta | #15, #26, #27, #34, #35, #37 | Az yanma, az mini, soğuk birikmeden dağılan hedefler. | Bekleme, aynı hedef yığını ve son tetik kaynağını görmek; her aşıyı her vuruşta çalışır sanmamak. |
| Taşıyıcı dışı sınır / derinlik zayıflaması | #21, #22, #24, #37, #38 | Etki var; sınırsız döngü yok, son halka seyrek. | Tooltip'te olan 2 sn kısıtını ve zincir yolunu savaşta okunur kılmak. |
| Gerçek DPS raporlanmıyor | #01–#50 ve bütün tabanlar | D* canı aşan hasarı içeriyor. | `damage_real` ölçüm farkını ve kule katkılarını dışa aktarmak. |
| Gelir ve özel yetenek atfı eksik | #11–#13, #26, #31, #32, #38, #43, #46, #48–#50 | Brood, rupture, slam, gerçek mana/kristal ve status süresi ayrı sayılmıyor. | Çağrı spawn/öldürme, eşik tetik, bulaşma, gerçek gelir, kontrol süresi ve düşman türüne göre sonuç sayaçları. |

Öneriler mekanik ekleme talebi veya kod değişikliği değildir; oyuncu olarak neyin çalıştığını anlayabilmek için ihtiyaç listemdir.

## 5. İlginç mekanik birikimleri

1. **Zincir taşıyıcısı + paket yükü (#18/#19/#39).** #18 suyu 136 kez uyguladı/itti; #19 201 zincir isabetine ulaştı. #39'da 329 zincir isabetiyle ateşin yanma yükü de yayıldı (`status.burn=356`). Sadece ek elektrik sayısını artırmak yerine taşıdığı yükün çoğalması önemli görünüyor; karşılaştırmada bu payları tek tek ayırmadım.
2. **İtme + yürüyüş kanaması (#20).** 108 itme, 102 kanama uygulaması ve 2.119,35 kan hasarı; Ö9/K18→Ö44/K1. Ters kurulum #21 77 itme üretse de Ö21/K14→Ö20/K12 kaldı. Aşının hangi olaya oturduğu, iki rünün adından daha belirleyici.
3. **Alan vuruşu + yığınlanan zehir (#25/#47).** #25'te 203 zehir uygulaması ve 5.646,37 zehir hasarı, meteorun 4.139,36 darbe hasarını aştı. #47'de üç kule 290 zehir uyguladı. Bulaşmanın özel payı ayrı sayaç olmadığı için kesinleştirilemez; paket çapında zehir uygulaması kesin.
4. **Çağrıların sık saldırısı + status yükü (#31/#32/#46/#48–#50).** Golem buzla ölüm kapısını açtı; kovan zehirle 307 uygulamaya ulaştı. En güçlü örnek #50: ışık/zırh kırma/sersemletme/itme uygulama sayaçlarının her biri 2.171, kanama 2.169; 776 deliş ve 776 parça yayılımı çalıştırması. Bunlar benzersiz hedef veya gerçek kontrol süresi değildir, fakat yükün birden fazla taşıyıcıda dolaştığını kanıtlar.
5. **Alan + itme + donma (#44).** 174 itme, 173 kanama uygulaması ve buzlu havuzun 138 donma / 677 nova uygulamasıyla 5 donmuş öldürmeye ulaşması, iki kulenin en ilginç zinciri. 15 parça denemesi kaydedildi. Yalnızca su+volkan tabanı sıfır öldürürken 7 öldürdü; buna rağmen 27 kaçak kaldı.
6. **Ölüm tetikli üç kat zincir (#37) ve eşik tetikli üç kat zincir (#38).** #37'nin buz halkası sadece 7,58 hasar ve 1 donma verdi. #38'de son zehir halkası 8 uygulama ve 129,33 hasara ulaştı; 2.350,01 kan hasarı çok daha baskın. Zincirin sonuna pahalı rün koymak, orta halkalara yatırım kadar verimli olmayabilir.
7. **Boşa düşen yığın (#17/#45) ve pahalı dekorasyon (#48).** Donmuş ölüm yoksa bütün parça alt ağacı yok. #48'de iki meteor toplam 72,35 D* verirken kovan 352,84 D* verdi: toplamın %82,99'u. Buradan sonraki iki oyuncu fikrimi kovana çevirdim; otomatik düzeltme döngüsü çalıştırmadım.

## 6. Oyun sonu güç fantezisi: dalga 15–25+

| Kurulum | Aşama / son durum | Taban → kombo Ö / K | D* | Nominal mana / taş | Bende bıraktığı beklenti |
|---|---|---|---|---|---|
| #47 | 15→16; 8 canlı kaldı | 10/25 → 34/1 | 75.40 | 6420 / 15 | Üç zehirli meteor geç oyunda temizleme hissine en yakın sade kurulum. |
| #44 | 20→20; 1 canlı kaldı | 0/34 → 7/27 | 117.31 | 3960 / 9 | Lav buzu, kanatan suyu besledi: en ilginç kontrol birikimim. |
| #45 | 20→20; 1 canlı kaldı | 0/34 → 1/33 | 56.25 | 5786 / 15 | Üç kuleye çok para gömdüm, yalnız bir düşman öldü. |
| #46 | 25→25; 1 canlı kaldı | 0/35 → 3/31 | 114.53 | 6106 / 15 | 437 itme bile geç sürüyü silmedi; ekonomi ayağını hesaplayamıyorum. |
| #48 | 25→25; 1 canlı kaldı | 0/35 → 16/18 | 425.18 | 15460 / 15 | Her şeyi eklemek kazandırmadı; bütçenin büyük kısmı gösterişli tarafta kaldı. |
| #49 | 25→26; 8 canlı kaldı | 1/34 → 34/1 | 563.84 | 14832 / 15 | Üç kontrol ordusu gerçek bir güç fantezisi, fakat pahalı. |
| #50 | 25→25; 1 canlı kaldı | 1/34 → 34/0 | 570.98 | 10632 / 15 | Tasarruflu kontrol ordusu: 34 öldürme, sıfır kaçak; son düşmanı bekliyorum. |

**“Geç oyunda ezici hisseden kurulum kurulabilir mi?”** Evet: ana 150 sn koşuda #50, sade üç kovanın 34 kaçağını sıfıra indirdi ve 34 düşman öldürdü. Bir canlı kaldığı için boss konusunda durdum ve aynı tarifleri birer kez 180 sn'ye uzattım. **#50 bu kontrolde 35 öldürme / 0 kaçak ile dalga 25'i tamamen bitirip 26'ya geçti.** Dalga 25'in 34 normal/hızlı/iri düşmanı ve bir bossu olduğundan bu, boss dahil dalga temizliğidir; daha sonraki dalgalarda sürekli kaçaksızlık kanıtı değildir. #49 daha hızlı ilerleyip 52 öldürmeye ulaştı, ama 1 kaçak verdi. Headless ölçüm ekranın gerçekten ne kadar görkemli göründüğünü söylemiyor.

**Oyuncu olarak alacağım tarif:** #50'nin her kulesi `hive5{beetle_bite:[water3{push:[blood3]},light5,stone5]}`; üç kule 10.632 mana / 15 taş. Aynı çizgide G5 su/kanlı #49 4.200 mana daha pahalı. 150 sn'de daha ucuz sürümde daha çok itme uygulaması (2.171 vs 1.879) var; 180 sn'de pahalı sürüm daha çok öldürüyor. Sonucu yalnız donör grade'ine bağlamıyorum: dalga biçimi ve açık yetenekler de farklı.

**Daha gösterişli/tatmin edici olması için:** kovanın hangi böceğinin ışık/zırh kırma yükünü taşıdığını, itmeyle kanamanın tetiklendiği anı, donmuş ölümü ve parçaların hedefsiz kaldığını seçebilmeliyim. Ortak işaretin belirgin olması, kısa süreli bir eşik halkası ve bossun kalan canının okunması, sayaç yoğunluğunu bir oyuncu olayına çevirir. Görsel/ses üretmedim veya mevcut efektin eksik olduğunu görmüş gibi söylemiyorum; bunlar görsel test için beklentilerim.

### Kalan düşman kontrolü: 180 sn (ek koşular)

Ana 50 satırın sürelerini değiştirmedim. #49/#50 ve ortak sade üç kovan tabanını yalnızca 180 sn'ye uzattım; ölçüm 175 sn, diğer bütün ayarlar aynı. Bu ek koşular yeni kombo sayılmadı.

| Tarif | Ö / K (taban → kombo) | D* (taban → kombo) | Ö /100 mana | D* /100 mana | Önlenen K /100 mana | Ö /taş | D* /taş | Önlenen K /taş | Son durum / dosyalar |
|---|---|---|---|---|---|---|---|---|---|
| #49 (14832 mana / 15 taş) | 1/34 → 52/1 | 50.43→702.93 (+1293.9%) | 0.35 | 4.74 | 0.22 | 3.47 | 46.86 | 2.20 | dalga 26, 15 canlı; [giriş](runs/p49_180.json), [çıktı](runs/p49_180.out.json), [taban](runs/b_w25_hive3_180.out.json) |
| #50 (10632 mana / 15 taş) | 1/34 → 35/0 | 50.43→489.93 (+871.5%) | 0.33 | 4.61 | 0.32 | 2.33 | 32.66 | 2.27 | dalga 26, 8 canlı; [giriş](runs/p50_180.json), [çıktı](runs/p50_180.out.json), [taban](runs/b_w25_hive3_180.out.json) |

Bu kontrolde pahalı #49 toplam öldürmede önde; ucuz #50'nin avantajı sıfır kaçakla 25'i bitirmesi ve daha düşük yatırım. İki kurulumdan birini her ölçütte üstün ilan etmiyorum. Her ikisinde de dalga 26'da yaşayanlar var.

### O noktada karşılayabilir miyim?

İstenen ekonomi probunu **bir kez** çalıştırdım: `godot --headless --fixed-fps 60 --path repo -- --econ none --seed 3 --waves 15`. Ham kayıt: [economy_none.log](runs/economy_none.log). Sabit Fire3/Ice3/Electric3 ve dördüncü boş kuleyle son tamamlanan dalga 7 oldu; dalga 7 sonunda kale 16 HP, sonraki dalgada probe kayıpsız 15'e ulaşamadı. Bu probe'un kule/rün kurulumu ücretsiz ve mana başlangıcı 0; normal başlangıç bütçesiyle bir satın alma oynanışı değildir.

| Tamamlanan dalga | O dalgada mana kazancı | Birikimli kazanç (probe 0 başlangıç) | Kale HP |
|---|---|---|---|
| 1 | 96.8 | 96.8 | 20 |
| 2 | 99.5 | 196.3 | 20 |
| 3 | 150.3 | 346.6 | 20 |
| 4 | 170.2 | 516.8 | 20 |
| 5 | 287.9 | 804.7 | 20 |
| 6 | 220.0 | 1024.7 | 20 |
| 7 | 346.0 | 1370.7 | 16 |
| 8 | 338.9 | 1709.6 | 7 |

Ölçülen toplam **1.370,7 mana**. Normal başlangıçtaki 80 mana varsayımsal olarak eklenirse **1.450,7** eder; gerçek birikmiş cüzdan değildir, çünkü aradaki savunma harcamaları düşülmedi. #39'un nominal 1.580 manası bile bu toplamdan fazla; #47 6.420, #50 10.632, #49 14.832 mana istiyor. 15/20/25. dalga için bu probe'dan ölçülmüş gelir değeri **yok**; o aşamada kesin alınabilir/alınamaz demek doğru olmaz.

Zamanla mana +3/sn olduğundan “hangi dalgada alınabilir?” tek başına bir bütçe tanımı değil: oyuncu dalga başlatmadan bekleyebiliyorsa aynı dalgada da biriktirebilir. Örneğin 1.450,7'lik varsayımsal toplamdan, başka gelir/harcama olmadan #47'ye **27,6 dk**, #50'ye **51,0 dk**, #49'a **74,3 dk** ek pasif bekleme gerekir. Bunlar yalnız nominal fark / 3 hesabı; oynanmış beklemeler veya dükkân zamları dahil bütçeler değildir. Hızlı tempoda doğal ilerleyişte bu kurulumları 15–25'te satın alabildiğim kanıtlanmadı; mana yatırımı, aşamalı alışveriş veya uzun bekleme gerektiren hedefler gibi duruyor.

Taşlar öldürmeden gelir: normal/hızlı 1, iri 3, boss 10; başlangıç 6. Üç kule toplam 15 taş ister, başlangıca göre en az 9 taşlık ek öldürme geliri gerekir. Satış, harcama ve mana rünü kristalleri hesaba katılmadan daha kesin cüzdan çıkarılamaz. Geç kurulumlarda asıl nominal engel mana; bu, taşların bedava olduğu anlamına gelmez.

## 7. Maliyet dengesi: güç / maliyet defteri

Her satırdaki ok yine **taban → kombo**. `ΔK` = taban kaçanı − kombo kaçanı; pozitif sayı bu pencerede daha az kaçak, negatif sayı daha çok kaçak. Tabanın kendisine göre ΔK değeri sıfırdır. **Ö/100m, ΔK/100m ve D*/100m toplam kombo manasına; /taş toplam kule taşına bölünür.** Bu yüzden ΔK/100m, yalnız aşı ücretine göre marjinal getiri değildir. Gerçek DPS/100m ve gerçek DPS/taş tüm satırlarda ölçülemedi; D* onları temsil etmiyor. Farklı dalgalar arasında bu oranları ham sıralamak doğru değil.

| # | Mana taban→kombo | Ö /100 mana taban→kombo | ΔK /100 mana | D* /100 mana taban→kombo | Ö /taş taban→kombo | ΔK /taş | D* /taş taban→kombo | Yargı |
|---|---|---|---|---|---|---|---|---|
| 01 | 40→40 | 17.50→17.50 | 0→0.00 | 5.33→5.55 | 1.75→1.75 | 0→0.00 | 0.53→0.56 | adil |
| 02 | 200→200 | 6.50→5.50 | 0→0.00 | 1.78→1.48 | 3.25→2.75 | 0→0.00 | 0.89→0.74 | pahalı |
| 03 | 200→200 | 6.50→7.50 | 0→0.50 | 1.78→2.02 | 3.25→3.75 | 0→0.25 | 0.89→1.01 | ucuz |
| 04 | 200→200 | 2.00→2.00 | 0→-0.50 | 3.48→3.50 | 1.00→1.00 | 0→-0.25 | 1.74→1.75 | pahalı |
| 05 | 200→200 | 6.50→5.50 | 0→-1.00 | 1.78→1.47 | 3.25→2.75 | 0→-0.50 | 0.89→0.73 | pahalı |
| 06 | 200→200 | 2.00→2.50 | 0→0.50 | 3.48→4.57 | 1.00→1.25 | 0→0.25 | 1.74→2.28 | adil |
| 07 | 900→900 | 1.78→2.00 | 0→-0.33 | 1.69→1.70 | 4.00→4.50 | 0→-0.75 | 3.81→3.82 | adil |
| 08 | 900→900 | 1.78→2.33 | 0→-0.11 | 1.69→1.28 | 4.00→5.25 | 0→-0.25 | 3.81→2.88 | adil |
| 09 | 900→1220 | 1.78→2.46 | 0→-0.16 | 1.69→1.80 | 4.00→7.50 | 0→-0.50 | 3.81→5.50 | adil |
| 10 | 1220→1220 | 2.13→1.23 | 0→-0.66 | 1.54→1.32 | 6.50→3.75 | 0→-2.00 | 4.70→4.03 | pahalı |
| 11 | 900→1220 | 1.78→2.13 | 0→0.25 | 1.69→1.54 | 4.00→6.50 | 0→0.75 | 3.81→4.70 | adil |
| 12 | 1220→1220 | 2.13→2.62 | 0→-0.25 | 1.54→1.45 | 6.50→8.00 | 0→-0.75 | 4.70→4.41 | adil |
| 13 | 900→900 | 1.78→0.89 | 0→-1.00 | 1.69→0.76 | 4.00→2.00 | 0→-2.25 | 3.81→1.70 | pahalı |
| 14 | 200→420 | 2.00→4.52 | 0→2.14 | 3.48→2.89 | 1.00→4.75 | 0→2.25 | 1.74→3.04 | adil |
| 15 | 900→1120 | 3.44→2.77 | 0→0.00 | 2.00→1.60 | 7.75→7.75 | 0→0.00 | 4.49→4.47 | pahalı |
| 16 | 900→1120 | 1.11→0.89 | 0→0.00 | 0.89→0.72 | 2.50→2.50 | 0→0.00 | 2.00→2.01 | pahalı |
| 17 | 900→1346 | 0.44→0.30 | 0→0.00 | 1.04→0.70 | 1.00→1.00 | 0→0.00 | 2.35→2.35 | pahalı |
| 18 | 900→1120 | 1.11→2.32 | 0→0.09 | 1.60→1.86 | 2.50→6.50 | 0→0.25 | 3.61→5.20 | adil |
| 19 | 900→1820 | 1.00→1.48 | 0→0.66 | 1.11→1.02 | 2.25→6.75 | 0→3.00 | 2.50→4.62 | adil |
| 20 | 900→1820 | 1.00→2.42 | 0→0.93 | 1.11→1.27 | 2.25→11.00 | 0→4.25 | 2.50→5.79 | ucuz |
| 21 | 900→1820 | 2.33→1.10 | 0→0.11 | 1.28→0.65 | 5.25→5.00 | 0→0.50 | 2.88→2.94 | pahalı |
| 22 | 900→1120 | 1.78→1.70 | 0→0.27 | 1.44→1.18 | 4.00→4.75 | 0→0.75 | 3.24→3.32 | pahalı |
| 23 | 900→1820 | 0.11→0.44 | 0→0.27 | 0.99→1.60 | 0.25→2.00 | 0→1.25 | 2.23→7.28 | adil |
| 24 | 1220→2140 | 0.08→0.05 | 0→0.00 | 1.18→0.77 | 0.25→0.25 | 0→0.00 | 3.60→4.12 | pahalı |
| 25 | 1220→2140 | 0.00→2.01 | 0→1.26 | 2.36→3.15 | 0.00→10.75 | 0→6.75 | 7.19→16.87 | ucuz |
| 26 | 900→2140 | 0.78→0.42 | 0→0.09 | 1.92→1.11 | 1.75→2.25 | 0→0.50 | 4.33→5.93 | pahalı |
| 27 | 900→1820 | 0.00→0.11 | 0→0.05 | 1.73→1.25 | 0.00→0.50 | 0→0.25 | 3.90→5.70 | pahalı |
| 28 | 900→1820 | 0.44→0.22 | 0→0.00 | 1.04→0.83 | 1.00→1.00 | 0→0.00 | 2.35→3.77 | pahalı |
| 29 | 900→1820 | 0.00→0.05 | 0→0.05 | 1.88→1.22 | 0.00→0.25 | 0→0.25 | 4.22→5.54 | pahalı |
| 30 | 900→1820 | 0.00→1.54 | 0→0.93 | 1.96→2.59 | 0.00→7.00 | 0→4.25 | 4.42→11.77 | ucuz |
| 31 | 1220→2140 | 0.57→0.65 | 0→0.23 | 2.37→1.09 | 1.75→3.50 | 0→1.25 | 7.21→5.84 | adil |
| 32 | 1220→2140 | 1.23→1.17 | 0→0.28 | 1.44→1.49 | 3.75→6.25 | 0→1.50 | 4.39→7.99 | adil |
| 33 | 900→1200 | 1.78→1.67 | 0→0.17 | 1.44→1.25 | 4.00→5.00 | 0→0.50 | 3.24→3.74 | adil |
| 34 | 900→1200 | 1.11→0.83 | 0→0.00 | 0.89→0.68 | 2.50→2.50 | 0→0.00 | 2.00→2.03 | pahalı |
| 35 | 1220→2460 | 0.00→0.00 | 0→0.00 | 1.35→0.70 | 0.00→0.00 | 0→0.00 | 4.12→4.29 | pahalı |
| 36 | 900→1346 | 0.44→0.37 | 0→0.00 | 1.04→0.74 | 1.00→1.25 | 0→0.00 | 2.35→2.50 | pahalı |
| 37 | 900→2040 | 0.00→0.29 | 0→0.29 | 1.23→1.05 | 0.00→1.50 | 0→1.50 | 2.76→5.34 | adil |
| 38 | 900→3680 | 0.00→0.16 | 0→0.16 | 1.11→0.93 | 0.00→1.50 | 0→1.50 | 2.49→8.60 | pahalı |
| 39 | 900→1580 | 1.78→4.11 | 0→1.01 | 1.44→2.50 | 4.00→16.25 | 0→4.00 | 3.24→9.87 | ucuz |
| 40 | 200→260 | 1.00→1.54 | 0→0.38 | 1.94→1.65 | 0.50→1.00 | 0→0.25 | 0.97→1.07 | adil |
| 41 | 1800→1800 | 0.11→0.39 | 0→0.22 | 1.78→1.59 | 0.22→0.78 | 0→0.44 | 3.55→3.18 | adil |
| 42 | 2440→2120 | 0.12→0.09 | 0→0.00 | 1.36→1.00 | 0.33→0.22 | 0→0.00 | 3.68→2.37 | pahalı |
| 43 | 2700→3020 | 0.11→0.33 | 0→0.20 | 1.38→1.35 | 0.20→0.67 | 0→0.40 | 2.48→2.72 | adil |
| 44 | 2120→3960 | 0.00→0.18 | 0→0.18 | 1.58→2.96 | 0.00→0.78 | 0→0.78 | 3.73→13.03 | adil |
| 45 | 3020→5786 | 0.00→0.02 | 0→0.02 | 1.17→0.97 | 0.00→0.07 | 0→0.07 | 2.36→3.75 | pahalı |
| 46 | 3340→6106 | 0.00→0.05 | 0→0.07 | 1.12→1.88 | 0.00→0.20 | 0→0.27 | 2.50→7.64 | pahalı |
| 47 | 3660→6420 | 0.27→0.53 | 0→0.37 | 1.40→1.17 | 0.67→2.27 | 0→1.60 | 3.42→5.03 | adil |
| 48 | 3660→15460 | 0.00→0.10 | 0→0.11 | 1.36→2.75 | 0.00→1.07 | 0→1.13 | 3.31→28.35 | pahalı |
| 49 | 3660→14832 | 0.03→0.23 | 0→0.22 | 1.26→3.80 | 0.07→2.27 | 0→2.20 | 3.07→37.59 | adil |
| 50 | 3660→10632 | 0.03→0.32 | 0→0.32 | 1.26→5.37 | 0.07→2.27 | 0→2.27 | 3.07→38.07 | ucuz |

**Satın alma kararlarım:** #39 tek kule slotunda, #20 itme-kanama fikrinde, #25/#30 paket zehrinde ve #50 geç oyunda güçlü değer adayları. #14 ucuz toplam fiyatla faydalı, fakat D*/100 mana sade ateşten düşük; buna rağmen 9 daha az kaçağa değer verebilirim. #15/#16/#17/#24/#28/#34 aynı ya da hemen hemen aynı savunma sonucu için ekstra para istiyor. #26'nın ölüm meteoru çok hoş ama +1.240 mana, yalnız +2 öldürme / 2 daha az kaçak getirdi. #38'in üç katlı tarifi çalışıyor; 3.680 mana ile 6 öldürme / 29 kaçak hâlâ pahalı. #48 yerine #49/#50'ye bakarım: gövde, taşıyıcı ve destek seçimi, olabilecek her aileyi eklemekten değerli.

### Statik tarif fiyatı ile dükkânda ödenecek para

`--describe COST` ve `tower.cost_mana` normal G5 için 900, çağrı G5 (meteor/volkan/golem/kovan) için 1.220 mana kullanıyor. Gerçek dükkânda aynı rünün yakın geçmiş alımları `1.15^k`, en çok ×3 fiyatlanıyor; tamamlanan dalga alım sayacını yarıya indirip aşağı yuvarlıyor. Bu yüzden COST bir **nominal taban değer**, kesin alışveriş fişi değil.

Aşağıdakiler tek seferde sıfırdan bütün G1 girdilerini aldığım, dükkânın başlangıçta soğuk olduğu ve arada dalga bitmediği varsayımıyla **formülden hesaplanan tahmini alışveriş**. Oyunda satın alma deneyi değildir; normal alışverişi parçalara yaymak bu zammı düşürebilir. Birleştirme/aşı ücretleri dahil, kule taşları hariçtir.

| # | Nominal mana | Tek sefer alışveriş tahmini | Aşı ücretleri toplamı | Fiyat yorumu |
|---|---|---|---|---|
| #14 | 420 | 500 | 20 | adil; gerçek alışveriş zamanlamasına bağlı |
| #17 | 1346 | 2575 | 46 | pahalı; gerçek alışveriş zamanlamasına bağlı |
| #20 | 1820 | 3558 | 20 | ucuz; gerçek alışveriş zamanlamasına bağlı |
| #25 | 2140 | 4313 | 20 | ucuz; gerçek alışveriş zamanlamasına bağlı |
| #37 | 2040 | 3407 | 80 | adil; gerçek alışveriş zamanlamasına bağlı |
| #38 | 3680 | 7156 | 80 | pahalı; gerçek alışveriş zamanlamasına bağlı |
| #39 | 1580 | 2998 | 80 | ucuz; gerçek alışveriş zamanlamasına bağlı |
| #47 | 6420 | 14993 | 60 | adil; gerçek alışveriş zamanlamasına bağlı |
| #48 | 15460 | 33546 | 360 | pahalı; gerçek alışveriş zamanlamasına bağlı |
| #49 | 14832 | 33692 | 372 | adil; gerçek alışveriş zamanlamasına bağlı |
| #50 | 10632 | 23732 | 372 | ucuz; gerçek alışveriş zamanlamasına bağlı |

### `20 × 1.3^(nodes−2)` aşı eğrisi adil mi?

İlk eklemelerin ücretleri 20, 26, 33,8, 43,94 mana; düz kardeş eklemesinde 2/3/4/5 düğüm toplam aşı bedeli yaklaşık 20/46/80/124. **Bu düğüm sayısı eğrisi; yalnız derinliğin fiyatı değil.** Alt ağaçların önce kurulması ve eklenme sırası toplamı da etkiler: #48'de beş düğümlü meteorun ücreti 118, beş düğümlü kovanın 124 mana.

Denediğim boyutlarda asıl pahalı şey donörleri satın alıp birleştirmek. #37'nin 2.040 manasında yalnız 80, #38'in 3.680 manasında yalnız 80, #50'nin 10.632 manasında toplam 372 mana aşı ücretidir. #17'de çalışmayan iki halka için ek toplam 446 mana verdim ama bunun yalnız 46'sı aşı ücretiydi. Dolayısıyla bu boyutta **“derin tarifler yalnız aşı eğrisi yüzünden pahalı” diyemem**; tetik sıklığı ve derinlikteki ×0,72 zayıflama daha hissedilir.

Oyuncu kararım: ilk birkaç aşı için bu ücret kabul edilebilir; çalışan sığ bir kurulum (#39) çok iyi değer verirken, tetiklenmeyen pahalı donörü (#17) daha ucuz aşı ücreti kurtarmaz. Önce maliyet ekranında dükkân zammını, beklenen tetik koşulunu ve hangi halkaya ne kadar para verdiğimi görmek isterim. Eğer ayar yapılacaksa test adayları kardeş sekmelerin toplam taşıma getirisi ve çağrıların yüksek sıklıkta status yaymasıdır; bu kısa seans doğrudan nerf miktarı seçtirmez. Beş düğümden büyük tek ağaç denemedim; çok büyük ağaçlarda üstel ücretin adilliğini bu veriyle doğrulayamam.

## 8. Yeni paketli dalgalar hakkındaki izlenimim

Aynı türün yakın aralıklarla gelmesi, tek hedefe büyük sayı eklemekten çok **yükü komşuya taşıyan tarifleri** cazip kıldı. #39 zincir, #25/#47 alan zehri, #30 deliş zehri ve #49/#50 çağrıların deliş/parça/itme yükleri bu koşullarda iyi sonuç verdi. #39'un 329 zincir isabeti ile sıfır kaçağı ve #25'in 203 zehir uygulaması somut kanıtlar. Bunlar eski dalga düzenine karşı A/B kazancı değildir; eski sürümü çalıştırmadım.

| Kombo | Ortalama zincir menzili komşusu | Ortalama yol aralığı (karo) | Mekanizma izlenimi |
|---|---|---|---|
| #17 | 5.97 | 1.08 | Harika görünen zincirin ilk kapısı kapalı kaldı; aşı bütçesi boşa gitti. |
| #25 | 4.84 | 1.53 | Meteorun sadece çarpmayıp paketi zehirlemesi asıl sıçrama oldu. |
| #31 | 5.46 | 1.18 | Golem sonunda buzun ölüm kapısını açtı; parça yağmurunun çoğu boşa gitti. |
| #39 | 3.40 | 1.44 | Üç küçük elektrik büyük tek donörden daha cazip göründü: hiç kaçırmadı. |
| #44 | 4.83 | 2.09 | Lav buzu, kanatan suyu besledi: en ilginç kontrol birikimim. |
| #47 | 4.67 | 1.00 | Üç zehirli meteor geç oyunda temizleme hissine en yakın sade kurulum. |
| #49 | 3.64 | 3.66 | Üç kontrol ordusu gerçek bir güç fantezisi, fakat pahalı. |
| #50 | 3.89 | 0.94 | Tasarruflu kontrol ordusu: 34 öldürme, sıfır kaçak; son düşmanı bekliyorum. |

Bu yoğunluklar kurulumun öldürme/itme davranışından da etkilenir; bağımsız bir giriş yoğunluğu kontrolü değildir. Tek tür paket, aynı hızdaki komşuların bir süre birlikte kalmasını kolaylaştırıyor gibi görünüyor. Fakat hızlı paketin savunma bölgesinden çıkması, kaba/boss paketinin geç ölmesi ve paket arası boşluklar farklı ihtiyaçlar yaratıyor; hedef türüne göre sayaç olmadığı için bunu nicel ayrıştıramıyorum.

Paketler **donmuş ölüm şartını ortadan kaldırmadı** (#17/#42/#45). #31'de parçaların 10/12'si hedefsizken komşu erişiminin yalnız ortalama yoğunlukla açıklanamayacağını gördüm: ölüm anındaki yer ve zaman önemli. #24'te havuzlu itme paket karşısında bile bir öldürmede kaldı; #35'te mini volkanlı meteor hiçbirini öldüremedi. #41'in su+elektriği, iki elektriğe göre daha az D* ile dört daha az kaçak verdi: paketleri yavaşlatmak ve tekrar vurdurmak da değer taşıyor.

## Tekrar üretme ve kanıt dosyaları

- [manifest.json](runs/manifest.json): 50 fikir, tarifler, başlangıç dalgaları, taban çizgisi kimlikleri.
- [summary.json](runs/summary.json) ve [summary.csv](runs/summary.csv): tüm ham sonuç bağlantıları, mekanik sayaçları, maliyetler, farklar ve maliyete göre normalize edilmiş sayılar; gerçek DPS alanları bilerek `null`.
- [play.py](runs/play.py): oyun dosyalarına dokunmadan tooltip alıp sandbox çalıştıran deney sürücüsü. Örneğin `python3 runs/play.py 20 20`; var olan çıktıyı tekrar oynatmaz. Tek bir koşuyu doğrudan yeniden oynamak için `repo/tools/sandbox.sh runs/p20.json runs/p20.replay.out.json`.
- Her `pNN.json` için `pNN.out.json`, `pNN.log` ve tooltip dosyaları mevcut. Tabanlar `b_w...json` / `.out.json`; paylaşılmış tabanlar aynı ayar ve konum için tekrar kullanılmaktadır.
- Başlangıçtaki [pilot.json](runs/pilot.json) / [pilot.out.json](runs/pilot.out.json), #16 fikrinin 120 sn'lik denemesidir; ana 50 satırın 150 sn metriklerine katılmadı.
- [validation.json](runs/validation.json): çıktı bütünlüğü, eşit konum/kule sayısı/en yüksek grade, izin verilen ayarlar ve oyun dosyası hash denetimi.

Bu seansın oyuncu alışveriş listesi: erken/ortada #39; paket zehri için #25; 15 civarında pahalı ama sade bir hedef olarak #47; 25'te uzun vadeli güç fantezisi için #50. Derin aşıları sırf güzel hikâyesi var diye almam: ilk kapının gerçekten açıldığını sayaçta görmek isterim.

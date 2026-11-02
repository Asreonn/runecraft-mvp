# Bot v2 — orta becerili satın alma politikaları

**Tarih:** 2026-11-02. **Durum:** tamamlandı. **15/15 ana koşu, 9/9 tam eşit harcama koşusu ve 83/83 pasif devam koşusu** geçerli sonuç üretti; analizde **0 doğrulama hatası** var. Pasif matrisi kesinti sonrası 57 doğrulanmış kaydı koruyup eksik/kesilmiş 26 koşuyu yeni somut PID ve timeout makbuzlarıyla tamamladı. Grafik/import/layout kapıları aşağıda ayrı raporlandı.

## Sonuç

Bu politikalar altında **derinlik tek başına güvenilir bir üstünlük vermedi**. Doğal oyunda builder 3/3 koşuda W25'i 20 HP ile bitirdi; simple W20–22, crafter W21–23, greedy W21–24, novice W20–24 arasında kaybetti. Builder'ın daha fazla mana harcaması ve daha fazla kule kurması bu ilk tablonun açıklamasının bir parçasıdır.

Bu nedenle ikinci deneyde aynı seed, aynı dalga ve **tam aynı gerçekleşmiş mana harcaması** kullanıldı. Builder üç tohumda da simple'dan bir dalga daha uzun dayandı. Crafter simple'a göre seed 17'de bir dalga kazandı; seed 3'te iki, seed 42'de bir dalga kaybetti. Yaratıcı tariflerin yararı koşula bağlı; bu ölçümden “daha derin her zaman daha iyi” sonucu çıkmıyor.

Hiçbir oyun sayısı veya kuralı değiştirilmedi. Eski kabul botu `tools/econ_bot.gd`, bütün `scripts/` ve mekanik/kule verileri `repo_base/` ile aynı. [Koruma makbuzu](runs/preservation.json). Bu rapordaki sonuçlar denge kararı değil, ölçümdür.

## Persona politikaları

| Persona | Belgelenmiş alışkanlık | Son kule hedefi | Karmaşıklık |
| --- | --- | --- | --- |
| simple | Electric/Ice, volley; bazen sevdiği kuleyi erken, genellikle en zayıf gövdeyi yükseltir | 8 | Graft/pasif/Mana yok |
| builder | Altı sınıf döngüsü; focus kale tarafında, nova/siege yakın yoğunlukta, trapper virajlarda; yükseltme/yeni rün/paket arasında seçim | 12 | Sığ graftler, gerçek paketler ve eşit-tier pasif birleştirme |
| crafter | Önce dört, sonra beş kule; üç ücretli tarife birikir; savunmayı geciktirebilir | 5 | İki derinlik-2 ve bir derinlik-3 tarif |
| greedy | İlk iki gövde Mana, üçüncü Electric; sonra savunma; derecelere de para öder | 9 | Erken ekonomi, geç savunma; pasif paketleri |
| novice | Fire/Stone dahil seçimler, rastgele sınıf, %22 gecikmiş düşünme, kullanılmayan G1 alımları | 9 | Daha yavaş ve kusurlu alım zamanı; graft yok |

Politika düşünmeleri 1–3,5 sim-saniye aralıklıdır; novice 2,2 kat yavaştır. Hazırlıkta genellikle 2–7 saniye sonra dalga çağrılır. Yerleşim puanının en iyi dört adayından tohumlu seçim yapılır; bot kusursuz rota seçmez. Politika RNG'si dünya/kule/paket RNG'sinden ayrıdır. Bunlar insan verisiyle kalibre edilmiş beceri seviyeleri değil, insan alışkanlıklarını temsil eden açık politika hipotezleridir. Tam politika, komutlar ve ölçüm alanları: [persona_bot.md](repo/tools/persona_bot.md).

Crafter'ın gerçekten ürettiği tarifler:

```text
ice5{ice_shards:[electric3{chain:[ice3{ice_hit:[water1]}]}]}
electric4{chain:[ice3{ice_hit:[water2]}]}
fire4{fire_hit:[volcano4{lava_pool:[ice3]}]}
```

Gövde ve donörler gerçek G1 satın alımları, birleştirme ücretleri ve içten dışa craft işlemleriyle oluşur. Sonraki ücretli kök yükseltmeleri graftleri korur. Eski gövdeler socket takasında envantere döner; bedelleri harcamada kalır.

## Doğal oyun: 15/15 geçerli koşu

Başlangıç her seferinde 80 mana, 6 taş, 20 HP. Gerçek classic harita, normal dalgalar ve mevcut pace; W25 veya kale düşüşü. Kayıp dalgası tamamlanmış sayılmaz.

| Persona | Seed 3: tamamlanan / kayıp W | Seed 17 | Seed 42 | W25 başarı | Son HP |
| --- | --- | --- | --- | --- | --- |
| simple | 21 / 22 | 21 / 22 | 19 / 20 | 0/3 | 0 / 0 / 0 |
| builder | 25 / — | 25 / — | 25 / — | 3/3 | 20 / 20 / 20 |
| crafter | 20 / 21 | 22 / 23 | 20 / 21 | 0/3 | 0 / 0 / 0 |
| greedy | 23 / 24 | 20 / 21 | 20 / 21 | 0/3 | 0 / 0 / 0 |
| novice | 19 / 20 | 23 / 24 | 19 / 20 | 0/3 | 0 / 0 / 0 |

| Persona | Ortalama gerçek DPS | Ortalama mana harcama | Ortalama taş | Öldürme / kaçak ortalaması |
| --- | --- | --- | --- | --- |
| simple | 63,19 | 9.665,33 | 55 | 776 / 20 |
| builder | 121,73 | 15.518,33 | 103 | 1.007 / 0 |
| crafter | 70,49 | 9.342,33 | 27 | 797,33 / 19,67 |
| greedy | 90,35 | 12.983,00 | 67 | 823 / 19,67 |
| novice | 75,16 | 10.010,00 | 59 | 783,67 / 20,33 |

DPS burada koşu başına toplam gerçek hasar/süre değerlerinin üç tohum ortalamasıdır. Yaşam süreleri farklıdır; bu tablo eşit maruziyet veya eşit bütçe güç sıralaması değildir.

Dalga başına **HP kaybı, kills, leaks, gerçek hasar/DPS, süre ve harcama** bütün tohumlar için [persona-waves.csv](runs/persona-waves.csv) içindedir. Kurulumlar, pasifler ve gelir defterleri [accepted ham JSON'larında](runs/) bulunur. [Tablolar](runs/tables.md) tekil koşuları, ekonomi dökümlerini, sınıf hasarlarını ve bütün müdahale karşılaştırmalarını içerir; [summary.json](runs/summary.json) aynı verilerin makinece okunabilen özetidir.

HP kaybedilen dalgalar (diğer dalgalarda kayıp 0):

| Persona | Seed 3 | Seed 17 | Seed 42 |
| --- | --- | --- | --- |
| simple | W22:20 | W21:17, W22:3 | W15:2, W19:8, W20:10 |
| builder | yok | yok | yok |
| crafter | W19:1, W20:10, W21:9 | W21:2, W22:11, W23:7 | W19:2, W20:8, W21:10 |
| greedy | W23:13, W24:7 | W20:3, W21:17 | W1:6, W20:2, W21:12 |
| novice | W19:7, W20:13 | W23:8, W24:12 | W18:4, W19:8, W20:8 |

Boss kaçışı 2 HP götürebilir; HP kaybını kaçak sayısına eşitlemeyin. Örneğin greedy/42 erken Mana yatırımının fırsat maliyetini W1'de altı canla ödedi. Greedy'nin gerçek rün geliri seed 3/17/42'de 13.603 / 9.818 / 9.474 manadır; buna rağmen üçü de kaybetti. Daha çok gelir tek başına yeterli savunma değildir.

### Harcama nasıl sayıldı?

Kule gövdesinin mana fiyatı yoktur; taş bedeli ayrıca tutulur. `rune`, `combine`, `graft`, `passive_pack`, `passive_combine` ayrık işlem türleridir. Ayrıca aynı işlemler `build`, `upgrade`, `recipe`, `graft`, `passive`, `waste` amaçlarına ayrılır. Bu iki döküm **birbirine eklenmez**. Mana yatırımı bir alt kümedir; toplam harcamaya ikinci kez eklenmez.

| Persona | Yeni kule rünü | Gövde yükseltme | Sığ donör + aşı | Derin tam tarif | Pasif paket + combine | Kullanılmayan G1 | Mana yatırım alt kümesi |
| --- | --- | --- | --- | --- | --- | --- | --- |
| simple | 383,33 | 9.282,00 | 0 | 0 | 0 | 0 | 0 |
| builder | 532,33 | 9.537,00 | 3.682,33 | 0 | 1.766,67 | 0 | 0 |
| crafter | 200,00 | 3.091,67 | 0 | 4.606,67 | 1.444,00 | 0 | 0 |
| greedy | 403,00 | 10.813,33 | 0 | 0 | 1.766,67 | 0 | 2.226,33 |
| novice | 333,33 | 8.994,33 | 0 | 0 | 0 | 682,33 | 0 |

Değerler üç koşunun mana ortalamasıdır. Novice için kullanılmayan G1 alımları da ayrıca `waste` bağlamında tutulur; tam döküm tablolardadır. Derin tarif satırı yeni kökü ve donörleri içerir; diğer satırlarla çifte sayılmaz.

Derin graftin yalnız craft ücretini maliyet saymak yanıltır. Crafter'ın üç tarifinde yedi craft ücreti toplam **172 mana/koşu**: nihai ağaçtaki eklenme derinliği 1 için 86, derinlik 2 için 66, derinlik 3 için 20. Satın alınan kök/donör rünler ve bunların birleştirmeleri ayrıca ödenir ve genellikle asıl maliyettir. Builder'da 12 sığ aşı × 20 = 240 mana/koşu yalnız craft ücretidir. Tam işlem ve amaç dökümleri [purchases.csv](runs/purchases.csv) ve [tablolarda](runs/tables.md).

| Persona / nihai derinlik | Rün + combine | Craft ücreti | Toplam mana / koşu ortalaması |
| --- | --- | --- | --- |
| builder / 1 | 3.442,33 | 240 | 3.682,33 |
| crafter / 0 (yeni kökler) | 2.423 | 0 | 2.423 |
| crafter / 1 | 1.274 | 86 | 1.360 |
| crafter / 2 | 697,67 | 66 | 763,67 |
| crafter / 3 | 40 | 20 | 60 |

Bu ayrım, gerçek işlem sırası özyinelemeli tarif üretimiyle birebir eşleştirilerek doğrulandı: [derinlik maliyet makbuzları](runs/graft-cost-by-depth.json). Sonraki gövde yükseltmeleri upgrade satırında kalır; burada yeniden sayılmaz.

## Karmaşıklığın değeri: tam eşit mana

W10 gerçek satın alma kayıtlarından başlanır. Alışverişsiz W11 gerçek düşmanlarla geçirilir; kaynak verilmez. Mevcut gövdeleri yükseltmek ve en fazla iki gerçek savunucu eklemek seçenekleri içinden, üç persona için ortak erişilebilir tam harcama bulunur. Ek alımlar gerçekten yapılır ve bedel doğrulanır. Sonra alışveriş W25'e veya kayba kadar dondurulur.

Bu bir “herkese yaklaşık 5.000 bütçe verdik” karşılaştırması değildir: gerçekleşen mana toplamı aşağıdaki her üç kolda eşittir. [Erişilebilir toplamlar](runs/equal-matching.json), `equal-*.plan.json` planları ve fork sonuçlarındaki `topup_receipt` ödeme kanıtıdır. Kullanılan W10 oyun kayıtlarının ana accepted serisinin W10 kayıtlarıyla birebir aynı olduğu ayrıca doğrulandı: [9/9 köken kontrolü](runs/equal-lineage.json).

| Seed | Her kolun tam mana harcaması | Simple kayıp W | Builder kayıp W | Crafter kayıp W | Taş: simple / builder / crafter |
| --- | --- | --- | --- | --- | --- |
| 3 | 3.998 | 18 | 19 | 16 | 55 / 67 / 44 |
| 17 | 4.551 | 18 | 19 | 19 | 55 / 67 / 35 |
| 42 | 4.750 | 18 | 19 | 17 | 55 / 91 / 44 |

DPS/mana için **üç kolun da tamamen bitirdiği aynı dalgalar** kullanıldı. Erken ölen kolun kısa terminal toplamını uzun yaşayan kola karşı güç ölçüsü olarak kullanmadık. Aşağıdaki değerler `1000 × gerçek DPS / harcanan mana`:

| Seed | Ortak tamamlanan dalgalar | Simple | Builder | Crafter | HP kaybı: simple / builder / crafter |
| --- | --- | --- | --- | --- | --- |
| 3 | W12–15 | 15,65 | 16,20 | 11,61 | 0 / 0 / 17 |
| 17 | W12–17 | 14,53 | 17,59 | 15,57 | 10 / 0 / 5 |
| 42 | W12–16 | 9,76 | 11,85 | 11,73 | 0 / 0 / 7 |

**Hangi dalgadan itibaren?** Ölçüm W12'de başlıyor. Seed 17'de crafter W12'den W16'ya kadar simple'dan daha yüksek DPS verdi; W17'de daha düşük DPS'ye rağmen toplam HP kaybı 5'e karşı 10 oldu ve bir dalga daha yaşadı. Seed 42'de W12'den itibaren DPS daha yüksekken W16'da yedi kaçak verdi ve daha erken düştü. Seed 3'te W12'den itibaren DPS daha düşüktü; W14'te ilk iki kaçak, W15'te on beş kaçak oluştu. “Derinlik Wn'den sonra kesin değerli” diye ortak bir eşik bulunmadı.

Builder ortak pencerelerde simple'a göre yaklaşık **%3,5 / %21,0 / %21,4** daha yüksek DPS/mana verdi ve üç tohumda da bir dalga daha yaşadı. Bu sonuç **sınıf + konum + rün + sığ aşı + pasif + kule yayılımı paketinin** karşılaştırmasıdır. Saf aşı etkisini veya tek bir sınıfın nedenini ayırmaz. Taş harcaması eşitlenmedi; taşla daha fazla kuleye yayılmak da stratejinin parçasıdır.

## Sınıflar ve tarif derinliği

Builder her koşuda altı sınıftan **ikişer kule** kurdu; 12 kökün hepsi son durumda derinlik 1. Crafter her koşuda son durumda bir derinlik-3, iki derinlik-2, iki graftsiz kök kullandı. Simple ve novice graftsizdir; greedy de graftsiz Mana gövdelerine dayanır. Böylece eski botun kullanmadığı focus, nova, trapper ve siege gerçek alım/zar/menzil/saldırı yollarıyla sınandı.

**“Hiç işe yaramayan sınıf” kararı çıkmadı.** En belirgin konum/fırsat uyarısı builder/3 focus kuleleridir: bütün koşuda yalnız **0,2 gerçek hasar**; aynı sınıf builder/17'de **99.683** gerçek hasar verdi. Sınıfın kendi gücüyle yolun o bölümüne canlı düşman kalmasını karıştırmamak gerekir. Trapper da builder/42'de 2.357, builder/3'te 32.456 gerçek hasar verdi. Nova ve siege bu seride yüksek gerçek hasara ulaşabildi; eski iki sınıflı botun kapsam boşluğu kapandı. Sınıf başına tam sayılar ve tariflerle birlikte okunan hasarlar [tablolarda](runs/tables.md).

Önemli bot sınırı: crafter yeni tarif gövdesini baştan satın alır, eski ücretli rünü envanterde bırakır; kökleri yeniden kullanmaya çalışan iyi bir oyuncunun maliyeti daha düşük olabilir. Paket aramak envanteri de doldurur. Crafter/42 son durumda 4.370 mana ve dört boş envanter yuvasıyla kaybetti; bazı yüksek derece birleştirmeleri için yeterli çalışma alanı yoktu. Bu, derin graftin tüm olası oyun tarzlarındaki optimum değerini değil, bu açık politikanın fırsat maliyetini ölçer. Eşit bütçe deneyi bu geç envanter tıkanmasından önceki W11 kurulumlarını ayrıca sınar.

## Pasifler: satın alma, takma ve gerçek etki

Paketler seçilmedi veya yeniden zar atılmadı; gerçek seed/paket seri numarası kullanıldı. Builder ve greedy her koşuda 40 paket aldı. Crafter'da alınabilen paket adedi envanter ve koşu süresine bağlıdır. Eşit-tier paket eşyaları gerçek combine ücretleriyle yükseltildi. Satın alınan, envanterde kalan, takılan ve derlenmiş programa uygun olan adetler tier bazında [tablolarda](runs/tables.md) ayrı tutulur.

Echo paketleri satın alındığı halde bu politikalar altında hiçbir kuleye takılmadı: erken uygun olmayan kökler ve dolan sınırlı rarity yuvaları nedeniyle. Bu botta **gerçekleşmiş katkısı sıfırdır**; Echo mekaniğinin değersiz olduğu ölçülmüş değildir. Benzer biçimde crafter'ın chain_master ve soul_tether stoklarını satın alması, bunları kullandığını veya fayda aldığını göstermez. Rastgele paketin fırsat maliyetini değerlendirirken bu kullanılmayan stok maliyetleri korunmalıdır.

Dokuz paket alan koşuda toplam **341 paket ve 193 ücretli pasif birleştirme**, **14.932 mana** harcandı. Echo'ya doğrudan giden 11 paket ve beş birleştirme **460 mana** tuttu; takma sayısı sıfırdı. Bu, bu politikanın gerçekleşmiş edinim/slot israfıdır; Echo'nun uygun yuvada sınanması yerine geçmez.

W15 ve W20 kayıtlarından `none`, `all` ve her takılı pasif kimliğinin çıkarıldığı beş dalgalık veya kayba kadar devam kolları kullanıldı. Eşyalar gerçek remove API'siyle envantere döner, para iade edilmez. Ortak satın alınmış kayıt ve harcama korunur. **Uygunluk kontrolü nedensel etki yerine geçmez.**

**83/83 koşu tamamlandı:** 18 satın alınmış checkpoint için 18 koruma kolu, 18 tümünü çıkarma kolu ve 47 tek-kimlik çıkarma kolu. Bunlar 83 bağımsız seed değildir. 65 eşlenik müdahalenin 55'inde iki kolun da bitirdiği en az bir dalga var; diğer 10'unda yalnız erken kayıp dalgasının kısmi gözlemi var. Eksik koşu veya script/işlem hatası yok. [Tam manifest](runs/passive-manifest.json).

Aşağıda **Δ = çıkarılan − korunan**; aynı çiftin ortak tamamlanmış dalgaları kullanıldı. Pozitif ΔHP kaybı, pasifi korumanın yararına; negatif ΔDPS, korumanın DPS yararına işaret eder. Farklı kimlikler farklı checkpoint/tier/konumlarda bulunduğundan satırlar bir evrensel güç sıralaması değildir.

| Pasif | Ortak tam dalgalı çift / tüm çift | Ort. ΔHP kaybı | Ort. Δgerçek DPS | Ölçümün anlamı |
| --- | --- | --- | --- | --- |
| blood_oath | 12 / 14 | +3,33 | −3,89 | Bu yerleşimlerde belirgin korunma katkısı |
| momentum | 5 / 6 | +1,80 | −1,12 | Ortalama savunma katkısı; tekil olumsuz örnek de var |
| soul_tether | 4 / 4 | +1,25 | −0,29 | Summon kurulumlarında ölçülen yarar |
| chain_master | 2 / 2 | +1,50 | +1,62 | Koruma daha iyi, çıkarma DPS'si daha yüksek; DPS tek başına yeterli değil |
| lingering | 4 / 5 | +0,50 | −1,78 | Koşula bağlı; bazı kollarda çıkarmak daha iyi |
| swift_decay | 5 / 6 | −0,40 | +4,68 | Bu örneklerin ortalamasında çıkarmak daha iyi; evrensel etkisizlik kanıtı değil |
| expanse | 2 / 3 | −0,50 | +0,26 | Bu örneklerde korunma kazancı gösterilmedi |
| breaking_point | 2 / 2 | 0 | +0,009 | HP/öldürme kazanımı gösterilmedi; DPS farkı çok küçük |
| harvest | 5 / 5 | 0 | 0 | Savaş aynı; gerçek ek mana aşağıda |
| echo | 0 / 0 | ölçülmedi | ölçülmedi | Hiç takılmadı; mekaniğin etkisi sınanmış sayılmaz |
| Tüm pasifler | 14 / 18 | +3,43 | −3,19 | Toplu katkı var, bütün tohumlarda aynı yönde değil |

Somut uç sonuçlar:

- **Builder/3, W20→25:** korunan kol W25'i **8 HP** ile bitirdi; tümü çıkarılan kol **W25'te düştü**. Chain Master çıkarılınca 5 HP, Soul Tether çıkarılınca 6 HP kaldı. Swift Decay veya Expanse çıkarılınca 9 HP kaldı: her uygun pasif bu tarif/konumda yararlı değildi.
- **Builder/17, W20→25:** korunan kol 10 HP; tümü veya Lingering çıkarılınca 13 HP; Blood Oath çıkarılınca 5 HP. Toplu bir “bütün pasifler her zaman iyidir” sonucu yok.
- **Harvest:** builder/17'nin takılı Harvest seti W16–20'de **71,5**, W21–25'te **92 mana** kazandırdı. Harvest çıkarılınca bu gelir sıfırlandı ve savaş dalga kayıtları birebir aynı kaldı. Greedy'nin diğer gözlenen devamlarında 6 / 74 / 12 mana ölçüldü. Dondurulmuş deney ek geliri harcamadığı için bu, ekonomi katkısıdır; gelecekteki alımın savaş katkısı ölçülmedi.

**Hangi pasifler karşılığını vermedi?** Bu politikada hiç takılmayan Echo'nun gerçekleşmiş savaş katkısı sıfır; Expanse, Swift Decay ve Breaking Point için yukarıdaki dar pencerelerde olumlu savunma getirisi gösterilmedi. Bunlar rastgele paketlerin fiyatını ve slot fırsatını sorgulatan adaylardır; katalogdan kaldırma veya sayı değiştirme kararı değildir. Rastgele paket elde etme bedeli, combine ve kullanılmayan envanter dahil toplamda tutuldu. Tüm kimliklerin doğrudan edinim bedeli [pasif maliyetlerinde](runs/passive-acquisition-costs.json); tek bir uygun paketin faydası, o paketi ararken alınan diğer paketlerin maliyetini otomatik olarak karşılamaz.

## Yöntem, kabul ve sınırlar

- 50 ms sabit simülasyon adımı, `speed=1`; hızlandırılan yalnız duvar süresidir. Kaynak, ücretsiz ekipman, kale bağışıklığı, düşman/hasar/gelir override'ı yoktur.
- Bir politika kararının çoklu G1 alımı/birleştirmesi tek simülasyon adımında tamamlanır. Düşünme gecikmesi vardır; insanın tek tek fare/menü işlemlerine harcadığı süre modellenmez. “İnsansı” sıfatı bu sınırla okunmalıdır.
- Gerçek hasar HP'den kaldırılan miktardır; overkill hariçtir. Mermi, status, summon ve ölüm etkilerinin kule sahipliği `record_damage` kayıtlarından toplanır. Sınıfın ham `tower.<id>` sayacı overkill içerdiğinden kullanılmaz.
- Her dalga tamamlanınca **sonraki alışverişten önce** snapshot alınır. Doğal oyunun DPS paydasında hazırlık süresi de vardır; fork kolları aynı save'den hemen çağırır. Doğal seriyle fork toplam DPS'leri doğrudan kıyaslanmaz.
- Normal save formatı dalga ortası düşmanı, mermiyi, alanı ve summon'u taşımaz; fork'lar save'den yeniden başlar. Sadece eşlenmiş fork kolları arasında sonuç çıkarılır. Kule, rarity, roll, hücre, graft, tier ve Blood Oath birikimi save'de korunur.
- Tohumlar 3/17/42; her ana koşu ayrı süreçte `timeout 180`, fork `timeout 240`; dış `bg.sh` denetleyicileri de sınırlıdır. Somut timeout PID'si, komut, başlangıç ve dönüş kodu her `*.process.json` makbuzundadır. Desenle süreç beklenmedi.
- Ana rapor yalnız tek bot hash'li `accepted-*` kohortudur. `diagnostics/` geliştirme koşularını ve düzeltilmeden önceki hata kayıtlarını korur; ana istatistiklere katılmaz. Budget/fund/equal ayrı kontrollü deneydir.
- Seed 3 novice tekrarı aynı bot hash'iyle **bütün sonuç JSON'u birebir aynı** verdi: [tekrar kontrolü](runs/determinism.json). Bu, denenmiş tekrarın kanıtıdır; tüm olası makineler için bit düzeyinde determinizm garantisi değildir.
- Ana seride 334 dalga kaydı var. Ana seri, eşit harcama ve pasif matrisinin tüm gerçek hasar/kule atıflarında en büyük mutlak korunum farkı **1,19×10⁻⁷ HP'den küçük** (doğrulama sınırı 10⁻⁵); harcama ve checkpoint kökeni kontrollerinde hata yok. Fork dosyaları doğrudan çalışma anı betik hash'ini kaydetmez; checkpoint hash'i doğrulanır. Ana 15 koşunun bot/runtime hash'leri aynıdır ve mevcut korunmuş kaynakla karşılaştırılmıştır.
- Üç tohum dar örneklemdir; W25 tavanı builder için sonraki dalgalara üstünlük kanıtı değildir. Classic dışındaki büyük dünya/fog/keşif ve oyuncu arayüzü etkileşimi ölçülmedi.

| Kabul kontrolü | Sonuç | Kanıt / sınırlama |
| --- | --- | --- |
| `bash tests/run.sh` | **2.944/2.944 geçti** | `repo/tests/artifacts/results.log` |
| `bash tests/python/run.sh` | **geçti** | 202/202 mekanik; 10 mechanics-v3 + 13 field test; monotonicity; 2.185/2.185 compiler ve 29/29 field parity |
| `bash tests/rendered.sh` | **host kapısı** | İlk gamescope koşusunda Vulkan fiziksel aygıt bulunamadı; 0/10 görsel suite tamamlandı |
| `bash tools/sandbox.sh …` | **geçti** | Gerçek sonuç JSON'u ve `SANDBOX_RESULT_OK`; yalnız exit code ile sayılmadı |
| `bash tools/import_check.sh` | **host kapısı** | Editör TCP/socket açılışı `_sock == -1`, `ERR_CANT_CREATE`; sandboxta import başarısı sayılmaz |
| `python3 tools/verify_layout.py` | **kaynak teslim kapısı** | `production/specs/asset_manifest.json` hem repo hem repo_base içinde eksik; tahmini manifest oluşturulmadı |

Bu yüzden bot araştırması tamamlanabilir; bütün proje/GPU kabulü geçti diye raporlanamaz. Headless dummy renderer'ın kapanış RID uyarıları ham loglarda korunur; script/işlem hataları geçerli ölçüm sayılmaz.

## Sonraki testler ve sayı değişikliği adayları

1. **Önce politika kontrolü:** crafter eski kökleri/donörleri yeniden kullansın; paket arama mevcut boş ve uygun yuvayla sınırlansın; envanter birleştirmesi dolmadan çalışsın. Kanıt: crafter/42'nin kullanılmayan 4.370 manası ve büyük pasif stoku. Bu bot davranışı testidir, fiyat kararı değildir.
2. **Graft için tek değişkenli deney:** aynı sınıf, hücre, gövde, rarity ve bütçede G5 gövde yükseltmesi / sığ donör / derin donör kolları; W12 öncesi ve W20 sonrası ek bütçe basamakları. Kanıt: eşit harcamada crafter'ın üç tohumdan yalnız birinde daha uzun yaşaması. Graft ücret eğrisi veya derinlik düşüşü ancak bu ayrım sonrası sayı deneyi adayıdır; burada yeni değer önerilmedi veya uygulanmadı.
3. **Sınıf/konum kontrolü:** focus ve trapper'ın aynı uygun konumda gerçek satın alınmış alternatifleri; ayrıca boss/paket bazında fırsat süresi. Kanıt: focus 0,2–99.683 hasar aralığı. Bu aralık doğrudan sınıf buff/nerf kararını desteklemez.
4. **Pasif fırsat maliyeti:** aynı paket harcamasını gövde yükseltmesine yönlendiren eşlenik kollar; özellikle envanterde kalan Echo/Chain Master/Soul Tether ve az rarity yuvası. Paket fiyatı/tier dağılımı bir deney adayı olabilir; mevcut 40 mana değiştirilmedi.
5. **Mana kaynak kullanımı:** greedy'nin biriken gelirini gerçek savunmaya çevirebilen ayrı politika. Kanıt: 9,5–13,6 bin rün gelirine rağmen üç kayıp. Yeni ekonomi sayısı kararı çıkarılmadı.
6. **Kapsam:** daha fazla seed, aynı bütçede daha geniş persona varyasyonları, W25 üzeri devam ve büyük dünya; hostta GPU/render/import/layout kapıları. İnsan beceri sınıflandırması için gerçek oyun iziyle kalibrasyon gerekir.

## Teslim dosyaları

- [bot_v2.diff](bot_v2.diff): `repo_base → repo`; `.godot`, `tests/artifacts`, `*.uid`, `__pycache__` hariç.
- [runs/](runs/): ana kayıtlar, planlar, fork sonuçları, süreç makbuzları, CSV/JSON/Markdown özetleri; geliştirme kayıtları `diagnostics/` altında.
- [Teslim doğrulaması](runs/delivery-validation.json): 126/126 geçerli süreç kaydı, 0 beklenmeyen çalışma zamanı hatası, değişen dosya listesi ve diff hash'i. [Diff dry-run](runs/diff-dry-run.log) sekiz dosyanın uygulanabilirliğini doğruladı.
- Yeni araçlar: `repo/tools/persona_bot.gd`, `persona_fork.gd`, `run_personas.py`, `persona_experiments.py`, `analyze_personas.py`, `persona_acceptance.sh`, `persona_bot.md`. Bunların dışında yalnız istek/durum kaydı için `repo/TODO.md` güncellendi. Commit/push veya başka Git işlemi yapılmadı.

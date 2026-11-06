# RuneCraft Faz 2 — çalışma raporu

**Durum: sürüyor; nihai denge veya kabul yok.** Görev: `work/balance_p2/TASK.md`.
Rapor yalnız bu kopyada ölçülen sonuçları kullanır. Eski Faz 1.5 raporları aday seçimi
ve yöntem girdisidir; bu çalışmanın nihai sonucu değildir.

## Yöntem ve kabul

Kaynak JSON'lar son karara kadar değişmez; adaylar `iter/NN.json` ile süreç içi yüklenir.
Hızlı araştırma adımı0,05sn, tohumlar3/7/11/19/23; profil başına iki harita sınırı.
Kabul0,0166667sn, aynı beş tohum ve üç harita ufku. Üç simülasyon yuvası, kilit,
`nice -n10`, motor ve toplam iş zaman aşımı uygulanır. Sonuçlar kaynak SHA makbuzuyla
ilişkilidir. Yarım çıktı, süre/girişim sınırı ve gerçek ölüm ayrılır.

Bütçeler gerçek alış/birleştirme/aşı fiyatlarıdır. Mana ve taş ayrı cüzdanlardır;
her dalgada başlangıç+brüt gelir−brüt harcama=son bakiye doğrulanır. Aynı cüzdan tavanı
aynı gerçek harcama değildir. Keşif uçuş bedeli tek sinktir. Yapıların beklenen
değerindeki eşya edinme fiyatı, savaş faydası veya satış değeri değildir.

## Devralınan ölçümlerin denetimi

Eski tabanda13/15 koşu tamam, aday01'de yalnız5 acemi tamamlanmıştı. Yarım ortalama ve
uzman dosyaları son ölüm/zafer diye kullanılmadı. V2 taban15/15,1432,948sn,rc0,
kaynak aynı: acemi son M/W2/26,2/28,1/28,2/30,2/25; ortalama ve uzman5/5 M2W30tamHP.
Üç profilin zorluk hedefi0/5; ortalama M1taş harcama oranı%9,7. Uzmanda dört tam derin
tarif doğrulandı. Ancak yapı/tüccar keşfi bütün15koşuda0 olduğundan keşif politikası
düzeltilip V3 tabanına geçildi. Bu V2 sayıları nihai kıyas tabanı değildir.

Quick-before audit,780savaş ve26crafting üretildi; kısa profil kilit kuyruğu yüzünden
rc1,1718,508sn. Tam quick kabulü değildir. Kuyruk ve motor bütçeleri ayrıldı; tekrar
quick sonucu ve nihai kabul tablosu bekleniyor.

V3 tabanında8/15koşu tamamlandı,7koşu gerçek yapı lanetlerinden sonra eski botun
fiyat tahminleri nedeniyle araç hatasıyla kesildi. Bunlar ölüm sonucu değildir.
Native satın alma/crafting öncesi-sonrası fiyat eşliği17/34→34/34; yetersiz tam bedel
ve dolu çanta için atomik red ile kalıcı regresyon37/37. V4, greed alım ve
heavy_magic aşı çarpanını işlem başı gerçek yuvarlama ile hesaplar. Oyun kuralı değişmedi.
Tamamlanan V3 acemilerde lanet yok (seed23M2W25birücretsizrüntaşıödülüalır); lanetsiz17/17fiyat eşliği nedeniyle
tekrar başlatılmazlar. Ortalama/uzman için beşer yeni V4koşu ölçülüyor.

## Düzeltilmiş hızlı profil tabanı

V4ortalama/uzman10/10tamamlandı,rc0,2044,299sn,kaynakSHAaynı. AcemiV3koşuları
lanetsizfiyatkimliğivebaşarılıinşayerkoşuluylaayrıkökenlikorundu; nativeoyunverisiaynı.
Her V4uzmanında M1'de dört tam derin tarif var; bütün gelir/harcama eşitlikleri geçti.

|Profil|n|Son M/W dağılımı (seed3/7/11/19/23)|Zorlukhedefi|M1ort.taşharcama|
|---|---:|---|---:|---:|
|Acemi (V3)|5|2/30,2/27,1/28,2/30,2/25|0/5|ayrıntıJSON|
|Ortalama (V4)|5|2/30,2/30,2/30,2/30,2/30|0/5|%23,799|
|Uzman (V4)|5|2/30,2/30,2/30,2/30,2/30|0/5|ayrıntıJSON|

`map_limit`ölümdeğildir. Hamkaynaklarvekorunanacemi açıklaması
`tests/artifacts/balance_p2/audit/baseline-combined.json`içinde.

## Faz 2.0: politika ve crafting

V4 botu yalnız görünür arazi ve sis sınırından keşif hedefler; gizli POI koordinatını
kullanmaz. Ortalama basit, uzman kamuya açık beklenen değer ve savunma rezervi ile
karar verir. Bütün yapı değişimleri `player_session.apply` üzerinden gerçek
`interact_poi`/`choose` yollarını kullanır. Uzmanın ilk dört kulesi ölçülen elektrik
zinciri→ateş izi→donma→itiş tarifini satın alır; acil G3 kök yükseltmesi tarif planını
korur. Bu deterministik politikalar kör insan becerisi kabulü değildir.

Eşli katman testinde4kule2↔3,3kule3↔4; ortak alınabilir en yüksek host grade'i ve
konum seçimi sabittir. Erken W6–10/W11–15'te4/6aşı düğümlü düzenler aynı sayıda düz
kuleyle kıyaslanır. Gerçek hasar, etkin donma/yavaşlatma hareket eşdeğeri saniyesi ve
itiş karo mesafesi düğüm/kule bazındadır. Sersemletmenin kaynak op'u runtime'da
saklanmadığından düğüm kontrol toplamına katılmaz; rapor bunu gizlemez.

Katman/erken matris tamamlandı:120plan,115gerçek savaş,5W6sinerjiE3x2bütçeyiaşan.
Kayıt `phase20_layers_early/craft_target.json`, rc0,652,830sn,kaynakSHAaynı.
Düğüm ayrıntıları ve20eşli grade/konum doğrulaması `audit/phase20-analysis/` JSON/CSV.

|Aynı kule/host grade|Tarif|n|Önce→sonra ortalama temizleme(sn)|Ek mana|
|---|---|---:|---:|---:|
|4kule2→3katman|basit|5|270,40→269,00|316|
|4kule2→3katman|sinerji|5|378,60→335,19|1355|
|3kule3→4katman|basit|5|293,76→293,76|262|
|3kule3→4katman|sinerji|5|235,65→238,12|262|

Sinerjide üçüncü su katmanı ortalama29755,293gerçek hasar ve77,035karo itiş; dördüncü
zehir katmanı326,639hasar verir. Tetik sayısı tek başına katkı değildir: su katmanı
belirgin hasar ve hareket üretirken dördüncü katmanda bu bantta anlamlı kazanç yoktur.
Her iki katmana genel güç bonusu vermek bu ölçümle gerekçelendirilemez.


Erken bantlar (0,05sn,her ölçülen satır5tohum):

|Başlangıç|Tarif|Düzen|Tam bant|Kale HP dağılımı|Ort.temizleme(sn)|Ort.harcama mana|
|---|---|---|---:|---|---:|---:|
|W6|generic|E3_plain|5/5|[20, 17, 20, 20, 20]|177.44|1873.0|
|W6|generic|E3x2|5/5|[20, 15, 20, 20, 20]|187.06|1881.0|
|W6|generic|E4_plain|5/5|[20, 15, 20, 20, 20]|166.81|1843.0|
|W6|generic|E4x1|5/5|[20, 20, 20, 20, 20]|179.77|1869.0|
|W6|synergy|E3_plain|5/5|[20, 20, 20, 20, 20]|75.61|1873.0|
|W6|synergy|E4_plain|5/5|[20, 20, 20, 20, 20]|99.83|1843.0|
|W6|synergy|E4x1|5/5|[20, 20, 20, 20, 20]|159.42|2024.0|
|W11|generic|E3_plain|5/5|[20, 20, 20, 20, 20]|213.17|4399.0|
|W11|generic|E3x2|5/5|[20, 20, 20, 20, 20]|210.95|4797.0|
|W11|generic|E4_plain|5/5|[20, 20, 20, 20, 20]|197.79|5149.0|
|W11|generic|E4x1|5/5|[20, 20, 20, 20, 20]|197.91|4935.0|
|W11|synergy|E3_plain|5/5|[20, 20, 20, 20, 20]|112.72|4399.0|
|W11|synergy|E3x2|5/5|[20, 20, 20, 20, 20]|188.26|4991.0|
|W11|synergy|E4_plain|5/5|[20, 20, 20, 20, 20]|112.17|5149.0|
|W11|synergy|E4x1|5/5|[20, 20, 20, 20, 20]|152.99|4868.0|

W6synergyE3x2beş tohumda da alınamadı; savaş sonucu sıfır veya kayıp diye doldurulmadı.
Küçük ateş-izi graftı bu bantta ana rün grade'inden vazgeçiriyor ve düz elektrik
kulelerinden yavaş kalıyor. Bu, erken crafting için fiyat/kademe fırsat maliyetidir;
yanlış veya zamanından önce pahalı tarifin güçlü olması zorunlu değildir.

Düşman karışımları tamamlandı:160/160,5tohum,doğal/hızlı/zırhlı/boss-ağırlıklı;
rc0,1775,487sn,kaynakaynı. Özgünortalama3/uzman7ilk16vaka ve3ektohum.
`audit/mix-analysis/`içinde her düğümün gerçek katkısı ve bütün tablolar var.
Boss ağırlığı tanısı ordudaki normal slotların her dördüncüsünü boss yapar;
bu, normal kampanyaya uygulanan bir sayı değişikliği değildir.

|Tarif/düzen|Karışım|Tam bant/5|KaleHP dağılımı|Ort.temizleme(sn)|
|---|---|---:|---|---:|
|generic/A|armored|5/5|[20, 20, 20, 20, 20]|373.41|
|generic/A|boss_heavy|0/5|[0, 0, 0, 0, 0]|556.29|
|generic/A|fast|5/5|[20, 20, 20, 20, 20]|155.63|
|generic/A|natural|5/5|[20, 20, 20, 20, 20]|239.54|
|generic/B|armored|5/5|[20, 20, 20, 20, 20]|365.88|
|generic/B|boss_heavy|5/5|[2, 4, 14, 2, 2]|522.54|
|generic/B|fast|5/5|[20, 20, 20, 20, 20]|160.96|
|generic/B|natural|5/5|[20, 20, 20, 20, 20]|243.33|
|generic/C|armored|5/5|[20, 20, 20, 20, 20]|422.88|
|generic/C|boss_heavy|0/5|[0, 0, 0, 0, 0]|511.18|
|generic/C|fast|5/5|[20, 20, 20, 20, 20]|181.94|
|generic/C|natural|5/5|[20, 20, 20, 20, 20]|269.00|
|generic/D|armored|4/5|[2, 20, 17, 18, 18]|460.79|
|generic/D|boss_heavy|0/5|[0, 0, 0, 0, 0]|416.07|
|generic/D|fast|5/5|[20, 20, 20, 20, 20]|196.12|
|generic/D|natural|5/5|[20, 20, 20, 20, 20]|293.76|
|synergy/A|armored|1/5|[0, 20, 0, 0, 0]|454.23|
|synergy/A|boss_heavy|3/5|[12, 20, 3, 0, 0]|660.35|
|synergy/A|fast|5/5|[20, 20, 20, 20, 20]|167.20|
|synergy/A|natural|5/5|[20, 20, 20, 20, 20]|298.34|
|synergy/B|armored|5/5|[20, 20, 20, 20, 20]|571.51|
|synergy/B|boss_heavy|5/5|[20, 20, 20, 20, 20]|780.96|
|synergy/B|fast|5/5|[20, 20, 20, 20, 20]|188.04|
|synergy/B|natural|5/5|[20, 20, 20, 20, 20]|332.80|
|synergy/C|armored|5/5|[20, 20, 20, 20, 20]|408.43|
|synergy/C|boss_heavy|5/5|[20, 20, 20, 20, 20]|647.90|
|synergy/C|fast|5/5|[20, 20, 20, 20, 20]|132.23|
|synergy/C|natural|5/5|[20, 20, 20, 20, 20]|216.96|
|synergy/D|armored|5/5|[20, 20, 20, 20, 20]|438.21|
|synergy/D|boss_heavy|5/5|[20, 20, 20, 20, 20]|667.08|
|synergy/D|fast|5/5|[20, 20, 20, 20, 20]|141.64|
|synergy/D|natural|5/5|[20, 20, 20, 20, 20]|238.12|

Aynı boss ağırlıklı tehditte basit12kule5/5kaybederken iyi4×3sinerji5/5tamHPilekazanır;
kötüderinbasitC/D5/5kaybeder. Normal karışımda hepsi tamHP olduğundan oyun kampanyası
bu bantta hâlâ fazla rahattır. Başarı ortalama değil her tohum dağılımıyla verilir.

**Bekleyen:** nihai denge adayı ve60Hz crafting doğrulaması.

## Yapılar, keşif ve ekonomi

`audit/structure-base-v3.json` / `structure-02.json`: iki harita×dört kamp,20karo
marjinal keşif,5/10/20mana-taş fırsat değeri duyarlılığı. Aday02 henüz kabul edilmedi.
Taban mağarası ilerlemeyle değişmez. Aday02'de M1K1mağara en iyi durma neti−39/−40/−40;
M1K3+36/+47/+71; M1K6+157/+194/+270mana eşdeğeri, eşya edinme fiyatı vekili dahil.
En iyi sabit derinlik1–2. Bu sonuç keşif/yapı savaş faydasını veya derin katların
iyi karar olduğunu kanıtlamaz. Havuz/derinlik ve gerçek kullanım ölçümü bekleniyor.

Sunak1,5kutsama ve dört lanet için gerçek savaş/fırsat maliyeti tablosu bekleniyor.
Seraph ve boss bilgisi kapalı kalır. Keşif değer mi, tüccara katılım pahalı mı ve
baskın yapı seçimi var mı soruları tamamlanmış V3/aday günlüklerinden cevaplanacak.

## Değişen sayılar ve kararlar

Nihai kabul edilmiş denge sayısı yok. Aday01 korunuyor; aday02'nin81sayısal değişikliği
`iter/02-numbers.md` içindeki önce→sonra öneri tablosunda. Derinlik cezası kaldırılmadı;
rün katsayıları topluca yükseltilmedi. Öldürme taşları normal/hızlı1,iri3,boss10 sabiti
korunur. Veri yükleyicilerinin varsayımları önceki davranışla eşittir.

## Ölü/koşullu değerler ve monotonluk

Golem savunması ve zehir iyileşme baskısı için gerekli saldıran/iyileştiren düşmanlar
mevcut sürümde yoktur; sayı yükseltmek bunları çalışan yatırım yapmaz. Düşmanın durması,
yürüyerek üretilen ateş izi fırsatını azaltabilir. Geçmiş beş donma/iz takası korunur;
kontrol eklenmesi her durumda hasar artışı sayılmaz. Kaynak denetimi: `combat.propagate` zinciri `nearest` ile seçer; bu seçim donmuş
hedefleri dışlamaz. Dolayısıyla geçmiş rapordaki “donmuş düşman zincire uygun değildir”
açıklaması bu kopyanın koduyla uyuşmaz. Azalan iz/alt olay fırsatı zincir sayısını
azaltabilir; bu, doğrudan hedef yasağı değildir. Mekanik değişiklik yapılmadı.

## Kontroller ve sınırlar

Hazırlık: politika16/16 (native37/37 dahil),crafting9/9,yapıEV15/15,override10/10,kontrol4/4,
monotonluk403ekleme ve>%2düşüş0; bunlar nihai kabulün yerine geçmez. Tam Godot/Python,
nihai sandbox, quick-after, crowd p95≤14ms henüz bekleniyor.

Kayıt şemasıv9 korunur; yeni isteğe bağlı yapı maliyet geçmişi alanı eski kaydı
geçersiz kılmaz. Sahip olunan eşya/para ve ödenmiş paketler korunur. GPU/gamescope/
rendered çalıştırılmayacak; görsel ve host kabulü Claude'dadır. Sanat/kamera değişmedi,
yeni Penpot ihracı talebi yoktur. DONE oluşturulmadı.

## 23:30 sonrası devralma denetimi ve ön elemeler

Aday02/03 raporlarının önceki “Keep” işaretleri nihai kabul değildir. Aday03'te
acemi0/5,ortalama0/5,uzman4/5 (toplam4/15); aday02'de1/5,4/5,0/5 (5/15).
03uzman7/19/23M2W5'te elenirken aynı tohumların ortalamasıM2W20/30/30'a ulaşıyor.
03Keep geri çekildi, iki adayın bütün ham ölçümleri korundu.02son korunan oyun
adayı olmakla birlikte uzman hedefine ulaşmadığından nihai oyun verisine yazılmadı.

UzmanM2başlangıcında para harcamıyor değildi: dört G2gövdeyi tamamlayıp tam tarif
bedeli için birikim yaparken ilk sinerjiler W5'e gecikiyordu. İlk tarife kadar
boss öngörüsüyle G3harcaması da gecikmeyi artırıyordu. Seed3'te dört derin tarif
W15'te hazır;W20'de üç volley gövdesi yüksek nadirlikli trapper'a dönüştürüldü.
Rünler korunsa da teslim davranışı değişti. Zırh bütün hasara uygulanır; bu değişim
“element hasarı zırhı aşar” gerekçesiyle savunulamaz. Sınıfı koruyan ve iki G2sonrası
bir dalgayla sınırlı ilk-tarif rezervi kullanan V5araç taslağı ayrı ölçülüyor;
bunlar yeni oyun kuralları değildir ve etkisi tamamlanmış beş tohumdan önce kabul edilmez.

Aday04ön elemesi (aynıV4acemi,5tohum,dt0,05): ilk kamp ordu1+n/tavan8;
K2daha kalabalık/dar aralıklı hızlı akın,K3zırhlı ön saf;hızlıHP0,75→1,hız2,05→2,5;
kampHP1,26→1,32.Ölüm W2/30/21/25/25→W6/6/10/25/30,ortalama20,6→15,4;
hedef0/5→3/5. İki tohum hâlâ çok geç öldüğünden04tutulmadı. Bu yalnız acemi
ön elemesidir;ortalama/uzman ölçülmedi ve tam fast-tier sayılmaz. KaynakSHAaynı,rc0.
05aynı aday üzerinde G5Buz soğuk eşiği1→2,donma2,5→2sn ablasyonu;
G3derin tarif donörü değişmez. Sonuç ve nihai karar bekleniyor.

M2W30zaman aşımı bir zafer değildir. Eski günlüklerde ordu tek düşmana kadar
azalıyor ve son aktör yüzlerce simülasyon saniyesi kalıyor. Saat ilerlediğinden
“simulation_stalled” değil; fakat hareket tıkanması/sürekli kontrol/yetersiz hasar
ayrımı için actorHP/rota/durum izi gerekiyor. Aynı aday03/ortalama3gözlemci tekrarı
`tests/artifacts/balance_p2/stall03/` ve `bg/p2-stall03.log` içinde sürüyor.

### M2W30 zaman aşımının gerçek nedeni

Gözlemci tekrar tamamlandı:rc0,kaynakaynı ve tam politika sonuçJSON'u eski koşuyla
birebir aynı. Son boss473833,36HPile doğuyor; son tek aktörlü480snörnek aralığında
382046→48100HPazalıyor (≈696gerçekDPS). Rotada163,44–163,76arasında itiş/donma/
sersemletmeyle tutuluyor;8ve10numaralı kuleler gerçek hasar üretiyor.
480snkontrol örneğinde1764itiş kaydediliyor. Hedefleme yuvarlanmış hücreyle
yapıldığından sürekli mesafeyle yalnız8kuleyi kapsıyor gibi görünmesi yanıltıcıdır.
Bütün doğuşlar bitmiş.
Bu sabit saat veya ölmemiş ölü dizi girdisi değil; hareket engelleme ile çok yüksek
HP'nin yarattığı uzun son-boss kuyruğudur.1200snkesiminde öldürülmemiştir ve başarı
sayılmaz. Kanıt:`audit/stall03-analysis.json`;tam20örnek:`bg/p2-stall03.log`.
Aday06haritaHP3,8→2,8ile bu kuyruğu azaltmayı sınar; sonucu ölçülmeden “düzeldi”denmez.

## 06 Kasım devamı: karşı etkiler, destek ve yeni ölçüm

Son korunan oyun adayı 02'dir; 03 Keep geri çekildi. 06 tam fast-tier değildir:
beş acemi tamam, ortalama-3 yarım, diğer ortalamalar ve uzmanlar yoktur. 07 acemi
ön elemesi W5/7/8/20/27 ile 3/5 hedefte kalmış ve bir tohumu ilk kampta öldürmüştür;
gelir kesintisi reddedildi. V5/03'te yalnız uzman-3 M2W30 ölümü tamdır; uzman-7
yarım, diğer tohumlar yoktur. Bu eksikler başarı/ölüm dağılımına eklenmedi.

Yeni Su/Işık/Zehir karşı etkileri ve destek düşmanı genel veri yollarıyla
uygulandı; sayılar yalnız `iter/08.json` içindedir. Eski varsayılan oyun verisi
değişmedi. Godot phase2 kontrolleri 59/59, destek 18/18, V5 gerçek satın alma
politika kontrolü 18/18; Python politika 16/16, destek 9/9, karşı etki 5/5 ve
karşı strateji araçları 4/4 geçti. İlk parse hatası ve eski işlem sırasını
metin olarak dayatan test düzeltildi; başarısız ham loglar saklandı.
Tam test takımları ayrıca çalıştırılıyor.

15 vakalık karşı strateji smoke'u yalnız tohum3 / W11 tek dalgadır.
Bütün G3 tanısal düzenler kaybettiği için bu sonuç bir “Taş/Su karşı stratejisi
başardı” kabulü değildir. Aynı hücre ve ana grade korundu, gerçek ödeme kaydedildi;
destek karışımında Zehir 146,60 gerçek HP iyileşmesini engelledi.
Bu tek tohum, tam kamp ve beş tohum karşı tablosunun yerine geçmez.
İlk koşucu bilinen Dummy renderer kapanış mesajlarını hata saydı; tam iki
bilinen tanı ailesi tests/run.sh ile aynı biçimde ayrıldı, 9 bitmiş vaka tekrar
koşulmadan 15'e tamamlandı. Ham tanılar sonuç metaverisinde kalır.

Aday08 üç profil × beş tohum, dt0,05, iki harita ufkuyla ölçülüyor.
Kaynak ve override SHA makbuzu `iter08_receipt.json`; kabul 60Hz/üç harita ayrıca
gerekir. Önerilen 189 sayısal yaprak değişimi `iter/08-numbers.md` tablosundadır;
hiçbiri henüz final sayı kararı değildir. Yeni destek için mevcut normal model
tint ile kullanılır; ayrı voxel model ve gerçek görünürlük/görsel kabul Claude'a
kalır. Reddedilen elektrik metal/overload, dodge ve boss özel yetenekleri eklenmedi.

Yapı ön hesabı `audit/structure-08.json`: M1/M2, kamp1/3/6, on mağara katı,
mana/taş duyarlılığı5/10/20, marjinal20karo keşif. Fiyat vekiliyle en iyi durma
katı0–7 arasında değişiyor; her koşulda hep en dibe in veya hiç gir baskınlığı yok.
Ancak erken M1K1/M2K1 netleri negatif ve ileri kat değeri rastgele eşyanın liste
fiyatına duyarlı. Bu savaş kazancı değildir. Gerçek keşif, sunak laneti ve tüccar
katılım faydası ayrı runtime karşılaştırması bekler.

## 00:48 — aday08 kapandı, yeni araç ve sayısal ön döngü

08:15 terminal JSON,13 gerçek kale kaybı+2 sansür; rc0,1787,594sn, kaynak aynı.
Tohum sırası3/7/11/19/23: acemi M1W6/6/8/21/29 (3/5 hedef), ortalama M1W30/6/6/30 ve M2W28 wall_time_cap (4/5), uzman M1W6/6/6/30 wave_timeout/6 (0/5). Sansürler ölüm/zafer değildir. 08 sayıları reddedildi; son korunan02 de nihai kabul değildir. Seçilmiş karşı etki/destek altyapısı korunur.

Uzman V6 kökü yeniden almak yerine mevcut ücretli köke gerçek native API ile donör aşılar. G2/G3, kutsanmış/kutsanmamış, greed/heavy_magic durumlarında native81/81: tam işlem quote=ödeme740/935/1351/1372mana, yeni elektrik kökü alınmaz; kapasite/para reddi atomiktir. Aynı08 üzerinde beş uzman kıyası sürer. İlk seed3 W6 yerine W25'te ölür; dört G5 derin ağaç iki kutsamayla kurulmuştur, dolayısıyla “derin tarif var” tek başına başarı kanıtı değildir. Aday10 aynı V6 ile ayrı sayısal ön döngüdür; tamamlanmadan Keep yok.

İki son kullanıcı etkileşimi (yanma→shred×1,5; donmuş→Işık en çok2 sekme,0,7 güç,2,5karo), henüz canlı kaynağa alınmadan artifacts kopyasında native16/16 ve Python10/10 geçti. Ortak kök bütçesi/ziyaret kümesi, donmamış alıcıda durma, normal olay bütçesi, nesil/menzil ve güçlü-kazanır shred doğrulandı. Mevcut kaynakta shred'ın toplandığı, DECISIONS10 ile çelişki bulundu; düzeltme aynı taslakta paritelidir. Bunlar nihai beştohum/60Hz denge sonucu değildir.

G4 karşı smoke:15 tektohum/tekdalga sonucu. Zırhlıda baseline73,25sn, Taş79,25sn; boss-ağırlıklı110,8→126,1sn. Destekte baseline20HP, Taş13,Su4,Zehir0,Işık20HP; Zehir279HP gerçek iyileşmeyi engeller fakat yenilgiyi önlemez. Bu kurulumda karşı rünü düz elektrik slotunun yerine koymak iyi yatırım değildir. İlk G3smoke gibi arşivlendi; başarılı karşı strateji diye sunulmaz. Sonraki karşılaştırma ana elektrik teslimatını koruyan ücretli chain aşısını da sınayacak; artan mana maliyeti ayrı raporlanır.

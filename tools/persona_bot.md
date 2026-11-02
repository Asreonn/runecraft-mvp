# Bot v2 — gerçek satın alan, tohumlu oyuncu kişilikleri

`persona_bot.gd`, kabul edilmiş `econ_bot.gd` aracından yardımcı fonksiyonları miras alır;
eski dosyayı değiştirmez. Ana sahne, mağaza, fiyatlar, sınıf/nadirlik zarları, pasif
paketleri, envanter, birleştirme ve aşı API'leri gerçektir. Kaynak verilmez, sandbox
açılmaz, düşmanlar değiştirilmez, kale düşebilir. Politika yalnız hangi yasal işlemin
ne zaman yapılacağını seçer. Simülasyon 50 ms adımla, oyun hızı 1 ile çalışır.

## Politikalar

- **simple:** yalnız Electric/Ice, volley kuleleri; hedef `min(8,3+floor(wave/3))`.
  Aşı, pasif ve Mana yok; genellikle en düşük dereceli gövdeyi, bazen sevdiği kuleyi
  yükseltir. Az tür bilmek iyi elementleri tesadüfen bilmesini engellemez.
- **builder:** hedef `min(12,4+floor(wave/2))`; volley → focus → nova → trapper →
  siege → sharpshooter döngüsü. Rolüne uygun menzil/yol kapsaması, nova/siege için
  yakın yoğunluk, trapper için viraj, focus için kale tarafı puanlanır. Yakın en iyi
  dört konumdan tohumlu seçim yapar. W4'ten pasif, W7'den sığ aşı düşünebilir.
- **crafter:** W10'a kadar dört, sonra beş kule; W3'ten itibaren üç tam tarife
  birikir. Tarifler aşağıda. Eski ücretli gövde rünleri socket takasında envantere
  geri döner; silinmez, ücretsiz sayılmaz. Biriktirmek savunmayı geciktirebilir.
- **greedy:** önce iki gerçek Mana gövdesi, sonra Electric; savunma hedefi
  `min(9,3+floor(wave/3))`. Mana derecelerine de gerçek ücret öder; ek gelirine rağmen
  kaybedebilir. W4'ten pasif paketi düşünebilir.
- **novice:** hedef `min(9,2+floor(wave/3))`; altı sınıftan ve Fire/Stone dahil altı
  türden seçer. Düşünme süresi 2,2 kat; düşünmelerin %22'sini kaçırır; kimi zaman
  kullanmayacağı G1 alır. Envanter rezervi yasal sonraki işlemlere yer bırakır.

Düşünme arası 1–3,5 sim-saniye, hazırlıkta dalga çağrısı 2–7 saniyedir (ilk çağrı
3–8). Politika RNG'si `seed*1009+20261102`; dünya, kule ve paket RNG akışları
oyunun kendi tohumlu akışlarıdır. RNG tekrar üretilebilirlik insan becerisi kanıtı
değildir; bu personelar belgelenmiş strateji hipotezleridir.

Crafter tarifleri (kökün derinliği 0):

```text
ice5{ice_shards:[electric3{chain:[ice3{ice_hit:[water1]}]}]}
electric4{chain:[ice3{ice_hit:[water2]}]}
fire4{fire_hit:[volcano4{lava_pool:[ice3]}]}
```

Her gövde/donör G1 alımları ve gerçek birleştirme ücretleriyle yapılır. İç donör önce
craft edilir, sonra üst gövdeye takılır. Toplam tarif fiyatı mevcut türe özel mağaza
sayacıyla hesaplanır; yuva ihtiyacı gerçek özyinelemeli birleştirme yığınına dayanır.
Bu tarifler botun seçimidir, oyun mekaniğine özel çift kodu eklenmez.

Paket sınırı 40'tır. Envanterdeki veya bir kuledeki aynı tür/eşit tier pasifler gerçek
`remove_passive/combine/equip_passive` yoluyla birleştirilir. Pasif yalnız
`Towers.has_effect` olumlu bir yuvaya takılır; bu uygunluk testi ölçülmüş fayda yerine
geçmez. Rarity nedeniyle hiç pasif yuvası olmayan kuleye paket zorla takılmaz.

## Çalıştırma ve kayıtlar

Bu görev paketinde oyun `repo/`, ham çıktı oyun kopyasının kardeşi `runs/` içindedir.
Araçlar kökü kendi dosyalarından bulur; klasörün staging adını kodlamaz. Bütün XDG
verileri de bu görev klasöründe kalır. Görev kökünden:

```bash
cd repo
bash tools/bg.sh start persona-accepted 1200 -- env PYTHONDONTWRITEBYTECODE=1 python3 tools/run_personas.py --tag accepted
bash tools/bg.sh wait persona-accepted 1200
```

Her koşu kendi GNU `timeout` sürecidir; `*.process.json` somut timeout PID'sini,
komutu, başlangıcı, dönüş kodunu ve duvar süresini tutar. Süreç desenleriyle bekleme
yoktur. `bg.sh` dış denetleyicisi de süreyle sınırlıdır. Ayrı terminal/agent çalıştırma
ortamlarında PID numaraları tekrar edebileceğinden makbuzu komut/başlangıç ile okuyun.

`*.json`: her dalgada HP kaybı, kills/leaks, gerçek hasar/DPS, gelir, mana/taş harcaması,
kurulum/sınıf/nadirlik/pasif/derinlik ve bütün ücretli işlem makbuzları. Kule gerçek
hasarı `game.dmg_log` HP kaldırma kayıtlarından her adımda, VFX mermi adımından sonra
toplanır; aynı zamanlı çoklu vuruşlar ayrı sayılır. `tower_damage_residual` toplam
gerçek hasarla korunum kontrolüdür. `tower.<id>` savaş sayacı overkill içerdiği için
gerçek DPS yerine kullanılmaz. W5/10/15/20/25 kayıtları normal save formatını taşır.

Harcama muhasebesinde `kind` ayrık işlem türü, `context` harcamanın amacıdır. `graft`
işlemi yalnız aşı ücretidir; donör alımları ve birleştirmeleri ayrıca ödenir. Mana
yatırımı bu işlemlerin bir alt kümesidir; genel toplamla tekrar toplanmaz. Kulelerin
mana bedeli yoktur, taşları ayrı muhasebededir. Pasiflerin mana etkisi ayrıca gelirde
görünür.

## Eşit harcama ve pasif deneyleri

`--budget 5000 --waves 15` politika alımlarına üst sınır koyar; gerçekleşen harcama
sınırdan düşük olabilir. Bu tek başına eşit harcama deneyi değildir. Üç persona için
W10 gerçek kayıtları alınır; `fund` alışverişsiz W11'i gerçek düşmanlarla geçirir.
Sonra `equal` envanter/kule/mağaza sayaçlarından erişilebilen tam sayı fiyatlarını
hesaplar: mevcut gövdeleri yükseltmek ve en fazla iki ücretli savunucu eklemek. Üç
persona için aynı seed'de ortak erişilebilir toplam bulunamazsa deney hata verir;
yuvarlamaz veya kaynak eklemez. Bütün ekler public mağaza API'leriyle alınır,
hedef harcama doğrulanır. W12–25 veya kayba kadar alışveriş dondurulur.

```bash
python3 tools/run_personas.py --tag budget --personas simple builder crafter --budget 5000 --waves 15
python3 tools/persona_experiments.py fund
python3 tools/persona_experiments.py equal
python3 tools/persona_experiments.py passive --source-tag accepted
python3 tools/persona_experiments.py passive --source-tag accepted --resume
python3 tools/analyze_personas.py --tag accepted
```

Bu uzun komutları da `bg.sh start/wait` ile çalıştırın. `equal-matching.json` ortak
erişilebilir toplamları, `*.plan.json` alım planını, fork `topup_receipt` gerçekleşen
ücretleri saklar. Taş bütçesi ve kule sayısı eşitlenmez; bunlar strateji farkıdır.
Eşit bütçeli kurulum farklı rün/sınıf/konum içerir: saf aşı nedenselliği değildir.

`--resume`, başarılı süreç makbuzu ve aynı checkpoint SHA256'sı bulunan sonuçları
korur; eksik veya kesilmiş koşulara yeni timeout/PID makbuzu oluşturur. Tam manifest
korunan ve yeni koşuların tümünü içerir; sonuç analizi her iki grubun verisini ayrıca
doğrular.

Pasif deneyleri W15 ve W20 satın alınmış kayıtlarından beş dalga devam eder. `none`
kolu her şeyi korur; `all` veya tek pasif kimliği kolunda ücretli pasif gerçek API ile
envantere çıkarılır. Alım bedeli iade edilmez; diğer kurulum ve harcama aynıdır. Her
kol save'den başlar, alışveriş yapmaz. Save; dalga ortası düşmanı, mermiyi, alanı veya
summon'u taşımaz; bu nedenle yalnız fork kolları birbiriyle kıyaslanır. Karşılaştırma
ortak tamamlanmış dalgalarda yapılır; farklı kayıp pencerelerinin toplam DPS'si aynı
maruziyet gibi gösterilmez. Sıfır fark tüm oyunda etkisizliği kanıtlamaz.

Kabul betiği `persona_acceptance.sh` altı proje kontrolünü süreli çalıştırır, her
kontrolün sonucunu kaydeder ve herhangi bir başarısızlıkta hata kodu döndürür. GPU,
editör socket'i veya eksik kaynak dosyası kapısı başarı sayılmaz.


## Bot v3 — sürümlü crafter politikası

`crafter` v2 davranışı korunur. `--persona crafter_v2` çalıştırıcısı
`persona_crafter_v2.gd` alt sınıfını seçer. Eski dört profil v2 dalga CSV'siyle
karşılaştırılır; script seçimi etiket metnine değil persona argümanına bağlıdır.

Yeni politika, envanterin bir kopyasında işlem planı çıkarır: sahip olunan eş
tarifleri ve çıplak rün derecelerini ayırır, gereken eksik dereceleri satın
alıp birleştirir. Tarif değişiminden önce eski kule kökü de plana girer.
Malzeme rezervasyonu aynı rünün iki kere tüketilmesini önler. Gerçek işlem
sırasında her alım/birleştirme/aşı bedeli planla eşleşmek zorundadır.
Hedef tarifler tamamlandığında kalan eski kökler ücretli aşı donörüne dönüşür.

Her düşünmede çıplak eş rünler ve eş tier pasifler `combine` ile toplanır;
yazılmış aşı ağaçları korunup tam tarif eşleşmesinde yeniden kullanılır.
Pasifler gerçek uygun yuvalara takılır. Paket için boş pasif yuvası, iki
adetten az takılmamış pasif ve en az sekiz boş envanter yuvası gerekir.
Bu sayılar bot tercihidir; oyun fiyatı veya mekaniği değildir. Oyun rün/pasif
satma/çöpe atma API'si sağlamadığından bot eşya silmez. Tam envanterde mevcut
donörü aşılamak, socket takası → eski kökü masaya alma → donörü çıkarıp
ekleme → üretim ile yer açabilir; genel tarif planı yine çalışma yuvası
gerektirir. Salt kullanılamaz benzersiz pasiflerle doldurulmuş keyfi bir
kaydın her koşulda kurtarılması garanti edilmez; yeni koşularda bu stok önlenir.

Tohumlu tam tekrar desteklenir. `crafter_v2` için komut listesinden `--replay`
kabul kanıtı değildir: düşünme bakımındaki birleştirme/takma işlemleri
`purchases` defterinde olsa da `commands` listesinde ayrı komut değildir.
Eski persona replay akışı değiştirilmedi.

```bash
bash tools/bg.sh start bot-v3 1800 -- env PYTHONDONTWRITEBYTECODE=1 python3 tools/run_personas.py --tag v3 --personas simple builder greedy novice crafter_v2 --jobs 3
bash tools/bg.sh wait bot-v3 1800
python3 tools/analyze_bot_v3.py
```

Kontrollü deney: `run_graft_control.py` tek ortak, gerçek satın alınmış W10
kaydından aşısız kök derecesi / sığ / derin kolları açar. Sığ ve derin
malzemeler, gövdeler, konumlar, sınıflar, rarity/stat rolları birebirdir.
Pasif yoktur; her kola aynı 1.600 mana yatırım hakkı verilir, gerçek cüzdandan
ödenir, kaynak eklenmez. W11 ve sonrasında yeni yatırım hakkı sıfırdır.
Sığ/derin gerçek harcama eşitliği ve kök kolunun bölünemeyen yükseltmelerden
kalan farkı ayrıca doğrulanır. Kayıt/kurulum/tetik/status/gerçek hasar ve
maliyet incelemesi `analyze_graft_control.py` içindedir. Sonuç ve tam
komutlar görev kökündeki Türkçe `REPORT.md` içindedir.

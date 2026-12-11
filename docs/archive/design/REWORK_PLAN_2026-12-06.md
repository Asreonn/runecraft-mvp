> ARCHIVED 2026-12-11: moved from `docs/design/REWORK_PLAN_2026-12-06.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# İnanç, yeni ağaç, eserler, yapılar ve harita — plan (Claude, 6 Aralık 2026)

> **Yerini aldı (7 Ara):** güncel ve onaya sunulan plan `docs/design/RUN_V3_MASTER_PLAN.md`. Bu belge geçmiş olarak kalır.

Durum: **plan**. Hiçbir şey uygulanmadı. Harita bölümü (§8) ücretsiz modellerle yapılan tartışmanın sonucunu
bekliyor (`docs/research/map_debate_2026-12-06/`). Sayıların hepsi taslak; uygulamadan önce denge modeli
(`tools/balance_model.py`) ve botlarla ölçülecek.

## 0. Kullanıcının istekleri (6 Ara, özet)

- Yapı Slay the Spire gibi "savaş savaş" gitsin: küçük, 2–3 kamplık haritalar (belki dallanır, kamplar aynı anda
  saldırır). Bir haritayı yenince sonrakine geçilir, toplam 5–6 harita. Haritanın biçimi ücretsiz modellerle
  tartışılacak.
- Ağaç baştan yapılır, bugünkü yapı beğenilmedi:
  - Önce bir aile açılır (ör. Ateş), sonra o ailenin özellik geliştirmeleri (tik hasarı, en çok yığın…).
  - Sonra ortak şeyler gelir: tik hasarından Zehre, Buz'un alanından Meteor'a geçilir.
  - Bütün rünler ilk açık ana rünlerin etkilerine bağlanır. Ateşin, buzun ve meteorun alanı aynı ortak yola bağlanır.
  - Hiçbir yol üst üste binmez, hiçbir çizgi kesişmez.
  - Kuleler: ilk iki kule açık, oradan kategorilere dallanır. Yandaki küçük düğümlerde kritik, saldırı hızı, saldırı
    gücü gibi çarpanlar olur.
  - Tüccarlar ve yapılar da kuleler gibi açılır ve güçlenir (ör. indirim).
  - Rünler yukarıda, diğer her şey aşağıda.
- Ödül sistemi İnanç olur:
  - Düşman öldürmek İnanç kazandırır, zor içerik daha çok kazandırır.
  - Toplam İnanç, İnanç seviyesini yükseltir.
  - Oyun birden 3–5 mekanik açmamalı; oyuncu unutur, kavrayamaz, kafası karışır.
  - Güç düğümleri ve ana mekanikler aynı puana bağlanmasın. İnanç para gibi harcansın (100, 500…), her seviye
    atlama yeni bir mekanik açabilsin.
- Eserler kapsamlı biçimde elden geçirilir:
  - Her eser gerçekten işe yarasın; %5 tüccar indirimi çöp. Örnekler: "tik hızın artar", "alanların büyür",
    "sekmelerin artar", "zehir arkasında iz bırakır".
  - Bütün yuvalar açık olsun, yuva kilidi oyundan kalksın.
  - Eserler sol panelin altında görünsün: oyunun başında güç için alınanlar ve oyun sırasında alınanlar.
- Başlangıçta Neow benzeri bir seçim: 3 yüksek seviyeli ya da özel başlangıç eserinden biri. Rastgele mi, havuzdan
  serbest mi? Konuşulacak.
- Yapılar anlaşılır değil ("ne seçtiğimi, ne çıkabileceğini anlamıyorum"); küçük bir elden geçirme.
- Zorluk Path of Exile 2 gibi: düşmandan öndeysen rahat, gerideysen çok zor. Zorlaştırdıkça ödül artar (harita taşı).
- Düşman türleri yavaş tanıtılsın ve bu hesap düzeyinde tutulsun. İlk tanıtımda yalnız 1 tane gelir, sonraki
  koşularda tanıtım tekrarlanmaz.
- Tarifin haritalar arası taşınmasını kullanıcı istemedi.

## 1. Hedef his

PoE 2 zorluğu + Slay the Spire koşusu + build'e göre kalıcı güç:
- Her koşu, kaybedilse bile, İnanç verir; oyuncu her ölümde biraz, iyi bir koşuda çok güçlenir.
- Güç oyuncunun seçtiği build'e akar: yanma, sekme, alan…
- Düşman oyuncuya göre ölçeklenmez; içerik sabit kademededir. Oyuncu zorluğu seçer, zorluk ödülü büyütür.
- Yeni mekanik tek tek gelir.

## 2. İnanç (Faith): para ve seviye

**Kazanç:** her öldürme İnanç verir.

`İnanç = düşman ağırlığı × kademe çarpanı × Mühür çarpanı`

- Düşman ağırlığı (taslak): normal 1, hızlı 1, ağır 2, elit 4, şampiyon 15.
- Kademe çarpanı (taslak): 1 + 0,25 × (kademe − 1).
- Şansa bağlı değil. Kaybedilen koşu kazandığını korur. Yeni bir rekor dalga ek İnanç verir.
- Ölçek: bugünkü bir koşu ≈ 130–190 öldürme, yani kademe 1'de ≈ 200–250 İnanç.

**İki ayrı sayı:**

| | Ne | Nasıl değişir |
|---|---|---|
| İnanç | Harcanabilir para | Kazanılır, ağaçta harcanır |
| İnanç seviyesi | Toplam kazanılan İnanca bağlı | Hiç azalmaz; her seviye **1 mekanik hakkı** verir |

**Seviye eşikleri (taslak):** toplam 100 / 250 / 450 / 700 / 1000 / 1350…; her adım +50 daha büyür.
- İlk koşu ≈ 1–2 seviye, sonra koşu başına ≈ 1.

**Fiyatlar (taslak):**

| Düğüm | Bedel |
|---|---|
| Küçük güç düğümü | 100 (yol boyunca 100 → 150 → 200) |
| Önemli düğüm | 250–300 |
| Mekanik düğümü (aile, gövde, tüccar türü, yapı türü, derece tavanı) | 500 İnanç + 1 mekanik hakkı |

**Mekanik temposu:**
- Mekanik hakları birikebilir, ama iki koşu arasında en çok 1 yeni mekanik açılır. Böylece oyuncu her koşuya tek bir
  yenilikle girer.
- Yeni mekanik açılınca koşunun başında tek bir tanıtım kartı gösterilir.

**Sıfırlama:**
- Güç düğümleri koşular arasında ücretsiz ve tam iadeyle sıfırlanır; build denemek cezasız.
- Mekanik düğümleri kalıcıdır.

**Kalkanlar:**
- Bugünkü XP/seviye ve Lütuf puanları. Uzmanlık ağacının şansa bağlı KRP'si de tamamen kalkar.

**Eski hesaplar:** bugünkü seviye İnanç seviyesine çevrilir. Harcanmış Lütuf ve Uzmanlık puanları İnanç olarak iade
edilir; açılmış mekanikler açık kalır.

## 3. İnanç Ağacı (tek ağaç)

### Düzen kuralları
- Merkez başlangıç düğümüdür. **Üst yarı rünler, alt yarı** kuleler, tüccarlar ve yapılar.
- Yatay eksende sol ve sağda **zanaat** düğümleri var: rün derece tavanı ve aşı derinliği.
- Grafik **düzlemseldir**: hiçbir kenar kesişmez, hiçbir düğüm üst üste binmez. Her düğüm yalnız kendi dilimindeki ve
  komşu dilimdeki düğümlere bağlanır. Bir doğrulama aracı (kenar kesişmesi = 0, düğüm çakışması = 0) testlere
  girer.
- Küçük düğümler hep bir sonraki önemli düğüme giden yolun basamaklarıdır; uçta tek başına küçük düğüm kalmaz.

### Üst yarı: rünler
- **İç halka:** bugün başta açık olan 4 aile, soldan sağa Ateş – Buz – Su – Elektrik.
- Her ailenin dikey kolu **o ailenin özellikleridir**. Örnekler:
  - Ateş: yanma tik hasarı, en çok yığın, iz süresi.
  - Buz: soğuk yığını, donma eşiği, kırağı alanı.
  - Su: ıslatma süresi, basınç.
  - Elektrik: sekme sayısı, sekme gücü.
- İki komşu kolun arasında **ortak eksen düğümleri** durur. Eksen düğümü iki ailenin ortak etkisini güçlendirir ve bir
  sonraki halkadaki aileye açılan kapıdır:

| Komşu kollar | Ortak eksen | Açtığı aile(ler) |
|---|---|---|
| Ateş'in solu | **Tik / sürekli hasar** (yanma, zehir, kanama tikleri) | Zehir → Kan |
| Ateş – Buz | **Alan / zemin** (ateş izi, kırağı alanı, krater, lav birikintisi) | Meteor → Volkan |
| Buz – Su | **Kontrol** (yavaşlatma, donma, ıslatma süresi) | Taş → Golem |
| Su – Elektrik | **İletkenlik** (ıslak hedefe elektrik) | Rüzgâr → Kovan |
| Elektrik'in sağı | **Sekme / zincir** | Işık → Mana |

- Bu eşleşmeler ilk öneridir. Uygulamadan önce ailelerin gerçek mekanikleriyle karşılaştırılacak: hangi aile gerçekten
  alan bırakıyor, hangisi tik vuruyor.
- Tasarımın amacı: Ateş'in, Buz'un ve Meteor'un alan düğümü **tek bir ortak yoldadır**. Bir eksene yatırım o eksendeki
  her aileye yarar, build'ler doğal olarak komşu ailelere uzanır.
- Bir ailenin eserleri, aile açılınca otomatik olarak havuza girer; ayrı "eser grubu" düğümü yoktur.

### Alt yarı: kuleler, tüccarlar, yapılar
- **Kuleler (alt orta):**
  - İki gövde başta açık: Nöbetçi + Avcı.
  - Oradan saldırı kategorilerine dallanır: tek hedef / nişancı, çoklu / yaylım, alan / kuşatma, ışın / prizma,
    destekler.
  - Her yeni gövde bir mekanik düğümüdür. Gövdenin yanındaki küçük düğümler o kategoriye çarpan verir: kritik şansı,
    kritik hasarı, saldırı hızı, saldırı gücü.
- **Tüccarlar (alt sol):** tüccar türü açılımları. Yan düğümler fark edilir büyüklükte olur: −%15 fiyat, +1 teklif,
  1 ücretsiz yenileme.
- **Olaylar (alt sağ):** yapılar kalktığı için (7 Ara) olay ve harita öğesi açılımları. Yan düğümler: olayda +1
  seçenek, zafer ekranında +1 ödül kartı, daha iyi sonuç havuzu.

### Güç hedefi
- Bir build tamamen doldurulduğunda kendi ekseninde ≈ 2× güç. Ör. yanma hasarı +%60, +2 en çok yığın, iz süresi
  +%50.
- Genel güç (kritik, saldırı hızı) daha küçük kalır.
- Hedef eğri: yeni hesap 1. haritalarda zorlanır; 3–5 koşuda kademe 1'i bitirir.

## 4. Zorluk: Kademe ve Mühür (PoE 2 uyarlaması)

- **Kademe:** her haritanın sabit bir kademesi var. Düşman canı ve tehdidi kademeyle büyür, oyuncunun gücüne bakmaz.
- **Güç göstergesi:** harita seçiminde "önerilen güç" ve "senin gücün" yan yana görünür. Öndeysen rahat geçersin,
  gerideysen ilk dalgada bile zorlanırsın.
- **Mühür:** sonraki haritanın kademesi, 0–3 değiştiricisi ve ödül çarpanı.
  - Değiştirici örnekleri: düşman canı +%30, şampiyon iki kez gelir, kalkanlı sürüler, iki giriş, kale 15 can.
  - Her değiştirici ≈ +%15–40 İnanç ve koşu içi ödül verir.
  - Seçeneklerden biri her zaman değiştiricisizdir.
- **Hesap ilerlemesi:** hesapta açılmış en yüksek kademe tutulur. Kademe N'deki bir haritayı bitirmek N+1'i açar;
  koşu başında başlangıç kademesi seçilir.
- Mühürlerin koşu yapısındaki yeri haritaya bağlı (§8).

## 5. Başlangıç eseri (Neow)

**Öneri:** 3 rastgele teklif, biri build'e uygun.
- 3 teklif başlangıç eseri havuzundan çekilir. Bu havuz koşu içi eserlerden ayrı: 15–20 build belirleyen eser, ör.
  "yanma sekmeyle yayılır", "ilk kule G2 başlar".
- Birinin ağaçta en çok yatırım yapılmış eksene uyması garanti.
- 1 ücretsiz yenileme hakkı; ağaçtaki bir düğümle +1.
- Yüksek başlangıç kademesi daha nadir teklif getirir.

**Gerekçe:**
- Serbest seçimde oyuncu hep en iyisini alır, her koşunun başı aynı olur.
- Tamamen rastgele seçim ağaçla çelişebilir.

**Alternatif:** kademe N'yi o eserle bitirdikten sonra o eser serbest seçilebilir. Ustalık ödülü olarak böyle bir
"kilitli favori" eklenebilir.

## 6. Eser reworku

### İlkeler
- Bir eser **kuralı değiştirir** ya da bir eksende **büyük** bir sayı verir. Küçük ekonomi yüzdeleri ve koşullu
  ufak bonuslar kalkar.
- Bir ailenin ince ayarı (tik süresi, hedef seçimi) **ağaca** taşınır; eser yalnız kural değiştiren etkiyi taşır.
- Aynı etkinin iki kopyası birleşir.
- Hedef havuz ≈ 40 eser:
  - Her ailenin en az 2 eseri olur.
  - ≈ 10 eser ortak eksenlerde: tik, alan, sekme, kontrol, süre.
  - ≈ 6 eser konumlandırmayla ilgili: yol kesimi, viraj, komşu kule.

### Yuvalar ve gösterim
- Yuva kilidi tamamen kalkar:
  - Bütün eser yuvaları (8) baştan açık; Lütuf'taki eser yuvası düğümleri kalkar.
  - Lanetlerin envanter yuvası kilitlemesi de kalkar (S03'ün sebebi bu kilitti). Yuva kilidi yerine başka bir lanet
    etkisi kullanılır.
- Eserler Zanaat sekmesinden (`ui/hud_armory.gd`) **sol panelin altına** taşınır. Orada iki grup olur:
  - Başlangıç: Neow seçimi.
  - Koşu: oyun sırasında bulunanlar.

### Bugünkü 68 eserin kararları

| Karar | Eserler | Neden |
|---|---|---|
| **KES** (küçük ekonomi / ölü) | C01 Yol Kesesi, C02 Tüccar Mührü (%5), C04 Çatlak Kadeh, R01 Aşı Defteri, R05 Geri Alım Mührü, R06 Kale Onarıcısı, R08 Kutsal Pazarlık, E04 Şampiyon Ödülü, S01 Cephanelik Kesesi, S02 Tılsım Kesesi, S03 Mühür Kırıcı, S04 Kale Takviyesi, **S05 Mana Pınarı** (Model A'da pasif mana yok, etkisi her zaman 0), N10 Darphane İmtiyazı, N18 Yol Kenarı Talihi, L06 Tüccar Krallığı | Oyuncu davranışını değiştirmiyor. Gereken güç (kale canı, indirim) ağaca taşınır. |
| **KES** (hedefleme ince ayarı) | XUC07 İkinci Hedef, XUC09 Tekrar Süzgeci, XUT11 Kardeş Kuleler, XUT16 Dağınık Gözcüler, XUP05 Yığın İşareti | Oyuncu etkisini göremiyor. |
| **AĞACA TAŞI** (aile özelliği) | XUF01 Isı İşareti, XUF02 Köz Vuruşu, XUF03 En Güçlü Alev, XUF05 İlk Tutuşma, XUF09 Isı Dalgası, XUE02 Öncü Kıvılcım, XUE04 Köprü Sekmesi, XUE08 İlk Sekme Mührü, XUP07 Yoğun Zehir, XUP09 Zehir Saati, XUC03 İlk Bağ, XUC05 Gecikmeli Tetik, XUT17 Destek Kuşağı | Ailenin özellik kolunda düğüm olurlar. |
| **BİRLEŞTİR** | XUE01 Akım Haritası + XUE05 Yük Takibi + XUE03 Zincir Hafızası → tek ağaç düğümü "zincir yeni hedefleri seçer"; XUE06 Yayılan Akım → XUE07'ye; XUF04 Kalıcı Kül → XUF10 Kül Mirası'na; XUP06 Bulaşıcı Son → XUP10 Salgın Öğretisi'ne; XUT08 Çapraz Ateş → R07 Ortak Hedef'e; R03 Yol Oymacısı → E03 Yol Yankısı'na | Aynı etkinin kopyaları. |
| **GÜÇLENDİR** | R02 Uzun Nefes (×1,2 → ×1,5), R04 Kalıcı İz (×1,25 → ×1,6), C03 Kurucu Çekici → "tüm kuleler +%25 saldırı hızı", XUE07 Yoğun Akım → "+2 sekme" | Doğru yönde ama sayı hissedilmiyor. |
| **KALSIN** | L01 Zehirli Kış, L02 Derin Kış, L03 Parçalı Lejyon, L04 Ortak Yığınlar, L05 Ölüm Bahçesi, E01 Ölüm Serabı, E02 Yankı Tohumu, E03 Yol Yankısı, E05 Son Kıvılcım, R07 Ortak Hedef, N15 Kadim Temel, N25 Element Antlaşması, XUE10 Fırtına Ağı, XUF07 Kül Tacı, XUF10 Kül Mirası, XUP10 Salgın Öğretisi, XUT15 Karma Savunma, XUT20 Alan Üssü, XUT23 Dağınık Kuleler, XUT02 Dış Hat, XUT04 Yol Kesici, XUT19 Yol Muhafızı | Kuralı değiştiriyor ya da birden çok kule ve konum kararı istiyor. |

**Yeni eserler:**
- Kullanıcının örnekleri:
  - "Hızlı Tik": bütün sürekli hasar tikleri ×1,5 sıklıkta.
  - "Geniş Halkalar": bütün alan yarıçapları ×1,4.
  - "Sekme Ustası": +2 sekme.
  - "Zehir İzi": zehirli düşman arkasında zehir izi bırakır.
- Eseri olmayan ailelere ikişer kural değiştiren eser: Su, Taş, Işık, Kan, Meteor, Volkan, Golem, Kovan, Mana,
  Rüzgâr.
- Metinler kısa olur: bir cümle, sayı görünür.

## 7. Yapılar kalkar: yerine zafer ekranı, olaylar ve harita öğeleri

**Kullanıcı (7 Ara):**
- Yapılar kalkar.
- Karargâh istenmiyor: daha önce "çok git-gel olur" diye elenmişti ve yapıları kale içine sokmayı gerektiriyor.
- Yerine oyuncuya başka şekiller ve ek etkileşimler gelebilir, ör. Slay the Spire'daki savaşlar arası olaylar.
- Önce neyin eksileceği ve hangi sorunları doğuracağı konuşulacak.

### Haritalar arası akış: ayrı ekran yok, tek zafer ekranı
Harita kazanılınca tek ekran açılır:
1. **Ödül:** 3'ten 1 (rün / gövde / eser). Bugünkü şampiyon ödül ekranı (`ui/relic_reward.gd`) temel alınır;
   kartlar açık.
2. **Sonraki kapı:** 2 seçenek. Her kapıda sonraki haritanın Mühür'ü (kademe + değiştirici + ödül çarpanı) ve
   kapıya bağlı tek bir ek yazar: **Olay**, **Tüccar** ya da **Elit** (daha zor savaş, daha iyi ödül).

Kapıya olay bağlıysa tek bir olay kartı çıkar, sonra harita yüklenir. Gezilen bir ekran yok; en fazla 2 tık ve
1 kart.

### Olaylar (StS "?" düğümü karşılığı)
**Kurallar:**
- Her olay = başlık + 2–3 seçim kartı.
- Her kartta bedel ve sonuç sayıyla yazar. Kumar olaylarında sonuç kümesi ikonlarla görünür.
- Açıklama ya da hikâye satırı yok (`feedback-no-explainer-text`).
- Hedef havuz ≈ 20 olay.
- Bugünkü yapıların işlevleri olaylara dağılır:

| Bugünkü yapı | Olay karşılığı |
|---|---|
| Rün taşı | "Rün Ustası": 2 hazır aşı paketinden biri, tarifleri tam görünür |
| Sunak | "Sunak": bir şeyi feda et (eser / kale canı / mana), karşılığını al |
| Mağara | "Derin Yarık": 1–3 kat in; her katın ödülü ve riski görünür; istediğin katta dur |
| Kervan | "Kervan": mana öde, görünen 4 sonuçtan biri çıkar |
| Kabile | "Kabile": taşla gövde al |
| Gezgin tüccar | Kapı eki "Tüccar" (dükkân kartı) |
| Demirhane, gözcü kulesi | Kalkar: gövde artık haritalar arası taşınmıyor, sis açma yok |

Yeni olay örnekleri:
- "Kan Bedeli": kale −3 can → G3 rün.
- "Unutulmuş Tarif": bir sonraki haritada ilk aşı ücretsiz.
- "Lanetli Hazine": nadir eser + bir lanet (lanet görünür).
- "Sessiz Gece": +60 mana ya da +6 taş.

### Harita öğeleri (savaşın içindeki ek etkileşim)
Sis açma kalktığı için keşif ödülleri yok. Onların yerine haritada baştan görünen 1–2 öğe olur. Bunlar konum
kararını besler:
- **Rün pınarı:** 2 karo içindeki kulelere +%20 rün gücü. Kuleyi nereye kuracağın değişir.
- **Mana kristali:** yanında ölen düşman +%50 mana düşürür. Öldürme bölgeni nereye kuracağın değişir.
- **Eski temel:** üstüne kurulan kule %50 daha az taş tutar.
- **Kaya sırtı:** +1 menzil. Bugünkü plato kuralının görünür hâli.
- **Geçit:** taş öde; bir dalga boyunca yol üstünde yavaşlatan engel olur.

Sabit kurallar:
- Kilit-anahtar yok: hiçbir öğe kullanılmadan oynanamaz değil.
- Savaşa müdahale yok: geçit hazırlıkta kurulur.

## 8. Harita ve koşu yapısı

**Kullanıcı kararları (7 Ara):**
- **İnşa serbest kalır.** Sabit yuva yok.
- **Harita geçince hiçbir şey taşınmaz, yalnız mana ve taş taşınır.** Kuleler, gövdeler, rünler ve aşılar silinir.
  Kule fiyat sayacı her haritada tabana döner.
- **Mana ve taş kazancı genel olarak artar.** Ayarı: haritanın kazancı, sonraki haritada yeniden kurulumu karşılamalı.
- **Eserler (açık kabul):** koşu boyu kalır varsayıldı. Neow eseri ve koşuda bulunan eserler; StS'deki relikler gibi.
- **Karargâh yok.** Yerine tek zafer ekranı (§7).
- **Sis:** savaş haritasının çevresinde yalnız "dünya devam ediyor" görüntüsü olarak kalır. Sis açma ve keşif ışığı
  kalkar.

**Tartışmadan kalanlar** (`docs/research/map_debate_2026-12-06/REPORT.md`):
- Varsayılan tek yol; "iki giriş" yalnız Mühür değiştiricisi.
- Kalenin dibinde birleşme yok.
- Kamplar sırayla saldırır, son dalgalarda birlikte.
- Mühür kapı seçiminde.
- Harita başına en çok 1 yeni düşman türü.
- Şampiyon kaçışı 2–4.

**Claude sentezi:**
- 6 harita: 3 biyom × 2, her biyomun 2. haritası boss.
- Normal harita ~44×18 karoluk bir şerit: 2 kamp, iki kol yolun ~%40'ında birleşir.
- 4–6 dalga: A, B, A+B, A+B+şampiyon.

### Tartışmadan önceki giriş notu

**Kullanıcının fikri:** Slay the Spire gibi 5–6 küçük harita, harita başına 2–3 kamp, belki dallanma. Kamplar aynı
anda saldırır; haritayı yenince sonrakine geçilir.

**Kullanıcının endişesi:** kule pahalı, oyuncu "az ama verimli" kurar ve yolların birleştiği yere yığar.

**Claude'un önceki önerisi:** küçük, tek yollu haritalar. Konum kararı yol üstündeki sıradan (önce ıslat, sonra
çarp), virajlardan ve destek kümesinden gelir. Tartışmada şunlar sorulacak:
- Harita birimi ve geometrisi.
- Kamp ve dalga ritmi.
- Koşu iskeleti.
- Yatırımın haritalar arası ne olacağı.
- Sis ve yapıların yeri.
- Ölçüm.

## 9. Düşman tanıtımı (hesap düzeyi)

Her tür hesapta üç durumdan birindedir:

| Durum | Ne olur |
|---|---|
| Görülmedi | İlk çıkışında 1 tane gelir; hazırlıkta "Yeni düşman" rozeti çıkar, o dalganın diğer tehdidi azalır. |
| Tanıtıldı | Küçük gruplar halinde gelir. |
| Biliniyor (toplam 10 öldürme) | Tam dalga, karışım ve şampiyon eskortu olabilir. |

**Kurallar:**
- Harita başına en çok 1, koşu başına en çok 2 yeni tür tanıtılır; dalga 3'ten önce hiç.
- Sıra sabit bir listeden gelir: normal → hızlı → ağır → kalkanlı → büyücü → destekçi → bölünen…
- Bu sistem `camps_v2.json` içindeki `kind_first_wave` ve `kind_first_biome` tablolarının yerine geçer.

**Tohumlu açılış:**
- Dalga 1–4 için 3–4 şablon, yalnız bilinen türlerden.
- Tehdit tavanı bugünkü rampa (3 / 4 / 5,5 / 7).

**Çift dalga:** hazırlıkta "sonraki iki dalgayı birlikte gönder, ödül +%X". Bugünkü erken çağrı Model A'da hep 0
ödediği için onun yerine geçer.

## 10. Uygulama sırası

1. **İnanç ve İnanç Ağacı:**
   - Veri ve kurallar: Godot + Python ikizi.
   - Düzlemsel yerleşim doğrulayıcısı.
   - Eski hesap dönüşümü.
   - Ağaç görünümü (tasarım Claude'da).
2. **Eser reworku:** kes, taşı, birleştir, yeni eserler. Yuva kilidi kalkar, eserler sol panele taşınır.
3. **Harita ve koşu yapısı** (§8 kararına göre): Kademe, Mühür, düşman tanıtımı, tohumlu açılış, çift dalga.
4. **Yapı kartları:** §8'deki yerleşime göre.
5. **Başlangıç eseri:** eser reworkundan sonra.

**Her aşama için ölçüm:**
- Testler: Godot + Python, kural değişirse eşlik testi.
- Bot ölçümü: koşu başına İnanç, kademe 1'i bitirme koşusu, en çok vuran kulenin payı.
- Bir oyun günlüğü okuması.

## 11. Kullanıcı kararı bekleyenler

1. İnanç sayıları (seviye eşikleri, 100 / 250 / 500 fiyatları) ve "iki koşu arasında en çok 1 yeni mekanik" kuralı.
2. Ağaçtaki aile eşleşmeleri (§3 tablosu).
3. Başlangıç eseri: 3 rastgele teklif, biri build'e uygun, 1 yenileme. Ya da serbest seçim.
4. Eser kararları tablosu, özellikle kesilenler.
5. "Yuva kilidi kalksın" yalnız eser yuvaları için mi, lanetlerin envanter kilidi de mi? Plan ikisini de kaldırıyor.
6. Harita: inşa serbest, yalnız mana ve taş taşınır, Karargâh yok, sis açma kalkar (kullanıcı, 7 Ara).
   - Açık: eserler koşu boyu kalsın mı?
   - Açık: 6 harita (3 × 2) uygun mu?
7. Yapılar kalkar (kullanıcı, 7 Ara).
   - Açık: zafer ekranı + kapı + olay + harita öğeleri önerisi (§7).
   - Açık: neyin kaybolacağı tartışıldı.

<!-- claude · moderatör + üye (Opus 5.5), tur 1 bağımsız pozisyon -->
# Claude — Tur 1 pozisyonu

## S1. Teşhis (önem sırasıyla)

1. **Yığmanın getirisi yaymanınkinden büyük → tek canavar kule en doğru strateji.** Aşı sınırsız
   (`docs/PROJECT_OVERVIEW.md`: "grafted … without limit"), destekler tek saldırgana amp veriyor, kule fiyatı her alımda
   ×1,18 (`camps_v2.json economy.tower_price.growth`) ve her yeni kule kendi rününü istiyor. Yeni rünü mevcut kuleye
   aşılamak her zaman yeni kule kurmaktan ucuz. Ölçüm: hasarın tamamını 1–3 kule yapıyor. Oyuncu bunu "bir kez
   kurdum, gerisi bekleme" diye yaşıyor. **Kullanıcının asıl şikâyeti bir ekonomi/kural sonucu; harita yalnız
   büyüteç.**
2. **Kontrol kaybı bir bilgi sorunu.** "Güç kazanmak kolay, kontrol etmek zor" cümlesinin kaynağı bu. D16 sonraki
   dalganın yalnız **yönünü** gösteriyor; içeriği, şampiyonun ne zaman geleceği ve sis altındaki kamplar gizli.
   Koşuyu bitiren olay tek bir şampiyon kaçışı (kalenin %20–50'si, `castle_damage` 4–10/20). Oyuncu kaybettiğinde
   "yanlış plan yaptım" değil, "göremediğim yerden vuruldum" diyor. Hardcore hissinin kaynağı zorluk değil,
   **sürpriz**.
3. **4 bağımsız yol = 4 kez aynı iş.** Hiçbir hücre iki ana yolu görmüyor (DECISIONS 1 Ara ölçümü). Strateji
   "her yola bir kule" vergisine dönüyor, bir yoldaki yatırım ötekine yaramıyor.
4. **Dalga arasında yeni soru yok.** Model A savaşı kapattı (doğru karar). Ama hazırlık evresi her dalgada aynı
   soruyu soruyor: "biraz daha güç ekle". Her dalga arası bir **seçim anı** (3'ten 1 ödül, yeni tehdit, yeni fırsat)
   yok; ödüller tüccar/yapı gezmesine dağılmış. Oyuncu "Başlat"a basıp 2× hızda izliyor.
5. **Karmaşıklık, kararın önünde.** 14 aile, 14 saldırı + 14 destek gövdesi, 68 eser, lanetler, mağara katları,
   7 yapı türü, sis + keşif ışığı, 3 ağaç, iki para. Bunların çoğu **bilgi** yükü, **karar** değil. Kafa yorduran
   strateji değil, envanter yönetimi.
6. **Kalıcı ilerleme kimliği belirsiz.** Lütuf çeşitlilik veriyor, Uzmanlık KRP'si şansa bağlı ve gücü küçük (+%6).
   Zorluk Hades gibi ("önce kaybet"), meta ise Slay the Spire gibi (güç yok). Kaybeden oyuncu geri dönmek için
   somut bir sebep görmüyor.

## S2. Hedef kimlik

**"Into the Breach'in okunurluğu + Kingdom Rush'ın harita hissi + Slay the Spire'ın dalga arası seçimi, üstünde
rün aşılama."**

- **Into the Breach'ten:** düşmanın niyeti görünür. Sonraki dalganın kampı, tür etiketleri (zırhlı / sürü / hızlı /
  şifacı) ve şampiyon sayacı ("Kuzey kampının şampiyonu: 2 dalga sonra") hazırlıkta gösterilir. Strateji = görünen
  soruya cevap kurmak. Kafa yormaz, çünkü tahmin gerekmez.
  Subset: "her düşman saldırısı önceden gösterilince ve saldırılarında rastgelelik olmayınca oyun bulmaca gibi
  hissettiriyor" ([Road to the IGF](https://gamedeveloper.com/game-platforms/road-to-the-igf-subset-games-i-into-the-breach-i-));
  "netlik uğruna havalı fikirleri her seferinde feda ederiz" ([Game Developer](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-));
  GameSpot: şeffaflık "büyük bir iç huzuru" veriyor ([inceleme](https://gamespot.com/reviews/into-the-breach-review-a-mechanized-masterpiece/1900-6416865/)).
- **Kingdom Rush'tan:** birkaç girişin kaleye yaklaşırken birleştiği el yapımı hissi veren haritalar. Kule yerinin
  anlamı var: kavşak mı, kol mu.
- **StS / Monster Train'den:** her dalga sonrası 3'ten 1 seçim. Seçenekler bir sonraki tehdide göre de okunur.
- **Almayalım:** The Last Spell / Rogue Tower'ın "ilk koşuda kesin duvar" sözleşmesi. Hardcore olmayan oyunda yeni
  oyuncu 1. biyomu iyi oynayışla bitirebilmeli; 2–3. biyom ustalık veya meta ister.
- **Çelişkiye tavrım:** "yeni hesap 1. biyomda kaybetmeli" kararı kaldırılsın. Yerine: "dikkatli bir ilk koşu 1.
  haritayı geçer, 3. haritayı ilk koşuda geçmek istisna."
- **Tempo:** koşu ≈ 35–45 dk (3 harita × 10–12 dalga). Dalga arası 1 ana seçim + 1–3 küçük işlem; 60 sn'yi geçmesin.

## S3. Tek canavar kule döngüsü

**Kök neden:** marjinal getiri. Mevcut kuleye 1 aşı > yeni kule + rün. Tehditler de homojen (tek HP havuzu), tek
yüksek DPS hepsini çözüyor.

Mekanikler (Model A'yı bozmadan):

1. **Gövde başına aşı kapasitesi.** Sınırsız aşı yerine gövdenin yuva sayısı kadar (G1 gövde 1, G2 2, G3 3 …;
   derinlik ≤ 2). Fazla rün yeni kule ister. Böylece "rün topladım → yeni kule kurmalıyım" döngüsü doğal. Motor değişmez,
   yalnız giriş sınırı. **En önemli değişiklik bu.**
2. **Etiketli tehdit + sert karşılık.** Kamp profilleri (sürü / zırhlı / kalkanlı / şifacı / hızlı) gerçek karşı-sayaç
   olsun: zırh düz hasar azaltımı (DoT/zincir zayıf), sürü tek hedefe dayanıklı, kalkan ilk vuruşu yer. Tek kule iki
   etiketi iyi tutamaz; iki farklı kule gerekir.
3. **Destek = alan aurası.** Destek tek saldırgana değil, yarıçapındaki **tüm** saldırganlara versin (zayıflatılmış).
   "1 canavar + 2 destek" yerine "destek etrafında 3–4 saldırganlık batarya" ödüllendirilir.
4. **Gemini'nin önerileri:** kule susturan düşman cezalandırıcı ve görünmez kaybın öteki adı; reddediyorum. Soğuma /
   aşırı yük savaşta müdahale olmadan anlamsız. Kuleler arası kombo iyi, ama zaten ıslatma → yıldırım gibi statü
   etkileşimleri var; bunu sadece görünür yapmak yeter.

## S4. Harita ve koşu yapısı

- **4 yol yerine "birleşen havza":** 2–3 giriş kolu, kaleye yaklaşırken tek gövdede birleşiyor (Kingdom Rush).
  Kollarda ayrı profiller, gövdede karışım. Gövde kalenin dibinde kısa tutulur; böylece gövde killbox'ı her şeyi
  çözemez. Kollara kurulan kule o kolun etiketine uzmanlaşır.
- **Harita harita mı:** evet, ama rünler ve eserler taşınır (zaten taşınıyor). Kurulu kuleler haritada kalır. Rün
  aşılama zamanı sorunu, aşıların koşu boyunca taşınmasıyla çözülür.
- **Gece-gündüz / ayrı kaynak bölgesi:** hayır. Hazırlık zaten "gündüz". İkinci bir ekran yorgunluk ekler.
- **Düşman tanıtım ritmi:** harita başına 2 yeni tür; ilk görünüş tek başına küçük grup. 2 dalga sonra karışık, haritanın
  son 3 dalgasında test. Yeni tür hazırlıkta **önceden** gösterilir.
- **Harita uzunluğu:** 15/15/16 → 10/12/12 dalga. 15 dalgalık haritada ortası tekrara dönüyor.

## S5. Ekonomi ve ilerleme

- **Erken para:** başlangıçta 4 kule kurulabilsin. Kule fiyatı büyümesi ×1,18 → ×1,10 (ilk 6 kule), aşı kapasitesiyle
  birlikte. G1–G2 aşı ücretleri düşük, maliyet duvarı G4+ ve derinlik 2'de.
- **Geç fazla mana:** kule seviyesi (her kuleye +%15 hasar/kademe, kademe maliyeti kule başına artar → yaymak
  verimli). Bu aynı zamanda S3'e hizmet eder.
- **Kalıcı:** 3 katman → 2. (a) **Lütuf** = açılım temposu, kalsın. Kafa yormamanın aracı: içerik yavaş gelir.
  (b) **Uzmanlık → "Rün Ocağı":** her koşu dalga başına deterministik Kor; kademeli genel güç (+hasar, +başlangıç
  manası, +kale canı, +1 başlangıç rünü). Görünür rekor: "En uzak: Harita 2, dalga 7". Şansa bağlı KRP kalkar.

## S6. Karmaşıklık bütçesi

- **1. biyomda görünen:** 5 aile, 4 saldırı gövdesi, 1 destek gövdesi, 2 yapı türü, 1 tüccar türü. Kalanı açılımla.
- **Eser:** 68 → koşu içi 3'ten 1 seçimle gelen ~30 net eser. Lanetler 2. biyomdan sonra ve isteğe bağlı (zorluk
  modu).
- **Sis:** kamplar ve sonraki dalga niyeti sis altında bile görünür. Sis yalnız ödül/yapı keşfini saklar. Keşif ışığı
  elle tıklama işi olmaktan çıkar.
- **İki para (mana + taş):** tek paraya indirmeyi ciddi tartışalım. Taş yalnız "nadir yükseltme" parası olarak
  kalacaksa görünür bir amacı olsun.

## S7. Plan (öncelik)

1. Gövde başına aşı kapasitesi + destek aurası. Ölçüm: hasar dağılımı (en çok vuran kulenin payı < %50), dalga
   başına aktif kule sayısı.
2. Niyet gösterimi (sonraki dalga kampı + etiketler + şampiyon sayacı) ve şampiyon kaçış hasarı kalan canla orantılı.
   Ölçüm: "sürpriz" kale kaybı (görünmeyen kaynaktan kayıp) = 0.
3. Birleşen havza haritası (2–3 kol + gövde). Ölçüm: iki kolu da gören hücre var mı, kule boşta kalma oranı.
4. Dalga sonu 3'ten 1 ödül + kule seviyesi (mana çıkışı). Ölçüm: dalga 10'da harcanmamış mana < 100.
5. Rün Ocağı + görünür rekor; Uzmanlık KRP'si kalkar. Ölçüm: 5 koşuda ilerleme eğrisi.
6. Karmaşıklık kesimi (1. biyom içerik listesi, harita 10–12 dalga).

**Kesinlikle yapmayın:** (1) kule susturan / rün çalan düşman; (2) savaşa müdahale geri getirmek (Model A kalsın);
(3) zorluğu yalnız HP şişirerek ayarlamak.

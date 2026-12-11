<!-- oyuncu_arastirmaci · codex c1 gpt-6-luna -->
## (a) Oyuncuyu sıkabilecek en zayıf 3 nokta

1. **“Tarifleri taşı” yeniden oynanışı çözmeyebilir; eski baskın kuleyi de taşır.** `game.gd::_next_map()` bugün yalnız mana, taş ve eserleri taşıyor; `_clear_run()` rün envanteriyle cephaneliği siliyor. Bunu kaldırmak oyuncuya anında rahatlık verir, ama 3. dalgada güçlü bir Sentinel tarifini kurup sonraki haritada aynen tekrarlama eğilimini de güçlendirir. Üstelik taşıma, bir sonraki haritanın başlangıcındaki 12 rün alımı ve 6 birleştirme işini azaltırken seçim yükünü “hangi tarifi yeniden kurayım?”dan “taşıdığım yığın içinden neyi ayıklayayım?”a çevirebilir. Sorun sadece ilerlemenin sıfırlanması değil: koşularda hasarı 1–3 kule veriyor; 4–6 kule boş kalıyor ve Sentinel baskın. Önce bu farkın nedenini çözmek gerekir. Ürün yorumlarında da fazla kararın oyuna hızlı girme isteğini bastırabildiği, ama tekrar çeşitliliğinin koşuları taze tuttuğu anlatılıyor ([roguelite oyuncu tartışması](https://www.reddit.com/r/roguelites/comments/1s6q0zx/can_a_roguelite_have_too_many_choices/), [Monster Train incelemesi](https://www.reddit.com/r/patientgamers/comments/1vgc6vt/monster_train_review_a_clever_take_on_the/)).

2. **Şampiyon hasarını kalan can oranına bağlamak tehdidi neredeyse sıfırlayabilir.** Öneride biyom 1 tabanı 3 ve kaçış hasarı `ceil(taban × kalan_can_oranı)`. Şampiyonun canının çoğunu indirip kaçıran oyuncu 1 hasar alırken, şampiyonu az yaralayan oyuncu daha çok kayıp yaşar. Bu, boss’u bitirmekle “yeterince yaralayıp bırakmak” arasındaki farkı bulanıklaştırır; ayrıca mevcut koşulardaki asıl uçurum olan şampiyonun doğru yolda karşılanması sorununu çözmez. Playloglarda hasar yanlış cephede birikince şampiyonlar kaçıyor; bazı dalgalarda 4–10 kale hasarı geliyor. `data/camps_v2.json` içindeki 4/6/8/10 hasar değerleri sivri, ama kalan cana doğrusal oran tek başına iyi bir eğri değil.

3. **Yeni yol şeması tek bir güçlü killbox’a davetiye çıkarıyor.** “İki giriş → ortak orta kesit → iki son yaklaşım” dört ayrı hattın izolasyonunu azaltabilir; fakat orta kesit, Sentinel’in ve alan desteklerinin herkese yetiştiği yeni merkez nokta olabilir. Taslak kale çevresini daraltmayı öneriyor, ancak ortak kesitin farklı kule işlevleri doğuracağını henüz göstermiyor. Harita değişikliği ancak mevcut çok yollu haritada ölçülen “boşta kule” ve hasar yoğunlaşmasını düşürürse çözüm sayılır.

## (b) Taslağın kaçırdığı en önemli şey

**Model A’da oyuncunun kararlarının ne zaman ve neyi değiştirdiği.** Savaş otomatik, hazırlık süresiz, oyuncuya yalnızca bir sonraki dalganın yönü gösteriliyor. Taslak bilgi ekliyor, tarif taşıyor ve dalgaları kısaltıyor; fakat hazırlığın hangi somut ödünleşimi sunduğunu tanımlamıyor. Oyuncu dalga arasında “bu savunmayı nereye ve ne uğruna kuruyorum?” sorusuna net cevap bulamazsa yeni dalga rozeti yalnızca daha iyi bilgilendirilmiş alışveriş olur. Bu oyuna özgü sinyal açık: üç gerçek koşuda fazla mana ve taş harcanmadan kaldı; hasar birkaç kulede toplandı; SILENT donörler aşının katkısını sakladı. Bunlar yalnızca gelir veya görünürlük sorunları değil, karar ile sonuç arasındaki bağın zayıf olduğuna işaret ediyor.

Ayrıca zorluk vaadi çelişkili: 2 Aralık’ta “ilk biyomda kaybetmek kasıtlı” denmiş; bugün “hardcore olmayan” ve ilk koşuda 1–2 odada sona yaklaşan Hades temposu isteniyor. Önce oyuncuya şu sözleşme verilmeli: ilk koşu biyom 1’i geçebilir mi, yoksa kayıp normal mi; meta ilerleme her kayıptan sonra ne kadar güç verecek? Taslağın “dikkatli oyuncu geçebilir, kayıp olası” ifadesi daha yumuşak ama henüz ölçülebilir bir vaat değil.

## (c) Uygulama sırasına itirazım

Önerileri 0–5 diye sıraya koymak, birkaç büyük değişikliği aynı anda gerçek oyuna taşıma riski taşıyor. Önce **tek haritalık bir dikey dilim** üzerinde sebep-sonuç ölçülmeli:

1. Mevcut haritada oyuncunun hangi kuleleri neden kullandığını, kulelerin hedef bulma ve yol kapsamasını, prep’te geçen süreyi, dalga başına harcama/artan kaynakları ve hasarın kulelere dağılımını ölç.
2. İki farklı yaklaşımı ayrı ayrı karşılaştır: **yalnız dalga bilgisini iyileştir**; **yalnız rota birleşimini dene**. Aynı anda tarif taşıma, boss hasarı, dalga sayısı ve kilit açma düzenini değiştirme.
3. En çok boşta kuleyi ve tek kule hasar payını düşüren yönü seç. Sonra taşıma, şampiyon eğrisi ve 8/9/10 dalga temposunu o prototipte dene.
4. Son olarak ilk 30 dakika testini yap: yeni oyuncu bir dalga için neye karar verdiğini ve sonucun o karardan nasıl çıktığını kendi sözleriyle anlatabiliyor mu?

Bu sıralama önemlidir; aksi hâlde “daha eğlenceli” sonuç çıksa bile bunun rota mı, daha hafif boss mu, yoksa taşınan tarif mi olduğunu ayıramayız. Araştırma kaynaklarında da değişken zorluk ve oyuncunun okuyabildiği kararlar öne çıkıyor; örneğin *Tower Dominion* oyuncu yorumlarında hem stratejik harita ajansı övülüyor hem de belirsiz açıklamalar ve ani zorluk sıçramaları eleştiriliyor ([Steam topluluk yorumları](https://steamcommunity.com/app/3226530/reviews/?browsefilter=toprated)).

## (d) Kesinlikle kalması gereken 3 şey

1. **Model A ve sınırsız hazırlık.** Kullanıcı savaşta müdahaleyi kapattı; bu karar korunmalı. Hazırlıkta risk/ödül ve net bilgi olmalı, savaşta hızlı oynatma ve okunaklı sonuçlar olmalı.
2. **Rün + aşılama motoru ve “tek seçilmiş donör yeteneği”.** Bu oyunun ayırt edici sistemi; sistemi kesmek yerine hangi aşıların hangi kule davranışını değiştirdiğini görünür kılmak gerekir. Playloglardaki SILENT donör raporu, motorun değil, geri bildirimin sorunlu olduğuna işaret ediyor.
3. **İlk biyomda ulaşılabilir başarı ve kademeli karmaşıklık.** Kayıp hedef olmamalı; ama ilk koşunun garantili zafer olması da gerekmiyor. 17 düşman türü, 14 saldırı gövdesi, 14 destek gövdesi ve 14 rün ailesi varken yeni oyuncuya hepsini aynı anda açmak yerine ilk koşuda birkaç net rol ve bunların anlaşılır birleşimleri sunulmalı. Çeşitlilik sonraki koşulara yayılsın.

## (e) Bu tasarımla oyuncunun ilk 30 dakikası

Aşağıdaki akış **zaman ölçümü değil, taslak uygulanırsa beklenen oyuncu deneyimi senaryosu**. Mevcut proje notlarında ilk biyomun gerçek dakika süresi verilmemiş; `1×/2×/3×/5×` hızlar ve sınırsız prep, süreyi oyuncunun seçimlerine göre değiştiriyor.

- **Başlangıç:** Oyuncu yeni oyuncuya uygun 4 rün ailesi ve 3 kule rolüyle başlıyor. Ne alacağı daha anlaşılır, ama “ileride kullanırım” diye bir sürü sistem henüz görünmüyor. Nöbetçi + Avcı garantisi ilk seçimi kolaylaştırabilir; fakat bunlar sonradan baskın strateji olarak kalırsa çeşitlilik hissi erken söner.
- **İlk hazırlık ve dalgalar:** Oyuncu yön rozeti ile tek tehdit ikonunu görüp kule kuruyor, sonra otomatik savaşı izliyor. Tehdit bilgisini bir karara çevirecek birden fazla makul seçenek yoksa “ikon çıktı, yine Sentinel kurdum” hissi oluşur.
- **İlk şampiyon (öneride dalga 5 veya sonrası):** Oyuncu ilk kez önemli bir kale kaybı riski görür. Şampiyonun kaçışı kalan canla orantılıysa, onu yaralamak anlamlı görünür; ama çok az can bırakmış bir boss’tan yalnızca 1 hasar gelmesi tehdidi tutarsızlaştırabilir. Sonuç ekranı “Avcı şampiyona yetişemedi” gibi somut bir bulgu verirse oyuncu sonraki hazırlığına taşıyabilir.
- **Harita ortası:** Ortak kesit bazı kuleleri iki geliş hattında işe yarar hâle getirir; oyuncu kendi yerleşiminin alanını görür. Kesitte bir Sentinel bütün dalgaların hasarını toplarsa, “dört paralel yol” sorunu çözülmüş görünürken tek-süper-kule döngüsü sürer.
- **Harita sonu / sonraki harita:** Oyuncu tariflerini ve gövdelerini taşıyıp yeniden kurar. Bu, eski yatırımın kaybolmaması bakımından iyi hissettirebilir; fakat güçlü Sentinel tarifini tekrar kurması en iyi karar olmaya devam ederse yeni harita yeni bir problem değil, eski cevabın tekrarına dönüşür.
- **30. dakika civarı:** Oyuncu iki soruya cevap verebilmelidir: “Bu koşuda savunmamı neye göre değiştirdim?” ve “Bir sonraki koşuda neyi farklı deneyeceğim?” Birincisine yanıt yalnızca “gelen yola göre Sentinel ekledim”, ikincisine “aynı Sentinel tarifini daha erken taşıyacağım” ise taslak temel sıkıntıyı çözmemiştir.

Dış oyuncu yorumları burada ölçüm değil, uyarı sinyali: *Rogue Tower*’ın bir Steam yorumu tekrar, dengesiz zorluk ve yavaş/boşta geçen süreyi birlikte eleştiriyor ([Steam incelemesi](https://steamcommunity.com/id/Aussiedroid/recommended/1843760/)); bir *Emberward* oyuncusu da yaklaşık 20 saatten sonra tekrar hissinden bahsediyor ([Reddit](https://www.reddit.com/r/roguelites/comments/1wj738y/roguelite_tower_defense_emberward_is_out/)). RuneCraft için daha keskin test, bu şikâyetleri genellemek değil; “kaç kule gerçekten işe yaradı, oyuncu sonraki dalgayı hangi bilgiyle planladı, kayıp hangi anlaşılır tercihten doğdu?” sorularını aynı seed’lerde ölçmek.

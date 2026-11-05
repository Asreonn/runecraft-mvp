# Kör oyuncu raporu — RuneCraft Alpha, seed 7, Türkçe

## 1. Ne kadar ilerledim ve neden kaybettim

- **Harita 1, Kamp 3, Dalga 15’te kayıp.** Kale 20/20 ile başladı; ilk dalgada 14 düşman sızdı ve kale 6/20’ye indi. Dalga 2–13 arasında sızıntı olmadı. Dalga 14’te 1 sızıntı kaleyi 5/20’ye düşürdü. Dalga 15’te 54 düşman öldürdüm, 5’i sızdı ve kale 0 oldu. Oyun “Kale düştü! Dalga 15.” dedi.
- İlk kule tek başına yetersiz kaldı. Sonraki dalgalarda kule sayısını, rün derecelerini ve aşıları artırınca savunma uzun süre temizledi. Son kayıtta 6 kule vardı: Elektrik G3 Uzakgöz, Taş G3 Yaylım, Işık G4 ve Işık G3 Kavur, Işık G1 Kavur, Buz G1 Kapan. Son dalgada en çok hasarı Işık G4 Kavur yaptı (≈5972), ama 5 sızıntıyı durduramadı. Hangi düşman türlerinin kaçtığı gözlemde görünmediği için kesin nedeni ayıramadım.
- Kayıp anında **8393,8 mana ve 917 taş** kalmıştı. Ekonomi savunma harcamasından çok daha hızlı büyüdü. Son durum, erken oyundaki sert başlangıç ile sonraki kaynak fazlası ve 15. dalgadaki ani kayıp arasında dengesiz hissettirdi.

| Dalga | Öldürme | Sızıntı | Kale |
|---:|---:|---:|---:|
| 1 | 4 | 14 | 6/20 |
| 2 | 23 | 0 | 6/20 |
| 3 | 28 | 0 | 6/20 |
| 4 | 33 | 0 | 6/20 |
| 5 | 42 | 0 | 6/20 |
| 6 | 42 | 0 | 6/20 |
| 7 | 46 | 0 | 6/20 |
| 8 | 52 | 0 | 6/20 |
| 9 | 57 | 0 | 6/20 |
| 10 | 70 | 0 | 6/20 |
| 11 | 66 | 0 | 6/20 |
| 12 | 71 | 0 | 6/20 |
| 13 | 76 | 0 | 6/20 |
| 14 | 82 | 1 | 5/20 |
| 15 | 54 | 5 | 0/20 |

## 2. Kafa karıştıran şeyler ve eksik bilgiler

- Başlangıçta kule sınıflarının fiyatı ve karşılaştırılabilir etkileri görünmüyordu. Kuleler sonraki mağaza gözleminde belirdi. Kule fiyatı ilk alışta 8 taş, sonraki alışta 10 taş; sonraki gözlemde 12–14 taş görünüyordu. Fiyatların zamanla artması anlaşılabilir değil. Rün fiyatları da tekrar alışlarda değişti (ör. Elektrik 40 → 43 → 47 mana); artış kuralı görünmüyordu.
- “Sıradan Uzakgöz Gövdesi” bilgisinde `socket_slots: 0` yazarken kuleye rün takabildim. Kule DPS’i de rünsüz/henüz saldırmamışken 0.0 görünüyordu; dalga sonrasında sayı değişti. Bu, kule saldırmıyor mu yoksa henüz ölçüm yok mu sorusunu açık bıraktı.
- İlk mesaj keşif ışığının karo başına 2 mana harcadığını söylüyor ama hedefe ulaşma/keşif kapsamı ve açılan alan net değil. Yolun başlangıç/kale yönü, düşman türleri ve kalan düşmanların durumu metin gözleminde gösterilmedi.
- **Yapılar ve karar ekranı:** dokuz keşif ışığı eylemi yaptım; görünür POI listesi, `structures` ve `structure_choice` boş kaldı. Hiç yapı bulamadım, yapı ile etkileşemedim ve kamp sonrası karar ekranını göremedim. Yapı ödülleri, maliyetleri ve seçim akışı bu koşuda değerlendirilemedi.
- **Tüccar:** Kale Tüccarı başlangıçta `joined=true` ve “Katıldı” görünüyordu; katılma bedeli 24 yazıyordu ama para birimi/başlangıçta neden katılmış olduğum anlaşılmadı. Teklif listesi boştu. Daha sonra katılma eylemini denediğimde de teklif ortaya çıkmadı. Harita keşfiyle başka tüccar bulamadım.
- **Birleştirme:** iki aynı rünün birleştirilip derece atladığını deneme ile öğrendim. Birleştirme bedeli ve iki farklı derecedeki rünün ne yapacağı önceden açık değildi.
- **Aşılama/üretim:** bir Elektrik tabanına Ateş isabeti aşılayıp üretmeyi başardım. Sonuç açıklaması “Ateş isabeti: 2,4 ateş hasarı verir.” bilgisini gösterdi; fakat başlangıçta hangi rün yeteneğinin taşıyıcı olacağı, donörün hangi yeteneğinin seçileceği ve ücretin sonuç üzerindeki etkisi açıklayıcı bir adım adım akışta görünmüyordu. Anahtar sözcük sözlüğü (Aşı, Donör, Taşıyıcı vb.) yardımcıydı, fakat işlem denemeden anlaşılmıyordu.
- Kule sınıfı etkileri teklif açıklamasında yer alıyordu; yine de menzili, saldırı hızı ve hasar katkısını aynı yerde karşılaştırmak zor. “Keskin nişancı” çağrışımıyla seçtiğim Uzakgöz’ün menzilini ancak yerleştirince 5,5 karo olarak gördüm.

## 3. Retler, aksaklıklar ve imkânsız durumlar

- Hız ayarlayıp dalgayı birlikte başlatma girişimi:

  ```json
  [{"type":"speed","value":3.0},{"type":"start_wave"}]
  ```

  Hız eylemi “Teklif kullanılamıyor.” mesajıyla reddedildi; sonraki `start_wave` `not_applied` oldu. Yapı evresinde hızın neden kullanılamadığı söylenmedi. Dalgayı ayrı bir sonraki eylemde başlatabildim.

- Dalga 1’den sonra volley kulesi alma girişiminde sunucu kapanmıştı:

  ```json
  {"class":"volley","type":"buy_tower"}
  ```

  İstemci sonucu `PLAY_TURN_ERROR: Server is not running` oldu. Aynı `--serve --seed 7 --lang tr --out tests/artifacts/blind1` komutuyla yeniden başlatınca kayıt kaldığı yerden oynatıldı ve kale/kaynak/kule durumu korundu. Bu, oynama akışını kesti ama kaydı kaybetmedi.

- Daha sonra şu eylem makbuzda bir ret saydı:

  ```json
  {"inventory":0.0,"tower":4.0,"type":"socket"}
  ```

  Makbuz `refused=1` dedi; tekrar oynatma dosyasında bu eylemin ayrıntılı ret metni tutulmadığından nedenini kayıttan doğrulayamadım. Diğer kule/rün yuvaları çalıştı.

- Birden fazla keşif denemesinde hata/ret yoktu ama keşfedilmiş POI veya yapı çıkmadı. Bu, tek başına kanıtlanmış bir bug değil; kör oyuncu için keşfin hedefini ve ödül beklentisini belirsiz bıraktı.

## 4. Kolay, zor veya amaçsız hissettirenler

- **Çok zor:** İlk kule ve G1 Elektrik ile ilk dalgada 14 sızıntı oldu; düşmanların canı ve kaçak başına kale hasarı görünmediğinden hazırlığı iyileştirmek için ne kadar güce ihtiyaç olduğunu kestiremedim.
- **Uzun süre çok kolay:** İkinci dalgadan 13. dalgaya kadar sızıntı olmadı. Rün birleştirme ve kule ekleme savunmayı hızla güvenilir yaptı; mana ve taş birikimi harcama kararlarının önemini azalttı.
- **Tekrar zor ve ani:** 14. dalgada ilk yeni sızıntı, 15. dalgada beş sızıntı ve kale kaybı geldi. Düşman listesini veya yaklaşan tehdit uyarısını göremediğim için bu zorluk artışına hazırlanamadım.
- **Amaçsız hissettiren:** Keşif ışığı mana harcattı, fakat dokuz kullanımda yapı/tüccar/ödül bulamadım. Kale Tüccarı teklifleri boş kaldı. Her ikisinin de oyuncuya net geri bildirimi ve yakın vadeli faydası görünmedi.

## 5. En önemli beş iyileştirme

1. **İlk dalga hazırlığını anlaşılır ve adil yapın:** düşman sayısı, temel canı, kale hasarı ve yaklaşan tehditleri gösterin; tek G1 kuleyle beklenen sonucu veya önerilen başlangıç savunmasını açıkça anlatın.
2. **Dalga zorluğu ve ekonomi eğrisini yumuşatıp görünür kılın:** dalga 1’in sert sızıntılarını, 2–13 arasındaki kusursuz temizlemeyi, 14–15 sıçramasını ve biriken 8393 mana/917 taşı oyuncunun karar verebileceği daha tutarlı aralığa getirin.
3. **Her ret için eyleme özel neden verin:** hızın hangi evrede değiştirilemeyeceği, kulede rün yuvası olup olmadığı ve `not_applied` olan sonraki işlemin nedeni açıkça yazılsın; genel “Teklif kullanılamıyor.” mesajını kaldırın.
4. **Mağaza ve kule bilgisini tek yerde gösterin:** satın almadan önce para birimi/fiyat, fiyatın sonraki alışlarda nasıl değiştiği, sınıf menzili/hızı/hedef sayısı, rün yuvası ve saldırı gücü karşılaştırılabilsin; DPS’nin 0 görünmesinin anlamı açıklansın.
5. **Keşif, yapı, tüccar ve crafting akışını öğretin:** keşif ışığının nereye kadar açtığını ve yapı bulduğunu açıkça işaretleyin; yapı/karar ekranı için görünür bir örnek sunun; tüccar bedelinin para birimini ve teklif yoksa nedenini belirtin; birleştirme ve aşılamada ücret, taşıyıcı/donör seçimi ve üretim önizlemesini işlemden önce anlatın.

## RuneCraft — Son denge değerlendirmem

Bence doğru yöne ilerledik ama mevcut sürümü henüz nihai denge olarak kabul etmemeliyiz. Çok sayıda değişiklik denedik ve önemli sorunları ortaya çıkardık. Ancak son matematiksel düzenleme (aday 24) hâlâ gerçek kampanya simülasyonlarıyla doğrulanmış değil.

Önceki denemelerin ortaya çıkardığı en önemli sorun şu: Oyun yalnızca fazla kolay veya fazla zor değil; zorluk yanlış şekilde dağılıyor.

Oyuncu birçok dalgayı hasar almadan geçebiliyor, ardından bir boss dalgasında savunma tamamen çöküyor. Bu da stratejik gelişimden çok ani bir güç duvarı hissi yaratıyor.

Üstelik şu an yaptığımız dengeleme, ileride eklenecek Kutsal Eserler ve Lütuf Ağacı ilerlemesini henüz kapsamıyor. Bu nedenle mevcut sayıları meta ilerleme öncesi referans dengesi olarak değerlendirmek daha doğru.

## Denemeler gerçekte ne gösteriyor?

M = harita, W = o haritanın dalgası. Her haritada 30 dalga bulunuyor.

| Sürüm                      | Acemi            | Ortalama                      | Uzman                         |
| -------------------------- | ---------------- | ----------------------------- | ----------------------------- |
| 22, eski uzman botu        | M1 W26–29        | M2–M3                         | M1 W7 – M2 W10                |
| 22 + düzeltilmiş V10 bot   | M1 W26           | M2 W23 – M3 W23               | M2 W29–30                     |
| 23, üs-3 eğrisi            | M1 W5–15         | Tamamlanmadı                  | M1 W8 görüldü                 |
| 24, son matematiksel model | M1 W23–26 tahmin | M1 sonu veya M2 W20–29 tahmin | M1 sonu veya M2 W27–28 tahmin |

23 numaralı aday 4/9 kampanya sonrasında durduruldu. 24 numaralı adayın değerleri simülasyon sonucu değil, model tahminidir.

En önemli çıkarımlarım:

- 22-V10 elimizdeki en güvenilir ölçülmüş referans. Uzman botun önceki başarısızlığının önemli kısmının hatalı harcama politikasından kaynaklandığı görüldü.
- 23 fazla agresif. Erken ve orta dalgalara bindirdiğimiz yük, build geliştirmeye fırsat vermeden oyuncuyu öldürebiliyor.
- 24 daha kontrollü. İlk 12 dalgayı koruyup orta ve geç dalgaları yeniden dağıtması, deney yapma süresini korumak açısından daha uygun.

## Matematiksel modele güveniyor muyum?

Yöntem mantıklı

Tahminler doğrulanmadı

Özellikle kapasite modelini başarılı buldum:

\\[ P(n) \approx K\cdot n^{3.8\text{–}4.0} \\]

141 geçmiş kampanya kullanılarak oluşturulmuş ve 15 acemi ölümünden elde edilen uyumun \\(R^2=0{,}984\\) olduğu raporlanmış. Bu, geçmiş veriyi açıklamada güçlü bir işaret.

Ancak üç sınır var:

1. Yüksek R², yeni sürümün doğru olacağını kanıtlamaz. Ölçüm farklı denge adaylarından geliyor. Aynı verilere iyi uyan model, henüz oynanmamış 24. adayı yanlış tahmin edebilir.
2. Düşman canı, gerçek zorluğun tamamı değil. Hızlı düşmanlar, kalkanlar, zırh, kalabalık ve kontrol dirençleri bazı build'leri diğerlerinden çok daha fazla etkileyebilir.
3. 4.659 dalgada verilen gerçek hasarın düşman canına eşit olması, modelin isabetini tek başına kanıtlamıyor. Kaçaksız dalgalarda zaten öldürülen düşmanların toplam canına yakın hasar verilmesini bekleriz. Asıl ölçüt, hangi build'in hangi dalgada kaç düşman kaçırdığıdır.

Dolayısıyla 24. adayın güçlü yanı matematiksel olarak gerekçelendirilmiş bir zorluk dağılımı sunması. Zayıf yanı bunun henüz oynanışla teyit edilmemesi.

## Hâlâ çözülmeyen üç tasarım problemi

1\. Rün crafting yeterince ödüllendiriliyor mu?

Derin aşıların güç kazanması iyi, fakat 4 iyi tasarlanmış kuleyle 12 basit kule arasındaki gerçek farkı son aday için henüz bilmiyoruz.

Bizim istediğimiz, daha fazla hasar verenin otomatik kazanması değil; iyi kurulmuş build'in alan kontrolü, çoklu hedef, durum etkileri ve kaynak verimliliği sayesinde üstünlük sağlayabilmesi.

2\. Haritalar arası zorluk geçişi

Önceki analizlerde 1. haritanın sonu ile 2. haritanın başlangıcı arasında çok büyük zorluk düşüşü vardı. Son HP tablosu bunu giderdiğini göstermiyor.

Oyuncu ilk haritanın sonunda güçlü bir savunma oluşturmuşken ikinci haritada uzun süre tehdit hissetmiyorsa, 90 dalgalık koşu gereksiz uzar.

3\. Ekonomi ve meta ilerleme

Eski testlerde binlerce mana ve yüzlerce taş harcanmadan kalıyordu. Can eğrisini değiştirmek bunun çözümü değil.

Kutsal Eserler, Lütuf Ağacı, yeni rün aileleri, kule gövdeleri ve mağaza seçimleri oyuncunun gücünü yalnızca artırmamalı; oynanış stratejisini değiştirmeli. Yoksa tekrar başlamak, aynı oyunu daha büyük sayılarla oynamaya dönüşür.

## Bundan sonra ne yapardım?

1. 24'ü geçici referans dengesi olarak korurdum. 22-V10'u geri dönüş noktası olarak saklardım. Tam Godot/Python testleri ve ana projeye birleşme tamamlanmadan kesin kabul vermezdim.
2. Yeni onlarca aday üretmezdim. Gerekirse mevcut botlarla üç tohumluk kısa bir kabul kontrolü yapardım; zorluk hedeflerinde büyük sapma yoksa artık sayıları kurcalamazdım.
3. 22 Kutsal Eserin tamamlanmasına, ardından Lütuf Ağacına odaklanırdım. Asıl roguelike döngüsü bunlarla oluşacak.
4. Meta ilerlemesi çalışınca tek bir kapsamlı denge turu daha yapardım: sıfır meta, kısmi meta ve tam meta oyuncularının ilk üç haritadaki ilerlemesi, kaynak kullanımı ve build çeşitliliği.

Son kararım: 24'ün yaklaşımını destekliyorum. Özellikle erken oyuna dokunmadan zorluk duvarını orta dalgalara yayma fikri yerinde. Fakat bu sürümün en optimal matematiksel denge olduğu iddiasını kabul etmiyorum; elimizdeki veriler bunu kanıtlamıyor.

Şimdi sürekli düşman HP'si değiştirmeyi bırakıp oyunun stratejik derinliğini tamamlamalıyız. RuneCraft'ın uzun ömürlü olmasını sağlayacak şey 30. dalgadaki doğru HP katsayısından çok, oyuncunun her yeni koşuda farklı ve daha güçlü bir build oluşturabilmesi olacak.


Rün crafting ödüllendirmek için ne yapabiliriz etkielsimleo örneğin elektrik sekmesiyle herkesin chill olması gibi sade craftingle ulaşılabilen etkiler guclensemi ama ozmanda tüm herşeyi trk kuleye indirgenirmi acaba 2. Haritada belki bir alttan başlayabilir çok düşüs olmasın  artefactlar kullanman gerekek runu belirleyecek örneğin buxu glesifirn artefact alırsan. Uz rün eğilimi gostermek zorunlu olacak gibi ama hala aklımda rogulike döngüsü çeşitliliğini verebilcezmi.sen bir düşünce deneyi ile bahsettiğimiz.konuslaei.oynucu gibi düşün sence sağlıyor mu


Bence RuneCraft'ın en kritik tasarım sorusuna geldik: Oyuncunun güçlü hissetmesini sağlarken, her koşuda aynı en güçlü kombinasyonu kurmasını nasıl engelleyeceğiz?

Şu ana kadar tasarladığımız sistemlere baktığımda potansiyel oldukça yüksek. Ama mevcut hâliyle her koşunun gerçekten farklı oynanacağını söyleyemiyorum. Bunun için yalnızca daha fazla rün, eser veya harita eklemek yeterli değil.

Ben olsam crafting'i kesinlikle güçlendirirdim. Fakat tek kuleye daha fazla hasar yığmayı değil, farklı mekaniklerin birlikte çalışmasını ödüllendirirdim.

## 1. Elektrik sekmesi + Chill örneği üzerinden düşünelim

[迷失混沌王国：永恒之骰/Lost in Random: The Eternal Die – 皮玩部落](https://images.openai.com/static-rsc-4/pDlcPo3CVfbf-X7abfLquy_Jt_-5Eqck-woEK1HL9FoxDzgwy_z1eJpxQzA_GW-IXP3nxR4ImQGLtq-iN-BBFzLNBsdIOUrKEFdiDoMhVvo-385fV60CHoMO5MgBnjAywSLPHDmi5K3M3vGjaBcyV0dtgv3MNTuPJ3VLgET4aZw?purpose=inline)

Elektrik · Sekme

[Unity Game VFX - Ice Skill Collection by EricWang - Jinxxy](https://images.openai.com/static-rsc-4/OUeAWlwF8xRhFpXRIJZItp1CMyFJB5pyTa7ZqEWVgu8-8FE7euqnu1MVX4eF54ZYee7Jr5CMlnvBv3loJB9WUdfq0hCVpHkR76T7gu4IrollhJdEVYOH9Xv9AXo1_TbD_AubQJkkpQcGhTjNBMHfvNw9zTOsJ1Zjlv2jHcCPEGI?purpose=inline)

Buz · Chill

[Download & Play Tesla TD：Tower Defense on PC & Mac (Emulator)](https://images.openai.com/static-rsc-4/4zvwhQ5a1XRmUdW-DKpaVl2fOe43nZ-VjaCQPEpg9ylY2nWTkmYdpaKTEvnCzgoSu8u2qwxNYsRInMZJr7WzXTEuO5l7I3xyJqpaXhzIKY3ALZpGNLK0dgFB-xNW8cIpeYHo3g2U0AGkh0tXkWaadSruaoo3jWuJANOCzYtbk1o?purpose=inline)

Zincirleme yavaşlatma

Önerilen mekanik etkileşim — mevcut crafting sisteminde her sekmeye Chill taşındığı ayrıca doğrulanmalı.

Diyelim ki elektrik rünümüzün sekme yeteneğine Buz rününün Chill etkisini aşıladık. Elektrik 5 düşmana sekince her biri yavaşlıyor.

Bu çok tatmin edici. Oyuncu kendi büyüsünü icat etmiş gibi hisseder. Hatta crafting sistemimizin asıl satış noktası tam olarak bu olabilir.

Ancak aynı kule hem bütün düşmanları yavaşlatıyor, hem zehirliyor, hem yakıyor, hem de öldürüyorsa diğer kulelere ihtiyaç kalmaz.

Bunu çözmek için üç ayrı güç tipi düşünürdüm:

| Güç tipi          | Derin crafting ne kazandırsın?                             |
| ----------------- | ---------------------------------------------------------- |
| Hasar             | Derinleştikçe azalan ek hasar                              |
| Yayılım           | Yeni hedefler, alanlar, sekmeler                           |
| Mekanik etkileşim | Chill, yanma, itme, parçalanma, çağırma gibi yeni sonuçlar |

En çok büyümesi gereken üçüncüsü.

Örneğin Elektrik + Buz kulesi 8 düşmanı yavaşlatabilsin. Fakat hepsini aynı anda öldürmesi şart değil.

İkinci bir Taş kulesi, Chill taşıyan düşmanlara parçalama etkisi uygulasın. Üçüncü bir kule de yavaşlatmanın az etkilediği boss'u hedeflesin.

Böylece oyuncu tek bir efsanevi kule oluşturmak yerine, birbiriyle çalışan kulelerden oluşan bir savunma sistemi kurmuş olur.

Bir kuleye her şeyin aşılanmasını yapay biçimde yasaklamazdım. Zaten önceki kararımız doğrultusunda derin dalların doğrudan hasar katkısı azalıyor. Buna, tekrar uygulanan kontrol etkilerinin azalan getirisi ve mekanik bazlı tetik sınırları eklenebilir. Ama yeni kombinasyonların görsel ve mekanik sonuçları güçlü kalmalı.

Bence en iyi sonuç, tek bir aşırı geliştirilmiş kulenin de oynanabilir olması, fakat iyi tasarlanmış 3–4 kulelik bir ağın karma düşman ordularına karşı daha güvenilir olmasıdır.

## 2. Üç farklı koşuyu oyuncu gibi hayal edelim

Burada henüz uygulanmamış etkileşimleri de bilinçli olarak kullanacağım. Amacım mevcut sistemin hangi noktalarda eğlenceli, hangi noktalarda tekrar eden bir deneyime dönüşebileceğini görmek.

[Crystal Guardians TD on Steam](https://images.openai.com/static-rsc-4/yD6Y1TF3-cpRZIGfX4CabzZiqM7G5Ytr9Qs5BtKTrDPcrlrljaWXXUIjnxtwHS1JFNyvRsonmxGhYnkftApXsm5TdJe7ki5YZMmYGBQu5MmcTRqJrAU0dIgoDW4P5oXziGXQjTZaFF9bxmIxXhiPkDmgn9WqpCuiRsEKKkp85jw?purpose=inline)

Koşu A — Buz Fırtınası

Elektrikle başlıyorum. İlk boss'tan durum etkilerini uzatan Uzun Soluk eserini seçiyorum. Buz rünlerine yönelip sekme + Chill kombinasyonunu oluşturuyorum.

İlk haritada kalabalıkları rahatlıkla durduruyorum. İkinci haritada kontrol etkilerine daha dayanıklı düşmanlar geliyor. Artık Taş ile parçalama veya yüksek tek hedef hasarı gerekiyor.

Oynanış kimliği: Kalabalıkları kontrol et, ardından bitir.

[От абстрактной идеи к готовой механике: как гейм-дизайнеру составить ТЗ для программиста / Хабр](https://images.openai.com/static-rsc-4/pYgnpOfZW8fMsvsrdl6XNoYnNLb9LCXmPSAWKH3G1d-HiN2yaFe2I8UUji2iPyp3h9m0AyfEHsvR7ldETAMUzSxjkx3dCQKuZVZDBpwgGv_nVcAhq3DRkihW3iSUVgHIsk4njSX4ijC8q9urdTlp-_8nbsIMvajGZ51Ur49TAfE?purpose=inline)

Koşu B — Zehirli Topraklar

Ateş izi ve zehirli alanlar oluşturan bir build kuruyorum. Eserlerim alan etkilerini güçlendirmeye yöneliyor. Su ile düşmanları alanların içine geri itme fikrini deniyorum.

Kalabalık düşmanlara karşı harikayım ama hızlı düşmanlar alanlarımda yeterince kalmadan geçebiliyor. Savunmayı daha geriye kurmak, yavaşlatma eklemek veya yeni alanlar oluşturmak zorundayım.

Oynanış kimliği: Haritanın tehlikeli bölgelerini yönet.

[Bukkbeek - Godot Developer & 3D Game Artist](https://images.openai.com/static-rsc-4/JQ5phL-nKnO71glJR-TzPcNQHRJG7yaR8ZsYLY57-VBvUbLBqR0ijD6kgVKDYHwo3mbxwP-bVaFQLUQiYlWiQOC-_QhPQSotvO0GLTLaORe2B_TZHErr66eOlYFLwLY_1N2vMrYIQbPqj657vHVnKckNMX_I-tGRxNTTTBeXkEo?purpose=inline)

Koşu C — Çağırma Ordusu

Golem ve Kovan rünlerine yöneliyorum. Eser seçimlerim çağırılan birimleri ve ölüm sonrası tetiklenen etkileri destekliyor.

Çok sayıda küçük düşmanı yönetebiliyorum. Ancak güçlü boss karşısında ordum yeterli hasarı çıkaramıyor. Bu sefer yüksek tek hedef hasarı sağlayan ayrı bir kuleye yatırım yapıyorum.

Oynanış kimliği: Savaş alanında birimler ve tetik zincirleri yönet.

Bu üç koşunun farklı görünmesi kolay. Gerçekten farklı hissettirmesi ise zor.

Çünkü üçünde de sonunda en iyi strateji, tek bir G5 rün oluşturup bütün güçlü etkileri ona aşılamak olursa, sadece animasyonları değişmiş aynı oyunu oynarım.

Esas istediğim, farklı build'lerin oyuncuya farklı kararlar aldırması. Buz oynarken hangi düşmanı önce yavaşlatacağımı, alan oynarken hangi yolu kontrol edeceğimi, çağırma oynarken ordumu nasıl destekleyeceğimi düşünmeliyim.

## 3. Kutsal Eserler oyuncuyu bir yöne itmeli mi?

Evet. Hatta koşuların kimliğini belirleyen ana sistemlerden biri olmalı. Ama oyuncuyu tamamen kilitlememeli.

Mevcut planda 22 eser var, 8 yuva bulunuyor. İlk başta Legendary eserlerin çıkma ihtimali sıfır ve dağılım Common ağırlıklı.

Bu durumda erken gelen eserlerin çoğu yalnızca küçük ekonomik veya sayısal avantajlar verirse, oyuncu çok geç bir noktaya kadar nasıl bir build kuracağını bilemeyecek.

Şöyle bir seçim sistemi daha iyi olur:

ÖRNEK — İLK BOSS ÖDÜLÜ

Buz odağı

Chill etkilerini geliştir.

Yeni yön

Yanma ve alan etkilerine geç.

Esnek seçim

Ekonomiyi güçlendir, kararını ertele.

Mevcut eserleri değiştiren kesin bir tasarım değil; üç teklifin nasıl farklı yönler sunabileceğinin örneği.

Benim teklifim, önemli eser ödüllerinde üç farklı seçeneğin olmasını sağlamak: mevcut build'i güçlendiren, başka bir build'e geçiş sağlayan ve herhangi bir build'e uyabilen seçenek.

Bir buz eseri aldığımda buzla oynamak gerçekten çok cazip olmalı. Fakat elektrik sekmesine buz etkisi aşılayarak da aynı eserden yararlanabilmeliyim. Böylece sadece Buz kulesi değil, Chill mekaniği üzerinden ilerleyen bir build yaratabilirim.

Bu önemli bir ayrım. Eserler sadece rün ailesini değil, oynanış mekaniğini de desteklemeli.

Ayrıca buz eseri aldıktan sonra mağazanın bana buz rününe ulaşma konusunda makul bir fırsat vermesi gerekir. Aksi takdirde eser seçimim stratejik bir karar değil, şans tuzağı olur.

## 4. İkinci haritadaki zorluk düşüşü

Senin bir alt seviyeden başlama fikrine katılıyorum. Üstelik bunu biyom değişiminin doğal bir parçası yapabiliriz.

Örnek tehdit eğrisi

04080120160H1 D25H1 D29H1 BossH2 D1H2 D5H2 D10

Sayılar öneri amaçlı göreli tehdit puanlarıdır; simülasyon verisi değildir.

Birinci haritanın son boss'u özel bir güç zirvesi. İkinci haritanın ilk normal dalgasının bundan daha kolay olması doğal.

Bence ikinci haritaya geçince kulelerimizi, rünlerimizi ve eserlerimizi korumalıyız. İlk birkaç dalga yeni biyomu öğrenme ve build'i düzenleme fırsatı sunmalı. Ancak ilk kampın sonunda zorluk yeniden yükselmeli.

Sadece düşman HP'sini büyütmek de istemiyorum. İkinci haritada farklı düşman davranışları mevcut build'imin zayıflıklarını ortaya çıkarmalı. Bu şekilde oyuncu sıfırdan başlamadan yeniden strateji üretir.

## 5. Peki roguelike çeşitliliği gerçekten oluşuyor mu?

Şu anda temelleri oluşuyor, fakat yeterli olduğunu düşünmüyorum.

Özellikle üç risk görüyorum.

Birincisi, rün derecelerinin mekanik etkileşimleri ezmesi. Önceki kör oyuncu testinde G4 Işık kullanan bir Focus kulesi ana hasarın büyük kısmını taşımıştı; bazı diğer kuleler neredeyse hiç katkı sağlayamamıştı. Eğer basit derece yükseltmek her zaman derin crafting'den daha verimliyse, karmaşık sistemimiz kullanılmayacak.

İkincisi, çok güçlü bir kombinasyonun evrensel çözüm olması. Elektrik sekmesi + Chill gerçekten bütün düşmanları sürekli kontrol edebiliyorsa, neden başka build seçeyim? Bazı düşmanların kontrol direnci, bazı boss'ların tek hedef baskısı, bazılarının ise alan veya çoklu hedef gerektirmesi lazım. Tam bağışıklıklar yerine farklı build'lerin avantajlarını değiştiren karşılaşmaları tercih ederim.

Üçüncüsü, haritaların tekrar oynandığında aynı kararları üretmesi. Üç biyom yeterli olabilir. Fakat aynı kamplar, aynı tehditler, aynı ödül akışı ve aynı ilerleme tekrar ederse üç biyom bir süre sonra tek bir uzun haritaya dönüşür. Sis altındaki keşifler, yapılar, tüccarlar, düşman kompozisyonları ve önemli ödül seçimleri koşular arasında farklılaşmalı.

Bir düşünce deneyi daha: Oyunu 20 kez bitirmiş biri olsaydım, 21. koşuya hangi nedenle başlardım?

Yeni bir rün ailesini açmış olmam tek başına yeterli değil. O rünün başka bir aileyle daha önce düşünmediğim bir etkileşim yaratacağını bilmem, farklı eserlerle yeni bir build hayal edebilmem ve karşılaşacağım haritanın bu build'i gerçekten sınayacağını hissetmem gerekir.

Bence oyuncuyu tutacak döngü şu:

Yeni koşu

Başlangıç seçenekleri ve keşifler

Build keşfi

Rün + crafting + eser sinerjisi

Yeni problem

Farklı düşmanlar ve biyom koşulları

Uyum sağla veya kaybet

Yeni mekanikleri öğren ve Lütuf Ağacı'nda seçenek aç

Sonraki koşuda farklı bir strateji dene

## Ne yapmamızı öneriyorum?

Önce yeni içerik miktarını artırmak yerine mevcut mekaniklerden 4–6 farklı, gerçekten çalışabilen build ailesi çıkarmaya odaklanırdım.

Her birini aynı düşman kompozisyonlarında test ederdim. Tek bir G5 kule, birkaç basit kule ve derin crafting ile birbirini destekleyen kuleler arasında karşılaştırma yapardım. Bir build her koşulda diğerlerinden üstünse onu dengelememiz gerekir; ama her build farklı durumlarda güçleniyorsa doğru yöndeyiz.

Ardından eser seçimlerinin bu build'leri ne kadar sık ve güvenilir biçimde oluşturabildiğini incelerdim. Lütuf Ağacı bu çeşitliliği genişletmeli; yalnızca oyuncunun sayısal gücünü artırmamalı.

Sonuç: RuneCraft'ın en güçlü fikri üç harita veya 22 kutsal eser değil. Oyuncunun bir rünü başka bir rüne aşılayıp kendi savaş mekaniğini oluşturabilmesi. Bunu oyunun merkezi yapıp eserleri ve haritaları bu mekanikleri destekleyecek şekilde tasarlarsak, üç biyomla da ciddi tekrar oynanabilirlik sağlayabiliriz.

Ama bu etkileşimlerin çoğu yalnızca daha yüksek DPS üretiyorsa, bütün içeriği eklesek bile bir süre sonra aynı build'e geri döneriz. Bence bir sonraki büyük tasarım çalışmasının odağı tam olarak bu ayrım olmalı.

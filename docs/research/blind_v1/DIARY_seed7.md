# Kör oyuncu günlüğü — seed 7, tr

## Tur 0 (başlangıç gözlemi)
- Harita 1, Kamp 1, Dalga 1 yaklaşıyor, kalede 20/20 can, 48? hayır 80 mana, mana hızı 2.5, 18 taş, geri sayım 20 sn, karar: build (yapı evresi).
- Mesaj: "1. dalga yaklaşıyor — tüccardan kule al ve rün tak. Sağ tıkla keşif ışığını gönder; uçuş karo başına 2 mana harcar."
- Mağazada sadece rünler görünüyor: çoğu 40 mana (ateş/buz/elektrik/zehir/su/taş/ışık/kan/mana), meteor/volkan/golem/kovan 60 mana. Rün açıklamaları derece (G1..G5) ve kilitli yetenekleri söylüyor.
- Tüccar: "Kale Tüccarı" id=castle, join_price 24, joined=true ama "Katıldı" yazıyor — gerçekten katıldım mı, 24 ne birimi (taş mı mana mı?) anlaşılmıyor. Teklif listesi boş.
- Yapılar (structures): boş liste. Paket/seçim ekranı yok.
- Kule sınıfları: sharpshooter, volley, siege, nova, focus, trapper — fiyat/hasar/menzil hiçbir yerde yazmıyor. Bu bir kafa karışıklığı: kör oyuncu olarak hangi sınıfı seçeceğimi bilmiyorum.
- Yol hücreleri ve inşa edilebilir hücreler gözlemde var ama hangi hücrenin yol üstü olduğunu, kule menzilini ve düşman giriş/çıkışını gösteren bir metin yok. Harita görsel olarak bende yok, sadece koordinat listesi.
- Keyword sözlüğü (Alt) var: Aşı, Donör, Taşıyıcı, Pasif vb. tanımlı — iyi, ama hangi rünlerin birleşebileceği / graft'in ne işe yaradığı pratikte belirsiz.
- Karar: Önce tek kule (sharpshooter — ismi bana "keskin nişancı" çağrıştırıyor, uzun menzil varsayımı) alıp fiyatını öğrenmek. Sonra yol kenarına yakın bir hücreye kurup rün takacağım. 80 mana ile sınırlı bütçe — bir kule + bir rün (40) planlıyorum.
- Anlamadıklarım: kule fiyatı hangi para birimi, kule menzili, scout (keşif ışığı) ne açıyor, yapı/tüccar ne zaman çıkacak.

## Tur 1 — buy_tower sharpshooter
- 8 taş gitti (18→10), mana değişmedi. Kule gövdesi doğrudan yere değil, cephaneliğe (armory slot 0) düştü. Tooltip: "Sıradan Uzakgöz Gövdesi", socket_slots: 0 yazıyordu — ama sonradan rün takabildim, bu çelişki kafa karıştırıcı.
- Sınıf açıklaması: "Tek hedef · hız ×1.25, menzil +1.5".

## Tur 2 — build [21,6]
- Yol köşesine (20,6) komşu hücreye kurdum. Kule: menzil 5.5 karo, id=0, sell_refund=4 taş, DPS 0.0 (rönsüz). Kendi vuruşu yok gibi; hasar ründen geliyor.

## Tur 3 — buy_rune electric (40 mana)
- Mana 80→40. En güçlü tek vuruş (8 elektrik) diye seçtim. G2'de Sekme açılacak.

## Tur 4 — socket tower 0, inventory 0
- Başarılı. Ama DPS hâlâ 0.0 — saldırı hızı/gerçek DPS gösterilmediği için rünün saniyedeki katkısını tahmin edemiyorum. Bu eksik bilgi önemli.

## Karar
- Dalga 1'i speed 3 ile başlatıp sonucu ölçeceğim: kaç düşman, kaç sızıntı, kaç kill. 40 mana ve 10 taş yedekte; ikinci kuleyi dalga sonucuna göre alacağım.

## Tur 5 — speed 3 + start_wave (grup gönderim)
- **Ret:** speed reddedildi: "Teklif kullanılamıyor." (genel/geçersiz gerekçe; yapı evresinde hız değiştirilemiyor olabilir ama metin bunu söylemiyor). İlk işlem ret olunca start_wave `not_applied` — grup gönderimde tek ret hepsini durduruyor.
- Mağaza bu turda kuleleri de listelemeye başladı: hepsi 10 taş. Ama ilk kule alımım 8 taş çekti — fiyat tutarsızlığı/yazım farkı not edildi. Elektrik rünü fiyatı 40→43 değişti (dalgalı fiyat?).
- Sınıflar öğrenildi: volley "En fazla 3 hedef · güç ×0.5", siege "Alan r0.6, ×0.4 · hız ×0.55, güç ×1.8", nova "En fazla 8 hedef · menzil ×0.6, güç ×0.45", focus "Işın · 3s boyunca güç 0.4→1.4, hız ×2.5", trapper "Yol tuzakları · en fazla 3".

## Tur 6 — start_wave (tek başına)
- **Dalga 1: 18 düşman, 4 kill, 14 sızıntı, kale 20→6.** Kule toplam 28.8 hasar yaptı (≈3-4 isabet). Tek elektrik G1 kulesi dalga için çok zayıf — ya çok kule, ya rün yükseltme (combine) şart. Düşman canı/kaçak başına hasar bilgisi gözlemde yok.
- Ödül: mana 40→261 (mesaj: "1. dalga temizlendi: +72.0 mana" — kalanı kill geliri sanırım), taş 10→14 (+4).
- **Karar:** Kale 6 canla dalga 2'yi kaldıramaz. Taş 14 → bir kule daha (volley: sürüye karşı 3 hedef), taş rünü (18 hasar, en yüksek tek vuruş), ve elektrikleri birleştirip G2 denemesi yapacağım. Combine'ın nasıl çalıştığını bilmiyorum — deneme amaçlı.

## Tur 7 — buy_tower volley
- **Sunucu hatası:** `{"type":"buy_tower","class":"volley"}` gönderdiğimde `PLAY_TURN_ERROR: Server is not running` — sunucu dalga 1 sonrası, stop dosyası olmadan, rc=-15 ile ölmüştü. Aynı `--serve --out` komutuyla yeniden başlattım; kayıt aynen geri geldi (kale 6, mana 261, taş 14, dalga 1 sonucu korunmuş). Yani yeniden başlatma güvenli ama sunucunun kendiliğinden ölmesi oyuncuyu durduruyor.
- Volley kulesi 10 taş çekti (14→4). İlk kule 8 taş çekmişti — fiyat tutarsızlığı/yazım hatası, not edildi.

## Tur 8 — build volley [19,5]
- Yol köşesinden önceki dik yola bakan hücreye kurdum. Volley: menzil 4.0, sell_refund 5.
- Bu arada kule 0'ın DPS'i dalga sonrası 2.33 olarak görünmeye başladı (önceden 0.0). DPS dalga sonrası güncelleniyor gibi; dalga öncesi 0 göstermesi yanıltıcı.

## Tur 9-10 — buy stone rune + socket (kule 1)
- Taş G1: "Ağır darbe 18 fiziksel". Socket başarılı.

## Tur 11-13 — combine denemesi (elektrik)
- 2× Elektrik G1 aldım (40 + 43 mana — ikinci alış pahalıydı; aynı rünü üst üste almak fiyatı artırıyor olabilir, ya da fiyat zamanla değişiyor).
- `combine a:0 b:1` başarılı: mesaj "Elektrik G2 dövüldü." Hasar 8→21.6, yeni yetenek: Sekme (2 ek hedef, ×0.7). Combine ücreti 10 mana.
- **Combine = aynı rünün iki kopyasını birleştirip derece atlama.** Bu, rün sayfasında yazmıyordu; ancak deneme ile öğrendim. (13. tur için not: öğreticisiz, gizli bir sistem.)

## Tur 14-15 — unsocket kule 0, socket G2
- G1 envantere döndü, G2 takıldı. Elde 1× Elektrik G1 yedek kaldı.

## Tur 16 — scout [24,4]
- ~6 mana çekti (128→122), hücre sayısı 126→127 arttı (tek hücre açtı), yapı/POI çıkmadı. Keşif ışığı çok pahalı ve yavaş: haritayı açmak için sürekli scout şart gibi görünüyor ama mana bütçesi buna yetmez. İstisna: belki yapı hücreleri scout ile açılınca görünür.

## Karar
- Taş rününü de G2 yapacağım (2 taş al, combine, takas). Sonra dalga 2.
- (Günlük geriye dönük tamamlandı; detaylar sonraki turlar.)

## Tur 17-19 — Taş G2
- 2× Taş G1 aldım (43 + 47 mana — aynı rünü üst üste almak fiyatı artırıyor: 40→43→47).
- Combine: "Taş G2 dövüldü." Hasar 18→48.6 (yine ×2.7), Zırh aşındırma açıldı. Ücret 10 mana. Kule 1'e taktım.

## Tur 20 — start_wave (dalga 2)
- **23 kill, 0 sızıntı.** Kule 0: 80.4 hasar, kule 1: 118.0 hasar. Sekme 14 tetiklendi. G2'ler oyunu değiştirdi. Mana 376, taş 27.
- Kule fiyatı 10→12 taşa yükseldi. Rün fiyatları dalgalı (elektrik/taş 43).

## Tur 21-27 — Elektrik G3 denemesi
- 2× Elektrik G1 (43+47), combine→G2 (10 mana), kule 0'dan G2'yi çıkarıp iki G2'yi birleştirdim: **"Elektrik G3 dövüldü."** Hasar 21.6→58.4 (yine ×2.7), Sekme 3 hedef. Combine ücreti G1→G2: 10, G2→G3: 20 mana.
- G3'ü kule 0'a taktım. Sonuç: her derece ×2.7 hasar — combine sistemi oyunun ana yükseltme yolu, ama hiçbir yerde yazmıyor.

## Tur 28-33 — Siege + Nova kuleleri
- Siege 12 taş, Nova 12 taş (toplam 24, taş 27→1). Siege [21,5] (menzil 4.0), Nova [22,6] (menzil 2.4 — çok kısa).
- Siege'e Taş G1, Nova'ya yedek Taş G1 taktım. Taş rünü 43 manaya aldım.

## Tur 34 — start_wave (dalga 3)
- **28 kill, 0 sızıntı.** Ama **kule 2 (siege) ve kule 3 (nova) 0 hasar yaptı**, kule 0 tek başına 356 hasar. Ya G3 zincir her şeyi menziline girmeden bitiriyor, ya yeni kuleler ilk dalgalarında çalışmıyor — ayırt edemiyorum, not edildi.
- Mana 636, taş 41. Kule fiyatı 17 taşa çıktı (fiyatlar hızla artıyor).

## Tur 35-38 — Crafting/Graft denemesi
- `craft_base` yedek Elektrik G1'i baz yaptı (fee 0, preview "8 elektrik hasarı").
- Ateş G1 alıp `graft ability:electric_hit inventory:0 pick:fire_hit`: başarılı, fee 20 mana. Preview: "Ateş isabeti: 2,4 ateş hasarı verir" (donör hasarının %80'i gibi).
- `craft`: "Üretildi — sonuç rün çantanda." Aşılı Elektrik G1 çantada (8 elektrik + her isabette 2.4 ateş). **Graft/craft çalışıyor ama G1 aşılı rün, G3 rünün yanında zayıf; neden/nasıl kullanılacağı oyunda anlatılmıyor.**
- Aşılı rünü Nova'ya (kule 3) taktım.

## Tur 39-42 — Scout keşfi
- Scout her seferinde ~20-30 hücre açıyor, 6-14 mana çekiyor. 223 hücreye çıktım: **yolun devamı açıldı** — yol (20,6) köşesinden batıya (14,6), sonra güneye (14,9) kıvrılıyor; kale o tarafta olmalı. Bunu keşfetmeden önce son segmenti göremiyordum.
- **Yapı (structures) ve tüccar teklifi (offers) hâlâ boş.** POI listesi boş, `interact_poi` kullanamıyorum (poi=[]).

## Karar
- Volley'i (kule 1) G3 yapacağım, siege'e G2 vereceğim. Taş 41 ile bir kule daha alıp güney kıvrımına ([15,7] civarı) kurmayı düşünüyorum — sızıntıları yakalamak için.

## Tur 43-52 — Taş G3 (volley) + Focus + Trapper
- Taş G3: 131.5 hasar, Zırh aşındırma %12, Taş parçaları (2 parça %50). Volley'e taktım.
- Focus kulesi [16,8] (güney), Trapper [18,5]. Focus'a Işık G1, Trapper'a Buz G1 taktım. Kuleler: 6 kule oldu.

## Tur 53 — Dalga 4
- 33 kill 0 sızıntı. Focus 202 hasar (güney spawn'ı tutuyor), Trapper 2.3 (buz G1 çok zayıf), **Siege ve Nova yine 0 hasar**. Kule fiyatı 17→24.

## Tur 54-58 — Tüccar denemesi + scout
- `join_merchant castle` reddedildi: "Önce bu tüccarı keşfet." — halbuki tüccar listesinde joined=true. 4 farklı yere scout attım (güneybatı dahil) ama tüccar teklifi yine boş. Keşif edilemeyen tüccar = ölü sistem gibi duruyor.

## Tur 59 — Dalga 5 (boss)
- 42 kill 0 sızıntı. Focus Işık G2 ile 732 hasar (boss avcısı). Kamp 2'ye geçtim. Mana 1265, taş 116.

## Tur 60-70 — Focus G3, sell, 2 focus daha
- Focus G3 (Işık): 116.9 hasar, Kamaşma, Delme.
- Siege ve Nova'yı sattım: refund 6+7=13 taş, rünleri envantere döndü. Sell çalışıyor.
- 2 focus daha aldım: [17,7] (Işık G2) ve [19,7] (Işık G1). İkinci focus alımı 29 taş çekti (birincisi 24) — fiyat artışlı.

## Tur 71 — Dalga 6
- 42 kill 0 sızıntı. Focus G3 tek başına 979 hasar; kuzey kuleleri (0,1) 0 hasar — düşmanlar güneyden doğup focus'lara takılıyor, kuzey kuleleri hiç ateş edemiyor. Spawn güneyde, kale kuzeydeymiş — bunu oyun hiç söylemedi.

## Tur 72-80 — Işık G4
- 4× Işık G1 (54+59+63+69 mana — aynı rünü üst üste almak fiyatı hızla artırıyor), combine zinciriyle G4: 315.9 hasar, Delme 2 hedef, combine ücreti G3→G4: 30 mana.

## Tur 81-85 — Dalgalar 7-10
- Dalga 7: 46 kill, focus G4 tek başına 1875 hasar. Dalga 8: 52 kill. Dalga 9: 57 kill. Dalga 10 (boss): 70 kill, focus G4 4716 hasar. **Oyun çok kolaylaştı: tek kule her şeyi siliyor, diğer 5 kule neredeyse hiç ateş etmiyor.**
- Kamp 3'e geçtim. Para birikti: 4036 mana, 454 taş — harcayacak yer yok.

## Tur 86-90 — Dalgalar 11-14
- 11: 66 kill, 12: 71, 13: 76 (hepsi 0 sızıntı). Dalga 14: 82 kill ama **1 sızıntı** — kale 6→5. Düşman sayısı/hızı focus'un rampasını zorlamaya başladı.

## Tur 91 — Dalga 15 (boss) — KAYBETTİM
- 54 kill, **5 sızıntı**, kale 5→0. Mesaj: "castle_lost Kale düştü! Dalga 15." Phase: lost.
- Focus G4 5971 hasar yaptı ama boss dalgasında düşmanlar (hızlılar?) focus'un 3 saniyelik rampasını aşıp sıçtı; volley 724, sharpshooter 75 hasar yapabildi (düşmanlar kuzeye ulaştı).
- **Asıl sebep: dalga 1'de kaybettiğim 14 can hiç onarılamadı** (kale onarma mekaniği görmedim). Kale 20 olsaydı bu dalgayı da atlatırdım. Kaybettim çünkü erken oyun çok sert + kale tamiri yok + boss dalgası hızlı düşmanlar.
- Yapı/karar ekranı/paket/pasif hiç gelmedi; tüccar teklifleri hep boş kaldı; mana 8393, taş 917 yığınla kaldı — harcayamadım.
- Sunucuyu stop ile durdurdum. Rapor yazıyorum.

## Tur 17 ve sonrası — önceki kaydın yeniden oynatımı (geriye dönük kayıt)

Önceki deneme günlüğü 16. turda kesilmişti; kayıt daha fazla eylem içeriyordu. Aşağıda kayıtlı her tur, aracın journal’ı ve outbox makbuzuyla eşleştirilmiştir. Gözlem özeti sınırlıdır: makbuzlar yalnız dalga, kale, kaynak ve toplam ret sayısını tutuyor.

### Tur 17 — [{"rune":"stone","type":"buy_rune"}]
- Gördüğüm: `wave=1 castle_hp=6 mana=31.979 stones=4 kills=4 leaks=14 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 18 — [{"rune":"stone","type":"buy_rune"}]
- Gördüğüm: `wave=1 castle_hp=6 mana=21.979 stones=4 kills=4 leaks=14 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 19 — [{"a":0.0,"b":2.0,"type":"combine"}]
- Gördüğüm: `wave=1 castle_hp=6 mana=21.979 stones=4 kills=4 leaks=14 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 20 — [{"tower":1.0,"type":"unsocket"}]
- Gördüğüm: `wave=1 castle_hp=6 mana=21.979 stones=4 kills=4 leaks=14 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 21 — [{"inventory":0.0,"tower":1.0,"type":"socket"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=376.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 22 — [{"type":"start_wave"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=333.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 23 — [{"rune":"electric","type":"buy_rune"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=286.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 24 — [{"rune":"electric","type":"buy_rune"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=276.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 25 — [{"a":0.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=276.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 26 — [{"tower":0.0,"type":"unsocket"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=256.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 27 — [{"a":0.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=256.271 stones=27 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 28 — [{"inventory":0.0,"tower":0.0,"type":"socket"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=256.271 stones=15 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 29 — [{"class":"siege","type":"buy_tower"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=256.271 stones=15 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Yeni kule gövdesi alıp savunmayı genişletmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 30 — [{"armory":0.0,"cell":[21.0,5.0],"type":"build"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=256.271 stones=1 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Alınan gövdeyi yol yakınında boş hücreye yerleştirmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 31 — [{"class":"nova","type":"buy_tower"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=256.271 stones=1 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Yeni kule gövdesi alıp savunmayı genişletmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 32 — [{"armory":0.0,"cell":[22.0,6.0],"type":"build"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=213.271 stones=1 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Alınan gövdeyi yol yakınında boş hücreye yerleştirmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 33 — [{"rune":"stone","type":"buy_rune"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=213.271 stones=1 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 34 — [{"inventory":0.0,"tower":2.0,"type":"socket"}]
- Gördüğüm: `wave=2 castle_hp=6 mana=213.271 stones=1 kills=23 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 35 — [{"inventory":2.0,"tower":3.0,"type":"socket"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=636.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 36 — [{"type":"start_wave"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=636.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 37 — [{"inventory":1.0,"type":"craft_base"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=596.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Aşı masasında yeni tarif kurmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 38 — [{"rune":"fire","type":"buy_rune"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=596.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 39 — [{"ability":"electric_hit","inventory":0.0,"pick":"fire_hit","type":"graft"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=576.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Donör yeteneğini taşıyıcı rüne ekleyerek bileşik rün denemek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 40 — [{"type":"craft"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=576.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Kurulan tarifi üretip sonucu sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 41 — [{"tower":3.0,"type":"unsocket"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=576.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 42 — [{"inventory":0.0,"tower":3.0,"type":"socket"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=570.521 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 43 — [{"cell":[28.0,4.0],"type":"scout"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=562.041 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 44 — [{"cell":[24.0,8.0],"type":"scout"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=549.958 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 45 — [{"cell":[16.0,9.0],"type":"scout"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=535.734 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 46 — [{"cell":[13.0,0.0],"type":"scout"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=492.734 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 47 — [{"rune":"stone","type":"buy_rune"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=482.734 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 48 — [{"a":0.0,"b":1.0,"type":"combine"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=482.734 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 49 — [{"tower":1.0,"type":"unsocket"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=462.734 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 50 — [{"a":0.0,"b":1.0,"type":"combine"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=462.734 stones=41 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 51 — [{"inventory":0.0,"tower":1.0,"type":"socket"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=462.734 stones=24 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 52 — [{"class":"focus","type":"buy_tower"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=462.734 stones=24 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Yeni kule gövdesi alıp savunmayı genişletmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 53 — [{"armory":0.0,"cell":[16.0,8.0],"type":"build"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=462.734 stones=4 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Alınan gövdeyi yol yakınında boş hücreye yerleştirmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 54 — [{"class":"trapper","type":"buy_tower"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=462.734 stones=4 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Yeni kule gövdesi alıp savunmayı genişletmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 55 — [{"armory":0.0,"cell":[18.0,5.0],"type":"build"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=422.734 stones=4 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Alınan gövdeyi yol yakınında boş hücreye yerleştirmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 56 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=422.734 stones=4 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 57 — [{"inventory":0.0,"tower":4.0,"type":"socket"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=382.734 stones=4 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 58 — [{"rune":"ice","type":"buy_rune"}]
- Gördüğüm: `wave=3 castle_hp=6 mana=382.734 stones=4 kills=28 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 59 — [{"inventory":0.0,"tower":5.0,"type":"socket"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=838.192 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 60 — [{"type":"start_wave"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=798.192 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 61 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=755.192 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 62 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=745.192 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 63 — [{"a":0.0,"b":1.0,"type":"combine"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=745.192 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 64 — [{"tower":4.0,"type":"unsocket"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=745.192 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 65 — [{"inventory":0.0,"tower":4.0,"type":"socket"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=745.192 stones=49 kills=33 leaks=0 refused=1`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Makbuz ret sayısını veriyor, fakat bu eylemin ayrıntılı ret metni geçmiş kayıtta yok.

### Tur 66 — [{"merchant":"castle","type":"join_merchant"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=731.623 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Tüccar erişimini açıp teklif olup olmadığını görmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 67 — [{"cell":[12.0,9.0],"type":"scout"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=729.503 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 68 — [{"cell":[13.0,10.0],"type":"scout"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=724.125 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 69 — [{"cell":[11.0,7.0],"type":"scout"}]
- Gördüğüm: `wave=4 castle_hp=6 mana=710.008 stones=49 kills=33 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 70 — [{"cell":[19.0,2.0],"type":"scout"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1265.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Keşif ışığıyla haritanın görünmeyen kısmını açmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 71 — [{"type":"start_wave"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1222.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 72 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1175.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 73 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1125.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 74 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1071.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 75 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1061.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 76 — [{"a":0.0,"b":1.0,"type":"combine"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1051.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 77 — [{"a":2.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1051.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 78 — [{"tower":4.0,"type":"unsocket"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 79 — [{"a":0.0,"b":1.0,"type":"combine"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=116 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 80 — [{"inventory":0.0,"tower":4.0,"type":"socket"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=122 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 81 — [{"tower":2.0,"type":"sell"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=129 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kullanılmayan kuleyi satıp kaynak ve alan kazanmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 82 — [{"tower":3.0,"type":"sell"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=105 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kullanılmayan kuleyi satıp kaynak ve alan kazanmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 83 — [{"class":"focus","type":"buy_tower"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=105 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Yeni kule gövdesi alıp savunmayı genişletmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 84 — [{"armory":0.0,"cell":[17.0,7.0],"type":"build"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=76 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Alınan gövdeyi yol yakınında boş hücreye yerleştirmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 85 — [{"class":"focus","type":"buy_tower"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=76 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Yeni kule gövdesi alıp savunmayı genişletmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 86 — [{"armory":0.0,"cell":[19.0,7.0],"type":"build"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=76 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Alınan gövdeyi yol yakınında boş hücreye yerleştirmek.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 87 — [{"inventory":2.0,"tower":6.0,"type":"socket"}]
- Gördüğüm: `wave=5 castle_hp=6 mana=1031.049 stones=76 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 88 — [{"inventory":4.0,"tower":7.0,"type":"socket"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1609.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 89 — [{"type":"start_wave"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1562.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 90 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1512.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 91 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1502.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 92 — [{"a":2.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1502.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 93 — [{"tower":6.0,"type":"unsocket"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1482.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 94 — [{"a":2.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1482.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 95 — [{"inventory":2.0,"tower":6.0,"type":"socket"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1428.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 96 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1369.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 97 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1306.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 98 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1237.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 99 — [{"rune":"light","type":"buy_rune"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1227.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Kuleye hasar/etki sağlayacak rün almak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 100 — [{"a":2.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1217.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 101 — [{"a":4.0,"b":5.0,"type":"combine"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1197.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 102 — [{"a":2.0,"b":4.0,"type":"combine"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1197.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 103 — [{"tower":4.0,"type":"unsocket"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1167.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: Daha yüksek dereceli rünü takabilmek için mevcut yuvayı boşaltmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 104 — [{"a":2.0,"b":3.0,"type":"combine"}]
- Gördüğüm: `wave=6 castle_hp=6 mana=1167.633 stones=134 kills=42 leaks=0 refused=0`.
- Kararım ve nedenim: İki rünü birleştirerek derecesini ve açılan yetenekleri artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 105 — [{"inventory":2.0,"tower":4.0,"type":"socket"}]
- Gördüğüm: `wave=7 castle_hp=6 mana=1780.674 stones=198 kills=46 leaks=0 refused=0`.
- Kararım ve nedenim: Rünü kuleye takıp savaş gücünü artırmak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 106 — [{"type":"start_wave"}]
- Gördüğüm: `wave=8 castle_hp=6 mana=2452.758 stones=270 kills=52 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 107 — [{"type":"start_wave"}]
- Gördüğüm: `wave=9 castle_hp=6 mana=3176.049 stones=349 kills=57 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 108 — [{"type":"start_wave"}]
- Gördüğüm: `wave=10 castle_hp=6 mana=4036.341 stones=454 kills=70 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 109 — [{"type":"start_wave"}]
- Gördüğüm: `wave=11 castle_hp=6 mana=4892.633 stones=546 kills=66 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 110 — [{"type":"start_wave"}]
- Gördüğüm: `wave=12 castle_hp=6 mana=5800.633 stones=643 kills=71 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 111 — [{"type":"start_wave"}]
- Gördüğüm: `wave=13 castle_hp=6 mana=6762.133 stones=747 kills=76 leaks=0 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 112 — [{"type":"start_wave"}]
- Gördüğüm: `wave=14 castle_hp=5 mana=7791.258 stones=863 kills=82 leaks=1 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

### Tur 113 — [{"type":"start_wave"}]
- Gördüğüm: `wave=15 castle_hp=0 mana=8393.758 stones=917 kills=54 leaks=5 refused=0`.
- Kararım ve nedenim: Hazırlanan savunmayı yeni dalgada sınamak.
- Anlamadığım: Bu tur için makbuzda yeni bir ret veya ek açıklama yok.

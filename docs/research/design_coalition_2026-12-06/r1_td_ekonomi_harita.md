<!-- td_ekonomi_harita · opencode/deepseek-v4.1-flash-free -->
Önce gerçekleri doğrulayayım — dosyaları okuyup ölçümleri kendim göreceğim.
# RuneCraft — Oynanış Tasarımı Koalisyonu, Tur 1 (bağımsız pozisyon)

> Not: Bu klasörde `GEMINI_CHAT.txt` ve `playlogs/` yok; ölçümler `tests/artifacts/playlogs/` altındaki üç koşu raporundan ve `docs/research/balance_playtest_2026-12-06.md`den doğrulandı. Aşağıdaki her sayı ya dosyadan ya da o raporlardan.

---

## S1 — TEŞHİS: en önemli 6 sorun (önem sırasıyla)

### 1. Ateş eden kule sayısı 1–3; oyun "savunma" değil "yol tahmin etme" oyunu
- **Kanıt:** `data/rune_mechanics_v1.json:20` menzil **4 karo**; `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md:57-61` yollar arası **≥3 karo** ve ölçüm "hiçbir hücre iki ana yolu görmüyor". Playlog'da 3 kuleden 2'si her dalga **IDLE**: dalga 2 T0 IDLE, dalga 3 T1 IDLE, dalga 4 T0/T2 IDLE (`tests/artifacts/playlogs/run_2026-12-05_14-14-09_seed96332_map1.md:42-78`). Rapor da aynı: "4–6 kuleden 1–3'ü hasar veriyor" (`balance_playtest_2026-12-06.md:19`).
- **Oyuncu nasıl yaşar:** "Kuleyi nereye koyacağımı bilmiyorum; her dalga satıp öbür yola taşıyorum, sonra otomatik savaşı izliyorum." — Playlog'da tam olarak bu var: dalga 5'te `sell tid1` + `build tid3 [46,36]` (`:71`), dalga 4'te `sell tid2` + yeni kule (`:70`).

### 2. Tehdit eğri değil, iki modlu: 9 dalga film, 1 dalga sınav
- **Kanıt:** Kale 20 → dalga 3'te 15, 4'te 10, 10'da 9, 11'de 3, 12'de 1, 13'te 0 (`run_..._14-44-14...md:29,56,70,172,193,214,234`). Boss dışı dalgalarda "hasar ≈ dalganın tüm canı", yani hiçbir şey kaçmıyor (`balance_playtest:16`). Şampiyon kaçışı tek başına **4/6/8/10 kale HP** = %20–50 (`data/camps_v2.json:263-291`). Bot ölümlerinin **%85,4'ü W10–13** (`docs/gameplay_v2/SIMULATION_RESULTS.md:155`).
- **Oyuncu nasıl yaşar:** "Dokuz dalga hiçbir şey olmuyor, sonra bir şampiyon kaçıyor ve koşu bitiyor; 10 dakikalık kararımın karşılığı yok."

### 3. Ekonomi taşıyor: para birikiyor ama alacak ilginç bir şey kalmıyor
- **Kanıt:** Koşu B, dalga 12: **810 mana / 158 taş**; kaybedildiği dalga 13: **706 mana / 181 taş** (`run_..._14-44-14...md:214,234`). Dalga temizleme = `50 + 5·n + 100` (`rune_mechanics_v1.json:639`), öldürme 6 mana (`:597`); G1 rün 40. Yani dalga başına ~4 G1 rün alınabiliyor.
- **Oyuncu nasıl yaşar:** "Cüzdanım dolu, dükkânda alacak bir şey yok; para biriktiği için oyun kendiliğinden kolaylaşıyor."

### 4. Gövde çeşitliliği sahte: Sentinel tekeli
- **Kanıt:** Sentinel **common** (en ucuz), hasar **11**, `proximity` ile kaleye yakın **+%10…30** (`data/tower_bodies_v2.json:373-397`). Playlog'da 8 kulenin 7'si Sentinel, biri Hunter. Rapor: "neredeyse yalnız Sentinel gövdesi kullanılıyor" (`balance_playtest:19`).
- **Oyuncu nasıl yaşar:** "14 gövde var ama hepsi aynı hissediyor; düşünmeden Sentinel basıyorum."

### 5. 4 paralel yol yatırımı bölüyor: "4 ayrı koşu" hissi yapısal
- **Kanıt:** 4 kapı, harita başına 8/9/10 kamp, en az 3 düşman yol, biri barışçıl ve gizli (`GAMEPLAY_V2_DESIGN.md:57-71`); aynı anda ≤1→2→3 cephe (`data/camps_v2.json:323`). Yatırım yapılan yol o dalga saldırmazsa kule boşta kalıyor (S1.1).
- **Oyuncu nasıl yaşar:** "Bir yola koyduğum kule öbür dalgada hiç işe yaramıyor; aynı anda dört ayrı oyun oynuyormuşum gibi."

### 6. Kalıcı ilerleme "güç" değil "çeşitlilik + şans"; "her koşuda biraz daha ileri" hissi yok
- **Kanıt:** Lütuf ağacı yeni rün/gövde **açıyor**, güç vermiyor; Uzmanlık ağacı **84 taş / 145 KRP**, KRP boss/yapıda **şansa bağlı**, tek genel hasar taşı **+%6**; ortalama oyuncu 15 KRP'ye ~6. koşuda, tamamına ~57 koşuda ulaşıyor (`docs/research/meta_power_research_2026-12-06.md:16`). Üstelik "0/57 temizleme" **tam açılmış** hesaplarla ölçülmüş (`PROGRESSION_BALANCE.md:8`), yani duvar yeni hesap kapısı değil, **politika/denge duvarı**.
- **Oyuncu nasıl yaşar:** "Kaybediyorum, hesabımda görünür bir güç artışı yok, üstelik 3 harita × 15 dalga ~45–60 dakika sürüyor; tekrar denemek için sebep yok."

---

## S2 — HEDEF KİMLİK: "strateji yaptıran ama hardcore olmayan" tam olarak ne?

### Tanım (ölçülebilir sözleşme)
- **Koşu:** 1 biyom = **12–15 dalga = 20–25 dakika**. 3 biyom = 3 ayrı koşu (kampanya döngüsü), tek oturumda 60 dakikalık maraton değil. Hades'te topluluk ölçümü 20–35 dk ([Steam tartışması](https://steamcommunity.com/app/1145360/discussions/0/2632850464737266078)); Thronefall seviyeleri 20–30 dk'lık oturumlara göre tasarlandı ([bysolopreneurs](https://bysolopreneurs.com/jonas-tyroller-founder-story)).
- **Karar:** dalga arası **2–4 anlamlı karar**, her biri 60 saniyede çözülebilir, 2–3 seçenekli ve sonucu görünür. Spreadsheet yok, 68 eser okuma yok.
- **Yürütme yükü sıfır:** Model A aynen kalır; nişan, zamanlama, mikro, duraklatma yok.
- **Gizli matematik yok:** sıradaki dalganın **hattı + kompozisyonu** görünür (şu an yalnız yön, `GAMEPLAY_V2_DESIGN.md:117-127`). Kayıptan sonra "hangi kule boş kaldı, hangi düşman cevapsız kaldı" raporu ekranda.
- **Ceza yığılmaz:** bir kaçış sabit ve küçük; kaybedilen koşu meta para öder.

### Hangi oyundan ne alalım / ne almayalım

| Oyun | Al | Alma |
|---|---|---|
| **Kingdom Rush** | **Sabit yapı noktaları + chokepoint**; az sayıda kule, net iş; "hangi nokta iki virajı görüyor" bulmacası ([analiz](https://gameh5reviews.com/blog/an-academic-analysis-of-kingdom-rushs-level-design-examining-fixed-node-topology), [tasarım notu](https://www.tyrbo.ai/blog/how-to-make-a-game-like-kingdom-rush)) | Ezberlenecek sabit kampanya, dalga ezberi |
| **Thronefall** | **Tek kaynak, kısıtlı yuva, 20–30 dk**, "kararı azalt" felsefesi ([röportaj](https://bysolopreneurs.com/jonas-tyroller-founder-story)) | İçeriksiz meta, kalıcı ilerlemenin yokluğu |
| **Hades** | **20–30 dk koşu**, koşu başına görünür güç, **God Mode** (20→%80 hasar direnci) ([wiki](https://hades.fandom.com/wiki/God_Mode), [Inverse](https://www.inverse.com/gaming/hades-god-mode-interview)) | Silah/oda çeşitliliğini birebir kopyalamak |
| **Rogue Tower** | **Haritanın dalga dalga büyümesi**, konumun önemi ([Steam](https://store.steampowered.com/app/1843760/Rogue_Tower)) | 50 dalga/uzun oturum, RNG yükseltme kartı |

### Oyuncu her dakika neyi düşünmeli?
> "Bu dalga **hangi hattan, neyle** geliyor; elimdeki üç rün ve iki kule bunun neresini karşılamıyor; bir sonraki cepheyi ben mi açayım, yoksa savunmayı mı kalınlaştırayım?"

Dört eksen: **hangi hattı savunayım → hangi cepheyi kışkırtayım → hangi rün cevap → parayı savunmaya mı, büyümeye mi**. Hepsi dalga arasında, hepsi tek ekranda.

### Çelişkiye net tavır: "ilk koşu kaybetsin" vs "hardcore olmasın"
İkisi çelişmiyor; **yanlış tanımlanmış**. Doğru sözleşme:
- İlk **3 koşu kayıp olabilir** — ama **25 dakikada**, **şampiyonda**, ve her kayıp **1 Lütuf + ~40 Kor** ödeyerek. "0/57 temizleme" bir tasarım hedefi değil, hatadır.
- **4–6. koşuda B1 temizlenmeli.** Sonra **zorluk kademeleri** (Ascension/Covenant gibi) hardcore oyuncuya açılır; varsayılan kademe kazanılabilir.
- **God Mode** opsiyonel: +%25 kale HP, +%10 mana, her yenilgide +%2 (tavan +%60). Hades'in kanıtlanmış çözümü.

---

## S3 — "TEK CANAVAR KULE" DÖNGÜSÜ: kök neden ve 3 mekanik

### Kök neden (sayılarla)
Bu bir oyuncu hatası değil, **sistemin dayattığı rasyonel strateji**:
1. **Menzil 4, yollar ≥3 karo ayrık** → bir kule aynı anda tek yolu görüyor (S1.1).
2. **Aynı anda tek cephe** (dalga 1–2), sonra 2–3 → kulenin göreceği yol her dalga değişiyor.
3. **Gövde, rünün çarpanı** (`tower_bodies_v2.json` `rune_power`: "kulenin kendi saldırısı yok, yalnız rün vuruyor, gövde çarpar") → güç dikey yığılmaya teşvik ediyor.
4. Sonuç: oyuncu **bir vurucu kule + 2 destek** yapıp onu saldırılan yola taşıyor; destekler yalnız o kuleyi besliyor. Playlog'daki `sell + build` bunun kanıtı (`run_..._14-44-14...md:71`).

Yani kullanıcının sevmediği döngü, **oyunun en verimli oynanışı**. Tasarım hatası burada.

### Model A bozulmadan, dalga arası kararları ilginç yapan 3 mekanik

**1) "Kule Birliği" (warband): 1 vurucu + en fazla 2 destek = tek taşınabilir birim**
- Birlik, **dalga arasında bir kez** boş bir yuvaya taşınır (30 mana). Destekler yalnız kendi birliğini besler.
- Aynı anda en fazla **2 birlik**: ya 1 büyük (yüksek hasar, tek hat) ya 2 küçük (geniş kapsama, düşük hasar). Karar bu.
- Kullanıcının nefret ettiği desen artık **oyunun birimi**; "kurdum bitti" değil, "her dalga nereye konuşlandırayım" oluyor. Destekler de ilk kez anlamlı.

**2) Ortak boğaz + sabit yuvalar (harita değişikliği, S4 ile birlikte)**
- Her hattın son 6–8 karosu **tek boğazda birleşir**; boğaz yuvaları **her dalgayı görür**. Hat yuvaları yalnız kendi hattını görür ama **daha uzun ateş süresi + ileri hat primi** verir.
- Böylece "kaç kule ateş ediyor" sorusu 1–3'ten **4–6'ya** çıkar; yatırım boşa gitmez. Hâlâ "tek süper kule" mümkün ama **yuva sayısı** ve **destek bağlantısı** ile sınırlı.

**3) Şampiyon = kale kapısında "kuşatma" (12 saniyelik DPS sınavı)**
- Şampiyon kaleye varınca **kaçmaz**; kapıda **12 saniye** kalır ve bu sürede tüm boğaz kuleleri ateş eder. Kale hasarı = **kalan can oranı × 4/6/8/10**.
- %50 canla gelen şampiyon 2–5 hasar verir; %10 canla gelen 0–1. "Tek kaçış %50 kale" biter, yerine **görünür son direniş** gelir. Model A'ya uygun: oyuncu müdahale etmez, sadece doğru kuleyi/rünü önceden hazırlar.

### Gemini'nin fikirlerini değerlendirme

| Fikir | Karar | Gerekçe |
|---|---|---|
| Kule susturan düşman | **Reddet (olduğu gibi)** | Model A'da tek kule varsa dalga otomatik kaybedilir; oyuncunun yapacağı bir şey yok. **Kabul edilebilir varyant:** destek bağını 4 sn kesen düşman — yedekliliği test eder, tek kuleyi felç etmez. |
| Aşırı yük/soğuma | **Reddet** | Oyuncu müdahale edemiyorsa gizli DPS kaybıdır; "kafa yormayan" hedefe aykırı. |
| Kuleler arası kombo | **Kısmen kabul** | Elementer muhasebe değil; **aynı kümedeki bitişik yuvalar** arasında konum komşuluğu bonusu. Okunur ve dalga arasında karar üretir. |
| İleri hat ödülü | **Kabul** | Dış hatta öldürme +%50 mana; boğazda normal. Yayılmayı ödüllendirir, "tek kule"yi cezalandırır. |
| Erken boss'u yumuşat | **Kabul** | Şampiyon dalga 5'ten önce gelmesin; kale hasarı 3/5/7/9; tek kaçış tavanı kale HP'sinin %25'i. |
| Rünler haritalar arası taşınsın | **Kabul (biyom içinde)** | Koşu = 1 biyom; biyomlar arası yalnız meta taşınır. |
| İlk biyomda aşılama ucuz | **Kabul** | Aşı ücreti B1'de 20→10, donor derinliği 1. |

---

## S4 — HARİTA VE KOŞU YAPISI: 4 yol gidiyor, yerine ne?

### Harita: "Üç Vadi, Tek Boğaz"
- Kale **haritanın kenarında** (ortada değil). İçeriden gelen **3 hat**, kale önünde **tek boğazda** birleşir; boğazdan sonra tek yol kapıya girer.
- **Kamplar hat başlarında**; 2–3 yan dal yapı/keşif için. Aynı anda en fazla **2 hat** saldırır, ama ikisi de boğazda birleşir.
- **Yuvalar sabit** (D10 "her yere inşa" tersine): boğaz yuvaları = evrensel, hat yuvaları = uzmanlaşmış. Bu, Kingdom Rush'ın kanıtlanmış "tasarımcı her olasılığı bilir" modeli.
- Sonuç: "4 ayrı koşu" hissi biter; **tek savunma hattı + iki yan bahis** kalır. Kule yatırımı boşa gitmez.

### Koşu: harita harita — evet, ama 3 haritalık maraton değil
- **1 koşu = 1 biyom = 12–15 dalga = 20–25 dk.** Biyom 2 ve 3 ayrı koşular; kampanya ekranında 3 düğüm + son kale.
- Her biyom **2 yeni düşman türü + 1 yeni mekanik** tanıtır. "Adapte olma" 60 dakikalık koşuda değil, **koşular arasında** gerçekleşir.
- **Gece/gündüz + üs/sefer ayrımını reddediyorum.** Bu ikinci bir oyun döngüsü (Ortaçağ sefer oyunu) demek; kamera, kaynak, UI ikiye katlanır. Bunun yerine **"gözcü jetonu"**: her dalga arası 1 ücretsiz keşif — bir kampı veya yapıyı aç, **sıradaki cepheyi sen seç**. Tek döngü, tek kamera, gerçek karar.

### Cephe seçimi: gizli yönetmen yerine oyuncu
- Şu an yönetmen hangi kampın hangi dalgada saldıracağını **gizli** seçiyor (`GAMEPLAY_V2_DESIGN.md:103-115`). Bu, oyuncunun tek stratejik kaldıracını elinden alıyor.
- Yeni kural: **keşfedilmiş bir kampı "kışkırt"** → o kamp sıradaki saldırısını yapar; saldırı temizlenince kampın `attacks_left`'i düşer, bitince kamp yıkılır ve **hat sessizleşir**.
- Her dalga arası **tüm kampların saldırı sayacı 1 artar** (gerçek zaman değil, oyun zamanı). Yani beklemek bedava değil; ama sınırsız hazırlık korunuyor (Model A).
- Karar: **zayıf kampı temizle (baskıyı düşür) vs güçlü kampa saldır (büyük ödül, risk)**. Bu, "strateji yaptıran ama hardcore olmayan"ın tam merkezi.

### Düşman tanıtma ritmi (B1 örneği)
| Dalga | İçerik |
|---|---|
| 1–2 | Yalnız normal + fast (mevcut açılış korunur) |
| 3 | **Yeni tür A tek başına** + 2 normal; tanıtım paneli (mevcut sistem) |
| 4 | A + normal karışım |
| 5 | **Test:** A + eski tür; ilk şampiyon |
| 6–7 | **Nefes:** yeni tür yok; yatırım dalgaları |
| 8 | **Yeni tür B tek başına** |
| 9 | B + A karışım |
| 10 | **Test:** B + A + eski |
| 11–12 | Nefes + mini boss |
| 13–15 | Final şampiyon |

- Şu an `data/camps_v2.json:230` 12 dalgada **8 tür** tanıtıyor (mage 3, shielded 5, support 5, splitter 9, oiler 9, piper 10, armadillo 11, portal 12). Bu **fazla sık**; B1'de **2 tür** yeter, kalanı B2/B3'e taşınmalı.

### Rün aşılarına zaman nasıl kalır?
- **Derece kapıları:** G3 dalga 5'te, G4 dalga 9'da, G5 dalga 13'te açılır. Aşı donor derinliği: 1 → dalga 4, 2 → dalga 8, 3 → dalga 12.
- Böylece her derece bir **olay** olur; G3'ü kurmak 3–4 dalga alır, **6–8 dalga kullanılır**. "Güçlenme" görünür ama ani değil. Şu an G3 dalga 4–5'te geliyor (`balance_playtest:22`) — çok erken.

---

## S5 — EKONOMİ VE İLERLEME: somut sayılar

### Önce bir düzeltme
"İlk biyomda ancak 3 kule alacak para" **cüzdanla ilgili değil**. Playlog'da oyuncu 10. dalgaya kadar **8 gövde** alıyor (6+7+9+11+12+14+17+19 = 95 taş) ve kaybettiğinde 181 taşı var (`run_..._14-44-14...md:30-234`). Sorun, alınan kulelerin **ateş etmemesi**. Yine de fiyat eğrisi geniş oynamayı cezalandırıyor; onu düzeltiyorum.

### Öneri tablosu

| Kalem | Şimdi | Öneri | Gerekçe |
|---|---|---|---|
| Başlangıç | 120 mana / 24 taş / 20 HP | **100 mana / 18 taş / 20 HP** | İlk dalga hâlâ 1 kule + 1 rünle geçilsin |
| Dalga temizleme | 50 + 5n + 100 | **60 + 4n + 60** (~124–180) | Fazla %20 kıs; taşan para karar olsun |
| Öldürme | 6 mana | **8 mana** | Beceriyi ödüllendir, temizlemeyi değil |
| Kule fiyatı | 7 × 1.18ⁿ × 0.85 | **8 + 2·n taş** (8,10,12,14…) | 4.–8. kule erişilebilir; genişlik teşvik edilir |
| Yuva | sınırsız (keşfedilen her karo) | **harita başına 10 yuva** | Fiyat değil **yer** kısıtı; karar üretir |
| G1 rün | 40 | **40 (B1) / 50 (B2) / 60 (B3)** | Biyomla artsın |
| Birleştirme | 10 × derece | **10 / 25 / 60** | G3–G4 bir olay olsun |
| Aşı | 20 × 1.3^(N-2), sınırsız | **10 (B1) / 20 (B2) / 30 (B3)**, derinlik **1/2/3** | "İç içe sonsuz aşı" karar değil, muhasebe |
| Derece kapısı | yok | **G3 W5, G4 W9, G5 W13** | Güç eğrisini dalgaya bağla |
| Fazla para | birikiyor | **Kale yükseltmesi** W5/W9/W13: 3 seçenek, 120 mana + 15 taş (ör. +2 kale HP / +1 yuva / +1 rün yuvası) | 300–800 mana sorununa doğrudan çözüm |
| Şampiyon hasarı | 4/6/8/10 | **3/5/7/9**, tek kaçış tavanı **kale HP'sinin %25'i** | Erken kayıp ölümcül olmasın |

**Hedef:** dalga sonunda kalan mana **<100**, taş **<30**; 10. dalgada **4–6 ateş eden kule**.

### Kalıcı güç: 3 ağaç → 2 ağaç
- **Lütuf ağacı kalsın** (çeşitlilik/açılım), ama **her koşu en az 1 Lütuf puanı** garantili olsun (şu an 3. koşudan sonra 0–1; `DECISIONS.md` 2026-12-03).
- **Uzmanlık ağacını sil** (84 taş / 145 KRP / rastgele). Yerine **"Kor Ocağı"**: deterministik para, küçük ve sık +%3–5 statlar, iade edilebilir.
  - Kor: **dalga başına 2 + kamp başına 3 + biyom temizliği 10** → başarılı koşu ~60, 10. dalgada kayıp ~38.
  - 30 düğüm × 20–40 Kor ≈ 900 Kor → **~15–20 koşuda tamamlanır**; ilk koşu 2 düğüm alır. "Her koşu biraz daha ileri" burada.
- **God Mode** opsiyonel (yukarıda).
- **İlk temizlik sözleşmesi:** yeni hesap B1'i **4–6. koşuda** temizler. "0/57" hedef değil, regresyon testi.

---

## S6 — KARMAŞIKLIK BÜTÇESİ: cesur kesim listesi

| Şimdi | Öneri | Neden |
|---|---|---|
| **14 rün ailesi** | Başlangıç **6** (ateş, buz, elektrik, zehir, taş, rüzgâr), biyom başına +2 | İlk koşuda 14 aile = 14 okunacak sayfa; 6 aile + 2 yeni = öğrenilebilir |
| **14+14 gövde** | Başlangıç **6 saldırı + 6 destek**, biyom başına +2 | 28 gövde arasından seçim yapmak karar değil, felç |
| **68 eser** | **24 eser**, koşu başına **en fazla 3** | 68 kart okumak "kafa yormayan" hedefe aykırı |
| **Lanetler** | B1'de **yok**; B2+'da **opsiyonel 1 lanet** | Erken karmaşıklık ve ceza |
| **3 ağaç** | **2 ağaç** (Lütuf + Kor Ocağı) | Uzmanlık ağacı zaten şanslı ve etkisiz |
| **Sınırsız aşı derinliği** | **1/2/3 donor** (biyoma göre) | Derinlik karar değil, UI grafı |
| **8 yapı türü** | **4** (rün taşı, sunak, kervan, gözcü kulesi) | Diğerleri B2/B3'e |
| **2 tüccar + kumar** | **Kale + 1 gezgin**, kumar yok | Kumar, strateji değil |
| **Sis/keşif + wisp micro** | Sis görsel kalsın; **hat ve kamp otomatik açılsın**, wisp maliyeti kalksın | Keşif atmosferi kalsın, tıklama yükü kalksın |
| **17 düşman türü** | Rotasyonda **10**; B1'de **2 yeni** | Tanıtım ritmi (S4) |
| **4 paralel yol** | **3 hat → 1 boğaz** | S1.5'in kökü |
| **15/15/16 dalga × 3 harita** | **12–15 dalga × 1 biyom/koşu** | 45–60 dk → 20–25 dk |
| **Rün analiz grafı** | Varsayılan **kapalı**; "tarif kartı" görünür, graf isteğe bağlı | N12 güzel ama ana ekran değil |

**İlke:** her kesim **karar sayısını azaltmıyor**, **anlamsız kararları** kaldırıyor. Oyuncu 3 rune, 3 kule, 2 cephe arasında düşünecek; 68 kart arasında değil.

---

## S7 — PLAN: en fazla 6 değişiklik + "yapmayın" listesi

| # | Değişiklik | Neden | Nasıl ölçülür | Risk |
|---|---|---|---|---|
| **1** | **Harita: 3 hat → 1 boğaz, sabit yuvalar** (`roads_v1` yerine `map_throat_v1`) | Ateş eden kule sayısını 1–3'ten 4–6'ya çıkarır; "4 ayrı koşu"yu bitirir | Playlog: dalga başına **IDLE kule oranı** (hedef <%30), ateş eden kule sayısı; `tools/run_log_report.py` | Sanat/kamera yeniden işi; eski save'ler bayrakla korunur |
| **2** | **Gizli yönetmen → oyuncu cephe seçimi** | Oyuncunun tek stratejik kaldıracı; "hangi dalga gelecek" bilinmezi biter | Playlog: dalga arası **aksiyon sayısı** ve çeşidi; bot temizleme oranı; oyuncuya "neden kaybettin" sorusu | Zayıf kampı hep seçme istismarı; kampların sayaç baskısıyla engellenir |
| **3** | **Şampiyon = 12 sn kapı kuşatması + hasar 3/5/7/9 + tavan %25** | "9 dalga film, 1 dalga ölüm" biter; erken boss ölümcül olmaz | Boss dalgası başına kale kaybı (hedef ≤4), erken ölüm oranı; bot W10–13 duvarı | Kuşatma penceresi çok uzun/kısa olabilir; 12 sn test edilir |
| **4** | **Ekonomi: düz kule fiyatı + 10 yuva + derece kapıları + kale yükseltmesi** | 300–800 mana taşması ve G3'ün 4. dalgada gelmesi biter | Dalga sonu kalan mana/taş (hedef <100/<30); G3/G4/G5'e ulaşma dalgası | Ekonomi fazla sıkılaşabilir; ilk 3 dalga manuel test |
| **5** | **İçerik kesintisi + düşman ritmi (S6 + S4)** | 68 eser/28 gövde/14 aile karar felci yaratıyor | İlk koşuda kullanılan **farklı gövde sayısı** (hedef ≥3); tutorial tamamlama; menüde geçen süre | İçerik azlığı hissi; biyom başına +2 ile telafi |
| **6** | **Koşu = 1 biyom/20–25 dk + Kor Ocağı + God Mode** | "Her koşuda biraz daha ileri" ve "hardcore değil" aynı anda | Koşu süresi (log), ilk temizlik koşusu (hedef 4–6), oturum başına koşu sayısı, God Mode kullanımı | Meta çok cömert olabilir; Kor eğrisi ölçülür |

**Uygulama sırası:** 1 → 2 → 3 → 4 → 6 → 5. (Harita ve cephe seçimi olmadan ekonomi/içerik ayarı anlamsız; önce iskelet.)

### Kesinlikle YAPMAYIN (3 madde)
1. **Savaş içi müdahale, duraklatma veya aktif beceri eklemeyin.** Model A kullanıcının nihai kararı; bunu bozan her çözüm (soğuma, susturma, nişan) oyunu başka bir türe çevirir.
2. **Harita/cephe sorununu çözmeden yeni içerik eklemeyin.** Yeni rün ailesi, gövde, eser veya düşman türü, "ateş etmeyen kule" sorununu **çarpacak**, çözmeyecek.
3. **Boss sızıntısını yalnız HP/hasar sayılarını oynayarak "dengelemeyin".** Kanıt gösteriyor ki sorun hasar değil, **kapsama geometrisi**; sayı ayarı sadece sızıntının dalgasını kaydırır.

---

### Kısa kapanış
Bugünkü oyunun sorunu "çok kolay" ya da "çok zor" değil: **kararın olmadığı yerde zor, kararın olduğu yerde ise sonuçsuz.** 4 yolu tek boğaza indirmek, cepheyi oyuncuya vermek ve şampiyonu 12 saniyelik bir savunmaya çevirmek; rün motoruna dokunmadan, Model A'yı bozmadan, oyunu "izlenen" bir TD'den "yönetilen" bir TD'ye çevirir.

# RuneCraft Koşu v3 — ana plan (Claude, 7 Aralık 2026, revizyon 2)
> **SUPERSEDED IN PART — 9–10 Ara.** Tüccar §6 → MERCHANTS_V4 (`DECISIONS.md`, merchant v4 section); olaylar §7 → EVENTS_V2; dalga/kademe §4 sayıları → oyun testi + 10 Ara tek ölçek ve `data/run_v3.json` (tek sayı kaynağı); eser HUD §8 → sağ panel; ağaç §9 biçimi → tree v2/v3 görünümleri. §0 K-tablosundaki K8/K20/K42 satırları "superseded — see banner" işaretlidir. Bu dosya tarih olarak kalır; işaretli metinden uygulama yapılmaz. Legacy note: K-tablosu kullanıcı kararlarının kaydıdır, silinmez.

**Durum:** onaylandı (7 Ara), uygulama başladı. Claude + 2 Neon oturumu (§ 12).

**Ayrıntılı kataloglar** (bu belgenin parçasıdır):

| Belge | İçerik |
|---|---|
| `docs/design/run_v3/BALANCE.md` | Bütün sayılar: düşmanlar, dalgalar, kademe, ekonomi, lanetler, İnanç; tek dosyada ayar anahtarları |
| `docs/design/run_v3/TREE.md` | İnanç Ağacı, düğüm düğüm (≈ 131 düğüm) |
| `docs/design/run_v3/ARTIFACTS.md` | Sıfırdan 45 koşu eseri + 16 başlangıç eseri |
| `docs/design/run_v3/EVENTS.md` | Kale olayları: akış, motor, 30 olay |
| `docs/design/run_v3/MAPS.md` | Şerit harita, arazi (yükselti, su, elemental), harita öğeleri, modeller, yükleme ekranı ve hız |

**Dayanak belgeler:**
- `docs/research/design_coalition_2026-12-06/REPORT.md`
- `docs/research/map_debate_2026-12-06/REPORT.md`
- `docs/research/meta_power_research_2026-12-06.md`
- `docs/research/roguelike_td_survey_2026-12-06.md`

Eski taslak `REWORK_PLAN_2026-12-06.md` geçmiş olarak kalır.

---

## 0. Kullanıcı kararları

### 6 Aralık
| # | Karar |
|---|---|
| K1 | Kalıcı güç **build'e göre** gelir (yanma, sekme…). |
| K2 | Zorluk **PoE 2 gibi**: içerik sabit seviyede; oyuncu öndeyse rahat, gerideyse çok zor; zorlaştırdıkça ödül artar. |
| K3 | **Ağaç baştan:** önce aile → o ailenin özellikleri → ortak eksenler (tikten zehre, buzun alanından meteora). Yollar kesişmez. Kuleler: ilk ikisi açık, kategorilere dallanır, yanlarda kritik / hız / güç. Tüccarlar ve olaylar da öyle. Rünler yukarı, diğerleri aşağı. |
| K4 | **İnanç:** öldürme İnanç verir, zor içerik daha çok. İnanç para gibi harcanır; İnanç seviyesi her atlamada bir mekanik hakkı verir; birden 3–5 mekanik açılmaz. |
| K5 | **Neow** benzeri başlangıç eseri, 3'ten 1. |
| K6 | **Düşman tanıtımı hesap düzeyinde:** ilk çıkışta 1 tane, sonraki koşularda tekrarlanmaz. |
| K7 | Açılış dalgaları **tohumlu şablonlardan**. |
| K8 | **Eserler** hepsi işlevsel; bütün yuvalar açık; sol panelin altında (başlangıç / koşu). *(superseded — see banner)* |
| K9 | Şampiyon kaçışı **kalan canla orantılı**. |
| K10 | Rünlerin hepsi tüccarda görünür. Zaten öyle. |
| K11 | Koşu Slay the Spire gibi **savaş savaş**, küçük haritalar. |

### 7 Aralık
| # | Karar |
|---|---|
| K12 | **İnşa serbest.** |
| K13 | Harita geçince **yalnız mana ve taş** taşınır; mana ve taş kazancı genel olarak artar. |
| K14 | **Karargâh yok:** daha önce "çok git-gel" diye elenmişti. |
| K15 | **Sis** yalnız çevrede "dünya devam ediyor" görüntüsü; sis açma kalkar. |
| K16 | **Yapılar kalkar.** |
| K17 | **Harita öğeleri** beğenildi. |
| K18 | Her kamp şampiyonu **2 ödül** verir: mana/taş + eser. |
| K19 | **Olaylar düğüm değil:** harita başına 1–2 kez **kaleden bildirim** ("şehirde şu oldu", "rahipler adak istiyor"). |
| K20 | **Tüccar:** haritalar arası gezgin tüccarlar gelir; istediğimiz malları ticarete açarız, kalenin tüccarı satar. Ürün sayısı sınırlı ve büyür, çıkarıp eklenebilir. *(superseded — see banner)* |
| K21 | **Paketler** tüccara ek olarak gelir; kuralı Claude belirler. |
| K22 | **Aktif yetenekler** (her koşuya 3). Bkz. K27. |
| K23 | Kapsamlı plan, md; onaydan sonra Neon ile iş bölümü, sıfırdan uygulama. |
| K24 | **6 harita onaylandı.** |
| K25 | Şampiyon parası **mana ve taş birlikte** (şimdilik). |
| K26 | **Lanetler** olay sonuçlarından ya da şans eseri paketlerden gelir. |
| K27 | **Aktif yetenekler şimdilik dursun, karışma.** İleride: tıkla, orada olsun; nişan ya da 1× yavaşlatma yok; en son iş. |
| K28 | `~/notes.md`'deki "alanları biraz ileri alınır" notu bir eser açıklamasının kendisiydi: Yol Oymacısı (R03) ve aynı fikirdeki Yol Yankısı (E03). Kullanıcı da saçma buluyor; ikisi de yeni katalogda yok. |
| K29 | **Harita sistemi** yapılacak. |
| K30 | **Eserler** yeni döngüye göre tamamen baştan. |
| K31 | **Olaylar** tamamen baştan. |
| K32 | **Düşman ayarı, güç, hız, mana / taş kazanma oranları** yeni döngüye göre tamamen yeniden; uzun testlerle değil, mantıkla. Kullanıcı test eder. |
| K33 | **Ağaç** tarif edilen yapıyla tamamen baştan. |
| K34 | **Bütün kararları Claude verir.** |
| K35 | **Yeni tüccar sistemi** yapılacak. |
| K36 | Ağaç güç verdiği için **düşmanlar, dalgalar, oyun zorlaşır**; koşular hızlı bitebilir. Ağaçla hızlı ilerlenebilmeli. |
| K37 | **Envanter yuvası açma / kapama kalktı:** bütün yuvalar açık. |
| K38 | **Güzel bir yükleme ekranı;** yüklemeler hızlanır (çok harita geçişi). |
| K39 | **Harita çeşitliliği:** özel kule yerleri, etkili yükseltiler (menzil), suya ve nehre konan kuleler (kule modeli aynı, su birleşimi için ayrı taban modeli), ekstra elemental etki, başka çeşitler; 3D model hattı hazır. |
| K40 | **Codex c1 yokmuş gibi:** iş yalnız Claude + Neon. |
| K41 | **Harita sonu söküm animasyonu:** geçişte kuleler ve rünler mana ve mana taşına dönüşür; kule kurma animasyonunun tersi. |
| K42 | **Düşman sayısı artar** ("oyunda çok az"): dalga bütçeleri × 1,6, düşman başına can × 0,8 (`BALANCE.md` § 4). *(superseded — see banner)* |
| K43 | **Ağaç düğümleri dereceli:** ör. Ateş'in yanındaki tik hasarı yüzde düğümü 5 kez alınır (`TREE.md`). |
| K44 | **Şimdilik tek karo seti.** Kule yerleştirme yerleri (yükselti, su, özel yerler) biyomdan bağımsız her haritada çıkar. |
| K45 | **Her şey bittikten sonra biyomlar:** 3'ün üstünde (yeşil çayır platosu, dağ, buzul, belki çöl), etkileşimli kendi karolarıyla. Karolar en son; üreteç o zaman büyütülür. |
| K46 | **Neon'da iki oturum** aynı anda açılabilir. |
| K47 | **Token tasarrufu:** araştırma, arama ve özetler ücretsiz modellere. |
| K48 | **Kota için otomatik izleyici:** Claude oturumu kota dolarsa kendini yeniden başlatır. |

Model A (2 Ara) aynen sürer: sınırsız hazırlık, elle dalga başlatma, savaş otomatik, taktik duraklatma yok.
Aktif yetenekler ertelendiği için bu planda savaşa müdahale yok.

---

## 1. Tasarım ilkeleri

1. **Her karar bir build kararıdır.** Ağaç, eser, arazi, harita öğesi ve olay aynı eksenlere bağlanır: tik, alan,
   kontrol, iletkenlik, sekme, çağırma; artı kule mimarisi ve aşı.
2. **Güç sabit içeriğe karşı ölçülür.** Düşman oyuncuya göre ölçeklenmez; kademeyi ve Mühür'ü oyuncu seçer, ödül
   zorlukla büyür.
3. **Bir seferde tek yenilik.** İki koşu arasında en çok 1 yeni mekanik açılır; haritada en çok 1 yeni düşman.
4. **Görünür sonuç.** Her seçim kartında bedel ve sonuç sayıyla yazar. Kumarda sonuç kümesi ikonla görünür.
   Açıklama ya da hikâye satırı yok.
5. **Kilit-anahtar yok.** Arazi, öğe ve olaylar yalnız bonus verir.
6. **Kısa koşu:** 6 harita, ≈ 35–45 dk.
7. **Tek dosyada sayılar:** `data/run_v3.json` (`BALANCE.md` § 9). Kullanıcı test ederken yalnız orayı değiştirir.

---

## 2. Koşu iskeleti

```
KOŞU BAŞI (tek panel)  kademe seç · 3'ten 1 başlangıç eseri (1 yenileme)
  │
[B1-H1 normal] → [B1-H2 boss] → [B2-H1] → [B2-H2 boss] → [B3-H1] → [B3-H2 boss] ⚑
```

**Haritanın içinde:**
- Hazırlık: kule kur, rün al ve aşıla, çarşı, olay mektubu, gezgin tüccar.
- Dalga: izle.
- Şampiyon öldüğünde: para + 3'ten 1 eser + vitrine paket.

**Harita sonu:**
- Söküm: kulelere ödenenin % 60'ı mana ve taş olarak döner. Geçiş animasyonu (K41): her kule kurma animasyonunun
  tersiyle söner, rünleri ve gövdesi mana ve taş kürelerine dağılır, küreler kale cüzdanına uçar. Toplam süre ≈ 1,5 sn;
  aynı anda yükleme arka planda başlar.
- Zafer bonusu.
- **Geçiş paneli:** 2 Mühür. Biri her zaman değiştiricisiz. Her biri sonraki haritanın önizlemesini gösterir: şekil,
  arazi, öğeler, kamp türleri, varsa yeni düşman.
- Yükleme ekranı (`MAPS.md` § 6).

**Taşınan:** mana, taş, eserler (koşu boyu), çarşı satırları (koşu boyu), lanetler (süreleri bitene kadar).

**Silinen:** kuleler, gövdeler, rün envanteri, aşılar, cephanelik. Kule fiyat sayacı sıfırlanır.

**Koşu sonu:** İnanç + rekor ("En uzak: Harita 4 · Dalga 3"); tek tıkla ağaca geçiş.

**Eski kayıtlar:** bu yapı yeni koşularda `campaign.run.modifiers.run_v3 = true` ile açılır. Bayraksız kayıtlar eski
3 × 15 dalgalık roads_v1 akışında yüklenir; kayıtlar haritayı tohumdan yeniden ürettiği için bu şart.

---

## 3. Harita sistemi (özet; ayrıntı `MAPS.md`)

- **Biçim:**
  - Normal: ≈ 44 × 18 karoluk şerit, 2 giriş, yolun ≈ % 40'ında birleşme, kaleye tek koridor.
  - Boss: ≈ 36 × 17 karo, kaleyi saran U.
  - Geometri kuralları: iki kol arası ≥ 9 karo; kale dibinde birleşme yok; en az bir U viraj.
- **İnşa serbest;** su hücrelerine de rıhtım tabanıyla kurulur.
- **Arazi:**
  - Yükselti: + 1 menzil, + % 10 kritik.
  - Su: isabet ıslatır.
  - Buz gölü: soğuk yığını.
  - Biyoma özgü: orman, lav çatlağı, kül toprağı, kristal sırtı.
- **Biyomlar:** şimdilik tek karo seti (K44). Yerleştirme yerleri biyomdan bağımsız. Biyomlar ve elemental araziler
  en son (K45).
- **Harita öğeleri:** 7 tür, haritada 1–2 tane.
- **Sis:** yalnız çevrede.
- **Modeller:** 3D hattıyla; rıhtım tabanı, buz kaidesi, öğeler, lav ve kristal (`MAPS.md` § 4).
- **Yükleme:** yeni ekran. Hedef ≤ 1,5 sn: önden üretim, havuzların korunması, küçük harita.

---

## 4. Kamp üreteci ve dalgalar (özet; sayılar `BALANCE.md` § 3–4)

- **Takvim:**
  - Normal: W1 A · W2 B · W3 A+B · W4 A★ · W5 B★.
  - Boss: W1–W5 kale, W6 savaş beyi★.
  - Harita, kamplar yıkılınca ya da dağılınca biter.
- **Kamp türleri:**

| Harita | Kamp türleri |
|---|---|
| B1-H1 | karakol + kamp |
| B2-H1 | kamp + kasaba |
| B3-H1 | kasaba + kasaba |
| Boss haritaları | kale |

- **Kademe:** biyom tabanı (1 / 3 / 5) + boss + 1 + Mühür + koşu başı seçimi.
  - Can × 1,40, zırh + 0,02, sayı × 1,06; hepsi kademe başına.
  - Harita içinde dalga başına can × 1,10.
- **Düşmanlar:** 13 tür, hesap düzeyinde tanıtım sırası ve en erken biyom.
  - Kuleleri etkileyen kavalcı ve saatçi en geç gelir.
  - Elit etiketi kademe ≥ 3'ten itibaren.
- **Tanıtım (K6):** harita başına en çok 1 yeni tür, W2'de 1 tane, o dalganın kalan bütçesi % 70. "Biliniyor"
  eşiği: toplam 10 öldürme.
- **Tohumlu açılış (K7):** W1–W2 için 4 şablon, yalnız bilinen türlerden. İlk koşu yumuşak şablonla açar.
- **Çift dalga:** + % 25 ödül; boss W6'da kapalı.
- **Şampiyon kaçışı (K9):** `ceil(taban × kalan can)`. Taban: 2 / 3 / 4 / 5.
- **Kalkanlar:** `kind_first_*` tabloları ve 15 / 15 / 16 takvimi `run_v3`'te devre dışı.

---

## 5. Ekonomi (özet; sayılar `BALANCE.md` § 5)

- **Gelir:**
  - Koşu başı 150 mana + 20 taş.
  - Öldürme 8 mana + tür taşı.
  - Dalga temizleme 60 + 12 × dalga.
  - Şampiyon parası + eser.
  - Harita sonu söküm % 60 + zafer bonusu 80 + 8.
  - Mana tarafı kademeyle büyür (+ % 15 / kademe).
- **Gider:** rün ve aşı fiyatları aynı. Gövde 6 taş, harita içinde × 1,18; satış % 60.
- **Kalkanlar:** erken çağrı, pasif mana, keşif ödülleri, yapı ödülleri.

---

## 6. Tüccar sistemi (K20, K21, K35)

### 6.1 Kale dükkânı iki tezgâh
1. **Rün tezgâhı** (bugünkü): açık her rün, açık her derecede doğrudan. Değişmez.
2. **Çarşı:** kalenin tüccarı.
   - **8 satırla başlar, en çok 16 olur.** Sebep: 8 sütunluk iki sıra, Zanaat panelinin 426 piksellik iç genişliğine
     tam oturur.
   - Kapasite büyümesi:
     - Ağacın tüccar kolu: + 2 × 3.
     - Lonca olayı: + 2.
     - Tüccar Dostu başlangıç eseri: 12 ile başlar.

**Satır türleri:**

| Tür | Örnek | Stok |
|---|---|---|
| Gövde | "Avcı" | Her harita 2 |
| Gövde paketi | Küçük / büyük / mega (4 göster, 1 seç) | Her harita 1 |
| Sarf | Kale onarımı + 3 can; aşı kuponu (sonraki aşı − % 50) | Her harita 1 |
| Takas | 14 mana → 1 taş (+ 1 / kullanım, dalga başına 4) | — |

**Başlangıç 8 satırı:**
- Nöbetçi.
- Avcı.
- Açık bir destek grubu gövdesi.
- Tohumdan 2 açık gövde.
- Küçük paket.
- Kale onarımı.
- Takas.

Satır çıkarmak ücretsiz. Çıkarılan satır gezgin tüccardan yeniden açılabilir.

### 6.2 Gezgin tüccar
- **Ne zaman:** 2. haritadan itibaren her haritanın ilk hazırlığında, kale kapısında bir gezgin tüccar belirir.
  Bildirimi olay mektubunun yanında görünür. Ağacın Eski Dost düğümüyle + 1. Harita bitince gider.
- **Türler (ağaçla açılır):**

| Tür | Başta açık | Ne satar |
|---|---|---|
| Demirci | ✓ | Gövdeler |
| Rün ustası | — | Rün paketleri, aşı kuponu |
| Paketçi | — | Paketler |
| Eser bekçisi | — | Eser |

- **Her tüccar 5 ürün gösterir.** Her ürün için iki seçenek:
  - **Bir kez al:** çarşı fiyatı × 1,25.
  - **Ticarete aç:** ortak 6, nadir 10, destansı 16 taş. Ürün çarşıya kalıcı satır olarak eklenir ve koşu boyunca her
    haritada stoklanır. Çarşı doluysa bir satır çıkarılması istenir.
- Eser bekçisi yalnız "bir kez al" satar; eser satırı açılmaz.

### 6.3 Paketler: vitrin kuralı (K21)
- **Kural:** her kamp şampiyonu ölünce çarşının vitrinine 1 paket gelir ve harita sonuna kadar durur.
- **Boy:** karakol küçük, kamp ve kasaba büyük, savaş beyi mega.
- **Fiyat:** satır fiyatı × 0,8.
- **Lanet şansı:** büyük ve mega paketlerde % 20 olasılıkla kartlardan biri **lanetli** (daha güçlü eşya + görünür
  lanet; seçmek isteğe bağlı) (K26).
- **Ek paket kaynakları:** Kaçakçı ve Göçük olayları, paketçi tüccar, ağaçta "vitrine + 1".
- **Neden bu kural:** zafer anına bağlı, sayısı belli (normal haritada 2, boss'ta 1), oyuncu bir sonraki hazırlıkta
  karar verir.

### 6.4 Kod
- Bugünkü AM8 "kaleye katılan tüccar" altyapısı (`scripts/merchants.gd`, `joined`, `stock_cycle`) çarşının temelidir.
- `run_v3`'te:
  - Yol kenarı gezgin tüccarları ve keşifle bulunan tüccarlar kalkar.
  - Gövde rafı (4 rastgele ortak) çarşıya dönüşür.
- Veri: `data/merchants_v3.json`.

---

## 7. Kale olayları (özet; ayrıntı `EVENTS.md`)

- **Akış:** harita başına 1–2 olay, hazırlıkta mühürlü mektup → panel (başlık + tek cümle + 2–3 kart). Harita sonuna
  kadar bekler; cevaplanmazsa "yok say".
- **Motor:** `scripts/events.gd` + `data/events_v1.json`. Genel bedel, efekt ve koşul türleri.
- **Katalog:** 30 olay, 6 grup.
  - Başta açık: Şehir, Ticaret, Askerî, Rün.
  - Ağaçla açılır: Tapınak, Maden, Kan.
  - Eski yapıların işi buraya dağıldı: rün taşı → Rün Ustası; mağara → Derin Yarık; kervan → Kervan; kabile → Kabile
    Elçisi; sunak → Adak.
- **Lanetler:** olaylardan ve paketlerden gelir, görünür, 2 harita sürer (`BALANCE.md` § 6).

---

## 8. Eserler (özet; ayrıntı `ARTIFACTS.md`)

- **Sıfırdan katalog:** 45 koşu eseri + 16 başlangıç eseri. Eski 68 eser `run_v3` havuzunda yok.
- **Eksenler (koşu eseri sayısı):**

| Eksen | Sayı |
|---|---|
| Tik | 6 |
| Alan | 6 |
| Kontrol | 5 |
| İletkenlik | 4 |
| Sekme | 5 |
| Çağırma | 5 |
| Zırh | 3 |
| Konum | 7 |
| Aşı | 3 |
| Büyük ekonomi | 1 |

- **Kullanıcının örnekleri katalogda:** Hızlı Tik, Geniş Halkalar, Sekme Ustası, Zehir İzi.
- **Arazi eserleri:** Yüksek Burç, Rıhtım Ustası.
- **Yuvalar ve gösterim:** 8 yuva açık; sol panel altında Başlangıç / Koşu grupları.
- **Kaynaklar:** şampiyon (3'ten 1, açık kartlar), olaylar, eser bekçisi.
- **Başlangıç eseri:** 3 teklif, biri build'e uygun, 1 yenileme, ustalıkla serbest seçim.

---

## 9. İnanç ve İnanç Ağacı (özet; ayrıntı `TREE.md`, sayılar `BALANCE.md` § 7)

- **İnanç:** düşman ağırlığı × kademe × Mühür; kayıp koşu da öder.
- **Seviye:** toplam İnançla; her seviye 1 mekanik hakkı. İki koşu arasında en çok 1 yeni mekanik.
- **Bedeller:** küçük 50 / 70 / 90, önemli 150, anahtar 250, mekanik 300 + hak.
- **Ağaç:**
  - Üstte rünler: iç halka Ateş, Buz, Su, Elektrik ve kendi kolları. 5 eksen (tik, alan, kontrol, iletkenlik, sekme)
    dış halkadaki 10 aileye açılır.
  - Yatayda zanaat: rün derecesi, aşı derinliği, gövde derecesi.
  - Altta: kuleler (Nöbetçi + Avcı açık; nişancı, çoklu, kuşatma, özel ve destek kolları; kritik, hız ve güç yan
    düğümleri), tüccarlar, olaylar ve harita.
- **Büyüklük:** ≈ 131 düğüm, ≈ 21.000 İnanç. Bir build'in ana kolu ≈ 4–6 koşu (K36).
- **Göç:** eski Lütuf ve Uzmanlık açılımları M düğümlerine eşlenir; harcanan puanlar İnanç olarak iade edilir.
- **Kalkanlar:** XP / seviye, Lütuf ve Uzmanlık ağaçları, şansa bağlı KRP.

---

## 10. Zorluk: Kademe ve Mühür (K2)

- **Mühür** = kademe artısı (+ 0 / + 1 / + 2) + 0–3 değiştirici + ödül çarpanı.
- **Değiştiriciler:**
  - Düşman canı + % 30.
  - Hızlı sürüler.
  - Kalkanlı eskort.
  - Şampiyon iki kez.
  - İki giriş (boss'ta).
  - Kale 15 can.
  - Çarşı kapalı.
  - Gece (menzil − 0,5).
  - Arazisiz harita (yükselti ve su yok).
- **Seçim:** geçiş panelinde 2 Mühür; biri değiştiricisiz.
- **Koşu başı kademe:** 0'dan; B1 boss'unu kademe N'de geçmek N + 1'i açar (en çok 10).
- **Güç göstergesi:** geçiş panelinde "önerilen güç" ile "senin gücün" yan yana. Sayı = ağaçtaki güç düğümleri +
  eserler.

---

## 11. UI işleri (tasarım Claude'da)

`docs/UI_RULES.md` ve Rün Dili kiti geçerli: 1:1 ölçek, çakışma yok, tuş rozeti yok, açıklama satırı yok.

| Ekran | Not |
|---|---|
| Koşu başı paneli | Kademe, 3 başlangıç eseri + yenile, yeni mekanik kartı |
| Geçiş paneli | 2 Mühür + harita siluet önizlemesi |
| Yükleme ekranı | `MAPS.md` § 6 |
| Söküm animasyonu (K41) | Kule kurma animasyonunun tersi; mana ve taş küreleri cüzdana uçar |
| Şampiyon ödülü | Para + 3'ten 1 eser, açık kartlar (`relic_reward.gd` uyarlanır) |
| Olay mektubu + olay paneli | `structure_decision.gd` arketiplerinden |
| Çarşı (16 satır, vitrin yuvası, satır çıkarma) + gezgin tüccar paneli ("bir kez al / ticarete aç") | `merchant_panel.gd` |
| Sol panel eser kuşağı | Başlangıç / Koşu |
| "Yeni düşman" mührü + çift dalga düğmesi | Dalga plaketi yanında |
| Arazi ve öğe ipuçları | Dünyada inceleme |
| Menzil halkası | Yükseltide altın kenar, su üstünde mavi kenar |
| İnanç Ağacı görünümü + İnanç / hak sayacı | — |
| Koşu sonu | Rekor + İnanç |

---

## 12. Uygulama planı (onaydan sonra)

### 12.0 Çalışma kurulumu (7 Ara)
- **Neon A ve Neon B** iki ayrı oturum (K46). Her biri `work/<görev>/TASK.md` ile, `tools/bg.sh` altında çalışır.
  Yalnız kendi dosya listesine dokunur.
- **Claude izleyicisi (K48):** `work/run_v3/` klasörü (`watchdog.conf`, `RESUME_PROMPT`, `HEARTBEAT`) +
  `rc-session-watchdog@run_v3.timer` (30 dk).
  - Claude her adımda `HEARTBEAT`'e dokunur. Kalp atışı 45 dk eskirse oturum kaldığı yerden sürdürülür.
  - Kota dolduysa sıfırlanma saatini bekler (`tools/session_watchdog.sh`).
  - İş bitince `DONE` yazılır.
- **Token tasarrufu (K47):** web araştırması, kaynak tarama ve uzun özetler ücretsiz modellere verilir (yalıtılmış
  kopya). Claude yalnız sonucu okur.

### 12.1 İş bölümü (K40: yalnız Claude + Neon)
- **Claude:**
  - Tasarım ve veri şemaları; DECISIONS kayıtları.
  - Kural çekirdeği: koşu akışı, yönetmen, ekonomi, çarşı kuralları, eser efektleri, İnanç motoru.
  - Python eşliği.
  - Bütün UI.
  - Neon işinin incelemesi.
  - Model tasarımları.
- **Neon** (`tools/agy_run.sh`, Gemini 4 Neon High, `work/<görev>/TASK.md`):
  - Tasarımı belli, sınırları net modüller: şerit üreteci, olay motoru + 30 olay verisi, gezgin tüccar ve vitrin
    mantığı, eser verisi ve metinleri, ağaç verisi (Claude'un tablosundan), model üretimi (Claude'un tarifinden,
    voksel hattı).
  - Neon tasarım kararı vermez; açık görsel soruları rapora yazar.
- **Neon dersleri** (2 Ara): Neon bir kayıt kırılması ve sessiz sayı sapması üretmişti. Bu yüzden:
  - Neon'un her teslimi sonrası Claude farkı karar ve tasarım belgesiyle satır satır karşılaştırır.
  - Tam Godot suiti Claude'da koşar.
  - Neon'un ortak dosyaları canlı düzenlediği anlarda Claude kendi denemelerini bir kopyada yapar.

### 12.2 İş paketleri (bağımlılık sırasıyla)
| İP | İş | Sahip | Ana dosyalar | Kapı (testler) |
|---|---|---|---|---|
| 0 | `run_v3` bayrağı, `data/run_v3.json`, şemalar, DECISIONS | Claude | `data/run_v3.json`, `docs/DECISIONS.md` | Şema testi |
| 1 | Koşu akışı: 6 harita, geçiş, taşıma, söküm, fiyat sıfırlama, yuvalar açık | Claude | `scripts/game.gd` (`_next_map`, `_clear_run`), `scripts/world/campaign.gd` | Taşıma, söküm, kayıt testleri |
| 2 | Şerit üreteci + arazi + öğe yerleşimi | **Neon** | `scripts/world/strip_gen.gd`, `data/map_elements_v1.json`, `tests/world/validate_strip.gd` | 300 tohum × 2 × 3; galeri çekimi |
| 3 | Yönetmen v3: takvim, kademe, tanıtım, açılış, elit, çift dalga, kaçış | Claude | `wave_director.gd`, `enemy_camps.gd`, `data/bestiary_v1.json` | Takvim ve tanıtım testleri + Python |
| 4 | Arazi ve öğe etkileri (kombat kancaları) | Claude | `scripts/combat.gd` kancaları, `rules/python/` | Eşlik testleri |
| 5 | Çarşı, gezgin tüccar, vitrin, paket laneti | **Neon** (mantık), Claude (kurallar ve UI) | `scripts/merchants.gd`, `data/merchants_v3.json` | Çarşı testleri |
| 6 | Olay motoru + 30 olay + lanetler | **Neon** (motor + veri), Claude (sayı onayı + UI) | `scripts/events.gd`, `data/events_v1.json` | Efekt testleri |
| 7 | Eser kataloğu v3 + başlangıç eserleri | Claude (efektler + Python), **Neon** (veri, metin, ikon listesi) | `data/artifacts_v3.json`, `scripts/artifacts.gd` | Eser testleri + eşlik |
| 8 | İnanç + ağaç + göç | Claude (motor), **Neon** (düğüm verisi) | `scripts/meta/*`, `data/meta/faith_tree_v1.json`, `tools/tree_layout_check.py` | Düzlemsellik, göç, kazanç |
| 9 | Modeller: rıhtım, buz kaidesi, öğeler, lav, kristal | Claude (tarif), **Neon** (üretim) | `production/…`, `assets/props/` | Voksel kuralı, makbuz, GPU çekimi |
| 10 | UI: koşu başı, geçiş, yükleme, ödül, olay, çarşı, sol panel, ağaç görünümü, menzil halkaları | Claude | `ui/*` | UI suiti, 5 görünüm boyutu |
| 11 | Yükleme hızı: ölçüm, önden üretim, havuzlar | Claude | `game.gd`, `world_builder.gd` | Geçiş ≤ 1,5 sn ölçümü |
| 12 | Kabul: tam suit, GPU, sandbox, `import_check`, `verify_layout` | Claude | — | AGENTS.md kabul listesi |

**Denge** (K32): uzun bot ölçümü yapılmaz. Sayılar `BALANCE.md`'deki akıl yürütmeyle verilir, kullanıcı oynayarak
test eder. Testler yalnız doğruluk içindir: kural uygulandı mı, kayıt bozuldu mu, eşlik var mı.

### 12.3 Çalışma düzeni
- **Paralel çalışma:**
  - Önce İP 0–1 (Claude) ve İP 2 (Neon).
  - Sonra İP 3–4 (Claude) ile İP 5–6 (Neon).
  - Sonra İP 7–9.
  - En son İP 10–12.
- **Kapılar:** her İP kendi testleri yeşil olmadan kapanmaz. Neon'un her teslimi sonrası tam Godot suiti.
- **Makine yükü:** tek seferde tek ağır iş (GPU suiti ile Neon aynı anda değil). Godot `flock` kilidinden, uzun işler
  `tools/bg.sh` ile. Testler sessiz.
- **Kayıt:** TODO.md her İP'de Türkçe güncellenir. Commit atılmaz (kullanıcı istemedikçe).
- **Durma kuralları:**
  - Bir İP kapısını 2 denemede geçemezse işaretlenir, sıradaki bağımsız İP'ye geçilir.
  - Neon'un kotası biterse (`bg.sh` günlüğünde 429) işi Claude devralır.

### 12.4 Gerçekçi beklenti
Bu kapsam 5 yeni sistem + 3 tam yeniden yazım + model ve UI işi. Bir gecede hepsi bitmez. Gece hedefi, sırasıyla:
1. İP 0–6 oynanabilir.
2. İP 7–8 veri ve motor düzeyinde.
3. Modeller ve UI'ın bir kısmı.

Sabah raporu her İP için: bitti mi, test sayısı, açık kalanlar.

---

## 13. Kalkanlar ve eski kayıtlar

**`run_v3` koşularında kalkanlar:**
- 7 yapı türü.
- Sis açma ve keşif ışığı.
- Roads_v1 4 yollu harita ve 15 / 15 / 16 takvimi.
- `kind_first_*` tabloları.
- Erken çağrı ve pasif mana.
- Envanter, cephanelik ve eser yuva kilitleri.
- Yol kenarı gezgin tüccarları.
- Lütuf + Uzmanlık ağaçları (hesapta İnanç'a göç).
- Eski 68 eser.

Eski kod hemen silinmez; bayraksız kayıtlar ve eski testler için kalır. v3 kararlı olunca, kullanıcı onayıyla ayrı
bir temizlik işinde kaldırılır.

**Kayıt alanları:**
- Hesap: `faith`, `faith_level`, `rights`, `bestiary`, `mastered_starts`, `max_tier`.
- Koşu: `run_v3`, `catalogue`, `curses`, `seal`, `start_artifact`.

Eski kayıtlar değişmeden yüklenir.

## 14. Ertelenenler

- **Aktif yetenekler (K27).** Kullanıcının notu: tıkla, orada olsun; nişan ya da 1× yavaşlatma yok; en son iş.
  Önceki taslaktaki 12 yetenek fikri ileride başlangıç noktası olur. Bu planda kod yok.
- **Olay koleksiyon ekranı.**
- **Eski sistemlerin kod temizliği** (§ 13).

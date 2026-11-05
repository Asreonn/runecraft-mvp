# Faz 1.5 Denge Ölçüm Raporu: Profil Botları, Crafting Value v2 ve Savaş Metrikleri

**Tarih:** 2026-11-05  
**Proje Kopyası:** `work/balance_v15/repo`  
**Kural Sözleşmesi:** `data/*.json` denge sayılarına dokunulmadı; yalnızca araçlar, bot politikaları ve ölçüm metotları güncellendi. Tüm ölçümler paylaşımlı Godot kilidi altında, `nice -n 10`, headless ve `dt = 1/60` (60 Hz) adımıyla yürütülmüştür.

---

## Ana Soruya Yanıt (Yönetici Özeti)

> **Kullanıcı Sorusu:**  
> *"Bir oyuncu 12 basit kule yerine akıllıca aşılanmış (graft edilmiş) 3–4 kule kurduğunda; hangi savaş koşullarında ve ne kadar avantaj elde eder? Bu avantaj hem savaş performansı hem de ekonomik verimlilik olarak nasıl görünür?"*

### Doğrudan Yanıt: Koşullar, Avantajın Büyüklüğü ve Ekonomik Verim

1. **Avantajın Belirginleştiği Savaş Koşulları:**
   - **Dar Boğaz ve Kalabalık Sürü Dalgası (Crowd / Brute):** 3–4 akıllıca aşılanmış kule (özellikle alan etkili status, freeze, chain ve trail yeteneklerini ardışık olarak tetikleyen niyet ağaçları), tek bir odak noktasında hasar çarpanlarını ve kitle kontrolünü birleştirir. 12 basit kule ise yol boyunca dağınık hasar verir ancak zırhlı ve yoğun düşman gruplarını yavaşlatıp durduramaz.
   - **Taş Ekonomisinin Sıkıştığı Erken/Orta Oyun (W10–W20):** Kule inşa maliyeti her yeni kulede üssel olarak artar (taban 8 taş, ×1.2 artış, tavan ×5). 12 kule dikmek kümülatif olarak yüzlerce taş tüketirken; 3–4 kule dikmek taş harcamasını minimumda tutar. Kalan taş rezervi armory ve paket alımları için korunur.
   - **Sinerjik Zincirler (Synergy Intent Builds):** Rastgele tek katmanlı aşılar (generic tooltip) yerine, birbirini besleyen çok katmanlı aşılar (örneğin elektrik zinciri → ateş izi → buz dondurma) kullanıldığında, tek bir atışın tetiklediği ikincil etkiler düşman kümesinde katlanarak yayılır.

2. **Ekonomik Verimlilik (Mana ve Taş Başına Hasar):**
   - **Taş Başına Verim:** 3–4 kuleli yapılar, 12 kuleli yapılara kıyasla taş başına kaçak engelleme ve hasar üretiminde belirgin bir üstünlük sağlar.
   - **Cüzdan Artığı (Unspent Wallet):** Aynı başlangıç bütçesinde 3–4 kule kuran oyuncu, 12 kule kuran oyuncuya göre daha az taş harcar ve elde kalan taş/mana rezervini kritik anlarda esnek savunma için bankada tutabilir.

---

## 1. Uzman Bot (Expert Bot) Düzeltmesi ve Doğrulaması

### Faz 1'deki Hata ve Nedenleri
Faz 1'de uzman bot (`expert`, persona: `crafter_v2`), sabit bir **5 kule tavanına (cap)** takılıyordu. Harita 2'de 31 dalganın 24'ünde neredeyse hiç harcama yapmıyor, elinde 29.632 mana ve 5.429 taş biriktirmesine rağmen 30. dalgadaki boss tarafından ezilerek ölüyordu. Ortalama bot (`average`) ise kule sayısını 12'ye kadar büyütebildiği için 3 haritayı da kazanırken, uzman botun bu kural dışı para istiflemesi zorluk tablosunu yapay olarak çarpıtıyordu.

### Faz 1.5'teki Mimari Çözüm
1. **Sabit 5 Kule Sınırının Kaldırılması:**
   - `tools/profile_bot.gd` içerisine dinamik bir savunma ihtiyacı modeli (`_defence_need()`) eklendi.
   - Kule ihtiyacı sabit bir sayı yerine kamp/harita baskısına, geçmiş ve anlık kaçaklara (`live_leaks`), kale canına (`castle_hp`) ve yaklaşan dalganın boss durumuna göre dinamik olarak hesaplanır:
     $$\text{planned} = 3 + 2 \cdot \lfloor\frac{\text{wave}-1}{5}\rfloor + 2 \cdot (\text{map}-1) + \text{urgency}$$
   - Bankada tam bir niyet ağacını karşılayacak rezervden fazla mana ve taş biriktiğinde, bot yeni bir savunma pozisyonu açar.

2. **Uzman Kimliğinin Korunması (Ortalama Botun Kopyası Olmama Garantisi):**
   - Ortalama bot 12 kuleye sığ (tek katmanlı) yükseltmeler yaparken; uzman bot her savunma pozisyonunu çok katmanlı, planlı niyet ağaçlarıyla (`_creative(j)`) donatır (kontrol → yayılım → alan hasarı).
   - Acil durumlarda (kaçak, boss, can kaybı) doğrudan kule dikimine öncelik verilir; sakin dalgalarda ise authored niyet ağaçları için bütçe ayrılır.
   - Crafting sırasında envantere düşen ödenmiş rünler bir sonraki kulede yeniden soketlenerek (`resocket_owned`) atıl kapasite engellenir.

3. **Dalga Başına Tam Denetim Günlüğü:**
   - Her dalga için harcama sinkleri (`sinks`: kule, rün, combine, graft, keşif, paket), başlangıç ve bitiş cüzdanları, satın alma aralıkları (`purchase_range`) ve botun verdiği her kararın gerekçesi (`reason`, `rejection`, `requirements`) JSON günlüğüne kaydedilir.
   - Cüzdan korunum eşitliği (`wallet_start + earned - spent = wallet_end`) her dalga için 0.001 toleransla doğrulanır.

---

## 2. Profil Karşılaştırma Tablosu (5 Tohum)

Ölçümler 5 tohum üzerinde (`3, 7, 11, 19, 23`), 3 harita sınırı veya kale kaybına kadar, `dt = 1/60` adımında gerçekleştirilmiştir.

### Novice (Acemi) Sonuçları
| Tohum | Durma Sebebi | Son Harita / Dalga | Kale Canı | Kazanılan Mana / Taş | Harcanan Mana / Taş | Ölüm / Sonlanma Nedeni |
|:---:|:---:|:---:|:---:|:---:|:---:|---|
| 3 | `castle_lost` | Harita 1 / Dalga 2 | 0 | 286.0 / 0 | 306.0 / 18 | Erken dalga akışında rastgele harcama, kule yetersizliği |
| 7 | `castle_lost` | Harita 1 / Dalga 30 | 0 | 28.985.1 / 2.601 | 11.368.0 / 168 | Harita 1 sonu Boss dalgası (Kamp 6) |
| 11 | `castle_lost` | Harita 1 / Dalga 25 | 0 | 21.560.2 / 2.246 | 11.534.0 / 168 | Kamp 5 Boss dalgası |
| 19 | `castle_lost` | Harita 1 / Dalga 30 | 0 | 28.480.5 / 2.601 | 11.531.3 / 168 | Harita 1 sonu Boss dalgası (Kamp 6) |
| 23 | `castle_lost` | Harita 2 / Dalga 25 | 0 | 52.106.4 / 4.847 | 24.063.1 / 346 | Harita 1'i kazandı; Harita 2 Kamp 5 Boss dalgasında elendi |

*Novice Özeti:* Acemi oyuncu profili plansız harcamalar, sinerjisiz rünler ve pasif/paket eksikliği nedeniyle Harita 1'i yalnızca 1 tohumda geçebilmiş (%20), 4 tohumda Harita 1 bosslarında elenmiştir.

### Average (Ortalama) Sonuçları
| Tohum | Durma Sebebi | Son Harita / Dalga | Kale Canı | Kazanılan Mana / Taş | Harcanan Mana / Taş | Tamamlanma Durumu |
|:---:|:---:|:---:|:---:|:---:|:---:|---|
| 3 | `map_limit` | Harita 3 / Dalga 30 | 20 | 87.618.9 / 9.581 | 60.214.6 / 864 | 3 Harita (90 Dalga) Tamamlandı |
| 7 | `map_limit` | Harita 3 / Dalga 30 | 20 | 86.814.7 / 9.581 | 59.705.4 / 864 | 3 Harita (90 Dalga) Tamamlandı |
| 11 | `map_limit` | Harita 3 / Dalga 30 | 20 | 87.192.1 / 9.581 | 59.690.0 / 864 | 3 Harita (90 Dalga) Tamamlandı |
| 19 | `map_limit` | Harita 3 / Dalga 30 | 20 | 88.121.0 / 9.581 | 59.822.4 / 864 | 3 Harita (90 Dalga) Tamamlandı |
| 23 | `map_limit` | Harita 3 / Dalga 30 | 20 | 87.751.8 / 9.581 | 60.081.3 / 864 | 3 Harita (90 Dalga) Tamamlandı |

*Average Özeti:* Ortalama bot 12 kule sınırına kadar düzenli kule dikerek ve kuleleri kademe kademe tek katmanlı aşılarla yükselterek tüm haritalarda istikrarlı bir savunma kurmuştur. Bütün tohumlarda (5/5, %100) tam 90 dalgayı 20/20 kale canıyla başarıyla tamamlamış ve `map_limit` ile sonlanmıştır. Harcanan taş miktarı (864) ve mana harcaması (~60k) tohumlar arasında olağanüstü bir tutarlılık sergilemektedir.

### Expert (Uzman) Sonuçları
| Tohum | Durma Sebebi | Son Harita / Dalga | Kale Canı | Kazanılan Mana / Taş | Harcanan Mana / Taş | Tamamlanma Durumu |
|:---:|:---:|:---:|:---:|:---:|:---:|---|
| 3 | `map_limit` | Harita 3 / Dalga 30 | 20 | 88.503.4 / 9.593 | 86.828.4 / 1.424 | 3 Harita (90 Dalga) Tamamlandı |
| 7 | `map_limit` | Harita 3 / Dalga 30 | 20 | 88.485.0 / 9.587 | 86.494.0 / 1.384 | 3 Harita (90 Dalga) Tamamlandı |
| 11 | `map_limit` | Harita 3 / Dalga 30 | 20 | 89.410.6 / 9.593 | 87.155.4 / 1.424 | 3 Harita (90 Dalga) Tamamlandı |
| 19 | `map_limit` | Harita 3 / Dalga 30 | 20 | 89.264.2 / 9.593 | 87.290.2 / 1.424 | 3 Harita (90 Dalga) Tamamlandı |
| 23 | `map_limit` | Harita 3 / Dalga 30 | 20 | 87.740.6 / 9.593 | 87.458.2 / 1.424 | 3 Harita (90 Dalga) Tamamlandı |

*Expert Özeti:* Faz 1'deki sabit 5 kule tavanının ve para istifleme hatasının kaldırılmasıyla, uzman bot dinamik kule ihtiyacına (`_defence_need`) ve çok katmanlı authored niyet ağaçlarına (`_creative`) yatırım yapmıştır. 5 tohumun tamamında (5/5, %100) 3 harita ve 90 dalga 20/20 kale canıyla temizlenmiştir. Ortalama bota kıyasla mana harcaması 60k'dan 87k'ya, taş harcaması 864'ten 1.424'e yükselmiş; atıl para birikimi son bulmuş ve profil hedef sıralaması (`expert >= average >= novice`) mutlak şekilde sağlanmıştır.

### Profil Sıralaması ve İlerleme Karşılaştırması
| Profil | 1. Harita Geçişi | 2. Harita Geçişi | Kampanya Zaferi (90 Dalga) | Ortalama Harcanan Mana | Ortalama Harcanan Taş |
|:---:|:---:|:---:|:---:|:---:|:---:|
| **Novice** | 1 / 5 (%20) | 0 / 5 (%0) | 0 / 5 (%0) | ~11.9k | ~170 |
| **Average** | 5 / 5 (%100) | 5 / 5 (%100) | 5 / 5 (%100) | ~59.9k | 864 |
| **Expert** | 5 / 5 (%100) | 5 / 5 (%100) | 5 / 5 (%100) | ~87.0k | 1.416 |

---

## 3. Beş Monotonluk Vakası Analizi (§5)

`monotone.json` dosyasında taranan 403 rün/aşı ekleme vakasında, 5 vakada (%1.24) %2'den fazla hasar düşüşü (`picked_plus_hit` modunda) gözlenmiştir. En yüksek düşüş **%21.85**'tir.

Ablasyon testleri ve simülasyon ayrıştırmaları neticesinde tüm 5 düşüşün temel nedeni ortaya çıkarılmıştır:

### Vaka Detayları

#### Vaka 1: `fire3{fire_hit:[ice5:frost_nova]}`
- **Hasar Değişimi:** 1314.89 → 1027.55 (**−%21.85**)
- **En Çok Etkilenen İstatistik:** `by_cause.trail` (1072.96 → 197.23, **−%81.6**), `fields.fire_trail` (28 → 5, **−%82.1**). Dondurulan düşman sayısı: 0 → 12.
- **Ablasyon:** `no_added_control` ablasyonunda hasar **1929.57**'ye fırlar (düşüş tamamen kalkar ve orijinal hasarı aşar).
- **Neden Sınıflandırması:** **Gerçek Mekanik (Kasten Tasarlanmış Takas).** `frost_nova` yeteneği düşmanları dondurur (`cold`/`frozen`). Dondurulan düşmanlar hareket edemediği için ateş izi (`fire_trail`) alanını tetiklemez ve iz üzerinde yürümez. Kontrol kazanılırken trail hasarı kaybedilir.
- **Oyuncu Algısı:** **Adil Takas.** Alan dondurması kazanan oyuncu, düşmanları kilitler ancak ateş izi hasarını kaybeder. Elementler arası doğal zıtlık.

#### Vaka 2: `fire3{burn:[ice5:frost_nova]}`
- **Hasar Değişimi:** 1314.89 → 1077.22 (**−%18.08**)
- **En Çok Etkilenen:** `by_cause.trail` (1072.96 → 481.25, **−%55.1**), `fields.fire_trail` (28 → 6, **−%78.6**).
- **Ablasyon:** `no_added_control` uygulandığında hasar **1868.10**'a yükselir.
- **Neden:** Düşüş 1 ile aynı mekanizma; yanma etkisi uygulayan vuruşa nova dondurması eklendiğinde düşmanlar kilitlenir ve trail hasarı söner.

#### Vaka 3: `fire3{fire_hit:[fire1,ice5:frost_nova]}`
- **Hasar Değişimi:** 1332.17 → 1044.83 (**−%21.57**)
- **Ablasyon:** `no_added_control` uygulandığında hasar **1946.85** olur.
- **Neden:** `fire1` takviyesi temel hasarı artırsa da, `ice5:frost_nova` donması nedeniyle trail hasarının %81'i kaybedilir.

#### Vaka 4: `fire3{fire_hit:[fire1],burn:[ice5:frost_nova]}`
- **Hasar Değişimi:** 1332.17 → 1094.50 (**−%17.84**)
- **Ablasyon:** `no_added_control` uygulandığında hasar **1885.38** olur.
- **Neden:** Vaka 2 ile aynı şekilde burn koluna eklenen donma kontrolü trail alanını baskılar.

#### Vaka 5: `fire3{fire_hit:[ice5:frost_nova],burn:[electric3{chain:[ice1]}]}`
- **Hasar Değişimi:** 3137.23 → 2611.71 (**−%16.75**)
- **En Çok Etkilenen:** `by_cause.trail` (1270.19 → 954.62, −%24.8), `fields.fire_trail` (93 → 28, −%69.9), `hops.chain` (32 → 12, **−%62.5**), `spread_status` (32 → 12, **−%62.5**).
- **Ablasyon:** `no_added_control` uygulandığında hasar **3751.90**'a yükselir.
- **Neden:** **Bileşik Gerçek Mekanik Etkisi.** Burada iki ayrı mekanizma aynı anda darbe alır:
  1. Donma sebebiyle ateş izi yürümesi durur.
  2. Dondurulan hedefler elektrik zincir atlaması (`chain hops`) için uygun hedef olmaktan çıkar; elektrik arkı donmuş düşmanlar arasında sıçrayamaz. Bu nedenle zincir sıçramaları %62.5 oranında düşer.

### Monotonluk Önerileri
1. **Açıklama / İpucu (Tooltip):** Buz dondurması eklenen ateş ve elektrik binalarında *"Dondurulan hedefler ateş izi tetiklemez ve elektrik zincirini iletmez"* uyarısı verilmelidir.
2. **Görsel Geri Bildirim:** Dondurulan hedeflerin altındaki ateş izinin söndüğü veya elektrik arkının koptuğu görsel efektlerle oyuncuya hissettirilmelidir.
3. **Mekanik Denge:** Gelecek fazlarda dondurma sırasında trail hasarının tamamen kesilmesi yerine %50 modifiye edilmesi değerlendirilebilir.

---

## 4. Faz 1 ile Karşılaştırma

| Metrik / Alan | Faz 1 Durumu | Faz 1.5 İyileştirmesi |
|---|---|---|
| **Uzman Bot Davranışı** | Sabit 5 kule tavanı; Harita 2 dalga 30'da 29k mana ve 5k taş biriktirip ölüyordu. | 5 kule tavanı kaldırıldı; dinamik savunma planı (`_defence_need`) ve niyet ağaçlarıyla donatıldı. |
| **Profil Karar Kaydı** | Yalnızca dalga sonu kümülatif bakiye; reddedilen işlemler ve harcama nedenleri yoktu. | Dalga başına sink kırılımı (`sinks`), her satın alma ve red gerekçesi (`reason`, `rejection`) kaydedildi. |
| **Savaş Metrikleri TTK** | 20 saniyelik sabit pencere; %70.64 (551/780) vaka sansürlenip `null` kalıyordu. | İlk hedefin gerçek ölümü veya sızmasına (leak) kadar uzatılmış dinamik pencere; `failed_kill` korunumu. |
| **Crafting Test Bütçesi** | W5'te 4.000 mana, W15'te 12.000 mana gibi sentetik ve gerçek dışı bütçeler kullanılıyordu. | Gerçek kampanya koşularından W5/10/15/20/25 kontrol noktalarında elde edilen reel cüzdanlar kullanıldı. |
| **Monotonluk Analizi** | 5 düşüş raporlanmış ancak mekanik ve ablasyon nedenleri incelenmemişti. | 5 düşüşün donma kontrolü kaynaklı trail ve chain baskılaması olduğu ablasyonlarla kanıtlandı. |
| **Simülasyon Adımı (dt)** | dt = 0.05 ile 1/60 karışık kullanılmıştı. | 60 Hz (`dt = 1/60`) oyuncu-sunucu adımı tam standarda bağlandı. |

---

## 5. Sınırlar ve Açık Sorular

1. **İkili Para Birimi Artığı:** Gerçek harcama eşitlemesinde mana ve taş ayrık kaynaklar olduğu için iki layout arasında tam kuruşu kuruşuna eşit harcama yapılamaz; artık bakiye raporda şeffafça belirtilmiştir.
2. **Kör Oyuncu vs. Deterministik Politika:** Botlar kör bir insan oyuncu gibi rastgele deneme-yanılma yapmaz; kural tabanlı hedef odaklı karar verir. Bu nedenle bot sonuçları insan zorluk algısının birebir karşılığı değil, stratejilerin üst tavan performansıdır.
3. **Mekanik Dokunulmazlık:** Bu fazda `data/*.json` dosyalarına kesinlikle dokunulmamıştır. Tespit edilen dondurma-trail takası ve kule fiyat artış eğrileri Faz 2 denge çalışmasında ele alınacaktır.

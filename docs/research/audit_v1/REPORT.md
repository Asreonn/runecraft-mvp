# Audit v1: satın alma botu ve buz tetikleme ölçümleri

Tarih: 2026-11-02. Tüm rakamlar audit kopyasında, Godot headless, gerçek runtime üzerinden üretildi. Bu rapor karar ya da sayı değişikliği değildir; aday araştırmaları ayrı listeler.

## A — Satın alma botu

### Kabul edilmiş 12 koşu: dalga bazında durum

Üç tohum (3/17/42) × dört gerçek Mana yatırım seviyesi (0–3); her koşu 25 dalgayı tamamladı. Aşağıdaki hücrelerde ortalama ve gözlenen aralık var. `HP` satır sonu dalga HP’sidir; sızıntılar 0 olduğu için sabit kaldı.

| Dalga | Öldürme ort. (aralık) | Kaçak ort. (aralık) | Kale HP aralığı | Kule ort. | Gerçek DPS ort. |
| --- | --- | --- | --- | --- | --- |
| 1 | 12.0 (12–12) | 0.0 (0–0) | 20–20 | 3.0 | 2.9 |
| 2 | 15.0 (15–15) | 0.0 (0–0) | 20–20 | 5.0 | 4.2 |
| 3 | 18.0 (18–18) | 0.0 (0–0) | 20–20 | 6.0 | 6.3 |
| 4 | 21.0 (21–21) | 0.0 (0–0) | 20–20 | 6.0 | 8.1 |
| 5 | 25.0 (25–25) | 0.0 (0–0) | 20–20 | 6.0 | 10.8 |
| 6 | 27.0 (27–27) | 0.0 (0–0) | 20–20 | 6.0 | 13.7 |
| 7 | 30.0 (30–30) | 0.0 (0–0) | 20–20 | 6.0 | 18.4 |
| 8 | 33.0 (33–33) | 0.0 (0–0) | 20–20 | 9.0 | 24.7 |
| 9 | 36.0 (36–36) | 0.0 (0–0) | 20–20 | 9.0 | 27.8 |
| 10 | 40.0 (40–40) | 0.0 (0–0) | 20–20 | 9.0 | 34.0 |
| 11 | 42.0 (42–42) | 0.0 (0–0) | 20–20 | 9.0 | 49.6 |
| 12 | 45.0 (45–45) | 0.0 (0–0) | 20–20 | 9.0 | 59.2 |
| 13 | 48.0 (48–48) | 0.0 (0–0) | 20–20 | 12.0 | 68.1 |
| 14 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 88.4 |
| 15 | 52.0 (52–52) | 0.0 (0–0) | 20–20 | 12.0 | 93.6 |
| 16 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 125.5 |
| 17 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 150.5 |
| 18 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 180.2 |
| 19 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 211.6 |
| 20 | 52.0 (52–52) | 0.0 (0–0) | 20–20 | 12.0 | 192.3 |
| 21 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 305.7 |
| 22 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 329.1 |
| 23 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 381.1 |
| 24 | 51.0 (51–51) | 0.0 (0–0) | 20–20 | 12.0 | 428.9 |
| 25 | 52.0 (52–52) | 0.0 (0–0) | 20–20 | 12.0 | 348.3 |

### Gerçek satın alma defteri ve taşlar

Kabul edilen bot `hybrid` modundadır. Kategori toplamları aynı yatırım seviyesindeki üç tohum için mana bazında toplanmıştır. `Mana yatırım maliyeti` ayrıca gösterilir ve defter kategorileriyle örtüşür: yatırımın gövde/graft alımı ve derece yükseltmeleri zaten kule/yükseltme/graft satırlarında sayılır. Taş masrafı ayrı para birimidir.

| Mana yatırım adedi | Kulede G1 rünleri (mana) | Derece yükseltmeleri (mana) | Mana graftleri (mana) | Zincir graftleri (mana) | Pasif paket (mana) | Mana yatırım maliyeti* | W25 taş stoku |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 1618 | 30362 | 0 | 11464 | 0 | 0 | 1331–1331 |
| 1 | 1577 | 39737 | 0 | 12037 | 0 | 3105 | 1501–1779 |
| 2 | 1573 | 40201 | 4017 | 12601 | 0 | 7416 | 1983–2191 |
| 3 | 1590 | 40916 | 8114 | 12408 | 0 | 11756 | 2055–2202 |

*Sütunlar yatırım seviyesi başına 3 tohumun toplamıdır. Yatırım maliyeti sütunu örtüşür: i1’de Mana gövdesi, i2–i3’te ek Mana graftlerinin maliyeti/yükseltmeleri zaten ilgili gider kategorilerinde kayıtlıdır. Kule taş masrafı ayrı para birimidir; aşağıdaki stok satırlarında kümülatif harcama ayrıca var.

### Mana getirisi ve savunmadan vazgeçme

Kabul koşusu `mana_mode=hybrid`: ilk yatırım Mana gövdesi, sonraki ikisi Mana G5 graftidir. Yatırımın kendi kaynak defteri `earned`, gerçek satın alma maliyeti `cost` ve raporlanan geri ödeme dalgasını kullanır. Savunma fırsat maliyeti eşlenik tohumda `iN` ile `i(N−1)` dalga çıktılarının farkıdır; eksi değer yatırım senaryosunun daha az öldürdüğünü gösterir. DPS farkı, yatırımın dalgasından başlayıp W25’e kadar olan dalgaların ortalamasıdır.

| Artımlı yatırım | Maliyet ort. | W25 kaynak getirisi ort. | Getiri−maliyet | Tohum başına payback W | Sonraki dalgalar Δ öldürme | Δ gerçek DPS ort. | Δ kaçak |
| --- | --- | --- | --- | --- | --- | --- | --- |
| #1 | 1035 | 9320 | +8285 | 18,16,17 | +0.0 | -2.95 | +0.0 |
| #2 | 1339 | 4725 | +3386 | 16,18,13 | +0.0 | +2.33 | +0.0 |
| #3 | 1366 | 1745 | +379 | 23,22,None | +0.0 | -1.08 | +0.0 |

Yatırım #1 için payback W18/16/17; #2 için W16/18/13; #3 için W23/22/geri ödenmedi. JSON’daki kendi kaynak defterinden alındı (tablodaki dalga numaraları tohum sırasıyla 3,17,42). Üçüncü yatırımın `i3` ile `i2` farkı, yalnızca o yatırımın nedensel etkisini kusursuz izole etmez; bot alım sırası, aynı cüzdanla yapılabilen sonraki yükseltmeleri de değiştirir. Bu nedenle savunma farkı strateji paketi marjinalidir.

#### Eşlenik dalgalarda yatırımların savunma farkı

Hücre biçimi `öldürme farkı / gerçek DPS farkı`; her yatırım için `iN − i(N−1)` aynı tohumların dalga kayıtlarında karşılaştırıldı.

| Yatırım | W1–5 Δ kill/DPS | W6–10 Δ kill/DPS | W11–15 Δ kill/DPS | W16–20 Δ kill/DPS | W21–25 Δ kill/DPS |
| --- | --- | --- | --- | --- | --- |
| #1 | +0.0/+0.1 | +0.0/+0.8 | +0.0/+1.2 | +0.0/-1.3 | +0.0/-15.6 |
| #2 | — | +0.0/-0.5 | +0.0/+0.3 | +0.0/+1.2 | +0.0/+8.4 |
| #3 | — | +0.0/-0.5 | +0.0/-0.3 | +0.0/-0.8 | +0.0/-2.3 |

### Gerçekte erişilen kurulumlar

Kabul edilmiş kurulum anlık görüntüleri; dağılım 3 tohumun ortalaması. Sınıf/rarity/element sayıları gerçek RNG tohumlarıdır. `i0` Mana’sız rota, `i3` bir Mana gövdesi ve iki Mana G5 graftli rota. Recipe cell-eko etkili graftleri canonical metin olarak korunmuştur.

**i0 · W5:** kule ort. 6.0/12, cüzdan 159 mana, stok 93 taş; sınıf dağılımı volley 12/18, sharpshooter 6/18; rarity common/uncommon/rare/epic/legendary = 11/5/1/1/0; element kökleri electric:6, fire:3, ice:3, poison:3, water:3.

**i0 · W10:** kule ort. 9.0/12, cüzdan 230 mana, stok 298 taş; sınıf dağılımı volley 15/27, sharpshooter 12/27; rarity common/uncommon/rare/epic/legendary = 16/8/2/1/0; element kökleri electric:9, fire:3, hive:3, ice:3, light:3, poison:3, water:3.

**i0 · W15:** kule ort. 12.0/12, cüzdan 221 mana, stok 601 taş; sınıf dağılımı volley 18/36, sharpshooter 18/36; rarity common/uncommon/rare/epic/legendary = 21/11/3/1/0; element kökleri electric:9, fire:6, hive:3, ice:6, light:3, poison:3, volcano:3, water:3.

**i0 · W20:** kule ort. 12.0/12, cüzdan 373 mana, stok 966 taş; sınıf dağılımı volley 18/36, sharpshooter 18/36; rarity common/uncommon/rare/epic/legendary = 21/11/3/1/0; element kökleri electric:9, fire:6, hive:3, ice:6, light:3, poison:3, volcano:3, water:3.

**i0 · W25:** kule ort. 12.0/12, cüzdan 297 mana, stok 1331 taş; sınıf dağılımı volley 18/36, sharpshooter 18/36; rarity common/uncommon/rare/epic/legendary = 21/11/3/1/0; element kökleri electric:9, fire:6, hive:3, ice:6, light:3, poison:3, volcano:3, water:3.

**i3 · W5:** kule ort. 6.0/12, cüzdan 1164 mana, stok 93 taş; sınıf dağılımı volley 12/18, sharpshooter 6/18; rarity common/uncommon/rare/epic/legendary = 11/5/1/1/0; element kökleri electric:3, fire:3, ice:3, mana:3, poison:3, water:3.

**i3 · W10:** kule ort. 9.0/12, cüzdan 199 mana, stok 415 taş; sınıf dağılımı volley 15/27, sharpshooter 12/27; rarity common/uncommon/rare/epic/legendary = 16/8/2/1/0; element kökleri electric:6, fire:3, hive:3, ice:3, light:3, mana:3, poison:3, water:3.

**i3 · W15:** kule ort. 12.0/12, cüzdan 270 mana, stok 914 taş; sınıf dağılımı volley 18/36, sharpshooter 18/36; rarity common/uncommon/rare/epic/legendary = 21/11/3/1/0; element kökleri electric:6, fire:6, hive:3, ice:6, light:3, mana:3, poison:3, volcano:3, water:3.

**i3 · W20:** kule ort. 12.0/12, cüzdan 439 mana, stok 1520 taş; sınıf dağılımı volley 18/36, sharpshooter 18/36; rarity common/uncommon/rare/epic/legendary = 21/11/3/1/0; element kökleri electric:6, fire:6, hive:3, ice:6, light:3, mana:3, poison:3, volcano:3, water:3.

**i3 · W25:** kule ort. 12.0/12, cüzdan 9104 mana, stok 2136 taş; sınıf dağılımı volley 18/36, sharpshooter 18/36; rarity common/uncommon/rare/epic/legendary = 21/11/3/1/0; element kökleri electric:6, fire:6, hive:3, ice:6, light:3, mana:3, poison:3, volcano:3, water:3.

#### Rarity / class toplamı (kule snapshot gözlemleri)

Tekil kule değil, snapshot başına kayıt sayılır; aynı kule birden çok dalgada tekrar görünür.

| Yatırım | Snapshot sayısı | Volley | Sharpshooter | Common | Uncommon | Rare | Epic | Legendary | Recipe kök sayımı |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 153 | 81 | 72 | 90 | 46 | 12 | 5 | 0 | electric 42, fire 24, ice 24, poison 15, water 15, light 12, hive 12, volcano 9 |
| 1 | 153 | 81 | 72 | 90 | 46 | 12 | 5 | 0 | electric 27, fire 24, ice 24, mana 15, poison 15, water 15, light 12, hive 12, volcano 9 |
| 2 | 153 | 81 | 72 | 90 | 46 | 12 | 5 | 0 | electric 27, fire 24, ice 24, mana 15, poison 15, water 15, light 12, hive 12, volcano 9 |
| 3 | 153 | 81 | 72 | 90 | 46 | 12 | 5 | 0 | electric 27, fire 24, ice 24, mana 15, poison 15, water 15, light 12, hive 12, volcano 9 |

### Bot stres testleri

Varyantlar gerçek satın alma botunun kopyasında çalıştırıldı (`econ_bot_audit.gd`); eklenen CLI kontrolleri yalnız görev kopyasında: `--tower-cap`, `--upgrade-after`, `--no-grafts`, `--wrong-elements`, `--random-order`, `--no-volley`. 25 dalga sınırı nedeniyle devam ediyor gibi görünen koşuların W25 HP’si raporlanır.

| Varyant · seed 3 | Tamamlanan dalga | Düşüş dalgası | Son HP | Kaçak toplam | HP kaybı/dalga |
| --- | --- | --- | --- | --- | --- |
| few3 | 20 | 21 | 0 | 20 | W20:12, W21:8 |
| late10 | 25 | yok | 20 | 0 | yok |
| nograft | 25 | yok | 20 | 0 | yok |
| novolley | 25 | yok | 2 | 18 | W24:4, W25:14 |
| random | 25 | yok | 20 | 0 | yok |
| weak3 | 7 | 8 | 0 | 20 | W6:1, W7:12, W8:7 |
| wrong | 23 | 24 | 0 | 20 | W21:1, W22:2, W23:10, W24:7 |

Stres kanıtı: 3 kule + yükseltmesiz oyuncu W6’da ilk canı kaybetti (−1), W8’de yenildi (W7 −12, W8 −7; toplam 20 kaçak); seed 17’de de W8’de düştü (W7 −9, W8 −11). Yalnız 3 kule ve olağan yükseltme sırası seed 3/17/42’nin tümünde W21’de yenildi (19–20 kaçak; seed17’de ilk kaçak W19’da). Yanlış fire/stone sırası W21–24 arasında 20 can yedi ve W24’te yenildi. Volley kapatılınca seed3’te 18 kaçakla W25 sonunda 2 HP, seed17’de 5 kaçakla 15 HP kaldı. 6 kule, W10’a ertelenmiş yükseltme, graftsiz, rastgele sıra seed 3 koşularında 25/25 ve HP20. Graftsiz koşu, `--investments 0` ve tüm graftleri kapatır; mevcut bot Mana yatırımı olmadan da zincir graft satın alabiliyorsa ilgili varyantta bu da kapalıdır.

#### Dalga-temelli Mana bütçesi ve taş temposu (i0 ve i3, ortalama)

| Anlık görünüm | Mana cüzdanı | Brüt gelir | Kümülatif mana harcama | Kazanılan taş | Kümülatif harcanan taş | Taş cüzdanı |
| --- | --- | --- | --- | --- | --- | --- |
| i0/W5 | 159 | 1513 | 1434 | 42 | 35 | 93 |
| i0/W10 | 230 | 3892 | 3742 | 63 | 67 | 298 |
| i0/W15 | 221 | 7107 | 6966 | 81 | 103 | 601 |
| i0/W20 | 373 | 10719 | 10426 | 81 | 103 | 966 |
| i0/W25 | 297 | 14699 | 14481 | 81 | 103 | 1331 |
| i3/W5 | 1164 | 1627 | 543 | 42 | 35 | 93 |
| i3/W10 | 199 | 5156 | 5037 | 94 | 67 | 415 |
| i3/W15 | 270 | 11021 | 10831 | 124 | 103 | 914 |
| i3/W20 | 439 | 18862 | 18503 | 133 | 103 | 1520 |
| i3/W25 | 9104 | 30034 | 21009 | 130 | 103 | 2136 |

### Sonuç: ideal rota mı, kolay düşman mı, güçlü kurulum mu?

Kabul botu başarılı bir arketiptir ama 12/12 sonucu tek başına “denge iyi” demez. Aynı gerçek alım yolunda Mana’sız rota da 25/25, kale 20/20 tamamladı; graftsiz, W10’a kadar yükseltmeyi erteleyen ve rastgele yapı sıralı koşular da seed 3’te tamamladı. Buna karşılık yalnız 3 kule ile normal yükseltme W21’de, yükseltmesiz 3 kule W8’de, Fire/Stone ağırlıklı yanlış sıra W24’te öldü; sharpshooter-only kurulum W25’te 18 can kaybetti. Bu aralık, bir yandan bazı makul stratejilerin aşırı güvenli olduğunu, diğer yandan düşmanların her kurulum için “kolay” olmadığını gösteriyor.

Kanıta en çok uyan yorum: botun kaynak toplama, 12 kuleye çıkma, volley/focus karması ve kademeli yükseltmeleri oyuncudan daha düzenli; güçlü kurulumlar dalga başına tüm düşmanları temizliyor. Volley kapatma ve 3 kule testleri savunma yapısının önemini gösteriyor. Mana yatırımları kendi kaynak defterinde kârlı görünse de #1 ortalama −2.95 DPS marjı taşıdı, #3’ün bir tohumu W25’e kadar maliyetini çıkaramadı; Mana’nın defansif fırsat maliyeti ayrıca dikkate alınmalı.

Bunlar “düşmanlar kesin kolay” veya “setup kesin aşırı güçlü” hükmü için yeterli değil: stres varyantları bot sürümü, tek tohumlu çoğu test ve tek klasik harita ile sınırlı. Sonraki test: aynı alışveriş/karar kuralları altında kör/naive insan rotaları, gerçek oyun karar süreleri, farklı harita/tohumlar; özellikle W15–25’te sınıf ve element karışımlarını eşlenik oynatmak. Sayı değişikliği adayı değil, araştırma hipotezi olarak `volley` ağırlığı, 12 kuleye erişim temposu, late-wave kill/DPS sıçraması ve Mana graftlerinin gecikmeli getirisi izlenmeli.


## B — Buz kombo deneyleri

76 gerçek sandbox koşusu: 19 reçete/kurulum × waves `from=3,8,13,20` (seed 3, classic, 100 sim-saniye, break 3, speed 3). Tek kule `at=8`, sınıf volley; ayrıca focus, ikili buz ve buz+elektrik çiftleri. Dalga modu gerçek paket/tür/HP artışını kullanır. Her koşunun JSON’unda enemy-ID başına ilk soğuk, ilk eşik donması, donma epizotları ve toplam donmuş süre bulunur. `Soğuk/dk` başvuru sıklığı; `donma/dk` doğrudan donma + nova olaylarını içerir.

Reçete karşılıkları: `ice1`–`ice5` düz buz; `ice5_freeze_electric3` = `ice5{freeze:[electric3]}`; `ice5_shards_electric3` = `ice5{ice_shards:[electric3]}`; `ice5_user_nested` = kullanıcının tam `ice5{ice_shards:[electric3{chain:[ice3]}]}`. `fire_ice_donor`, `electric_ice_donor`, `volcano_ice_donor`, `golem_ice_mini`, `hive_ice_mini` sırasıyla `fire5{fire_hit:[ice5]}`, `electric5{electric_hit:[ice5]}`, `volcano5{lava_blob:[ice5]}`, `golem5{golem_punch:[ice5]}`, `hive5{beetle_bite:[ice5]}`. `ice5_dual` iki ayrı G5 volley buz kulesi; `ice5_plus_electric` G5 buz + `electric5{electric_hit:[ice5]}`. `ice5_focus` aynı düz G5 buz reçetesi focus sınıfındadır. `mini_volcano_ice`, `mini_golem_ice`, `mini_hive_ice` sırasıyla gerçek grafted mini Volcano/Golem/Hive saldırısına Ice5 payload’ı verir. Fire/Electric burada mini türü değil, mini üreten host vuruşudur; spec’in summon listesinde Fire/Electric mini aileleri yoktur.

### Tüm kombo ve dalga başlangıçları

Hücre `soğuk/dk · (doğrudan donma + nova)/dk · en az bir kez donan%` biçimindedir; oranlar koşunun 100 sim-saniyesi üzerinden dakikaya ölçeklendi. G1–G2 soğuk mekanizmasını açmadığından 0 görünür. W20 başlangıcından sonraki 100 saniyelik ölçüm W22’ye kadar ilerler.

| Kombo | Başlangıç W3 | Başlangıç W8 | Başlangıç W13 | Başlangıç W20 |
| --- | --- | --- | --- | --- |
| electric_ice_donor | 162.6 · 94.8 · 42% | 304.2 · 343.2 · 91% | 605.4 · 1134.6 · 100% | 757.2 · 3290.4 · 100% |
| fire_ice_donor | 111.6 · 21.0 · 20% | 174.0 · 138.0 · 78% | 144.0 · 115.2 · 73% | 188.4 · 125.4 · 71% |
| golem_ice_mini | 31.2 · 1.8 · 8% | 25.8 · 12.0 · 48% | 47.4 · 34.2 · 83% | 54.6 · 35.4 · 71% |
| hive_ice_mini | 71.4 · 27.0 · 39% | 224.4 · 193.8 · 87% | 302.4 · 468.0 · 100% | 391.8 · 979.8 · 100% |
| ice1 | 0.0 · 0.0 · 0% | 0.0 · 0.0 · 0% | 0.0 · 0.0 · 0% | 0.0 · 0.0 · 0% |
| ice2 | 0.0 · 0.0 · 0% | 0.0 · 0.0 · 0% | 0.0 · 0.0 · 0% | 0.0 · 0.0 · 0% |
| ice3 | 82.2 · 13.2 · 56% | 97.2 · 13.2 · 39% | 132.6 · 19.2 · 44% | 176.4 · 29.4 · 46% |
| ice4 | 170.4 · 27.0 · 52% | 98.4 · 14.4 · 55% | 137.4 · 18.0 · 42% | 180.6 · 28.2 · 44% |
| ice5 | 146.4 · 70.2 · 41% | 105.6 · 75.6 · 85% | 147.6 · 110.4 · 75% | 193.8 · 129.0 · 81% |
| ice5_dual | 161.4 · 83.4 · 48% | 286.8 · 363.0 · 96% | 288.0 · 346.8 · 67% | 388.2 · 358.2 · 69% |
| ice5_focus | 116.4 · 39.0 · 52% | 73.2 · 57.6 · 82% | 112.2 · 99.0 · 96% | 162.6 · 97.8 · 94% |
| ice5_freeze_electric3 | 121.2 · 50.4 · 20% | 183.0 · 176.4 · 75% | 147.6 · 110.4 · 75% | 193.8 · 129.0 · 81% |
| ice5_plus_electric | 161.4 · 83.4 · 48% | 339.0 · 324.0 · 86% | 627.6 · 919.8 · 88% | 987.6 · 3632.4 · 100% |
| ice5_shards_electric3 | 142.2 · 70.8 · 41% | 105.6 · 75.6 · 85% | 147.6 · 110.4 · 75% | 193.8 · 129.0 · 81% |
| ice5_user_nested | 153.0 · 71.4 · 41% | 115.2 · 85.8 · 79% | 147.6 · 110.4 · 75% | 193.8 · 129.0 · 81% |
| mini_golem_ice | 146.4 · 48.6 · 21% | 274.2 · 274.2 · 84% | 667.2 · 1137.6 · 100% | 1008.6 · 4735.2 · 100% |
| mini_hive_ice | 169.8 · 81.6 · 42% | 314.4 · 351.0 · 89% | 670.8 · 1268.4 · 89% | 780.6 · 3838.8 · 100% |
| mini_volcano_ice | 117.6 · 31.8 · 22% | 257.4 · 239.4 · 78% | 681.6 · 1147.8 · 100% | 2480.4 · 8566.2 · 100% |
| volcano_ice_donor | 53.4 · 10.8 · 18% | 103.8 · 83.4 · 47% | 221.4 · 322.2 · 90% | 254.4 · 400.2 · 86% |

### Eşik, donma süresi ve zincir etkileri

`Gecikme`, ilk cold uygulamasından aynı düşmanın kendi cold stack’inin eşiği sıfırladığı ilk donma örneğine kadardır; yalnız nova ile donmuş hedefleri eşik aşmış saymaz. `Donmuş/düşman`, ölçüm penceresinde en az bir kez donmuş düşman başına donmuş zamanın birleşimidir. `Epizot`, doğrudan ve yarı süreli nova donmalarını ve süre uzatmalarını içeren fiilî donmuş dönem başına süreyi verir. Soğuk uygulaması, donmuş ölüm, shard ve mini doğumu dört başlangıcın toplamıdır; tek dalga sayısı değildir.

| Kombo | Donma? | İlk soğuk→eşik (sn) | Fiilî donma/epizot (sn) | Donmuş süre/donmuş düşman (sn) | En az bir kez donan payı | Donmuş ölüm | Parça | Parça ıskaladı | Mini doğumu | Mini soğuk uygulaması |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| electric_ice_donor | evet | 2.32 | 0.70 | 9.56 | 83.4% | 161 | 483 | 181 | 0 | 0 |
| fire_ice_donor | evet | 3.45 | 0.70 | 2.66 | 60.7% | 46 | 138 | 44 | 0 | 0 |
| golem_ice_mini | evet | 2.22 | 0.70 | 0.92 | 52.7% | 8 | 24 | 12 | 0 | 0 |
| hive_ice_mini | evet | 1.21 | 2.33 | 5.96 | 81.5% | 89 | 267 | 97 | 0 | 0 |
| ice1 | hayır | — | 0.00 | 0.00 | 0.0% | 0 | 0 | 0 | 0 | 0 |
| ice2 | hayır | — | 0.00 | 0.00 | 0.0% | 0 | 0 | 0 | 0 | 0 |
| ice3 | evet | 3.87 | 0.94 | 1.73 | 46.2% | 6 | 0 | 0 | 0 | 0 |
| ice4 | evet | 4.02 | 1.06 | 1.70 | 48.1% | 12 | 36 | 28 | 0 | 0 |
| ice5 | evet | 5.23 | 0.68 | 2.77 | 70.3% | 36 | 108 | 64 | 0 | 0 |
| ice5_dual | evet | 3.34 | 0.72 | 5.94 | 70.0% | 89 | 267 | 136 | 0 | 0 |
| ice5_focus | evet | 1.11 | 0.71 | 2.04 | 80.8% | 69 | 207 | 113 | 0 | 0 |
| ice5_freeze_electric3 | evet | 4.49 | 0.61 | 2.89 | 62.8% | 84 | 252 | 136 | 0 | 0 |
| ice5_plus_electric | evet | 4.16 | 0.77 | 10.37 | 80.3% | 137 | 411 | 136 | 0 | 0 |
| ice5_shards_electric3 | evet | 5.25 | 0.68 | 2.77 | 70.3% | 39 | 117 | 71 | 0 | 0 |
| ice5_user_nested | evet | 5.02 | 0.67 | 2.80 | 68.8% | 48 | 141 | 90 | 0 | 0 |
| mini_golem_ice | evet | 2.44 | 0.76 | 11.28 | 76.3% | 177 | 531 | 136 | 37 | 219 |
| mini_hive_ice | evet | 2.08 | 0.76 | 10.65 | 80.1% | 164 | 492 | 141 | 37 | 224 |
| mini_volcano_ice | evet | 1.27 | 1.13 | 7.00 | 74.9% | 180 | 540 | 79 | 42 | 347 |
| volcano_ice_donor | evet | 1.57 | 0.70 | 2.73 | 60.2% | 27 | 81 | 34 | 0 | 0 |

### Gözlem ve darboğazlar

- `ice1`: 4 başlangıçta toplam 0 soğuk uygulaması, 0 doğrudan donma, 0 nova. Ortalama en az bir kez donan payı 0.0%; eşik donması / gecikmesi yok.
- `ice2`: 4 başlangıçta toplam 0 soğuk uygulaması, 0 doğrudan donma, 0 nova. Ortalama en az bir kez donan payı 0.0%; eşik donması / gecikmesi yok.
- `ice3`: 4 başlangıçta toplam 814 soğuk uygulaması, 125 doğrudan donma, 0 nova. Ortalama en az bir kez donan payı 46.2%; ortalama eşik gecikmesi 3.87 sn (eşik donması yoksa uygulanamaz).
- `ice4`: 4 başlangıçta toplam 978 soğuk uygulaması, 146 doğrudan donma, 0 nova. Ortalama en az bir kez donan payı 48.1%; ortalama eşik gecikmesi 4.02 sn (eşik donması yoksa uygulanamaz).
- `ice5`: 4 başlangıçta toplam 989 soğuk uygulaması, 120 doğrudan donma, 522 nova. Ortalama en az bir kez donan payı 70.3%; ortalama eşik gecikmesi 5.23 sn (eşik donması yoksa uygulanamaz).
- `ice5_freeze_electric3`: 4 başlangıçta toplam 1076 soğuk uygulaması, 142 doğrudan donma, 635 nova. Ortalama en az bir kez donan payı 62.8%; ortalama eşik gecikmesi 4.49 sn (eşik donması yoksa uygulanamaz).
- `ice5_shards_electric3`: 4 başlangıçta toplam 982 soğuk uygulaması, 121 doğrudan donma, 522 nova. Ortalama en az bir kez donan payı 70.3%; ortalama eşik gecikmesi 5.25 sn (eşik donması yoksa uygulanamaz).
- `ice5_user_nested`: 4 başlangıçta toplam 1016 soğuk uygulaması, 126 doğrudan donma, 535 nova. Ortalama en az bir kez donan payı 68.8%; ortalama eşik gecikmesi 5.02 sn (eşik donması yoksa uygulanamaz).
- `ice5_focus`: 4 başlangıçta toplam 774 soğuk uygulaması, 153 doğrudan donma, 336 nova. Ortalama en az bir kez donan payı 80.8%; ortalama eşik gecikmesi 1.11 sn (eşik donması yoksa uygulanamaz).
- `ice5_dual`: 4 başlangıçta toplam 1874 soğuk uygulaması, 311 doğrudan donma, 1608 nova. Ortalama en az bir kez donan payı 70.0%; ortalama eşik gecikmesi 3.34 sn (eşik donması yoksa uygulanamaz).
- `fire_ice_donor`: 4 başlangıçta toplam 1030 soğuk uygulaması, 123 doğrudan donma, 543 nova. Ortalama en az bir kez donan payı 60.7%; ortalama eşik gecikmesi 3.45 sn (eşik donması yoksa uygulanamaz).
- `electric_ice_donor`: 4 başlangıçta toplam 3049 soğuk uygulaması, 620 doğrudan donma, 7485 nova. Ortalama en az bir kez donan payı 83.4%; ortalama eşik gecikmesi 2.32 sn (eşik donması yoksa uygulanamaz).
- `volcano_ice_donor`: 4 başlangıçta toplam 1055 soğuk uygulaması, 178 doğrudan donma, 1183 nova. Ortalama en az bir kez donan payı 60.2%; ortalama eşik gecikmesi 1.57 sn (eşik donması yoksa uygulanamaz).
- `golem_ice_mini`: 4 başlangıçta toplam 265 soğuk uygulaması, 44 doğrudan donma, 95 nova. Ortalama en az bir kez donan payı 52.7%; ortalama eşik gecikmesi 2.22 sn (eşik donması yoksa uygulanamaz).
- `hive_ice_mini`: 4 başlangıçta toplam 1650 soğuk uygulaması, 363 doğrudan donma, 2418 nova. Ortalama en az bir kez donan payı 81.5%; ortalama eşik gecikmesi 1.21 sn (eşik donması yoksa uygulanamaz).
- `mini_volcano_ice`: 4 başlangıçta toplam 5895 soğuk uygulaması, 1362 doğrudan donma, 15280 nova. Ortalama en az bir kez donan payı 74.9%; ortalama eşik gecikmesi 1.27 sn (eşik donması yoksa uygulanamaz).
- `mini_golem_ice`: 4 başlangıçta toplam 3494 soğuk uygulaması, 722 doğrudan donma, 9604 nova. Ortalama en az bir kez donan payı 76.3%; ortalama eşik gecikmesi 2.44 sn (eşik donması yoksa uygulanamaz).
- `mini_hive_ice`: 4 başlangıçta toplam 3226 soğuk uygulaması, 667 doğrudan donma, 8566 nova. Ortalama en az bir kez donan payı 80.1%; ortalama eşik gecikmesi 2.08 sn (eşik donması yoksa uygulanamaz).

Eşik/duration darboğazı: düz G1–G2’de cold olayı yok; G3–G5 ile ilgili graftlerde cold uygulanıyor ve freeze başlıyor. G3/G4 eşik freeze’inin birleşik epizot süreleri 0.94/1.06 sn; spec’teki 1.0/1.1 sn’ye yakın. G5 toplam ortalaması 0.68 sn, çünkü frost nova komşu donmasını yarı süreyle yapıyor; gerçek runtime’da direct ve nova sayıları ayrı sayaçlardır. Own cold→eşik gecikmesi düz G3/G4’te yaklaşık 3.9/4.0 sn’dir; yoğun ve zincir taşıyan kombo oranı kısaltabilir. Bu tabloda darboğazın sadece süre olmadığı, hedefe ulaşma sıklığı ve dört stack eşiği olduğu görülüyor.

Gerçek mini summon kontrolünde `mini_payload.status.cold` pozitif ve `mini_summons` sayacı doluysa Ice M08 payload’ı saldırıda tetiklenmiştir; düz kök Golem/Hive kulelerinde bu sayaçların boş kalması normal kök summon’ların mini olmadığını gösterir.

Sayı/karar değişikliği önerilmiyor. Deney adayları: (1) T01 kararı için eşik geçişini dalga boyunca hedef yoğunluğu/klas türüne göre yeniden koşmak; (2) M01’in pre-damage cold ve lethal-hit akışını ayrı kayıtlı test etmek; (3) mini saldırı payload’larının gerçekten cold uygulayıp uygulamadığını donmuş-düşman payı ve `mini_payload.status.cold` ile ayırmak; (4) iki aynı buz kulesinin cold stack paylaşımını tek kule bazında eşlenik test etmek.

## Yöntem ve sınırlar

- Kabul koşuları: `repo/docs/research/economy_v2/final/runs/accepted-s{3,17,42}-i{0,1,2,3}.json`; gerçek alım botu, `classic`, baştan sona 25 dalga.
- Stres testleri: 11 koşu, her biri ayrı Godot süreci ve `timeout 180s`; bot varyantları yalnız `econ_bot_audit.gd` kopyasında (`--tower-cap`, `--upgrade-after`, `--no-grafts`, `--wrong-elements`, `--random-order`, `--no-volley`).
- Eşlenik seed farkı, botun oynadığı farklı satın alma sıralarının marjinal strateji farkıdır; saf laboratuvar tek-değişken causal etkisi değildir. Kule RNG / rarity gerçek bot RNG’sidir.
- Sandbox: 76 koşu, gerçek Godot combat/runtime ve classic harita, dalga modu, başlangıç W3/8/13/20, her biri 100 sim-saniye, speed=3. `sandbox_ice_audit.gd` `frozen_until` aralıklarını ve düşman başına eşik gecikmesini ölçer. Orijinal `tools/sandbox.sh` çıktı dosyasını `repo/` içinde zorunlu tuttuğu için audit JSON’ları task `runs/` dizininde tutan doğrudan `tools/sandbox.gd` çağrısı kullanıldı; `--world classic` ayrıca geçirildi. `frozen_until` frame örneklemesi speed=3’te 0.15 sim-saniye çözünürlüktedir; aynı simülasyon adımında donup ölen düşman tracker payını kaçırabilir, bu ölümler ayrı gerçek `kill_frozen` sayacında görünür.
- Headless dummy renderer kapanış uyarıları loglarda var. Botta 11/11, buzda 76/76 geçerli JSON/SANDBOX sonuç satırı üretildi; buz loglarında parse/simulation error yok. GPU/rendering görseli bu headless araştırmada kapsam dışı. Eklenen araçlar: `econ_bot_audit.gd`, `sandbox_ice_audit.gd`, `run_ice_matrix.py`, `run_extra_minis.py`, `analyze_economy.py`, `analyze_ice.py`; ham bot çıktıları `runs/bot-*.json`, buz çıktıları `runs/ice_experiments/*.json`, özet `runs/ice_experiments/summary.json`.

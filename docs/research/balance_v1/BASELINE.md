# Denge v1 temel ölçümü — Faz 1

Güncelleme: 2026-11-05T05:02:22.362385+00:00. c1 çalışmasının aynı kopyada c2 tarafından devamı. **Oyun sayıları değiştirilmedi**; veri JSON kimliği: True.

Ölçüm durumu: **9/9 tamamlanmış profil**, **780 savaş satırı**, **26 güncel crafting satırı**. Eksik veya eski araçla alınan sonuçlar tamamlanmış kabul edilmez.

## Kaynak ve sayı envanteri

`NUMBERS.md` ve `numbers.json`: 4832 sayısal kayıt, 13 sapma/semantik notu. Kod envanteri görsel sabitleri ve korumaları da kapsar; her kayıt doğrudan ayarlanacak denge parametresi değildir. 13 rün × G1–G5 derlenmiş programı, altı kule sınıfı, bütün pasif tierleri ve harita 1–3 dalga tabloları `runtime.json` içindedir.

| Alan | Mevcut değer |
|---|---|
| Başlangıç | 80 mana / 18 taş / 20 kale HP |
| Kule | taban 8 taş; ×1,2; tavan ×5; ilk fiyatlar 8/10/12/14 |
| G1 rün | normal 40 mana; summon 60 |
| Rün fiyat artışı | ×1,08; tavan ×2; temizlemede alış sayısı floor(×0,5) |
| Birleştirme | kaynak grade başına 10 mana |
| Aşı | 20 × 1,3^(N−2), her gerçek craft ayrı ödenir |
| Gelir | 2,5 mana/sn; öldürme 8 mana; temizleme 65+7×dalga |
| Öldürme taşı | normal/fast 1; brute 3; boss 10 |
| Keşif | wisp uçuşunda karo başına 2 mana; ayrı ışık/taş ücreti yok |
| Harita geçişi | mana/taş %100; kale HP yenilenir, yerel kule/rün/armory temizlenir |

`economy.stones_per_kill` değerleri bugünkü Enemy.TYPES ile aynı olsa da ödül kod sabitinden okunur; o spec anahtarına override vermek gerçek taş gelirini değiştirmez. Eski waves.packs grup/uzun ara alanları güncel sürekli ordu zamanlamasını belirlemez. Python referansı runtime ölçeği ve kule/pasif katmanını modellemez; referans DPS, Godot ölçümünün yerine kullanılmaz.

Bu kopya UI v15 öncesi stok/armory snapshotıdır; AZ fiyatları vardır. Kullanıcının bildirdiği main, kule ve pasif için ayrı 16 fiziksel yuva (her türde 8 açık + 8 kilitli) ve yalnız gezginlerde paket uygular. Main bu kopyaya taşınmadı. Bot stok tabanlı uyumluluk dalı içerir; birleştirilmiş main üzerinde tekrar ölçüm gerekir.

## Gerçek savaş metrikleri

Kanıt: `tests/artifacts/balance_v1/c2-quick/metrics/metrics.json`. Güncel prob SHA256 eşleşti. 780 satır = 13 rün × 5 grade × 6 sınıf × tek/üçlü saf. Altı dalga bandı (1/5/10/15/20/25), harita 1–3 HP çarpanı ve normal/brute/boss eksenleri döndürülerek örneklenir. Tam 42.120 hücrelik Kartezyen tarama değildir. Her deney en çok 20 simülasyon saniyesi, dt=0,05; geometri classic seed3 sabittir.

TTK: 229 gerçek ölüm, 551 sansürlü (70.64%). Kaçak/süre sonu TTK null bırakılır; HP/DPS formülüyle doldurulmaz. Tek hedef DPS, hedefin ölümü/kaçışıyla biten gözlem penceresine; kalabalık DPS gerçek hasara dayanır. Kaynak normalizasyonu gerçek alış+combine ve ilk kule taş fiyatını kullanır.

Örnek: Ice G5 / volley, tek brute, M3/W5: gözlenen en yüksek donmuş zaman payı %80.98, DPS 13.075, TTK 8.200sn. Bu tek hücre bütün ordu kilidi veya kampanya başarısı değildir. Rünler farklı enemy/map bantlarına döndürüldüğünden karışık medianlarla rün güç sıralaması yapılmaz.

## Eşit bütçe crafting A/B/C/D

Erken W5: 4.000 mana / 100 taş; orta W15: 12.000 mana / 300 taş. Bunlar tanısal eşit cüzdan tavanlarıdır; oyuncunun o dalgada gerçekten bu kadar kazandığı iddiası değildir. A çok aşısız kule, B tek kat, C derin, D Buz+yayılım; ayrıca altı niyet buildi, sığ C ve bir fazla kule kontrolleri vardır. G1 alımları, G5 combine ve bütün graft ücretleri native API ile ödenir. Artan para saklanır; gelir yeniden yatırılmaz. Eşit bütçe tavanı eşit gerçek harcama demek değildir.

21/26 kurulum bütçeyle alınabildi; alınamayan beş kurulumda savaş metrikleri ölçülmedi.

| Dalga | Kurulum | Alınabildi | Mana / taş harcanan | Kule | Temizlenen | Kaçak | Kale HP | Donmuş pay | Aşı düğümü çalışan pay |
|---|---|---|---|---|---|---|---|---|---|
| 5 | A_plain_many | evet | 3,889.00 / 81.00 | 6 | 1 | 0 | 20 | 0.00% | 0.00% |
| 5 | B_one_layer | evet | 3,324.00 / 44.00 | 4 | 1 | 2.0 | 18 | 0.00% | 50.00% |
| 5 | C_deep | evet | 2,850.00 / 18.00 | 2 | 1 | 4.0 | 16 | 0.41% | 100.00% |
| 5 | D_ice_spread | evet | 2,858.00 / 81.00 | 6 | 1 | 0 | 20 | 3.68% | 83.33% |
| 5 | C_shallow | evet | 2,598.00 / 18.00 | 2 | 1 | 11.0 | 9 | 0.40% | 100.00% |
| 5 | C_shallow_plus_tower | evet | 2,678.00 / 30.00 | 3 | 1 | 11.0 | 9 | 0.33% | 100.00% |
| 5 | B_plus_tower | evet | 3,404.00 / 61.00 | 5 | 1 | 2.0 | 18 | 0.00% | 50.00% |
| 5 | intent_A_frozen_inferno | evet | 3,694.00 / 18.00 | 2 | 1 | 0 | 20 | 0.00% | 100.00% |
| 5 | intent_B_storm_chain | hayır - ölçülmedi | 0.00 / 0.00 | 0 | ölçülmedi | ölçülmedi | ölçülmedi | — | — |
| 5 | intent_C_stone_breaker | hayır - ölçülmedi | 0.00 / 0.00 | 0 | ölçülmedi | ölçülmedi | ölçülmedi | — | — |
| 5 | intent_D_plague | hayır - ölçülmedi | 0.00 / 0.00 | 0 | ölçülmedi | ölçülmedi | ölçülmedi | — | — |
| 5 | intent_E_volcanic_ground | hayır - ölçülmedi | 0.00 / 0.00 | 0 | ölçülmedi | ölçülmedi | ölçülmedi | — | — |
| 5 | intent_F_deep_tree | hayır - ölçülmedi | 0.00 / 0.00 | 0 | ölçülmedi | ölçülmedi | ölçülmedi | — | — |
| 15 | A_plain_many | evet | 11,939.00 / 288.00 | 12 | 1 | 0 | 20 | 0.00% | 0.00% |
| 15 | B_one_layer | evet | 10,838.00 / 288.00 | 12 | 1 | 0 | 20 | 0.00% | 100.00% |
| 15 | C_deep | evet | 11,349.00 / 105.00 | 7 | 1 | 0 | 20 | 3.56% | 100.00% |
| 15 | D_ice_spread | evet | 6,158.00 / 288.00 | 12 | 0 | 20.0 | 0 | 3.87% | 100.00% |
| 15 | C_shallow | evet | 11,718.00 / 134.00 | 8 | 1 | 0 | 20 | 3.97% | 100.00% |
| 15 | C_shallow_plus_tower | evet | 11,798.00 / 168.00 | 9 | 1 | 0 | 20 | 3.81% | 100.00% |
| 15 | B_plus_tower | evet | 10,838.00 / 288.00 | 12 | 1 | 0 | 20 | 0.00% | 100.00% |
| 15 | intent_A_frozen_inferno | evet | 3,694.00 / 18.00 | 2 | 1 | 0 | 20 | 28.59% | 100.00% |
| 15 | intent_B_storm_chain | evet | 4,344.00 / 18.00 | 2 | 1 | 0 | 20 | 0.90% | 100.00% |
| 15 | intent_C_stone_breaker | evet | 4,670.00 / 18.00 | 2 | 1 | 0 | 20 | 0.00% | 100.00% |
| 15 | intent_D_plague | evet | 4,280.00 / 18.00 | 2 | 1 | 8.0 | 12 | 0.00% | 100.00% |
| 15 | intent_E_volcanic_ground | evet | 4,860.00 / 18.00 | 2 | 1 | 0 | 20 | 0.00% | 100.00% |
| 15 | intent_F_deep_tree | evet | 4,690.00 / 8.00 | 1 | 1 | 0 | 20 | 7.24% | 100.00% |

Quick ufku yalnız bir dalgadır; temizlemek daha sonraki dalgalarda dayanma kanıtı değildir. Derin/sığ ve bir kule daha deltasında `comparison_valid=false` bir sıfır getiri sonucu değildir; istenen alternatif alınamamıştır. Detaylar `baseline_data.json/craft/comparisons`.

## Kampanya profilleri

Koşullar: seed3/7/11, dt=0,05, ölüm veya üç harita/120 girişim ufku; kilitli, sıralı, headless. Gerçek kampanya harita üretimi, görünür hücre yerleşimi, kamp/boss tekrarı ve alışveriş vardır. Harita/yol bilgili politikadır; kör oyuncu veya insan zorluk kabulü değildir. 60Hz oyuncu sunucusu dt=1/60 kullanır; c1’in kısa eşleştirmesinde 0,05 adımı ekonomi/alışverişi değiştirmiştir. Aynı dt ile karşılaştırılmalıdır.

| Profil / seed | Sonuç | Son M/K/D | HP | Kazanç mana / taş | Harcama mana / taş | Bakiye mana / taş |
|---|---|---|---|---|---|---|
| novice/3 | castle_lost | 1/1/2 | 0 | 286.12 / 0.00 | 306.00 / 18.00 | 60.12 / 0.00 |
| novice/7 | castle_lost | 1/6/28 | 0 | 26,322.50 / 2,601.00 | 11,343.00 / 168.00 | 15,059.50 / 2,451.00 |
| novice/11 | castle_lost | 1/5/25 | 0 | 21,647.25 / 2,246.00 | 11,549.00 / 168.00 | 10,178.25 / 2,096.00 |
| average/3 | map_limit | 3/6/30 | 20 | 87,549.38 / 9,581.00 | 59,762.59 / 864.00 | 27,866.78 / 8,735.00 |
| average/7 | map_limit | 3/6/30 | 20 | 88,644.50 / 9,581.00 | 59,520.95 / 2,368.00 | 29,203.55 / 7,231.00 |
| average/11 | map_limit | 3/6/30 | 20 | 87,128.00 / 9,581.00 | 59,235.01 / 2,294.00 | 27,972.99 / 7,305.00 |
| expert/3 | castle_lost | 2/6/30 | 0 | 61,817.38 / 6,213.00 | 32,265.19 / 802.00 | 29,632.19 / 5,429.00 |
| expert/7 | castle_lost | 2/6/30 | 0 | 63,400.25 / 6,213.00 | 32,222.74 / 689.00 | 31,257.51 / 5,542.00 |
| expert/11 | castle_lost | 3/6/30 | 0 | 94,084.75 / 9,472.00 | 49,420.46 / 1,141.00 | 44,744.29 / 8,349.00 |

`map_limit` üç haritanın kazanıldığı bir ufuk sonudur; ölüm değil ve zorluk hedefi geçişi değildir. `wall_time_cap`, `wave_timeout`, `simulation_stalled`, girişim sınırı sansürlüdür. Yarım `complete=false` dosya sonuç sayılmaz. Her koşuda başlangıç+kazanç−harcama−son bakiye tolerans 0,001 içinde doğrulanır. Dalga bazında HP, kazanç, banka ve bütün harcama sinkleri `baseline_data.json/profiles/details` içindedir.

| Profil / seed | Keşif mana | Paket taş | Tüccar katılım taş | Tekler mana / taş | Bulunan tüccar |
|---|---|---|---|---|---|
| average/3 | 724.59 | 0.00 | 0.00 | 0.00 / 0.00 | 0 |
| average/7 | 664.95 | 1,504.00 | 0.00 | 0.00 / 0.00 | 0 |
| average/11 | 701.01 | 1,430.00 | 0.00 | 0.00 / 0.00 | 0 |
| expert/3 | 490.19 | 680.00 | 0.00 | 0.00 / 0.00 | 0 |
| expert/7 | 474.74 | 567.00 | 0.00 | 0.00 / 0.00 | 0 |
| expert/11 | 716.46 | 958.00 | 0.00 | 0.00 / 0.00 | 0 |
| novice/3 | 0.00 | 0.00 | 0.00 | 0.00 / 0.00 | 0 |
| novice/7 | 0.00 | 0.00 | 0.00 | 0.00 / 0.00 | 0 |
| novice/11 | 34.00 | 0.00 | 0.00 | 0.00 / 0.00 | 0 |

| Profil / seed | Aşı işlemi | En derin aşı | Pasif takma | Gövde paketi | Satış |
|---|---|---|---|---|---|
| average/3 | 36 | 1 | 0 | 0 | 0 |
| average/7 | 36 | 1 | 85 | 43 | 0 |
| average/11 | 36 | 1 | 89 | 47 | 0 |
| expert/3 | 22 | 3 | 28 | 13 | 0 |
| expert/7 | 22 | 3 | 24 | 11 | 0 |
| expert/11 | 33 | 3 | 44 | 20 | 0 |
| novice/3 | 0 | 0 | 0 | 0 | 0 |
| novice/7 | 0 | 0 | 0 | 0 | 0 |
| novice/11 | 0 | 0 | 0 | 0 | 0 |

Keşif sinki ışık/uçuşun aynı ücretidir; iki kez toplanmaz. Hiç tüccar bulunmayan koşu, tüccar bulma/katılma maliyetinin uygun olduğunu kanıtlamaz. Pasif/paket veya derin craft gerçekleşmemişse o özellik ölçülmüş sayılmaz.

## Kullanıcı hedefleriyle karşılaştırma

Hedef: novice M1 kamp2–3 ölümü; average artefaktsız M1 bitiremesin; expert M1 kazanıp M2 kaybetsin. Mevcut novice seed3/7/11 sırasıyla kamp1/6/5 ölümü gösteriyor: üçü de hedef bandın dışında. average üç tohumda da üç haritayı kazanmış: ortalama hedefiyle uyuşmuyor. expert/3 ve expert/7 M2/W30, expert/11 M3/W30 ölümü gösteriyor. Bu görevde hedefe göre sayı ayarı yapılmaz.

Son tamamlanmış profil değerlendirmesi:

- Novice hedef bandı: 0/3; gerçekleşen ölümler tabloda.
- Average M1 kazanımı: 3/3. M1 bitiremesin hedefiyle karşılaştırma budur; üç harita kazanımı zorluk kabulü değildir.
- Expert M1 kazanıp M2 ölümü: 2/3. Sansürlü/ufuk sonu sonuç ölüm hedefi yerine geçmez.

Güncel crafting gözlemleri (tek dalga ufku):

W5: A_plain_many: HP=20, kaçak=0, harcama=3,889.00/81.00; B_one_layer: HP=18, kaçak=2.0, harcama=3,324.00/44.00; C_deep: HP=16, kaçak=4.0, harcama=2,850.00/18.00; D_ice_spread: HP=20, kaçak=0, harcama=2,858.00/81.00.

W15: A_plain_many: HP=20, kaçak=0, harcama=11,939.00/288.00; B_one_layer: HP=20, kaçak=0, harcama=10,838.00/288.00; C_deep: HP=20, kaçak=0, harcama=11,349.00/105.00; D_ice_spread: HP=0, kaçak=20.0, harcama=6,158.00/288.00.

Ek karşılaştırmalar: 14; bunların 1 tanesinde build veya ek kule alınamadığı için kıyas geçersizdir. Derinliğin tek başına nedensel katkısı bu farklı gerçek harcama/kurulum adetleriyle izole edilmiş değildir.

| Dalga | Önce → sonra | Kıyas geçerli | Δ gerçek hasar | Δ öldürme | Δ kaçak | Δ HP | Δ donmuş yüzde puanı | Δ mana harcama | Δ taş harcama |
|---|---|---|---|---|---|---|---|---|---|
| 5 | A_plain_many → B_one_layer | evet | -17.83 | -2.00 | 2.00 | -2.00 | 0.00 | -565.00 | -37.00 |
| 5 | B_one_layer → C_deep | evet | -6.25 | -2.00 | 2.00 | -2.00 | 0.41 | -474.00 | -26.00 |
| 5 | A_plain_many → C_deep | evet | -24.08 | -4.00 | 4.00 | -4.00 | 0.41 | -1,039.00 | -63.00 |
| 5 | A_plain_many → D_ice_spread | evet | -0.00 | 0.00 | 0.00 | 0.00 | 3.68 | -1,031.00 | 0.00 |
| 5 | C_shallow → C_deep | evet | 67.79 | 7.00 | -7.00 | 7.00 | 0.01 | 252.00 | 0.00 |
| 5 | C_shallow_plus_tower → C_deep | evet | 62.99 | 7.00 | -7.00 | 7.00 | 0.08 | 172.00 | -12.00 |
| 5 | B_one_layer → B_plus_tower | evet | 0.75 | 0.00 | 0.00 | 0.00 | 0.00 | 80.00 | 17.00 |
| 15 | A_plain_many → B_one_layer | evet | -0.00 | 0.00 | 0.00 | 0.00 | 0.00 | -1,101.00 | 0.00 |
| 15 | B_one_layer → C_deep | evet | 0.00 | 0.00 | 0.00 | 0.00 | 3.56 | 511.00 | -183.00 |
| 15 | A_plain_many → C_deep | evet | 0.00 | 0.00 | 0.00 | 0.00 | 3.56 | -590.00 | -183.00 |
| 15 | A_plain_many → D_ice_spread | evet | -7,378.82 | -47.00 | 20.00 | -20.00 | 3.87 | -5,781.00 | 0.00 |
| 15 | C_shallow → C_deep | evet | 0.00 | 0.00 | 0.00 | 0.00 | -0.41 | -369.00 | -29.00 |
| 15 | C_shallow_plus_tower → C_deep | evet | 0.00 | 0.00 | 0.00 | 0.00 | -0.25 | -449.00 | -63.00 |
| 15 | B_one_layer → B_plus_tower | hayır | — | — | — | — | — | — | — |


## Kabul ve sınırlamalar

| Kontrol | c2 durumu |
|---|---|
| profiles-average | PASS (rc=0) |
| profiles-expert | PASS (rc=0) |
| quick | PASS (rc=0) |
| invariants | PASS (rc=0) |
| python | PASS (rc=0) |
| sandbox | PASS (rc=0) |
| import | HOSTTA KALDI (rc=1): editör TCP soketi reddi |
| layout | PASS (rc=0) |
| Saf Python override/runner regresyonları | 13/13 PASS |
| data/*.json başlangıç kimliği | 8/8 aynı |
| GPU/rendered | ÇALIŞTIRILMADI; görev kuralı gereği Claude |

c1 kanıtı: Godot 9.533/9.533; önceki tam Python koşusu 62 unittest, 203/203 mechanics, compiler parity 2.185+171+29, üç graft modunda 491’er parity, dört kez 403 monotonluk kontrolü. Bunlar c2 son tekrarının yerine geçirilmez. Daha sonraki c1 logunda 9 override testi geçmiş, fakat bütün Python scriptinin tamamlanmış rc kaydı yoktur.

Başlangıçta ortak Godot kilidi meşguldü; sandbox diğer PID alanındaki sahibini göremedi. Kilit açılınca c2 devam koşusu 07:09 civarında ilerlemeye başladı. Kilit atlanmadı veya dosyası değiştirilmedi. Güncel işler `tests/artifacts/balance_v1/c2/continue.sh` ile tek sıralı iş olarak kaydedildi. Her aşamanın `.rc` ve ham günlüğü aynı klasördedir. Dummy renderer kapanış RID/ObjectDB hataları ayrıca saklanır; script/parse hataları kabul edilmez. Editor soket reddi varsa import bir host kabul kapısı olarak kalır.

Kalıcı override yazımı, oyun sayısı değişikliği, UI değişikliği, kayıt sürümü/migrasyonu veya yeni sanat varlığı yoktur. Bu rapor bir denge onayı veya Faz 2 ayarı değildir. `balance_suite.sh --full` (4.680 metrik / 78 crafting vakası ve dt=1/60 kampanyalar) çalıştırılmadı; tam Godot/Python testleri bundan ayrıdır. Savunma/iyileşme bastırımı için saldıran/iyileştiren düşman koşulu bulunmadığından bu değerler ölçülmedi.

Ek tekrar kanıtı: c1 ve c2 savaş satırlarının tamamı birebir aynı: True (780 satır). Metadata/log yolları bu karşılaştırmaya dahil değildir.

c2 tam Godot tekrarı: **9533/9533** checks passed, rc=0.

c2 tam Python tekrarı: **65 unittest**, dağılım `[10, 5, 4, 4, 3, 12, 10, 13, 4]`, rc=0.

```text
203/203 passed
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
compiler parity: 2185/2185 recipes passed
picked compiler parity: 171/171 recipes passed
field compiler parity (test-only spec): 29/29 recipes passed
graft mode picked: 491 parity recipes, 0 failures
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
graft mode picked_plus_hit: 491 parity recipes, 0 failures
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
graft mode all_open: 491 parity recipes, 0 failures
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
advanced diagnostic picked: 403 additions, 23 drops >2%, worst 68.60%
advanced diagnostic picked_plus_hit: 403 additions, 5 drops >2%, worst 21.85%
advanced diagnostic all_open: 403 additions, 7 drops >2%, worst 22.28%
```

c2 quick kabulü: **PASS**, 606.5sn (10.11dk), kaynak değişmedi=True.

c2 sandbox: gerçek sonuç üretildi, 52.0sn simülasyon; düşman özeti `{"alive_end": 6, "hp_base": 60.0, "kill_rate_per_s": 1.19, "killed": 62, "leaked": 0, "spawned": 71, "wave_reached": 1}`.

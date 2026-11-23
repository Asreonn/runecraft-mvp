# VN3-8 — Kule gövdeleri dengesi (20 Kas 2026)

`balance_sims.gd --bodies fire3` (belirlenimci sim; her gövdede aynı rün `fire3`, tek kule, senaryolar: armored, crowd25, fast, single_boss, ten, wave_m3_w12). `fiyat` = gövdenin Mana Taşı fiyatı (`scripts/quality.gd price_single`). DPS = gerçek can hasarı / çatışma süresi, senaryo ortalaması.

## Gövde × derece

| Gövde | nadirlik | mekanik | G1 DPS | G3 DPS | G5 DPS | G5/G1 | fiyat G1/G3/G5 | DPS/100 taş G1 · G3 · G5 |
|---|---|---|---:|---:|---:|---:|---|---|
| Ritim | common | rhythm | 48.6 | 56.8 | 67.3 | 1.39 | 100/340/1200 | 48.6 · 16.7 · 5.6 |
| Nöbetçi | common | proximity | 45.6 | 55.3 | 63.7 | 1.40 | 100/340/1200 | 45.6 · 16.3 · 5.3 |
| İşaretçi | common | mark | 45.0 | 53.6 | 62.2 | 1.38 | 100/340/1200 | 45.0 · 15.8 · 5.2 |
| Akıntı | common | slow_tile | 43.2 | 49.2 | 56.0 | 1.30 | 100/340/1200 | 43.2 · 14.5 · 4.7 |
| Tuzakçı | uncommon | traps | 53.9 | 60.6 | 67.5 | 1.25 | 125/425/1500 | 43.1 · 14.3 · 4.5 |
| Avcı | uncommon | focus | 47.8 | 58.4 | 69.1 | 1.45 | 125/425/1500 | 38.2 · 13.8 · 4.6 |
| Hasat | uncommon | death_wave | 43.4 | 50.1 | 57.9 | 1.33 | 125/425/1500 | 34.7 · 11.8 · 3.9 |
| Delici | uncommon | pierce | 41.1 | 48.3 | 57.8 | 1.41 | 125/425/1500 | 32.9 · 11.4 · 3.9 |
| Sekme | rare | bounce | 59.4 | 92.1 | 125.2 | 2.11 | 165/561/1980 | 36.0 · 16.4 · 6.3 |
| Prizma | rare | split | 55.5 | 74.1 | 95.7 | 1.73 | 165/561/1980 | 33.6 · 13.2 · 4.8 |
| Bozucu | rare | disrupt | 46.5 | 56.6 | 64.8 | 1.39 | 165/561/1980 | 28.2 · 10.1 · 3.3 |
| Çan | epic | echo | 46.3 | 56.4 | 69.8 | 1.51 | 240/816/2880 | 19.3 · 6.9 · 2.4 |
| Rezonans | epic | aura | 44.3 | 50.8 | 58.2 | 1.31 | 240/816/2880 | 18.5 · 6.2 · 2.0 |
| Cellat | legendary | execute | 48.9 | 61.5 | 69.9 | 1.43 | 375/1275/4500 | 13.0 · 4.8 · 1.6 |

## Nadirliğe göre (G3, destek gövdeleri hariç)

| nadirlik | gövde | ort. G3 DPS | ort. DPS/100 taş |
|---|---:|---:|---:|
| common | 3 | 53.8 | 15.8 |
| uncommon | 4 | 54.4 | 12.8 |
| rare | 3 | 74.2 | 13.2 |
| epic | 1 | 56.4 | 6.9 |
| legendary | 1 | 61.5 | 4.8 |

## Senaryo başına en iyi gövde (G3)

| senaryo | 1. | 2. | 3. |
|---|---|---|---|
| armored | Sekme 58.1 | Prizma 42.3 | Cellat 33.2 |
| crowd25 | Sekme 132.7 | Prizma 116.7 | Cellat 96.1 |
| fast | Sekme 106.3 | Prizma 80.5 | Tuzakçı 66.0 |
| single_boss | Avcı 30.8 | Ritim 29.3 | Cellat 28.8 |
| ten | Sekme 101.6 | Prizma 78.9 | Cellat 64.7 |
| wave_m3_w12 | Sekme 132.7 | Prizma 110.8 | Tuzakçı 97.0 |

## Aynı tür (spam) ve karma üçlüler (G3 × 3)

| üçlü | toplam fiyat | ort. DPS | DPS/100 taş | en iyi senaryo |
|---|---:|---:|---:|---|
| spam hunter | 1275 | 157.6 | 12.4 | wave_m3_w12 226.0 |
| spam sentinel | 1020 | 151.6 | 14.9 | wave_m3_w12 239.4 |
| spam ricochet | 1683 | 263.4 | 15.6 | wave_m3_w12 424.3 |
| mixed hunter+marker+resonance | 1581 | 156.6 | 9.9 | crowd25 231.0 |
| mixed sentinel+marker+disruptor | 1241 | 159.0 | 12.8 | wave_m3_w12 242.3 |
| mixed hunter+ricochet+prism | 1547 | 212.2 | 13.7 | wave_m3_w12 339.0 |
| mixed sentinel+current+executioner | 1955 | 153.2 | 7.8 | wave_m3_w12 249.4 |

## Okuma (değer değiştirilmedi)

1. **Sekme baskın:** G3'te 6 senaryonun 5'inde birinci, G5/G1 büyümesi 2,11 (diğerleri 1,25–1,73). Derece sekme sayısını
   artırıyor ve her sekme rün olayını tam taşıyor; kalabalıkta katlanıyor. Tek boss'ta yok (Avcı önde). Tasarım gereği
   "kalabalık gövdesi" olabilir; ama kalabalık dışı senaryolarda da (armored 58 vs 42) önde.
2. **Nadirlik fiyata göre güç getirmiyor:** aynı derecede G3 DPS sıradan 53,8 · sıra dışı 54,4 · nadir 74,2 (Sekme/Prizma
   çekiyor) · destansı 56,4 · efsanevi 61,5. Fiyat çarpanı 1 / 1,25 / 1,65 / 2,4 / 3,75 → DPS/100 taş sıradan 15,8,
   efsanevi 4,8. **Efsanevi (Cellat) avantajı yok denecek kadar az:** en iyi sıradandan %8, yalnız bir senaryoda ilk üçte.
3. **Derece büyümesi düz:** gövdelerin çoğunda G5/G1 1,3–1,5 (G5 fiyatı G1'in 12 katı). DPS'in büyüğü rünün kendisinden
   geliyor; gövde derecesi rün çarpanını sınırlı artırıyor.
4. **Destek gövdeleri görünmüyor:** Avcı + İşaretçi + Rezonans (156,6 DPS, 1581 taş) ≈ üç Avcı (157,6, 1275 taş). İşaretçi
   işaretinin ve Rezonans aurasının ek hasarı bu senaryolarda ölçülebilir fark yaratmıyor.

**Öneri (kullanıcı / tasarım kararı; gövde sayıları tasarım kodeksinden birebir alındığı için uygulanmadı):**
- Sekme: derece başına sekme sayısı yerine sekme başına güç düşüşü (ör. ×0,75^k) ya da sekmenin rün olayını yarım taşıması.
- Nadirlik: ya fiyat çarpanları ölçülen güce yaklaşsın (ör. 1 / 1,1 / 1,3 / 1,5 / 1,8) ya da destansı/efsanevi gövdelerin
  mekanikleri güçlensin (Cellat eşiği %40 → %50 ve infaz hasarı, Çan yankı sıklığı).
- Destek: İşaretçi işareti ve Rezonans aurası en az %10–15 ek hasar versin ki karma kurulum aynı türe karşı değer taşısın.

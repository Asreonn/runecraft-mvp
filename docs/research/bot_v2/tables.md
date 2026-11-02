# Persona ölçümleri

Durum: **TAM MATRİS**. Ana doğal politika kümesi yalnız `accepted-*`; diğer etiketlerin sonuçları karıştırılmadı.

DPS = gerçek HP kaybı / gözlenen süre. Koşu ortalaması ve toplam hasar/süre ayrı ölçülerdir. Ölüm dalgası kısmi gözlemdir; toplam hasarı farklı yaşam süreleri arasında güç sırası olarak okumayın. W25 sağ kalanları için sonuç sağdan sansürlüdür (tavan); W25 sonrası üstünlük ölçülmedi.

## Persona ortalamaları

| Persona | n/3 | Tamamlanan | HP | HP kaybı | Öldürme | Sızıntı | Gerçek hasar | DPS (koşu ort.) | Mana harcama | Taş harcama |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| simple | 3/3 | 20.333 | 0 | 20 | 776 | 20 | 156532.149 | 63.191 | 9665.333 | 55 |
| builder | 3/3 | 25 | 20 | 0 | 1007 | 0 | 382933.845 | 121.733 | 15518.333 | 103 |
| crafter | 3/3 | 20.667 | 0 | 20 | 797.333 | 19.667 | 174419.36 | 70.486 | 9342.333 | 27 |
| greedy | 3/3 | 21 | 0 | 20 | 823 | 19.667 | 195979.178 | 90.353 | 12983 | 67 |
| novice | 3/3 | 20.333 | 0 | 20 | 783.667 | 20.333 | 169796.494 | 75.155 | 10010 | 59 |

## Tekil koşular

| Persona | Tohum | Tamamlanan | Kayıp W | HP | Gerçek hasar | Süre | DPS | Harcama | Cüzdan | Rün geliri |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| simple | 3 | 21 | 22 | 0 | 184406.571 | 2243.65 | 82.19 | 9497 | 2884.5 | 0 |
| simple | 17 | 21 | 22 | 0 | 173277.168 | 2648.45 | 65.426 | 9690 | 3091.9 | 0 |
| simple | 42 | 19 | 20 | 0 | 111912.708 | 2667.4 | 41.956 | 9809 | 1945.975 | 0 |
| builder | 3 | 25 | — | 20 | 382933.845 | 3467.4 | 110.438 | 15767 | 589.9 | 0 |
| builder | 17 | 25 | — | 20 | 382933.845 | 2651.2 | 144.438 | 14955 | 415.75 | 0 |
| builder | 42 | 25 | — | 20 | 382933.845 | 3471 | 110.324 | 15833 | 513.05 | 0 |
| crafter | 3 | 20 | 21 | 0 | 155555.673 | 2270.35 | 68.516 | 10054 | 1809.825 | 0 |
| crafter | 17 | 22 | 23 | 0 | 221083.635 | 2527.55 | 87.47 | 10083 | 3175.3 | 0 |
| crafter | 42 | 20 | 21 | 0 | 146618.773 | 2643.1 | 55.472 | 7890 | 4370.125 | 0 |
| greedy | 3 | 23 | 24 | 0 | 264486.228 | 2179.65 | 121.343 | 12968 | 14029.987 | 13603.112 |
| greedy | 17 | 20 | 21 | 0 | 161852.089 | 1970.4 | 82.142 | 12914 | 8392.403 | 9817.603 |
| greedy | 42 | 20 | 21 | 0 | 161599.216 | 2391.45 | 67.574 | 13067 | 8524.977 | 9473.527 |
| novice | 3 | 19 | 20 | 0 | 125758.663 | 1811.55 | 69.42 | 9521 | 1109.575 | 0 |
| novice | 17 | 23 | 24 | 0 | 269112.875 | 2594 | 103.744 | 10794 | 3153.2 | 0 |
| novice | 42 | 19 | 20 | 0 | 114517.945 | 2189.6 | 52.301 | 9715 | 1376.625 | 0 |

## Ekonomi

İşlem türü ve karar bağlamı aynı harcamanın iki ayrı, kendi içinde ayrık dökümüdür. Mana yatırımı ve Mana rünü alımları bu toplamların alt kümeleridir; genel toplama eklenmez. Kule gövdesi taşı ayrı tutulur.

### Atomik işlem türü

| Persona | Tür/bağlam | Eylem | Mana toplam | Taş toplam |
| --- | --- | --- | --- | --- |
| builder | combine | 520 | 8400 | 0 |
| builder | equip_passive | 35 | 0 | 0 |
| builder | graft | 36 | 720 | 0 |
| builder | passive_combine | 74 | 500 | 0 |
| builder | passive_pack | 120 | 4800 | 0 |
| builder | rune | 592 | 32135 | 0 |
| builder | tower | 36 | 0 | 309 |
| crafter | combine | 280 | 4530 | 0 |
| crafter | equip_passive | 18 | 0 | 0 |
| crafter | graft | 21 | 516 | 0 |
| crafter | passive_combine | 45 | 292 | 0 |
| crafter | passive_pack | 101 | 4040 | 0 |
| crafter | rune | 325 | 18649 | 0 |
| crafter | tower | 15 | 0 | 81 |
| greedy | combine | 405 | 7020 | 0 |
| greedy | equip_passive | 28 | 0 | 0 |
| greedy | passive_combine | 74 | 500 | 0 |
| greedy | passive_pack | 120 | 4800 | 0 |
| greedy | rune | 432 | 26629 | 0 |
| greedy | tower | 27 | 0 | 201 |
| novice | combine | 375 | 6500 | 0 |
| novice | rune | 445 | 23530 | 0 |
| novice | tower | 25 | 0 | 177 |
| simple | combine | 360 | 6240 | 0 |
| simple | rune | 384 | 22756 | 0 |
| simple | tower | 24 | 0 | 165 |

### Karar bağlamı

| Persona | Tür/bağlam | Eylem | Mana toplam | Taş toplam |
| --- | --- | --- | --- | --- |
| builder | build | 72 | 1597 | 309 |
| builder | graft | 288 | 11047 | 0 |
| builder | passive | 229 | 5300 | 0 |
| builder | upgrade | 824 | 28611 | 0 |
| crafter | build | 30 | 600 | 81 |
| crafter | passive | 164 | 4332 | 0 |
| crafter | recipe | 345 | 13820 | 0 |
| crafter | upgrade | 266 | 9275 | 0 |
| greedy | build | 54 | 1209 | 201 |
| greedy | passive | 222 | 5300 | 0 |
| greedy | upgrade | 810 | 32440 | 0 |
| novice | build | 50 | 1000 | 177 |
| novice | upgrade | 750 | 26983 | 0 |
| novice | waste | 45 | 2047 | 0 |
| simple | build | 48 | 1150 | 165 |
| simple | upgrade | 720 | 27846 | 0 |

| Persona | Tohum | Mana yatırımı (tüm karar ücretleri) | Mana rünü satın alma alt kümesi | Mana kule kimlikleri |
| --- | --- | --- | --- | --- |
| simple | 3 | 0 | 0 | [] |
| simple | 17 | 0 | 0 | [] |
| simple | 42 | 0 | 0 | [] |
| builder | 3 | 0 | 0 | [] |
| builder | 17 | 0 | 0 | [] |
| builder | 42 | 0 | 0 | [] |
| crafter | 3 | 0 | 0 | [] |
| crafter | 17 | 0 | 0 | [] |
| crafter | 42 | 0 | 0 | [] |
| greedy | 3 | 2251 | 1731 | [0, 1] |
| greedy | 17 | 2180 | 1660 | [0, 1] |
| greedy | 42 | 2248 | 1728 | [0, 1] |
| novice | 3 | 0 | 0 | [] |
| novice | 17 | 0 | 0 | [] |
| novice | 42 | 0 | 0 | [] |

## Son sınıflar ve tarif derinliği

Sınıf gerçek hasarı bütün gözlenen dalgaların toplamıdır; son dalga yerleşimi adetleri ayrıdır. Sınıf hasarı tek başına sınıfın nedensel etkisi değildir (konum, tarif ve kule sayısı da değişir).

| Persona | Tohum | Son sınıf/adet | Tüm koşu sınıf gerçek hasarı | Son derinlik/adet |
| --- | --- | --- | --- | --- |
| simple | 3 | {'volley': 8} | {'volley': 184406.57052859358} | {'0': 8} |
| simple | 17 | {'volley': 8} | {'volley': 173277.16833421943} | {'0': 8} |
| simple | 42 | {'volley': 8} | {'volley': 111912.70814428634} | {'0': 8} |
| builder | 3 | {'volley': 2, 'focus': 2, 'nova': 2, 'trapper': 2, 'siege': 2, 'sharpshooter': 2} | {'focus': 0.2, 'nova': 135812.25156020603, 'volley': 21190.715780225095, 'trapper': 32455.604321266826, 'siege': 154656.276648128, 'sharpshooter': 38818.79681448228} | {'1': 12} |
| builder | 17 | {'volley': 2, 'focus': 2, 'nova': 2, 'trapper': 2, 'siege': 2, 'sharpshooter': 2} | {'focus': 99683.21820194469, 'nova': 72553.41265909988, 'volley': 48377.27486410745, 'siege': 73437.96950971484, 'trapper': 11162.562838862283, 'sharpshooter': 77719.40705060825} | {'1': 12} |
| builder | 42 | {'volley': 2, 'focus': 2, 'nova': 2, 'trapper': 2, 'siege': 2, 'sharpshooter': 2} | {'focus': 24251.32372766158, 'nova': 66526.8856517072, 'volley': 68165.14246634695, 'siege': 126102.88856197112, 'trapper': 2356.8039943906288, 'sharpshooter': 95530.800722256} | {'1': 12} |
| crafter | 3 | {'volley': 1, 'focus': 1, 'nova': 1, 'trapper': 1, 'siege': 1} | {'focus': 16890.093627263243, 'nova': 100239.97084599703, 'volley': 23482.183512297175, 'trapper': 7032.148235980604, 'siege': 7911.277159511758} | {'3': 1, '2': 2, '0': 2} |
| crafter | 17 | {'volley': 1, 'focus': 1, 'nova': 1, 'trapper': 1, 'siege': 1} | {'focus': 36072.4003385711, 'nova': 148036.09120077375, 'volley': 15531.037651460336, 'trapper': 3229.303202341797, 'siege': 18214.802320000523} | {'3': 1, '2': 2, '0': 2} |
| crafter | 42 | {'volley': 1, 'focus': 1, 'nova': 1, 'trapper': 1, 'siege': 1} | {'focus': 14991.404670560734, 'nova': 93512.75403195855, 'volley': 21779.605456083038, 'trapper': 1111.1499417850016, 'siege': 15223.85888504016} | {'3': 1, '2': 2, '0': 2} |
| greedy | 3 | {'volley': 4, 'trapper': 1, 'siege': 1, 'sharpshooter': 1, 'focus': 1, 'nova': 1} | {'volley': 86250.6835820638, 'trapper': 13750.316089392732, 'siege': 43487.4788480124, 'sharpshooter': 69549.30138788727, 'focus': 33645.31899566736, 'nova': 17803.129085211483} | {'0': 9} |
| greedy | 17 | {'volley': 4, 'trapper': 1, 'siege': 1, 'sharpshooter': 1, 'focus': 1, 'nova': 1} | {'volley': 91542.85325205146, 'trapper': 6875.330496767299, 'siege': 10476.623084333112, 'sharpshooter': 29624.49533738183, 'focus': 9901.14252887604, 'nova': 13431.64479066325} | {'0': 9} |
| greedy | 42 | {'volley': 4, 'trapper': 1, 'siege': 1, 'sharpshooter': 1, 'focus': 1, 'nova': 1} | {'volley': 83292.90578343965, 'trapper': 1997.0863619545557, 'siege': 39482.10490478692, 'sharpshooter': 13994.196623373635, 'focus': 10854.902304124194, 'nova': 11978.02008346299} | {'0': 9} |
| novice | 3 | {'focus': 1, 'sharpshooter': 2, 'siege': 1, 'trapper': 1, 'volley': 3} | {'focus': 16527.98459326096, 'sharpshooter': 31789.89332927513, 'siege': 30432.844283064354, 'trapper': 6222.930729951944, 'volley': 40785.00997145163} | {'0': 8} |
| novice | 17 | {'volley': 4, 'nova': 3, 'sharpshooter': 1, 'focus': 1} | {'nova': 157206.3377290529, 'volley': 83191.25433308353, 'sharpshooter': 19300.687619323733, 'focus': 9414.59562846875} | {'0': 9} |
| novice | 42 | {'volley': 3, 'trapper': 2, 'focus': 1, 'siege': 1, 'sharpshooter': 1} | {'volley': 75596.84991283769, 'trapper': 5412.27699161285, 'focus': 4309.007243532011, 'siege': 25482.10944486332, 'sharpshooter': 3717.70139021676} | {'0': 8} |

## Pasif paketler ve gözlenen uygunluk

Adetler persona içindeki mevcut koşuların toplamıdır. T1…T5 sözlükleri tier adetleridir. Takma olayı tekrar takmayı içerebilir; benzersiz eşya sayısı değildir. Uygun kule×dalga, yalnız takılı eşya için botun kaydettiği `passive_eligible` sonucudur; envanterdeki her eşyanın tüm kulelerde uygunluğu ölçülmedi. Paket gelmemesi veya uygun fırsat bulunmaması etkisizlik kanıtı değildir.

| Persona | Pasif | Paket tier/adet | Takma tier/adet | Son takılı | Son envanter | Uygun takılı kule×dalga | Uygun değil |
| --- | --- | --- | --- | --- | --- | --- | --- |
| simple | swift_decay | {} | {} | {} | {} | 0 | 0 |
| simple | chain_master | {} | {} | {} | {} | 0 | 0 |
| simple | lingering | {} | {} | {} | {} | 0 | 0 |
| simple | breaking_point | {} | {} | {} | {} | 0 | 0 |
| simple | expanse | {} | {} | {} | {} | 0 | 0 |
| simple | soul_tether | {} | {} | {} | {} | 0 | 0 |
| simple | echo | {} | {} | {} | {} | 0 | 0 |
| simple | blood_oath | {} | {} | {} | {} | 0 | 0 |
| simple | momentum | {} | {} | {} | {} | 0 | 0 |
| simple | harvest | {} | {} | {} | {} | 0 | 0 |
| builder | swift_decay | {'2': 4, '1': 5, '3': 1} | {'3': 1, '2': 1} | {'3': 1} | {'3': 1, '1': 1, '4': 1} | 21 | 0 |
| builder | chain_master | {'2': 5, '1': 4, '3': 1} | {'2': 1} | {'2': 1} | {'4': 1, '3': 2} | 14 | 0 |
| builder | lingering | {'1': 9, '3': 1, '2': 2} | {'3': 1} | {'3': 1} | {'4': 1, '1': 1, '3': 1} | 16 | 0 |
| builder | breaking_point | {'1': 13, '3': 3, '2': 1} | {'1': 1, '3': 1} | {} | {'2': 1, '4': 1, '1': 1, '5': 1} | 3 | 0 |
| builder | expanse | {'2': 2, '1': 6, '3': 1} | {'4': 1} | {'4': 1} | {'1': 2, '3': 1} | 15 | 0 |
| builder | soul_tether | {'2': 1, '3': 1, '1': 9} | {'2': 3, '3': 1, '1': 2} | {'3': 1, '2': 1} | {'1': 1, '3': 2} | 50 | 0 |
| builder | echo | {'1': 4} | {} | {} | {'2': 2} | 0 | 0 |
| builder | blood_oath | {'1': 12, '2': 2, '3': 1} | {'1': 3, '3': 2, '4': 1} | {'4': 1, '3': 1, '1': 1} | {'3': 1, '2': 1, '1': 1} | 56 | 0 |
| builder | momentum | {'1': 12, '2': 5, '3': 1} | {'1': 4, '2': 3, '3': 2, '4': 1} | {'4': 1, '1': 1} | {'2': 2, '1': 1, '4': 1, '3': 1} | 51 | 0 |
| builder | harvest | {'2': 4, '3': 1, '1': 9} | {'1': 3, '2': 2, '3': 1} | {'1': 1, '3': 1} | {'2': 2, '4': 1, '3': 1} | 39 | 0 |
| crafter | swift_decay | {'2': 3, '1': 4, '3': 1} | {'3': 1, '2': 1} | {'3': 1} | {'3': 2, '1': 2} | 9 | 0 |
| crafter | chain_master | {'2': 5, '1': 3, '3': 1} | {} | {} | {'2': 2, '4': 1, '3': 1, '1': 1} | 0 | 0 |
| crafter | lingering | {'1': 8, '2': 2} | {'3': 1} | {'3': 1} | {'3': 1, '1': 2, '2': 1} | 4 | 0 |
| crafter | breaking_point | {'1': 9, '3': 3} | {'1': 1, '3': 1} | {'3': 1} | {'1': 3, '2': 1, '4': 1, '3': 1} | 6 | 0 |
| crafter | expanse | {'2': 2, '1': 5, '3': 1} | {'4': 1} | {'4': 1} | {'1': 3, '2': 1} | 3 | 0 |
| crafter | soul_tether | {'2': 1, '3': 1, '1': 6} | {} | {} | {'2': 3, '3': 1, '1': 2} | 0 | 0 |
| crafter | echo | {'1': 3} | {} | {} | {'2': 1, '1': 1} | 0 | 0 |
| crafter | blood_oath | {'1': 12, '2': 2, '3': 1} | {'1': 2, '2': 1} | {'1': 1} | {'4': 1, '2': 2, '1': 3, '3': 1} | 8 | 0 |
| crafter | momentum | {'1': 9, '2': 5, '3': 1} | {'1': 3, '2': 3, '3': 1} | {} | {'2': 2, '1': 3, '4': 1, '3': 2} | 16 | 0 |
| crafter | harvest | {'2': 3, '3': 1, '1': 9} | {'1': 1, '2': 1} | {} | {'2': 1, '4': 1, '3': 2, '1': 1} | 4 | 0 |
| greedy | swift_decay | {'2': 4, '1': 5, '3': 1} | {'3': 1, '2': 1} | {'3': 1} | {'3': 1, '1': 1, '4': 1} | 14 | 0 |
| greedy | chain_master | {'2': 5, '1': 4, '3': 1} | {} | {} | {'2': 1, '4': 1, '3': 2} | 0 | 0 |
| greedy | lingering | {'1': 9, '3': 1, '2': 2} | {'3': 1} | {'3': 1} | {'4': 1, '1': 1, '3': 1} | 9 | 0 |
| greedy | breaking_point | {'1': 13, '3': 3, '2': 1} | {'1': 1, '3': 1} | {} | {'2': 1, '1': 1, '4': 1, '5': 1} | 6 | 0 |
| greedy | expanse | {'2': 2, '1': 6, '3': 1} | {} | {} | {'4': 1, '1': 2, '3': 1} | 0 | 0 |
| greedy | soul_tether | {'2': 1, '3': 1, '1': 9} | {'2': 4, '3': 1} | {'3': 1, '2': 1} | {'1': 1, '3': 2} | 37 | 0 |
| greedy | echo | {'1': 4} | {} | {} | {'2': 2} | 0 | 0 |
| greedy | blood_oath | {'1': 12, '2': 2, '3': 1} | {'1': 2, '2': 2, '4': 1, '3': 1} | {'4': 1, '2': 1, '3': 1, '1': 1} | {'3': 1, '1': 1} | 46 | 0 |
| greedy | momentum | {'1': 12, '2': 5, '3': 1} | {'1': 3, '2': 3, '3': 1, '4': 1} | {'4': 1} | {'2': 2, '1': 2, '4': 1, '3': 1} | 33 | 0 |
| greedy | harvest | {'2': 4, '3': 1, '1': 9} | {'4': 1, '1': 1, '3': 1, '2': 1} | {'4': 1, '3': 1} | {'2': 2, '1': 1, '3': 1} | 23 | 0 |
| novice | swift_decay | {} | {} | {} | {} | 0 | 0 |
| novice | chain_master | {} | {} | {} | {} | 0 | 0 |
| novice | lingering | {} | {} | {} | {} | 0 | 0 |
| novice | breaking_point | {} | {} | {} | {} | 0 | 0 |
| novice | expanse | {} | {} | {} | {} | 0 | 0 |
| novice | soul_tether | {} | {} | {} | {} | 0 | 0 |
| novice | echo | {} | {} | {} | {} | 0 | 0 |
| novice | blood_oath | {} | {} | {} | {} | 0 | 0 |
| novice | momentum | {} | {} | {} | {} | 0 | 0 |
| novice | harvest | {} | {} | {} | {} | 0 | 0 |

## Tam eşit mana harcaması deneyi

W12–W25 donmuş devam; ölüm olursa kayıt o dalgada biter. Eşitlik aynı tohumun simple/builder/crafter grubundadır; farklı tohumların hedefleri farklı olabilir. Taş maliyeti eşitlenmez. Plan sonrası ücretli ek alımlar kaynak checkpoint yerleşimini değiştirebilir; yalnız eski checkpoint'ten son sınıf sayısı çıkarılmaz.

### Üç kolun ortak tamamlanmış dalgaları (ana DPS/mana karşılaştırması)

| Tohum | Persona | Ortak tam W | Mana | HP kaybı | Öldürme | Sızıntı | Gerçek hasar | Süre | DPS | DPS/mana |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 3 | simple | [12, 13, 14, 15] | 3998 | 0 | 196 | 0 | 28868.167 | 461.25 | 62.587 | 0.016 |
| 3 | builder | [12, 13, 14, 15] | 3998 | 0 | 196 | 0 | 28868.167 | 445.85 | 64.749 | 0.016 |
| 3 | crafter | [12, 13, 14, 15] | 3998 | 17 | 179 | 17 | 27427.111 | 591.05 | 46.404 | 0.012 |
| 17 | simple | [12, 13, 14, 15, 16, 17] | 4551 | 10 | 288 | 10 | 53333.631 | 806.65 | 66.117 | 0.015 |
| 17 | builder | [12, 13, 14, 15, 16, 17] | 4551 | 0 | 298 | 0 | 53822.27 | 672.5 | 80.033 | 0.018 |
| 17 | crafter | [12, 13, 14, 15, 16, 17] | 4551 | 5 | 293 | 5 | 53277.199 | 751.75 | 70.871 | 0.016 |
| 42 | simple | [12, 13, 14, 15, 16] | 4750 | 0 | 247 | 0 | 40108.754 | 865.35 | 46.35 | 0.01 |
| 42 | builder | [12, 13, 14, 15, 16] | 4750 | 0 | 247 | 0 | 40108.754 | 712.8 | 56.269 | 0.012 |
| 42 | crafter | [12, 13, 14, 15, 16] | 4750 | 7 | 240 | 7 | 39539.727 | 709.7 | 55.713 | 0.012 |

### Terminal sonuçlar (kapsamlar farklı; bu hasar/DPS güç sırası değildir)

| Persona | Tohum | Origin W | Mana | Taş | Tamamlanan | Kayıp W | HP | Ham terminal hasar | Ham terminal DPS | Gözlenen W |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| simple | 3 | 11 | 3998 | 55 | 17 | 18 | 0 | 61794.213 | 77.214 | [12, 13, 14, 15, 16, 17, 18] |
| simple | 17 | 11 | 4551 | 55 | 17 | 18 | 0 | 60709.173 | 68.859 | [12, 13, 14, 15, 16, 17, 18] |
| simple | 42 | 11 | 4750 | 55 | 17 | 18 | 0 | 58393.773 | 52.369 | [12, 13, 14, 15, 16, 17, 18] |
| builder | 3 | 11 | 3998 | 67 | 18 | 19 | 0 | 76578.64 | 86.33 | [12, 13, 14, 15, 16, 17, 18, 19] |
| builder | 17 | 11 | 4551 | 67 | 18 | 19 | 0 | 78449.405 | 88.709 | [12, 13, 14, 15, 16, 17, 18, 19] |
| builder | 42 | 11 | 4750 | 91 | 18 | 19 | 0 | 77870.006 | 70.093 | [12, 13, 14, 15, 16, 17, 18, 19] |
| crafter | 3 | 11 | 3998 | 44 | 15 | 16 | 0 | 31778.736 | 48.059 | [12, 13, 14, 15, 16] |
| crafter | 17 | 11 | 4551 | 35 | 18 | 19 | 0 | 74427.474 | 76.406 | [12, 13, 14, 15, 16, 17, 18, 19] |
| crafter | 42 | 11 | 4750 | 44 | 16 | 17 | 0 | 46058.139 | 57.826 | [12, 13, 14, 15, 16, 17] |

### İkili ortak tamamlanmış dalga farkları

| Tohum | Sol | Sağ | Ortak tam W | ΔHP kaybı | Δöldürme | Δsızıntı | Δgerçek hasar | ΔDPS | Terminal pencere farklı |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 3 | simple | builder | [12, 13, 14, 15, 16, 17] | -5 | 5 | -5 | 61.571 | 3.554 | evet |
| 3 | simple | crafter | [12, 13, 14, 15] | 17 | -17 | 17 | -1441.057 | -16.183 | evet |
| 3 | builder | crafter | [12, 13, 14, 15] | 17 | -17 | 17 | -1441.057 | -18.345 | evet |
| 17 | simple | builder | [12, 13, 14, 15, 16, 17] | -10 | 10 | -10 | 488.639 | 13.916 | evet |
| 17 | simple | crafter | [12, 13, 14, 15, 16, 17] | -5 | 5 | -5 | -56.432 | 4.753 | evet |
| 17 | builder | crafter | [12, 13, 14, 15, 16, 17, 18] | 6 | -6 | 6 | -1613.507 | -10.887 | hayır |
| 42 | simple | builder | [12, 13, 14, 15, 16, 17] | -11 | 11 | -11 | 457.046 | 10.41 | evet |
| 42 | simple | crafter | [12, 13, 14, 15, 16] | 7 | -7 | 7 | -569.028 | 9.364 | evet |
| 42 | builder | crafter | [12, 13, 14, 15, 16] | 7 | -7 | 7 | -569.028 | -0.556 | evet |

## Pasif çıkarma karşılaştırmaları

`none` takılı pasifleri korur; `all` hepsini, kimlik ise yalnız o pasifi çıkarır. Δ = çıkarılmış − none. Ortak tamamlanmış dalgalar ana karşılaştırmadır; ölüm dalgasını içeren ortak gözlemler ve tüm tekil dalgalar summary.json içindedir. Eşya çıkarma etkisi bu yerleşim, tier ve pencereye aittir; evrensel 'asla değmez' sonucu değildir. Toplam hasar/DPS düşmanların kaçması veya erken ölümden de değişir.

| Persona | Tohum | Başlangıç W | Çıkarılan | Çıkarılan adet | Ortak tam W | ΔHP kaybı | Δöldürme | Δsızıntı | Δgerçek hasar | ΔDPS | none kayıp W | çıkarılmış kayıp W |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| builder | 17 | 15 | all | 4 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | -0 | 2.475 | — | — |
| builder | 17 | 15 | blood_oath | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | -0 | -0.119 | — | — |
| builder | 17 | 15 | harvest | 2 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 0 | 0 | — | — |
| builder | 17 | 15 | lingering | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | -0 | 2.475 | — | — |
| builder | 17 | 20 | all | 4 | [21, 22, 23, 24, 25] | -3 | 3 | -3 | -5915.456 | -21.76 | — | — |
| builder | 17 | 20 | blood_oath | 1 | [21, 22, 23, 24, 25] | 5 | -5 | 5 | -615.074 | -6.752 | — | — |
| builder | 17 | 20 | harvest | 2 | [21, 22, 23, 24, 25] | 0 | 0 | 0 | 0 | 0 | — | — |
| builder | 17 | 20 | lingering | 1 | [21, 22, 23, 24, 25] | -3 | 4 | -4 | -6569.342 | -7.33 | — | — |
| builder | 3 | 15 | all | 6 | [16, 17, 18, 19, 20] | 2 | -2 | 2 | -201.644 | 22.038 | — | — |
| builder | 3 | 15 | blood_oath | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 0 | 0 | — | — |
| builder | 3 | 15 | chain_master | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 0 | 2.306 | — | — |
| builder | 3 | 15 | expanse | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | -0 | 1.068 | — | — |
| builder | 3 | 15 | soul_tether | 2 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 0 | -2.706 | — | — |
| builder | 3 | 15 | swift_decay | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | -0 | 24.834 | — | — |
| builder | 3 | 20 | all | 6 | [21, 22, 23, 24] | 5 | -5 | 5 | -1559.161 | -3.301 | — | 25 |
| builder | 3 | 20 | blood_oath | 1 | [21, 22, 23, 24, 25] | 0 | 0 | 0 | -225.071 | -0.14 | — | — |
| builder | 3 | 20 | chain_master | 1 | [21, 22, 23, 24, 25] | 3 | -3 | 3 | -3634.493 | 0.938 | — | — |
| builder | 3 | 20 | expanse | 1 | [21, 22, 23, 24, 25] | -1 | 1 | -1 | -709.499 | -0.543 | — | — |
| builder | 3 | 20 | soul_tether | 2 | [21, 22, 23, 24, 25] | 2 | -2 | 2 | -1577.034 | 1.287 | — | — |
| builder | 3 | 20 | swift_decay | 1 | [21, 22, 23, 24, 25] | -1 | 1 | -1 | -766.973 | -3.347 | — | — |
| builder | 42 | 15 | all | 3 | [16, 17, 18, 19, 20] | 1 | -1 | 1 | -17.808 | -9.718 | — | — |
| builder | 42 | 15 | blood_oath | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 43.478 | -10.867 | — | — |
| builder | 42 | 15 | momentum | 2 | [16, 17, 18, 19, 20] | -2 | 2 | -2 | 268.775 | -8.883 | — | — |
| builder | 42 | 20 | all | 3 | [21, 22, 23, 24, 25] | 4 | -4 | 4 | -129.352 | 3.863 | — | — |
| builder | 42 | 20 | blood_oath | 1 | [21, 22, 23, 24, 25] | 1 | -1 | 1 | -539.382 | -0.874 | — | — |
| builder | 42 | 20 | momentum | 2 | [21, 22, 23, 24] | 5 | -5 | 5 | -968.244 | 7.98 | — | 25 |
| crafter | 17 | 15 | all | 2 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 541.371 | -3.886 | — | — |
| crafter | 17 | 15 | momentum | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 611.319 | -4.579 | — | — |
| crafter | 17 | 15 | swift_decay | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 93.937 | -0.896 | — | — |
| crafter | 17 | 20 | all | 2 | [21, 22] | -3 | 3 | -3 | 1007.465 | -2.604 | 23 | 23 |
| crafter | 17 | 20 | breaking_point | 1 | [21, 22] | 0 | 0 | 0 | 0 | 0 | 23 | 23 |
| crafter | 17 | 20 | lingering | 1 | [21, 22] | -3 | 3 | -3 | 1007.465 | -2.778 | 23 | 23 |
| crafter | 3 | 15 | all | 2 | [16, 17, 18, 19] | 6 | -6 | 6 | -796.562 | -0.125 | — | 20 |
| crafter | 3 | 15 | momentum | 2 | [16, 17, 18, 19] | 6 | -6 | 6 | -796.562 | -0.125 | — | 20 |
| crafter | 3 | 20 | all | 2 | [] | 0 | 0 | 0 | 0 | — | 21 | 21 |
| crafter | 3 | 20 | expanse | 1 | [] | 0 | 0 | 0 | 0 | — | 21 | 21 |
| crafter | 3 | 20 | swift_decay | 1 | [] | 0 | 0 | 0 | 0 | — | 21 | 21 |
| crafter | 42 | 15 | all | 1 | [16, 17, 18, 19, 20] | 6 | -6 | 6 | -751.315 | 1.618 | — | — |
| crafter | 42 | 15 | blood_oath | 1 | [16, 17, 18, 19, 20] | 6 | -6 | 6 | -751.315 | 1.618 | — | — |
| crafter | 42 | 20 | all | 1 | [] | 0 | 0 | 0 | 0 | — | 21 | 21 |
| crafter | 42 | 20 | blood_oath | 1 | [] | 0 | 0 | 0 | 0 | — | 21 | 21 |
| greedy | 17 | 15 | all | 4 | [16, 17, 18, 19] | 6 | -6 | 6 | -992.707 | -1.683 | — | 20 |
| greedy | 17 | 15 | blood_oath | 2 | [16, 17, 18, 19, 20] | 6 | -6 | 6 | -1242.02 | -2.034 | — | — |
| greedy | 17 | 15 | breaking_point | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 11.293 | 0.018 | — | — |
| greedy | 17 | 15 | lingering | 1 | [16, 17, 18, 19, 20] | 8 | -8 | 8 | -852.569 | 0.524 | — | — |
| greedy | 17 | 20 | all | 4 | [] | 0 | 0 | 0 | 0 | — | 22 | 21 |
| greedy | 17 | 20 | blood_oath | 2 | [] | 0 | 0 | 0 | 0 | — | 22 | 21 |
| greedy | 17 | 20 | harvest | 1 | [21] | 0 | 0 | 0 | 0 | 0 | 22 | 22 |
| greedy | 17 | 20 | lingering | 1 | [] | 0 | 0 | 0 | 0 | — | 22 | 21 |
| greedy | 3 | 15 | all | 5 | [16, 17, 18, 19, 20] | 9 | -9 | 9 | -1748.733 | -5.237 | — | — |
| greedy | 3 | 15 | blood_oath | 1 | [16, 17, 18, 19, 20] | 7 | -7 | 7 | -1726.25 | -4.157 | — | — |
| greedy | 3 | 15 | harvest | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 0 | 0 | — | — |
| greedy | 3 | 15 | soul_tether | 2 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | 1059.573 | 2.874 | — | — |
| greedy | 3 | 15 | swift_decay | 1 | [16, 17, 18, 19, 20] | 0 | 0 | 0 | -65.67 | -1.278 | — | — |
| greedy | 3 | 20 | all | 5 | [21, 22] | 15 | -15 | 15 | -3894.265 | -25.1 | 23 | 23 |
| greedy | 3 | 20 | blood_oath | 1 | [21, 22] | 13 | -13 | 13 | -3579.896 | -15.266 | 23 | 23 |
| greedy | 3 | 20 | harvest | 1 | [21, 22] | 0 | 0 | 0 | 0 | 0 | 23 | 23 |
| greedy | 3 | 20 | soul_tether | 2 | [21, 22] | 3 | -3 | 3 | -1413.864 | -2.624 | 23 | 23 |
| greedy | 3 | 20 | swift_decay | 1 | [21, 22] | -1 | 1 | -1 | 228.467 | 4.086 | 23 | 23 |
| greedy | 42 | 15 | all | 2 | [16, 17, 18] | 0 | 0 | 0 | -332.942 | -1.174 | 19 | 19 |
| greedy | 42 | 15 | blood_oath | 1 | [16, 17, 18] | 0 | 0 | 0 | -283.376 | -0.27 | 19 | 19 |
| greedy | 42 | 15 | momentum | 1 | [16, 17, 18] | 0 | 0 | 0 | -2.7 | -0.007 | 19 | 19 |
| greedy | 42 | 20 | all | 2 | [] | 0 | 0 | 0 | 0 | — | 22 | 21 |
| greedy | 42 | 20 | blood_oath | 1 | [21] | 2 | -2 | 2 | 817.376 | -7.826 | 22 | 22 |
| greedy | 42 | 20 | momentum | 1 | [] | 0 | 0 | 0 | 0 | — | 22 | 21 |

## Kapsam ve doğrulama

| Kontrol | Sonuç |
| --- | --- |
| primary_tag | "accepted" |
| study_present | 15 |
| study_expected | 15 |
| study_missing | [] |
| equal_present | 9 |
| equal_expected | 9 |
| equal_missing | [] |
| passive_present | 83 |
| passive_expected_from_reached_equipped_checkpoints | 83 |
| passive_missing | [] |
| passive_expected_rule | "builder/crafter/greedy mevcut study W15/W20 sağ checkpoint, en az bir takılı pasif: none/all/her takılı kimlik; eksik study için kapsam bilinmez" |


Maksimum mutlak kule hasarı atıf kalanı: 0 (sınır 1e-05).

Fork çıktısı çalışma zamanı betik hash'lerini kaydetmiyor; checkpoint SHA256 ve varsa checkpoint kaynak hash'leri kontrol edilir, fork çalıştırma anının kod özdeşliği bu alanlardan kanıtlanamaz. Eşit bütçe deneyi ana persona serisinin önceki satın alma ön kontrolü sürümünden ayrı bir deneydir; ana serinin toplamlarına katılmaz.

### Uyarılar

- Farklı ölüm pencerelerinin toplamları doğrudan güç karşılaştırması değildir; W25 sağ kalanlar tavanla sansürlüdür

### Hatalar

- Yok.

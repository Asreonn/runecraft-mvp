# RuneCraft — oyun sayıları denetimi

Üretilen kaynak envanteri + gerçek Godot metotlarıyla değerlendirilmiş tablolar. Denge önerisi değildir.

Sayısal kayıt: **4832**; veri/kod ayrımı JSON `origin` alanında. Kod adayları görsel sabitleri, indeksleri ve korumaları da içerir; bunlar otomatik olarak denge ayarı sayılmaz.

Satır numarası özgün kaynak içindir. Override ile yeni anahtarın kaynak satırı yoktur (`null`); `base_value` önceki değerdir. Tam derlenmiş her rün G1–G5 programı `numbers.json/runtime/runes` içinde.

## Spec ↔ kod / referans sapmaları

| Tür | Konu | Bulgular | Kaynak |
|---|---|---|---|
| unconsumed_spec | boss stones_per_kill | Ödül Enemy.TYPES taş değerinden okunur; economy.stones_per_kill bu yolda okunmaz. Spec=10, runtime=10. | `scripts/enemy.gd:TYPES / scripts/game.gd:on_enemy_killed` |
| unconsumed_spec | brute stones_per_kill | Ödül Enemy.TYPES taş değerinden okunur; economy.stones_per_kill bu yolda okunmaz. Spec=3, runtime=3. | `scripts/enemy.gd:TYPES / scripts/game.gd:on_enemy_killed` |
| unconsumed_spec | fast stones_per_kill | Ödül Enemy.TYPES taş değerinden okunur; economy.stones_per_kill bu yolda okunmaz. Spec=1, runtime=1. | `scripts/enemy.gd:TYPES / scripts/game.gd:on_enemy_killed` |
| unconsumed_spec | normal stones_per_kill | Ödül Enemy.TYPES taş değerinden okunur; economy.stones_per_kill bu yolda okunmaz. Spec=1, runtime=1. | `scripts/enemy.gd:TYPES / scripts/game.gd:on_enemy_killed` |
| hard_coded_rule | wave count / composition / champion | 6+2n, tavan34; fast her3, brute her5; boss her5 dalga. Spec waves.packs yalnız aralık seçer; eski paket grubu ve uzun boşluk kullanılmaz. | `scripts/game.gd:wave_schedule; scripts/world/campaign.gd:boss_wave` |
| documented_runtime_reference_difference | runtime scale and targeting | Python reference scale ve kule sınıfı/pasif katmanını modellemez; hücre merkezli hedefleme farklıdır. Formül DPS gerçek Godot DPS yerine kullanılamaz. | `docs/DECISIONS.md:12-21; scripts/tower.gd; rules/python/sim.py` |
| cost_semantics | reference recipe cost vs actual shopping | rl.cost referans taban maliyetidir; gerçek alım çarpanı, dalga sonrası fiyat soğuması, paket/tüccar ve paid stone fiyatı için satın alma defteri gerekir. | `scripts/rune_lib.gd:cost; scripts/economy.gd:rune_cost` |
| legacy_default | sharpshooter neutral legacy body | Boş rolls olan tarihsel sharpshooter sınıf katsayılarını atlar. Ölçüm yeni ortak gövde zarlarıyla açık sınıfı kullanır. | `scripts/tower.gd:class_def` |
| unconsumed_spec | waves.packs group pause fields | Paket boyutu ve dış boşluğu geçmiş zamanlayıcıya ait; güncel sürekli ordu yalnız packs[*][0] eşik ve [2] iç aralığını ençok0.24sn olarak okur. | `scripts/game.gd:wave_schedule` |
| unconsumed_spec | economy.sell.tower_refund_pct_of_paid | Gerçek oran economy.shop.tower_sell_refund alanından okunur; min(paid,rebuild) tabanına uygulanır. Eski sell/superseded mana iadesi uygulanmaz. | `scripts/economy.gd:tower_refund` |
| stale_comment | scale.note / shop.note | scale.note içindeki No campaign ramp güncel akışı anlatmaz: campaign.ramp uygulanır. Shop notundaki owned üssünün gerçeği satın alınan gövde sayısıdır, satış azaltmaz. | `data/rune_mechanics_v1.json:scale.note, economy.shop.note` |
| implemented_carry | map carry-over | Mana ve taş bakiyesi %100 taşınır; yeni haritada kale HP yenilenir, kuleler/rünler/armory temizlenir. Artifact taşıması henüz boş liste kancasıdır; ek oran yaması yoktur. | `scripts/game.gd:_next_map / _clear_run` |
| same_sink_alias | light / scout exploration | Bugünkü ışık/keşif maliyeti wisp uçuşunun karo başına mana ücretidir. Ayrı bir ışık satın alımı veya taşlı keşif ücreti uygulanmaz; iki kez sayılmaz. | `scripts/world/probe.gd:step; data/world_v1.json:probe.mana_per_tile` |

## Düşmanlar

| Tür | Can çarpanı | Hız karo/sn | Zırh | Taş/öldürme | Mana/öldürme |
|---|---|---|---|---|---|
| boss | 12.0 | 0.55 | 0.2 | 10 | 8 |
| brute | 2.6 | 0.7 | 0.25 | 3 | 8 |
| fast | 0.55 | 1.65 | 0.0 | 1 | 8 |
| normal | 1.0 | 1.0 | 0.1 | 1 | 8 |

## Harita / kamp / dalga çalışma zamanı

Her harita 1–3 için kamp çarpanları uygulanır. Geometri map1 seed3; sonraki haritalar burada yeniden üretilmez. Kamp mesafeleri `runtime.camps`; gerçek kampanya profilleri ayrı araçtadır.

| Harita | Kamp | Dalga | Ordu | Normal HP | Brute HP | Boss HP | Temizleme mana |
|---|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 18 | 6.816 | 17.722 | 98.152 | 72.0 |
| 1 | 1 | 2 | 23 | 7.934 | 20.629 | 114.253 | 79.0 |
| 1 | 1 | 3 | 28 | 10.067 | 26.174 | 144.964 | 86.0 |
| 1 | 1 | 4 | 33 | 12.773 | 33.210 | 183.930 | 93.0 |
| 1 | 1 | 5 | 42 | 16.206 | 42.136 | 233.371 | 100.0 |
| 1 | 2 | 6 | 42 | 18.253 | 47.458 | 262.843 | 107.0 |
| 1 | 2 | 7 | 46 | 23.159 | 60.214 | 333.496 | 114.0 |
| 1 | 2 | 8 | 52 | 29.385 | 76.400 | 423.139 | 121.0 |
| 1 | 2 | 9 | 57 | 37.283 | 96.937 | 536.879 | 128.0 |
| 1 | 2 | 10 | 70 | 47.305 | 122.993 | 681.192 | 135.0 |
| 1 | 3 | 11 | 66 | 53.279 | 138.526 | 767.220 | 142.0 |
| 1 | 3 | 12 | 71 | 67.601 | 175.762 | 973.449 | 149.0 |
| 1 | 3 | 13 | 76 | 85.772 | 223.006 | 1235.112 | 156.0 |
| 1 | 3 | 14 | 83 | 108.827 | 282.950 | 1567.110 | 163.0 |
| 1 | 3 | 15 | 93 | 138.080 | 359.007 | 1988.349 | 170.0 |
| 1 | 4 | 16 | 82 | 155.518 | 404.346 | 2239.457 | 177.0 |
| 1 | 4 | 17 | 83 | 197.321 | 513.035 | 2841.424 | 184.0 |
| 1 | 4 | 18 | 83 | 250.361 | 650.939 | 3605.198 | 191.0 |
| 1 | 4 | 19 | 84 | 317.658 | 825.911 | 4574.275 | 198.0 |
| 1 | 4 | 20 | 95 | 403.044 | 1047.916 | 5803.841 | 205.0 |
| 1 | 5 | 21 | 83 | 453.945 | 1180.257 | 6536.808 | 212.0 |
| 1 | 5 | 22 | 84 | 575.965 | 1497.510 | 8293.902 | 219.0 |
| 1 | 5 | 23 | 85 | 730.785 | 1900.041 | 10523.302 | 226.0 |
| 1 | 5 | 24 | 86 | 927.220 | 2410.772 | 13351.966 | 233.0 |
| 1 | 5 | 25 | 96 | 1176.457 | 3058.787 | 16940.974 | 240.0 |
| 1 | 6 | 26 | 85 | 1325.031 | 3445.081 | 19080.450 | 247.0 |
| 1 | 6 | 27 | 86 | 1681.200 | 4371.119 | 24209.275 | 254.0 |
| 1 | 6 | 28 | 87 | 2133.106 | 5546.076 | 30716.728 | 261.0 |
| 1 | 6 | 29 | 88 | 2706.485 | 7036.861 | 38973.385 | 268.0 |
| 1 | 6 | 30 | 98 | 3433.988 | 8928.369 | 49449.431 | 275.0 |
| 2 | 1 | 1 | 19 | 10.906 | 28.355 | 157.044 | 72.0 |
| 2 | 1 | 2 | 25 | 12.695 | 33.006 | 182.805 | 79.0 |
| 2 | 1 | 3 | 30 | 16.107 | 41.879 | 231.943 | 86.0 |
| 2 | 1 | 4 | 36 | 20.437 | 53.135 | 294.289 | 93.0 |
| 2 | 1 | 5 | 46 | 25.930 | 67.418 | 373.393 | 100.0 |
| 2 | 2 | 6 | 45 | 29.205 | 75.933 | 420.549 | 107.0 |
| 2 | 2 | 7 | 50 | 37.055 | 96.343 | 533.593 | 114.0 |
| 2 | 2 | 8 | 56 | 47.015 | 122.240 | 677.023 | 121.0 |
| 2 | 2 | 9 | 61 | 59.653 | 155.098 | 859.007 | 128.0 |
| 2 | 2 | 10 | 75 | 75.688 | 196.789 | 1089.908 | 135.0 |
| 2 | 3 | 11 | 71 | 85.247 | 221.641 | 1227.552 | 142.0 |
| 2 | 3 | 12 | 77 | 108.161 | 281.219 | 1557.518 | 149.0 |
| 2 | 3 | 13 | 83 | 137.235 | 356.810 | 1976.179 | 156.0 |
| 2 | 3 | 14 | 89 | 174.123 | 452.721 | 2507.376 | 163.0 |
| 2 | 3 | 15 | 100 | 220.928 | 574.412 | 3181.358 | 170.0 |
| 2 | 4 | 16 | 88 | 248.829 | 646.954 | 3583.132 | 177.0 |
| 2 | 4 | 17 | 89 | 315.714 | 820.856 | 4546.278 | 184.0 |
| 2 | 4 | 18 | 90 | 400.578 | 1041.502 | 5768.317 | 191.0 |
| 2 | 4 | 19 | 91 | 508.253 | 1321.457 | 7318.841 | 198.0 |
| 2 | 4 | 20 | 102 | 644.871 | 1676.665 | 9286.145 | 205.0 |
| 2 | 5 | 21 | 90 | 726.312 | 1888.411 | 10458.892 | 212.0 |
| 2 | 5 | 22 | 91 | 921.545 | 2396.016 | 13270.243 | 219.0 |
| 2 | 5 | 23 | 92 | 1169.256 | 3040.065 | 16837.284 | 226.0 |
| 2 | 5 | 24 | 93 | 1483.552 | 3857.235 | 21363.146 | 233.0 |
| 2 | 5 | 25 | 104 | 1882.330 | 4894.059 | 27105.559 | 240.0 |
| 2 | 6 | 26 | 92 | 2120.050 | 5512.130 | 30528.720 | 247.0 |
| 2 | 6 | 27 | 93 | 2689.919 | 6993.791 | 38734.840 | 254.0 |
| 2 | 6 | 28 | 94 | 3412.970 | 8873.721 | 49146.765 | 261.0 |
| 2 | 6 | 29 | 95 | 4330.376 | 11258.978 | 62357.416 | 268.0 |
| 2 | 6 | 30 | 106 | 5494.381 | 14285.391 | 79119.089 | 275.0 |
| 3 | 1 | 1 | 21 | 17.449 | 45.368 | 251.270 | 72.0 |
| 3 | 1 | 2 | 27 | 20.312 | 52.810 | 292.487 | 79.0 |
| 3 | 1 | 3 | 32 | 25.771 | 67.006 | 371.108 | 86.0 |
| 3 | 1 | 4 | 38 | 32.699 | 85.017 | 470.862 | 93.0 |
| 3 | 1 | 5 | 49 | 41.488 | 107.869 | 597.430 | 100.0 |
| 3 | 2 | 6 | 49 | 46.728 | 121.492 | 672.879 | 107.0 |
| 3 | 2 | 7 | 54 | 59.288 | 154.149 | 853.749 | 114.0 |
| 3 | 2 | 8 | 61 | 75.225 | 195.584 | 1083.237 | 121.0 |
| 3 | 2 | 9 | 66 | 95.445 | 248.157 | 1374.410 | 128.0 |
| 3 | 2 | 10 | 81 | 121.101 | 314.862 | 1743.852 | 135.0 |
| 3 | 3 | 11 | 76 | 136.395 | 354.626 | 1964.083 | 142.0 |
| 3 | 3 | 12 | 83 | 173.058 | 449.950 | 2492.029 | 149.0 |
| 3 | 3 | 13 | 89 | 219.575 | 570.896 | 3161.886 | 156.0 |
| 3 | 3 | 14 | 96 | 278.597 | 724.353 | 4011.801 | 163.0 |
| 3 | 3 | 15 | 108 | 353.484 | 919.059 | 5090.173 | 170.0 |
| 3 | 4 | 16 | 95 | 398.126 | 1035.127 | 5733.011 | 177.0 |
| 3 | 4 | 17 | 96 | 505.142 | 1313.369 | 7274.044 | 184.0 |
| 3 | 4 | 18 | 97 | 640.924 | 1666.403 | 9229.307 | 191.0 |
| 3 | 4 | 19 | 98 | 813.205 | 2114.332 | 11710.145 | 198.0 |
| 3 | 4 | 20 | 110 | 1031.794 | 2682.664 | 14857.832 | 205.0 |
| 3 | 5 | 21 | 97 | 1162.099 | 3021.458 | 16734.228 | 212.0 |
| 3 | 5 | 22 | 98 | 1474.471 | 3833.626 | 21232.388 | 219.0 |
| 3 | 5 | 23 | 99 | 1870.809 | 4864.104 | 26939.654 | 226.0 |
| 3 | 5 | 24 | 100 | 2373.683 | 6171.575 | 34181.033 | 233.0 |
| 3 | 5 | 25 | 112 | 3011.729 | 7830.495 | 43368.895 | 240.0 |
| 3 | 6 | 26 | 99 | 3392.080 | 8819.408 | 48845.952 | 247.0 |
| 3 | 6 | 27 | 100 | 4303.871 | 11190.065 | 61975.744 | 254.0 |
| 3 | 6 | 28 | 101 | 5460.752 | 14197.954 | 78634.824 | 261.0 |
| 3 | 6 | 29 | 102 | 6928.602 | 18014.365 | 99771.865 | 268.0 |
| 3 | 6 | 30 | 115 | 8791.010 | 22856.626 | 126590.542 | 275.0 |

## Yeni ortak kule gövdeleri

| Sınıf | Aralık sn | Kök güç çarpanı | Kale kotunda menzil | Özel değerler |
|---|---|---|---|---|
| sharpshooter | 0.60000 | 0.25000 | 5.500 | `{"attack": 1.25, "range_add": 1.5, "shape": "single"}` |
| volley | 0.75000 | 0.12500 | 4.000 | `{"power": 0.5, "shape": "volley", "targets": 3.0}` |
| siege | 1.36364 | 0.45000 | 4.000 | `{"attack": 0.55, "fraction": 0.4, "power": 1.8, "radius": 0.6, "shape": "splash"}` |
| nova | 0.75000 | 0.11250 | 2.400 | `{"power": 0.45, "range_mult": 0.6, "shape": "nova", "targets": 8.0}` |
| focus | 0.30000 | 0.25000 | 4.000 | `{"attack": 2.5, "ramp_from": 0.4, "ramp_s": 3.0, "ramp_to": 1.4, "shape": "beam_ramp"}` |
| trapper | 1.07143 | 0.25000 | 4.000 | `{"attack": 0.7, "shape": "trap", "trap_ahead": 1.0, "trap_cap": 3.0, "trap_life": 10.0}` |

## Tek kaynak tablosu — tüm sayısal yapraklar ve kod sabitleri

Historical kayıtlar eski modeldir; reference target otomatik referans hedefidir. Declared alanlar için kullanım semantiği yukarıdaki sapma listesiyle birlikte okunur.

| Kategori / kullanım | Kaynak:satır | Anahtar / bağlam | Değer |
|---|---|---|---|
| other/source inventory / declared | `data/keywords_v1.json:2` | `version` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:2` | `version` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:6` | `recruitment.stones` | 24 |
| costs/merchant / declared | `data/merchants_v1.json:15` | `archetypes.castle.product_mix.pack` | 4 |
| costs/merchant / declared | `data/merchants_v1.json:18` | `archetypes.castle.rarity_weights[0]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:19` | `archetypes.castle.rarity_weights[1]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:20` | `archetypes.castle.rarity_weights[2]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:21` | `archetypes.castle.rarity_weights[3]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:22` | `archetypes.castle.rarity_weights[4]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:24` | `archetypes.castle.stock_size` | 4 |
| costs/merchant / declared | `data/merchants_v1.json:27` | `archetypes.castle.restock.waves` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:30` | `archetypes.castle.price_modifiers.pack` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:43` | `archetypes.tower_smith.product_mix.pack` | 4 |
| costs/merchant / declared | `data/merchants_v1.json:44` | `archetypes.tower_smith.product_mix.body` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:47` | `archetypes.tower_smith.rarity_weights[0]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:48` | `archetypes.tower_smith.rarity_weights[1]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:49` | `archetypes.tower_smith.rarity_weights[2]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:50` | `archetypes.tower_smith.rarity_weights[3]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:51` | `archetypes.tower_smith.rarity_weights[4]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:53` | `archetypes.tower_smith.stock_size` | 6 |
| costs/merchant / declared | `data/merchants_v1.json:56` | `archetypes.tower_smith.restock.waves` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:59` | `archetypes.tower_smith.price_modifiers.pack` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:60` | `archetypes.tower_smith.price_modifiers.body` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:64` | `archetypes.tower_smith.single_guarantee.body` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:72` | `archetypes.runesmith.product_mix.pack` | 4 |
| costs/merchant / declared | `data/merchants_v1.json:73` | `archetypes.runesmith.product_mix.rune` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:76` | `archetypes.runesmith.rarity_weights[0]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:77` | `archetypes.runesmith.rarity_weights[1]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:78` | `archetypes.runesmith.rarity_weights[2]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:79` | `archetypes.runesmith.rarity_weights[3]` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:80` | `archetypes.runesmith.rarity_weights[4]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:82` | `archetypes.runesmith.stock_size` | 6 |
| costs/merchant / declared | `data/merchants_v1.json:85` | `archetypes.runesmith.restock.waves` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:88` | `archetypes.runesmith.price_modifiers.pack` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:89` | `archetypes.runesmith.price_modifiers.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:93` | `archetypes.runesmith.single_guarantee.rune` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:101` | `archetypes.charm_seller.product_mix.pack` | 3 |
| costs/merchant / declared | `data/merchants_v1.json:102` | `archetypes.charm_seller.product_mix.passive` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:103` | `archetypes.charm_seller.product_mix.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:106` | `archetypes.charm_seller.rarity_weights[0]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:107` | `archetypes.charm_seller.rarity_weights[1]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:108` | `archetypes.charm_seller.rarity_weights[2]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:109` | `archetypes.charm_seller.rarity_weights[3]` | 2 |
| costs/merchant / declared | `data/merchants_v1.json:110` | `archetypes.charm_seller.rarity_weights[4]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:112` | `archetypes.charm_seller.stock_size` | 6 |
| costs/merchant / declared | `data/merchants_v1.json:115` | `archetypes.charm_seller.restock.waves` | 3 |
| costs/merchant / declared | `data/merchants_v1.json:118` | `archetypes.charm_seller.price_modifiers.pack` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:119` | `archetypes.charm_seller.price_modifiers.passive` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:120` | `archetypes.charm_seller.price_modifiers.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:124` | `archetypes.charm_seller.single_guarantee.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:133` | `archetypes.pack_trader.product_mix.pack` | 4 |
| costs/merchant / declared | `data/merchants_v1.json:134` | `archetypes.pack_trader.product_mix.body` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:135` | `archetypes.pack_trader.product_mix.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:138` | `archetypes.pack_trader.rarity_weights[0]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:139` | `archetypes.pack_trader.rarity_weights[1]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:140` | `archetypes.pack_trader.rarity_weights[2]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:141` | `archetypes.pack_trader.rarity_weights[3]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:142` | `archetypes.pack_trader.rarity_weights[4]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:144` | `archetypes.pack_trader.stock_size` | 6 |
| costs/merchant / declared | `data/merchants_v1.json:147` | `archetypes.pack_trader.restock.waves` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:150` | `archetypes.pack_trader.price_modifiers.pack` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:151` | `archetypes.pack_trader.price_modifiers.body` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:152` | `archetypes.pack_trader.price_modifiers.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:156` | `archetypes.pack_trader.single_guarantee.body` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:157` | `archetypes.pack_trader.single_guarantee.rune` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:166` | `archetypes.artifact_keeper.product_mix.artifact` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:169` | `archetypes.artifact_keeper.rarity_weights[0]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:170` | `archetypes.artifact_keeper.rarity_weights[1]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:171` | `archetypes.artifact_keeper.rarity_weights[2]` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:172` | `archetypes.artifact_keeper.rarity_weights[3]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:173` | `archetypes.artifact_keeper.rarity_weights[4]` | 1 |
| costs/merchant / declared | `data/merchants_v1.json:175` | `archetypes.artifact_keeper.stock_size` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:178` | `archetypes.artifact_keeper.restock.waves` | 0 |
| costs/merchant / declared | `data/merchants_v1.json:181` | `archetypes.artifact_keeper.price_modifiers.artifact` | 1 |
| other/source inventory / declared | `data/prop_meta.json:3` | `deco_boulder_large.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:4` | `deco_boulder_large.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:7` | `deco_bush_block_a.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:8` | `deco_bush_block_a.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:11` | `deco_bush_block_b.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:12` | `deco_bush_block_b.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:15` | `deco_bush_block_c.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:16` | `deco_bush_block_c.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:19` | `deco_bush_cluster.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:20` | `deco_bush_cluster.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:23` | `deco_bush_single.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:24` | `deco_bush_single.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:27` | `deco_bush_stack.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:28` | `deco_bush_stack.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:31` | `deco_crate.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:32` | `deco_crate.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:35` | `deco_fence.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:36` | `deco_fence.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:39` | `deco_flower_clover_blue.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:40` | `deco_flower_clover_blue.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:43` | `deco_flower_clover_red.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:44` | `deco_flower_clover_red.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:47` | `deco_flower_clover_white.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:48` | `deco_flower_clover_white.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:51` | `deco_flower_pair.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:52` | `deco_flower_pair.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:55` | `deco_flower_single.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:56` | `deco_flower_single.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:59` | `deco_flower_tiny_white.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:60` | `deco_flower_tiny_white.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:63` | `deco_flower_tiny_yellow.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:64` | `deco_flower_tiny_yellow.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:67` | `deco_grass_cube.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:68` | `deco_grass_cube.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:71` | `deco_grass_tiny.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:72` | `deco_grass_tiny.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:75` | `deco_log_short.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:76` | `deco_log_short.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:79` | `deco_reeds.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:80` | `deco_reeds.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:83` | `deco_rock_block_a.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:84` | `deco_rock_block_a.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:87` | `deco_rock_block_b.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:88` | `deco_rock_block_b.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:91` | `deco_rock_block_c.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:92` | `deco_rock_block_c.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:95` | `deco_rock_mountain_a.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:96` | `deco_rock_mountain_a.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:99` | `deco_rock_mountain_b.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:100` | `deco_rock_mountain_b.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:103` | `deco_rock_outcrop.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:104` | `deco_rock_outcrop.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:107` | `deco_stone_cube.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:108` | `deco_stone_cube.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:111` | `deco_stone_pair.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:112` | `deco_stone_pair.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:115` | `deco_tree_box_big.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:116` | `deco_tree_box_big.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:119` | `deco_tree_box_big_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:120` | `deco_tree_box_big_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:123` | `deco_tree_box_big_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:124` | `deco_tree_box_big_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:127` | `deco_tree_box_side.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:128` | `deco_tree_box_side.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:131` | `deco_tree_box_side_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:132` | `deco_tree_box_side_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:135` | `deco_tree_box_side_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:136` | `deco_tree_box_side_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:139` | `deco_tree_box_small.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:140` | `deco_tree_box_small.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:143` | `deco_tree_box_small_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:144` | `deco_tree_box_small_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:147` | `deco_tree_box_small_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:148` | `deco_tree_box_small_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:151` | `deco_tree_box_tall.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:152` | `deco_tree_box_tall.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:155` | `deco_tree_box_tall_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:156` | `deco_tree_box_tall_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:159` | `deco_tree_box_tall_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:160` | `deco_tree_box_tall_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:163` | `deco_tree_cubes_a.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:164` | `deco_tree_cubes_a.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:167` | `deco_tree_cubes_a_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:168` | `deco_tree_cubes_a_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:171` | `deco_tree_cubes_a_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:172` | `deco_tree_cubes_a_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:175` | `deco_tree_cubes_b.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:176` | `deco_tree_cubes_b.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:179` | `deco_tree_cubes_b_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:180` | `deco_tree_cubes_b_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:183` | `deco_tree_cubes_b_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:184` | `deco_tree_cubes_b_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:187` | `deco_tree_cubes_c.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:188` | `deco_tree_cubes_c.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:191` | `deco_tree_cubes_c_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:192` | `deco_tree_cubes_c_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:195` | `deco_tree_cubes_c_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:196` | `deco_tree_cubes_c_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:199` | `deco_tree_round.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:200` | `deco_tree_round.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:203` | `deco_tree_round_cool.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:204` | `deco_tree_round_cool.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:207` | `deco_tree_round_warm.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:208` | `deco_tree_round_warm.cz` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:211` | `deco_wood_marker.cx` | 0.0 |
| other/source inventory / declared | `data/prop_meta.json:212` | `deco_wood_marker.cz` | 0.0 |
| other/source inventory / declared | `data/rune_colors_v4.json:3` | `step` | 0.1 |
| other/source inventory / declared | `data/rune_colors_v4.json:4` | `dormant_glow_mix` | 0.45 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:3` | `version` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:23` | `reference.attack_period_s` | 1.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:24` | `reference.tick_s` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:25` | `reference.field_tick_s` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:26` | `reference.tower_range_tiles` | 4.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:27` | `reference.tower_offset_from_path_tiles` | 2.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:29` | `reference.wave.count` | 6 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:30` | `reference.wave.hp` | 120 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:31` | `reference.wave.speed_tiles_s` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:32` | `reference.wave.spacing_tiles` | 0.6 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:33` | `reference.wave.armor_pct` | 0.1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:35` | `reference.sim_seconds` | 14.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:36` | `reference.dt` | 0.05 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:41` | `coefficients.depth_damage` | 0.8 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:42` | `coefficients.depth_control` | 0.85 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:44` | `coefficients.sibling_same_damage[0]` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:45` | `coefficients.sibling_same_damage[1]` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:46` | `coefficients.sibling_same_damage[2]` | 0.25 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:47` | `coefficients.sibling_same_damage[3]` | 0.125 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:73` | `coefficients.width_decay` | 0.75 |
| other/source inventory / historical | `data/rune_mechanics_v1.json:133` | `coefficients.v1.depth_damage` | 0.7 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:137` | `coefficients.depth_economy` | 0.72 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:142` | `coefficients.area_secondary_damage` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:146` | `budgets.applications_per_root_event` | 16 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:147` | `budgets.max_generation` | 2 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:149` | `budgets.max_generation_hard` | 8 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:150` | `budgets.chain_range_tiles` | 1.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:151` | `budgets.fields_per_tower` | 8 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:152` | `budgets.extra_beetles_from_brood` | 2 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:157` | `budgets.field_reentry_icd_s` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:165` | `interactions[0].effect.damage_mult` | 1.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:166` | `interactions[0].effect.chain_range_mult` | 1.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:177` | `interactions[1].effect.threshold_minus` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:187` | `interactions[2].effect.duration_mult` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:198` | `interactions[3].effect.dist_mult` | 1.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:218` | `interactions[5].effect.dist_mult` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:227` | `carriers.projectile_hit.coef` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:246` | `carriers.impact_hit.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:260` | `carriers.entity_attack.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:278` | `carriers.dot_tick.coef` | 0.45 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:289` | `carriers.status_apply.coef` | 0.6 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:300` | `carriers.threshold.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:314` | `carriers.retarget.coef` | 0.6 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:326` | `carriers.impact_area.coef` | 0.6 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:338` | `carriers.field.coef` | 0.3 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:349` | `carriers.forced_move.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:359` | `carriers.movement.coef` | 0.4 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:369` | `carriers.death.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:382` | `carriers.spawn.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:393` | `carriers.mark.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:403` | `carriers.heal.coef` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:413` | `carriers.defense.coef` | 0.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:421` | `carriers.field_enter.coef` | 1.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:440` | `carriers.field_exit.coef` | 1.0 |
| income/costs / declared | `data/rune_mechanics_v1.json:496` | `economy.rune_buy_g1_mana.default` | 40 |
| income/costs / declared | `data/rune_mechanics_v1.json:497` | `economy.rune_buy_g1_mana.summon` | 60 |
| income/costs / declared | `data/rune_mechanics_v1.json:501` | `economy.combine.fee_mana_per_target_grade_minus_1` | 10 |
| income/costs / declared | `data/rune_mechanics_v1.json:509` | `economy.graft_fee.base_mana` | 20 |
| income/costs / declared | `data/rune_mechanics_v1.json:510` | `economy.graft_fee.growth` | 1.3 |
| income/costs / declared | `data/rune_mechanics_v1.json:518` | `economy.sell.tower_refund_pct_of_paid` | 0.5 |
| income/costs / historical | `data/rune_mechanics_v1.json:521` | `economy.sell.superseded.mana_refund_pct` | 0.6 |
| income/costs / declared | `data/rune_mechanics_v1.json:528` | `economy.mana_regen_per_s` | 2.5 |
| income/costs / declared | `data/rune_mechanics_v1.json:529` | `economy.mana_per_kill` | 8 |
| income/costs / declared | `data/rune_mechanics_v1.json:531` | `economy.stones_per_kill.normal` | 1 |
| income/costs / declared | `data/rune_mechanics_v1.json:532` | `economy.stones_per_kill.fast` | 1 |
| income/costs / declared | `data/rune_mechanics_v1.json:533` | `economy.stones_per_kill.brute` | 3 |
| income/costs / declared | `data/rune_mechanics_v1.json:534` | `economy.stones_per_kill.boss` | 10 |
| income/costs / declared | `data/rune_mechanics_v1.json:537` | `economy.start.mana` | 80 |
| income/costs / declared | `data/rune_mechanics_v1.json:538` | `economy.start.mana_stone` | 18 |
| income/costs / declared | `data/rune_mechanics_v1.json:539` | `economy.start.castle_hp` | 20 |
| income/costs / declared | `data/rune_mechanics_v1.json:542` | `economy.mana_income.global_cap_exponent` | 0.7 |
| income/costs / declared | `data/rune_mechanics_v1.json:547` | `economy.shop.rune_price_growth` | 1.08 |
| income/costs / declared | `data/rune_mechanics_v1.json:548` | `economy.shop.rune_price_max_mult` | 2.0 |
| income/costs / declared | `data/rune_mechanics_v1.json:549` | `economy.shop.rune_price_decay_keep` | 0.5 |
| income/costs / declared | `data/rune_mechanics_v1.json:550` | `economy.shop.tower_cost_base` | 8 |
| income/costs / declared | `data/rune_mechanics_v1.json:551` | `economy.shop.tower_cost_growth` | 1.2 |
| income/costs / declared | `data/rune_mechanics_v1.json:552` | `economy.shop.tower_sell_refund` | 0.5 |
| income/costs / declared | `data/rune_mechanics_v1.json:555` | `economy.shop.tower_price_max_mult` | 5.0 |
| income/costs / declared | `data/rune_mechanics_v1.json:558` | `economy.wave_clear_mana.base` | 65 |
| income/costs / declared | `data/rune_mechanics_v1.json:559` | `economy.wave_clear_mana.per_wave` | 7 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:585` | `statuses.cold.reapply_immunity_s` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:639` | `runes.fire.order` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:646` | `runes.fire.grades.1.hit` | 3.0 |
| runes / declared | `data/rune_mechanics_v1.json:649` | `runes.fire.grades.2.hit` | 8.108 |
| runes / declared | `data/rune_mechanics_v1.json:650` | `runes.fire.grades.2.burn_dps` | 2.162 |
| runes / declared | `data/rune_mechanics_v1.json:651` | `runes.fire.grades.2.burn_dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:654` | `runes.fire.grades.3.hit` | 21.914 |
| runes / declared | `data/rune_mechanics_v1.json:655` | `runes.fire.grades.3.burn_dps` | 5.844 |
| runes / declared | `data/rune_mechanics_v1.json:656` | `runes.fire.grades.3.burn_dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:657` | `runes.fire.grades.3.trail_dps` | 8.766 |
| runes / declared | `data/rune_mechanics_v1.json:658` | `runes.fire.grades.3.trail_dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:659` | `runes.fire.grades.3.trail_r` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:662` | `runes.fire.grades.4.hit` | 59.227 |
| runes / declared | `data/rune_mechanics_v1.json:663` | `runes.fire.grades.4.burn_dps` | 15.794 |
| runes / declared | `data/rune_mechanics_v1.json:664` | `runes.fire.grades.4.burn_dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:665` | `runes.fire.grades.4.trail_dps` | 23.691 |
| runes / declared | `data/rune_mechanics_v1.json:666` | `runes.fire.grades.4.trail_dur` | 4.5 |
| runes / declared | `data/rune_mechanics_v1.json:667` | `runes.fire.grades.4.trail_r` | 0.7 |
| runes / declared | `data/rune_mechanics_v1.json:670` | `runes.fire.grades.5.hit` | 160.073 |
| runes / declared | `data/rune_mechanics_v1.json:671` | `runes.fire.grades.5.burn_dps` | 42.686 |
| runes / declared | `data/rune_mechanics_v1.json:672` | `runes.fire.grades.5.burn_dur` | 6.0 |
| runes / declared | `data/rune_mechanics_v1.json:673` | `runes.fire.grades.5.trail_dps` | 64.029 |
| runes / declared | `data/rune_mechanics_v1.json:674` | `runes.fire.grades.5.trail_dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:675` | `runes.fire.grades.5.trail_r` | 0.8 |
| runes / declared | `data/rune_mechanics_v1.json:697` | `runes.fire.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:716` | `runes.fire.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:737` | `runes.fire.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:774` | `runes.ice.order` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:781` | `runes.ice.grades.1.hit` | 2.0 |
| runes / declared | `data/rune_mechanics_v1.json:784` | `runes.ice.grades.2.hit` | 5.405 |
| runes / declared | `data/rune_mechanics_v1.json:785` | `runes.ice.grades.2.slow` | 0.35 |
| runes / declared | `data/rune_mechanics_v1.json:786` | `runes.ice.grades.2.slow_dur` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:789` | `runes.ice.grades.3.hit` | 14.609 |
| runes / declared | `data/rune_mechanics_v1.json:790` | `runes.ice.grades.3.slow` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:791` | `runes.ice.grades.3.slow_dur` | 3.0 |
| runes / declared | `data/rune_mechanics_v1.json:792` | `runes.ice.grades.3.cold_threshold` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:793` | `runes.ice.grades.3.freeze` | 1.2 |
| runes / declared | `data/rune_mechanics_v1.json:796` | `runes.ice.grades.4.hit` | 39.485 |
| runes / declared | `data/rune_mechanics_v1.json:797` | `runes.ice.grades.4.slow` | 0.45 |
| runes / declared | `data/rune_mechanics_v1.json:798` | `runes.ice.grades.4.slow_dur` | 3.5 |
| runes / declared | `data/rune_mechanics_v1.json:799` | `runes.ice.grades.4.cold_threshold` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:800` | `runes.ice.grades.4.freeze` | 1.6 |
| runes / declared | `data/rune_mechanics_v1.json:801` | `runes.ice.grades.4.shards` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:802` | `runes.ice.grades.4.shard_dmg` | 10.0 |
| runes / declared | `data/rune_mechanics_v1.json:805` | `runes.ice.grades.5.hit` | 106.715 |
| runes / declared | `data/rune_mechanics_v1.json:806` | `runes.ice.grades.5.slow` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:807` | `runes.ice.grades.5.slow_dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:808` | `runes.ice.grades.5.cold_threshold` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:809` | `runes.ice.grades.5.freeze` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:810` | `runes.ice.grades.5.shards` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:811` | `runes.ice.grades.5.shard_dmg` | 17.0 |
| runes / declared | `data/rune_mechanics_v1.json:812` | `runes.ice.grades.5.nova_r` | 0.7 |
| runes / declared | `data/rune_mechanics_v1.json:830` | `runes.ice.ops.cold.per_hit` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:841` | `runes.ice.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:860` | `runes.ice.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:880` | `runes.ice.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:894` | `runes.ice.abilities[2].graft_export.cold.per_hit` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:902` | `runes.ice.abilities[3].grade` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:916` | `runes.ice.abilities[3].graft_export.cold.per_hit` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:926` | `runes.ice.abilities[4].grade` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:939` | `runes.ice.abilities[4].graft_export.cold.per_hit` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:957` | `runes.electric.order` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:964` | `runes.electric.grades.1.hit` | 8.0 |
| runes / declared | `data/rune_mechanics_v1.json:967` | `runes.electric.grades.2.hit` | 21.622 |
| runes / declared | `data/rune_mechanics_v1.json:968` | `runes.electric.grades.2.chain` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:969` | `runes.electric.grades.2.chain_power` | 0.7 |
| runes / declared | `data/rune_mechanics_v1.json:972` | `runes.electric.grades.3.hit` | 58.437 |
| runes / declared | `data/rune_mechanics_v1.json:973` | `runes.electric.grades.3.chain` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:974` | `runes.electric.grades.3.chain_power` | 0.72 |
| runes / declared | `data/rune_mechanics_v1.json:977` | `runes.electric.grades.4.hit` | 157.938 |
| runes / declared | `data/rune_mechanics_v1.json:978` | `runes.electric.grades.4.chain` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:979` | `runes.electric.grades.4.chain_power` | 0.75 |
| runes / declared | `data/rune_mechanics_v1.json:980` | `runes.electric.grades.4.charge_max` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:981` | `runes.electric.grades.4.discharge` | 40.0 |
| runes / declared | `data/rune_mechanics_v1.json:982` | `runes.electric.grades.4.shock` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:985` | `runes.electric.grades.5.hit` | 426.861 |
| runes / declared | `data/rune_mechanics_v1.json:986` | `runes.electric.grades.5.chain` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:987` | `runes.electric.grades.5.chain_power` | 0.78 |
| runes / declared | `data/rune_mechanics_v1.json:988` | `runes.electric.grades.5.charge_max` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:989` | `runes.electric.grades.5.discharge` | 100.0 |
| runes / declared | `data/rune_mechanics_v1.json:990` | `runes.electric.grades.5.shock` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1015` | `runes.electric.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1034` | `runes.electric.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1053` | `runes.electric.abilities[2].grade` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1081` | `runes.electric.attack_s` | 1.3 |
| runes / declared | `data/rune_mechanics_v1.json:1085` | `runes.poison.order` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1092` | `runes.poison.grades.1.dps` | 0.7 |
| runes / declared | `data/rune_mechanics_v1.json:1093` | `runes.poison.grades.1.dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:1094` | `runes.poison.grades.1.max_stacks` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1097` | `runes.poison.grades.2.dps` | 1.892 |
| runes / declared | `data/rune_mechanics_v1.json:1098` | `runes.poison.grades.2.dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:1099` | `runes.poison.grades.2.max_stacks` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1102` | `runes.poison.grades.3.dps` | 5.113 |
| runes / declared | `data/rune_mechanics_v1.json:1103` | `runes.poison.grades.3.dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:1104` | `runes.poison.grades.3.max_stacks` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1105` | `runes.poison.grades.3.heal_supp` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1108` | `runes.poison.grades.4.dps` | 13.82 |
| runes / declared | `data/rune_mechanics_v1.json:1109` | `runes.poison.grades.4.dur` | 6.0 |
| runes / declared | `data/rune_mechanics_v1.json:1110` | `runes.poison.grades.4.max_stacks` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1111` | `runes.poison.grades.4.heal_supp` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1112` | `runes.poison.grades.4.contagion` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1115` | `runes.poison.grades.5.dps` | 37.35 |
| runes / declared | `data/rune_mechanics_v1.json:1116` | `runes.poison.grades.5.dur` | 7.0 |
| runes / declared | `data/rune_mechanics_v1.json:1117` | `runes.poison.grades.5.max_stacks` | 8 |
| runes / declared | `data/rune_mechanics_v1.json:1118` | `runes.poison.grades.5.heal_supp` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:1119` | `runes.poison.grades.5.contagion` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1129` | `runes.poison.ops.poison.stack_bonus` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1137` | `runes.poison.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1153` | `runes.poison.abilities[0].graft_export.poison.stack_bonus` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1154` | `runes.poison.abilities[0].graft_export.poison.max_stacks` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1160` | `runes.poison.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1177` | `runes.poison.abilities[1].graft_export.poison.stack_bonus` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1183` | `runes.poison.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1199` | `runes.poison.abilities[2].graft_export.poison.stack_bonus` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1200` | `runes.poison.abilities[2].graft_export.poison.max_stacks` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1206` | `runes.poison.abilities[3].grade` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1222` | `runes.poison.abilities[3].graft_export.poison.stack_bonus` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1223` | `runes.poison.abilities[3].graft_export.poison.max_stacks` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1237` | `runes.water.order` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1244` | `runes.water.grades.1.hit` | 7.0 |
| runes / declared | `data/rune_mechanics_v1.json:1247` | `runes.water.grades.2.hit` | 18.919 |
| runes / declared | `data/rune_mechanics_v1.json:1248` | `runes.water.grades.2.wet_dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1251` | `runes.water.grades.3.hit` | 51.132 |
| runes / declared | `data/rune_mechanics_v1.json:1252` | `runes.water.grades.3.wet_dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1253` | `runes.water.grades.3.push` | 0.35 |
| runes / declared | `data/rune_mechanics_v1.json:1256` | `runes.water.grades.4.hit` | 138.196 |
| runes / declared | `data/rune_mechanics_v1.json:1257` | `runes.water.grades.4.wet_dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1258` | `runes.water.grades.4.push` | 0.45 |
| runes / declared | `data/rune_mechanics_v1.json:1261` | `runes.water.grades.5.hit` | 373.503 |
| runes / declared | `data/rune_mechanics_v1.json:1262` | `runes.water.grades.5.wet_dur` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1263` | `runes.water.grades.5.push` | 0.55 |
| runes / declared | `data/rune_mechanics_v1.json:1264` | `runes.water.grades.5.wave_r` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:1285` | `runes.water.ops.wave.frac` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:1291` | `runes.water.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1310` | `runes.water.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1329` | `runes.water.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1347` | `runes.water.abilities[3].grade` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1360` | `runes.water.abilities[3].graft_export.wave.frac` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:1374` | `runes.stone.order` | 6 |
| runes / declared | `data/rune_mechanics_v1.json:1381` | `runes.stone.grades.1.hit` | 18.0 |
| runes / declared | `data/rune_mechanics_v1.json:1384` | `runes.stone.grades.2.hit` | 48.649 |
| runes / declared | `data/rune_mechanics_v1.json:1385` | `runes.stone.grades.2.shred` | 0.08 |
| runes / declared | `data/rune_mechanics_v1.json:1388` | `runes.stone.grades.3.hit` | 131.483 |
| runes / declared | `data/rune_mechanics_v1.json:1389` | `runes.stone.grades.3.shred` | 0.12 |
| runes / declared | `data/rune_mechanics_v1.json:1390` | `runes.stone.grades.3.frags` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1393` | `runes.stone.grades.4.hit` | 355.361 |
| runes / declared | `data/rune_mechanics_v1.json:1394` | `runes.stone.grades.4.shred` | 0.16 |
| runes / declared | `data/rune_mechanics_v1.json:1395` | `runes.stone.grades.4.frags` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1398` | `runes.stone.grades.5.hit` | 960.438 |
| runes / declared | `data/rune_mechanics_v1.json:1399` | `runes.stone.grades.5.shred` | 0.2 |
| runes / declared | `data/rune_mechanics_v1.json:1400` | `runes.stone.grades.5.frags` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1401` | `runes.stone.grades.5.stun` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:1414` | `runes.stone.ops.shred.dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1419` | `runes.stone.ops.frags.frac` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1425` | `runes.stone.ops.stun.icd` | 2.0 |
| runes / declared | `data/rune_mechanics_v1.json:1431` | `runes.stone.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1450` | `runes.stone.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1464` | `runes.stone.abilities[1].graft_export.shred.dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1470` | `runes.stone.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1483` | `runes.stone.abilities[2].graft_export.frags.frac` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1489` | `runes.stone.abilities[3].grade` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1504` | `runes.stone.abilities[3].graft_export.stun.icd` | 2.0 |
| runes / declared | `data/rune_mechanics_v1.json:1515` | `runes.stone.attack_s` | 2.2 |
| runes / declared | `data/rune_mechanics_v1.json:1519` | `runes.light.order` | 7 |
| runes / declared | `data/rune_mechanics_v1.json:1526` | `runes.light.grades.1.hit` | 16.0 |
| runes / declared | `data/rune_mechanics_v1.json:1529` | `runes.light.grades.2.hit` | 43.243 |
| runes / declared | `data/rune_mechanics_v1.json:1530` | `runes.light.grades.2.blind_dur` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:1533` | `runes.light.grades.3.hit` | 116.874 |
| runes / declared | `data/rune_mechanics_v1.json:1534` | `runes.light.grades.3.blind_dur` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:1535` | `runes.light.grades.3.pierce` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1538` | `runes.light.grades.4.hit` | 315.877 |
| runes / declared | `data/rune_mechanics_v1.json:1539` | `runes.light.grades.4.blind_dur` | 2.0 |
| runes / declared | `data/rune_mechanics_v1.json:1540` | `runes.light.grades.4.pierce` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1543` | `runes.light.grades.5.hit` | 853.722 |
| runes / declared | `data/rune_mechanics_v1.json:1544` | `runes.light.grades.5.blind_dur` | 2.0 |
| runes / declared | `data/rune_mechanics_v1.json:1545` | `runes.light.grades.5.pierce` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1546` | `runes.light.grades.5.lit` | 0.15 |
| runes / declared | `data/rune_mechanics_v1.json:1558` | `runes.light.ops.blind.pct` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1564` | `runes.light.ops.pierce.power` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:1570` | `runes.light.ops.lit.dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1576` | `runes.light.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1595` | `runes.light.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1608` | `runes.light.abilities[1].graft_export.blind.pct` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1615` | `runes.light.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1628` | `runes.light.abilities[2].graft_export.pierce.power` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:1634` | `runes.light.abilities[3].grade` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1648` | `runes.light.abilities[3].graft_export.lit.dur` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1659` | `runes.light.attack_s` | 1.2 |
| runes / declared | `data/rune_mechanics_v1.json:1663` | `runes.blood.order` | 8 |
| runes / declared | `data/rune_mechanics_v1.json:1670` | `runes.blood.grades.1.per_tile` | 1.2 |
| runes / declared | `data/rune_mechanics_v1.json:1671` | `runes.blood.grades.1.dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:1672` | `runes.blood.grades.1.max_int` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1675` | `runes.blood.grades.2.per_tile` | 3.243 |
| runes / declared | `data/rune_mechanics_v1.json:1676` | `runes.blood.grades.2.dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:1677` | `runes.blood.grades.2.max_int` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1680` | `runes.blood.grades.3.per_tile` | 8.766 |
| runes / declared | `data/rune_mechanics_v1.json:1681` | `runes.blood.grades.3.dur` | 5.0 |
| runes / declared | `data/rune_mechanics_v1.json:1682` | `runes.blood.grades.3.max_int` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1685` | `runes.blood.grades.4.per_tile` | 23.691 |
| runes / declared | `data/rune_mechanics_v1.json:1686` | `runes.blood.grades.4.dur` | 6.0 |
| runes / declared | `data/rune_mechanics_v1.json:1687` | `runes.blood.grades.4.max_int` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1688` | `runes.blood.grades.4.rupture` | 45.0 |
| runes / declared | `data/rune_mechanics_v1.json:1691` | `runes.blood.grades.5.per_tile` | 64.029 |
| runes / declared | `data/rune_mechanics_v1.json:1692` | `runes.blood.grades.5.dur` | 7.0 |
| runes / declared | `data/rune_mechanics_v1.json:1693` | `runes.blood.grades.5.max_int` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1694` | `runes.blood.grades.5.rupture` | 110.0 |
| runes / declared | `data/rune_mechanics_v1.json:1704` | `runes.blood.ops.bleed.int_step` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:1711` | `runes.blood.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1731` | `runes.blood.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1748` | `runes.blood.abilities[1].graft_export.bleed.int_step` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:1754` | `runes.blood.abilities[2].grade` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:1770` | `runes.blood.abilities[2].graft_export.bleed.int_step` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:1786` | `runes.meteor.order` | 9 |
| runes / declared | `data/rune_mechanics_v1.json:1793` | `runes.meteor.grades.1.hit` | 10.0 |
| runes / declared | `data/rune_mechanics_v1.json:1794` | `runes.meteor.grades.1.period` | 3.0 |
| runes / declared | `data/rune_mechanics_v1.json:1795` | `runes.meteor.grades.1.delay` | 0.8 |
| runes / declared | `data/rune_mechanics_v1.json:1798` | `runes.meteor.grades.2.hit` | 27.027 |
| runes / declared | `data/rune_mechanics_v1.json:1799` | `runes.meteor.grades.2.period` | 3.0 |
| runes / declared | `data/rune_mechanics_v1.json:1800` | `runes.meteor.grades.2.delay` | 0.8 |
| runes / declared | `data/rune_mechanics_v1.json:1801` | `runes.meteor.grades.2.area_r` | 0.45 |
| runes / declared | `data/rune_mechanics_v1.json:1804` | `runes.meteor.grades.3.hit` | 73.046 |
| runes / declared | `data/rune_mechanics_v1.json:1805` | `runes.meteor.grades.3.period` | 3.0 |
| runes / declared | `data/rune_mechanics_v1.json:1806` | `runes.meteor.grades.3.delay` | 0.8 |
| runes / declared | `data/rune_mechanics_v1.json:1807` | `runes.meteor.grades.3.area_r` | 0.55 |
| runes / declared | `data/rune_mechanics_v1.json:1808` | `runes.meteor.grades.3.frags` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1811` | `runes.meteor.grades.4.hit` | 197.423 |
| runes / declared | `data/rune_mechanics_v1.json:1812` | `runes.meteor.grades.4.period` | 2.8 |
| runes / declared | `data/rune_mechanics_v1.json:1813` | `runes.meteor.grades.4.delay` | 0.8 |
| runes / declared | `data/rune_mechanics_v1.json:1814` | `runes.meteor.grades.4.area_r` | 0.65 |
| runes / declared | `data/rune_mechanics_v1.json:1815` | `runes.meteor.grades.4.frags` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1818` | `runes.meteor.grades.5.hit` | 533.576 |
| runes / declared | `data/rune_mechanics_v1.json:1819` | `runes.meteor.grades.5.period` | 2.6 |
| runes / declared | `data/rune_mechanics_v1.json:1820` | `runes.meteor.grades.5.delay` | 0.8 |
| runes / declared | `data/rune_mechanics_v1.json:1821` | `runes.meteor.grades.5.area_r` | 0.75 |
| runes / declared | `data/rune_mechanics_v1.json:1822` | `runes.meteor.grades.5.frags` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1823` | `runes.meteor.grades.5.minis` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1840` | `runes.meteor.ops.area.frac` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:1845` | `runes.meteor.ops.frags.frac` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1850` | `runes.meteor.ops.shower.frac` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:1851` | `runes.meteor.ops.shower.spread` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:1857` | `runes.meteor.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1882` | `runes.meteor.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1895` | `runes.meteor.abilities[1].graft_export.area.frac` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:1901` | `runes.meteor.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:1914` | `runes.meteor.abilities[2].graft_export.frags.frac` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:1920` | `runes.meteor.abilities[3].grade` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:1933` | `runes.meteor.abilities[3].graft_export.shower.frac` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:1934` | `runes.meteor.abilities[3].graft_export.shower.spread` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:1948` | `runes.volcano.order` | 10 |
| runes / declared | `data/rune_mechanics_v1.json:1955` | `runes.volcano.grades.1.life` | 6 |
| runes / declared | `data/rune_mechanics_v1.json:1956` | `runes.volcano.grades.1.lava` | 9.0 |
| runes / declared | `data/rune_mechanics_v1.json:1957` | `runes.volcano.grades.1.period` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:1958` | `runes.volcano.grades.1.blobs` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1961` | `runes.volcano.grades.2.life` | 7 |
| runes / declared | `data/rune_mechanics_v1.json:1962` | `runes.volcano.grades.2.lava` | 24.324 |
| runes / declared | `data/rune_mechanics_v1.json:1963` | `runes.volcano.grades.2.period` | 2.2 |
| runes / declared | `data/rune_mechanics_v1.json:1964` | `runes.volcano.grades.2.blobs` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:1965` | `runes.volcano.grades.2.splash_r` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1968` | `runes.volcano.grades.3.life` | 8 |
| runes / declared | `data/rune_mechanics_v1.json:1969` | `runes.volcano.grades.3.lava` | 65.742 |
| runes / declared | `data/rune_mechanics_v1.json:1970` | `runes.volcano.grades.3.period` | 2.0 |
| runes / declared | `data/rune_mechanics_v1.json:1971` | `runes.volcano.grades.3.blobs` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1972` | `runes.volcano.grades.3.splash_r` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1975` | `runes.volcano.grades.4.life` | 10 |
| runes / declared | `data/rune_mechanics_v1.json:1976` | `runes.volcano.grades.4.lava` | 177.681 |
| runes / declared | `data/rune_mechanics_v1.json:1977` | `runes.volcano.grades.4.period` | 1.8 |
| runes / declared | `data/rune_mechanics_v1.json:1978` | `runes.volcano.grades.4.blobs` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1979` | `runes.volcano.grades.4.splash_r` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1980` | `runes.volcano.grades.4.pool_dps` | 29.613 |
| runes / declared | `data/rune_mechanics_v1.json:1981` | `runes.volcano.grades.4.pool_dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:1984` | `runes.volcano.grades.5.life` | 12 |
| runes / declared | `data/rune_mechanics_v1.json:1985` | `runes.volcano.grades.5.lava` | 480.219 |
| runes / declared | `data/rune_mechanics_v1.json:1986` | `runes.volcano.grades.5.period` | 1.6 |
| runes / declared | `data/rune_mechanics_v1.json:1987` | `runes.volcano.grades.5.blobs` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:1988` | `runes.volcano.grades.5.splash_r` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:1989` | `runes.volcano.grades.5.pool_dps` | 80.036 |
| runes / declared | `data/rune_mechanics_v1.json:1990` | `runes.volcano.grades.5.pool_dur` | 4.0 |
| runes / declared | `data/rune_mechanics_v1.json:1999` | `runes.volcano.ops.summon.reach` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2000` | `runes.volcano.ops.summon.flight` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2010` | `runes.volcano.ops.splash.frac` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2015` | `runes.volcano.ops.pool.r` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:2029` | `runes.volcano.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2045` | `runes.volcano.abilities[0].graft_export.summon.reach` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2046` | `runes.volcano.abilities[0].graft_export.summon.flight` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2058` | `runes.volcano.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:2071` | `runes.volcano.abilities[1].graft_export.splash.frac` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2077` | `runes.volcano.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2093` | `runes.volcano.abilities[2].graft_export.summon.reach` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2094` | `runes.volcano.abilities[2].graft_export.summon.flight` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2108` | `runes.volcano.abilities[3].grade` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:2121` | `runes.volcano.abilities[3].graft_export.pool.r` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:2145` | `runes.golem.order` | 11 |
| runes / declared | `data/rune_mechanics_v1.json:2152` | `runes.golem.grades.1.hp` | 60 |
| runes / declared | `data/rune_mechanics_v1.json:2153` | `runes.golem.grades.1.punch` | 8.0 |
| runes / declared | `data/rune_mechanics_v1.json:2154` | `runes.golem.grades.1.life` | 10 |
| runes / declared | `data/rune_mechanics_v1.json:2157` | `runes.golem.grades.2.hp` | 75 |
| runes / declared | `data/rune_mechanics_v1.json:2158` | `runes.golem.grades.2.punch` | 21.622 |
| runes / declared | `data/rune_mechanics_v1.json:2159` | `runes.golem.grades.2.life` | 11 |
| runes / declared | `data/rune_mechanics_v1.json:2160` | `runes.golem.grades.2.armor` | 0.1 |
| runes / declared | `data/rune_mechanics_v1.json:2163` | `runes.golem.grades.3.hp` | 90 |
| runes / declared | `data/rune_mechanics_v1.json:2164` | `runes.golem.grades.3.punch` | 58.437 |
| runes / declared | `data/rune_mechanics_v1.json:2165` | `runes.golem.grades.3.life` | 12 |
| runes / declared | `data/rune_mechanics_v1.json:2166` | `runes.golem.grades.3.armor` | 0.1 |
| runes / declared | `data/rune_mechanics_v1.json:2167` | `runes.golem.grades.3.slam_r` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2168` | `runes.golem.grades.3.slam_every` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2171` | `runes.golem.grades.4.hp` | 110 |
| runes / declared | `data/rune_mechanics_v1.json:2172` | `runes.golem.grades.4.punch` | 157.938 |
| runes / declared | `data/rune_mechanics_v1.json:2173` | `runes.golem.grades.4.life` | 14 |
| runes / declared | `data/rune_mechanics_v1.json:2174` | `runes.golem.grades.4.armor` | 0.1 |
| runes / declared | `data/rune_mechanics_v1.json:2175` | `runes.golem.grades.4.slam_r` | 0.6 |
| runes / declared | `data/rune_mechanics_v1.json:2176` | `runes.golem.grades.4.slam_every` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2179` | `runes.golem.grades.5.hp` | 135 |
| runes / declared | `data/rune_mechanics_v1.json:2180` | `runes.golem.grades.5.punch` | 426.861 |
| runes / declared | `data/rune_mechanics_v1.json:2181` | `runes.golem.grades.5.life` | 15 |
| runes / declared | `data/rune_mechanics_v1.json:2182` | `runes.golem.grades.5.armor` | 0.1 |
| runes / declared | `data/rune_mechanics_v1.json:2183` | `runes.golem.grades.5.slam_r` | 0.7 |
| runes / declared | `data/rune_mechanics_v1.json:2184` | `runes.golem.grades.5.slam_every` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2192` | `runes.golem.ops.summon.attack_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2193` | `runes.golem.ops.summon.speed` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2210` | `runes.golem.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2226` | `runes.golem.abilities[0].graft_export.summon.attack_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2227` | `runes.golem.abilities[0].graft_export.summon.speed` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2239` | `runes.golem.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:2257` | `runes.golem.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2271` | `runes.golem.abilities[2].graft_export.summon.attack_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2272` | `runes.golem.abilities[2].graft_export.summon.speed` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2297` | `runes.hive.order` | 12 |
| runes / declared | `data/rune_mechanics_v1.json:2304` | `runes.hive.grades.1.life` | 10 |
| runes / declared | `data/rune_mechanics_v1.json:2305` | `runes.hive.grades.1.bite` | 3.5 |
| runes / declared | `data/rune_mechanics_v1.json:2306` | `runes.hive.grades.1.beetles` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:2309` | `runes.hive.grades.2.life` | 11 |
| runes / declared | `data/rune_mechanics_v1.json:2310` | `runes.hive.grades.2.bite` | 9.459 |
| runes / declared | `data/rune_mechanics_v1.json:2311` | `runes.hive.grades.2.beetles` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2312` | `runes.hive.grades.2.brood` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2315` | `runes.hive.grades.3.life` | 12 |
| runes / declared | `data/rune_mechanics_v1.json:2316` | `runes.hive.grades.3.bite` | 25.566 |
| runes / declared | `data/rune_mechanics_v1.json:2317` | `runes.hive.grades.3.beetles` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2318` | `runes.hive.grades.3.brood` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2319` | `runes.hive.grades.3.focus` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2322` | `runes.hive.grades.4.life` | 14 |
| runes / declared | `data/rune_mechanics_v1.json:2323` | `runes.hive.grades.4.bite` | 69.098 |
| runes / declared | `data/rune_mechanics_v1.json:2324` | `runes.hive.grades.4.beetles` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:2325` | `runes.hive.grades.4.brood` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2326` | `runes.hive.grades.4.focus` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2329` | `runes.hive.grades.5.life` | 16 |
| runes / declared | `data/rune_mechanics_v1.json:2330` | `runes.hive.grades.5.bite` | 186.752 |
| runes / declared | `data/rune_mechanics_v1.json:2331` | `runes.hive.grades.5.beetles` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:2332` | `runes.hive.grades.5.brood` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2333` | `runes.hive.grades.5.focus` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2341` | `runes.hive.ops.summon.spawn_s` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2342` | `runes.hive.ops.summon.bite_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2343` | `runes.hive.ops.summon.speed` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:2356` | `runes.hive.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2372` | `runes.hive.abilities[0].graft_export.summon.spawn_s` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2373` | `runes.hive.abilities[0].graft_export.summon.bite_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2374` | `runes.hive.abilities[0].graft_export.summon.speed` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:2386` | `runes.hive.abilities[1].grade` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:2400` | `runes.hive.abilities[1].graft_export.summon.spawn_s` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2401` | `runes.hive.abilities[1].graft_export.summon.bite_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2402` | `runes.hive.abilities[1].graft_export.summon.speed` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:2417` | `runes.hive.abilities[2].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2431` | `runes.hive.abilities[2].graft_export.summon.spawn_s` | 1.5 |
| runes / declared | `data/rune_mechanics_v1.json:2432` | `runes.hive.abilities[2].graft_export.summon.bite_s` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2433` | `runes.hive.abilities[2].graft_export.summon.speed` | 2.5 |
| runes / declared | `data/rune_mechanics_v1.json:2456` | `runes.mana.order` | 13 |
| runes / declared | `data/rune_mechanics_v1.json:2460` | `runes.mana.attack_s` | 1.4 |
| runes / declared | `data/rune_mechanics_v1.json:2470` | `runes.mana.grades.1.hit` | 4.5 |
| runes / declared | `data/rune_mechanics_v1.json:2471` | `runes.mana.grades.1.siphon` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:2472` | `runes.mana.grades.1.income_cap` | 2 |
| runes / declared | `data/rune_mechanics_v1.json:2475` | `runes.mana.grades.2.hit` | 12.162 |
| runes / declared | `data/rune_mechanics_v1.json:2476` | `runes.mana.grades.2.siphon` | 0.3 |
| runes / declared | `data/rune_mechanics_v1.json:2477` | `runes.mana.grades.2.income_cap` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2480` | `runes.mana.grades.3.hit` | 32.871 |
| runes / declared | `data/rune_mechanics_v1.json:2481` | `runes.mana.grades.3.siphon` | 0.35 |
| runes / declared | `data/rune_mechanics_v1.json:2482` | `runes.mana.grades.3.mark_pct` | 0.15 |
| runes / declared | `data/rune_mechanics_v1.json:2483` | `runes.mana.grades.3.mark_r` | 1.0 |
| runes / declared | `data/rune_mechanics_v1.json:2484` | `runes.mana.grades.3.mark_dur` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:2485` | `runes.mana.grades.3.income_cap` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:2488` | `runes.mana.grades.4.hit` | 88.84 |
| runes / declared | `data/rune_mechanics_v1.json:2489` | `runes.mana.grades.4.siphon` | 0.4 |
| runes / declared | `data/rune_mechanics_v1.json:2490` | `runes.mana.grades.4.mark_pct` | 0.2 |
| runes / declared | `data/rune_mechanics_v1.json:2491` | `runes.mana.grades.4.mark_r` | 1.2 |
| runes / declared | `data/rune_mechanics_v1.json:2492` | `runes.mana.grades.4.mark_dur` | 4 |
| runes / declared | `data/rune_mechanics_v1.json:2493` | `runes.mana.grades.4.income_cap` | 5.5 |
| runes / declared | `data/rune_mechanics_v1.json:2496` | `runes.mana.grades.5.hit` | 240.109 |
| runes / declared | `data/rune_mechanics_v1.json:2497` | `runes.mana.grades.5.siphon` | 0.5 |
| runes / declared | `data/rune_mechanics_v1.json:2498` | `runes.mana.grades.5.mark_pct` | 0.25 |
| runes / declared | `data/rune_mechanics_v1.json:2499` | `runes.mana.grades.5.mark_r` | 1.4 |
| runes / declared | `data/rune_mechanics_v1.json:2500` | `runes.mana.grades.5.mark_dur` | 5 |
| runes / declared | `data/rune_mechanics_v1.json:2501` | `runes.mana.grades.5.crystal` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2502` | `runes.mana.grades.5.income_cap` | 7 |
| runes / declared | `data/rune_mechanics_v1.json:2527` | `runes.mana.abilities[0].grade` | 1 |
| runes / declared | `data/rune_mechanics_v1.json:2551` | `runes.mana.abilities[1].grade` | 3 |
| runes / declared | `data/rune_mechanics_v1.json:2572` | `runes.mana.abilities[2].grade` | 5 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2597` | `balance.g1_dps` | 4.5 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2598` | `balance.per_grade` | 1.5 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2600` | `balance.roles.damage` | 1.0 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2601` | `balance.roles.area` | 1.0 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2602` | `balance.roles.dot` | 1.0 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2603` | `balance.roles.summon` | 1.0 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2604` | `balance.roles.control` | 0.6 |
| other/source inventory / reference target | `data/rune_mechanics_v1.json:2605` | `balance.roles.economy` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2613` | `graft_everywhere.mini_summon.power` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2614` | `graft_everywhere.mini_summon.life` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2615` | `graft_everywhere.mini_summon.icd_after_s` | 2.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2616` | `graft_everywhere.mini_summon.meteor_icd_periods` | 2.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2619` | `graft_everywhere.mini_summon.set.SummonVolcano.blobs` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2622` | `graft_everywhere.mini_summon.set.SummonGolem.slam_r` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2623` | `graft_everywhere.mini_summon.set.SummonGolem.slam_every` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2626` | `graft_everywhere.mini_summon.set.SummonHive.beetles` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2627` | `graft_everywhere.mini_summon.set.SummonHive.brood` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2628` | `graft_everywhere.mini_summon.set.SummonHive.focus` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2646` | `graft_everywhere.off_carrier.power` | 0.5 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2647` | `graft_everywhere.off_carrier.icd_s` | 2.0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2650` | `graft_everywhere.off_carrier.family_icd_s.CreateGroundField` | 0.25 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2658` | `waves.packs[0][0]` | 1 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2659` | `waves.packs[0][1]` | 3 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2660` | `waves.packs[0][2]` | 0.22 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2661` | `waves.packs[0][3]` | 2.55 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2664` | `waves.packs[1][0]` | 4 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2665` | `waves.packs[1][1]` | 4 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2666` | `waves.packs[1][2]` | 0.2 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2667` | `waves.packs[1][3]` | 3.4 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2670` | `waves.packs[2][0]` | 7 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2671` | `waves.packs[2][1]` | 6 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2672` | `waves.packs[2][2]` | 0.18 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2673` | `waves.packs[2][3]` | 5.1 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2676` | `waves.packs[3][0]` | 11 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2677` | `waves.packs[3][1]` | 8 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2678` | `waves.packs[3][2]` | 0.15 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2679` | `waves.packs[3][3]` | 6.8 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2689` | `waves.hp_base` | 14.0 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2690` | `waves.hp_growth` | 1.22 |
| enemies/campaign / declared | `data/rune_mechanics_v1.json:2691` | `waves.initial_hp_mult` | 1.09 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2695` | `scale.attack_speed` | 2 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2696` | `scale.hit_damage` | 0.25 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2697` | `scale.enemy_count` | 2.25 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2698` | `scale.enemy_hp` | 0.446666666666667 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2702` | `event_phases.order.pre_tick_damage` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2703` | `event_phases.order.before_force_move` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2704` | `event_phases.order.pre_damage` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2705` | `event_phases.order.damage` | 10 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2706` | `event_phases.order.status` | 20 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2707` | `event_phases.order.field` | 30 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2708` | `event_phases.order.force_move` | 40 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2709` | `event_phases.order.after_effect` | 50 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2710` | `event_phases.order.setup` | -1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2733` | `event_phases.status_priority.wet` | 0 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2734` | `event_phases.status_priority.cold` | 1 |
| other/source inventory / declared | `data/rune_mechanics_v1.json:2750` | `event_delivery.spawn.radius` | 0.3 |
| costs/merchant / declared | `data/shop_v1.json:2` | `version` | 1 |
| costs/merchant / declared | `data/shop_v1.json:105` | `sizes.small.shown` | 2 |
| costs/merchant / declared | `data/shop_v1.json:106` | `sizes.small.kept` | 1 |
| costs/merchant / declared | `data/shop_v1.json:107` | `sizes.small.price_mult` | 1 |
| costs/merchant / declared | `data/shop_v1.json:110` | `sizes.large.shown` | 4 |
| costs/merchant / declared | `data/shop_v1.json:111` | `sizes.large.kept` | 1 |
| costs/merchant / declared | `data/shop_v1.json:112` | `sizes.large.price_mult` | 1.6 |
| costs/merchant / declared | `data/shop_v1.json:115` | `sizes.mega.shown` | 4 |
| costs/merchant / declared | `data/shop_v1.json:116` | `sizes.mega.kept` | 2 |
| costs/merchant / declared | `data/shop_v1.json:117` | `sizes.mega.price_mult` | 2.5 |
| costs/merchant / declared | `data/shop_v1.json:123` | `quality_weights.common.passive[0]` | 70 |
| costs/merchant / declared | `data/shop_v1.json:124` | `quality_weights.common.passive[1]` | 22 |
| costs/merchant / declared | `data/shop_v1.json:125` | `quality_weights.common.passive[2]` | 6 |
| costs/merchant / declared | `data/shop_v1.json:126` | `quality_weights.common.passive[3]` | 1.5 |
| costs/merchant / declared | `data/shop_v1.json:127` | `quality_weights.common.passive[4]` | 0.5 |
| costs/merchant / declared | `data/shop_v1.json:130` | `quality_weights.common.tower[0]` | 60 |
| costs/merchant / declared | `data/shop_v1.json:131` | `quality_weights.common.tower[1]` | 25 |
| costs/merchant / declared | `data/shop_v1.json:132` | `quality_weights.common.tower[2]` | 10 |
| costs/merchant / declared | `data/shop_v1.json:133` | `quality_weights.common.tower[3]` | 4 |
| costs/merchant / declared | `data/shop_v1.json:134` | `quality_weights.common.tower[4]` | 1 |
| costs/merchant / declared | `data/shop_v1.json:139` | `quality_weights.uncommon.passive[0]` | 35 |
| costs/merchant / declared | `data/shop_v1.json:140` | `quality_weights.uncommon.passive[1]` | 45 |
| costs/merchant / declared | `data/shop_v1.json:141` | `quality_weights.uncommon.passive[2]` | 16 |
| costs/merchant / declared | `data/shop_v1.json:142` | `quality_weights.uncommon.passive[3]` | 3 |
| costs/merchant / declared | `data/shop_v1.json:143` | `quality_weights.uncommon.passive[4]` | 1 |
| costs/merchant / declared | `data/shop_v1.json:146` | `quality_weights.uncommon.tower[0]` | 30 |
| costs/merchant / declared | `data/shop_v1.json:147` | `quality_weights.uncommon.tower[1]` | 45 |
| costs/merchant / declared | `data/shop_v1.json:148` | `quality_weights.uncommon.tower[2]` | 20 |
| costs/merchant / declared | `data/shop_v1.json:149` | `quality_weights.uncommon.tower[3]` | 4 |
| costs/merchant / declared | `data/shop_v1.json:150` | `quality_weights.uncommon.tower[4]` | 1 |
| costs/merchant / declared | `data/shop_v1.json:155` | `quality_weights.rare.passive[0]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:156` | `quality_weights.rare.passive[1]` | 20 |
| costs/merchant / declared | `data/shop_v1.json:157` | `quality_weights.rare.passive[2]` | 60 |
| costs/merchant / declared | `data/shop_v1.json:158` | `quality_weights.rare.passive[3]` | 17 |
| costs/merchant / declared | `data/shop_v1.json:159` | `quality_weights.rare.passive[4]` | 3 |
| costs/merchant / declared | `data/shop_v1.json:162` | `quality_weights.rare.tower[0]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:163` | `quality_weights.rare.tower[1]` | 20 |
| costs/merchant / declared | `data/shop_v1.json:164` | `quality_weights.rare.tower[2]` | 60 |
| costs/merchant / declared | `data/shop_v1.json:165` | `quality_weights.rare.tower[3]` | 17 |
| costs/merchant / declared | `data/shop_v1.json:166` | `quality_weights.rare.tower[4]` | 3 |
| costs/merchant / declared | `data/shop_v1.json:171` | `quality_weights.epic.passive[0]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:172` | `quality_weights.epic.passive[1]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:173` | `quality_weights.epic.passive[2]` | 25 |
| costs/merchant / declared | `data/shop_v1.json:174` | `quality_weights.epic.passive[3]` | 60 |
| costs/merchant / declared | `data/shop_v1.json:175` | `quality_weights.epic.passive[4]` | 15 |
| costs/merchant / declared | `data/shop_v1.json:178` | `quality_weights.epic.tower[0]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:179` | `quality_weights.epic.tower[1]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:180` | `quality_weights.epic.tower[2]` | 25 |
| costs/merchant / declared | `data/shop_v1.json:181` | `quality_weights.epic.tower[3]` | 60 |
| costs/merchant / declared | `data/shop_v1.json:182` | `quality_weights.epic.tower[4]` | 15 |
| costs/merchant / declared | `data/shop_v1.json:187` | `quality_weights.legendary.passive[0]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:188` | `quality_weights.legendary.passive[1]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:189` | `quality_weights.legendary.passive[2]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:190` | `quality_weights.legendary.passive[3]` | 30 |
| costs/merchant / declared | `data/shop_v1.json:191` | `quality_weights.legendary.passive[4]` | 70 |
| costs/merchant / declared | `data/shop_v1.json:194` | `quality_weights.legendary.tower[0]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:195` | `quality_weights.legendary.tower[1]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:196` | `quality_weights.legendary.tower[2]` | 0 |
| costs/merchant / declared | `data/shop_v1.json:197` | `quality_weights.legendary.tower[3]` | 30 |
| costs/merchant / declared | `data/shop_v1.json:198` | `quality_weights.legendary.tower[4]` | 70 |
| costs/merchant / declared | `data/shop_v1.json:207` | `prices.quality_mult.common` | 1 |
| costs/merchant / declared | `data/shop_v1.json:208` | `prices.quality_mult.uncommon` | 1.4 |
| costs/merchant / declared | `data/shop_v1.json:209` | `prices.quality_mult.rare` | 2 |
| costs/merchant / declared | `data/shop_v1.json:210` | `prices.quality_mult.epic` | 3 |
| costs/merchant / declared | `data/shop_v1.json:211` | `prices.quality_mult.legendary` | 4 |
| costs/merchant / declared | `data/shop_v1.json:214` | `prices.body_mult.epic` | 3 |
| costs/merchant / declared | `data/shop_v1.json:215` | `prices.body_mult.legendary` | 4 |
| costs/merchant / declared | `data/shop_v1.json:218` | `prices.base_tower_buys` | 0 |
| costs/merchant / declared | `data/shop_v1.json:219` | `prices.passive_mult` | 1.0 |
| costs/merchant / declared | `data/shop_v1.json:223` | `castle.slots` | 4 |
| costs/merchant / declared | `data/shop_v1.json:234` | `castle.quality_weights[0]` | 88 |
| costs/merchant / declared | `data/shop_v1.json:235` | `castle.quality_weights[1]` | 10 |
| costs/merchant / declared | `data/shop_v1.json:236` | `castle.quality_weights[2]` | 2 |
| costs/merchant / declared | `data/shop_v1.json:240` | `traveling.slots` | 4 |
| costs/merchant / declared | `data/shop_v1.json:250` | `traveling.lifetime_waves` | 3 |
| costs/merchant / declared | `data/shop_v1.json:257` | `armory.size` | 16 |
| towers / declared | `data/towers_v1.json:2` | `version` | 1 |
| towers / declared | `data/towers_v1.json:6` | `classes.sharpshooter.attack` | 1.25 |
| towers / declared | `data/towers_v1.json:7` | `classes.sharpshooter.range_add` | 1.5 |
| towers / declared | `data/towers_v1.json:11` | `classes.volley.targets` | 3 |
| towers / declared | `data/towers_v1.json:12` | `classes.volley.power` | 0.5 |
| towers / declared | `data/towers_v1.json:16` | `classes.siege.attack` | 0.55 |
| towers / declared | `data/towers_v1.json:17` | `classes.siege.power` | 1.8 |
| towers / declared | `data/towers_v1.json:18` | `classes.siege.radius` | 0.6 |
| towers / declared | `data/towers_v1.json:19` | `classes.siege.fraction` | 0.4 |
| towers / declared | `data/towers_v1.json:23` | `classes.nova.targets` | 8 |
| towers / declared | `data/towers_v1.json:24` | `classes.nova.range_mult` | 0.6 |
| towers / declared | `data/towers_v1.json:25` | `classes.nova.power` | 0.45 |
| towers / declared | `data/towers_v1.json:29` | `classes.focus.attack` | 2.5 |
| towers / declared | `data/towers_v1.json:30` | `classes.focus.ramp_from` | 0.4 |
| towers / declared | `data/towers_v1.json:31` | `classes.focus.ramp_to` | 1.4 |
| towers / declared | `data/towers_v1.json:32` | `classes.focus.ramp_s` | 3.0 |
| towers / declared | `data/towers_v1.json:36` | `classes.trapper.attack` | 0.7 |
| towers / declared | `data/towers_v1.json:37` | `classes.trapper.trap_cap` | 3 |
| towers / declared | `data/towers_v1.json:38` | `classes.trapper.trap_life` | 10.0 |
| towers / declared | `data/towers_v1.json:39` | `classes.trapper.trap_ahead` | 1.0 |
| towers / declared | `data/towers_v1.json:44` | `rarities.common.grade` | 1 |
| towers / declared | `data/towers_v1.json:45` | `rarities.common.slots` | 0 |
| towers / declared | `data/towers_v1.json:47` | `rarities.common.attack[0]` | 1 |
| towers / declared | `data/towers_v1.json:48` | `rarities.common.attack[1]` | 1 |
| towers / declared | `data/towers_v1.json:51` | `rarities.common.power[0]` | 1 |
| towers / declared | `data/towers_v1.json:52` | `rarities.common.power[1]` | 1 |
| towers / declared | `data/towers_v1.json:55` | `rarities.common.range_add[0]` | 0 |
| towers / declared | `data/towers_v1.json:56` | `rarities.common.range_add[1]` | 0 |
| towers / declared | `data/towers_v1.json:60` | `rarities.uncommon.grade` | 2 |
| towers / declared | `data/towers_v1.json:61` | `rarities.uncommon.slots` | 1 |
| towers / declared | `data/towers_v1.json:63` | `rarities.uncommon.attack[0]` | 1 |
| towers / declared | `data/towers_v1.json:64` | `rarities.uncommon.attack[1]` | 1.08 |
| towers / declared | `data/towers_v1.json:67` | `rarities.uncommon.power[0]` | 1 |
| towers / declared | `data/towers_v1.json:68` | `rarities.uncommon.power[1]` | 1.08 |
| towers / declared | `data/towers_v1.json:71` | `rarities.uncommon.range_add[0]` | 0 |
| towers / declared | `data/towers_v1.json:72` | `rarities.uncommon.range_add[1]` | 0.5 |
| towers / declared | `data/towers_v1.json:76` | `rarities.rare.grade` | 3 |
| towers / declared | `data/towers_v1.json:77` | `rarities.rare.slots` | 1 |
| towers / declared | `data/towers_v1.json:79` | `rarities.rare.attack[0]` | 1.05 |
| towers / declared | `data/towers_v1.json:80` | `rarities.rare.attack[1]` | 1.15 |
| towers / declared | `data/towers_v1.json:83` | `rarities.rare.power[0]` | 1.05 |
| towers / declared | `data/towers_v1.json:84` | `rarities.rare.power[1]` | 1.15 |
| towers / declared | `data/towers_v1.json:87` | `rarities.rare.range_add[0]` | 0 |
| towers / declared | `data/towers_v1.json:88` | `rarities.rare.range_add[1]` | 0.75 |
| towers / declared | `data/towers_v1.json:92` | `rarities.epic.grade` | 4 |
| towers / declared | `data/towers_v1.json:93` | `rarities.epic.slots` | 2 |
| towers / declared | `data/towers_v1.json:95` | `rarities.epic.attack[0]` | 1.1 |
| towers / declared | `data/towers_v1.json:96` | `rarities.epic.attack[1]` | 1.22 |
| towers / declared | `data/towers_v1.json:99` | `rarities.epic.power[0]` | 1.1 |
| towers / declared | `data/towers_v1.json:100` | `rarities.epic.power[1]` | 1.22 |
| towers / declared | `data/towers_v1.json:103` | `rarities.epic.range_add[0]` | 0.25 |
| towers / declared | `data/towers_v1.json:104` | `rarities.epic.range_add[1]` | 1 |
| towers / declared | `data/towers_v1.json:108` | `rarities.legendary.grade` | 5 |
| towers / declared | `data/towers_v1.json:109` | `rarities.legendary.slots` | 2 |
| towers / declared | `data/towers_v1.json:111` | `rarities.legendary.attack[0]` | 1.18 |
| towers / declared | `data/towers_v1.json:112` | `rarities.legendary.attack[1]` | 1.3 |
| towers / declared | `data/towers_v1.json:115` | `rarities.legendary.power[0]` | 1.18 |
| towers / declared | `data/towers_v1.json:116` | `rarities.legendary.power[1]` | 1.3 |
| towers / declared | `data/towers_v1.json:119` | `rarities.legendary.range_add[0]` | 0.5 |
| towers / declared | `data/towers_v1.json:120` | `rarities.legendary.range_add[1]` | 1.25 |
| towers / declared | `data/towers_v1.json:125` | `rarity_weights[0]` | 60 |
| towers / declared | `data/towers_v1.json:126` | `rarity_weights[1]` | 25 |
| towers / declared | `data/towers_v1.json:127` | `rarity_weights[2]` | 10 |
| towers / declared | `data/towers_v1.json:128` | `rarity_weights[3]` | 4 |
| towers / declared | `data/towers_v1.json:129` | `rarity_weights[4]` | 1 |
| towers / declared | `data/towers_v1.json:132` | `passive_tier_weights[0]` | 70 |
| towers / declared | `data/towers_v1.json:133` | `passive_tier_weights[1]` | 22 |
| towers / declared | `data/towers_v1.json:134` | `passive_tier_weights[2]` | 6 |
| towers / declared | `data/towers_v1.json:135` | `passive_tier_weights[3]` | 1.5 |
| towers / declared | `data/towers_v1.json:136` | `passive_tier_weights[4]` | 0.5 |
| towers / declared | `data/towers_v1.json:138` | `passive_pack_mana` | 40 |
| towers / declared | `data/towers_v1.json:140` | `passive_combine_mana[0]` | 4 |
| towers / declared | `data/towers_v1.json:141` | `passive_combine_mana[1]` | 8 |
| towers / declared | `data/towers_v1.json:142` | `passive_combine_mana[2]` | 12 |
| towers / declared | `data/towers_v1.json:143` | `passive_combine_mana[3]` | 16 |
| passives / declared | `data/towers_v1.json:149` | `passives.swift_decay.x[0]` | 0.15 |
| passives / declared | `data/towers_v1.json:150` | `passives.swift_decay.x[1]` | 0.25 |
| passives / declared | `data/towers_v1.json:151` | `passives.swift_decay.x[2]` | 0.35 |
| passives / declared | `data/towers_v1.json:152` | `passives.swift_decay.x[3]` | 0.45 |
| passives / declared | `data/towers_v1.json:153` | `passives.swift_decay.x[4]` | 0.6 |
| passives / declared | `data/towers_v1.json:159` | `passives.chain_master.targets[0]` | 1 |
| passives / declared | `data/towers_v1.json:160` | `passives.chain_master.targets[1]` | 1 |
| passives / declared | `data/towers_v1.json:161` | `passives.chain_master.targets[2]` | 1 |
| passives / declared | `data/towers_v1.json:162` | `passives.chain_master.targets[3]` | 2 |
| passives / declared | `data/towers_v1.json:163` | `passives.chain_master.targets[4]` | 2 |
| passives / declared | `data/towers_v1.json:166` | `passives.chain_master.power[0]` | 1 |
| passives / declared | `data/towers_v1.json:167` | `passives.chain_master.power[1]` | 1.05 |
| passives / declared | `data/towers_v1.json:168` | `passives.chain_master.power[2]` | 1.1 |
| passives / declared | `data/towers_v1.json:169` | `passives.chain_master.power[3]` | 1.1 |
| passives / declared | `data/towers_v1.json:170` | `passives.chain_master.power[4]` | 1.15 |
| passives / declared | `data/towers_v1.json:176` | `passives.lingering.mult[0]` | 1.1 |
| passives / declared | `data/towers_v1.json:177` | `passives.lingering.mult[1]` | 1.2 |
| passives / declared | `data/towers_v1.json:178` | `passives.lingering.mult[2]` | 1.3 |
| passives / declared | `data/towers_v1.json:179` | `passives.lingering.mult[3]` | 1.4 |
| passives / declared | `data/towers_v1.json:180` | `passives.lingering.mult[4]` | 1.5 |
| passives / declared | `data/towers_v1.json:186` | `passives.breaking_point.minus[0]` | 1 |
| passives / declared | `data/towers_v1.json:187` | `passives.breaking_point.minus[1]` | 1 |
| passives / declared | `data/towers_v1.json:188` | `passives.breaking_point.minus[2]` | 1 |
| passives / declared | `data/towers_v1.json:189` | `passives.breaking_point.minus[3]` | 1 |
| passives / declared | `data/towers_v1.json:190` | `passives.breaking_point.minus[4]` | 1 |
| passives / declared | `data/towers_v1.json:193` | `passives.breaking_point.bonus[0]` | 0 |
| passives / declared | `data/towers_v1.json:194` | `passives.breaking_point.bonus[1]` | 0.1 |
| passives / declared | `data/towers_v1.json:195` | `passives.breaking_point.bonus[2]` | 0.2 |
| passives / declared | `data/towers_v1.json:196` | `passives.breaking_point.bonus[3]` | 0.3 |
| passives / declared | `data/towers_v1.json:197` | `passives.breaking_point.bonus[4]` | 0.4 |
| passives / declared | `data/towers_v1.json:203` | `passives.expanse.radius[0]` | 0.1 |
| passives / declared | `data/towers_v1.json:204` | `passives.expanse.radius[1]` | 0.2 |
| passives / declared | `data/towers_v1.json:205` | `passives.expanse.radius[2]` | 0.3 |
| passives / declared | `data/towers_v1.json:206` | `passives.expanse.radius[3]` | 0.4 |
| passives / declared | `data/towers_v1.json:207` | `passives.expanse.radius[4]` | 0.5 |
| passives / declared | `data/towers_v1.json:210` | `passives.expanse.fragments[0]` | 0 |
| passives / declared | `data/towers_v1.json:211` | `passives.expanse.fragments[1]` | 0 |
| passives / declared | `data/towers_v1.json:212` | `passives.expanse.fragments[2]` | 1 |
| passives / declared | `data/towers_v1.json:213` | `passives.expanse.fragments[3]` | 1 |
| passives / declared | `data/towers_v1.json:214` | `passives.expanse.fragments[4]` | 2 |
| passives / declared | `data/towers_v1.json:220` | `passives.soul_tether.mult[0]` | 1.15 |
| passives / declared | `data/towers_v1.json:221` | `passives.soul_tether.mult[1]` | 1.3 |
| passives / declared | `data/towers_v1.json:222` | `passives.soul_tether.mult[2]` | 1.45 |
| passives / declared | `data/towers_v1.json:223` | `passives.soul_tether.mult[3]` | 1.6 |
| passives / declared | `data/towers_v1.json:224` | `passives.soul_tether.mult[4]` | 1.75 |
| passives / declared | `data/towers_v1.json:230` | `passives.echo.every[0]` | 6 |
| passives / declared | `data/towers_v1.json:231` | `passives.echo.every[1]` | 5 |
| passives / declared | `data/towers_v1.json:232` | `passives.echo.every[2]` | 5 |
| passives / declared | `data/towers_v1.json:233` | `passives.echo.every[3]` | 4 |
| passives / declared | `data/towers_v1.json:234` | `passives.echo.every[4]` | 3 |
| passives / declared | `data/towers_v1.json:239` | `passives.echo.cycle.3[0]` | 5 |
| passives / declared | `data/towers_v1.json:240` | `passives.echo.cycle.3[1]` | 4 |
| passives / declared | `data/towers_v1.json:247` | `passives.blood_oath.per_kill[0]` | 0.002 |
| passives / declared | `data/towers_v1.json:248` | `passives.blood_oath.per_kill[1]` | 0.003 |
| passives / declared | `data/towers_v1.json:249` | `passives.blood_oath.per_kill[2]` | 0.004 |
| passives / declared | `data/towers_v1.json:250` | `passives.blood_oath.per_kill[3]` | 0.005 |
| passives / declared | `data/towers_v1.json:251` | `passives.blood_oath.per_kill[4]` | 0.006 |
| passives / declared | `data/towers_v1.json:254` | `passives.blood_oath.cap[0]` | 0.2 |
| passives / declared | `data/towers_v1.json:255` | `passives.blood_oath.cap[1]` | 0.3 |
| passives / declared | `data/towers_v1.json:256` | `passives.blood_oath.cap[2]` | 0.4 |
| passives / declared | `data/towers_v1.json:257` | `passives.blood_oath.cap[3]` | 0.5 |
| passives / declared | `data/towers_v1.json:258` | `passives.blood_oath.cap[4]` | 0.6 |
| passives / declared | `data/towers_v1.json:264` | `passives.momentum.mult[0]` | 1.3 |
| passives / declared | `data/towers_v1.json:265` | `passives.momentum.mult[1]` | 1.45 |
| passives / declared | `data/towers_v1.json:266` | `passives.momentum.mult[2]` | 1.6 |
| passives / declared | `data/towers_v1.json:267` | `passives.momentum.mult[3]` | 1.8 |
| passives / declared | `data/towers_v1.json:268` | `passives.momentum.mult[4]` | 2 |
| passives / declared | `data/towers_v1.json:270` | `passives.momentum.ramp_s` | 4.0 |
| passives / declared | `data/towers_v1.json:275` | `passives.harvest.mana[0]` | 0.5 |
| passives / declared | `data/towers_v1.json:276` | `passives.harvest.mana[1]` | 1 |
| passives / declared | `data/towers_v1.json:277` | `passives.harvest.mana[2]` | 1.5 |
| passives / declared | `data/towers_v1.json:278` | `passives.harvest.mana[3]` | 2 |
| passives / declared | `data/towers_v1.json:279` | `passives.harvest.mana[4]` | 2.5 |
| other/source inventory / declared | `data/world_v1.json:4` | `size` | 64 |
| other/source inventory / declared | `data/world_v1.json:5` | `apron` | 24 |
| other/source inventory / declared | `data/world_v1.json:6` | `start_reveal_radius` | 7.5 |
| other/source inventory / declared | `data/world_v1.json:8` | `probe.speed_tiles_s` | 5.0 |
| other/source inventory / declared | `data/world_v1.json:9` | `probe.sight_radius` | 3.5 |
| other/source inventory / declared | `data/world_v1.json:10` | `probe.height` | 1.9 |
| other/source inventory / declared | `data/world_v1.json:11` | `probe.reveal_step_tiles` | 0.5 |
| other/source inventory / declared | `data/world_v1.json:12` | `probe.mana_per_tile` | 2.0 |
| enemies/campaign / declared | `data/world_v1.json:18` | `entry.stages[0][0]` | 1 |
| enemies/campaign / declared | `data/world_v1.json:19` | `entry.stages[0][1]` | 24 |
| enemies/campaign / declared | `data/world_v1.json:22` | `entry.stages[1][0]` | 4 |
| enemies/campaign / declared | `data/world_v1.json:23` | `entry.stages[1][1]` | 34 |
| enemies/campaign / declared | `data/world_v1.json:26` | `entry.stages[2][0]` | 7 |
| enemies/campaign / declared | `data/world_v1.json:27` | `entry.stages[2][1]` | 46 |
| enemies/campaign / declared | `data/world_v1.json:30` | `entry.stages[3][0]` | 10 |
| enemies/campaign / declared | `data/world_v1.json:31` | `entry.stages[3][1]` | 60 |
| enemies/campaign / declared | `data/world_v1.json:34` | `entry.stages[4][0]` | 14 |
| enemies/campaign / declared | `data/world_v1.json:35` | `entry.stages[4][1]` | 76 |
| enemies/campaign / declared | `data/world_v1.json:38` | `entry.stages[5][0]` | 18 |
| enemies/campaign / declared | `data/world_v1.json:39` | `entry.stages[5][1]` | 96 |
| enemies/campaign / declared | `data/world_v1.json:49` | `campaign.ramp.per_wave.hp` | 1.04 |
| enemies/campaign / declared | `data/world_v1.json:50` | `campaign.ramp.per_wave.count` | 1.01 |
| enemies/campaign / declared | `data/world_v1.json:53` | `campaign.ramp.per_camp.hp` | 1.08 |
| enemies/campaign / declared | `data/world_v1.json:54` | `campaign.ramp.per_camp.count` | 1.02 |
| enemies/campaign / declared | `data/world_v1.json:57` | `campaign.ramp.per_map.hp` | 1.6 |
| enemies/campaign / declared | `data/world_v1.json:58` | `campaign.ramp.per_map.count` | 1.08 |
| enemies/campaign / declared | `data/world_v1.json:61` | `campaign.ramp.boss.hp` | 1.2 |
| enemies/campaign / declared | `data/world_v1.json:62` | `campaign.ramp.boss.escort` | 1.1 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:6` | `top-level literal column 32` | 45.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:7` | `top-level literal column 31` | 7.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:8` | `top-level literal column 31` | 40.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:9` | `top-level literal column 32` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:10` | `top-level literal column 32` | 9.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:11` | `top-level literal column 31` | 7.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:12` | `top-level literal column 32` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:13` | `top-level literal column 34` | 12.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:14` | `top-level literal column 34` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:15` | `top-level literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:16` | `top-level literal column 31` | 60.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:18` | `top-level literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:19` | `top-level literal column 26` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:23` | `top-level literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:28` | `top-level literal column 27` | 7.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:29` | `top-level literal column 27` | 7.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:30` | `top-level literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:31` | `top-level literal column 24` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:32` | `top-level literal column 24` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:33` | `top-level literal column 30` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:43` | `top-level literal column 26` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:52` | `setup literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:52` | `setup literal column 49` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:61` | `setup literal column 14` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:62` | `setup literal column 13` | 200.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:63` | `setup literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:64` | `setup literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:66` | `setup literal column 30` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:71` | `setup literal column 32` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:84` | `handle_input literal column 51` | 1.001 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:84` | `handle_input literal column 79` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:85` | `handle_input literal column 13` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:108` | `handle_input literal column 67` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:110` | `handle_input literal column 16` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:110` | `handle_input literal column 41` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:129` | `_process literal column 69` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:130` | `_process literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:131` | `_process literal column 13` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:131` | `_process literal column 19` | 60.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:134` | `_process literal column 61` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:134` | `_process literal column 72` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:134` | `_process literal column 77` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:135` | `_process literal column 47` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:135` | `_process literal column 53` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:136` | `_process literal column 11` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:139` | `_process literal column 51` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:139` | `_process literal column 80` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:140` | `_process literal column 41` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:144` | `_process literal column 43` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:145` | `_process literal column 41` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:150` | `_process literal column 38` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:153` | `_process literal column 13` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:154` | `_process literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:155` | `_process literal column 64` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:161` | `_process literal column 38` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:161` | `_process literal column 65` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:162` | `_process literal column 48` | 1e-08 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:171` | `rotate_step literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:173` | `rotate_step literal column 38` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:175` | `rotate_step literal column 33` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:176` | `rotate_step literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:184` | `screen_right literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:189` | `screen_up literal column 26` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:194` | `corner_facing literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:196` | `corner_facing literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:198` | `corner_facing literal column 36` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:199` | `corner_facing literal column 19` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:206` | `_yaw_of literal column 29` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:206` | `_yaw_of literal column 40` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:210` | `zoom_at literal column 71` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:226` | `focus literal column 42` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:227` | `focus literal column 35` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:232` | `focus literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:247` | `screen_to_ground literal column 61` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:252` | `screen_to_ground literal column 22` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:255` | `screen_to_ground literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:264` | `_pan_axes literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:268` | `_pan_axes literal column 75` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:268` | `_pan_axes literal column 80` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:268` | `_pan_axes literal column 133` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:268` | `_pan_axes literal column 138` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:269` | `_pan_axes literal column 60` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:269` | `_pan_axes literal column 65` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:269` | `_pan_axes literal column 133` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:269` | `_pan_axes literal column 138` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:270` | `_pan_axes literal column 27` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:274` | `_limit_wanted_size literal column 38` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:274` | `_limit_wanted_size literal column 76` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:279` | `_aspect literal column 31` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:279` | `_aspect literal column 60` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:283` | `_pitch literal column 38` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:283` | `_pitch literal column 43` | 89.9 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:289` | `_fit_size literal column 29` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:290` | `_fit_size literal column 14` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:291` | `_fit_size literal column 25` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:291` | `_fit_size literal column 42` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:292` | `_fit_size literal column 25` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:292` | `_fit_size literal column 42` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:304` | `_clamp_point literal column 41` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:305` | `_clamp_point literal column 30` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:308` | `_clamp_point literal column 24` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:308` | `_clamp_point literal column 30` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:309` | `_clamp_point literal column 24` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:309` | `_clamp_point literal column 30` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:316` | `_clamp_point literal column 3` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:331` | `_apply_view literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:334` | `_apply_view literal column 45` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:334` | `_apply_view literal column 93` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:335` | `_apply_view literal column 17` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:336` | `_apply_view literal column 45` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:336` | `_apply_view literal column 93` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camera_rig.gd:337` | `_apply_view literal column 17` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:9` | `top-level literal column 15` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:13` | `top-level literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:13` | `top-level literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:13` | `top-level literal column 44` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:13` | `top-level literal column 49` | -0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:14` | `top-level literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:14` | `top-level literal column 15` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:14` | `top-level literal column 45` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:14` | `top-level literal column 50` | -0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:15` | `top-level literal column 12` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:15` | `top-level literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:15` | `top-level literal column 50` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:15` | `top-level literal column 55` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:16` | `top-level literal column 12` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:16` | `top-level literal column 16` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:16` | `top-level literal column 44` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:16` | `top-level literal column 49` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:23` | `build literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:24` | `build literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:29` | `build literal column 21` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:33` | `build literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:37` | `build literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:40` | `build literal column 41` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:41` | `build literal column 73` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:45` | `build literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:49` | `build literal column 32` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:50` | `build literal column 77` | 1.6 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:50` | `build literal column 93` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:71` | `_gate_spot literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:72` | `_gate_spot literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:72` | `_gate_spot literal column 16` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:72` | `_gate_spot literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:72` | `_gate_spot literal column 23` | -2 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:72` | `_gate_spot literal column 27` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:74` | `_gate_spot literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:74` | `_gate_spot literal column 34` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:76` | `_gate_spot literal column 41` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:77` | `_gate_spot literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:86` | `_forward literal column 40` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:86` | `_forward literal column 49` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:87` | `_forward literal column 39` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:89` | `_forward literal column 18` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:90` | `_forward literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:90` | `_forward literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:91` | `_forward literal column 68` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:91` | `_forward literal column 120` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/camp_dressing.gd:95` | `_w literal column 22` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:15` | `top-level literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:19` | `top-level literal column 21` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:20` | `top-level literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:21` | `top-level literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:22` | `top-level literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:29` | `top-level literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:36` | `count literal column 30` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:37` | `count literal column 36` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:43` | `_init literal column 108` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:53` | `ctx_new literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:53` | `ctx_new literal column 63` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:55` | `ctx_new literal column 69` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:59` | `child_ctx literal column 111` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:71` | `tick_rate literal column 9` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:71` | `tick_rate literal column 119` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:80` | `_echo_ops literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:80` | `_echo_ops literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:99` | `_echo_grant literal column 33` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:102` | `_echo_grant literal column 49` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:110` | `_echo_take literal column 47` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:126` | `nearest literal column 13` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:126` | `nearest literal column 16` | 1000000000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:126` | `nearest literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:126` | `nearest literal column 26` | 30 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:133` | `nearest literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:133` | `nearest literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 69` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 78` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 89` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:134` | `nearest literal column 97` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:147` | `gen_limit literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:147` | `gen_limit literal column 67` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:147` | `gen_limit literal column 73` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:158` | `run_event literal column 62` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:158` | `run_event literal column 68` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:173` | `run_event literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:181` | `run_event literal column 59` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:182` | `run_event literal column 45` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:188` | `run_event literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:201` | `apply_payload literal column 49` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:201` | `apply_payload literal column 104` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:203` | `apply_payload literal column 43` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:211` | `apply_payload literal column 26` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:242` | `apply_payload literal column 41` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:249` | `apply_payload literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:250` | `apply_payload literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:253` | `apply_payload literal column 63` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:257` | `_audit literal column 40` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:257` | `_audit literal column 45` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:258` | `_audit literal column 4` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:259` | `_audit literal column 4` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:273` | `strongest_siphon literal column 24` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:278` | `graft_trigger literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:278` | `graft_trigger literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:282` | `graft_trigger literal column 36` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:283` | `graft_trigger literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:289` | `graft_trigger literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:295` | `graft_trigger literal column 46` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:304` | `effect_event literal column 86` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:306` | `effect_event literal column 59` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:310` | `settle_reactions literal column 70` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:333` | `birth_pending literal column 61` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:345` | `first_contact literal column 59` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:345` | `first_contact literal column 68` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:359` | `mana_node_key literal column 49` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:359` | `mana_node_key literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:373` | `intent_actor literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:373` | `intent_actor literal column 53` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:373` | `intent_actor literal column 67` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:373` | `intent_actor literal column 105` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:378` | `deal literal column 30` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:383` | `deal literal column 12` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:383` | `deal literal column 23` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:385` | `deal literal column 13` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:392` | `deal literal column 38` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:396` | `deal literal column 66` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:412` | `deal literal column 55` | 1e-12 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:412` | `deal literal column 105` | 1e-12 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:420` | `deal literal column 45` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:423` | `deal literal column 12` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:426` | `deal literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:447` | `kill literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:449` | `kill literal column 98` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:449` | `kill literal column 104` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:451` | `kill literal column 64` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:451` | `kill literal column 87` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:456` | `kill literal column 41` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:456` | `kill literal column 58` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:463` | `kill literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:463` | `kill literal column 32` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:469` | `kill literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:469` | `kill literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:470` | `kill literal column 51` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:473` | `kill literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:474` | `kill literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:476` | `kill literal column 46` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:476` | `kill literal column 49` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:477` | `kill literal column 83` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:477` | `kill literal column 86` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:481` | `kill literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:481` | `kill literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:486` | `kill literal column 51` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:488` | `kill literal column 77` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:488` | `kill literal column 81` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:488` | `kill literal column 84` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:493` | `apply_status literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:512` | `apply_status literal column 36` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:521` | `apply_status literal column 44` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:521` | `apply_status literal column 49` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:521` | `apply_status literal column 55` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:528` | `apply_status literal column 111` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:531` | `apply_status literal column 52` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:534` | `apply_status literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:537` | `apply_status literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:542` | `apply_status literal column 60` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:544` | `apply_status literal column 42` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:546` | `apply_status literal column 50` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:550` | `apply_status literal column 61` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:553` | `apply_status literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:553` | `apply_status literal column 42` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:556` | `apply_status literal column 15` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:557` | `apply_status literal column 109` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:558` | `apply_status literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:558` | `apply_status literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:558` | `apply_status literal column 60` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:559` | `apply_status literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:561` | `apply_status literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:561` | `apply_status literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:565` | `apply_status literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:568` | `apply_status literal column 64` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:571` | `apply_status literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:571` | `apply_status literal column 42` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:573` | `apply_status literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:574` | `apply_status literal column 15` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:577` | `apply_status literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:578` | `apply_status literal column 51` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:580` | `apply_status literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:580` | `apply_status literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:584` | `apply_status literal column 61` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:586` | `apply_status literal column 38` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:592` | `apply_status literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:592` | `apply_status literal column 61` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:596` | `apply_status literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:598` | `apply_status literal column 127` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:604` | `apply_status literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:606` | `apply_status literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:609` | `apply_status literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:611` | `apply_status literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:611` | `apply_status literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:615` | `apply_status literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:616` | `apply_status literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:616` | `apply_status literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:617` | `apply_status literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:619` | `apply_status literal column 50` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:623` | `apply_status literal column 63` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:625` | `apply_status literal column 38` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:625` | `apply_status literal column 70` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:627` | `apply_status literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:631` | `apply_status literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:632` | `apply_status literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:632` | `apply_status literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:633` | `apply_status literal column 50` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:637` | `apply_status literal column 63` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:638` | `apply_status literal column 109` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:641` | `apply_status literal column 76` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:641` | `apply_status literal column 82` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:652` | `_burn_drop_trail literal column 56` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:652` | `_burn_drop_trail literal column 87` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:656` | `_burn_drop_trail literal column 26` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:671` | `_grant_trailing literal column 45` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:689` | `freeze literal column 33` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:693` | `freeze literal column 48` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:703` | `freeze literal column 68` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:705` | `freeze literal column 102` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:714` | `tick_statuses literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:719` | `tick_statuses literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:719` | `tick_statuses literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:720` | `tick_statuses literal column 67` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:724` | `tick_statuses literal column 71` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:724` | `tick_statuses literal column 79` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:731` | `tick_statuses literal column 20` | 1e-09 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:735` | `tick_statuses literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:736` | `tick_statuses literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:737` | `tick_statuses literal column 15` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:745` | `tick_statuses literal column 36` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:745` | `tick_statuses literal column 77` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:745` | `tick_statuses literal column 97` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:756` | `tick_statuses literal column 29` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:771` | `tick_statuses literal column 54` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:774` | `tick_statuses literal column 16` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:776` | `tick_statuses literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:778` | `tick_statuses literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:789` | `move literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:800` | `move literal column 81` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:800` | `move literal column 111` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:800` | `move literal column 129` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:808` | `move literal column 19` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:810` | `move literal column 49` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:811` | `move literal column 14` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:823` | `move literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:823` | `move literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:836` | `push literal column 59` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:839` | `push literal column 39` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:850` | `push literal column 60` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:891` | `make_field literal column 37` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:893` | `make_field literal column 79` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:907` | `add_field literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:912` | `add_field literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:932` | `update_fields literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:937` | `update_fields literal column 17` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:938` | `update_fields literal column 29` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:946` | `update_fields literal column 46` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:958` | `update_fields literal column 65` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:958` | `update_fields literal column 73` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:962` | `update_fields literal column 47` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:965` | `update_fields literal column 81` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:968` | `update_fields literal column 47` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:989` | `propagate literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:989` | `propagate literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:992` | `propagate literal column 127` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:999` | `propagate literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1007` | `propagate literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1007` | `propagate literal column 33` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1008` | `propagate literal column 76` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1012` | `propagate literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1013` | `propagate literal column 73` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1013` | `propagate literal column 76` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1013` | `propagate literal column 89` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1016` | `propagate literal column 38` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1018` | `propagate literal column 34` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1018` | `propagate literal column 39` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1018` | `propagate literal column 53` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1031` | `propagate literal column 35` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1035` | `propagate literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1037` | `propagate literal column 36` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1037` | `propagate literal column 41` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1037` | `propagate literal column 54` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1041` | `propagate literal column 16` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1041` | `propagate literal column 27` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1041` | `propagate literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1041` | `propagate literal column 39` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1042` | `propagate literal column 49` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1042` | `propagate literal column 57` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1042` | `propagate literal column 79` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1044` | `propagate literal column 41` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1044` | `propagate literal column 46` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1044` | `propagate literal column 58` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1045` | `propagate literal column 34` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1049` | `propagate literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1052` | `propagate literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1052` | `propagate literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1052` | `propagate literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1052` | `propagate literal column 44` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1061` | `_transfer literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1062` | `_transfer literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1064` | `_transfer literal column 86` | 1050 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1066` | `_transfer literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/combat.gd:1069` | `_transfer literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:9` | `top-level literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:18` | `_demo literal column 14` | 4000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:19` | `_demo literal column 16` | 60 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:22` | `_demo literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:22` | `_demo literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:23` | `_demo literal column 15` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:23` | `_demo literal column 18` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:24` | `_demo literal column 15` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:24` | `_demo literal column 18` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:28` | `_demo literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:28` | `_demo literal column 19` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:28` | `_demo literal column 22` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:37` | `_demo literal column 22` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:39` | `_demo literal column 20` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:42` | `_demo literal column 22` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:42` | `_demo literal column 47` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:42` | `_demo literal column 72` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:42` | `_demo literal column 98` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:42` | `_demo literal column 103` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:42` | `_demo literal column 128` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:46` | `_demo literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:47` | `_demo literal column 25` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:50` | `_demo literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:51` | `_demo literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:52` | `_demo literal column 26` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:53` | `_demo literal column 26` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:54` | `_demo literal column 26` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:56` | `_demo literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:60` | `_demo literal column 104` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:62` | `_demo literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:62` | `_demo literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:63` | `_demo literal column 20` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:63` | `_demo literal column 29` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:64` | `_demo literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:64` | `_demo literal column 29` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:65` | `_demo literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:71` | `_demo literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:84` | `_ui_shots literal column 39` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:85` | `_ui_shots literal column 44` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:85` | `_ui_shots literal column 96` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:86` | `_ui_shots literal column 40` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:86` | `_ui_shots literal column 84` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:88` | `_ui_shots literal column 63` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:91` | `_ui_shots literal column 92` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:91` | `_ui_shots literal column 105` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:91` | `_ui_shots literal column 114` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:92` | `_ui_shots literal column 11` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:94` | `_ui_shots literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:95` | `_ui_shots literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:99` | `_ui_shots literal column 37` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:102` | `_ui_shots literal column 42` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:103` | `_ui_shots literal column 43` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:104` | `_ui_shots literal column 37` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:106` | `_ui_shots literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:106` | `_ui_shots literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:109` | `_ui_shots literal column 37` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:110` | `_ui_shots literal column 63` | 20 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:111` | `_ui_shots literal column 37` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:114` | `_ui_shots literal column 40` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:115` | `_ui_shots literal column 46` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:115` | `_ui_shots literal column 95` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:115` | `_ui_shots literal column 141` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:116` | `_ui_shots literal column 31` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:116` | `_ui_shots literal column 81` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:117` | `_ui_shots literal column 38` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:117` | `_ui_shots literal column 83` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:117` | `_ui_shots literal column 140` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:118` | `_ui_shots literal column 43` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:118` | `_ui_shots literal column 98` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:118` | `_ui_shots literal column 146` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:119` | `_ui_shots literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:120` | `_ui_shots literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:121` | `_ui_shots literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:122` | `_ui_shots literal column 37` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:125` | `_ui_shots literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:125` | `_ui_shots literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:126` | `_ui_shots literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:126` | `_ui_shots literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:127` | `_ui_shots literal column 37` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:131` | `_ui_shots literal column 37` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:135` | `_ui_shots literal column 37` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:142` | `_savetest literal column 37` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:156` | `_econ_mode literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:157` | `_econ_mode literal column 16` | 999 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:158` | `_econ_mode literal column 42` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:158` | `_econ_mode literal column 85` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:158` | `_econ_mode literal column 133` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:160` | `_econ_mode literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:160` | `_econ_mode literal column 117` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:161` | `_econ_mode literal column 38` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:162` | `_econ_mode literal column 44` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:162` | `_econ_mode literal column 97` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:166` | `_econ_mode literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:166` | `_econ_mode literal column 51` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:169` | `_econ_mode literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:169` | `_econ_mode literal column 47` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:169` | `_econ_mode literal column 72` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:169` | `_econ_mode literal column 98` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:169` | `_econ_mode literal column 103` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:171` | `_econ_mode literal column 18` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:171` | `_econ_mode literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:171` | `_econ_mode literal column 38` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:171` | `_econ_mode literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:172` | `_econ_mode literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:173` | `_econ_mode literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:174` | `_econ_mode literal column 27` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:177` | `_econ_mode literal column 17` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:178` | `_econ_mode literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:179` | `_econ_mode literal column 21` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:195` | `_econ_mode literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:199` | `_auto_log literal column 76` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:210` | `_inv_find literal column 9` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:214` | `_shots literal column 37` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:218` | `_shots literal column 41` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:219` | `_shots literal column 47` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:219` | `_shots literal column 96` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:219` | `_shots literal column 142` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:220` | `_shots literal column 32` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:220` | `_shots literal column 82` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:221` | `_shots literal column 39` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:221` | `_shots literal column 84` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:221` | `_shots literal column 141` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:222` | `_shots literal column 44` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:222` | `_shots literal column 99` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:222` | `_shots literal column 147` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:223` | `_shots literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:224` | `_shots literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:226` | `_shots literal column 38` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:231` | `_shots literal column 38` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:235` | `_shots literal column 38` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:238` | `_shots literal column 38` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:244` | `_shots literal column 12` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:245` | `_shots literal column 39` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:247` | `_shots literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:247` | `_shots literal column 66` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:247` | `_shots literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:247` | `_shots literal column 74` | -0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:247` | `_shots literal column 81` | 12.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:253` | `_shots literal column 12` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:253` | `_shots literal column 17` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:253` | `_shots literal column 22` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:253` | `_shots literal column 27` | 5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:265` | `_snap literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:265` | `_snap literal column 64` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:265` | `_snap literal column 69` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:265` | `_snap literal column 72` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:265` | `_snap literal column 76` | 11.0 |
| code candidates (includes visual/guards) / candidate | `scripts/dev/session_modes.gd:274` | `_snap literal column 13` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:14` | `top-level literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:18` | `top-level literal column 29` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:18` | `top-level literal column 42` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:20` | `top-level literal column 26` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:34` | `rune_cost literal column 36` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:35` | `rune_cost literal column 56` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:35` | `rune_cost literal column 102` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:40` | `on_rune_bought literal column 44` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:40` | `on_rune_bought literal column 52` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:44` | `on_wave_cleared literal column 57` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:47` | `on_wave_cleared literal column 11` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:53` | `tower_cost literal column 31` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:55` | `tower_cost literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:56` | `tower_cost literal column 47` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:56` | `tower_cost literal column 95` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:56` | `tower_cost literal column 142` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:63` | `tower_refund literal column 80` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:69` | `_cap literal column 72` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:69` | `_cap literal column 75` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:70` | `_cap literal column 35` | 1000000000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:78` | `converter_load literal column 10` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:84` | `rune_income literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:85` | `rune_income literal column 10` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:87` | `rune_income literal column 65` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:89` | `rune_income literal column 33` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:100` | `rune_income literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:108` | `rune_income literal column 46` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:109` | `rune_income literal column 29` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:111` | `rune_income literal column 52` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:129` | `_rate literal column 34` | 10.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:131` | `_rate literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:131` | `_rate literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:133` | `_rate literal column 11` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:135` | `_rate literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/economy.gd:153` | `restore literal column 39` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:8` | `top-level literal column 52` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:8` | `top-level literal column 66` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:8` | `top-level literal column 80` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:8` | `top-level literal column 96` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:8` | `top-level literal column 108` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:9` | `top-level literal column 50` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:9` | `top-level literal column 65` | 1.65 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:9` | `top-level literal column 80` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:9` | `top-level literal column 95` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:9` | `top-level literal column 107` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:10` | `top-level literal column 51` | 2.6 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:10` | `top-level literal column 65` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:10` | `top-level literal column 79` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:10` | `top-level literal column 95` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:10` | `top-level literal column 107` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:11` | `top-level literal column 50` | 12.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:11` | `top-level literal column 65` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:11` | `top-level literal column 80` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:11` | `top-level literal column 95` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:11` | `top-level literal column 108` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:14` | `top-level literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:16` | `top-level literal column 11` | 100.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:17` | `top-level literal column 15` | 100.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:18` | `top-level literal column 19` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:19` | `top-level literal column 14` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:20` | `top-level literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:22` | `top-level literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:23` | `top-level literal column 23` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:24` | `top-level literal column 10` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:28` | `top-level literal column 21` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:30` | `top-level literal column 21` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:31` | `top-level literal column 19` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:37` | `top-level literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:39` | `top-level literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:40` | `top-level literal column 14` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:41` | `top-level literal column 17` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:67` | `setup literal column 20` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:71` | `_make_bar literal column 11` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:71` | `_make_bar literal column 39` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:72` | `_make_bar literal column 13` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:72` | `_make_bar literal column 41` | 0.54 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:76` | `_make_bar literal column 24` | 0.025 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:76` | `_make_bar literal column 31` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:79` | `_make_bar literal column 26` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:79` | `_make_bar literal column 31` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:79` | `_make_bar literal column 37` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:79` | `_make_bar literal column 43` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:84` | `_make_bar literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:86` | `_make_bar literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:86` | `_make_bar literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:90` | `_make_bar literal column 22` | 0.025 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:94` | `_make_bar literal column 25` | 0.92 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:94` | `_make_bar literal column 31` | 0.36 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:94` | `_make_bar literal column 37` | 0.33 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:98` | `_make_bar literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:100` | `_make_bar literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:100` | `_make_bar literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:109` | `world_pos literal column 38` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:109` | `world_pos literal column 43` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:113` | `cell literal column 45` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:113` | `cell literal column 79` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:123` | `tile_pos literal column 29` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:143` | `speed_factor literal column 10` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:144` | `speed_factor literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:147` | `speed_factor literal column 14` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:147` | `speed_factor literal column 19` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:152` | `refresh_visual literal column 50` | 0.02 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:152` | `refresh_visual literal column 128` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:152` | `refresh_visual literal column 134` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:152` | `refresh_visual literal column 139` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:153` | `refresh_visual literal column 14` | 9.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:154` | `refresh_visual literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:154` | `refresh_visual literal column 45` | 0.015 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:154` | `refresh_visual literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:156` | `refresh_visual literal column 18` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:158` | `refresh_visual literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:158` | `refresh_visual literal column 39` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:159` | `refresh_visual literal column 26` | 0.999 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:162` | `refresh_visual literal column 33` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:163` | `refresh_visual literal column 46` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:165` | `refresh_visual literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:165` | `refresh_visual literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:165` | `refresh_visual literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:166` | `refresh_visual literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:168` | `refresh_visual literal column 16` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:168` | `refresh_visual literal column 21` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:168` | `refresh_visual literal column 27` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:168` | `refresh_visual literal column 42` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:170` | `refresh_visual literal column 16` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:170` | `refresh_visual literal column 21` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:170` | `refresh_visual literal column 27` | 0.15 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:170` | `refresh_visual literal column 43` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:170` | `refresh_visual literal column 50` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:170` | `refresh_visual literal column 67` | 18.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:172` | `refresh_visual literal column 16` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:172` | `refresh_visual literal column 22` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:172` | `refresh_visual literal column 28` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:172` | `refresh_visual literal column 43` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:174` | `refresh_visual literal column 16` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:174` | `refresh_visual literal column 21` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:174` | `refresh_visual literal column 26` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:174` | `refresh_visual literal column 41` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:175` | `refresh_visual literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:177` | `refresh_visual literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:177` | `refresh_visual literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:177` | `refresh_visual literal column 22` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:177` | `refresh_visual literal column 35` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:177` | `refresh_visual literal column 49` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy.gd:180` | `refresh_visual literal column 34` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:4` | `top-level literal column 25` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:12` | `top-level literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:13` | `top-level literal column 15` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:18` | `_init literal column 92` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:18` | `_init literal column 107` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:22` | `_init literal column 88` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:24` | `_init literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:30` | `_init literal column 34` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:30` | `_init literal column 54` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:31` | `_init literal column 118` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:31` | `_init literal column 133` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:33` | `_init literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:38` | `_init literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:50` | `finish_wave literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:59` | `champion_killed literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:62` | `owner literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:62` | `owner literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:62` | `owner literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:68` | `reserve_start literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:71` | `prepare literal column 22` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:74` | `prepare literal column 36` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:78` | `prepare literal column 41` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:80` | `prepare literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:80` | `prepare literal column 72` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:81` | `prepare literal column 66` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:83` | `prepare literal column 86` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:85` | `prepare literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:102` | `at_cell literal column 9` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:105` | `spawn_s literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:105` | `spawn_s literal column 116` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:113` | `_sync_props literal column 49` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:113` | `_sync_props literal column 52` | 0.03 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:113` | `_sync_props literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 46` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 62` | 0.65 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 68` | 0.58 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 74` | 0.47 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 87` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 92` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 98` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 105` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 109` | 0.65 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 115` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 121` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 127` | -0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:127` | `_destroy literal column 133` | 70.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:130` | `_destroy literal column 40` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:130` | `_destroy literal column 43` | 0.03 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:130` | `_destroy literal column 49` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:130` | `_destroy literal column 53` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:136` | `sent literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:140` | `sent literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:141` | `sent literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:141` | `sent literal column 53` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:143` | `sent literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:145` | `sent literal column 12` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:149` | `inspect literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:152` | `inspect literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:152` | `inspect literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:152` | `inspect literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:152` | `inspect literal column 61` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:154` | `inspect literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:155` | `inspect literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:155` | `inspect literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:156` | `inspect literal column 46` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:158` | `inspect literal column 60` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:158` | `inspect literal column 97` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:162` | `serialize literal column 74` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_camps.gd:166` | `restore literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:4` | `top-level literal column 16` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:5` | `top-level literal column 17` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:6` | `top-level literal column 18` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:7` | `top-level literal column 22` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:8` | `top-level literal column 24` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:9` | `top-level literal column 27` | 0.062 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:9` | `top-level literal column 42` | 0.053 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:9` | `top-level literal column 58` | 0.088 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:9` | `top-level literal column 73` | 0.126 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:15` | `top-level literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:16` | `top-level literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:62` | `_near_route literal column 33` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:62` | `_near_route literal column 50` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:62` | `_near_route literal column 57` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:69` | `rank_offset literal column 23` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:69` | `rank_offset literal column 44` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:69` | `rank_offset literal column 50` | 0.03 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 37` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 46` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 65` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 73` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 77` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:72` | `admit_rank literal column 80` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:81` | `_init literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:82` | `_init literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:82` | `_init literal column 40` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:84` | `_init literal column 52` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:85` | `_init literal column 48` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:86` | `_init literal column 35` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:87` | `_init literal column 57` | 0.99 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:93` | `position_at literal column 41` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:93` | `position_at literal column 46` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:94` | `position_at literal column 47` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:94` | `position_at literal column 53` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:94` | `position_at literal column 59` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:94` | `position_at literal column 117` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:94` | `position_at literal column 126` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:94` | `position_at literal column 132` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:98` | `position_at literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:98` | `position_at literal column 40` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:103` | `position_at literal column 55` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:103` | `position_at literal column 77` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:103` | `position_at literal column 82` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:104` | `position_at literal column 48` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:105` | `position_at literal column 48` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:110` | `position_at literal column 33` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:110` | `position_at literal column 60` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:114` | `radius literal column 25` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:117` | `gap literal column 57` | 0.02 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:123` | `clear_at literal column 31` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:132` | `clear_at literal column 26` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:134` | `clear_at literal column 70` | 0.02 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:134` | `clear_at literal column 78` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:134` | `clear_at literal column 89` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:141` | `admission literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:141` | `admission literal column 45` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:141` | `admission literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:141` | `admission literal column 52` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:141` | `admission literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:148` | `admission literal column 120` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:152` | `admission literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:154` | `admission literal column 9` | 99 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:160` | `advance literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:167` | `advance literal column 72` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:176` | `advance literal column 27` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:176` | `advance literal column 44` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:177` | `advance literal column 35` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:178` | `advance literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:188` | `advance literal column 62` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:188` | `advance literal column 107` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:188` | `advance literal column 114` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:193` | `advance literal column 72` | 0.02 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:193` | `advance literal column 80` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:193` | `advance literal column 91` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:195` | `advance literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:195` | `advance literal column 46` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:198` | `advance literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:200` | `advance literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:201` | `advance literal column 16` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:202` | `advance literal column 13` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:203` | `advance literal column 31` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:235` | `layout_bars literal column 37` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:235` | `layout_bars literal column 53` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:236` | `layout_bars literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:237` | `layout_bars literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:238` | `layout_bars literal column 17` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:240` | `layout_bars literal column 84` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:241` | `layout_bars literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/enemy_lanes.gd:244` | `layout_bars literal column 33` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:36` | `_index literal column 28` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:36` | `_index literal column 36` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:42` | `_inside literal column 68` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:42` | `_inside literal column 76` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:46` | `_observe literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:46` | `_observe literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:52` | `_enter literal column 37` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:52` | `_enter literal column 76` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:77` | `_exit literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:77` | `_exit literal column 43` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:143` | `step literal column 68` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:143` | `step literal column 76` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:158` | `_flush literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:158` | `_flush literal column 91` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:172` | `_flush literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/field_membership.gd:172` | `_flush literal column 96` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:25` | `top-level literal column 18` | 0.96 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:32` | `top-level literal column 19` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:34` | `top-level literal column 71` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:44` | `top-level literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:48` | `top-level literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:59` | `top-level literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:62` | `top-level literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:63` | `top-level literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:64` | `top-level literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:68` | `top-level literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:69` | `top-level literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:73` | `top-level literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:74` | `top-level literal column 18` | 20 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:75` | `top-level literal column 19` | 20 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:76` | `top-level literal column 19` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:79` | `top-level literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:81` | `top-level literal column 18` | 20.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:84` | `top-level literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:87` | `top-level literal column 22` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:88` | `top-level literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:89` | `top-level literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:92` | `top-level literal column 19` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:97` | `top-level literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:98` | `top-level literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:100` | `top-level literal column 22` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:108` | `top-level literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:109` | `top-level literal column 14` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:122` | `top-level literal column 83` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:153` | `_ready literal column 46` | 100000 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:167` | `_ready literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:198` | `_ready literal column 90` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:211` | `_parse_args literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:214` | `_parse_args literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:214` | `_parse_args literal column 37` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:215` | `_parse_args literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:216` | `_parse_args literal column 9` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:219` | `_parse_args literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:235` | `_build_world literal column 78` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:235` | `_build_world literal column 82` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:248` | `_build_world literal column 26` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:248` | `_build_world literal column 31` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:248` | `_build_world literal column 36` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:248` | `_build_world literal column 41` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:257` | `_build_world literal column 22` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:263` | `_setup_env literal column 33` | -52 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:263` | `_setup_env literal column 38` | -38 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:263` | `_setup_env literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:265` | `_setup_env literal column 26` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:265` | `_setup_env literal column 31` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:265` | `_setup_env literal column 37` | 0.86 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:267` | `_setup_env literal column 20` | 0.03 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:268` | `_setup_env literal column 40` | 90.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:279` | `_setup_env literal column 22` | 6.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:281` | `_setup_env literal column 23` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:282` | `_setup_env literal column 19` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:283` | `_setup_env literal column 27` | 1.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:285` | `_setup_env literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:285` | `_setup_env literal column 24` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:286` | `_setup_env literal column 21` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:286` | `_setup_env literal column 24` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:287` | `_setup_env literal column 21` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:287` | `_setup_env literal column 24` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:289` | `_setup_env literal column 30` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:290` | `_setup_env literal column 28` | 1.04 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:299` | `_setup_env literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:308` | `_setup_env literal column 47` | 0.22 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:317` | `_frame_camera literal column 30` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:318` | `_frame_camera literal column 30` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:319` | `_frame_camera literal column 38` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:319` | `_frame_camera literal column 43` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:319` | `_frame_camera literal column 48` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:319` | `_frame_camera literal column 68` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:319` | `_frame_camera literal column 73` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:322` | `_frame_camera literal column 16` | 0.74 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:323` | `_frame_camera literal column 38` | 45.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:323` | `_frame_camera literal column 47` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:323` | `_frame_camera literal column 57` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:327` | `_frame_camera literal column 21` | 8.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:328` | `_frame_camera literal column 28` | 1.25 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:329` | `_frame_camera literal column 32` | -0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:334` | `_frame_camera literal column 10` | 24.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:335` | `_frame_camera literal column 48` | 0.84 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:335` | `_frame_camera literal column 60` | 40.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:337` | `_frame_camera literal column 49` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:339` | `_frame_camera literal column 34` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:339` | `_frame_camera literal column 50` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:354` | `in_map literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:354` | `in_map literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:361` | `range_cells literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:362` | `range_cells literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:363` | `range_cells literal column 39` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:376` | `tower_range literal column 52` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:376` | `tower_range literal column 68` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:376` | `tower_range literal column 75` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:383` | `summon_cell literal column 12` | 1000000000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:384` | `summon_cell literal column 18` | -2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:384` | `summon_cell literal column 22` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:385` | `summon_cell literal column 19` | -2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:385` | `summon_cell literal column 23` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:389` | `summon_cell literal column 62` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:397` | `cell_world literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:397` | `cell_world literal column 68` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:401` | `path_point literal column 48` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:401` | `path_point literal column 53` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:418` | `element_color literal column 43` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:431` | `time_mult literal column 9` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:442` | `_process literal column 11` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:447` | `_process literal column 38` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:459` | `_process literal column 11` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:464` | `_process literal column 12` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:464` | `_process literal column 49` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 50` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 65` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 68` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 73` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 85` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 90` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 96` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 103` | 18 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 107` | 2.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 112` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:481` | `_cleanup_dead literal column 117` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:483` | `_cleanup_dead literal column 43` | 1.3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:483` | `_cleanup_dead literal column 48` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:483` | `_cleanup_dead literal column 53` | 1.3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:483` | `_cleanup_dead literal column 59` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:495` | `_leak literal column 15` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:495` | `_leak literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 43` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 61` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 66` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 78` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 83` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 88` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 94` | 20 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 98` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 103` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:496` | `_leak literal column 108` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:497` | `_leak literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:498` | `_leak literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:510` | `_waves literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:514` | `_waves literal column 22` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:516` | `_waves literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:517` | `_waves literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:519` | `_waves literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:522` | `_waves literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:532` | `_waves literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:533` | `_waves literal column 33` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:535` | `_waves literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:541` | `_waves literal column 17` | 15.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:543` | `_waves literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:544` | `_waves literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:562` | `_waves literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:572` | `_next_map literal column 32` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:574` | `_next_map literal column 57` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:580` | `_next_map literal column 200` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:580` | `_next_map literal column 204` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:586` | `_next_map literal column 63` | 1000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:588` | `_next_map literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:595` | `_next_map literal column 68` | 1000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:596` | `_next_map literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:597` | `_next_map literal column 8` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:598` | `_next_map literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:599` | `_next_map literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:600` | `_next_map literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:602` | `_next_map literal column 14` | 20.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:605` | `_next_map literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:616` | `rebuild_map literal column 15` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:631` | `rebuild_map literal column 60` | 1000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:641` | `start_wave literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:643` | `start_wave literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:644` | `start_wave literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:647` | `start_wave literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:648` | `start_wave literal column 17` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:651` | `start_wave literal column 54` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:652` | `start_wave literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:659` | `wave_plan literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:663` | `wave_plan literal column 23` | 0.24 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:665` | `wave_schedule literal column 27` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:665` | `wave_schedule literal column 35` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:665` | `wave_schedule literal column 38` | 34 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:666` | `wave_schedule literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:666` | `wave_schedule literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:666` | `wave_schedule literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:669` | `wave_schedule literal column 11` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:669` | `wave_schedule literal column 21` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:669` | `wave_schedule literal column 26` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:671` | `wave_schedule literal column 11` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:671` | `wave_schedule literal column 21` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:671` | `wave_schedule literal column 26` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:673` | `wave_schedule literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:674` | `wave_schedule literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:676` | `wave_schedule literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:678` | `wave_schedule literal column 26` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:694` | `wave_hp literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:696` | `wave_hp literal column 41` | 14.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:696` | `wave_hp literal column 88` | 1.22 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:696` | `wave_hp literal column 100` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:696` | `wave_hp literal column 165` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:696` | `wave_hp literal column 179` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:696` | `wave_hp literal column 186` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:701` | `pace literal column 46` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:708` | `remaining literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:714` | `wave_plan_count literal column 28` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:714` | `wave_plan_count literal column 36` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:714` | `wave_plan_count literal column 39` | 34 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:714` | `wave_plan_count literal column 104` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:714` | `wave_plan_count literal column 136` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:718` | `try_spawn literal column 39` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:719` | `try_spawn literal column 36` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:719` | `try_spawn literal column 106` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:721` | `try_spawn literal column 16` | 99 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:727` | `_spawn literal column 36` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:727` | `_spawn literal column 53` | 99 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:732` | `_spawn literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:733` | `_spawn literal column 26` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:733` | `_spawn literal column 84` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:734` | `_spawn literal column 16` | 99 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:737` | `_spawn literal column 16` | 99 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:741` | `_spawn literal column 24` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:755` | `add_mana literal column 28` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:756` | `add_mana literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:756` | `add_mana literal column 34` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:756` | `add_mana literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:756` | `add_mana literal column 80` | 28 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:761` | `add_stones literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:761` | `add_stones literal column 33` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:761` | `add_stones literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:761` | `add_stones literal column 73` | 30 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:765` | `add_stones literal column 21` | 8.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:775` | `record_damage literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:775` | `record_damage literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:781` | `tower_dps literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:781` | `tower_dps literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:783` | `tower_dps literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:785` | `tower_dps literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:791` | `notify literal column 14` | 3.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:809` | `mouse_cell_at literal column 19` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:814` | `mouse_cell_at literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:827` | `preview_body_index literal column 10` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:834` | `_update_ghost literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 26` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 32` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 37` | 0.65 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 43` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 66` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 71` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 77` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:849` | `_update_ghost literal column 82` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:858` | `body_range literal column 66` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:858` | `body_range literal column 133` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:869` | `buy_base_tower_reason literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:887` | `buy_base_tower literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:888` | `buy_base_tower literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:901` | `try_build literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:906` | `try_build literal column 41` | 2.2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:906` | `try_build literal column 46` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 40` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 55` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 58` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 64` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 76` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 81` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 86` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 93` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 97` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 102` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:907` | `try_build literal column 107` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:923` | `place_tower literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:929` | `select_tower literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:936` | `select_camp literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:945` | `select_camp literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:954` | `_update_indicators literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 11` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 17` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 22` | 0.65 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 28` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 51` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 56` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 62` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:966` | `_update_indicators literal column 67` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 11` | 0.75 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 17` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 22` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 27` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 50` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 55` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 61` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:967` | `_update_indicators literal column 66` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 47` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 52` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 58` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 63` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 76` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 81` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 87` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:980` | `_update_indicators literal column 92` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 78` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 83` | 0.93 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 89` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 94` | 0.13 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 107` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 112` | 0.93 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 118` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:985` | `_update_indicators literal column 123` | 0.75 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 44` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 49` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 55` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 68` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 73` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 78` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:998` | `_update_indicators literal column 84` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 44` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 49` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 55` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 68` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 73` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 78` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1005` | `_update_indicators literal column 84` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 44` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 49` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 55` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 68` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 73` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 78` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1011` | `_update_indicators literal column 84` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1037` | `_drop_ghost literal column 36` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1040` | `_drop_ghost literal column 87` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1040` | `_drop_ghost literal column 92` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1041` | `_drop_ghost literal column 35` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1042` | `_drop_ghost literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1042` | `_drop_ghost literal column 77` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1042` | `_drop_ghost literal column 92` | 6.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1042` | `_drop_ghost literal column 99` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1042` | `_drop_ghost literal column 105` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1043` | `_drop_ghost literal column 30` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1052` | `tower_at_screen literal column 85` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1053` | `tower_at_screen literal column 11` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1058` | `tower_at_screen literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1058` | `tower_at_screen literal column 85` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1058` | `tower_at_screen literal column 91` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1060` | `tower_at_screen literal column 64` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1060` | `tower_at_screen literal column 72` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1060` | `tower_at_screen literal column 77` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1089` | `sell_tower literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1089` | `sell_tower literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1125` | `world_click literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1128` | `world_click literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1135` | `world_click literal column 57` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1135` | `world_click literal column 79` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1136` | `world_click literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1160` | `_unhandled_input literal column 21` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1171` | `_unhandled_input literal column 15` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1173` | `_unhandled_input literal column 15` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1175` | `_unhandled_input literal column 15` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1225` | `apply_setting literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1237` | `_apply_settings literal column 23` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1237` | `_apply_settings literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1238` | `_apply_settings literal column 25` | 24.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1238` | `_apply_settings literal column 70` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1242` | `_apply_settings literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1274` | `load_game literal column 114` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1275` | `load_game literal column 88` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1289` | `_clear_run literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1311` | `_clear_run literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1317` | `_clear_run literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1318` | `_clear_run literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1319` | `_clear_run literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1364` | `buy_rune literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1383` | `_socket_fx literal column 51` | 1.8 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1383` | `_socket_fx literal column 56` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 41` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 95` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 99` | 2.2 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 104` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1384` | `_socket_fx literal column 110` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1455` | `craft_fee literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1457` | `craft_fee literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1478` | `passive_pack_cost literal column 104` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1484` | `buy_passive_pack literal column 44` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1488` | `buy_passive_pack literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1490` | `buy_passive_pack literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1501` | `can_use_tower_body literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1510` | `can_use_tower_body literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1513` | `can_use_tower_body literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1516` | `can_use_tower_body literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1516` | `can_use_tower_body literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1533` | `use_tower_body literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1539` | `use_tower_body literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/game.gd:1548` | `remove_passive literal column 42` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/glb.gd:32` | `_vertex_colours literal column 44` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/glb.gd:32` | `_vertex_colours literal column 70` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/glb.gd:32` | `_vertex_colours literal column 102` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/glb.gd:38` | `_vertex_colours literal column 26` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/glb.gd:39` | `_vertex_colours literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:6` | `top-level literal column 15` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:7` | `top-level literal column 16` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:8` | `top-level literal column 15` | 0.09 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:12` | `top-level literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:13` | `top-level literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:25` | `_init literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:31` | `show_cells literal column 85` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:32` | `show_cells literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:44` | `show_cells literal column 18` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:46` | `show_cells literal column 38` | 0.045 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:49` | `show_cells literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:52` | `show_cells literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:52` | `show_cells literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:53` | `show_cells literal column 38` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:53` | `show_cells literal column 90` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:54` | `show_cells literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:54` | `show_cells literal column 34` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:55` | `show_cells literal column 38` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:55` | `show_cells literal column 97` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:56` | `show_cells literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:56` | `show_cells literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:57` | `show_cells literal column 45` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:57` | `show_cells literal column 97` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:58` | `show_cells literal column 31` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:58` | `show_cells literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:59` | `show_cells literal column 38` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:59` | `show_cells literal column 97` | 0.002 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:64` | `clear literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:69` | `_quad literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:69` | `_quad literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:69` | `_quad literal column 18` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:69` | `_quad literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:69` | `_quad literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:69` | `_quad literal column 27` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:75` | `_process literal column 17` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 38` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 57` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 63` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/grid_overlay.gd:77` | `_process literal column 81` | 5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:3` | `top-level literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:4` | `top-level literal column 12` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:5` | `top-level literal column 12` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:6` | `top-level literal column 12` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 63` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 66` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 79` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 82` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 96` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:7` | `top-level literal column 100` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:9` | `top-level literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:9` | `top-level literal column 50` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:9` | `top-level literal column 68` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:10` | `top-level literal column 12` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:10` | `top-level literal column 29` | 15 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:10` | `top-level literal column 45` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:11` | `top-level literal column 35` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:11` | `top-level literal column 55` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:11` | `top-level literal column 69` | 11 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:12` | `top-level literal column 17` | 15 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:12` | `top-level literal column 34` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:26` | `top-level literal column 33` | 18 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:26` | `top-level literal column 37` | 15 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:26` | `top-level literal column 72` | 19 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:26` | `top-level literal column 76` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:27` | `top-level literal column 32` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:27` | `top-level literal column 36` | 15 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:27` | `top-level literal column 71` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:27` | `top-level literal column 75` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:28` | `top-level literal column 31` | 11 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:28` | `top-level literal column 35` | 11 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:28` | `top-level literal column 77` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:28` | `top-level literal column 80` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:29` | `top-level literal column 37` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:29` | `top-level literal column 40` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:29` | `top-level literal column 80` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:29` | `top-level literal column 83` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:30` | `top-level literal column 37` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:30` | `top-level literal column 40` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:30` | `top-level literal column 80` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:30` | `top-level literal column 83` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:31` | `top-level literal column 30` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:31` | `top-level literal column 33` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:31` | `top-level literal column 64` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:31` | `top-level literal column 68` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:31` | `top-level literal column 95` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:31` | `top-level literal column 98` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:32` | `top-level literal column 32` | 26 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:32` | `top-level literal column 36` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:32` | `top-level literal column 71` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:32` | `top-level literal column 75` | 20 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:33` | `top-level literal column 32` | 36 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:33` | `top-level literal column 36` | 28 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:33` | `top-level literal column 74` | 44 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:33` | `top-level literal column 78` | 44 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:34` | `top-level literal column 35` | 42 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:34` | `top-level literal column 39` | 42 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:34` | `top-level literal column 74` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:34` | `top-level literal column 78` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:35` | `top-level literal column 30` | 13 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:35` | `top-level literal column 34` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:35` | `top-level literal column 69` | 44 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:35` | `top-level literal column 73` | 36 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:36` | `top-level literal column 33` | 31 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:36` | `top-level literal column 37` | 23 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:36` | `top-level literal column 74` | 13 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:36` | `top-level literal column 78` | 13 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:37` | `top-level literal column 33` | 21 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:37` | `top-level literal column 37` | 21 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:37` | `top-level literal column 72` | 28 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:37` | `top-level literal column 76` | 34 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:38` | `top-level literal column 32` | 34 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:38` | `top-level literal column 36` | 32 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:38` | `top-level literal column 71` | 28 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:38` | `top-level literal column 75` | 29 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:39` | `top-level literal column 30` | 42 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:39` | `top-level literal column 34` | 42 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:41` | `top-level literal column 23` | 512 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:42` | `top-level literal column 24` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:45` | `generate literal column 42` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:45` | `generate literal column 55` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:45` | `generate literal column 72` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:46` | `generate literal column 9` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:46` | `generate literal column 19` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:46` | `generate literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:74` | `generate literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:76` | `generate literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:77` | `generate literal column 15` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:89` | `generate literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:90` | `generate literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:92` | `generate literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:93` | `generate literal column 31` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:101` | `generate literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:101` | `generate literal column 75` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:102` | `generate literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:102` | `generate literal column 78` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:113` | `generate literal column 53` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:114` | `generate literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:121` | `generate literal column 36` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:121` | `generate literal column 51` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:122` | `generate literal column 38` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:122` | `generate literal column 51` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:122` | `generate literal column 55` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:122` | `generate literal column 63` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:122` | `generate literal column 76` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:122` | `generate literal column 80` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:125` | `generate literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:129` | `generate literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:129` | `generate literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:132` | `generate literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:133` | `generate literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:135` | `generate literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:135` | `generate literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:135` | `generate literal column 59` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:135` | `generate literal column 78` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:136` | `generate literal column 40` | 0.72 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:136` | `generate literal column 102` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:137` | `generate literal column 6` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:137` | `generate literal column 67` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:137` | `generate literal column 85` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:142` | `generate literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:143` | `generate literal column 28` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:147` | `generate literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:147` | `generate literal column 61` | 0.42 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:147` | `generate literal column 81` | 40 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:152` | `generate literal column 23` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:157` | `generate literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:157` | `generate literal column 58` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:158` | `generate literal column 21` | -2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:160` | `generate literal column 22` | -2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:164` | `generate literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:165` | `generate literal column 70` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:165` | `generate literal column 76` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:166` | `generate literal column 47` | 0.84 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:176` | `generate literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:176` | `generate literal column 86` | 40 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:181` | `generate literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:182` | `generate literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:182` | `generate literal column 73` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:183` | `generate literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:185` | `generate literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:188` | `generate literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:188` | `generate literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:188` | `generate literal column 77` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:189` | `generate literal column 44` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:190` | `generate literal column 23` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:190` | `generate literal column 43` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:190` | `generate literal column 75` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:190` | `generate literal column 83` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:192` | `generate literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:192` | `generate literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:192` | `generate literal column 69` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:194` | `generate literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:197` | `generate literal column 20` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:198` | `generate literal column 52` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:199` | `generate literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:199` | `generate literal column 53` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:203` | `generate literal column 38` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:203` | `generate literal column 43` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:203` | `generate literal column 58` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:204` | `generate literal column 64` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:204` | `generate literal column 83` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:216` | `_terrain literal column 16` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:216` | `_terrain literal column 36` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:217` | `_terrain literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:217` | `_terrain literal column 88` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:221` | `_terrain literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:221` | `_terrain literal column 73` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:223` | `_terrain literal column 22` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:223` | `_terrain literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:223` | `_terrain literal column 38` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:223` | `_terrain literal column 46` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:224` | `_terrain literal column 23` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:224` | `_terrain literal column 35` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:224` | `_terrain literal column 43` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:236` | `_terrain literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:236` | `_terrain literal column 34` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:241` | `_terrain literal column 22` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:242` | `_terrain literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:243` | `_terrain literal column 30` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:243` | `_terrain literal column 33` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:244` | `_terrain literal column 111` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:250` | `_terrain literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:253` | `_terrain literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:253` | `_terrain literal column 72` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:255` | `_terrain literal column 66` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:255` | `_terrain literal column 69` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:255` | `_terrain literal column 89` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:255` | `_terrain literal column 92` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:256` | `_terrain literal column 157` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:261` | `_terrain literal column 57` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:261` | `_terrain literal column 83` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:271` | `_terrain literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:273` | `_terrain literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:273` | `_terrain literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:273` | `_terrain literal column 37` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:273` | `_terrain literal column 51` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:278` | `_terrain literal column 24` | 32 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:281` | `_terrain literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:281` | `_terrain literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:282` | `_terrain literal column 33` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:282` | `_terrain literal column 36` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:292` | `_terrain literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:292` | `_terrain literal column 67` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:293` | `_terrain literal column 26` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:294` | `_terrain literal column 59` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:294` | `_terrain literal column 81` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:295` | `_terrain literal column 20` | 40 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:305` | `_plateau_ok literal column 67` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:305` | `_plateau_ok literal column 93` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:310` | `_plateau_ok literal column 64` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:321` | `_stairs_options literal column 133` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:323` | `_stairs_options literal column 21` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:334` | `_river literal column 24` | 48 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:336` | `_river literal column 17` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:337` | `_river literal column 15` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:337` | `_river literal column 37` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:337` | `_river literal column 46` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:338` | `_river literal column 37` | 2.7 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:338` | `_river literal column 42` | 3.8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:339` | `_river literal column 32` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:340` | `_river literal column 30` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:340` | `_river literal column 57` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:341` | `_river literal column 45` | -0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:341` | `_river literal column 51` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:341` | `_river literal column 57` | -2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:341` | `_river literal column 63` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:342` | `_river literal column 51` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:342` | `_river literal column 56` | 1.9 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:343` | `_river literal column 12` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:345` | `_river literal column 52` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:345` | `_river literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:346` | `_river literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:346` | `_river literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:347` | `_river literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:348` | `_river literal column 30` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:348` | `_river literal column 41` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:350` | `_river literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:350` | `_river literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:350` | `_river literal column 26` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:350` | `_river literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:350` | `_river literal column 77` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:352` | `_river literal column 17` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:352` | `_river literal column 48` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:355` | `_river literal column 42` | -3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:355` | `_river literal column 46` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:356` | `_river literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:360` | `_river literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:361` | `_river literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:362` | `_river literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:367` | `_river literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:367` | `_river literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:368` | `_river literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:370` | `_river literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:371` | `_river literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:373` | `_river literal column 14` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:373` | `_river literal column 27` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:373` | `_river literal column 44` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:380` | `_river literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:381` | `_river literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:381` | `_river literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:381` | `_river literal column 45` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:383` | `_river literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:388` | `_river literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:393` | `_river literal column 120` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:405` | `_river literal column 54` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:406` | `_river literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:407` | `_river literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:410` | `_river literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:411` | `_river literal column 16` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:411` | `_river literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:411` | `_river literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:420` | `_river_value literal column 15` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:420` | `_river_value literal column 21` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:421` | `_river_value literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:426` | `_tile_v2 literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:427` | `_tile_v2 literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:427` | `_tile_v2 literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:429` | `_tile_v2 literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:430` | `_tile_v2 literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:431` | `_tile_v2 literal column 38` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:431` | `_tile_v2 literal column 41` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:432` | `_tile_v2 literal column 18` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:441` | `_tile_v2 literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:441` | `_tile_v2 literal column 28` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:445` | `_tile_v2 literal column 19` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:453` | `_tile_v2 literal column 46` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:455` | `_tile_v2 literal column 29` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:455` | `_tile_v2 literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:457` | `_tile_v2 literal column 85` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:457` | `_tile_v2 literal column 103` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:463` | `footprint literal column 29` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:463` | `footprint literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:468` | `reservation literal column 43` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:468` | `reservation literal column 56` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:468` | `reservation literal column 59` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:468` | `reservation literal column 72` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:468` | `reservation literal column 76` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:469` | `reservation literal column 45` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:472` | `_place literal column 163` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:475` | `_place literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:475` | `_place literal column 32` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:477` | `_place literal column 26` | 50 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:477` | `_place literal column 30` | 50 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:477` | `_place literal column 44` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:478` | `_place literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:480` | `_place literal column 33` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:482` | `_place literal column 16` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:482` | `_place literal column 31` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:482` | `_place literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:482` | `_place literal column 55` | 38 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:484` | `_place literal column 16` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:484` | `_place literal column 31` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:484` | `_place literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:484` | `_place literal column 55` | 38 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:499` | `_place literal column 29` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:500` | `_place literal column 28` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:501` | `_place literal column 20` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:518` | `decorate_map literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:518` | `decorate_map literal column 37` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:518` | `decorate_map literal column 41` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:532` | `_decorate literal column 41` | 7717 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:533` | `_decorate literal column 20` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:533` | `_decorate literal column 23` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:534` | `_decorate literal column 20` | 46 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:534` | `_decorate literal column 24` | 46 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:535` | `_decorate literal column 31` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:535` | `_decorate literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:535` | `_decorate literal column 47` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:536` | `_decorate literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:536` | `_decorate literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:536` | `_decorate literal column 46` | 36 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:537` | `_decorate literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:537` | `_decorate literal column 34` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:537` | `_decorate literal column 47` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:538` | `_decorate literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:538` | `_decorate literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:538` | `_decorate literal column 46` | 36 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:541` | `_decorate literal column 56` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:541` | `_decorate literal column 78` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:541` | `_decorate literal column 84` | 991 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:541` | `_decorate literal column 91` | 1000 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:541` | `_decorate literal column 100` | 999.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:542` | `_decorate literal column 45` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:542` | `_decorate literal column 69` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:542` | `_decorate literal column 96` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:542` | `_decorate literal column 102` | 0.38 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:542` | `_decorate literal column 120` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:543` | `_decorate literal column 47` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:543` | `_decorate literal column 57` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:543` | `_decorate literal column 84` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:543` | `_decorate literal column 94` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:545` | `_decorate literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:546` | `_decorate literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:547` | `_decorate literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:547` | `_decorate literal column 88` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:547` | `_decorate literal column 104` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:548` | `_decorate literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:550` | `_decorate literal column 29` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:550` | `_decorate literal column 34` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:550` | `_decorate literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:550` | `_decorate literal column 70` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:550` | `_decorate literal column 76` | 0.65 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:552` | `_decorate literal column 51` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:552` | `_decorate literal column 57` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:553` | `_decorate literal column 51` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:553` | `_decorate literal column 57` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:555` | `_decorate literal column 18` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:556` | `_decorate literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:556` | `_decorate literal column 69` | -10.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:556` | `_decorate literal column 76` | 10.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:556` | `_decorate literal column 99` | -10.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:556` | `_decorate literal column 106` | 10.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:560` | `_decorate literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:560` | `_decorate literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:565` | `_decorate literal column 46` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:570` | `_decorate literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:573` | `_decorate literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:579` | `_forest literal column 51` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:579` | `_forest literal column 83` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:580` | `_forest literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:580` | `_forest literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:580` | `_forest literal column 81` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:580` | `_forest literal column 102` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:590` | `forest_depths literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:590` | `forest_depths literal column 23` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:591` | `forest_depths literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:591` | `forest_depths literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:595` | `forest_depths literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:597` | `forest_depths literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:600` | `forest_depths literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:601` | `forest_depths literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:601` | `forest_depths literal column 23` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:602` | `forest_depths literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:602` | `forest_depths literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:605` | `forest_depths literal column 41` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:620` | `_route_masks literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:621` | `_route_masks literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:622` | `_route_masks literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:623` | `_route_masks literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:624` | `_route_masks literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:630` | `_inside literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:630` | `_inside literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:634` | `_near literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:635` | `_near literal column 37` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:658` | `rotate_mask literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:659` | `rotate_mask literal column 17` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:661` | `rotate_mask literal column 34` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:666` | `_random_path literal column 27` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:667` | `_random_path literal column 96` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:668` | `_random_path literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:668` | `_random_path literal column 59` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:668` | `_random_path literal column 66` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:671` | `_random_path literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:672` | `_random_path literal column 37` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:672` | `_random_path literal column 116` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:675` | `_random_path literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:678` | `_random_path literal column 54` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:679` | `_random_path literal column 21` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:681` | `_random_path literal column 22` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:682` | `_random_path literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:682` | `_random_path literal column 27` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:686` | `_random_path literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:686` | `_random_path literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:687` | `_random_path literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:694` | `_fallback_path literal column 27` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:695` | `_fallback_path literal column 86` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:695` | `_fallback_path literal column 90` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:696` | `_fallback_path literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:696` | `_fallback_path literal column 31` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:697` | `_fallback_path literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:697` | `_fallback_path literal column 33` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:698` | `_fallback_path literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:701` | `_fallback_path literal column 48` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:701` | `_fallback_path literal column 88` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:703` | `_fallback_path literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:705` | `_fallback_path literal column 26` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:705` | `_fallback_path literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:705` | `_fallback_path literal column 50` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:706` | `_fallback_path literal column 47` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:707` | `_fallback_path literal column 20` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:708` | `_fallback_path literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:709` | `_fallback_path literal column 22` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:709` | `_fallback_path literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:709` | `_fallback_path literal column 46` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:710` | `_fallback_path literal column 39` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:712` | `_fallback_path literal column 44` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:712` | `_fallback_path literal column 77` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:713` | `_fallback_path literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:721` | `_append_run literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:725` | `_valid_path literal column 25` | 1.7 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:725` | `_valid_path literal column 58` | 2.6 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:727` | `_valid_path literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:727` | `_valid_path literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:727` | `_valid_path literal column 28` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:727` | `_valid_path literal column 41` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 17` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 38` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 48` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 56` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 66` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:729` | `_valid_path literal column 78` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:733` | `_valid_path literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:736` | `_valid_path literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:736` | `_valid_path literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:738` | `_valid_path literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:738` | `_valid_path literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:738` | `_valid_path literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:741` | `_valid_path literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:741` | `_valid_path literal column 68` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:746` | `_valid_path literal column 30` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:750` | `_step_bit literal column 17` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:753` | `_step_bit literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:760` | `_noise_grid literal column 28` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:760` | `_noise_grid literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:762` | `_noise_grid literal column 29` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:762` | `_noise_grid literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:769` | `_value_noise literal column 20` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:770` | `_value_noise literal column 20` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:771` | `_value_noise literal column 22` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:771` | `_value_noise literal column 27` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:772` | `_value_noise literal column 22` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:772` | `_value_noise literal column 27` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:773` | `_value_noise literal column 18` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:773` | `_value_noise literal column 24` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:774` | `_value_noise literal column 18` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:774` | `_value_noise literal column 24` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:775` | `_value_noise literal column 45` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:775` | `_value_noise literal column 69` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:775` | `_value_noise literal column 85` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/map_gen.gd:775` | `_value_noise literal column 92` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:18` | `archetype literal column 58` | 71 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:18` | `archetype literal column 74` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:18` | `archetype literal column 90` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:28` | `kinds literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:46` | `kinds literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:53` | `kinds literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:53` | `kinds literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:53` | `kinds literal column 36` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:54` | `kinds literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:60` | `roll literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:62` | `roll literal column 70` | 7919 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:62` | `roll literal column 76` | 73 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:71` | `roll_offer literal column 119` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:72` | `roll_offer literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:77` | `roll_offer literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:77` | `roll_offer literal column 71` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:77` | `roll_offer literal column 111` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:77` | `roll_offer literal column 129` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:81` | `roll_offer literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:81` | `roll_offer literal column 78` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:81` | `roll_offer literal column 179` | 7919 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:85` | `roll_offer literal column 61` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:85` | `roll_offer literal column 82` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:85` | `roll_offer literal column 103` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:89` | `roll_offer literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:89` | `roll_offer literal column 73` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:89` | `roll_offer literal column 95` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:92` | `roll_offer literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:92` | `roll_offer literal column 88` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:98` | `rune_quote literal column 23` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:98` | `rune_quote literal column 44` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:99` | `rune_quote literal column 55` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:102` | `rune_quote literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:105` | `rune_quote literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:106` | `rune_quote literal column 95` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:106` | `rune_quote literal column 124` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:112` | `budget_packs literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:114` | `budget_packs literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:127` | `budget_packs literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:130` | `budget_packs literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:133` | `budget_packs literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:151` | `migrate_singles literal column 61` | 83 |
| code candidates (includes visual/guards) / candidate | `scripts/merchant_pools.gd:152` | `migrate_singles literal column 84` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:12` | `top-level literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:14` | `top-level literal column 22` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:28` | `setup literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:28` | `setup literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:29` | `setup literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:43` | `_pick_quality literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:43` | `_pick_quality literal column 70` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:44` | `_pick_quality literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:49` | `_pick_quality literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:56` | `_stock literal column 51` | 43 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:60` | `_stock literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:60` | `_stock literal column 66` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:61` | `_stock literal column 64` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:61` | `_stock literal column 86` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:62` | `_stock literal column 135` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:64` | `_stock literal column 12` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:65` | `_stock literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:65` | `_stock literal column 105` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:67` | `_stock literal column 207` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:72` | `visit_stock literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:73` | `visit_stock literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:115` | `_join literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:116` | `_join literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:116` | `_join literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:122` | `restock_in literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:129` | `_restock_joined literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:130` | `_restock_joined literal column 83` | 7919 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:130` | `_restock_joined literal column 89` | 79 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:137` | `_restock_joined literal column 208` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:137` | `_restock_joined literal column 215` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:139` | `_restock_joined literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:139` | `_restock_joined literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:139` | `_restock_joined literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:139` | `_restock_joined literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:139` | `_restock_joined literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:140` | `_restock_joined literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:158` | `discover literal column 85` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:172` | `on_wave_cleared literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:177` | `on_wave_cleared literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:177` | `on_wave_cleared literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:183` | `completed_wave literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:183` | `completed_wave literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:186` | `remaining_waves literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:196` | `active literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:196` | `active literal column 63` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:210` | `reserved_slots literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:215` | `price_for literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:217` | `price_for literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:217` | `price_for literal column 105` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:232` | `offer_reason literal column 85` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:252` | `buy_offer literal column 20` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:252` | `buy_offer literal column 43` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:262` | `buy_offer literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:271` | `confirm_pack literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:301` | `_stall literal column 20` | 0.0075 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:302` | `_stall literal column 20` | 1.7 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:310` | `_update_stalls literal column 110` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:322` | `restore literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:330` | `restore literal column 76` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:349` | `restore literal column 72` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:350` | `restore literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:350` | `restore literal column 41` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:372` | `check_blob literal column 54` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:410` | `_integer literal column 107` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:413` | `_rune_ok literal column 46` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:413` | `_rune_ok literal column 138` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/merchants.gd:413` | `_rune_ok literal column 161` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:8` | `top-level literal column 16` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:30` | `gate literal column 40` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:31` | `gate literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:31` | `gate literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:33` | `gate literal column 11` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:35` | `gate literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:37` | `gate literal column 18` | 1e-09 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:37` | `gate literal column 44` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:38` | `gate literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:49` | `spawn literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:49` | `spawn literal column 46` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:53` | `spawn literal column 69` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:54` | `spawn literal column 112` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:54` | `spawn literal column 117` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:54` | `spawn literal column 130` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:58` | `spawn literal column 107` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:61` | `spawn literal column 40` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:62` | `spawn literal column 49` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:65` | `spawn literal column 94` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:65` | `spawn literal column 157` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:65` | `spawn literal column 169` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:68` | `spawn literal column 56` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:71` | `spawn literal column 60` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:73` | `spawn literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:73` | `spawn literal column 32` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:73` | `spawn literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:74` | `spawn literal column 55` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:75` | `spawn literal column 75` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:75` | `spawn literal column 102` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:83` | `step literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:87` | `step literal column 41` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:90` | `step literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:94` | `step literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:100` | `step literal column 43` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:100` | `step literal column 66` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:100` | `step literal column 74` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:105` | `step literal column 75` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:106` | `step literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:106` | `step literal column 46` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:106` | `step literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:113` | `step literal column 22` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:113` | `step literal column 27` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:116` | `step literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:116` | `step literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:116` | `step literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:119` | `step literal column 37` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:129` | `step literal column 28` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:129` | `step literal column 33` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:130` | `step literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:130` | `step literal column 62` | 14.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:130` | `step literal column 70` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:130` | `step literal column 76` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:138` | `_melee literal column 42` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:143` | `_melee literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:144` | `_melee literal column 25` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:145` | `_melee literal column 28` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:146` | `_melee literal column 53` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:146` | `_melee literal column 77` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:149` | `_melee literal column 19` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:153` | `_melee literal column 39` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:156` | `_melee literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:159` | `_melee literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:160` | `_melee literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:160` | `_melee literal column 77` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:160` | `_melee literal column 83` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:160` | `_melee literal column 115` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:160` | `_melee literal column 121` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:160` | `_melee literal column 156` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:162` | `_melee literal column 50` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:169` | `_melee literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:169` | `_melee literal column 75` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:169` | `_melee literal column 81` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:172` | `_melee literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:173` | `_melee literal column 88` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:174` | `_melee literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:176` | `_melee literal column 58` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:177` | `_melee literal column 77` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:211` | `_speed literal column 52` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/minis.gd:215` | `attack_ctx literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:18` | `generate literal column 46` | 31 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:22` | `generate literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:22` | `generate literal column 70` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:25` | `generate literal column 46` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:28` | `generate literal column 93` | 17 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:32` | `generate literal column 124` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:33` | `generate literal column 8` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:38` | `price literal column 10` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:39` | `price literal column 125` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:50` | `useful_options literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:50` | `useful_options literal column 24` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:51` | `useful_options literal column 65` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/packs.gd:51` | `useful_options literal column 72` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:63` | `_repr literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:64` | `_repr literal column 15` | 255 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:66` | `_repr literal column 17` | 65535 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:81` | `parse literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:99` | `_take literal column 13` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:105` | `_decimal_digit literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:109` | `_decimal_digit literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:109` | `_decimal_digit literal column 57` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:110` | `_decimal_digit literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:111` | `_decimal_digit literal column 24` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:121` | `_parse_node literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:122` | `_parse_node literal column 39` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:126` | `_parse_node literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:126` | `_parse_node literal column 18` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:209` | `sorted_kids literal column 18` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:216` | `sorted_kids literal column 20` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:220` | `node_size literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:227` | `node_depth literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:231` | `node_depth literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:236` | `grade_stats literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:236` | `grade_stats literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:242` | `_resolve literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:242` | `_resolve literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:302` | `_make_mini literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:332` | `compile_recipe literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:332` | `compile_recipe literal column 36` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:343` | `_area_balance literal column 69` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:360` | `_compile_node literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:369` | `_compile_node literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:370` | `_compile_node literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:377` | `_compile_node literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:379` | `_compile_node literal column 22` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:392` | `_compile_node literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:406` | `_compile_node literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:410` | `_compile_node literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:411` | `_compile_node literal column 98` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:435` | `_compile_node literal column 60` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:436` | `_compile_node literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:439` | `_compile_node literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:457` | `_compile_node literal column 35` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:466` | `_compile_node literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:506` | `_plan_event literal column 57` | 100 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:506` | `_plan_event literal column 124` | 50 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:506` | `_plan_event literal column 180` | 50 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:512` | `_plan_event literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:514` | `_plan_event literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:514` | `_plan_event literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:515` | `_plan_event literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:516` | `_plan_event literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:518` | `_plan_event literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:536` | `_diminish literal column 55` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:555` | `_width_value literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:557` | `_width_value literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:559` | `_width_value literal column 30` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:559` | `_width_value literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:561` | `_width_value literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:570` | `_widen literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:573` | `_widen literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:575` | `_widen literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:576` | `_widen literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:576` | `_widen literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:577` | `_widen literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:578` | `_widen literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:578` | `_widen literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:580` | `_widen literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:581` | `_widen literal column 32` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:591` | `_widen literal column 12` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:596` | `_widen literal column 32` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:635` | `check_graft literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:652` | `_round literal column 26` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:688` | `gde literal column 34` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:691` | `_f literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:692` | `_f literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:692` | `_f literal column 47` | 1e-06 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:696` | `_pct literal column 16` | 100 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:700` | `_seconds literal column 19` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:704` | `op_text literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:711` | `_summon_features literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:711` | `_summon_features literal column 56` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:714` | `_summon_features literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:716` | `_summon_features literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:722` | `_op_text literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:745` | `_op_text literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:751` | `_op_text literal column 150` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:752` | `_op_text literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:754` | `_op_text literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:761` | `_op_text literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:761` | `_op_text literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:763` | `_op_text literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:765` | `_op_text literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:778` | `_op_text literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:782` | `_op_text literal column 106` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:785` | `_op_text literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:785` | `_op_text literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:787` | `_op_text literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:796` | `_op_text literal column 47` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:810` | `_op_text literal column 308` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:835` | `describe literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:836` | `describe literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:836` | `describe literal column 84` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:848` | `describe literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:852` | `_tmpl literal column 96` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:858` | `_tmpl literal column 72` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:865` | `_tmpl literal column 102` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:873` | `_format_template literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:876` | `_format_template literal column 38` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:885` | `_kid_lines literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:892` | `_kid_lines literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:907` | `_kid_lines literal column 52` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:913` | `rune_value literal column 17` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:913` | `rune_value literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:914` | `rune_value literal column 7` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:914` | `rune_value literal column 66` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:919` | `graft_fee literal column 36` | 20 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:919` | `graft_fee literal column 71` | 1.3 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:919` | `graft_fee literal column 82` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:923` | `_build_cost literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:924` | `_build_cost literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:925` | `_build_cost literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:929` | `_build_cost literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:930` | `_build_cost literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:931` | `_build_cost literal column 18` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:932` | `_build_cost literal column 19` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:932` | `_build_cost literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:941` | `cost literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:941` | `cost literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:942` | `cost literal column 40` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:942` | `cost literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:943` | `cost literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:943` | `cost literal column 47` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:943` | `cost literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:943` | `cost literal column 70` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:944` | `cost literal column 19` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:944` | `cost literal column 45` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:973` | `_fields literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1032` | `presentation_index literal column 47` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1032` | `presentation_index literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1043` | `_presentation_ops literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1050` | `_own_story literal column 73` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1056` | `_own_story literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1074` | `story_trigger literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1083` | `story_trigger literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1147` | `rune_summary literal column 63` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1161` | `rune_summary literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1162` | `rune_summary literal column 33` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1162` | `rune_summary literal column 36` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1164` | `rune_summary literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1165` | `rune_summary literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_lib.gd:1218` | `picked_export_preview literal column 43` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:11` | `top-level literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:12` | `top-level literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:13` | `top-level literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:20` | `_last_crafted_index literal column 10` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:25` | `_last_crafted_index literal column 9` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:29` | `invalidate_armory literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:34` | `invalidate literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:36` | `invalidate literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:60` | `free_slots literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:63` | `free_slots literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:70` | `put literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:82` | `free_armory_slots literal column 85` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:83` | `free_armory_slots literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:87` | `put_armory literal column 84` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:98` | `swap_armory literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:98` | `swap_armory literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:113` | `combine_armory literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:113` | `combine_armory literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:117` | `combine_armory literal column 111` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:119` | `combine_armory literal column 68` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:124` | `combine_armory literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:162` | `socket literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:178` | `socket_output literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:183` | `socket_output literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:195` | `unsocket literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:206` | `combine literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:206` | `combine literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:217` | `combine literal column 22` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:225` | `combine literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:253` | `set_base literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:258` | `set_base literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:282` | `can_remove_pending literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:282` | `can_remove_pending literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:339` | `pick_returns literal column 33` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:345` | `pick_valid literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:352` | `default_pick literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:354` | `default_pick literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:362` | `add_pending literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:373` | `add_pending literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:374` | `add_pending literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:375` | `add_pending literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:378` | `add_pending literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:379` | `add_pending literal column 57` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:379` | `add_pending literal column 60` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:379` | `add_pending literal column 71` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:379` | `add_pending literal column 83` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:393` | `remove_pending literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:395` | `remove_pending literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:410` | `ungraft literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:412` | `ungraft literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:444` | `craft literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:458` | `take_output literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:459` | `take_output literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:469` | `output_to_slot literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:473` | `output_to_slot literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:489` | `equip_passive literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:489` | `equip_passive literal column 89` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:501` | `remove_passive literal column 42` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:502` | `remove_passive literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:504` | `remove_passive literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/rune_store.gd:507` | `remove_passive literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:17` | `top-level literal column 18` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:31` | `serialize literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:37` | `serialize literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:39` | `serialize literal column 52` | 20.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:44` | `serialize literal column 45` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:52` | `check literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:53` | `check literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:55` | `check literal column 10` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:58` | `check literal column 77` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:58` | `check literal column 82` | 104729 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:58` | `check literal column 90` | 2147483647 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:59` | `check literal column 24` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:65` | `check literal column 10` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:72` | `check literal column 79` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:72` | `check literal column 124` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:74` | `check literal column 92` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:78` | `check literal column 10` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:81` | `check literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:89` | `check literal column 10` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:93` | `check literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:97` | `check literal column 10` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:98` | `check literal column 107` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:106` | `check literal column 36` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:106` | `check literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:106` | `check literal column 63` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:106` | `check literal column 86` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:106` | `check literal column 101` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:110` | `check literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:119` | `check literal column 10` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:125` | `check literal column 11` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:128` | `check literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:131` | `check literal column 30` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:149` | `_tower_ok literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:163` | `_tower_ok literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:163` | `_tower_ok literal column 40` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:163` | `_tower_ok literal column 78` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:163` | `_tower_ok literal column 84` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:163` | `_tower_ok literal column 130` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:163` | `_tower_ok literal column 139` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:172` | `_tower_ok literal column 63` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:173` | `_tower_ok literal column 91` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:173` | `_tower_ok literal column 125` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:204` | `_node_ok literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:205` | `_node_ok literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:205` | `_node_ok literal column 18` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:231` | `ints literal column 47` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:284` | `restore literal column 62` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:288` | `restore literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:293` | `restore literal column 62` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:307` | `restore literal column 62` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:308` | `restore literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:318` | `restore literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:318` | `restore literal column 51` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:331` | `restore literal column 24` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:331` | `restore literal column 38` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:331` | `restore literal column 56` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:332` | `restore literal column 87` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:332` | `restore literal column 108` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:344` | `restore literal column 24` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:351` | `restore literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:351` | `restore literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:353` | `restore literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:356` | `restore literal column 23` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:357` | `restore literal column 77` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:360` | `restore literal column 66` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:361` | `restore literal column 23` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:363` | `restore literal column 44` | 20.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:365` | `restore literal column 23` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:369` | `restore literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:376` | `_nearest_buildable literal column 12` | 1000000000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/save_system.gd:388` | `_restore_armory_item literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:7` | `top-level literal column 17` | 2.05 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:8` | `top-level literal column 21` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:11` | `top-level literal column 18` | 0.42 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:12` | `top-level literal column 28` | 0.93 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:12` | `top-level literal column 34` | 0.92 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:12` | `top-level literal column 40` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:16` | `top-level literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:24` | `top-level literal column 14` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:30` | `top-level literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:36` | `top-level literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:37` | `top-level literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:38` | `top-level literal column 16` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:39` | `top-level literal column 18` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:41` | `top-level literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:54` | `setup literal column 20` | 1.3 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:81` | `pop_in literal column 24` | 1.25 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:81` | `pop_in literal column 30` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:81` | `pop_in literal column 36` | 1.25 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:83` | `pop_in literal column 44` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:83` | `pop_in literal column 49` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:83` | `pop_in literal column 55` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:83` | `pop_in literal column 61` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:84` | `pop_in literal column 49` | 0.22 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:94` | `range_tiles literal column 87` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:94` | `range_tiles literal column 124` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:94` | `range_tiles literal column 169` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:97` | `range_tiles literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:101` | `set_rune literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:103` | `set_rune literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:124` | `set_rune literal column 35` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:128` | `set_rune literal column 28` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:132` | `set_rune literal column 45` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:133` | `set_rune literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:137` | `set_rune literal column 19` | 40 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:138` | `set_rune literal column 20` | 0.008 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:139` | `set_rune literal column 22` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:141` | `set_rune literal column 32` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:141` | `set_rune literal column 38` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:141` | `set_rune literal column 44` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:141` | `set_rune literal column 50` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:143` | `set_rune literal column 26` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:143` | `set_rune literal column 32` | 0.42 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:143` | `set_rune literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:145` | `set_rune literal column 10` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:150` | `refresh_program literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:158` | `_program literal column 63` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:161` | `_program literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:179` | `attack_speed literal column 54` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:180` | `attack_speed literal column 59` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:181` | `attack_speed literal column 41` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:181` | `attack_speed literal column 75` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:181` | `attack_speed literal column 89` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:181` | `attack_speed literal column 122` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:181` | `attack_speed literal column 127` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:185` | `power_mult literal column 46` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:185` | `power_mult literal column 79` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:187` | `power_mult literal column 12` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:195` | `on_kill literal column 12` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:200` | `_lock literal column 40` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:203` | `_lock literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:204` | `_lock literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:209` | `_begin_attack literal column 13` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:216` | `_process literal column 36` | 1.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:216` | `_process literal column 43` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:217` | `_process literal column 32` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:221` | `_process literal column 19` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:222` | `_process literal column 35` | 0.62 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:222` | `_process literal column 41` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:222` | `_process literal column 56` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:222` | `_process literal column 63` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:222` | `_process literal column 78` | 0.62 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:229` | `in_range literal column 27` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:239` | `pick literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:246` | `root_ctx literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:266` | `step literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:281` | `step literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:299` | `_attack_target literal column 16` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:314` | `_deliver literal column 97` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:314` | `_deliver literal column 102` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:331` | `_lay_trap literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:331` | `_lay_trap literal column 53` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:331` | `_lay_trap literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:332` | `_lay_trap literal column 31` | 0.18 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:344` | `_update_traps literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:345` | `_update_traps literal column 38` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:352` | `_muzzle literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:352` | `_muzzle literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:359` | `_fire literal column 136` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:378` | `_meteor literal column 107` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:386` | `_meteor literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:387` | `_meteor literal column 39` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:396` | `_side_point literal column 45` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:403` | `_volcano literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:404` | `_volcano literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:407` | `_volcano literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:408` | `_volcano literal column 58` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:408` | `_volcano literal column 115` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:412` | `_volcano literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:415` | `_volcano literal column 11` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:417` | `_volcano literal column 50` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:420` | `_volcano literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:421` | `_volcano literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:432` | `_volcano literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:434` | `_volcano literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:434` | `_volcano literal column 47` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:434` | `_volcano literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:444` | `_golem literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:445` | `_golem literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:446` | `_golem literal column 82` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:446` | `_golem literal column 85` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:446` | `_golem literal column 88` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:447` | `_golem literal column 55` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:447` | `_golem literal column 65` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:448` | `_golem literal column 55` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:452` | `_golem literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:455` | `_golem literal column 11` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:459` | `_golem literal column 65` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:459` | `_golem literal column 74` | 4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:462` | `_golem literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:465` | `_golem literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:466` | `_golem literal column 18` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:467` | `_golem literal column 52` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:467` | `_golem literal column 74` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:470` | `_golem literal column 18` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:473` | `_golem literal column 19` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:473` | `_golem literal column 40` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:476` | `_golem literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:478` | `_golem literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:478` | `_golem literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:478` | `_golem literal column 64` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:478` | `_golem literal column 70` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:478` | `_golem literal column 108` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:479` | `_golem literal column 87` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:481` | `_golem literal column 52` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:493` | `_hive literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:494` | `_hive literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:497` | `_hive literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:498` | `_hive literal column 59` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:498` | `_hive literal column 73` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:499` | `_hive literal column 55` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:506` | `_hive literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:512` | `_hive literal column 11` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:515` | `_hive literal column 21` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:518` | `_hive literal column 50` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:520` | `_hive literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:520` | `_hive literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:523` | `_hive literal column 39` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:534` | `_hive literal column 115` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:534` | `_hive literal column 124` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:538` | `_hive literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:538` | `_hive literal column 47` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:538` | `_hive literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:538` | `_hive literal column 61` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:540` | `_hive literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:540` | `_hive literal column 53` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:540` | `_hive literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:542` | `_hive literal column 20` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:543` | `_hive literal column 49` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:543` | `_hive literal column 71` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:544` | `_hive literal column 21` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:544` | `_hive literal column 37` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:550` | `_hive literal column 53` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:550` | `_hive literal column 59` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:551` | `_hive literal column 22` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:553` | `_hive literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:553` | `_hive literal column 50` | 14.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:553` | `_hive literal column 65` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:553` | `_hive literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:555` | `_hive literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:560` | `_spawn_beetle literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:560` | `_spawn_beetle literal column 45` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:560` | `_spawn_beetle literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:561` | `_spawn_beetle literal column 30` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:561` | `_spawn_beetle literal column 62` | 6.0 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:561` | `_spawn_beetle literal column 115` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:562` | `_spawn_beetle literal column 81` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:571` | `cleanup literal column 12` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/tower.gd:572` | `cleanup literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:13` | `rng_for literal column 59` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:15` | `rng_for literal column 33` | 104729 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:15` | `rng_for literal column 51` | 1000003 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:20` | `weighted literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:26` | `weighted literal column 10` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:28` | `weighted literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:32` | `roll_rarity literal column 71` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:36` | `roll_stats literal column 39` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:40` | `roll_stats literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:40` | `roll_stats literal column 64` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:40` | `roll_stats literal column 70` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:45` | `roll_pack literal column 39` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:47` | `roll_pack literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:47` | `roll_pack literal column 57` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:48` | `roll_pack literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:58` | `passive_ok literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:59` | `passive_ok literal column 123` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:59` | `passive_ok literal column 142` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:75` | `effective literal column 49` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:79` | `value literal column 73` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:84` | `value literal column 34` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:95` | `echo_cycle literal column 67` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:100` | `echo_due literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:102` | `echo_due literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:106` | `echo_due literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:127` | `apply literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:147` | `_modify literal column 22` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:171` | `_modify literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:180` | `_modify literal column 17` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:198` | `_modify literal column 62` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:198` | `_modify literal column 70` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:206` | `_modify literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:214` | `_spread_count literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:214` | `_spread_count literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:216` | `_spread_count literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:216` | `_spread_count literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:230` | `has_effect literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:230` | `has_effect literal column 60` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:248` | `body_ok literal column 88` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:258` | `body_ok literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:258` | `body_ok literal column 39` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:258` | `body_ok literal column 77` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:258` | `body_ok literal column 83` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:258` | `body_ok literal column 129` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/towers.gd:258` | `body_ok literal column 138` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:9` | `top-level literal column 22` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:10` | `top-level literal column 21` | 0.26 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:11` | `top-level literal column 22` | 0.24 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:12` | `top-level literal column 23` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:15` | `hit_point literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:15` | `hit_point literal column 41` | 0.78 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:15` | `hit_point literal column 71` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:15` | `hit_point literal column 94` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:39` | `setup literal column 13` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:48` | `add_mat literal column 33` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:61` | `ribbon_mat literal column 40` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:70` | `ribbon_mat literal column 41` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:85` | `particles literal column 61` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:85` | `particles literal column 72` | 2.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:85` | `particles literal column 85` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:85` | `particles literal column 99` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:85` | `particles literal column 115` | -5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:85` | `particles literal column 131` | 180.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:92` | `particles literal column 25` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:92` | `particles literal column 30` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:92` | `particles literal column 35` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:100` | `particles literal column 20` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:104` | `particles literal column 33` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:106` | `particles literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:106` | `particles literal column 34` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:107` | `particles literal column 27` | -200 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:108` | `particles literal column 27` | 200 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:110` | `particles literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:110` | `particles literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:110` | `particles literal column 52` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:110` | `particles literal column 55` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:113` | `particles literal column 23` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:115` | `particles literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:115` | `particles literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:115` | `particles literal column 44` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:120` | `particles literal column 31` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:120` | `particles literal column 51` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:124` | `enemy_particles literal column 67` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:124` | `enemy_particles literal column 78` | 2.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:124` | `enemy_particles literal column 91` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:124` | `enemy_particles literal column 105` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:124` | `enemy_particles literal column 121` | -5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:124` | `enemy_particles literal column 137` | 180.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:125` | `enemy_particles literal column 20` | 0.012 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:126` | `enemy_particles literal column 46` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:128` | `enemy_particles literal column 41` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:128` | `enemy_particles literal column 47` | 0.026 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:129` | `enemy_particles literal column 27` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:129` | `enemy_particles literal column 56` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:129` | `enemy_particles literal column 63` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:133` | `arc_amplitude literal column 38` | 0.02 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:136` | `ring literal column 57` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:137` | `ring literal column 30` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:137` | `ring literal column 67` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:137` | `ring literal column 78` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:141` | `flash literal column 43` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:141` | `flash literal column 56` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:143` | `flash literal column 24` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:143` | `flash literal column 40` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:146` | `flash literal column 32` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:147` | `flash literal column 35` | 2.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:147` | `flash literal column 47` | 1.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:148` | `flash literal column 46` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:148` | `flash literal column 59` | 1.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:148` | `flash literal column 71` | 1.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:161` | `sprite literal column 87` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:171` | `sprite literal column 40` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:180` | `sprite literal column 31` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:180` | `sprite literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:184` | `sprite literal column 32` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:191` | `projectile literal column 19` | 0.24 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:191` | `projectile literal column 65` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:192` | `projectile literal column 19` | 0.46 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:192` | `projectile literal column 52` | 0.32 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:196` | `projectile literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:198` | `projectile literal column 9` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:200` | `projectile literal column 8` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:200` | `projectile literal column 25` | 0.18 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:200` | `projectile literal column 74` | 15.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:202` | `projectile literal column 43` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:202` | `projectile literal column 46` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:202` | `projectile literal column 51` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:202` | `projectile literal column 57` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:202` | `projectile literal column 63` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:206` | `beam literal column 55` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:206` | `beam literal column 68` | 0.18 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:207` | `beam literal column 27` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:207` | `beam literal column 33` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:208` | `beam literal column 46` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:208` | `beam literal column 49` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:208` | `beam literal column 54` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:208` | `beam literal column 60` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:213` | `link literal column 9` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:213` | `link literal column 38` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:216` | `link literal column 30` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:218` | `link literal column 73` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:218` | `link literal column 85` | 0.32 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:218` | `link literal column 98` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:221` | `link literal column 20` | 0.13 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:221` | `link literal column 66` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:223` | `link literal column 73` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:223` | `link literal column 85` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:223` | `link literal column 98` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:226` | `link literal column 56` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:226` | `link literal column 69` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:228` | `link literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:230` | `link literal column 56` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:230` | `link literal column 69` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:231` | `link literal column 11` | 0.22 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:231` | `link literal column 38` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:232` | `link literal column 41` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:232` | `link literal column 44` | 1.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:232` | `link literal column 49` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:232` | `link literal column 55` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:232` | `link literal column 60` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:234` | `link literal column 56` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:234` | `link literal column 69` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:234` | `link literal column 109` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:234` | `link literal column 115` | 0.92 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:234` | `link literal column 121` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:235` | `link literal column 11` | 0.11 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:235` | `link literal column 38` | 0.13 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:236` | `link literal column 36` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:236` | `link literal column 41` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:241` | `area literal column 24` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:241` | `area literal column 29` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:242` | `area literal column 35` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:244` | `area literal column 24` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:245` | `area literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:246` | `area literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:248` | `area literal column 40` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:248` | `area literal column 51` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:248` | `area literal column 76` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:248` | `area literal column 87` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:250` | `area literal column 28` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:250` | `area literal column 34` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 34` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 68` | 18 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 72` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 77` | 0.09 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 83` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 88` | -6.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:251` | `area literal column 94` | 70.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:254` | `cell_flash literal column 51` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:254` | `cell_flash literal column 66` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:257` | `cell_flash literal column 20` | 1.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:257` | `cell_flash literal column 25` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:257` | `cell_flash literal column 31` | 1.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:259` | `cell_flash literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:262` | `cell_flash literal column 30` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:262` | `cell_flash literal column 57` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:262` | `cell_flash literal column 70` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:267` | `burst literal column 46` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 34` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 56` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 89` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 102` | 2.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 115` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:268` | `burst literal column 121` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:269` | `burst literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:269` | `burst literal column 24` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:269` | `burst literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:269` | `burst literal column 66` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:269` | `burst literal column 80` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 49` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 100` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 103` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 109` | 0.025 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 116` | 0.22 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 122` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:273` | `tick literal column 127` | 12.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 34` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 71` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 77` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 81` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 86` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 92` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 97` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:277` | `puff literal column 102` | 60.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:284` | `puff literal column 24` | 80.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:291` | `freeze literal column 25` | 0.23 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:291` | `freeze literal column 54` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:291` | `freeze literal column 74` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:291` | `freeze literal column 79` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:291` | `freeze literal column 84` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:291` | `freeze literal column 90` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:294` | `freeze literal column 31` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 49` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 71` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 81` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 86` | 0.97 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 92` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 110` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 113` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 119` | 0.025 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 126` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 131` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:297` | `freeze literal column 136` | 12.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:301` | `stun literal column 19` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:301` | `stun literal column 55` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:301` | `stun literal column 60` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:301` | `stun literal column 65` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:301` | `stun literal column 71` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:302` | `stun literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:302` | `stun literal column 29` | 0.38 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:302` | `stun literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:304` | `stun literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:304` | `stun literal column 47` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:310` | `mark literal column 24` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:310` | `mark literal column 30` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:311` | `mark literal column 24` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:312` | `mark literal column 13` | 48 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:313` | `mark literal column 21` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:316` | `mark literal column 48` | 0.75 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:317` | `mark literal column 24` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:317` | `mark literal column 27` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:317` | `mark literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:318` | `mark literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:318` | `mark literal column 24` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:318` | `mark literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:320` | `mark literal column 18` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:320` | `mark literal column 70` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:321` | `mark literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:321` | `mark literal column 28` | 0.44 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:321` | `mark literal column 50` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:322` | `mark literal column 33` | 45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:322` | `mark literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:322` | `mark literal column 40` | 45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:324` | `mark literal column 32` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:325` | `mark literal column 33` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 49` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 70` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 80` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 86` | 0.97 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 92` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 112` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 116` | 2.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 121` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 127` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 133` | -5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:329` | `push literal column 139` | 60.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:334` | `shard literal column 16` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:334` | `shard literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:336` | `shard literal column 117` | 2.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:336` | `shard literal column 123` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:336` | `shard literal column 134` | 2.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:336` | `shard literal column 142` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:337` | `shard literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:337` | `shard literal column 54` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:337` | `shard literal column 75` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:337` | `shard literal column 112` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:337` | `shard literal column 124` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:338` | `shard literal column 10` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:343` | `meteor literal column 29` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:343` | `meteor literal column 51` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:347` | `meteor literal column 18` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:347` | `meteor literal column 58` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:347` | `meteor literal column 91` | 0.02 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:350` | `meteor literal column 43` | 0.15 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:350` | `meteor literal column 49` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:350` | `meteor literal column 55` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:350` | `meteor literal column 61` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:351` | `meteor literal column 34` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:352` | `meteor literal column 25` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:352` | `meteor literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:352` | `meteor literal column 33` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:354` | `meteor literal column 52` | -3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:354` | `meteor literal column 58` | 9.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:354` | `meteor literal column 63` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:354` | `meteor literal column 88` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:354` | `meteor literal column 91` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:354` | `meteor literal column 96` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:355` | `meteor literal column 8` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:355` | `meteor literal column 34` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 34` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 94` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 98` | 2.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 103` | 0.09 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:360` | `mini_meteor literal column 109` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:361` | `mini_meteor literal column 27` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:361` | `mini_meteor literal column 33` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:364` | `summon literal column 60` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:369` | `summon literal column 26` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:372` | `summon literal column 66` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 35` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 56` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 66` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 69` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 75` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 87` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 92` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 97` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 104` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 108` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 113` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 118` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 123` | -4.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:373` | `summon literal column 129` | 70.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:382` | `unsummon literal column 46` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:382` | `unsummon literal column 52` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 34` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 69` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 74` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 80` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 87` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 91` | 2.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 96` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 102` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 107` | -3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:387` | `eruption literal column 113` | 25.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:392` | `lava_blob literal column 29` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:395` | `lava_blob literal column 8` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:395` | `lava_blob literal column 35` | 1.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:401` | `punch literal column 50` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:401` | `punch literal column 56` | 0.85 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:401` | `punch literal column 62` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:401` | `punch literal column 69` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:402` | `punch literal column 41` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:406` | `focus literal column 16` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:406` | `focus literal column 52` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:406` | `focus literal column 57` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:406` | `focus literal column 63` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:406` | `focus literal column 69` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:407` | `focus literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:407` | `focus literal column 26` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:407` | `focus literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:408` | `focus literal column 31` | 45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:408` | `focus literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:408` | `focus literal column 38` | 45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:410` | `focus literal column 31` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:410` | `focus literal column 44` | 2.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:417` | `field_start literal column 114` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:417` | `field_start literal column 120` | 0.32 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:417` | `field_start literal column 126` | 0.22 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:419` | `field_start literal column 42` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:421` | `field_start literal column 35` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:421` | `field_start literal column 53` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:422` | `field_start literal column 22` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:425` | `field_start literal column 33` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:428` | `field_start literal column 20` | 1.72 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:428` | `field_start literal column 26` | 0.03 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:428` | `field_start literal column 32` | 1.72 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:433` | `field_start literal column 51` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:434` | `field_start literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 21` | 1.84 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 27` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 33` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 46` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 61` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 67` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:437` | `field_start literal column 73` | 1.84 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 30` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 36` | -0.88 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 55` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 61` | 0.88 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 76` | -0.88 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 83` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 89` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 101` | 0.88 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 107` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:441` | `field_start literal column 113` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:443` | `field_start literal column 23` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:443` | `field_start literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:443` | `field_start literal column 31` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:445` | `field_start literal column 60` | 0.18 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 46` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 51` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 86` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 89` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 94` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 100` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 105` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:448` | `field_start literal column 110` | 25.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:456` | `field_end literal column 29` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:469` | `damage_number literal column 27` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:469` | `damage_number literal column 47` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:474` | `float_text literal column 62` | 34 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:478` | `float_text literal column 29` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:478` | `float_text literal column 35` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:478` | `float_text literal column 41` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:478` | `float_text literal column 47` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:479` | `float_text literal column 19` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:481` | `float_text literal column 17` | 0.012 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:484` | `float_text literal column 22` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:485` | `float_text literal column 44` | -0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:485` | `float_text literal column 51` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:485` | `float_text literal column 58` | 1.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:485` | `float_text literal column 63` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:488` | `float_text literal column 37` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:488` | `float_text literal column 50` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:495` | `_process literal column 173` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:505` | `_process literal column 13` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:506` | `_process literal column 19` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:507` | `_process literal column 95` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:507` | `_process literal column 102` | 30 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:512` | `_process literal column 25` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:513` | `_process literal column 18` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:513` | `_process literal column 35` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:513` | `_process literal column 41` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:520` | `_process literal column 54` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:520` | `_process literal column 61` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:520` | `_process literal column 66` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:521` | `_process literal column 51` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:521` | `_process literal column 62` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:521` | `_process literal column 71` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:529` | `_update_movers literal column 32` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:529` | `_update_movers literal column 37` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:536` | `_update_movers literal column 27` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:536` | `_update_movers literal column 30` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:536` | `_update_movers literal column 33` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:538` | `_update_movers literal column 23` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:540` | `_update_movers literal column 22` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:541` | `_update_movers literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:541` | `_update_movers literal column 38` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:541` | `_update_movers literal column 41` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:542` | `_update_movers literal column 60` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:544` | `_update_movers literal column 53` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:551` | `_update_movers literal column 35` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:551` | `_update_movers literal column 40` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:552` | `_update_movers literal column 11` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 38` | 22 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 53` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 56` | 3.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 72` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 77` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 93` | 0.07 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 99` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:559` | `_update_movers literal column 116` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:560` | `_update_movers literal column 23` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:560` | `_update_movers literal column 39` | 0.32 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:560` | `_update_movers literal column 45` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:573` | `_update_fx literal column 63` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:577` | `_update_fx literal column 22` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 31` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 37` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 66` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 72` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 79` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 89` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:578` | `_update_fx literal column 98` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:579` | `_update_fx literal column 28` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:581` | `_update_fx literal column 30` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:581` | `_update_fx literal column 40` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:582` | `_update_fx literal column 28` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:582` | `_update_fx literal column 35` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:584` | `_update_fx literal column 26` | 5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 55` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 77` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 87` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 92` | 0.97 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 98` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 116` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 119` | 0.14 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 125` | 0.025 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 132` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 137` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:591` | `_update_fx literal column 142` | 12.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:593` | `_update_fx literal column 15` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:595` | `_update_fx literal column 85` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:595` | `_update_fx literal column 90` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:596` | `_update_fx literal column 31` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:596` | `_update_fx literal column 37` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:596` | `_update_fx literal column 45` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:596` | `_update_fx literal column 57` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 28` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 39` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 48` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 56` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 72` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 81` | 8.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:599` | `_update_fx literal column 87` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:608` | `_draw_links literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:609` | `_draw_links literal column 64` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:609` | `_draw_links literal column 91` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:610` | `_draw_links literal column 21` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:610` | `_draw_links literal column 58` | 0.16 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:610` | `_draw_links literal column 88` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:614` | `_draw_links literal column 21` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:614` | `_draw_links literal column 38` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:614` | `_draw_links literal column 43` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:617` | `_draw_links literal column 33` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:618` | `_draw_links literal column 16` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:620` | `_draw_links literal column 39` | 18.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:620` | `_draw_links literal column 63` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:621` | `_draw_links literal column 27` | 18.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:624` | `_draw_links literal column 33` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:625` | `_draw_links literal column 11` | 0.75 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:625` | `_draw_links literal column 18` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:625` | `_draw_links literal column 37` | 90.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:626` | `_draw_links literal column 28` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:627` | `_draw_links literal column 24` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:628` | `_draw_links literal column 11` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:635` | `_displace literal column 50` | 0.95 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:640` | `_displace literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:642` | `_displace literal column 33` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:642` | `_displace literal column 39` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:643` | `_displace literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:645` | `_displace literal column 10` | 0.52 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:651` | `_strip literal column 9` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:651` | `_strip literal column 23` | 0.01 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:654` | `_strip literal column 78` | 1.6 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:654` | `_strip literal column 99` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:656` | `_strip literal column 33` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:657` | `_strip literal column 33` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:657` | `_strip literal column 40` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:657` | `_strip literal column 59` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:657` | `_strip literal column 62` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:658` | `_strip literal column 19` | 0.0001 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:660` | `_strip literal column 42` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:660` | `_strip literal column 55` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:660` | `_strip literal column 66` | 8.0 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:660` | `_strip literal column 72` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/vfx.gd:663` | `_strip literal column 35` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:4` | `top-level literal column 29` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:7` | `top-level literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:7` | `top-level literal column 48` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:7` | `top-level literal column 69` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:7` | `top-level literal column 84` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:8` | `top-level literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:9` | `top-level literal column 28` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:10` | `top-level literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:11` | `top-level literal column 35` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:17` | `map_seed literal column 28` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:18` | `map_seed literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:19` | `map_seed literal column 37` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:19` | `map_seed literal column 42` | 104729 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:19` | `map_seed literal column 50` | 2147483647 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:22` | `boss_wave literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:22` | `boss_wave literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:26` | `multiplier literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:26` | `multiplier literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:27` | `multiplier literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:27` | `multiplier literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:28` | `multiplier literal column 138` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:36` | `schedule literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:37` | `schedule literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:43` | `schedule literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:47` | `schedule literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:57` | `check_blob literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:57` | `check_blob literal column 54` | 1000000 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:57` | `check_blob literal column 82` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:57` | `check_blob literal column 105` | 2147483647 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:61` | `check_blob literal column 112` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/campaign.gd:66` | `restore literal column 96` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:11` | `top-level literal column 16` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:12` | `top-level literal column 17` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:13` | `top-level literal column 14` | 1.35 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:14` | `top-level literal column 25` | 0.7 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:15` | `top-level literal column 24` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:16` | `top-level literal column 29` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:17` | `top-level literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:18` | `top-level literal column 22` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:19` | `top-level literal column 22` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:20` | `top-level literal column 20` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:21` | `top-level literal column 17` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:21` | `top-level literal column 22` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:21` | `top-level literal column 28` | 0.18 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:23` | `top-level literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:26` | `top-level literal column 14` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:36` | `top-level literal column 22` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:45` | `setup literal column 10` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:46` | `setup literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:47` | `setup literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:73` | `reveal literal column 59` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:73` | `reveal literal column 79` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:74` | `reveal literal column 43` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:75` | `reveal literal column 12` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:76` | `reveal literal column 21` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:76` | `reveal literal column 32` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:76` | `reveal literal column 39` | -0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:76` | `reveal literal column 45` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:76` | `reveal literal column 57` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:76` | `reveal literal column 64` | -0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:77` | `reveal literal column 19` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:78` | `reveal literal column 27` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:78` | `reveal literal column 42` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:78` | `reveal literal column 48` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:78` | `reveal literal column 60` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 27` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 35` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 50` | 200 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 60` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 73` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 88` | 210 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:79` | `reveal literal column 99` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:81` | `reveal literal column 68` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:89` | `process_fog literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:99` | `process_fog literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:99` | `process_fog literal column 38` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:99` | `process_fog literal column 42` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:136` | `_queue_around literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:136` | `_queue_around literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:137` | `_queue_around literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:137` | `_queue_around literal column 23` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:146` | `_new_batch literal column 24` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:157` | `_hash literal column 22` | 374761393 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:157` | `_hash literal column 40` | 668265263 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:157` | `_hash literal column 59` | 1442695041 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:157` | `_hash literal column 73` | 2147483647 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:158` | `_hash literal column 18` | 13 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:158` | `_hash literal column 25` | 1274126177 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:158` | `_hash literal column 39` | 2147483647 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:159` | `_hash literal column 25` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:159` | `_hash literal column 32` | 2147483647.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:168` | `_edge literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:174` | `_ring literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:174` | `_ring literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:175` | `_ring literal column 27` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:176` | `_ring literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:179` | `_ring literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:194` | `_rebuild literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:197` | `_rebuild literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:201` | `_rebuild literal column 36` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:201` | `_rebuild literal column 55` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:202` | `_rebuild literal column 20` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:203` | `_rebuild literal column 34` | 0.11 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:204` | `_rebuild literal column 16` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:205` | `_rebuild literal column 32` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:205` | `_rebuild literal column 41` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:205` | `_rebuild literal column 47` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:205` | `_rebuild literal column 59` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:205` | `_rebuild literal column 73` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:205` | `_rebuild literal column 81` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:206` | `_rebuild literal column 16` | 300 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:206` | `_rebuild literal column 23` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:206` | `_rebuild literal column 43` | 310 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:206` | `_rebuild literal column 49` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:208` | `_rebuild literal column 15` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:209` | `_rebuild literal column 24` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:209` | `_rebuild literal column 35` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:209` | `_rebuild literal column 42` | -0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:209` | `_rebuild literal column 48` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:209` | `_rebuild literal column 60` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:209` | `_rebuild literal column 67` | -0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 33` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 48` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 54` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 66` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 86` | 0.98 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 102` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 109` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 117` | 0.98 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 133` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:210` | `_rebuild literal column 140` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:211` | `_rebuild literal column 17` | 300 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:211` | `_rebuild literal column 28` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:211` | `_rebuild literal column 48` | 310 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:211` | `_rebuild literal column 58` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:212` | `_rebuild literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:215` | `_rebuild literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:215` | `_rebuild literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:215` | `_rebuild literal column 91` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:216` | `_rebuild literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:217` | `_rebuild literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:219` | `_rebuild literal column 19` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 35` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 44` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 50` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 60` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 84` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 89` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 97` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 103` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 108` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:220` | `_rebuild literal column 113` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:221` | `_rebuild literal column 13` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 39` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 56` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 59` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 72` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:228` | `_rebuild literal column 75` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:233` | `_rebuild literal column 14` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:234` | `_rebuild literal column 22` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:234` | `_rebuild literal column 34` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:234` | `_rebuild literal column 39` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:234` | `_rebuild literal column 50` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:234` | `_rebuild literal column 59` | 37 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:235` | `_rebuild literal column 15` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:235` | `_rebuild literal column 39` | 0.32 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:236` | `_rebuild literal column 36` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:236` | `_rebuild literal column 41` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:236` | `_rebuild literal column 48` | 1.7 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:237` | `_rebuild literal column 20` | 0.15 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:237` | `_rebuild literal column 43` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:237` | `_rebuild literal column 48` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:238` | `_rebuild literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:239` | `_rebuild literal column 31` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:239` | `_rebuild literal column 41` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:239` | `_rebuild literal column 61` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:240` | `_rebuild literal column 24` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:240` | `_rebuild literal column 47` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:240` | `_rebuild literal column 52` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:240` | `_rebuild literal column 84` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:241` | `_rebuild literal column 29` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:241` | `_rebuild literal column 53` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:242` | `_rebuild literal column 54` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:242` | `_rebuild literal column 74` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:242` | `_rebuild literal column 78` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:251` | `_push literal column 8` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:251` | `_push literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:252` | `_push literal column 3` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:252` | `_push literal column 13` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:253` | `_push literal column 3` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/fog_view.gd:253` | `_push literal column 8` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:10` | `top-level literal column 14` | 5.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:11` | `top-level literal column 21` | 3.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:12` | `top-level literal column 15` | 1.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:13` | `top-level literal column 28` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:14` | `top-level literal column 25` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:15` | `top-level literal column 26` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:17` | `top-level literal column 22` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:18` | `top-level literal column 14` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:22` | `top-level literal column 11` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:33` | `setup literal column 23` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:33` | `setup literal column 59` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:34` | `setup literal column 16` | 0.34 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:34` | `setup literal column 40` | 3.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:35` | `setup literal column 16` | 0.62 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:35` | `setup literal column 40` | 1.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:35` | `setup literal column 45` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:38` | `setup literal column 23` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:39` | `setup literal column 21` | 3.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:45` | `setup literal column 19` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:45` | `setup literal column 24` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:45` | `setup literal column 30` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:50` | `setup literal column 26` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:50` | `setup literal column 32` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:50` | `setup literal column 37` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:50` | `setup literal column 42` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:59` | `_cube literal column 54` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:69` | `_cube literal column 13` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:81` | `command literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:81` | `command literal column 41` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:81` | `command literal column 57` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:81` | `command literal column 67` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:86` | `_update_marker literal column 46` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:87` | `_update_marker literal column 72` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:87` | `_update_marker literal column 75` | 0.06 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:87` | `_update_marker literal column 81` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:89` | `_update_marker literal column 57` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:89` | `_update_marker literal column 60` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:89` | `_update_marker literal column 65` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:89` | `_update_marker literal column 115` | 28 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:97` | `moving literal column 35` | 0.001 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:103` | `step literal column 23` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:106` | `step literal column 32` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:106` | `step literal column 83` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:111` | `step literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:119` | `step literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:129` | `_process literal column 32` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:129` | `_process literal column 42` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:129` | `_process literal column 47` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:130` | `_process literal column 33` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:130` | `_process literal column 44` | 0.8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:130` | `_process literal column 54` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:131` | `_process literal column 15` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:131` | `_process literal column 30` | 3.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:131` | `_process literal column 37` | 0.08 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:134` | `_process literal column 29` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:138` | `_place literal column 35` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:138` | `_place literal column 40` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:138` | `_place literal column 54` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:139` | `_place literal column 110` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:140` | `_place literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:140` | `_place literal column 52` | 2.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:140` | `_place literal column 59` | 0.12 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:140` | `_place literal column 65` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:148` | `restore literal column 67` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:150` | `restore literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:150` | `restore literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:150` | `restore literal column 51` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:150` | `restore literal column 74` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:150` | `restore literal column 79` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:150` | `restore literal column 89` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:152` | `restore literal column 21` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:152` | `restore literal column 52` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:153` | `restore literal column 22` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:153` | `restore literal column 54` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:154` | `restore literal column 54` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:155` | `restore literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:155` | `restore literal column 48` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:155` | `restore literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:155` | `restore literal column 84` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:155` | `restore literal column 89` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/probe.gd:155` | `restore literal column 99` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:5` | `top-level literal column 14` | 1e-05 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:6` | `top-level literal column 17` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 41` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 58` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 61` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 75` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:7` | `top-level literal column 78` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:13` | `top-level literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:22` | `profile literal column 83` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:22` | `profile literal column 87` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:22` | `profile literal column 91` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:22` | `profile literal column 95` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:23` | `profile literal column 67` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:24` | `profile literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:25` | `profile literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:26` | `profile literal column 15` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:28` | `profile literal column 13` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:31` | `profile literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:43` | `coverage literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:44` | `coverage literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:46` | `coverage literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:47` | `coverage literal column 44` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:48` | `coverage literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:48` | `coverage literal column 68` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:66` | `info literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:66` | `info literal column 33` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:67` | `info literal column 43` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:67` | `info literal column 67` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:69` | `info literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:70` | `info literal column 29` | -0.999 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:73` | `info literal column 13` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:74` | `info literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:74` | `info literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:74` | `info literal column 31` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:76` | `info literal column 47` | 0.999 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:77` | `info literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:78` | `info literal column 14` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:78` | `info literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:78` | `info literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:82` | `info literal column 20` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:82` | `info literal column 46` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:89` | `info literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:91` | `info literal column 16` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:93` | `info literal column 23` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:93` | `info literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:93` | `info literal column 46` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:93` | `info literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:93` | `info literal column 62` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:96` | `info literal column 26` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:96` | `info literal column 53` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:97` | `info literal column 24` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:97` | `info literal column 42` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:99` | `info literal column 15` | -1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:99` | `info literal column 21` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:101` | `info literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:116` | `side_range literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:117` | `side_range literal column 13` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:118` | `side_range literal column 29` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:119` | `side_range literal column 29` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:135` | `variant literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:148` | `variant literal column 62` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:148` | `variant literal column 69` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:151` | `variant literal column 16` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:151` | `variant literal column 32` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:155` | `variant literal column 41` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:155` | `variant literal column 58` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_faces.gd:155` | `variant literal column 63` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:10` | `top-level literal column 16` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:16` | `top-level literal column 23` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:18` | `top-level literal column 24` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:19` | `top-level literal column 26` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:20` | `top-level literal column 26` | 3000 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:24` | `top-level literal column 33` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:32` | `top-level literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:33` | `top-level literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:43` | `setup literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:51` | `setup literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:52` | `setup literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:54` | `setup literal column 23` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:56` | `setup literal column 22` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:57` | `setup literal column 20` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:62` | `setup literal column 82` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:74` | `_populate_staged literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:76` | `_populate_staged literal column 82` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:77` | `_populate_staged literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:78` | `_populate_staged literal column 14` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:78` | `_populate_staged literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:84` | `_populate_staged literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:85` | `_populate_staged literal column 14` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:85` | `_populate_staged literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:116` | `process_terrain literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:116` | `process_terrain literal column 23` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:117` | `process_terrain literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:117` | `process_terrain literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:165` | `_rebuild literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:166` | `_rebuild literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:177` | `_rebuild literal column 55` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:180` | `_rebuild literal column 10` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:182` | `_rebuild literal column 28` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:185` | `_rebuild literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:187` | `_rebuild literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:188` | `_rebuild literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:191` | `_rebuild literal column 27` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:191` | `_rebuild literal column 35` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:191` | `_rebuild literal column 46` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:193` | `_rebuild literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:193` | `_rebuild literal column 44` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:193` | `_rebuild literal column 48` | 31 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:193` | `_rebuild literal column 67` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:195` | `_rebuild literal column 30` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:196` | `_rebuild literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:196` | `_rebuild literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:196` | `_rebuild literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:199` | `_rebuild literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:214` | `_rebuild literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:215` | `_rebuild literal column 27` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:216` | `_rebuild literal column 9` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:216` | `_rebuild literal column 43` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:217` | `_rebuild literal column 9` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:217` | `_rebuild literal column 17` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:219` | `_rebuild literal column 9` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:224` | `_rebuild literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:224` | `_rebuild literal column 48` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:224` | `_rebuild literal column 57` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:224` | `_rebuild literal column 67` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:226` | `_rebuild literal column 8` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:226` | `_rebuild literal column 40` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:227` | `_rebuild literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:229` | `_rebuild literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:229` | `_rebuild literal column 28` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:230` | `_rebuild literal column 12` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:231` | `_rebuild literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:233` | `_rebuild literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:233` | `_rebuild literal column 50` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:233` | `_rebuild literal column 71` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:234` | `_rebuild literal column 12` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:234` | `_rebuild literal column 33` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:234` | `_rebuild literal column 54` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:234` | `_rebuild literal column 75` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:235` | `_rebuild literal column 12` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:235` | `_rebuild literal column 33` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:235` | `_rebuild literal column 54` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:235` | `_rebuild literal column 76` | 11 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:236` | `_rebuild literal column 9` | 12 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:239` | `_rebuild literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:240` | `_rebuild literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:243` | `_rebuild literal column 69` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:257` | `_prepare_cell literal column 9` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:258` | `_prepare_cell literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:259` | `_prepare_cell literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:259` | `_prepare_cell literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:260` | `_prepare_cell literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:261` | `_prepare_cell literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:261` | `_prepare_cell literal column 33` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:261` | `_prepare_cell literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:261` | `_prepare_cell literal column 47` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:263` | `_prepare_cell literal column 35` | 1.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:264` | `_prepare_cell literal column 65` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:264` | `_prepare_cell literal column 77` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:265` | `_prepare_cell literal column 48` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:265` | `_prepare_cell literal column 66` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:266` | `_prepare_cell literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:266` | `_prepare_cell literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:266` | `_prepare_cell literal column 61` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:266` | `_prepare_cell literal column 64` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:270` | `_prepare_mask literal column 40` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:272` | `_prepare_mask literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:274` | `_prepare_mask literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:276` | `_prepare_mask literal column 69` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:276` | `_prepare_mask literal column 76` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:287` | `_prepare_faces literal column 54` | 1000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:301` | `_warm_catalog literal column 44` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:302` | `_warm_catalog literal column 16` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:303` | `_warm_catalog literal column 69` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:303` | `_warm_catalog literal column 97` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:303` | `_warm_catalog literal column 100` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:304` | `_warm_catalog literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:305` | `_warm_catalog literal column 19` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:306` | `_warm_catalog literal column 26` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:306` | `_warm_catalog literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:313` | `_prepare_faces_staged literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:316` | `_prepare_faces_staged literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:317` | `_prepare_faces_staged literal column 14` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:317` | `_prepare_faces_staged literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:323` | `_prepare_faces_staged literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:324` | `_prepare_faces_staged literal column 14` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:324` | `_prepare_faces_staged literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:334` | `_record_face_slice literal column 48` | 1000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:341` | `_record_setup_slice literal column 48` | 1000.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:343` | `_record_setup_slice literal column 71` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:348` | `_world_side literal column 11` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:350` | `_world_side literal column 9` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:355` | `_tile_mask literal column 37` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:357` | `_tile_mask literal column 12` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:358` | `_tile_mask literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:359` | `_tile_mask literal column 56` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:360` | `_tile_mask literal column 68` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/terrain_view.gd:361` | `_tile_mask literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:7` | `top-level literal column 21` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:8` | `top-level literal column 19` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:9` | `top-level literal column 18` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:10` | `top-level literal column 16` | 16 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:11` | `top-level literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:15` | `top-level literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:17` | `top-level literal column 17` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:25` | `setup literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:28` | `setup literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:59` | `explore literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:63` | `explore literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:72` | `reveal_disk literal column 71` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:73` | `reveal_disk literal column 72` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:107` | `chunks literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:108` | `chunks literal column 29` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:119` | `explored_neighbours literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:120` | `explored_neighbours literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:120` | `explored_neighbours literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:121` | `explored_neighbours literal column 19` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:121` | `explored_neighbours literal column 23` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:122` | `explored_neighbours literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:122` | `explored_neighbours literal column 25` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:123` | `explored_neighbours literal column 10` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:132` | `serialize literal column 13` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:133` | `serialize literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:135` | `serialize literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:135` | `serialize literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:139` | `serialize literal column 8` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:140` | `serialize literal column 8` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:147` | `deserialize literal column 48` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:151` | `deserialize literal column 35` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:153` | `deserialize literal column 27` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:153` | `deserialize literal column 38` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:153` | `deserialize literal column 49` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:153` | `deserialize literal column 60` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:156` | `deserialize literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:158` | `deserialize literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:165` | `deserialize literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:166` | `deserialize literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:167` | `deserialize literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:171` | `deserialize literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:172` | `deserialize literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:174` | `deserialize literal column 7` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/visibility.gd:180` | `deserialize literal column 14` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:8` | `generate literal column 42` | 64 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:8` | `generate literal column 55` | 64 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:8` | `generate literal column 72` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:10` | `generate literal column 9` | 32 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:10` | `generate literal column 19` | 32 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:10` | `generate literal column 33` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:14` | `generate literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:14` | `generate literal column 39` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:18` | `generate literal column 24` | 160 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:22` | `generate literal column 32` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:29` | `generate literal column 19` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:30` | `generate literal column 63` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:42` | `generate literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:42` | `generate literal column 37` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:42` | `generate literal column 40` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:43` | `generate literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:45` | `generate literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:45` | `generate literal column 31` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:45` | `generate literal column 34` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:46` | `generate literal column 31` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:48` | `generate literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:49` | `generate literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:61` | `generate literal column 40` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:61` | `generate literal column 43` | 9 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:62` | `generate literal column 20` | 1200 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:65` | `generate literal column 40` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:65` | `generate literal column 43` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:65` | `generate literal column 63` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:65` | `generate literal column 66` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:66` | `generate literal column 47` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:66` | `generate literal column 63` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:66` | `generate literal column 83` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:66` | `generate literal column 99` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:71` | `generate literal column 100` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:71` | `generate literal column 140` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:74` | `generate literal column 52` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:74` | `generate literal column 72` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:80` | `generate literal column 41` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:80` | `generate literal column 44` | 7 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:81` | `generate literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:82` | `generate literal column 20` | 600 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:85` | `generate literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:85` | `generate literal column 48` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:85` | `generate literal column 68` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:85` | `generate literal column 75` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:89` | `generate literal column 33` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:89` | `generate literal column 36` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:90` | `generate literal column 22` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:93` | `generate literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:93` | `generate literal column 60` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:93` | `generate literal column 87` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:93` | `generate literal column 90` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:96` | `generate literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:99` | `generate literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:107` | `generate literal column 22` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:107` | `generate literal column 45` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:107` | `generate literal column 61` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:118` | `generate literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:118` | `generate literal column 75` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:128` | `generate literal column 63` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:128` | `generate literal column 102` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:132` | `generate literal column 51` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:132` | `generate literal column 66` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:133` | `generate literal column 53` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:133` | `generate literal column 58` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:133` | `generate literal column 62` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:133` | `generate literal column 78` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:133` | `generate literal column 83` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:133` | `generate literal column 87` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:138` | `generate literal column 128` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:141` | `generate literal column 40` | 0.72 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:141` | `generate literal column 79` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:141` | `generate literal column 84` | 0.28 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:146` | `generate literal column 37` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:147` | `generate literal column 34` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:149` | `generate literal column 42` | 0.4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:151` | `generate literal column 39` | 0.84 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:164` | `generate literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:165` | `generate literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:165` | `generate literal column 41` | 5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:165` | `generate literal column 44` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:165` | `generate literal column 66` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:166` | `generate literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:168` | `generate literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:170` | `generate literal column 31` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:170` | `generate literal column 96` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:171` | `generate literal column 50` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:172` | `generate literal column 22` | 0.55 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:172` | `generate literal column 41` | 0.025 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:174` | `generate literal column 45` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:174` | `generate literal column 61` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:174` | `generate literal column 72` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:179` | `generate literal column 20` | 0.35 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:180` | `generate literal column 59` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:181` | `generate literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:181` | `generate literal column 60` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:184` | `generate literal column 36` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:184` | `generate literal column 39` | 14 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:192` | `generate literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:192` | `generate literal column 59` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:194` | `generate literal column 65` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:199` | `generate literal column 38` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:199` | `generate literal column 43` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:199` | `generate literal column 58` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:200` | `generate literal column 64` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:200` | `generate literal column 83` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:201` | `generate literal column 63` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:215` | `_path literal column 11` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:216` | `_path literal column 27` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:216` | `_path literal column 38` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:218` | `_path literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:219` | `_path literal column 34` | 48 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:220` | `_path literal column 21` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:220` | `_path literal column 38` | 1.15 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:220` | `_path literal column 48` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:224` | `_path literal column 48` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:225` | `_path literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:227` | `_path literal column 19` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:229` | `_path literal column 20` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:230` | `_path literal column 23` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:231` | `_path literal column 18` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:231` | `_path literal column 35` | 1.35 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:231` | `_path literal column 45` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:232` | `_path literal column 19` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:232` | `_path literal column 39` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:232` | `_path literal column 57` | 1.35 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:232` | `_path literal column 67` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:234` | `_path literal column 21` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:234` | `_path literal column 24` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:235` | `_path literal column 26` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:235` | `_path literal column 40` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:237` | `_path literal column 9` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:239` | `_path literal column 19` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:241` | `_path literal column 46` | 8 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:242` | `_path literal column 30` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:242` | `_path literal column 67` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:243` | `_path literal column 16` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:244` | `_path literal column 30` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:244` | `_path literal column 67` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:251` | `_path literal column 23` | 0.25 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:251` | `_path literal column 51` | 0.75 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:251` | `_path literal column 81` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:253` | `_path literal column 26` | 2.6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:253` | `_path literal column 60` | 4.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:259` | `_path literal column 39` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:261` | `_path literal column 48` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:262` | `_path literal column 20` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:262` | `_path literal column 32` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:262` | `_path literal column 48` | 0.6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:270` | `_castle_block literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:270` | `_castle_block literal column 45` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:271` | `_castle_block literal column 42` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:271` | `_castle_block literal column 45` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:274` | `_castle_block literal column 17` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:275` | `_castle_block literal column 18` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:275` | `_castle_block literal column 22` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:288` | `_river literal column 69` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:297` | `_river literal column 18` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:297` | `_river literal column 54` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:297` | `_river literal column 60` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:297` | `_river literal column 97` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:297` | `_river literal column 103` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:298` | `_river literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:298` | `_river literal column 33` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:299` | `_river literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:299` | `_river literal column 33` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:300` | `_river literal column 74` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:303` | `_river literal column 44` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:303` | `_river literal column 47` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:305` | `_river literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:305` | `_river literal column 50` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:305` | `_river literal column 70` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:305` | `_river literal column 73` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:306` | `_river literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:306` | `_river literal column 43` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:306` | `_river literal column 51` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:311` | `_river literal column 40` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:311` | `_river literal column 43` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:311` | `_river literal column 47` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:330` | `_water_leg literal column 14` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:331` | `_water_leg literal column 46` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:331` | `_water_leg literal column 49` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:331` | `_water_leg literal column 78` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:331` | `_water_leg literal column 123` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:331` | `_water_leg literal column 126` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:331` | `_water_leg literal column 156` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:334` | `_water_leg literal column 11` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:345` | `_water_leg literal column 16` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:345` | `_water_leg literal column 35` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:353` | `_mountain_ok literal column 68` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:353` | `_mountain_ok literal column 167` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:358` | `_regions literal column 17` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:358` | `_regions literal column 24` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:359` | `_regions literal column 18` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:359` | `_regions literal column 25` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:361` | `_regions literal column 58` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:369` | `_regions literal column 32` | 4 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:369` | `_regions literal column 35` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:377` | `_regions literal column 15` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:378` | `_regions literal column 32` | 10 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:378` | `_regions literal column 36` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:381` | `_regions literal column 12` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_gen.gd:388` | `_regions literal column 21` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_rules.gd:12` | `entry_distance literal column 11` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_rules.gd:14` | `entry_distance literal column 18` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_rules.gd:15` | `entry_distance literal column 15` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_rules.gd:21` | `entry_index literal column 28` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_rules.gd:21` | `entry_index literal column 56` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_rules.gd:21` | `entry_index literal column 71` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:21` | `top-level literal column 13` | 64 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:22` | `top-level literal column 14` | 6 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:27` | `top-level literal column 20` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:28` | `top-level literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:32` | `_init literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:35` | `_init literal column 36` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:44` | `rect literal column 39` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:44` | `rect literal column 57` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:64` | `attach literal column 41` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:64` | `attach literal column 46` | 1.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:111` | `update_rift literal column 20` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:111` | `update_rift literal column 97` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:125` | `on_spawn literal column 21` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:125` | `on_spawn literal column 26` | 0.05 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:125` | `on_spawn literal column 32` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:127` | `on_spawn literal column 46` | 0.45 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:128` | `on_spawn literal column 50` | 0.2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:128` | `on_spawn literal column 56` | 0.3 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:161` | `check_blob literal column 30` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:162` | `check_blob literal column 32` | -1 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:163` | `check_blob literal column 10` | 24 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:163` | `check_blob literal column 20` | 256 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:163` | `check_blob literal column 32` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:163` | `check_blob literal column 42` | 64 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:166` | `check_blob literal column 40` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:166` | `check_blob literal column 52` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:180` | `restore literal column 41` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world/world_runtime.gd:180` | `restore literal column 56` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:9` | `top-level literal column 15` | 2.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:10` | `top-level literal column 14` | 0.04 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:11` | `top-level literal column 18` | 0.96 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:29` | `cell_to_world literal column 29` | 0.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:37` | `level_of literal column 23` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:46` | `prop_xform literal column 80` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:56` | `prop_position literal column 66` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:57` | `prop_position literal column 31` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:58` | `prop_position literal column 32` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:59` | `prop_position literal column 41` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:69` | `build literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:71` | `build literal column 39` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:79` | `build literal column 34` | 90.0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:97` | `build literal column 76` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:101` | `build literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:103` | `build literal column 37` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:103` | `build literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:103` | `build literal column 75` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:103` | `build literal column 88` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:103` | `build literal column 112` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:121` | `_build_large literal column 35` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:123` | `_build_large literal column 37` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:123` | `_build_large literal column 56` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:123` | `_build_large literal column 75` | 0.5 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:123` | `_build_large literal column 88` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:123` | `_build_large literal column 112` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:127` | `_build_large literal column 24` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:197` | `_build_curve literal column 29` | 0 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:198` | `_build_curve literal column 30` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:200` | `_build_curve literal column 29` | 3 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:204` | `_build_curve literal column 24` | 0.1 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:208` | `_build_castle literal column 42` | 1 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:209` | `_build_castle literal column 42` | 2 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:215` | `_build_castle literal column 41` | 0.9 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:217` | `_build_castle literal column 36` | 1.05 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:226` | `_add_skirt literal column 35` | 1.4 |
| code candidates (includes visual/guards) / candidate | `scripts/world_builder.gd:233` | `_add_skirt literal column 47` | -0.86 |

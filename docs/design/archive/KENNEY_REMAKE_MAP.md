# Kenney ile yeniden yapım: oyun nesneleri ve eşleme

Kullanıcı isteği (2026-11-25): bütün oyun modelleri Kenney All-in-1 paketinden sıfırdan yeniden yapılacak. Eski modeller
referans değil; yalnız oyun mantığı esas. Parçalar yaratıcı kullanılabilir: bir şey için yapılmış parça başka bir şeyde
kullanılabilir. Sıra: zemin → dekor → yapılar → kuleler → düşmanlar.

Kaynak: `/home/asreonn/Downloads/assets` (CC0, 48 3D paket, 4.770 model; envanter `production/kenney/inventory.json`).
Bu dosya `production/kenney/build_map.py` tarafından üretilir; her referans envantere karşı doğrulanır.
Görsel kontrol sayfaları: `production/kenney/sheets/<kategori>.png` (yeşil = ana parça, gri = alternatif).
`assets/` içine henüz hiçbir şey yazılmadı.

## Teknik notlar (ölçülen)

- Yeni Kenney kitleri (Tower Defense, Castle, Graveyard, Mini Dungeon, Survival, Pirate, Hexagon, Mini Arena, Fantasy
  Town, Platformer, Prototype) tek bir `colormap.png` atlası kullanıyor → bütün oyunun paleti tek dokudan
  değiştirilebilir (canlı renk isteği buradan ayarlanır). Nature Kit ve Space Kit dokusuz malzeme renkli; Retro Medieval
  dokulu ve farklı stilde (yalnız alternatif).
- Ölçek: Kenney karo = 1 birim, oyun hücresi = 2 birim → ×2.
- Karakterler (Graveyard, Mini Dungeon, Mini Arena, Mini Characters) aynı rig'i ve 25 animasyonu paylaşıyor: walk,
  sprint, die, idle, attack-melee, holding-left/right… Bugünkü düşmanlar animasyonsuz.
- Kenney'de olmayanlar: böcek, asa, taç, totem, çan, yanardağ. Bunlar yaratıcı ikameyle (tabloda) ya da küçük özel
  modelle yapılır.

## Açık kararlar (kullanıcının)

1. Stil: Kenney modelleri pürüzsüz low-poly; oyun bugün 0.04'lük voksel ızgarada. Öneri: Kenney meshlerini doğrudan
   kullan (vokselleştirme detayı bozar), paleti colormap'ten birleştir. Bu, voksel model hatlarını (Kule Ocağı, rün
   fabrikası) model üretimi için emekliye ayırır.
2. Kule Ocağı (forge) bu karar netleşene kadar durduruldu. Gövde mantığı ve ortak derece seti kararı aynen taşındı.
3. Kar biyomu, uçan düşman ve mermi modelleri yalnızca öneri (`[YENİ]`).


## 1. Zemin karoları (19)

| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |
|---|---|---|---|---|---|
| **grass** ×2 | Temel zemin hücresi; kule kurulabilir. Harita + apron. | `tiles/grass(_b)` | TD:tile, NK:ground_grass | PF:block-grass-low, HX:grass | TD:tile tek parça; ton varyantı colormap'ten |
| **path_straight** ×2 | Düşman yolu, düz. Kule kurulamaz. | `tiles/path_straight(_b)` | TD:tile-straight, NK:ground_pathStraight | TD:tile-wide-straight | – |
| **path_straight_specks** | Düz yolun taşlı varyantı (%25). | `tiles/path_straight_specks` | NK:ground_pathRocks, TD:tile-dirt | NK:path_stone | – |
| **path_corner** ×2 | Yol dönüşü. | `tiles/path_corner` | TD:tile-corner-round, NK:ground_pathBend | TD:tile-corner-square, NK:ground_pathCorner | – |
| **path_t** | Yol T kavşağı (ana rota + giriş kolları). | `tiles/path_t` | TD:tile-split, NK:ground_pathSplit | TD:tile-wide-split | – |
| **path_cross** | Yol dört yol ağzı. | `tiles/path_cross` | TD:tile-crossing, NK:ground_pathCross | – | – |
| **path_end** | Yol ucu (rota başı). | `tiles/path_end` | TD:tile-end-round, NK:ground_pathEnd | TD:tile-end | – |
| **path_entry** `[YENİ]` | Dalga giriş noktası (world_rules entry): aktif girişi gösterir. | `(yok, yeni)` | TD:tile-spawn, TD:spawn-round | TD:tile-spawn-end-round, TD:spawn-square | Yol karosu + spawn halkası; aktif girişte parlayan halka |
| **river_straight** | Nehir, düz; geçilmez, kule kurulmaz. | `tiles/river_straight` | NK:ground_riverStraight, TD:tile-river-straight | – | – |
| **river_corner** | Nehir dönüşü. | `tiles/river_corner` | NK:ground_riverBend, TD:tile-river-corner | NK:ground_riverCorner | – |
| **river_end** | Nehir ucu (kaynak / göl ağzı). | `tiles/river_end` | NK:ground_riverEnd | NK:ground_riverEndClosed | – |
| **river_t_cross** ×2 | Nehir çatal/kavşak (v1 haritalar, ikinci nehir). | `tiles/river_t, river_cross` | NK:ground_riverSplit, NK:ground_riverCross | – | – |
| **bridge_crossing** ×2 | Yolun nehri geçtiği hücre. | `tiles/bridge_crossing(_posts)` | TD:tile-river-bridge, NK:bridge_wood | NK:bridge_stone, CA:bridge-straight, NK:bridge_woodRound | Nehir karosu + köprü; taş/ahşap iki varyant |
| **plateau_block** ×4 | Yükselti hücresi (level 1), kule kurulur, menzil bonusu. | `tiles/plateau_grass_l1` | NK:cliff_block_rock, NK:cliff_top_rock | PF:block-grass, TD:tile-hill, NK:platform_grass | Kenar-duyarlı set: iç, kenar, dış köşe, iç köşe |
| **plateau_edge_set** `[YENİ]` ×4 | Plato kenar/köşe parçaları (yeni: düz blok yerine kenarı okunur yamaç). | `(yok, yeni)` | NK:cliff_rock, NK:cliff_corner_rock, NK:cliff_cornerInner_rock, NK:cliff_half_rock | NK:cliff_cornerLarge_rock, NK:hanging_moss | Maske ile seçilir; hanging_moss ara ara yamaçta |
| **stairs** | Platoya çıkış merdiveni. | `tiles/stairs_stone` | NK:cliff_steps_rock, CA:stairs-stone | NK:cliff_stepsCorner_rock, FT:stairsStone, MD:stairs | – |
| **mountain** ×3 | Geçilmez dağ kümesi (3-7 küme). | `props/deco_rock_mountain_a/b` | NK:cliff_large_rock, TD:detail-rocks-large | NK:rock_tallA, NK:rock_tallE, CA:rocks-large, NK:cliff_blockSlope_rock | Hücre başına büyük kaya + yanına 1-2 rock_tall; zirvede kar yok |
| **waterfall** `[YENİ]` | Nehrin plato kenarından düştüğü yer / apron kenarı (yaratıcı). | `(yok, yeni)` | TD:tile-river-waterfall, NK:cliff_waterfall_rock | NK:cliff_waterfallTop_rock | İsteğe bağlı |
| **snow_biome** `[YENİ]` | İkinci biyom (kampanya ileri haritaları, öneri). | `(yok, yeni)` | TD:snow-tile, TD:snow-tile-straight, TD:snow-tile-river-straight, PF:block-snow | HO:snow-pile, HO:tree-snow-a, TD:snow-detail-rocks | TD kar seti birebir aynı karo listesini kapsıyor |

## 2. Dekorlar (23)

| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |
|---|---|---|---|---|---|
| **tree** ×6 | Orman + dağınık ağaç. Kullanıcı: kutu/küp ağaç, çam yok. | `props/deco_tree_box_*/cubes_*/round (x3 ton)` | NK:tree_blocks, NK:tree_default, NK:tree_oak, NK:tree_fat | NK:tree_blocks_dark, NK:tree_blocks_fall, NK:tree_default_dark, NK:tree_oak_fall, NK:tree_small, NK:tree_tall, NK:tree_plateau, NK:tree_simple | _dark = serin ton, _fall = sıcak ton (hazır!). Çam/koni yok |
| **forest_clump** `[YENİ]` ×2 | Sık orman hücresi (tek mesh, performans). | `(ağaç dağılımı)` | TD:tile-tree-quad, TD:tile-tree-double | TD:tile-tree | Hazır grup karoları; ağaç modeli NK ile değiştirilebilir |
| **bush** ×4 | Çalı (tek, küme, blok). | `props/deco_bush_*` | NK:plant_bush, NK:plant_bushLarge, FT:hedge | NK:plant_bushDetailed, NK:plant_bushSmall, FT:hedgeLarge, PF:hedge | FT:hedge = blok çalı |
| **grass_tuft** ×3 | Çim tutamı (detay katmanı, yoğun). | `props/deco_grass_tiny, deco_grass_cube` | NK:grass, NK:grass_large | NK:grass_leafs, SV:grass, PI:grass-plant | – |
| **flower** ×6 | Çiçek yamaları (sarı/beyaz/kırmızı/mor). | `props/deco_flower_*` | NK:flower_yellowA, NK:flower_redA, NK:flower_purpleA | NK:flower_yellowB, NK:flower_yellowC, NK:flower_redB, NK:flower_purpleB, PF:flowers, PF:flowers-tall | – |
| **clover** ×2 | Yonca / yer yaprağı. | `props/deco_flower_clover_*` | NK:plant_flatShort | NK:lily_small | Yaratıcı: nilüfer yaprağı çimde yonca olur |
| **reeds** ×2 | Nehir kıyısı sazlık. | `props/deco_reeds` | NK:plant_flatTall, NK:grass_leafsLarge | NK:crops_bambooStageA | Yaratıcı: bambu filizi = saz |
| **water_lily** `[YENİ]` ×2 | Nehir üstü nilüfer (yeni). | `(yok, yeni)` | NK:lily_large, NK:lily_small | – | – |
| **pebble** ×4 | Çakıl / küçük taş (yol kenarı, POI çevresi). | `props/deco_stone_cube, deco_stone_pair` | NK:stone_smallA, NK:stone_smallFlatA | NK:rock_smallA, NK:rock_smallFlatB, PF:stones, MD:stones | – |
| **rock** ×3 | Orta kaya blokları. | `props/deco_rock_block_a/b/c` | NK:rock_largeA, SV:rock-a | NK:rock_largeC, SV:rock-b, SV:rock-c, PI:rocks-a, MD:rocks | – |
| **boulder** ×2 | Büyük tek kaya. | `props/deco_boulder_large` | NK:rock_largeE, CA:rocks-large | NK:stone_largeB | – |
| **outcrop** ×2 | Kaya çıkıntısı / sivri kaya. | `props/deco_rock_outcrop` | NK:rock_tallB, NK:rock_tallF | NK:cliff_blockHalf_rock | – |
| **log** ×3 | Kütük / devrik ağaç. | `props/deco_log_short` | NK:log, NK:log_large | SV:tree-log, GY:trunk-long, NK:log_stack | – |
| **stump** `[YENİ]` ×2 | Kesik ağaç (yeni, orman kenarı). | `(yok, yeni)` | NK:stump_round, NK:stump_old | NK:stump_squareDetailed, SV:tree-trunk | – |
| **mushroom** `[YENİ]` ×2 | Mantar kümesi (orman içi, yeni). | `(yok, yeni)` | NK:mushroom_redGroup, NK:mushroom_tanGroup | NK:mushroom_redTall | – |
| **crate_barrel** ×3 | Sandık/fıçı (POI süsü). | `props/deco_crate` | SV:box, SV:barrel | RM:detail_crate, PI:crate, MD:barrel, SV:box-large | – |
| **fence** ×2 | Çit parçası. | `props/deco_fence` | NK:fence_simple, NK:fence_planks | SV:fence, GY:fence-damaged, NK:fence_corner | – |
| **marker_sign** ×2 | Ahşap işaret / tabela. | `props/deco_wood_marker` | SV:signpost-single, NK:sign | SV:signpost, PF:sign | – |
| **ruins** `[YENİ]` ×4 | Eski kalıntı (yeni: haritaya hikaye; rün temasına uygun). | `(yok, yeni)` | NK:statue_columnDamaged, NK:statue_block, GY:gravestone-broken | NK:statue_head, MA:column-damaged, RM:column_damaged, GY:pillar-small, NK:statue_obelisk | – |
| **mana_crystal** `[YENİ]` ×2 | Mana kristali kümesi (yeni: mana/taş ekonomisine görsel ipucu). | `(yok, yeni)` | TD:detail-crystal, TD:detail-crystal-large | SP:rock_crystals, SP:rock_crystalsLargeA | Kristal rengi colormap'ten mor/mavi |
| **dirt_patch** `[YENİ]` ×2 | Toprak yaması (çimi kırar). | `(yok, yeni)` | TD:detail-dirt, TD:detail-dirt-large | SV:patch-grass-large | – |
| **farm_patch** `[YENİ]` ×2 | Kabile yanında tarla (yeni). | `(yok, yeni)` | NK:crops_wheatStageB, NK:crops_dirtRow | NK:crops_cornStageC, NK:crop_pumpkin, GY:pumpkin | – |
| **debris** `[YENİ]` ×2 | Yıkıntı: kamp yıkılınca / savaş izi. | `(camp_collapse efekti)` | GY:debris-wood, GY:debris | CA:siege-catapult-demolished, GY:gravestone-debris | – |

## 3. Yapılar (23)

| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |
|---|---|---|---|---|---|
| **castle** | Oyuncunun kalesi: HP barı, dalga hedefi, kale tezgâhı. | `props/v2/castle2(+idle), units/castle` | CA:tower-square-base, CA:tower-square-mid-windows, CA:tower-square-top-roof-high, CA:wall, CA:wall-corner, CA:gate, CA:flag-banner-long | CA:tower-hexagon-base, CA:tower-hexagon-roof, HX:building-castle, CA:flag-wide | Merkez kule + 4 köşe kule + kısa duvarlar + yol tarafında kapı; idle: sallanan bayraklar |
| **castle_damage** `[YENİ]` ×2 | Kale HP aşamaları (yeni: %66/%33'te hasar). | `(yok, yeni)` | FT:wallBroken, GY:debris | CA:siege-ram-demolished | Kale parçalarına kırık duvar + yıkıntı eklenir |
| **runestone** | POI 1x1: rün taşı (ödül/keşif). | `props/v2/runestone2(+idle)` | NK:statue_obelisk, NK:stone_smallFlatA | GY:pillar-obelisk, NK:statue_block | Obelisk + ön yüzde rün glifi (2D Rune Pack) + idle: süzülen küçük kristal (TD:detail-crystal) |
| **altar** | POI 2x2: sunak (lütuf/lanet kararı). | `props/v2/altar2(+idle), poi_altar_pillar_a/b` | GY:altar-stone, GY:pillar-small, GY:candle-multiple | NK:statue_ring, GY:fire-basket, GY:altar-wood | Taş sunak + 2 sütun + mumlar; idle: sunak üstünde dönen halka (NK:statue_ring) |
| **cave** | POI 2x2: mağara (zindan/ödül). | `props/v2/cave2(+idle)` | NK:cliff_blockCave_rock | NK:cliff_cave_rock, GY:crypt-small-entrance, MD:gate, MD:wood-support | Kaya blok ağzı + girişte MD:wood-support kirişi; idle: ağızda nefes alan ışık |
| **caravan** | POI 2x1: kervan (ticaret). | `props/v2/caravan3, poi_caravan_wagon/cargo` | FT:cartHigh, PR:animal-horse, SV:box, SV:barrel | FT:cart, SV:bedroll-packed, PI:crate-bottles | Yaratıcı: prototip at arabayı çeker; yük = sandık+fıçı |
| **tribe** | POI 2x2: kabile (asker/katılım). | `props/v2/tribe3(+idle), poi_tribe_yurt/totem` | SV:tent-canvas, NK:campfire_logs, NK:statue_head | NK:tent_detailedClosed, PI:flag-pennant, SV:campfire-stand | Çadır + ateş + totem (NK:statue_head üst üste = totem, yaratıcı); idle: ateş |
| **seraph_standard** | Seraph sancağı (structures 'seraph'). | `props/poi_seraph_standard` | MK:banner-hanging-high, CA:flag-banner-long | FT:bannerRed, MA:banner | – |
| **camp_gate** | Düşman kampı kapısı (yol üstünde; şampiyon ölünce yıkılır). | `props/v2/camp4_gate` | CA:wall-narrow-gate, SV:fence-fortified | MD:gate, CA:metal-gate, SV:fence-doorway | – |
| **camp_wall** | Kamp çiti/palisat. | `props/v2/camp4_wall` | SV:fence-fortified | CA:wall-narrow-wood-fence, CA:wall-narrow-wood | – |
| **camp_barricade** | Kamp barikatı. | `props/v2/camp4_barricade` | GY:debris-wood, SV:fence-fortified | CA:siege-ram, SV:resource-planks | Yaratıcı: koçbaşı barikat olarak |
| **camp_tower** | Kamp gözcü kulesi. | `props/v2/camp4_tower` | PI:tower-watch | TD:wood-structure-high, SV:structure | – |
| **camp_tent** ×2 | Kamp çadırları (büyük/küçük). | `props/v2/camp4_tent_big/small` | SV:tent, SV:tent-canvas-half | NK:tent_detailedOpen, NK:tent_smallOpen | – |
| **camp_fire** | Kamp ateşi (+idle alev). | `props/v2/camp4_fire(+idle)` | SV:campfire-pit | NK:campfire_stones, GY:fire-basket | – |
| **camp_siege** `[YENİ]` ×2 | Kamp süsü: kuşatma makineleri (yeni; kamp tehdidi okunur). | `(yok, yeni)` | CA:siege-catapult, CA:siege-ballista | CA:siege-trebuchet, CA:siege-tower | Kamp yıkılınca *-demolished sürümü |
| **camp_flag** `[YENİ]` | Kamp/şampiyon sancağı (yeni). | `(yok, yeni)` | PI:flag-pirate-high | CA:flag-pennant, PI:flag-pirate | Yaratıcı: korsan bayrağı = düşman bayrağı (colormap ile renk) |
| **stall_base** | Tüccar tezgâhı ortak gövdesi. | `props/v2/stall_*` | FT:stall, FT:stallStool | FT:stallRed, FT:stallGreen, FT:stallBench | Her tüccar = tezgâh + kendi malları + satıcı figürü |
| **stall_castle** | Kale tezgâhı (castle_shelf: ortak gövde satışı). | `props/v2/stall_castle` | FT:stallRed, CA:flag | TD:tower-round-build-a | – |
| **stall_rune_trader** | Rün tüccarı. | `props/v2/stall_rune_trader` | FT:stallGreen, TD:detail-crystal, GY:candle | SP:rock_crystals | – |
| **stall_tower_architect** | Kule mimarı (gövde satar). | `props/v2/stall_tower_architect` | FT:stall, TD:tower-round-build-c, SV:workbench | SV:workbench-anvil, SV:tool-hammer | Yaratıcı: yarım kule iskeleti tezgâh yanında |
| **stall_relic_dealer** | Kalıntı tüccarı (eserler). | `props/v2/stall_relic_dealer` | FT:stall, GY:urn, GY:detail-chalice | PF:jewel, MA:trophy, PI:chest | – |
| **stall_gambler** | Kumarbaz (zar + paket bahsi). | `props/v2/stall_gambler` | FT:stallRed, PI:chest, PF:coin-gold | MD:coin, HO:present-a-cube | Yaratıcı: hediye kutusu = sürpriz paket |
| **merchant_npc** `[YENİ]` ×4 | Tezgâh başında satıcı figürü (yeni, idle animasyonlu). | `(yok, yeni)` | MC:character-male-c, MC:character-female-b | MC:character-male-e, MC:character-female-e | Animasyonlu rig: idle/interact |

## 4. Kuleler (32)

| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |
|---|---|---|---|---|---|
| **hunter** | Odak: aynı hedefe art arda vuruş güçlenir. | `units/bodies/hunter_g1-5 (+idle)` | TD:tower-round-bottom-a, TD:tower-round-middle-a, TD:tower-round-top-a, TD:weapon-ballista | CA:siege-ballista | Uzun yuvarlak kule + tepede dönen balista (idle: nişan alır) |
| **ricochet** | Sekme: her atış yeni hedeflere sıçrar. | `units/bodies/ricochet_g1-5 (+idle)` | TD:tower-square-bottom-b, TD:tower-square-middle-b, TD:weapon-cannon, MK:bump-a | PI:cannon | Kare kule + top; 4 yanda tampon (MK:bump) — sekmeyi anlatır |
| **prism** | Prizma: atış hedefler arasında bölünür. | `units/bodies/prism_g1-5 (+idle)` | TD:tower-round-bottom-c, TD:tower-round-crystals, SP:rock_crystalsLargeA | TD:detail-crystal-large | Kristal taç; idle: dönen kristal |
| **bell** | Çan: her N. atış yankılanır. | `units/bodies/bell_g1-5 (+idle)` | CA:tower-hexagon-base, CA:tower-hexagon-top-wood, GY:lantern-glass | FT:pillarWood, MD:wood-structure | Altıgen kule, açık ahşap tepe; içte sallanan çan (fener gövdesi çan olur, yaratıcı) |
| **piercer** | Delici: hizalı hedefleri deler. | `units/bodies/piercer_g1-5 (+idle)` | TD:tower-square-bottom-a, TD:tower-square-middle-c, MA:weapon-spear | TD:weapon-ammo-arrow | Kare kule + dört yana uzanan mızraklar |
| **marker** | İşaretçi: işaretli hedef tüm kulelerden fazla hasar alır. | `units/bodies/marker_g1-5 (+idle)` | CA:tower-square-base, CA:tower-square-mid-open, GY:lantern-candle | GY:lightpost-single | Açık kafes katında büyük fener (işaret ışığı) |
| **resonance** | Rezonans: yakındaki kuleler hızlanır. | `units/bodies/resonance_g1-5 (+idle)` | TD:tower-round-bottom-b, MK:support-four-middle, NK:statue_ring | MK:fan-four | Sütun + iki dönen halka (NK:statue_ring) |
| **harvest** | Hasat: menzilde ölen düşman ölüm dalgası saçar. | `units/bodies/harvest_g1-5 (+idle)` | CA:tower-base, FD:pot-stew, GY:candle-multiple | NK:pot_large, GY:urn | Alçak taş taban + kaynayan kazan (yaratıcı: yemek kazanı) |
| **trapper** | Tuzakçı: yol karolarına tuzak kurar. | `units/bodies/trapper_g1-5 (+idle)` | TD:wood-structure, MD:trap, PF:trap-spikes | PF:spike-block, TD:wood-structure-part | Ahşap iskele + diken çenesi; tuzak modeli yolda da kullanılır |
| **sentinel** | Nöbetçi: düşman kaleye yaklaştıkça hasar artar. | `units/bodies/sentinel_g1-5 (+idle)` | CA:tower-square-base-border, CA:tower-square-mid, CA:tower-square-top | RM:battlement, RM:tower_top | Kısa, kalın burç; mazgallı tepe |
| **rhythm** | Ritim: her 4. atış çarpan. | `units/bodies/rhythm_g1-5 (+idle)` | PI:tower-base, PI:tower-middle, TD:weapon-catapult | CA:siege-catapult | Mancınık başlı kule; idle: kol yaylanır |
| **current** | Akıntı: vurduğu karoda kısa yavaşlatma. | `units/bodies/current_g1-5 (+idle)` | FT:fountainRound, FT:fountainCenter, TD:tower-round-middle-c | FT:fountainRoundDetail | Yaratıcı: çeşme kademeleri = su kulesi |
| **disruptor** | Bozucu: iyileşmeyi keser, zırhı kırar. | `units/bodies/disruptor_g1-5 (+idle)` | TD:tower-square-bottom-c, NK:statue_obelisk, SP:machine_wireless | GY:pillar-obelisk | Kırık/süzülen obelisk parçaları; idle: parçalar ayrı döner |
| **executioner** | Cellat: %40 HP altı hedefe güçlü. | `units/bodies/executioner_g1-5 (+idle)` | CA:tower-square-base, CA:tower-square-mid-door, TD:weapon-turret | MA:weapon-sword, SV:tool-axe-upgraded | Ağır kare kule + tepede kılıç/balta bıçakları |
| **support_core** | Destek (daire r1.6, sürekli). | `units/bodies/support_core_g1-5 (+idle)` | TD:tower-round-base, TD:detail-crystal-large | NK:pot_large | Alçak taş beşik + çekirdek kristal |
| **support_horizon** | Destek (daire r4.0): geniş alan. | `units/bodies/support_horizon_g1-5 (+idle)` | NK:platform_stone, SP:satelliteDish_large | SP:satelliteDish | Çok geniş alçak disk + çanak (yaratıcı: uydu çanağı = ufuk) |
| **support_director** | Destek (koni r3.5): yöne bakar. | `units/bodies/support_director_g1-5 (+idle)` | CA:tower-base, SP:satelliteDish_detailed | TD:weapon-turret | Dönen yönlendirici çanak (idle: koni yönü) |
| **support_pulse** | Destek (daire r2.5, nabız saati). | `units/bodies/support_pulse_g1-5 (+idle)` | NK:statue_ring, NK:platform_stone | MK:support-color-four-bottom | İç içe halkalar; idle: halka yükselip iner |
| **support_resonator** | Destek (saldıran alanı, link r3). | `units/bodies/support_resonator_g1-5 (+idle)` | GY:pillar-square, SP:machine_wireless | SP:machine_wirelessCable | İki kalın sütun + anten |
| **support_annulus** | Destek (halka r1.5-3.2). | `units/bodies/support_annulus_g1-5 (+idle)` | NK:statue_ring, GY:border-pillar | GY:iron-fence-border-curve | Geniş halka mühür + çevre dikmeleri |
| **support_twins** | Destek (daire r3.5): ikiz. | `units/bodies/support_twins_g1-5 (+idle)` | GY:pillar-large, GY:lantern-glass | GY:lightpost-double | Birebir iki aynı kütle |
| **support_accumulator** | Destek (daire r2.5, birikim saati). | `units/bodies/support_accumulator_g1-5 (+idle)` | SP:machine_generator, SP:barrels | SP:machine_generatorLarge | Pil/jeneratör (yaratıcı: uzay jeneratörü = mana aküsü) |
| **support_crossing** | Destek (çakışma, en az 2). | `units/bodies/support_crossing_g1-5 (+idle)` | FT:fountainCornerInnerSquare, NK:path_stoneCircle | MK:cross | Artı biçimli alçak taban |
| **support_tracker** | Destek (daire r4.0): izleyici. | `units/bodies/support_tracker_g1-5 (+idle)` | TD:tower-round-base, SP:satelliteDish | SP:turret_single | Dönen büyük göz/çanak |
| **support_weaver** | Destek (graf, 4 bağ). | `units/bodies/support_weaver_g1-5 (+idle)` | GY:lightpost-all, NK:statue_column | MK:support-four-top | Dört kollu direk: bağ uçları |
| **support_sacrifice** | Destek (daire r3): kurban taşı. | `units/bodies/support_sacrifice_g1-5 (+idle)` | GY:altar-stone, NK:statue_block | GY:altar-wood | Basamaklı sunak monoliti |
| **support_threshold** | Destek (daire r2.8, eşik saati). | `units/bodies/support_threshold_g1-5 (+idle)` | CA:tower-square-arch, FT:wallArch | MD:gate | Alçak geniş dört yönlü kapı |
| **support_constellation** | Destek (üçgen, partner r6). | `units/bodies/support_constellation_g1-5 (+idle)` | NK:statue_obelisk, TD:detail-crystal | SP:rock_crystals | Üç süzülen yıldız kristali (idle: yörünge) |
| **grade_kit** ×4 | Ortak derece seti (kullanıcı kararı: derece silueti değiştirmez, her kulede aynı süs). | `forge KIT (G2-G5)` | NK:stone_smallFlatA, TD:detail-crystal, GY:candle, MA:trophy | CA:rocks-small, GY:lantern-candle, NK:statue_ring, PF:jewel | G2: yerde 4 taş · G3: köşegende süzülen 4 kristal · G4: 8 mum/taş halkası · G5: altın taç (trophy/jewel) |
| **tower_build_anim** `[YENİ]` | Kule kurulum aşaması (yeni: yerleştirince inşaat iskeleti). | `(yok, yeni)` | TD:tower-round-build-a, TD:tower-round-build-c, TD:tower-round-build-f | TD:tower-square-build-a | Kenney a→f inşaat sırası hazır |
| **tower_neutral** | Nötr/gövdesiz kule (rün yuvası). | `units/tower` | TD:tower-round-base, TD:tower-round-bottom-a | – | – |
| **projectiles** `[YENİ]` ×3 | Mermi modelleri (şu an VFX; isteğe bağlı). | `(vfx)` | TD:weapon-ammo-arrow, TD:weapon-ammo-cannonball, TD:weapon-ammo-boulder | PI:cannon-ball | – |

## 5. Düşmanlar ve çağrılar (15)

| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |
|---|---|---|---|---|---|
| **enemy_normal** | Normal: hp 1.15, hız 1.0, zırh 0.12. | `units/enemy_normal` | GY:character-skeleton | GY:character-zombie | Animasyon: walk, die |
| **enemy_fast** | Hızlı: hız 2.1, düşük hp. | `units/enemy_fast` | GY:character-ghost | PR:animal-dog | Animasyon: sprint; hayalet süzülür |
| **enemy_brute** | Kaba: hp 2.6, zırh 0.4, yavaş. | `units/enemy_brute` | MD:character-orc | PR:animal-bison | x1.4 ölçek; elde MA:weapon-sword (holding-right) |
| **enemy_shielded** | Kalkanlı. | `units/enemy_shielded` | MA:character-soldier, PR:weapon-shield | – | Kalkan sol ele (holding-left) |
| **enemy_mage** | Büyücü. | `units/enemy_mage` | GY:character-vampire, GY:lantern-candle | MD:character-human | Pelerinli figür + elde fener/mum (asa yok → fener) |
| **enemy_support** | Destekçi: periyodik iyileştirir/zırh verir (r2.5). | `units/enemy_support` | GY:character-digger | MC:character-female-d | Yaratıcı: mezarcı = ölüleri kaldıran şifacı; idle: interact |
| **enemy_boss** | Boss: hp 12, zırh 0.25. | `units/enemy_boss` | GY:character-zombie, MA:trophy | GY:character-vampire | x2.2 ölçek + kafada trophy taç (yaratıcı); kampın şampiyonu da aynı model + sancak |
| **enemy_camp_champion** `[YENİ]` | Kamp şampiyonu (ölmeden kamp yıkılmaz). | `(boss/brute ölçekli)` | MD:character-orc, PI:flag-pirate-pennant | – | Sırtta sancak |
| **enemy_flyer_ufo** `[YENİ]` | İsteğe bağlı: uçan düşman ailesi (gelecek). | `(yok)` | TD:enemy-ufo-a | TD:enemy-ufo-b, TD:enemy-ufo-beam | Tema uyumsuz (bilimkurgu) → yalnız ileride |
| **summon_golem** | Golem çağırma (taş rün). | `summons/golem` | MD:character-orc | NK:rock_largeD | Yaratıcı: ork rig'i colormap ile taş griye boyanır → yürüyen golem |
| **summon_bug** | Böcek (kovan rün). | `summons/bug` | FD:beet | PF:bomb | Kenney'de böcek yok → küçük özel model ya da yaratıcı ikame |
| **summon_hive** | Kovan. | `summons/hive` | FD:honey, SV:barrel | NK:pot_small | Yaratıcı: bal kavanozu = kovan |
| **summon_meteor** | Meteor kayası. | `summons/meteor_rock(_v2)` | SP:meteor_detailed | SP:meteor | – |
| **summon_lava_blob** | Lav damlası (zıplar). | `summons/lava_blob` | SP:meteor_half | FD:pudding | Kırmızı-turuncu colormap |
| **summon_volcano** | Yanardağ. | `summons/volcano` | NK:rock_tallJ, NK:campfire_stones | HX:stone-mountain | – |

## 6. Diğer (3)

| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |
|---|---|---|---|---|---|
| **rune_cube** ×70 | 14 rün x 5 derece (kullanıcı: aynı küp + renk + kalın ikon). | `runes/<rune>_g1-5` | PR:shape-cube-rounded | PR:figurine-cube | Küp + 2D 'Rune Pack' glifi; derece = boncuk |
| **placement_select** `[YENİ]` | Kule yerleştirme seçimi (çizgi ızgarası yok). | `(shader)` | TD:selection-a | TD:selection-b | – |
| **scout_wisp** | Keşif ruhu (probe). | `(vfx)` | GY:lantern-glass | HO:lantern | – |

Paket kısaltmaları: TD = Tower Defense Kit, CA = Castle Kit, GY = Graveyard Kit, NK = Nature Kit, FT = Fantasy Town Kit, SV = Survival Kit, MD = Mini Dungeon, HX = Hexagon Kit, PI = Pirate Kit, MA = Mini Arena, PF = Platformer Kit, PR = Prototype Kit, HO = Holiday Kit, SP = Space Kit, RM = Retro Medieval Kit, FD = Food Kit, MC = Mini Characters 1, MK = Marble Kit, NC = Nature Kit (Classic), SS = Space Station Kit
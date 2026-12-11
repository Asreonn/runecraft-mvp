#!/usr/bin/env python3
"""Kenney remake map (2026-11-25): every model the game needs -> the Kenney parts it is built from.

  python3 tools/kenney_inventory.py "<Kenney All-in-1 root>"   # once: production/kenney/inventory.json
  python3 production/kenney/build_map.py                        # validates refs, writes game_objects.json + the doc

User request (2026-11-25): rebuild all game models from the Kenney All-in-1 pack, from scratch (old models are NOT a
reference, only the game logic is); use parts creatively (a piece made for one thing may serve another). Order:
tiles -> decor -> structures -> towers -> enemies. Each ref is "<pack alias>:<model stem>" and must exist in the
inventory; the script fails on a typo. Nothing here touches assets/.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]

PACKS = {
    "TD": "Tower Defense Kit", "CA": "Castle Kit", "GY": "Graveyard Kit", "NK": "Nature Kit", "FT": "Fantasy Town Kit",
    "SV": "Survival Kit", "MD": "Mini Dungeon", "HX": "Hexagon Kit", "PI": "Pirate Kit", "MA": "Mini Arena",
    "PF": "Platformer Kit", "PR": "Prototype Kit", "HO": "Holiday Kit", "SP": "Space Kit", "RM": "Retro Medieval Kit",
    "FD": "Food Kit", "MC": "Mini Characters 1", "MK": "Marble Kit", "NC": "Nature Kit (Classic)", "SS": "Space Station Kit",
}

# (id, logic, current asset(s) being replaced, kenney parts, alternatives / creative uses, how to build)
T = "tiles"
D = "decor"
S = "structures"
W = "towers"
E = "enemies"
X = "other"

OBJECTS: list[dict] = []


def o(cat, oid, logic, now, parts, alt=(), build="", variants=1, new=False):
    OBJECTS.append({"cat": cat, "id": oid, "logic": logic, "replaces": now, "parts": list(parts), "alt": list(alt),
                    "build": build, "variants": variants, "new": new})


# ---------------------------------------------------------------- 1. TILES (one cell = 2x2 units; Kenney tile = 1 unit -> x2)
o(T, "grass", "Temel zemin hücresi; kule kurulabilir. Harita + apron.", "tiles/grass(_b)",
  ["TD:tile", "NK:ground_grass"], ["PF:block-grass-low", "HX:grass"], "TD:tile tek parça; ton varyantı colormap'ten", 2)
o(T, "path_straight", "Düşman yolu, düz. Kule kurulamaz.", "tiles/path_straight(_b)",
  ["TD:tile-straight", "NK:ground_pathStraight"], ["TD:tile-wide-straight"], "", 2)
o(T, "path_straight_specks", "Düz yolun taşlı varyantı (%25).", "tiles/path_straight_specks",
  ["NK:ground_pathRocks", "TD:tile-dirt"], ["NK:path_stone"], "", 1)
o(T, "path_corner", "Yol dönüşü.", "tiles/path_corner", ["TD:tile-corner-round", "NK:ground_pathBend"],
  ["TD:tile-corner-square", "NK:ground_pathCorner"], "", 2)
o(T, "path_t", "Yol T kavşağı (ana rota + giriş kolları).", "tiles/path_t", ["TD:tile-split", "NK:ground_pathSplit"],
  ["TD:tile-wide-split"], "", 1)
o(T, "path_cross", "Yol dört yol ağzı.", "tiles/path_cross", ["TD:tile-crossing", "NK:ground_pathCross"], [], "", 1)
o(T, "path_end", "Yol ucu (rota başı).", "tiles/path_end", ["TD:tile-end-round", "NK:ground_pathEnd"],
  ["TD:tile-end"], "", 1)
o(T, "path_entry", "Dalga giriş noktası (world_rules entry): aktif girişi gösterir.", "(yok, yeni)",
  ["TD:tile-spawn", "TD:spawn-round"], ["TD:tile-spawn-end-round", "TD:spawn-square"],
  "Yol karosu + spawn halkası; aktif girişte parlayan halka", 1, new=True)
o(T, "river_straight", "Nehir, düz; geçilmez, kule kurulmaz.", "tiles/river_straight",
  ["NK:ground_riverStraight", "TD:tile-river-straight"], [], "", 1)
o(T, "river_corner", "Nehir dönüşü.", "tiles/river_corner", ["NK:ground_riverBend", "TD:tile-river-corner"],
  ["NK:ground_riverCorner"], "", 1)
o(T, "river_end", "Nehir ucu (kaynak / göl ağzı).", "tiles/river_end", ["NK:ground_riverEnd"],
  ["NK:ground_riverEndClosed"], "", 1)
o(T, "river_t_cross", "Nehir çatal/kavşak (v1 haritalar, ikinci nehir).", "tiles/river_t, river_cross",
  ["NK:ground_riverSplit", "NK:ground_riverCross"], [], "", 2)
o(T, "bridge_crossing", "Yolun nehri geçtiği hücre.", "tiles/bridge_crossing(_posts)",
  ["TD:tile-river-bridge", "NK:bridge_wood"], ["NK:bridge_stone", "CA:bridge-straight", "NK:bridge_woodRound"],
  "Nehir karosu + köprü; taş/ahşap iki varyant", 2)
o(T, "plateau_block", "Yükselti hücresi (level 1), kule kurulur, menzil bonusu.", "tiles/plateau_grass_l1",
  ["NK:cliff_block_rock", "NK:cliff_top_rock"], ["PF:block-grass", "TD:tile-hill", "NK:platform_grass"],
  "Kenar-duyarlı set: iç, kenar, dış köşe, iç köşe", 4)
o(T, "plateau_edge_set", "Plato kenar/köşe parçaları (yeni: düz blok yerine kenarı okunur yamaç).", "(yok, yeni)",
  ["NK:cliff_rock", "NK:cliff_corner_rock", "NK:cliff_cornerInner_rock", "NK:cliff_half_rock"],
  ["NK:cliff_cornerLarge_rock", "NK:hanging_moss"], "Maske ile seçilir; hanging_moss ara ara yamaçta", 4, new=True)
o(T, "stairs", "Platoya çıkış merdiveni.", "tiles/stairs_stone",
  ["NK:cliff_steps_rock", "CA:stairs-stone"], ["NK:cliff_stepsCorner_rock", "FT:stairsStone", "MD:stairs"], "", 1)
o(T, "mountain", "Geçilmez dağ kümesi (3-7 küme).", "props/deco_rock_mountain_a/b",
  ["NK:cliff_large_rock", "TD:detail-rocks-large"], ["NK:rock_tallA", "NK:rock_tallE", "CA:rocks-large", "NK:cliff_blockSlope_rock"],
  "Hücre başına büyük kaya + yanına 1-2 rock_tall; zirvede kar yok", 3)
o(T, "waterfall", "Nehrin plato kenarından düştüğü yer / apron kenarı (yaratıcı).", "(yok, yeni)",
  ["TD:tile-river-waterfall", "NK:cliff_waterfall_rock"], ["NK:cliff_waterfallTop_rock"], "İsteğe bağlı", 1, new=True)
o(T, "snow_biome", "İkinci biyom (kampanya ileri haritaları, öneri).", "(yok, yeni)",
  ["TD:snow-tile", "TD:snow-tile-straight", "TD:snow-tile-river-straight", "PF:block-snow"],
  ["HO:snow-pile", "HO:tree-snow-a", "TD:snow-detail-rocks"], "TD kar seti birebir aynı karo listesini kapsıyor", 1, new=True)

# ---------------------------------------------------------------- 2. DECOR (view/prop layer; small decor clears when a tower is built)
o(D, "tree", "Orman + dağınık ağaç. Kullanıcı: kutu/küp ağaç, çam yok.", "props/deco_tree_box_*/cubes_*/round (x3 ton)",
  ["NK:tree_blocks", "NK:tree_default", "NK:tree_oak", "NK:tree_fat"],
  ["NK:tree_blocks_dark", "NK:tree_blocks_fall", "NK:tree_default_dark", "NK:tree_oak_fall", "NK:tree_small",
   "NK:tree_tall", "NK:tree_plateau", "NK:tree_simple"], "_dark = serin ton, _fall = sıcak ton (hazır!). Çam/koni yok", 6)
o(D, "forest_clump", "Sık orman hücresi (tek mesh, performans).", "(ağaç dağılımı)",
  ["TD:tile-tree-quad", "TD:tile-tree-double"], ["TD:tile-tree"], "Hazır grup karoları; ağaç modeli NK ile değiştirilebilir", 2, new=True)
o(D, "bush", "Çalı (tek, küme, blok).", "props/deco_bush_*",
  ["NK:plant_bush", "NK:plant_bushLarge", "FT:hedge"], ["NK:plant_bushDetailed", "NK:plant_bushSmall", "FT:hedgeLarge", "PF:hedge"],
  "FT:hedge = blok çalı", 4)
o(D, "grass_tuft", "Çim tutamı (detay katmanı, yoğun).", "props/deco_grass_tiny, deco_grass_cube",
  ["NK:grass", "NK:grass_large"], ["NK:grass_leafs", "SV:grass", "PI:grass-plant"], "", 3)
o(D, "flower", "Çiçek yamaları (sarı/beyaz/kırmızı/mor).", "props/deco_flower_*",
  ["NK:flower_yellowA", "NK:flower_redA", "NK:flower_purpleA"],
  ["NK:flower_yellowB", "NK:flower_yellowC", "NK:flower_redB", "NK:flower_purpleB", "PF:flowers", "PF:flowers-tall"], "", 6)
o(D, "clover", "Yonca / yer yaprağı.", "props/deco_flower_clover_*",
  ["NK:plant_flatShort"], ["NK:lily_small"], "Yaratıcı: nilüfer yaprağı çimde yonca olur", 2)
o(D, "reeds", "Nehir kıyısı sazlık.", "props/deco_reeds",
  ["NK:plant_flatTall", "NK:grass_leafsLarge"], ["NK:crops_bambooStageA"], "Yaratıcı: bambu filizi = saz", 2)
o(D, "water_lily", "Nehir üstü nilüfer (yeni).", "(yok, yeni)", ["NK:lily_large", "NK:lily_small"], [], "", 2, new=True)
o(D, "pebble", "Çakıl / küçük taş (yol kenarı, POI çevresi).", "props/deco_stone_cube, deco_stone_pair",
  ["NK:stone_smallA", "NK:stone_smallFlatA"], ["NK:rock_smallA", "NK:rock_smallFlatB", "PF:stones", "MD:stones"], "", 4)
o(D, "rock", "Orta kaya blokları.", "props/deco_rock_block_a/b/c",
  ["NK:rock_largeA", "SV:rock-a"], ["NK:rock_largeC", "SV:rock-b", "SV:rock-c", "PI:rocks-a", "MD:rocks"], "", 3)
o(D, "boulder", "Büyük tek kaya.", "props/deco_boulder_large", ["NK:rock_largeE", "CA:rocks-large"], ["NK:stone_largeB"], "", 2)
o(D, "outcrop", "Kaya çıkıntısı / sivri kaya.", "props/deco_rock_outcrop", ["NK:rock_tallB", "NK:rock_tallF"],
  ["NK:cliff_blockHalf_rock"], "", 2)
o(D, "log", "Kütük / devrik ağaç.", "props/deco_log_short", ["NK:log", "NK:log_large"],
  ["SV:tree-log", "GY:trunk-long", "NK:log_stack"], "", 3)
o(D, "stump", "Kesik ağaç (yeni, orman kenarı).", "(yok, yeni)", ["NK:stump_round", "NK:stump_old"],
  ["NK:stump_squareDetailed", "SV:tree-trunk"], "", 2, new=True)
o(D, "mushroom", "Mantar kümesi (orman içi, yeni).", "(yok, yeni)", ["NK:mushroom_redGroup", "NK:mushroom_tanGroup"],
  ["NK:mushroom_redTall"], "", 2, new=True)
o(D, "crate_barrel", "Sandık/fıçı (POI süsü).", "props/deco_crate", ["SV:box", "SV:barrel"],
  ["RM:detail_crate", "PI:crate", "MD:barrel", "SV:box-large"], "", 3)
o(D, "fence", "Çit parçası.", "props/deco_fence", ["NK:fence_simple", "NK:fence_planks"],
  ["SV:fence", "GY:fence-damaged", "NK:fence_corner"], "", 2)
o(D, "marker_sign", "Ahşap işaret / tabela.", "props/deco_wood_marker", ["SV:signpost-single", "NK:sign"], ["SV:signpost", "PF:sign"], "", 2)
o(D, "ruins", "Eski kalıntı (yeni: haritaya hikaye; rün temasına uygun).", "(yok, yeni)",
  ["NK:statue_columnDamaged", "NK:statue_block", "GY:gravestone-broken"],
  ["NK:statue_head", "MA:column-damaged", "RM:column_damaged", "GY:pillar-small", "NK:statue_obelisk"], "", 4, new=True)
o(D, "mana_crystal", "Mana kristali kümesi (yeni: mana/taş ekonomisine görsel ipucu).", "(yok, yeni)",
  ["TD:detail-crystal", "TD:detail-crystal-large"], ["SP:rock_crystals", "SP:rock_crystalsLargeA"],
  "Kristal rengi colormap'ten mor/mavi", 2, new=True)
o(D, "dirt_patch", "Toprak yaması (çimi kırar).", "(yok, yeni)", ["TD:detail-dirt", "TD:detail-dirt-large"],
  ["SV:patch-grass-large"], "", 2, new=True)
o(D, "farm_patch", "Kabile yanında tarla (yeni).", "(yok, yeni)", ["NK:crops_wheatStageB", "NK:crops_dirtRow"],
  ["NK:crops_cornStageC", "NK:crop_pumpkin", "GY:pumpkin"], "", 2, new=True)
o(D, "debris", "Yıkıntı: kamp yıkılınca / savaş izi.", "(camp_collapse efekti)",
  ["GY:debris-wood", "GY:debris"], ["CA:siege-catapult-demolished", "GY:gravestone-debris"], "", 2, new=True)

# ---------------------------------------------------------------- 3. STRUCTURES
o(S, "castle", "Oyuncunun kalesi: HP barı, dalga hedefi, kale tezgâhı.", "props/v2/castle2(+idle), units/castle",
  ["CA:tower-square-base", "CA:tower-square-mid-windows", "CA:tower-square-top-roof-high", "CA:wall", "CA:wall-corner",
   "CA:gate", "CA:flag-banner-long"],
  ["CA:tower-hexagon-base", "CA:tower-hexagon-roof", "HX:building-castle", "CA:flag-wide"],
  "Merkez kule + 4 köşe kule + kısa duvarlar + yol tarafında kapı; idle: sallanan bayraklar", 1)
o(S, "castle_damage", "Kale HP aşamaları (yeni: %66/%33'te hasar).", "(yok, yeni)",
  ["FT:wallBroken", "GY:debris"], ["CA:siege-ram-demolished"], "Kale parçalarına kırık duvar + yıkıntı eklenir", 2, new=True)
o(S, "runestone", "POI 1x1: rün taşı (ödül/keşif).", "props/v2/runestone2(+idle)",
  ["NK:statue_obelisk", "NK:stone_smallFlatA"], ["GY:pillar-obelisk", "NK:statue_block"],
  "Obelisk + ön yüzde rün glifi (2D Rune Pack) + idle: süzülen küçük kristal (TD:detail-crystal)", 1)
o(S, "altar", "POI 2x2: sunak (lütuf/lanet kararı).", "props/v2/altar2(+idle), poi_altar_pillar_a/b",
  ["GY:altar-stone", "GY:pillar-small", "GY:candle-multiple"], ["NK:statue_ring", "GY:fire-basket", "GY:altar-wood"],
  "Taş sunak + 2 sütun + mumlar; idle: sunak üstünde dönen halka (NK:statue_ring)", 1)
o(S, "cave", "POI 2x2: mağara (zindan/ödül).", "props/v2/cave2(+idle)",
  ["NK:cliff_blockCave_rock"], ["NK:cliff_cave_rock", "GY:crypt-small-entrance", "MD:gate", "MD:wood-support"],
  "Kaya blok ağzı + girişte MD:wood-support kirişi; idle: ağızda nefes alan ışık", 1)
o(S, "caravan", "POI 2x1: kervan (ticaret).", "props/v2/caravan3, poi_caravan_wagon/cargo",
  ["FT:cartHigh", "PR:animal-horse", "SV:box", "SV:barrel"], ["FT:cart", "SV:bedroll-packed", "PI:crate-bottles"],
  "Yaratıcı: prototip at arabayı çeker; yük = sandık+fıçı", 1)
o(S, "tribe", "POI 2x2: kabile (asker/katılım).", "props/v2/tribe3(+idle), poi_tribe_yurt/totem",
  ["SV:tent-canvas", "NK:campfire_logs", "NK:statue_head"], ["NK:tent_detailedClosed", "PI:flag-pennant", "SV:campfire-stand"],
  "Çadır + ateş + totem (NK:statue_head üst üste = totem, yaratıcı); idle: ateş", 1)
o(S, "seraph_standard", "Seraph sancağı (structures 'seraph').", "props/poi_seraph_standard",
  ["MK:banner-hanging-high", "CA:flag-banner-long"], ["FT:bannerRed", "MA:banner"], "", 1)
o(S, "camp_gate", "Düşman kampı kapısı (yol üstünde; şampiyon ölünce yıkılır).", "props/v2/camp4_gate",
  ["CA:wall-narrow-gate", "SV:fence-fortified"], ["MD:gate", "CA:metal-gate", "SV:fence-doorway"], "", 1)
o(S, "camp_wall", "Kamp çiti/palisat.", "props/v2/camp4_wall", ["SV:fence-fortified"], ["CA:wall-narrow-wood-fence", "CA:wall-narrow-wood"], "", 1)
o(S, "camp_barricade", "Kamp barikatı.", "props/v2/camp4_barricade", ["GY:debris-wood", "SV:fence-fortified"],
  ["CA:siege-ram", "SV:resource-planks"], "Yaratıcı: koçbaşı barikat olarak", 1)
o(S, "camp_tower", "Kamp gözcü kulesi.", "props/v2/camp4_tower", ["PI:tower-watch"], ["TD:wood-structure-high", "SV:structure"], "", 1)
o(S, "camp_tent", "Kamp çadırları (büyük/küçük).", "props/v2/camp4_tent_big/small",
  ["SV:tent", "SV:tent-canvas-half"], ["NK:tent_detailedOpen", "NK:tent_smallOpen"], "", 2)
o(S, "camp_fire", "Kamp ateşi (+idle alev).", "props/v2/camp4_fire(+idle)", ["SV:campfire-pit"], ["NK:campfire_stones", "GY:fire-basket"], "", 1)
o(S, "camp_siege", "Kamp süsü: kuşatma makineleri (yeni; kamp tehdidi okunur).", "(yok, yeni)",
  ["CA:siege-catapult", "CA:siege-ballista"], ["CA:siege-trebuchet", "CA:siege-tower"], "Kamp yıkılınca *-demolished sürümü", 2, new=True)
o(S, "camp_flag", "Kamp/şampiyon sancağı (yeni).", "(yok, yeni)", ["PI:flag-pirate-high"], ["CA:flag-pennant", "PI:flag-pirate"],
  "Yaratıcı: korsan bayrağı = düşman bayrağı (colormap ile renk)", 1, new=True)
o(S, "stall_base", "Tüccar tezgâhı ortak gövdesi.", "props/v2/stall_*",
  ["FT:stall", "FT:stallStool"], ["FT:stallRed", "FT:stallGreen", "FT:stallBench"], "Her tüccar = tezgâh + kendi malları + satıcı figürü", 1)
o(S, "stall_castle", "Kale tezgâhı (castle_shelf: ortak gövde satışı).", "props/v2/stall_castle",
  ["FT:stallRed", "CA:flag"], ["TD:tower-round-build-a"], "", 1)
o(S, "stall_rune_trader", "Rün tüccarı.", "props/v2/stall_rune_trader", ["FT:stallGreen", "TD:detail-crystal", "GY:candle"],
  ["SP:rock_crystals"], "", 1)
o(S, "stall_tower_architect", "Kule mimarı (gövde satar).", "props/v2/stall_tower_architect",
  ["FT:stall", "TD:tower-round-build-c", "SV:workbench"], ["SV:workbench-anvil", "SV:tool-hammer"],
  "Yaratıcı: yarım kule iskeleti tezgâh yanında", 1)
o(S, "stall_relic_dealer", "Kalıntı tüccarı (eserler).", "props/v2/stall_relic_dealer",
  ["FT:stall", "GY:urn", "GY:detail-chalice"], ["PF:jewel", "MA:trophy", "PI:chest"], "", 1)
o(S, "stall_gambler", "Kumarbaz (zar + paket bahsi).", "props/v2/stall_gambler", ["FT:stallRed", "PI:chest", "PF:coin-gold"],
  ["MD:coin", "HO:present-a-cube"], "Yaratıcı: hediye kutusu = sürpriz paket", 1)
o(S, "merchant_npc", "Tezgâh başında satıcı figürü (yeni, idle animasyonlu).", "(yok, yeni)",
  ["MC:character-male-c", "MC:character-female-b"], ["MC:character-male-e", "MC:character-female-e"], "Animasyonlu rig: idle/interact", 4, new=True)

# ---------------------------------------------------------------- 4. TOWERS (28 bodies; one form each + the shared grade kit)
KIT = ("Ortak modüler kule seti: alt (bottom) + gövde (middle) + üst (top/roof) + baş (silah/kristal/yayıcı) + tek idle parça. "
       "Attacker uzun (3-4 kat), Supporter alçak-geniş (1-2 kat + geniş taban). Dereceler gövdeyi değiştirmez: ortak derece seti.")
BODIES = [
    # id, mechanic (logic), parts, alt, build
    ("hunter", "Odak: aynı hedefe art arda vuruş güçlenir.", ["TD:tower-round-bottom-a", "TD:tower-round-middle-a", "TD:tower-round-top-a", "TD:weapon-ballista"],
     ["CA:siege-ballista"], "Uzun yuvarlak kule + tepede dönen balista (idle: nişan alır)"),
    ("ricochet", "Sekme: her atış yeni hedeflere sıçrar.", ["TD:tower-square-bottom-b", "TD:tower-square-middle-b", "TD:weapon-cannon", "MK:bump-a"],
     ["PI:cannon"], "Kare kule + top; 4 yanda tampon (MK:bump) — sekmeyi anlatır"),
    ("prism", "Prizma: atış hedefler arasında bölünür.", ["TD:tower-round-bottom-c", "TD:tower-round-crystals", "SP:rock_crystalsLargeA"],
     ["TD:detail-crystal-large"], "Kristal taç; idle: dönen kristal"),
    ("bell", "Çan: her N. atış yankılanır.", ["CA:tower-hexagon-base", "CA:tower-hexagon-top-wood", "GY:lantern-glass"],
     ["FT:pillarWood", "MD:wood-structure"], "Altıgen kule, açık ahşap tepe; içte sallanan çan (fener gövdesi çan olur, yaratıcı)"),
    ("piercer", "Delici: hizalı hedefleri deler.", ["TD:tower-square-bottom-a", "TD:tower-square-middle-c", "MA:weapon-spear"],
     ["TD:weapon-ammo-arrow"], "Kare kule + dört yana uzanan mızraklar"),
    ("marker", "İşaretçi: işaretli hedef tüm kulelerden fazla hasar alır.", ["CA:tower-square-base", "CA:tower-square-mid-open", "GY:lantern-candle"],
     ["GY:lightpost-single"], "Açık kafes katında büyük fener (işaret ışığı)"),
    ("resonance", "Rezonans: yakındaki kuleler hızlanır.", ["TD:tower-round-bottom-b", "MK:support-four-middle", "NK:statue_ring"],
     ["MK:fan-four"], "Sütun + iki dönen halka (NK:statue_ring)"),
    ("harvest", "Hasat: menzilde ölen düşman ölüm dalgası saçar.", ["CA:tower-base", "FD:pot-stew", "GY:candle-multiple"],
     ["NK:pot_large", "GY:urn"], "Alçak taş taban + kaynayan kazan (yaratıcı: yemek kazanı)"),
    ("trapper", "Tuzakçı: yol karolarına tuzak kurar.", ["TD:wood-structure", "MD:trap", "PF:trap-spikes"],
     ["PF:spike-block", "TD:wood-structure-part"], "Ahşap iskele + diken çenesi; tuzak modeli yolda da kullanılır"),
    ("sentinel", "Nöbetçi: düşman kaleye yaklaştıkça hasar artar.", ["CA:tower-square-base-border", "CA:tower-square-mid", "CA:tower-square-top"],
     ["RM:battlement", "RM:tower_top"], "Kısa, kalın burç; mazgallı tepe"),
    ("rhythm", "Ritim: her 4. atış çarpan.", ["PI:tower-base", "PI:tower-middle", "TD:weapon-catapult"],
     ["CA:siege-catapult"], "Mancınık başlı kule; idle: kol yaylanır"),
    ("current", "Akıntı: vurduğu karoda kısa yavaşlatma.", ["FT:fountainRound", "FT:fountainCenter", "TD:tower-round-middle-c"],
     ["FT:fountainRoundDetail"], "Yaratıcı: çeşme kademeleri = su kulesi"),
    ("disruptor", "Bozucu: iyileşmeyi keser, zırhı kırar.", ["TD:tower-square-bottom-c", "NK:statue_obelisk", "SP:machine_wireless"],
     ["GY:pillar-obelisk"], "Kırık/süzülen obelisk parçaları; idle: parçalar ayrı döner"),
    ("executioner", "Cellat: %40 HP altı hedefe güçlü.", ["CA:tower-square-base", "CA:tower-square-mid-door", "TD:weapon-turret"],
     ["MA:weapon-sword", "SV:tool-axe-upgraded"], "Ağır kare kule + tepede kılıç/balta bıçakları"),
    ("support_core", "Destek (daire r1.6, sürekli).", ["TD:tower-round-base", "TD:detail-crystal-large"], ["NK:pot_large"],
     "Alçak taş beşik + çekirdek kristal"),
    ("support_horizon", "Destek (daire r4.0): geniş alan.", ["NK:platform_stone", "SP:satelliteDish_large"], ["SP:satelliteDish"],
     "Çok geniş alçak disk + çanak (yaratıcı: uydu çanağı = ufuk)"),
    ("support_director", "Destek (koni r3.5): yöne bakar.", ["CA:tower-base", "SP:satelliteDish_detailed"], ["TD:weapon-turret"],
     "Dönen yönlendirici çanak (idle: koni yönü)"),
    ("support_pulse", "Destek (daire r2.5, nabız saati).", ["NK:statue_ring", "NK:platform_stone"], ["MK:support-color-four-bottom"],
     "İç içe halkalar; idle: halka yükselip iner"),
    ("support_resonator", "Destek (saldıran alanı, link r3).", ["GY:pillar-square", "SP:machine_wireless"], ["SP:machine_wirelessCable"],
     "İki kalın sütun + anten"),
    ("support_annulus", "Destek (halka r1.5-3.2).", ["NK:statue_ring", "GY:border-pillar"], ["GY:iron-fence-border-curve"],
     "Geniş halka mühür + çevre dikmeleri"),
    ("support_twins", "Destek (daire r3.5): ikiz.", ["GY:pillar-large", "GY:lantern-glass"], ["GY:lightpost-double"],
     "Birebir iki aynı kütle"),
    ("support_accumulator", "Destek (daire r2.5, birikim saati).", ["SP:machine_generator", "SP:barrels"], ["SP:machine_generatorLarge"],
     "Pil/jeneratör (yaratıcı: uzay jeneratörü = mana aküsü)"),
    ("support_crossing", "Destek (çakışma, en az 2).", ["FT:fountainCornerInnerSquare", "NK:path_stoneCircle"], ["MK:cross"],
     "Artı biçimli alçak taban"),
    ("support_tracker", "Destek (daire r4.0): izleyici.", ["TD:tower-round-base", "SP:satelliteDish"], ["SP:turret_single"],
     "Dönen büyük göz/çanak"),
    ("support_weaver", "Destek (graf, 4 bağ).", ["GY:lightpost-all", "NK:statue_column"], ["MK:support-four-top"],
     "Dört kollu direk: bağ uçları"),
    ("support_sacrifice", "Destek (daire r3): kurban taşı.", ["GY:altar-stone", "NK:statue_block"], ["GY:altar-wood"],
     "Basamaklı sunak monoliti"),
    ("support_threshold", "Destek (daire r2.8, eşik saati).", ["CA:tower-square-arch", "FT:wallArch"], ["MD:gate"],
     "Alçak geniş dört yönlü kapı"),
    ("support_constellation", "Destek (üçgen, partner r6).", ["NK:statue_obelisk", "TD:detail-crystal"], ["SP:rock_crystals"],
     "Üç süzülen yıldız kristali (idle: yörünge)"),
]
for bid, mech, parts, alt, build in BODIES:
    o(W, bid, mech, f"units/bodies/{bid}_g1-5 (+idle)", parts, alt, build, 1)
o(W, "grade_kit", "Ortak derece seti (kullanıcı kararı: derece silueti değiştirmez, her kulede aynı süs).", "forge KIT (G2-G5)",
  ["NK:stone_smallFlatA", "TD:detail-crystal", "GY:candle", "MA:trophy"],
  ["CA:rocks-small", "GY:lantern-candle", "NK:statue_ring", "PF:jewel"],
  "G2: yerde 4 taş · G3: köşegende süzülen 4 kristal · G4: 8 mum/taş halkası · G5: altın taç (trophy/jewel)", 4)
o(W, "tower_build_anim", "Kule kurulum aşaması (yeni: yerleştirince inşaat iskeleti).", "(yok, yeni)",
  ["TD:tower-round-build-a", "TD:tower-round-build-c", "TD:tower-round-build-f"], ["TD:tower-square-build-a"],
  "Kenney a→f inşaat sırası hazır", 1, new=True)
o(W, "tower_neutral", "Nötr/gövdesiz kule (rün yuvası).", "units/tower", ["TD:tower-round-base", "TD:tower-round-bottom-a"], [], "", 1)
o(W, "projectiles", "Mermi modelleri (şu an VFX; isteğe bağlı).", "(vfx)",
  ["TD:weapon-ammo-arrow", "TD:weapon-ammo-cannonball", "TD:weapon-ammo-boulder"], ["PI:cannon-ball"], "", 3, new=True)

# ---------------------------------------------------------------- 5. ENEMIES (Kenney mini rig: 25 animations incl. walk/sprint/die/attack)
o(E, "enemy_normal", "Normal: hp 1.15, hız 1.0, zırh 0.12.", "units/enemy_normal", ["GY:character-skeleton"], ["GY:character-zombie"],
  "Animasyon: walk, die", 1)
o(E, "enemy_fast", "Hızlı: hız 2.1, düşük hp.", "units/enemy_fast", ["GY:character-ghost"], ["PR:animal-dog"],
  "Animasyon: sprint; hayalet süzülür", 1)
o(E, "enemy_brute", "Kaba: hp 2.6, zırh 0.4, yavaş.", "units/enemy_brute", ["MD:character-orc"], ["PR:animal-bison"],
  "x1.4 ölçek; elde MA:weapon-sword (holding-right)", 1)
o(E, "enemy_shielded", "Kalkanlı.", "units/enemy_shielded", ["MA:character-soldier", "PR:weapon-shield"], [],
  "Kalkan sol ele (holding-left)", 1)
o(E, "enemy_mage", "Büyücü.", "units/enemy_mage", ["GY:character-vampire", "GY:lantern-candle"], ["MD:character-human"],
  "Pelerinli figür + elde fener/mum (asa yok → fener)", 1)
o(E, "enemy_support", "Destekçi: periyodik iyileştirir/zırh verir (r2.5).", "units/enemy_support", ["GY:character-digger"],
  ["MC:character-female-d"], "Yaratıcı: mezarcı = ölüleri kaldıran şifacı; idle: interact", 1)
o(E, "enemy_boss", "Boss: hp 12, zırh 0.25.", "units/enemy_boss", ["GY:character-zombie", "MA:trophy"], ["GY:character-vampire"],
  "x2.2 ölçek + kafada trophy taç (yaratıcı); kampın şampiyonu da aynı model + sancak", 1)
o(E, "enemy_camp_champion", "Kamp şampiyonu (ölmeden kamp yıkılmaz).", "(boss/brute ölçekli)",
  ["MD:character-orc", "PI:flag-pirate-pennant"], [], "Sırtta sancak", 1, new=True)
o(E, "enemy_flyer_ufo", "İsteğe bağlı: uçan düşman ailesi (gelecek).", "(yok)", ["TD:enemy-ufo-a"], ["TD:enemy-ufo-b", "TD:enemy-ufo-beam"],
  "Tema uyumsuz (bilimkurgu) → yalnız ileride", 1, new=True)
# summons (player-side units from runes)
o(E, "summon_golem", "Golem çağırma (taş rün).", "summons/golem", ["MD:character-orc"], ["NK:rock_largeD"],
  "Yaratıcı: ork rig'i colormap ile taş griye boyanır → yürüyen golem", 1)
o(E, "summon_bug", "Böcek (kovan rün).", "summons/bug", ["FD:beet"], ["PF:bomb"], "Kenney'de böcek yok → küçük özel model ya da yaratıcı ikame", 1)
o(E, "summon_hive", "Kovan.", "summons/hive", ["FD:honey", "SV:barrel"], ["NK:pot_small"], "Yaratıcı: bal kavanozu = kovan", 1)
o(E, "summon_meteor", "Meteor kayası.", "summons/meteor_rock(_v2)", ["SP:meteor_detailed"], ["SP:meteor"], "", 1)
o(E, "summon_lava_blob", "Lav damlası (zıplar).", "summons/lava_blob", ["SP:meteor_half"], ["FD:pudding"], "Kırmızı-turuncu colormap", 1)
o(E, "summon_volcano", "Yanardağ.", "summons/volcano", ["NK:rock_tallJ", "NK:campfire_stones"], ["HX:stone-mountain"], "", 1)

# ---------------------------------------------------------------- 6. OTHER
o(X, "rune_cube", "14 rün x 5 derece (kullanıcı: aynı küp + renk + kalın ikon).", "runes/<rune>_g1-5",
  ["PR:shape-cube-rounded"], ["PR:figurine-cube"], "Küp + 2D 'Rune Pack' glifi; derece = boncuk", 70)
o(X, "placement_select", "Kule yerleştirme seçimi (çizgi ızgarası yok).", "(shader)", ["TD:selection-a"], ["TD:selection-b"], "", 1, new=True)
o(X, "scout_wisp", "Keşif ruhu (probe).", "(vfx)", ["GY:lantern-glass"], ["HO:lantern"], "", 1)


def main() -> None:
    inv = json.loads((HERE / "inventory.json").read_text())["packs"]
    bad = []
    for ob in OBJECTS:
        for ref in ob["parts"] + ob["alt"]:
            a, m = ref.split(":", 1)
            if a not in PACKS or m not in inv[PACKS[a]]["models"]:
                bad.append(f"{ob['id']}: {ref}")
    if bad:
        sys.exit("unknown refs:\n" + "\n".join(bad))
    ids = [ob["id"] for ob in OBJECTS]
    assert len(ids) == len(set(ids)), "duplicate ids"
    used = sorted({r for ob in OBJECTS for r in ob["parts"] + ob["alt"]})
    out = {"date": "2026-11-25", "packs": PACKS, "objects": OBJECTS,
           "used_parts": {r: inv[PACKS[r.split(':')[0]]]["models"][r.split(':', 1)[1]] for r in used}}
    (HERE / "game_objects.json").write_text(json.dumps(out, indent=1, ensure_ascii=False))
    by = {}
    for ob in OBJECTS:
        by.setdefault(ob["cat"], []).append(ob)
    print({k: len(v) for k, v in by.items()}, "objects:", len(OBJECTS), "parts used:", len(used),
          "packs used:", sorted({r.split(':')[0] for r in used}))


if __name__ == "__main__":
    main()


CAT_TR = {"tiles": "1. Zemin karoları", "decor": "2. Dekorlar", "structures": "3. Yapılar",
          "towers": "4. Kuleler", "enemies": "5. Düşmanlar ve çağrılar", "other": "6. Diğer"}
HEAD = """# Kenney ile yeniden yapım: oyun nesneleri ve eşleme

Kullanıcı isteği (2026-11-25): bütün oyun modelleri Kenney All-in-1 paketinden sıfırdan yeniden yapılacak. Eski modeller
referans değil; yalnız oyun mantığı esas. Parçalar yaratıcı kullanılabilir: bir şey için yapılmış parça başka bir şeyde
kullanılabilir. Sıra: zemin → dekor → yapılar → kuleler → düşmanlar.

Kaynak: `{source}` (CC0, 48 3D paket, 4.770 model; envanter `production/kenney/inventory.json`).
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

"""


def write_doc(out: dict, inv_source: str) -> None:
    lines = [HEAD.format(source=inv_source)]
    by = {}
    for ob in out["objects"]:
        by.setdefault(ob["cat"], []).append(ob)
    for cat, obs in by.items():
        lines.append(f"## {CAT_TR[cat]} ({len(obs)})\n")
        lines.append("| Nesne | Oyun mantığı | Yerine geçtiği | Kenney parçaları | Alternatif / yaratıcı | Kurulum |")
        lines.append("|---|---|---|---|---|---|")
        for ob in obs:
            name = f"**{ob['id']}**" + (" `[YENİ]`" if ob["new"] else "") + (f" ×{ob['variants']}" if ob["variants"] > 1 else "")
            lines.append(f"| {name} | {ob['logic']} | `{ob['replaces']}` | {', '.join(ob['parts'])} | "
                         f"{', '.join(ob['alt']) or '–'} | {ob['build'] or '–'} |")
        lines.append("")
    lines.append("Paket kısaltmaları: " + ", ".join(f"{k} = {v}" for k, v in out["packs"].items()) + "\n")
    (PROJECT / "docs/design/KENNEY_REMAKE_MAP.md").write_text("\n".join(lines))


if __name__ == "__main__":
    data = json.loads((HERE / "game_objects.json").read_text())
    write_doc(data, json.loads((HERE / "inventory.json").read_text())["source"])
    print("doc written")

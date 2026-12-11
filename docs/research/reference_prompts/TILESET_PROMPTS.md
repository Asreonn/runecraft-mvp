# RuneCraft — tileset ve dekorasyon referans istemleri

Hazırlayan: Claude, 9 Aralık 2026. Kullanıcının isteği: "tileset dekorasyonları, path, nehir, her biyom için ağaçlar,
taşlar vs. için de referans üretme istemi ver".

**Nasıl kullanılır**
- Her biyom için iki sayfa üret: **A = zemin karoları** (çim, yol, nehir, köprü, merdiven, yayla), **B = süsler**
  (ağaç, taş, çalı, çiçek...).
- Yapı sayfalarında olduğu gibi her sayfanın başına **ORTAK STİL** bloğunu ekle.
- Nesneleri listedeki sırayla, satır satır ızgara halinde iste. Böylece her parçayı otomatik keserim.
- Sayfaları `production/references/tiles/<biyom>_A.png` ve `<biyom>_B.png` olarak kaydet. Biyomlar: `meadow`,
  `mountain`, `glacier`, `canyon`, `volcanic`.

## ORTAK STİL (her sayfanın başına)

```
Sprite sheet of isometric voxel game assets on a plain flat light-grey background, laid out in a clean grid with
generous empty space between items, no text, no labels. Camera: orthographic, 45-degree pitch, diagonal 45-degree yaw.
Style: chunky voxel art of a cosy, bright fantasy tower-defence game; large clean cube blocks, few big readable shapes,
flat colour blocks with soft baked light and gentle ambient occlusion, crisp silhouettes, lively saturated colours.
No thin poles, no stripes, no tiny noisy detail, no realistic textures, no outlines. Trees are made of stacked boxes
and cubes (box canopies), never cones or round blobs.
```

## Karo kuralları (A sayfalarının hepsine ekle)

```
Every ground tile is the SAME square size: a flat square slab exactly one tile wide and four voxels thick, seen from
the same corner, with its side faces showing a thin band of soil/rock under the top surface. Tiles must tile
seamlessly: path and river edges meet the tile borders exactly in the middle of the edge, one third of the tile wide.
```

---

## 1. Çayır (meadow) — varsayılan biyom

**meadow_A (zemin)**
```
Grid, 4 columns: (row 1) plain grass tile, grass tile with tiny speckles of clover, straight dirt path tile,
dirt path corner tile; (row 2) dirt path T-junction, dirt path crossroads, dirt path dead-end, straight river tile
(bright blue cartoon water with a lighter foam edge and soft sandy banks); (row 3) river corner, river T-junction,
river crossroads, river end (a small spring); (row 4) wooden plank bridge over the river tile, chunky stone stairs
going up one level, a raised grass plateau block one level high with rocky cliff sides, a grass tile with a pond.
Palette: fresh green grass, warm beige-brown packed-dirt path with a few pebbles, bright cyan-blue water.
```

**meadow_B (süs)**
```
Grid, 5 columns: (row 1) big box tree (stacked green box canopy on a chunky brown trunk), tall box tree, small box tree,
round-ish tree made of several cubes, tree leaning to one side; (row 2) the same five trees in a warm autumn variant
(orange and yellow canopies); (row 3) the same five trees in a cool variant (blue-green canopies); (row 4) single bush,
bush cluster, stacked bush, large boulder, rock outcrop; (row 5) three small rock blocks of different shapes, a pair of
stones, a single stone cube, a short fallen log; (row 6) tufts of tiny grass, reeds by the water, single flower,
flower pair, clover patches (red, blue, white), tiny yellow and white flowers; (row 7) wooden fence segment, wooden
crate, wooden trail marker post.
```

## 2. Dağ (mountain)

**mountain_A (zemin)**
```
Same tile grid as the meadow sheet, mountain version: short alpine grass with grey stone patches, path of grey
gravel and flat stones, a cold clear mountain river with white foam and rocky banks, a rope-and-plank bridge, rough
grey stone stairs, a raised plateau with grey granite cliffs and grass on top.
```

**mountain_B (süs)**
```
Grid, 4 columns: (row 1) big pine tree made of stacked dark-green boxes narrowing upwards in steps (NOT a cone),
variant b; medium pine a, b; (row 2) small pine a, b, juniper bush a, b; (row 3) boulder a, boulder b, granite crag a,
crag b; (row 4) stone cairn (stacked flat stones), pair of stones, river bank stones, heather flowers in purple,
tiny alpine grass tuft.
```

## 3. Buzul (glacier)

**glacier_A (zemin)**
```
Same tile grid, glacier version: snow-covered ground with a hint of blue shadow, path of trampled snow with blue-grey
slush, an icy turquoise river with floating ice chunks and frosted banks, a bridge made of an ice slab, carved ice
stairs, a raised plateau of packed snow with pale blue ice cliffs.
```

**glacier_B (süs)**
```
Grid, 4 columns: (row 1) big snow-covered box pine (stepped dark-green boxes with white snow caps), medium, small;
ice crystal bush; (row 2) ice block a, ice block b, ice shard pair, small ice spire; (row 3) tall ice spire, glacier
chunk a, glacier chunk b, frosted rock; (row 4) snow drift, ice floe bank, ice arch monolith, frost flowers (pale
blue), tiny frosted grass tuft.
```

## 4. Kanyon (canyon)

**canyon_A (zemin)**
```
Same tile grid, canyon/desert version: warm orange sand ground with darker red-sand patches, path of packed pale
sandstone with small cracks, a narrow green-turquoise oasis river with reeds along sandy banks, a sandstone slab
bridge, carved sandstone stairs, a raised mesa plateau with layered red-orange rock cliffs.
```

**canyon_B (süs)**
```
Grid, 4 columns: (row 1) cactus with arms (blocky, bright green), cactus cluster, single cactus, medium palm tree
(box trunk segments and blocky fronds); (row 2) big hoodoo rock pillar (layered red and cream bands of stacked
blocks), small hoodoo, mesa rock a, mesa rock b; (row 3) natural rock arch, sandstone slab a, slab b, pair of stones;
(row 4) dry scrub bush a, scrub bush b, oasis reeds, desert flowers (pink), tiny dry grass tuft.
```

## 5. Volkanik (volcanic)

**volcanic_A (zemin)**
```
Same tile grid, volcanic version: dark grey ash ground with black basalt patches and a few glowing orange cracks,
path of crushed red cinder, a river of glowing orange lava with a dark crust edge (instead of water), a black basalt
slab bridge, rough basalt stairs, a raised plateau with hexagonal basalt column cliffs.
```

**volcanic_B (süs)**
```
Grid, 4 columns: (row 1) tall basalt column cluster, basalt cluster, small basalt, obsidian spire (glossy black with
purple sheen); (row 2) ash mound, cinder rock a, cinder rock b, volcanic crag a; (row 3) crag b, glowing ember cluster,
lava crystal (orange-red glowing), steaming vent mound; (row 4) burnt dead tree snag medium, small snag, slag pair,
ember flowers (orange glow), tiny ash grass tuft.
```

---

## 6. Arazi özellikleri (biyomlar arası, haritada nokta olarak çıkan)

```
Grid, 4 columns: (row 1) crystal ridge a (a low rock ridge studded with big cyan crystals), crystal ridge b, mana
crystal (a single large glowing cyan crystal on a rock base), rune spring (a small stone basin with glowing blue water
and rune marks); (row 2) basalt pedestal, frost pedestal (icy stone plinth), ember collar (a ring of glowing embers
around a stone), frost collar (a ring of ice shards); (row 3) old ruined foundation a, b, c (low broken cream stone
walls with moss); (row 4) stone gate closed, stone gate open, a sandstone pier by water, a wooden raft with foam,
a long grey rock ridge, a current stone in a river with white water around it.
```

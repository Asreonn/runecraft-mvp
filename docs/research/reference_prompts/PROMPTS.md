# RuneCraft — 3D model referans görsel istemleri

Hazırlayan: Claude, 9 Aralık 2026. Kullanıcının isteği: "bütün modellerin, modüllerin, yapıların istemini ver, resim
üreteyim; modeller referansa benzemeye çalışsın".

**Nasıl kullanılır**
- Her istem iki parçadan oluşur: önce **ORTAK STİL** bloğu, sonra modelin kendi satırı. İkisini birleştirip görsel
  üreticiye ver. İstemler İngilizce çünkü görsel modeller İngilizcede daha iyi sonuç veriyor.
- Görselleri `production/references/models/<id>.png` olarak kaydet (`<id>`, başlıktaki kimlik; örneğin
  `castle5.png`). Model döngüsü bu dosyayı hakemlere ve kodlayıcı modellere referans olarak gösterecek.
- Bir modelde birden çok görsel istersen `<id>_2.png`, `<id>_3.png` diye ekleyebilirsin.

## ORTAK STİL (her istemin başına)

```
Isometric voxel game asset, single object centred on a plain flat light-grey background, no ground scene, no text.
Camera: orthographic, 45-degree pitch, diagonal 45-degree yaw (we see the front-left and front-right faces and the top).
Style: chunky voxel art like a cosy bright fantasy tower-defence game; large clean cube blocks (each block reads as one
chunky cell), few big readable shapes, flat colour blocks with soft baked light and gentle ambient occlusion, crisp
silhouette, symmetric where it is a building. No cone roofs, no thin poles or wires, no stripes, no tiny noisy detail,
no realistic textures, no outlines. Toy-like proportions, readable at 200 pixels.
```

---

## 1. Oyuncu kalesi ve kale kasabası (aile: krem taş, mermer saçak, basamaklı kraliyet mavisi çatılar, altın süs, camgöbeği rün büyüsü)

**castle5** — oyuncunun kalesi
```
The player's royal castle: a compact square keep of warm cream stone on a stepped stone base, four corner towers with
stepped royal-blue block roofs and small gold caps, white marble cornices, a big arched front gate with a gold-trimmed
wooden door, a glowing cyan rune crystal floating above the central keep, small blue banners on the towers. Noble,
warm, inviting, perfectly symmetric.
```

**castle5_temple** — tapınak kanadı (tapınak mektupları açılınca kaleye eklenir)
```
A small temple wing for the same royal castle: cream stone hall with white marble columns in front, a stepped
royal-blue roof, a gold sun disc on the gable, a small eternal flame bowl (warm orange fire) on the roof ridge, three
marble steps up to an open doorway with warm light inside. Holy, calm, same materials as the castle.
```

**castle5_mine** — maden/hazine kanadı (maden mektupları açılınca eklenir)
```
A small treasury-mine wing for the same royal castle: cream stone building with a dark arched mine entrance framed by
timber beams, a mine cart with glowing cyan crystals and gold nuggets at the entrance, a stepped royal-blue roof, a
small wooden crane/winch on the side made of chunky beams. Prosperous, sturdy, same castle materials.
```

**castle5_booth_smith** — kale avlusundaki demirci köşkü
```
A small market booth of the royal castle town: cream stone counter, chunky wooden posts, a striped-free solid
royal-blue cloth awning, an anvil and a glowing forge brick oven beside it, hammers on the counter. Same cream/blue/gold
castle style, friendly.
```

**castle5_booth_runesmith** — rün ustası köşkü
```
A small market booth of the royal castle town for a rune merchant: cream stone counter with glowing coloured rune cubes
(orange, cyan, green, purple) displayed on shelves, a solid deep-purple cloth awning with a gold trim, a small cyan
crystal lantern hanging. Same castle style.
```

**castle5_booth_packer** — paketçi (sandık) köşkü
```
A small market booth of the royal castle town for a chest merchant: cream stone counter stacked with closed treasure
chests of three sizes (wood, stone, purple), a solid teal cloth awning, rope-tied crates beside it. Same castle style.
```

**castle5_booth_keeper** — eser köşkü (yeni tüccar sisteminde kumarbaz/dövizci olarak yenilenecek)
```
A small market booth of the royal castle town for a curiosity dealer: cream stone counter with a glass-free display of
mysterious relics (a golden chalice, a skull-shaped lamp, an amulet), a solid dark-green cloth awning with gold trim,
a small glowing purple orb on a pedestal. Same castle style.
```

**castle5_house_a** — kale kasabası evi A
```
A small castle-town house: cream stone walls, one storey, white marble corner stones, a stepped royal-blue block roof
with a small chimney, a wooden door and two warm-lit square windows, a flower box. Cosy and modest, belongs next to the
royal castle.
```

**castle5_house_b** — kale kasabası evi B
```
A slightly taller narrow castle-town house: two storeys of cream stone, upper floor with timber frame accents in warm
brown, stepped royal-blue roof, a small balcony, lit windows, a barrel by the door. Same family as house A but a
different silhouette.
```

**castle5_path / castle5_lamp** — yol taşı ve fener
```
(1) A flat square paving tile of pale cream flagstones with slightly darker joints, very low height.
(2) A short street lantern: chunky cream stone base, short dark-iron post one block wide, a square lantern head with
warm yellow light and a small royal-blue cap.
```

---

## 2. Düşman savaş kampı modülleri (aile: koyu yıpranmış kereste, kızıl savaş bezi, krem kanvas, kara demir, toprak set)

Kamp ortak cümlesi (her kamp isteminin sonuna ekle):
`Enemy war-camp style: dark weathered timber, crimson war cloth, cream canvas, black iron, packed earth; menacing but chunky and readable, never a castle.`

**camp_gate** (+ gate_b, gate_c varyantları)
```
A war-camp gate: two thick sharpened-log palisade towers either side of an opening, a heavy timber crossbeam on top
with a crimson war banner hanging in the middle, iron-banded log doors open inwards. Variants: b = with a small skull
totem on top, c = with spiked log barricade in front.
```

**camp_wall** — çit/palisat
```
A straight segment of a war-camp palisade: a row of thick vertical sharpened logs of slightly different heights, tied
with black iron bands, a packed-earth berm at the base, one crimson cloth tied on a log. Must clearly read as a log
palisade wall.
```

**camp_tower** (+ tower_b, tower_c)
```
A war-camp watchtower: four thick log legs with cross bracing, a square timber platform on top with a low log railing,
a crimson cloth roof canopy (flat, not a cone), a ladder on one side. b = taller with a signal drum, c = with a
crossbow mounted on the platform.
```

**camp_tent_big**
```
A big rectangular war tent: ridge tent shape (A-frame, two sloped sides), crimson canvas with dark timber poles at the
ends, cream canvas flaps open at the front, ropes pegged to the ground, a small banner on the ridge.
```

**camp_tent_small**
```
A small two-person ridge tent: cream canvas A-frame tent with crimson trim along the ridge, short dark timber poles,
a bedroll and a small crate in front of the open flap.
```

**camp_tent_round**
```
A round yurt-like war tent: circular base, cylindrical cream canvas wall, a low stepped round crimson roof (stepped
blocks, not a cone), a timber door frame, a smoke hole on top with a little smoke. Must clearly be ROUND.
```

**camp_command_tent**
```
The warlord's command tent: a large square pavilion of crimson canvas with black iron corner posts, a raised timber
floor, a war map table visible through the open front, two crimson banners with a black skull emblem at the entrance.
Largest and most important tent in the camp.
```

**camp_fire**
```
A camp fire pit: a ring of dark stones, crossed logs with a bright orange-yellow fire, a cooking spit with a black iron
pot over it, two log benches around it.
```

**camp_barricade** (+ barricade_b)
```
A war-camp barricade: crossed sharpened logs (cheval de frise) pointing outwards, tied with rope, sitting on a low earth
mound. b = a wall of stacked crates and sandbags with spikes.
```

**camp_banner**
```
A war banner standard: one thick timber pole on a heavy stone-and-earth base, a large crimson banner hanging from a
crossbar with a black skull emblem, a small iron spike on top. Must clearly read as a flag/banner.
```

**camp_rack** — silah askısı
```
A weapon rack: an open timber A-frame rack with spears, axes and round shields leaning on it, on a small earth patch.
Open structure, clearly a rack of weapons, not a hut.
```

**camp_supplies**
```
A pile of camp supplies: stacked wooden crates, barrels with iron bands, sacks of grain, a crimson tarp half covering
them, tied with rope.
```

**camp_cage**
```
A prisoner cage: square cage of thick dark timber bars with black iron corners on a timber floor, a padlocked door,
a crimson cloth roof (flat), empty inside.
```

**camp_drum**
```
A big war drum: a large round drum with a stretched cream hide top and a crimson body bound with black iron rings,
standing on a timber stand, two heavy drumsticks resting on it.
```

**camp_siege**
```
A siege engine: a chunky timber catapult with a thick throwing arm and a bucket holding a boulder, iron-banded wheels,
a counterweight box, crimson cloth on the frame.
```

**camp_totem**
```
A tribal war totem: a tall stack of carved timber blocks forming fierce faces (big square eyes, teeth), painted crimson
and cream accents, a pair of horns on top, standing on a stone base. Must clearly show carved faces.
```

---

## 3. Dünyadaki yapılar (keşfedilen noktalar)

**altar2** — sunak
```
An ancient sacrifice altar in the wild: a raised square platform of weathered grey stone with three steps, a carved
stone table in the centre with a glowing violet rune sigil on top, two short stone braziers with violet flames, moss
on the stones.
```

**cave2** — mağara
```
A cave entrance in a rocky hill: a chunky mound of grey and brown rock with a dark arched cave mouth, wooden support
beams at the entrance, a few glowing cyan crystals at the opening, a little moss and grass on top.
```

**caravan3** — kervan (dünyada karşılaşılan tüccar kervanı)
```
A travelling merchant caravan: a covered wagon with a rounded-but-blocky cream canvas cover, chunky wooden wheels,
crates and barrels tied on the back, a small colourful awning on the side as a stall, a lantern hanging. Friendly,
not part of the castle.
```

**tribe3** — kabile köyü
```
A small tribal village: two round hide huts with stepped thatch roofs (no cones), a central fire, a carved wooden
totem, a low wooden fence around them, earthy browns and greens with ochre accents. Neutral, not the enemy camp.
```

**runestone2** — rün taşı / gözetleme taşı
```
A standing runestone: a tall chunky monolith of dark grey stone on a stepped base, large glowing cyan rune glyphs
carved on its faces, small floating stone fragments around the top, moss at the base.
```

**seraph_standard** — melek sancağı
```
A holy standard: a white marble pedestal with a gold-trimmed pole carrying a large white banner with a gold winged
emblem, two small gold wings on top, soft warm glow around the base.
```

**castle2 / castle4** — eski kale modelleri (yalnızca eski kayıtlar; yeni görsel gerekmez)

---

## 4. Tüccar tezgâhları (haritada tüccarın kurduğu köşk)

**stall_castle**
```
A merchant market stall: chunky timber frame, solid royal-blue cloth canopy, a counter with goods (small crates,
coin pouch, scroll), a hanging sign board with a gold coin symbol.
```

**stall_rune_trader**
```
A rune trader's stall: timber stall with a deep-purple canopy, shelves full of glowing coloured rune cubes (orange,
cyan, green, violet), a crystal lantern, a small rune-carved sign.
```

**stall_tower_architect** — kule tüccarı
```
A tower architect's stall: timber stall with a slate-grey canopy, small model towers displayed on the counter,
rolled blueprints, a drafting compass sign, a stone block and a hammer.
```

**stall_relic_dealer**
```
A relic dealer's stall: dark wood stall with a dark-green canopy and gold trim, a glass-free display of relics (golden
chalice, amulet, ancient mask), a glowing purple orb on a small pedestal.
```

**stall_gambler** — kumarbaz
```
A gambler's stall: colourful tent stall with a deep-red and gold canopy, big dice blocks and a spinning wheel of
fortune on the counter, a mysterious glowing treasure chest with question marks, stacks of gold coins.
```

**Yeni meslekler (tüccar sistemi v4) — henüz modeli yok, şimdiden referans üretilebilir**
```
stall_money_changer: a money changer's stall with a brass balance scale, stacks of mana crystals and grey stones,
  a teal canopy and a coin-exchange sign.
stall_priest: a small wayside shrine-stall for a travelling priest: white canopy with gold trim, a healing font with
  glowing water, candles, a small bell.
stall_blacksmith: a blacksmith's stall with an anvil, glowing forge, tongs and a dismantled tower part on the counter,
  dark-iron canopy frame with a brown leather cover.
```

---

## 5. Sandıklar (paket açılışı; kapak ve gövde ayrı modelde)

Sandık ortak cümlesi:
`A treasure chest with a separate hinged lid, shown closed. Three tiers of the SAME chest: small = plain, large = bigger with corner caps and a framed emblem, mega = biggest with gold bands, glowing emblem and a crown ornament on the lid.`

```
chest_tower_s / _l / _m: dark stone strongbox with bronze bands and a crenellated (castle battlement) lid, teal emblem;
  mega has a tiny blue-roofed castle tower on the lid.
chest_rune_s / _l / _m: walnut wood chest with iron bands and a rounded barrel lid, glowing violet rune emblem;
  mega has a floating violet rune crystal on the lid.
chest_artifact_s / _l / _m: purple chest with marble corners and a domed lid, gold emblem; mega has a glowing light
  orb in a gold crown on the lid.
chest_gambler: (new, gambler's chest — anything can come out) a mismatched chest built from all three: one third
  stone, one third wood, one third purple, question-mark emblem, rainbow glow leaking from the lid seam.
```

---

Kule gövdeleri, düşmanlar, çağrı birimleri (golem, kovan, volkan…) ve biyom süsleri (kanyon, buzul, dağ, volkan)
bu listede yok. İstersen onlar için de aynı biçimde istem hazırlarım.

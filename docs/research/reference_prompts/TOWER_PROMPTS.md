# RuneCraft — kule gövdesi referans istemleri

Hazırlayan: Claude, 9 Aralık 2026. Kullanıcı: "Kuleler için istem verir misin?"

**Nasıl kullanılır**
- Her kule için **bir görsel** üret: aynı kule, soldan sağa **G1 → G5**, beş derece yan yana. Biçim
  `production/references/towers/<id>.png`.
- Her istemin başına **ORTAK STİL** ve **KULE KURALLARI** bloklarını ekle, sonra kulenin satırını.
- 14 saldırgan (uzun, tek karo) ve 14 destek kulesi (basık, geniş, saldırmaz) var.

## ORTAK STİL

```
Isometric voxel game assets, five versions of the SAME tower standing in a row from left to right, evenly spaced,
on a plain flat light-grey background, no text. Camera: orthographic, 45-degree pitch, diagonal 45-degree yaw.
Style: cosy bright fantasy tower-defence voxel art, clean cube blocks, readable silhouettes, soft baked light and
gentle ambient occlusion, rich but tidy detail (carved trims, bands, emblems), lively colours.
```

## KULE KURALLARI

```
Each tower stands on the same square one-tile stone base plate. At the very top centre there is an open socket bowl
with a softly glowing floor where a floating magic rune will sit - leave the bowl EMPTY, nothing above it. The five
versions are grades 1 to 5 of one design: grade 1 is plain and small, every grade adds height, trim, carved detail
and precious accents (bronze -> silver -> gold), grade 5 is grand and radiant but still clearly the same tower with
the same silhouette idea. Attack towers are tall and slender-to-sturdy; support towers are low and wide platforms.
```

Nadirlik renk dili (ana malzeme):
- common: krem taş ve gri
- uncommon: ahşap ve bronz
- rare: mavi kristal ve gümüş
- epic: mor taş ve camgöbeği ışık
- legendary: kızıl ve altın

---

## Saldırgan kuleler

**sentinel** (Nöbetçi, common, yakına saldırır)
```
Sentinel: a sturdy square cream-stone watch keep with crenellated top and arrow slits on four sides, a small
covered lookout, a shield emblem over the door - the reliable guard of the road.
```

**marker** (İşaretçi, common, hedef işaretler)
```
Marker: a tall square stone obelisk-tower with target rings carved on its faces and a bronze sighting lens frame
near the top, small banners marking the enemy.
```

**rhythm** (Ritim, common, ritimle vurur)
```
Rhythm: a round tower shaped like a giant war drum - wooden staves with bronze hoops, a stretched cream drum-skin
top around the rune bowl, drumsticks crossed on the side.
```

**current** (Akıntı, common, zemini yavaşlatır)
```
Current: a pale stone tower with blue crystal fins down its sides channelling a flowing water stream that spirals
around the shaft into a small pool at its foot.
```

**hunter** (Avcı, uncommon, tek hedefe odaklanır)
```
Hunter: a slim timber-and-stone hunter's tower with a covered lookout platform, a large mounted crossbow facing
forward, antlers and a green hunter's banner.
```

**piercer** (Delici, uncommon, deler geçer)
```
Piercer: a narrow dark-slate tower with a huge forward-pointing spearhead mount at the top and long lance-like ribs
down the shaft.
```

**harvest** (Hasat, uncommon, ölümler dalga yayar)
```
Harvest: a round granary-like tower of wood and bronze with a big sickle crest, wheat sheaves at the base, a ring of
glowing slots that pulse outward.
```

**trapper** (Tuzakçı, uncommon, yola tuzak kurar)
```
Trapper: a low workshop tower with a winch and chains, spiked trap boxes stacked around it, bear-trap jaws as a
crest, ropes and pulleys.
```

**ricochet** (Sekme, rare, seken atış)
```
Ricochet: a blue-and-silver tower crowned by four angled mirror plates around the rune bowl that deflect shots,
bevelled crystal shields on the corners.
```

**prism** (Prizma, rare, ışını böler)
```
Prism: a tower whose upper half is a big faceted blue crystal prism in a silver frame, light splitting into
coloured rays at its edges.
```

**disruptor** (Bozucu, rare, düşmanı bozar)
```
Disruptor: a jagged purple-blue crystal tower with arcane coils, cracked energy runes and floating crystal shards
around the top.
```

**bell** (Çan, epic, yankı)
```
Bell: an open-arch belfry tower in purple stone with a big bronze bell hanging in the arches, sound-ripple carvings
on the walls.
```

**resonance** (Rezonans, epic, aura)
```
Resonance: a white marble tower shaped like a giant tuning fork with two prongs around the rune bowl, glowing cyan
resonance rings floating around the shaft.
```

**executioner** (Cellat, legendary, infaz)
```
Executioner: a crimson-and-gold fortress tower with a heavy executioner's axe-blade crest, skull-less but grim,
black iron bands, gold spikes on the battlements.
```

## Destek kuleleri (basık, geniş platformlar)

**support_core** (Çekirdek, common)
```
Core: a square stone pedestal platform with a glowing core block set in the middle, four corner stones.
```

**support_horizon** (Ufuk, common)
```
Horizon: a wide low platform with a glass dome ring around the socket, horizon lines carved around the rim.
```

**support_director** (Mıknatıs Taşı, common)
```
Lodestone: a low stone platform with magnetic lodestone blocks pointing inward to the socket, iron arrows on the
rim.
```

**support_pulse** (Nabız, common)
```
Pulse: a flat teal platform with concentric stepped rings around the socket like a pulse spreading outward.
```

**support_resonator** (Alan Rezonatörü, uncommon)
```
Field Resonator: a wooden-and-bronze resonator box platform with sound horns on two sides.
```

**support_annulus** (Halka Mührü, uncommon)
```
Ring Seal: a ring-shaped white stone seal platform, carved runes around the ring, open centre socket.
```

**support_twins** (İkizler, uncommon)
```
Twins: two small matching pedestals joined by a bridge, a teal crystal cube on the middle socket.
```

**support_accumulator** (Biriktirici, uncommon)
```
Accumulator: a battery-like stone platform with teal energy coils and capacitor cylinders around the socket.
```

**support_crossing** (Kavşak, rare)
```
Crossing: a cross-shaped white-and-blue platform, four arms pointing out, silver trim, socket at the crossing.
```

**support_tracker** (İzci, rare)
```
Tracker: a compact slate platform with a rotating silver tracking lens ring around the socket.
```

**support_weaver** (Dokumacı, rare)
```
Weaver: a copper loom-like platform with threads of light stretched between four posts around the socket.
```

**support_sacrifice** (Kurban Monoliti, epic)
```
Sacrifice Monolith: a red-and-white altar platform with four short monoliths around a sunken socket, ritual grooves.
```

**support_threshold** (Eşik, epic)
```
Threshold: a marble platform with four small archways (thresholds) facing the socket from each side.
```

**support_constellation** (Takımyıldız, legendary)
```
Constellation: a dark-blue star-map platform with gold star points and small floating star stones orbiting the
socket.
```

# VFX kapsam matrisi
> **SUPERSEDED — 13 Aralık 2026: VFX V4** (`docs/design/vfx/VFX_V4.md`, Astra). Bu belgedeki sprite/flipbook, paket (Binbun, Vefects, Gatekeeper), `vfx_styles_v1`, packfx ve uber parçacık hattı oyundan kaldırıldı; yalnız tarih için duruyor.

> **Stale snapshot:** Generated before the 22 Nov–3 Dec rebuilds (totals and crafting-v3 composition rule below lag). Regenerate with `python3 tools/vfx_coverage_matrix.py` instead of hand-editing; until then treat `data/vfx_coverage_v1.json` as the source of truth.

Kaynak: `data/vfx_coverage_v1.json` (tek doğruluk kaynağı) — bu dosya `python3 tools/vfx_coverage_matrix.py` ile üretilir.
Kapsam testi: `tests/test_vfx_system.gd` (`vfx_system/coverage`) her rün yeteneği, durum, düşman türü ve kule sınıfı için satır ister.
Performans: `tools/vfx_bench.gd` (sahne başına GPU ms), sonuçlar `docs/VFX_PERFORMANCE.md`.

Sütunlar: kaynak = mekaniğin tetiklendiği kod; tetik = taşıyıcı (carrier); mevcut görsel = 268e5c2 öncesi;
görsel bileşenler sütunu arşivdir, VFX 4 için [tasarıma](design/vfx/VFX_V4.md) bakın. Entegrasyon = `scripts/vfx.gd` giriş noktası / `vfx_monitor` gözlemi;
aşı ilişkisi = crafting v3 kompozisyon kuralı. Test: S = `test_vfx_sizes`, Y = `test_vfx_system`, G = GPU vitrin karesi (`tests/artifacts/vfx_showcase`).

## Ateş (`fire`, element `fire`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `fire_hit` | 1 | projectile_hit | scripts/tower.gd _fire -> scripts/combat.gd deal | iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık | fire.head, fire.wake, fire.muzzle, fire.impact | projectile, _arrive, damage_number accent | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `burn` | 2 | dot_tick | scripts/combat.gd apply_status burn / tick_statuses | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | fire.status, fire.onset, deaths.ash | monitor status burn, tick, death ash | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `fire_trail` | 3 | field | scripts/combat.gd _burn_drop_trail / make_field | field_blob shader lekesi + 6 CPU parçacık | shaders/field_blob, fire.field | field_start, monitor field ambience, field_end | seçili alan (crafting v3) aynı field_start + ortam parçacıkları | uygulandı | S, Y, G | bench |

## Buz (`ice`, element `ice`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `ice_hit` | 1 | projectile_hit | scripts/tower.gd _fire | iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık | ice.head crystal, ice.wake, ice.impact | projectile, _arrive | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `chill` | 2 | status_apply | scripts/combat.gd apply_status slow | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | ice.status, ice.onset | monitor status slow | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |
| `freeze` | 3 | threshold | scripts/combat.gd apply_status cold -> freeze | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | ice.status, energy mode 5, deaths.shatter | monitor status cold, freeze shell, thaw shards, death shatter | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `ice_shards` | 4 | retarget | scripts/combat.gd kill (frozen-death shards) | görsel yok | crystal mover, ice.impact | shard, _arrive | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `frost_nova` | 5 | impact_area | scripts/combat.gd apply_status cold nova_r | Penpot halka sprite + impact_disc diski + 18 CPU parçacık | ice.area (frost decal, shock, crystal spikes, snow, mist) | area | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |

## Elektrik (`electric`, element `electric`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `electric_hit` | 1 | projectile_hit | scripts/tower.gd _fire | iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık | electric.head, electric.wake crackle, electric.impact | projectile, _arrive | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `chain` | 2 | retarget | scripts/combat.gd propagate ChainTransfer | orta nokta kaydırmalı tek şimşek / düz şerit | ribbon mode 3, electric.chain.contact | link (bolt: strands + forks), chain contact | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `overload` | 4 | threshold | scripts/combat.gd apply_status charge threshold | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | electric.status, electric.impact + shock decal | monitor status charge, burst electric | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |

## Zehir (`poison`, element `poison`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `poison_tick` | 1 | dot_tick | scripts/combat.gd tick_statuses poison | 10 CPU parçacık + Penpot kıvılcım (donmuş/yanma/zehir rengi) | poison.head, poison.status (stack rate), deaths.melt | projectile (lobbed glob), monitor status poison, tick, death melt | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `toxic_stack` | 2 | threshold | scripts/combat.gd apply_status poison threshold | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | poison.status | monitor status poison stack_rate, sub-slot events draw their own families | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |
| `heal_suppression` | 3 | heal | scripts/enemy_support.gd heal_suppression | görsel yok | events.support_suppressed | monitor support cast -> suppressed fizzle on poisoned allies | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | Y, G | bench |
| `contagion` | 4 | death | scripts/combat.gd kill poison contagion | orta nokta kaydırmalı tek şimşek / düz şerit | ribbon mode 4, poison.onset | link 'bulaşma' (organic arc) | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |

## Su (`water`, element `water`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `water_hit` | 1 | projectile_hit | scripts/tower.gd _fire | iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık | water.head, water.wake drops, water.impact ripples | projectile, _arrive | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `wet` | 2 | status_apply | scripts/combat.gd apply_status wet; wet douses burn -> puff | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | water.status, water.onset | monitor status wet, puff (steam) | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |
| `push` | 3 | forced_move | scripts/combat.gd push | görsel yok | water.push (spray + wave decal) | push | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `wave` | 5 | impact_area | scripts/combat.gd propagate AreaImpact (water) | Penpot halka sprite + impact_disc diski + 18 CPU parçacık | water.area (ripples, rising band, spray, wet splat) | area | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |

## Taş (`stone`, element `physical`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `stone_hit` | 1 | projectile_hit | scripts/tower.gd _fire | iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık | physical.head rock, physical.wake dust, physical.impact | projectile (lobbed lit rock), _arrive | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `armor_shred` | 2 | status_apply | scripts/combat.gd apply_status shred | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | physical.status chips, physical.onset | monitor status shred | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |
| `fragments` | 3 | retarget | scripts/combat.gd propagate SpawnFragments | görsel yok | rock mover, physical.impact | shard (rock) | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `concussion` | 5 | status_apply | scripts/combat.gd apply_status stun | görsel yok | star flash, orbiting star motes | stun, monitor stars | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |

## Işık (`light`, element `light`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `light_beam` | 1 | projectile_hit | scripts/tower.gd _fire (kind beam) | düz şerit + Penpot parlama/kıvılcım spriteları | ribbon mode 9, light.impact | beam | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `dazzle` | 2 | status_apply | scripts/combat.gd apply_status blind | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | light.status, light.onset | monitor status blind | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |
| `pierce` | 3 | retarget | scripts/combat.gd propagate Pierce | orta nokta kaydırmalı tek şimşek / düz şerit | ribbon mode 9, light.impact | link 'ışın deler' (beam) | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `illuminate` | 5 | status_apply | scripts/combat.gd apply_status lit | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | light.status | monitor status lit | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |

## Kan (`blood`, element `blood`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `bleed` | 1 | movement | scripts/combat.gd move (bleed per tile) | 10 CPU parçacık + Penpot kıvılcım (donmuş/yanma/zehir rengi) | blood.head, blood.status, deaths.blood | projectile (lobbed), monitor status bleed, tick blood, death blood | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `intensity` | 2 | threshold | scripts/combat.gd apply_status bleed threshold | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | blood.status | monitor status bleed stack_rate | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | Y, G | bench |
| `rupture` | 4 | impact_hit | scripts/combat.gd apply_status bleed rupture | görsel yok | blood.impact + shock decal | burst blood | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |

## Meteor (`meteor`, element `impact`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `meteor_strike` | 1 | impact_hit | scripts/tower.gd _meteor / scripts/minis.gd | GLB kaya + gölge diski + iz | ground telegraph, impact.area at 0.9 | meteor (telegraph + rock + trail), _arrive meteor landing | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `meteor_area` | 2 | impact_area | scripts/combat.gd propagate AreaImpact | Penpot halka sprite + impact_disc diski + 18 CPU parçacık | impact.area (dome, shock, cracks, scorch, debris, dust) | area | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `meteor_fragments` | 3 | retarget | scripts/combat.gd propagate SpawnFragments | görsel yok | rock mover, impact.impact | shard (rock) | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `meteor_shower` | 5 | impact_hit | scripts/combat.gd propagate MultiImpact | GLB kaya + gölge diski + iz | impact.area at 0.45 | mini_meteor | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |

## Volkan (`volcano`, element `lava`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `lava_blob` | 1 | entity_attack | scripts/tower.gd _volcano / scripts/minis.gd | büyüme tween + 16 CPU toz | events.summon, lava.eruption, lava.wake, lava.impact | summon volcano, eruption, lava_blob mover, _arrive blob | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | S, Y, G | bench |
| `splash` | 2 | impact_area | scripts/combat.gd propagate AreaImpact (lava) | Penpot halka sprite + impact_disc diski + 18 CPU parçacık | lava.area | area | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |
| `wide_eruption` | 3 | entity_attack | scripts/tower.gd _volcano extra blobs | görsel yok | lava.wake, lava.impact | lava_blob mover per extra blob | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | S, Y, G | bench |
| `lava_pool` | 4 | field | scripts/combat.gd make_field lava_pool | field_blob shader lekesi + 6 CPU parçacık | shaders/field_blob, lava.field bubbles + smoke | field_start, monitor field ambience | seçili alan (crafting v3) aynı field_start + ortam parçacıkları | uygulandı | S, Y, G | bench |

## Golem (`golem`, element `physical`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `golem_punch` | 1 | entity_attack | scripts/tower.gd _golem / scripts/minis.gd | büyüme tween + 16 CPU toz | events.summon, events.punch | summon golem, punch, damage_number accent | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | S, Y, G | bench |
| `stone_skin` | 2 | defense | scripts/golem_defense.gd step | büyüme tween + 16 CPU toz | events.golem_hurt, emission flash | summon_health (hit) -> golem_hurt | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | Y, G | bench |
| `ground_slam` | 3 | impact_area | scripts/tower.gd _golem slam / scripts/minis.gd | Penpot halka sprite + impact_disc diski + 18 CPU parçacık | physical.area (glowing cracks, dust ring, debris, dust) | area physical | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | S, Y, G | bench |

## Kovan (`hive`, element `physical`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `beetle_bite` | 1 | entity_attack | scripts/tower.gd _hive | büyüme tween + 16 CPU toz | events.summon, physical.impact accent | summon hive / bug, damage_number accent | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | S, Y, G | bench |
| `brood` | 2 | spawn | scripts/tower.gd _spawn_beetle (brood) | büyüme tween + 16 CPU toz | small glow burst | summon bug sparkle | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | S, Y, G | bench |
| `swarm_focus` | 3 | mark | scripts/tower.gd _hive focus | görsel yok | aura shader reticle | focus (gem + reticle) | mini çağrı (karar 16) aynı summon/punch/blob/focus kancaları, mini ölçek | uygulandı | S, Y, G | bench |

## Mana (`mana`, element `arcane`)

| yetenek | G | tetik | kaynak | mevcut görsel | yeni efekt / bileşenler | entegrasyon | aşı ilişkisi | durum | test | perf |
|---|---|---|---|---|---|---|---|---|---|---|
| `mana_siphon` | 1 | projectile_hit | scripts/tower.gd _fire; scripts/combat.gd _resolve_converters | iki küp (çekirdek + hale) + 2 şeritli düz iz; 6 CPU parçacık | arcane.head + orbit motes, arcane.wake glyphs, arcane.impact | projectile (corkscrew), _arrive, economy float text (unchanged) | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `mana_mark` | 3 | status_apply | scripts/combat.gd apply_status mana_mark | yalnız düşman model rengi (emission) — yanma/zehir/yavaşlama/ıslak; diğerleri görünmez | energy arcane, arcane.status glyphs | mark (true-radius ring + gem), monitor status mana_mark | aşı ile taşınınca aynı kancalar; hasar payına göre şiddet, birleşik vurgu (0,09 sn) | uygulandı | S, Y, G | bench |
| `crystallize` | 5 | death | scripts/combat.gd kill mana crystal | 10 CPU parçacık + Penpot kıvılcım (donmuş/yanma/zehir rengi) | deaths.crystal | death (crystal layer when a crystal mark is on the corpse) | yayıcı: kendi görseli + taşıdığı yükün vurguları | uygulandı | Y, G | bench |

## Durumlar (status)

| durum | görsel | not |
|---|---|---|
| `burn` | fire.status ember tongues | monitor: düşmana bağlı, durum bitince biter |
| `slow` | ice.status snow (rate 0.6) | monitor: düşmana bağlı, durum bitince biter |
| `cold` | ice.status snow | monitor: düşmana bağlı, durum bitince biter |
| `frozen` | ice shell node (energy mode 5) + frost breath | monitor: düşmana bağlı, durum bitince biter |
| `charge` | electric.status crackle | monitor: düşmana bağlı, durum bitince biter |
| `static` | NOT ACTIVE: declared in the spec, no Godot runtime writes it -> no visual (not invented) | çalışma zamanında yok |
| `stun` | orbiting star motes + star flash | monitor: düşmana bağlı, durum bitince biter |
| `poison` | poison.status bubbles, rate grows with stacks | monitor: düşmana bağlı, durum bitince biter |
| `wet` | water.status drops | monitor: düşmana bağlı, durum bitince biter |
| `shred` | physical.status chips | monitor: düşmana bağlı, durum bitince biter |
| `blind` | light.status sparkle | monitor: düşmana bağlı, durum bitince biter |
| `lit` | light.status sparkle | monitor: düşmana bağlı, durum bitince biter |
| `bleed` | blood.status drops, rate grows with intensity | monitor: düşmana bağlı, durum bitince biter |
| `ramp` | NOT ACTIVE: declared in the spec, no Godot runtime writes it -> no visual (not invented) | çalışma zamanında yok |
| `mana_mark` | true-radius ring + gem + arcane glyph motes | monitor: düşmana bağlı, durum bitince biter |
| `trailing` | fire ember motes (picked trail-slot abilities) | Godot'a özgü durum |
| `support_buff` | shield-blue glow motes | Godot'a özgü durum |
| `haste` | arcane spark motes on hasted allies | Godot'a özgü durum |

## Düşmanlar ve şampiyon

| tür | yetenekler | görseller | not |
|---|---|---|---|
| `normal` | — | spawn, death by cause, contact on golems -> golem_hurt, leak -> castle_hit |  |
| `fast` | — | spawn, death by cause, golem_hurt, castle_hit |  |
| `brute` | — | spawn, death by cause, golem_hurt, castle_hit |  |
| `boss` | champion (camp wave 5) | boss_spawn (red rune circle + column), death + boss shockwave + camera impulse, castle_hit | No boss attacks, telegraphed abilities or phases exist in the code; none were invented. |
| `support` | heal pulse, status shorten, armor/control buff | support_cast true-radius wave, support_heal / support_suppressed per ally, support_buff status motes |  |
| `mage` | haste aura | true-radius dashed aura ring, haste motes on hasted allies |  |
| `shielded` | shield | shield bubble (energy mode 6), shield hit accent, shield break shatter + combat burst |  |

## Kule sınıfları

| sınıf | saldırı görseli |
|---|---|
| `sharpshooter` | single projectile / beam per shot; charge anticipation; muzzle flash |
| `volley` | one projectile per target (up to 3), each with its own head/trail/impact |
| `siege` | projectile + class AreaImpact -> area() in the carried element at the true radius |
| `nova` | one projectile per target (up to 8) + cast ring at the true (reduced) range |
| `focus` | beam_ramp: beam width and impact intensity follow the lock-time ramp |
| `trapper` | trap glyph when laid (rune model marker unchanged), trap burst when sprung |

## Kompozisyon kuralları (crafting v3)

- **grafted_payloads**: every real damage instance plays one merged element accent on the struck body (merge window 0.09 s per enemy+element); intensity follows the damage share of max HP, so depth (x0.72) and width (x0.75^rank) falloff quiet deep grafts automatically
- **statuses**: one observer pass per enemy: at most 1/2/3 status kinds (low/medium-high/ultra) drawn by priority; onset accent once per status appearance
- **propagators**: chain -> bolt + contact; pierce -> beam; area -> element area recipe at the true radius; fragments/shards -> movers; multi impact -> mini meteors
- **mini_summons**: scripts/minis.gd uses the same summon/meteor/lava_blob/punch/area/focus entry points (mini scale)
- **off_carrier**: no separate visual: the off-carrier op's own damage/status draws through the same accents
- **field_enter_exit**: M09 infrastructure has no shipped subscriber -> no visual (not invented)
- **budget**: per-frame particle budget, zoom LOD, quality multiplier; batches overwrite their oldest particle when full

Toplam: 47 rün yeteneği, 15 durum satırı, 7 düşman türü, 6 kule sınıfı.

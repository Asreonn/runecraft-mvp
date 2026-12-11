# Supporter v1 — gövde kataloğu ve projeksiyon matrisi (veriden üretildi: tools/support_report.py)
> **SUPERSEDED ROWS:** Poison G3 row still names `heal_suppression` — renamed to corrosion 9 Dec (DECISIONS); water slot names migrated. Regenerate with `tools/support_report.py` instead of hand-editing this generated file.

Kaynak: `data/supporter_bodies_v1.json`, `data/support_projections_v1.json` (operatör tablosu), `data/rune_mechanics_v1.json`. Sayılar plan başlangıcıdır, ölçülmüş denge değildir.

## 14 Supporter gövdesi

| ID | TR | EN | Nadirlik | Kapsama | Saat | Etkinlik | Hedef politikası |
|---|---|---|---|---|---|---:|---|
| `support_core` | Çekirdek | Core | common | circle {"r": 1.6} | always  | 1.50 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_horizon` | Ufuk | Horizon | common | circle {"r": 4.0} | always  | 0.50 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_director` | Yön Taşı | Lodestone | common | cone {"r": 3.5, "half_deg": 35.0, "steps": 8, "reaim_s": 1.0} | always  | 1.20 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_pulse` | Nabız | Pulse | common | circle {"r": 2.5} | pulse {"period_s": 4.0, "window_s": 1.2} | 2.20 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_resonator` | Alan Rezonatörü | Field Resonator | uncommon | attacker_area {"link_r": 3.0} | always  | 1.30 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_annulus` | Çember Mührü | Ring Seal | uncommon | annulus {"r_in": 1.5, "r": 3.2} | always  | 1.25 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_twins` | İkiz | Twins | uncommon | circle {"r": 3.5} | always  | 1.60 | {"capacity": 2, "sort": ["distance_squared", "id"], "hold_s": 0.5} |
| `support_accumulator` | Biriktirici | Accumulator | uncommon | circle {"r": 2.5} | dwell {"start": 0.4, "max": 1.8, "ramp_s": 6.0} | 1.00 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_crossing` | Kavşak | Crossing | rare | overlap {"r": 3.0, "min_overlap": 2} | always  | 2.00 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_tracker` | İz Sürücü | Tracker | rare | circle {"r": 4.0} | always  | 2.20 | {"capacity": 1, "score": "threat", "hold_s": 0.8, "switch_gap_s": 0.4} |
| `support_weaver` | Bağ Dokuyucu | Weaver | rare | graph {"link_r": 2.6, "max_links": 4, "bond_r": 1.2, "link_decay": 0.85} | always  | 1.40 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_sacrifice` | Fedakârlık Monoliti | Sacrifice Monolith | epic | circle {"r": 3.0} | always  | 3.00 | {"capacity": 1, "sort": ["distance_squared", "id"], "hold_s": 2.0} |
| `support_threshold` | Eşik | Threshold | epic | circle {"r": 2.8} | threshold {"hp_below": 0.4, "low": 0.0} | 2.60 | {"capacity": 0, "sort": ["distance_squared", "id"]} |
| `support_constellation` | Takımyıldız | Constellation | legendary | triangle {"partner_r": 6.0, "fallback_r": 1.0, "fallback_potency": 0.3} | always  | 2.40 | {"capacity": 0, "sort": ["distance_squared", "id"]} |

Derece etkinliği: [1.0, 1.15, 1.3, 1.45, 1.6]. İlk graft donör derecesi ölçeği: [0.6, 0.8, 1.0, 1.2, 1.4].
Ana rün (derinlik 0): dost amp [0.1, 0.13, 0.16, 0.19, 0.22], düşman vuln [0.08, 0.1, 0.12, 0.14, 0.16] (G1–G5, koşulsuz).

## Projeksiyon matrisi (70 yetenek × 2 mod)

| Rün | G | Yetenek | Operatör | Etiketler | Dost | Düşman |
|---|---:|---|---|---|---|---|
| fire | 1 | fire_hit | InvokeNativeAttack | fire | amp fire +50% ×taban | vuln fire +50% ×taban |
| fire | 2 | burn | AddPeriodicPayload | dot/burn | extend ApplyStatus [burn]: dur ×1.25 · 0→1 grant | vuln burn +15% |
| fire | 3 | fire_trail | CreateField | field/fire | extend CreateGroundField: dur ×1.20, r ×1.10 | slow +8% |
| fire | 4 | ember_splash | ShortFork | fork | extend Fork: k +1 · 0→1 grant | vuln fire +10% |
| fire | 5 | heat_wave | ExpandingRing | ring/area | extend ExpandingRing: r ×1.15 | vuln fire +12% |
| ice | 1 | ice_hit | InvokeNativeAttack | ice | amp ice +50% ×taban | vuln ice +50% ×taban |
| ice | 2 | chill | ApplySlow | control/slow | extend ApplyStatus [slow]: dur ×1.20, pct ×1.10 · 0→1 grant | slow +12% |
| ice | 3 | freeze | CountControl | control/freeze | extend ApplyStatus [cold]: threshold -1 · 0→1 grant | control_taken +20% |
| ice | 4 | ice_shards | OnDeathFragments | death/fragments | extend SpawnFragments: n +1 | vuln ice +10% |
| ice | 5 | frost_nova | ExpandingRing | ring/area | extend ExpandingRing: r ×1.15 | vuln ice +12% |
| electric | 1 | electric_hit | InvokeNativeAttack | electric | amp electric +50% ×taban | vuln electric +50% ×taban |
| electric | 2 | chain | SerialChain | bounce/chain | extend ChainTransfer: hops +1 · 0→1 grant | sekme hakkı korunur (2 → 2) |
| electric | 3 | conductive | TargetLinkGraph | chain/link | extend ApplyStatus [conductive]: link_range ×1.20, dur ×1.20 · 0→1 grant | vuln electric +12% |
| electric | 4 | overload | CountDischarge | control/charge | extend ApplyStatus [charge]: max -1 · 0→1 grant | control_taken +15% |
| electric | 5 | fork_arc | DualFork | fork | extend Fork: k +1 · 0→1 grant | vuln electric +10% |
| poison | 1 | poison_tick | InvokeNativeAttack | poison | amp poison +50% ×taban | vuln poison +50% ×taban |
| poison | 2 | toxic_stack | StackScaling | dot/stacks | status_patch [poison] extra_max_stacks +1 | vuln dot +10% |
| poison | 3 | heal_suppression | HealDebuff | dot/heal_cut | status_patch [poison] heal_supp +0.1 | heal_cut +25% |
| poison | 4 | contagion | DeathStatusTransfer | dot/death/spread | status_patch [poison] contagion_n +1 | vuln poison +10% |
| poison | 5 | resistant_toxin | RefreshPersist | dot | status_patch [poison] persist +0.15 | vuln dot +8% |
| water | 1 | water_hit | InvokeNativeAttack | water | amp water +50% ×taban | vuln water +50% ×taban |
| water | 2 | wet | PrimeStatus | mark/wet | extend ApplyStatus [prime]: prime_bonus ×1.20, dur ×1.20 · 0→1 grant | vuln water/electric +10% |
| water | 3 | push | ForceMove | movement/push | extend ForceMove: dist ×1.20 · 0→1 grant | slow +8% |
| water | 4 | backflow | DelayedExactReplay | replay | extend Replay: frac ×1.15 | vuln water +10% |
| water | 5 | wave | TravelingFanWave | wave/area | extend TravelingWave: length ×1.15 | vuln water +10% |
| stone | 1 | stone_hit | InvokeNativeAttack | physical | amp physical +50% ×taban | vuln physical +50% ×taban |
| stone | 2 | armor_shred | ArmorDebuff | armor/shred | extend ApplyStatus [shred]: pct ×1.20, dur ×1.20 · 0→1 grant | armor_down +10% |
| stone | 3 | fragments | BallisticFragments | fragments | extend SpawnFragments: n +1 · 0→1 grant | vuln physical +10% |
| stone | 4 | fracture_line | LineDelivery | line | extend Line: length ×1.20 | vuln physical +10% |
| stone | 5 | concussion | Stagger | control/stun | extend ApplyStatus [stun]: dur ×1.25 · 0→1 grant | Sarsıntı (olay, 2.5 sn bekleme) |
| light | 1 | light_beam | InvokeNativeAttack | light | amp light +50% ×taban | vuln light +50% ×taban |
| light | 2 | dazzle | AccuracyDebuff | control/blind | extend ApplyStatus [blind]: dur ×1.25 · 0→1 grant | control_taken +10% |
| light | 3 | pierce | DirectionalPierce | pierce | extend Pierce: n +1 · 0→1 grant | vuln light +10% |
| light | 4 | prism | AngleSplit | fork | extend Fork: k +1 · 0→1 grant | vuln light +10% |
| light | 5 | illuminate | TeamVulnerability | mark/lit | extend ApplyStatus [lit]: pct ×1.20, dur ×1.20 · 0→1 grant | vuln all +6% |
| blood | 1 | bleed | InvokeNativeAttack | blood/bleed | amp blood/bleed +50% ×taban | vuln blood/bleed +50% ×taban |
| blood | 2 | intensity | IntensityScaling | dot/stacks | status_patch [bleed] max_int +1 | vuln bleed +12% |
| blood | 3 | open_wound | MovementRefresh | dot/movement | status_patch [bleed] wound_ext +0.5 | vuln bleed +12% |
| blood | 4 | rupture | CounterRupture | dot/threshold | status_patch [bleed] rupture +0.25 | vuln bleed +12% |
| blood | 5 | arterial_link | LinkedDamage | link | extend Link: pct ×1.20 | vuln blood/bleed +10% |
| meteor | 1 | meteor_strike | InvokeNativeAttack | impact | amp impact +50% ×taban | vuln impact +50% ×taban |
| meteor | 2 | meteor_area | PointImpactDisc | area_impact/area | extend AreaImpact: r ×1.20 · 0→1 grant | Sarsıntı (olay, 2.5 sn bekleme) |
| meteor | 3 | meteor_fragments | ImpactShards | fragments | extend SpawnFragments: n +1 · 0→1 grant | vuln impact +10% |
| meteor | 4 | aftershock | DelayedRing | ring/area | extend ExpandingRing: r ×1.15 | Sarsıntı (olay, 2.5 sn bekleme) |
| meteor | 5 | meteor_shower | ScatteredImpacts | area_impact/area | extend ScatteredImpacts: n +1 | vuln impact +10% |
| volcano | 1 | lava_blob | InvokeNativeAttack | lava/summon | amp lava/summon +50% ×taban | vuln lava/summon +50% ×taban |
| volcano | 2 | splash | LocalSplash | area_impact/area | extend AreaImpact: r ×1.20 · 0→1 grant | Sarsıntı (olay, 2.5 sn bekleme) |
| volcano | 3 | wide_eruption | ParallelVolley | volley | extend Volley: n +1 | vuln lava/summon +10% |
| volcano | 4 | lava_pool | StationaryField | field/lava/summon | extend CreateGroundField: dur ×1.20, r ×1.10 | vuln lava/summon +12% |
| volcano | 5 | heating_crater | CadenceRamp | summon/cadence | speed +8% | vuln summon +10% |
| golem | 1 | golem_punch | InvokeNativeAttack | physical/summon | amp physical/summon +50% ×taban | vuln physical/summon +50% ×taban |
| golem | 2 | stone_skin | DefensiveGuard | summon/guard | amp summon +12% | slow +6% |
| golem | 3 | ground_slam | GroundedShockwave | area_impact/area | extend AreaImpact: r ×1.20 · 0→1 grant | Sarsıntı (olay, 2.5 sn bekleme) |
| golem | 4 | intercept | AllyIntercept | summon/intercept | amp summon +10% | slow +10% |
| golem | 5 | quake_step | PropagatingWave | wave/area | extend TravelingWave: length ×1.15 | vuln physical/summon +10% |
| hive | 1 | beetle_bite | InvokeNativeAttack | physical/summon | amp physical/summon +50% ×taban | vuln physical/summon +50% ×taban |
| hive | 2 | brood | OnKillOffspringEvent | kill/spread | extend OnKill: frac ×1.15 | vuln physical/summon +10% |
| hive | 3 | swarm_focus | FocusTarget | mark/focus | extend ApplyStatus [focus]: dur ×1.25 · 0→1 grant | vuln summon +15% |
| hive | 4 | swarm_relay | RelayNetwork | relay | extend Relay: range ×1.15 | vuln physical/summon +10% |
| hive | 5 | mother_hive | AllySupportAura | summon/aura | speed +8% | vuln summon +10% |
| mana | 1 | mana_siphon | InvokeNativeAttack | arcane | amp arcane +50% ×taban | vuln arcane +50% ×taban |
| mana | 2 | harvest | NextRealDamagePayout | mana/mark | extend ApplyStatus [harvest]: mana ×1.20 · 0→1 grant | vuln arcane +8% |
| mana | 3 | mana_mark | NearbyDamagePayout | mana/mark | extend ApplyStatus [mana_mark]: mark_pct ×1.20 · 0→1 grant | vuln all +5% |
| mana | 4 | mana_echo | DeathMarkEcho | mana/death | status_patch [mana_mark] echo_n +1 | vuln arcane +8% |
| mana | 5 | crystallize | DeathResourceContribution | mana/death | status_patch [mana_mark] crystal_chance +0.05 | vuln arcane +8% |
| wind | 1 | wind_hit | InvokeNativeAttack | wind | amp wind +50% ×taban | vuln wind +50% ×taban |
| wind | 2 | confluence | PathGather | route/movement | extend PathGather: dist ×1.15 | slow +6% |
| wind | 3 | countercurrent | CreateField | field/wind | extend CreateGroundField: dur ×1.20, r ×1.10 | slow +8% |
| wind | 4 | wind_tunnel | PathStream | route/wave | extend PathStream: length ×1.15 | slow +6% |
| wind | 5 | vortex | CreateField | field/wind | extend CreateGroundField: dur ×1.20, r ×1.10 | slow +8% |

Çözülmeyen: yok

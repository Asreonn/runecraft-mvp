#!/usr/bin/env python3
"""Rune Kit vNext player texts: writes the 65 ability names/descriptions and the vNext mechanic templates into
scripts/locale/en.json (primary) and scripts/locale/tr.json (kept in schema parity; rune_lib refuses a locale whose
keys or {placeholders} differ).

    python3 tools/vnext/locale_vnext.py [--check]

Ability `desc`/`short` use the rune's own grade stats ({hit}, {burn_dps}, {slow_pct} = 100x, ...) - the same
template rule as before (rune_lib._tmpl). Op templates use the fields rune_lib.op_text passes.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EN = ROOT / "scripts" / "locale" / "en.json"
TR = ROOT / "scripts" / "locale" / "tr.json"

# (name, desc, short) per ability; EN then TR.
A_EN = {'fire': ('Burns enemies. Their movement and their Burn ticks become attacks that hit the enemies around them.',
          {'fire_hit': ('Firebolt', 'A bolt hits one enemy for {hit} Fire damage.', '{hit} Fire damage on hit'),
           'burn': ('Burn',
                    'Each hit sets the enemy burning for {burn_dur} s. Burn deals {burn_dps} Fire damage per tick, '
                    'and a new Burn from the same tower resets the timer.',
                    '{burn_dps} Fire damage per tick for {burn_dur} s'),
           'fire_trail': ('Fire Trail',
                          'A burning enemy leaves fire behind it as it walks. Each patch burns for {trail_dur} s and '
                          'deals {trail_dps} Fire damage per second.',
                          '{trail_dur} s fire trails, {trail_dps} damage/s'),
           'ember_splash': ('Ember Splash',
                            'Every {ember_every} Burn ticks on an enemy, an ember jumps to a nearby enemy. It deals '
                            '{ember_dmg} Fire damage and also carries the Burn.',
                            '{ember_every} Burn ticks: {ember_dmg} damage + Burn nearby'),
           'heat_wave': ('Heat Wave',
                         'Every {heat_ticks} Burn ticks on an enemy, that enemy sends out a pulse. It deals '
                         '{heat_dmg} Fire damage to other enemies within {heat_r} tiles.',
                         '{heat_ticks} Burn ticks: {heat_dmg} damage in {heat_r} tiles')}),
 'ice': ('Slows enemies and builds Cold until they Freeze. It then hits the group of enemies around a frozen target.',
         {'ice_hit': ('Ice Needle', 'A needle hits one enemy for {hit} Ice damage.', '{hit} Ice damage on hit'),
          'chill': ('Chill',
                    'Each hit slows the target by {slow_pct}% for {slow_dur} s, before control resistance is '
                    'applied.',
                    'Slows by {slow_pct}% for {slow_dur} s'),
          'freeze': ('Freeze',
                     'Each hit adds Cold. At {cold_threshold} Cold the enemy Freezes for up to {freeze} s, then gets '
                     '{freeze_immunity} s of Freeze immunity when it thaws.',
                     '{cold_threshold} Cold triggers up to {freeze} s Freeze'),
          'ice_shards': ('Ice Shards',
                         'When an enemy frozen by this rune dies, {shards} shards fly at nearby enemies. Each shard '
                         'deals {shard_dmg} Ice damage.',
                         'Frozen death: {shards} shards, {shard_dmg} damage each'),
          'frost_nova': ('Frost Ring',
                         'When an enemy Freezes, other enemies within {nova_r} tiles Freeze too. Their Freeze lasts '
                         'half the base duration.',
                         'Freeze spreads within {nova_r} tiles')}),
 'electric': ('Chains hits through a group to build Charge. It also reaches enemies outside the main chain.',
              {'electric_hit': ('Arc Strike',
                                'An arc strikes one enemy for {hit} Electric damage.',
                                '{hit} Electric damage on hit'),
               'chain': ('Chain',
                         'The hit jumps to up to {chain} more enemies. Each jump is ×{chain_power} as strong as the '
                         'jump before it.',
                         '{chain} extra targets, ×{chain_power} power per jump'),
               'conductive': ('Conductive Trace',
                              'Hits make enemies Conductive for {conduct_dur} s. Later chains and forks then favour '
                              'these targets.',
                              'Chains and forks favour Conductive targets for {conduct_dur} s'),
               'overload': ('Overload',
                            'Electric hits build Charge on the target. At {charge_max} Charge it discharges, dealing '
                            '{discharge} Electric damage and a base {shock} s Stun.',
                            'At {charge_max} Charge the tower deals {discharge} damage and Stuns for {shock} s'),
               'fork_arc': ('Forked Arc',
                            'Each time Chain jumps, it also sends one arc to another nearby enemy for '
                            "{fork_frac_pct}% of that jump's power.",
                            'Each Chain jump also sends a side arc at {fork_frac_pct}% power')}),
 'poison': ('Poison builds up on tough enemies and cuts the healing they receive. When they die, the Poison spreads.',
            {'poison_tick': ('Poison Tick',
                             'Each hit adds one Poison stack that lasts {dur} s, up to {max_stacks} stacks. Each '
                             'stack deals {dps} Poison damage per tick and ignores {op_poison_armor_bypass_pct}% of '
                             "the target's armor. Poisoned enemies heal {heal_supp_pct}% less.",
                             'Each stack: {dps} Poison damage per tick for {dur} s'),
             'toxic_stack': ('Toxic Stacks',
                             'Poison can build up to {max_stacks} stacks. Each extra stack shortens the time between '
                             'damage ticks.',
                             'Up to {max_stacks} Poison stacks; each extra stack speeds up the ticks'),
             'corrosion': ('Corrosion',
                           "Each stack of this Poison melts {acid_shred_pct}% off the target's armor; the armor "
                           'returns as the stacks fall off.',
                           'Each Poison stack melts {acid_shred_pct}% armor'),
             'contagion': ('Contagion',
                           'When this tower kills an enemy carrying its Poison, up to {contagion} enemies within '
                           '{op_poison_contagion_range} tiles get copies of the same Poison stacks with the time '
                           'they have left.',
                           'A Poison kill spreads the stacks to up to {contagion} nearby enemies'),
             'resistant_toxin': ('Lingering Poison',
                                 'When Poison is already at the stack limit, new Poison adds {persist_pct}% of a '
                                 "stack's full duration to the oldest stack. A stack never lasts longer than its "
                                 'full duration.',
                                 'At the stack cap, adds {persist_pct}% duration to the oldest stack')}),
 'water': ('Water Strike soaks enemies. Wet enemies build Water Pressure, and at full pressure Decompression releases a Pressure Wave.',
           {'water_hit': ('Water Strike',
                          'A water blast hits one enemy for {hit} Water damage.',
                          '{hit} Water damage on hit'),
            'wet': ('Soak',
                    'A hit makes the enemy Wet for {wet_dur} s: control resistance drops, Chain jumps farther from '
                    'it, and it Freezes with fewer Cold stacks. The next Burn starts shorter and uses up Wet.',
                    'Wets the enemy for {wet_dur} s'),
            'hydrostatic_head': ('Water Pressure', 'A Wet enemy builds pressure: it starts at 1 and rises by 1 every {wet_head_step_s} s, up to {wet_head_cap}. Direct hits with this effect deal {head_dmg_pct}% more damage per point of pressure.', '+{head_dmg_pct}% direct damage per pressure'),
            'decompression': ('Decompression', 'A direct hit on an enemy at full pressure ({wet_head_cap}) deals {op_decompression_head_bonus_pct}% more damage and splashes {op_decompression_splash_frac_pct}% of that hit onto enemies within {decomp_r} tiles.', 'At full pressure: +{op_decompression_head_bonus_pct}% damage and a {decomp_r}-tile splash'),
            'pressure_wave': ('Pressure Wave', 'Decompression reaches {decomp_r} tiles. Wet enemies that survive the splash gain {decomp_spread_head} pressure.', 'Splashes within {decomp_r} tiles; wet survivors gain {decomp_spread_head} pressure')}),
 'stone': ('Direct hits break armor; shards and cracks reach more enemies.',
           {'stone_hit': ('Heavy Blow',
                          'A stone hits one enemy for {hit} physical damage.',
                          '{hit} physical damage on impact'),
            'armor_shred': ('Armor Break',
                            "Each hit lowers the target's armor by {shred_pct} percentage points for {op_shred_dur} "
                            's.',
                            'Lowers armor by {shred_pct} percentage points'),
            'fragments': ('Rock Shards',
                          'Every hit throws {frags} shards at nearby enemies. Each shard deals {op_frags_frac_pct}% '
                          'of that hit’s power.',
                          '{frags} shards strike nearby enemies'),
            'fracture_line': ('Fracture Line',
                              'The hit opens a crack {op_line_length} tile(s) forward. Enemies on the crack take '
                              '{fracture_pct}% of the hit’s damage.',
                              '{fracture_pct}% of the hit’s damage along a line'),
            'concussion': ('Stagger',
                           'Each hit stuns the enemy for up to {stagger} s. Stunning the same enemy again lasts '
                           'shorter.',
                           'Stuns for up to {stagger} s')}),
 'light': ('Its beams pass through lines of enemies. It also makes enemies weaker to attacks from other towers.',
           {'light_beam': ('Beam',
                           'The beam hits instantly and deals {hit} Light damage to the target.',
                           '{hit} Light damage on contact'),
            'dazzle': ('Dazzle',
                       'Blinds the enemy for {blind_dur} s. Its control resistance drops by '
                       '{op_blind_control_resist_down_pct} points and its movement speed by up to '
                       '{op_blind_slow_pct}%.',
                       'Lowers control resistance and slows for {blind_dur} s'),
            'pierce': ('Pierce',
                       'The beam goes on through up to {pierce} more enemies in a line. Each next hit has '
                       '{op_pierce_power_pct}% of the power of the one before it.',
                       'Pierces through up to {pierce} more enemies'),
            'prism': ('Prism',
                      'The hit splits into {prism} beams that fan out at angles. Each beam can hit one enemy for '
                      '{op_prism_frac_pct}% of the original hit’s power.',
                      'Splits into {prism} side beams on hit'),
            'illuminate': ('Illuminate',
                           'Each hit applies Illumination for {op_lit_dur} s. The lit enemy takes {lit_pct}% more '
                           'damage from all towers.',
                           'Illuminated enemies take {lit_pct}% more damage')}),
 'blood': ('Moving enemies take Bleed damage and their wounds get stronger. Part of the damage passes on to linked '
           'enemies.',
           {'bleed': ('Bleed',
                      'Makes the enemy bleed for {dur} s. Each tile it moves, including pushed movement, deals '
                      '{per_tile} Blood damage.',
                      '{per_tile} Blood damage per tile moved for {dur} s'),
            'intensity': ('Wound Intensity',
                          'Every tile the enemy moves raises its wound intensity, up to {max_int}. Each level above '
                          'the first adds {op_bleed_int_step_pct}% of the base Bleed damage.',
                          'Bleed grows stronger per tile, up to {max_int} intensity'),
            'open_wound': ('Open Wound',
                           'While the enemy bleeds, each tile it moves adds {wound_ext} s to the Bleed.',
                           'Each tile moved extends Bleed by {wound_ext} s'),
            'rupture': ('Rupture',
                        'When the wound reaches its maximum intensity, it bursts for {rupture} Blood damage. Then it '
                        'drops back to its starting intensity.',
                        'Full intensity bursts for {rupture} Blood damage'),
            'arterial_link': ('Arterial Link',
                              'If another bleeding enemy is nearby, each Bleed hit passes {link_pct_pct}% of its '
                              'damage to that enemy.',
                              '{link_pct_pct}% of Bleed damage goes to a nearby bleeding enemy')}),
 'meteor': ('Meteors fall after a delay and hit groups of enemies. Craters, fragments and follow-up strikes reach '
            'more of them.',
            {'meteor_strike': ('Meteor Fall',
                               'Every {period} s a meteor falls. It lands {delay} s later and deals {hit} impact '
                               'damage.',
                               '{hit} impact damage per meteor, one every {period} s'),
             'meteor_area': ('Crater Impact',
                             'The impact hits other enemies within {area_r} tiles for {area_frac_pct}% of its '
                             'damage.',
                             '{area_frac_pct}% impact damage within {area_r} tiles'),
             'meteor_fragments': ('Sky Shrapnel',
                                  'An impact sends out {frags} fragments in different directions. Each one can hit '
                                  "an enemy at {op_frags_frac_pct}% of the impact's power.",
                                  '{frags} fragments radiate from the impact'),
             'aftershock': ('Aftershock Ring',
                            'After {op_ring_delay} s a ring expands to {op_ring_r} tile(s), hitting for {ring_pct}% '
                            "of the impact's damage.",
                            'A delayed ring deals {ring_pct}% of the impact damage'),
             'meteor_shower': ('Meteor Shower',
                               'Each main meteor sends {minis} smaller meteors into the surrounding area at '
                               '{op_shower_frac_pct}% power.',
                               'Each main meteor drops {minis} smaller meteors')}),
 'volcano': ('A temporary volcano throws lava at groups and leaves damaging pools.',
             {'lava_blob': ('Volcano Call',
                            'Raises a volcano for {life} s. It erupts every {period} s and its blobs hit for {lava} '
                            'Lava damage each.',
                            '{life} s volcano, {lava} Lava damage per blob'),
              'splash': ('Lava Splash',
                         'When a blob hits, it splashes up to {op_splash_max_targets} nearby enemies within '
                         '{splash_r} tiles for {splash_frac_pct}% of its damage.',
                         '{splash_frac_pct}% damage within {splash_r} tiles'),
              'wide_eruption': ('Double Eruption',
                                'Each eruption throws {blobs} lava blobs at different enemies when there are enough '
                                'targets.',
                                '{blobs} blobs per eruption'),
              'lava_pool': ('Lava Pool',
                            'Each blob leaves a pool for {pool_dur} s. Enemies inside take {pool_dps} Lava damage '
                            'per second.',
                            '{pool_dps} Lava damage/s for {pool_dur} s'),
              'heating_crater': ('Heating Crater',
                                 "The volcano's eruption speed increases by {ramp_pct}% for every "
                                 '{op_summon_ramp_every} s it stays alive.',
                                 'Eruption speed grows by {ramp_pct}% per step')}),
 'golem': ('A frontline summon holds enemies in place and hits groups with slams.',
           {'golem_punch': ('Golem Call',
                            'Summons a golem with {hp} base HP that grows with the wave and map. Its health drains '
                            'over {decay_s} s if enemies do not hit it; it walks to enemies and punches every '
                            '{op_summon_attack_s} s for {punch} physical damage.',
                            'Golem: {hp} base HP, {punch} damage per punch, health drops over {decay_s} s'),
            'stone_skin': ('Stone Skin',
                           'The golem takes {armor_pct}% less damage from enemy contact.',
                           'Golem takes {armor_pct}% less contact damage'),
            'ground_slam': ('Ground Slam',
                            'Every {slam_every} punches, a slam deals punch damage to grounded enemies within '
                            '{slam_r} tiles and briefly staggers them.',
                            'Slam every {slam_every} punches within {slam_r} tiles'),
            'intercept': ('Intercept',
                          'A punch holds its target for up to {intercept} s and briefly slows it.',
                          'Punches hold enemies for up to {intercept} s'),
            'quake_step': ('Quake Step',
                           'A slam sends a shock wave {quake} tiles forward, damaging and briefly stunning enemies '
                           'in its path.',
                           'Each slam sends a shock wave {quake} tiles forward')}),
 'hive': ('Beetles pick one target together, and their kills hatch more beetles.',
          {'beetle_bite': ('Hive Call',
                           'A hive’s health drains away over {decay_s} s. Its first {initial_beetles} beetles leave '
                           'together and the rest follow every {op_summon_spawn_s} s up to {beetles} in all; each '
                           'bites for {bite} physical damage every {op_summon_bite_s} s before Mother Hive.',
                           'Hive wears down for {decay_s} s; up to {beetles} beetles, {bite} damage a bite'),
           'brood': ('Brood',
                     'When a beetle from the hive kills an enemy, another beetle hatches. Beetles born from kills '
                     'cannot hatch more beetles.',
                     'A hive beetle’s kill hatches another beetle'),
           'swarm_focus': ('Swarm Focus',
                           'Beetles mark an enemy. While the mark lasts, the swarm attacks that target first.',
                           'Beetles concentrate on the marked target'),
           'swarm_relay': ('Swarm Relay',
                           'When a beetle bites for the first time, another free beetle bites the same target '
                           'straight away.',
                           'A beetle’s first bite calls in another beetle'),
           'mother_hive': ('Mother Hive',
                           'While the hive stands, its beetles bite {mother_speed_pct}% faster.',
                           'Beetles bite {mother_speed_pct}% faster')}),
 'mana': ('Turns damage dealt to enemies into mana and marks enemies for Mana Stone rewards.',
          {'mana_siphon': ('Mana Siphon',
                           'A mana bolt deals {hit} damage. Within the income budget, {siphon_pct}% of the health it '
                           'removes turns into mana.',
                           '{hit} mana damage, turns {siphon_pct}% of health removed into mana'),
           'harvest': ('Harvest Strike',
                       'The mark lasts {op_harvest_dur} s. Within the income budget, it pays {harvest} mana the next '
                       'time any tower removes health from that enemy.',
                       'The next hit that removes health pays {harvest} mana'),
           'mana_mark': ('Mana Mark',
                         'Marks the enemy for {mark_dur} s. Within the income budget, {mark_pct_pct}% of the health '
                         'any tower removes from it becomes mana.',
                         '{mark_pct_pct}% of health removed becomes mana for {mark_dur} s'),
           'mana_echo': ('Mana Echo',
                         'When a marked enemy dies, up to {echo} enemies within {op_mark_echo_range} tiles receive a '
                         'fresh Mana Mark.',
                         'Marked deaths pass the mark to up to {echo} enemies'),
           'crystallize': ('Crystallize',
                           'Each marked death adds {crystal_pct}% toward a Mana Stone. The progress is kept between '
                           'kills.',
                           'Marked deaths add {crystal_pct}% toward a Mana Stone')}),
 'wind': ('Pulls enemies together on the road, then sends attacks along the path.',
          {'wind_hit': ('Air Cut',
                        'A blade of air deals {hit} Wind damage to one enemy.',
                        '{hit} Wind damage on hit'),
           'confluence': ('Confluence',
                          'Enemies within {gather_radius} tiles of the hit along the path are pulled up to '
                          '{gather_dist} tiles toward it.',
                          'Pulls neighbours toward the hit by up to {gather_dist} tiles'),
           'countercurrent': ('Countercurrent',
                              'A path current lasts {current_dur} s and pushes enemies backward by up to '
                              '{current_dist} tiles every {current_tick_s} s.',
                              'Pushes enemies backward at regular intervals for {current_dur} s'),
           'wind_tunnel': ('Wind Tunnel',
                           'The attack runs {stream_length} tiles back along the path at {stream_frac_pct}% power. '
                           'It hits each enemy it reaches once.',
                           'Sends {stream_frac_pct}% of the attack {stream_length} tiles back'),
           'vortex': ('Vortex',
                      'The vortex lasts {vortex_dur} s. Every {vortex_tick_s} s it pulls enemies up to {vortex_dist} '
                      'tiles toward its centre and deals {vortex_frac_pct}% of the attack.',
                      'Pulls enemies to its centre and carries {vortex_frac_pct}% of the attack')})}

A_TR = {'fire': ('Düşmanları yakar. Düşmanın hareketi ve Yanma tikleri, çevresindeki düşmanlara saldırıya dönüşür.',
          {'fire_hit': ('Ateş Oku', 'Bir düşmana çarpan ok {hit} Ateş hasarı verir.', 'İsabette {hit} Ateş hasarı'),
           'burn': ('Yanma',
                    'Her isabet düşmanı {burn_dur} sn yakar. Yanma her tikte {burn_dps} Ateş hasarı verir; aynı '
                    'kuleden gelen yeni Yanma süreyi baştan başlatır.',
                    '{burn_dur} sn boyunca tikte {burn_dps} Ateş hasarı'),
           'fire_trail': ('Ateş İzi',
                          'Yanan düşman yürürken arkasında ateş bırakır. Her ateş parçası {trail_dur} sn yanar ve '
                          'saniyede {trail_dps} Ateş hasarı verir.',
                          '{trail_dur} sn süren ateş izi, saniyede {trail_dps} hasar'),
           'ember_splash': ('Köz Sıçraması',
                            'Bir düşmandaki her {ember_every} Yanma tikinde bir köz yakındaki düşmana atlar. '
                            "{ember_dmg} Ateş hasarı verir ve Yanma'yı da ona taşır.",
                            'Her {ember_every} Yanma tikinde: komşuya {ember_dmg} hasar + Yanma'),
           'heat_wave': ('Isı Dalgası',
                         'Bir düşmandaki her {heat_ticks} Yanma tikinde o düşman çevreye bir dalga salar. {heat_r} '
                         'karo içindeki diğer düşmanlara {heat_dmg} Ateş hasarı verir.',
                         '{heat_ticks} Yanma tikinde: {heat_r} karo içinde {heat_dmg} hasar')}),
 'ice': ('Düşmanları yavaşlatır ve Soğuk biriktirerek dondurur. Sonra donan hedefin çevresindeki düşman grubunu '
         'vurur.',
         {'ice_hit': ('Buz İğnesi', 'Bir düşmana çarpan iğne {hit} Buz hasarı verir.', 'İsabette {hit} Buz hasarı'),
          'chill': ('Üşütme',
                    'Her isabet hedefi {slow_dur} sn boyunca %{slow_pct} yavaşlatır; kontrol direnci bu orandan '
                    'sonra uygulanır.',
                    '{slow_dur} sn boyunca %{slow_pct} yavaşlatır'),
          'freeze': ('Donma',
                     'Her isabet Soğuk ekler. Soğuk {cold_threshold} olunca düşman en çok {freeze} sn donar; '
                     'çözülünce {freeze_immunity} sn Donma bağışıklığı kazanır.',
                     '{cold_threshold} Soğuk, en çok {freeze} sn Donma başlatır'),
          'ice_shards': ('Buz Parçaları',
                         'Bu rünün dondurduğu düşman ölünce {shards} parça yakındaki düşmanlara uçar. Her parça '
                         '{shard_dmg} Buz hasarı verir.',
                         'Donmuş ölümde {shards} parça, her biri {shard_dmg} hasar'),
          'frost_nova': ('Ayaz Halkası',
                         'Bir düşman donunca {nova_r} karo içindeki diğer düşmanlar da donar. Donmaları temel '
                         'sürenin yarısı kadar sürer.',
                         'Donma {nova_r} karo içine yayılır')}),
 'electric': ('İsabetleri bir grup içinde zincirler ve Yük biriktirir. Ana zincirin dışındaki düşmanlara da ulaşır.',
              {'electric_hit': ('Ark Vuruşu',
                                'Bir ark tek düşmana {hit} Elektrik hasarı verir.',
                                'İsabette {hit} Elektrik hasarı'),
               'chain': ('Zincir',
                         'İsabet en çok {chain} düşmana daha atlar. Her atlama, bir öncekinin ×{chain_power} katı '
                         'güçle vurur.',
                         'En çok {chain} ek hedef, sekme başına ×{chain_power} güç'),
               'conductive': ('İletken İz',
                              'İsabet düşmanı {conduct_dur} sn İletken yapar. Sonraki zincirler ve çatallar bu '
                              'hedeflere öncelik verir.',
                              'Zincir ve çatallar {conduct_dur} sn İletken hedefe öncelik verir'),
               'overload': ('Aşırı Yük',
                            'Elektrik temasları hedefte Yük biriktirir. Yük {charge_max} olunca boşalır; {discharge} '
                            'Elektrik hasarı ve temel {shock} sn Sersemletme verir.',
                            '{charge_max} Yük olunca {discharge} hasar verir ve {shock} sn Sersemletme uygular'),
               'fork_arc': ('Çatal Ark',
                            'Zincir her sekmede yakındaki başka bir düşmana, o sekmenin gücünün %{fork_frac_pct} '
                            'kadarıyla bir yan ark daha yollar.',
                            'Her Zincir sekmesi %{fork_frac_pct} güçte bir yan ark daha yollar')}),
 'poison': ('Dayanıklı düşmanlarda Zehir birikir ve aldıkları iyileşme azalır. Öldüklerinde Zehir yayılır.',
            {'poison_tick': ('Zehir Tiki',
                             'Her isabet {dur} sn süren bir Zehir yığını ekler; en çok {max_stacks} yığın '
                             'birikebilir. Her yığın her tikte {dps} Zehir hasarı verir ve hedefin zırhının '
                             '%{op_poison_armor_bypass_pct} kadarını yok sayar. Zehirli düşman %{heal_supp_pct} daha az iyileşir.',
                             'Her yığın {dur} sn boyunca tikte {dps} Zehir hasarı verir'),
             'toxic_stack': ('Zehir Yığınları',
                             'Zehir en çok {max_stacks} yığına çıkar. Her ek yığın hasar tikleri arasındaki süreyi '
                             'kısaltır.',
                             'En çok {max_stacks} Zehir yığını; her ek yığın tikleri hızlandırır'),
             'corrosion': ('Aşındırma',
                           'Bu Zehir’in her yığını düşmanın zırhından %{acid_shred_pct} eritir; yığınlar düştükçe '
                           'zırh geri gelir.',
                           'Her Zehir yığını zırhtan %{acid_shred_pct} eritir'),
             'contagion': ('Bulaşma',
                           'Bu kule kendi Zehrini taşıyan bir düşmanı öldürünce, {op_poison_contagion_range} karo '
                           'içindeki en çok {contagion} düşman aynı Zehir yığınlarını kalan süreleriyle alır.',
                           'Bu Zehirle ölen düşman, Zehri en çok {contagion} yakın düşmana bulaştırır'),
             'resistant_toxin': ('Kalıcı Zehir',
                                 'Zehir yığın sınırındayken gelen yeni Zehir, en eski yığına tam süresinin '
                                 '%{persist_pct} kadarını ekler. Yığın tam süresini aşmaz.',
                                 'Sınırda en eski yığına tam sürenin %{persist_pct} kadarını ekler')}),
 'water': ('Su darbesi düşmanları ıslatır. Islak düşmanda Su Basıncı birikir; basınç dolunca Basınç Boşalması bir Basınç Dalgası yayar.',
           {'water_hit': ('Su Vuruşu', 'Su darbesi tek düşmana {hit} Su hasarı verir.', 'İsabette {hit} Su hasarı'),
            'wet': ('Islatma',
                    'İsabet düşmana {wet_dur} sn Islaklık verir: kontrol direnci düşer, Zincir ondan daha uzağa '
                    'seker ve daha az Soğuk yığınıyla Donar. Sonraki Yanma daha kısa başlar ve Islaklığı tüketir.',
                    'Hedefi {wet_dur} sn ıslatır'),
            'hydrostatic_head': ('Su Basıncı', 'Islak düşmanda basınç birikir: 1’den başlar, her {wet_head_step_s} sn 1 artar, en çok {wet_head_cap} olur. Bu etkiyi taşıyan doğrudan isabetler her basınç için %{head_dmg_pct} fazla hasar verir.', 'Her basınç +%{head_dmg_pct} doğrudan hasar'),
            'decompression': ('Basınç Boşalması', 'Basınç dolu ({wet_head_cap}) bir düşmana doğrudan isabet %{op_decompression_head_bonus_pct} fazla hasar verir ve bu isabetin %{op_decompression_splash_frac_pct} kadarını {decomp_r} karo içindeki düşmanlara sıçratır.', 'Basınç doluyken +%{op_decompression_head_bonus_pct} hasar ve {decomp_r} karo sıçrama'),
            'pressure_wave': ('Basınç Dalgası', 'Basınç Boşalması {decomp_r} karoya ulaşır. Sıçramadan sağ çıkan ıslak düşmanların basıncı {decomp_spread_head} artar.', '{decomp_r} karoya sıçrar; sağ kalan ıslak düşmanlara +{decomp_spread_head} basınç')}),
 'stone': ('Doğrudan isabetler zırhı azaltır; taş parçaları ve çatlaklar başka düşmanlara ulaşır.',
           {'stone_hit': ('Ağır Darbe',
                          'Taş tek düşmana {hit} fiziksel hasar verir.',
                          'Çarpmada {hit} fiziksel hasar'),
            'armor_shred': ('Zırh Kırma',
                            'Her isabet hedefin zırhını {op_shred_dur} sn boyunca {shred_pct} yüzde puan azaltır.',
                            'Zırhı {shred_pct} yüzde puan azaltır'),
            'fragments': ('Taş Parçaları',
                          'Her vuruş yakındaki düşmanlara {frags} parça fırlatır. Her parça o vuruşun gücünün '
                          '%{op_frags_frac_pct} kadarını taşır.',
                          'Yakındaki düşmanlara {frags} parça çarpar'),
            'fracture_line': ('Çatlak Hattı',
                              'Vuruş, ileriye {op_line_length} karo uzanan bir çatlak açar. Çatlak üzerindeki '
                              'düşmanlar vuruş hasarının %{fracture_pct} kadarını alır.',
                              'Bir hat boyunca vuruş hasarının %{fracture_pct} kadarı'),
            'concussion': ('Sendeletme',
                           'Her vuruş düşmanı en çok {stagger} sn sersemletir. Aynı düşmanı tekrar sersemletmek daha '
                           'kısa sürer.',
                           'En çok {stagger} sn sersemletir')}),
 'light': ('Işınları düşman sıralarının içinden geçer. Ayrıca düşmanları diğer kulelerin saldırılarına karşı '
           'zayıflatır.',
           {'light_beam': ('Işın',
                           'Işın anında hedefe ulaşır ve {hit} Işık hasarı verir.',
                           'Temasta {hit} Işık hasarı'),
            'dazzle': ('Kamaştırma',
                       'Düşmana {blind_dur} sn Kamaşma uygular. Kontrol direncini {op_blind_control_resist_down_pct} '
                       'puan, hareket hızını en çok %{op_blind_slow_pct} düşürür.',
                       '{blind_dur} sn kontrol direncini düşürür ve yavaşlatır'),
            'pierce': ('Delme',
                       'Işın aynı hat üzerinde en çok {pierce} düşmandan daha geçer. Her sonraki vuruş, bir '
                       'öncekinin gücünün %{op_pierce_power_pct} kadarını taşır.',
                       'En çok {pierce} ek düşmanı deler'),
            'prism': ('Prizma',
                      'Vuruş, açılı olarak dağılan {prism} ışına ayrılır. Her ışın bir düşmana ilk vuruşun gücünün '
                      '%{op_prism_frac_pct} kadarıyla vurabilir.',
                      'Vuruşta {prism} yan ışına ayrılır'),
            'illuminate': ('Aydınlatma',
                           'Her vuruş düşmana {op_lit_dur} sn Aydınlatma uygular. Aydınlatılan düşman tüm kulelerden '
                           '%{lit_pct} fazla hasar alır.',
                           'Aydınlatılan düşmanlar %{lit_pct} fazla hasar alır')}),
 'blood': ('Hareket eden düşmanlar Kanama hasarı alır ve yaraları güçlenir. Hasarın bir kısmı bağlı düşmanlara '
           'geçer.',
           {'bleed': ('Kanama',
                      'Düşmanı {dur} sn kanatır. İtilme gibi zorunlu hareketler de dahil, gittiği her karo '
                      '{per_tile} Kan hasarı verir.',
                      '{dur} sn boyunca gidilen karo başına {per_tile} Kan hasarı'),
            'intensity': ('Yara Yoğunluğu',
                          'Düşman her karo gittiğinde yara yoğunluğu artar, en çok {max_int} olur. İlk seviyenin '
                          'üstündeki her seviye temel Kanama hasarının %{op_bleed_int_step_pct} kadarını ekler.',
                          'Kanama her karoda güçlenir, en çok {max_int} yoğunluğa çıkar'),
            'open_wound': ('Açık Yara',
                           'Düşman kanarken gittiği her karo, Kanama süresine {wound_ext} sn ekler.',
                           'Gidilen her karo Kanama süresine {wound_ext} sn ekler'),
            'rupture': ('Yırtılma',
                        'Yara en yüksek yoğunluğa ulaşınca {rupture} Kan hasarıyla patlar. Sonra başlangıç '
                        'yoğunluğuna döner.',
                        'Tam yoğunlukta {rupture} Kan hasarıyla patlar'),
            'arterial_link': ('Damar Bağı',
                              'Yakında kanayan başka bir düşman varsa, her Kanama vuruşu hasarının %{link_pct_pct} '
                              'kadarını ona aktarır.',
                              'Kanama hasarının %{link_pct_pct} kadarı yakındaki kanayana gider')}),
 'meteor': ('Göktaşları gecikmeyle düşer ve düşman gruplarına çarpar. Kraterler, parçalar ve ardından gelen vuruşlar '
            'daha fazlasına ulaşır.',
            {'meteor_strike': ('Meteor Düşüşü',
                               'Her {period} sn bir göktaşı düşer. {delay} sn sonra yere iner ve {hit} çarpma hasarı '
                               'verir.',
                               "Her {period} sn'de bir meteor düşer, tanesi {hit} çarpma hasarı verir"),
             'meteor_area': ('Krater Darbesi',
                             'Çarpma, {area_r} karo içindeki diğer düşmanlara da hasarının %{area_frac_pct} kadarını '
                             'verir.',
                             '{area_r} karo içinde %{area_frac_pct} çarpma hasarı'),
             'meteor_fragments': ('Gök Parçaları',
                                  'Çarpma {frags} parçayı farklı yönlere savurur. Her parça bir düşmana çarpma '
                                  'gücünün %{op_frags_frac_pct} kadarıyla vurabilir.',
                                  'Çarpmadan {frags} parça çevreye saçılır'),
             'aftershock': ('Artçı Halka',
                            'Çarpmadan {op_ring_delay} sn sonra bir halka {op_ring_r} karoya genişler ve ulaştığı '
                            'düşmanlara çarpma hasarının %{ring_pct} kadarını verir.',
                            'Gecikmeli halka çarpma hasarının %{ring_pct} kadarını verir'),
             'meteor_shower': ('Meteor Yağmuru',
                               'Her ana meteor çevresine %{op_shower_frac_pct} güçte {minis} küçük meteor gönderir.',
                               'Her ana meteor {minis} küçük meteor düşürür')}),
 'volcano': ('Geçici bir volkan düşmanlara lav atar ve hasar veren birikintiler bırakır.',
             {'lava_blob': ('Volkan Çağrısı',
                            '{life} sn süren bir volkan çıkarır. Volkan her {period} sn püskürür ve her lav topu '
                            '{lava} Lav hasarı verir.',
                            '{life} sn volkan, lav topu başına {lava} Lav hasarı'),
              'splash': ('Lav Sıçraması',
                         'Lav topu isabet edince {splash_r} karo içinde en çok {op_splash_max_targets} düşmana '
                         'hasarının %{splash_frac_pct} kadarıyla sıçrar.',
                         '{splash_r} karo içinde %{splash_frac_pct} hasar'),
              'wide_eruption': ('Çifte Püskürme',
                                'Her püskürmede yeterli hedef varsa {blobs} lav topu farklı düşmanlara atılır.',
                                'Püskürme başına {blobs} lav topu'),
              'lava_pool': ('Lav Birikintisi',
                            'Her lav topu {pool_dur} sn süren bir birikinti bırakır. İçindeki düşmanlar saniyede '
                            '{pool_dps} Lav hasarı alır.',
                            '{pool_dur} sn boyunca saniyede {pool_dps} Lav hasarı'),
              'heating_crater': ('Isınan Krater',
                                 "Volkan ayakta kaldığı sürece her {op_summon_ramp_every} sn'de püskürme hızı "
                                 '%{ramp_pct} artar.',
                                 'Püskürme hızı her adımda %{ramp_pct} artar')}),
 'golem': ('Ön safta düşmanları tutan ve yere vurarak gruplara hasar veren bir golem çağırır.',
           {'golem_punch': ('Golem Çağrısı',
                            'Golemin {hp} temel canı vardır ve bu can dalga ve haritayla artar. Düşman vurmazsa canı '
                            '{decay_s} sn içinde erir; golem düşmana yürür ve her {op_summon_attack_s} sn yumruk '
                            'atarak {punch} fiziksel hasar verir.',
                            'Golem: {hp} temel can, yumruk başına {punch} hasar, {decay_s} sn yıpranma'),
            'stone_skin': ('Taş Deri',
                           'Golem, düşman temasından %{armor_pct} daha az hasar alır.',
                           'Golem temastan %{armor_pct} az hasar alır'),
            'ground_slam': ('Yer Darbesi',
                            'Her {slam_every} yumrukta bir yer darbesi, {slam_r} karo içindeki yerdeki düşmanlara '
                            'yumruk hasarı verir ve onları kısa süre sersemletir.',
                            'Her {slam_every} yumrukta {slam_r} karo içinde yer darbesi'),
            'intercept': ('Yol Kesme',
                          'Yumruk hedefi en çok {intercept} sn tutar ve kısa süre yavaşlatır.',
                          'Yumruklar düşmanı en çok {intercept} sn tutar'),
            'quake_step': ('Sarsıntı Adımı',
                           'Yer darbesi {quake} karo ileri bir şok dalgası gönderir. Dalga önündeki düşmanlara hasar '
                           'verir ve onları kısa süre sersemletir.',
                           'Her yer darbesi {quake} karo ileri şok dalgası gönderir')}),
 'hive': ('Böcekler birlikte tek bir hedefe odaklanır ve öldürdükleri düşmanlardan yeni böcekler çıkar.',
          {'beetle_bite': ('Kovan Çağrısı',
                           'Kovanın canı {decay_s} sn içinde azalır. Önce {initial_beetles} böcek birlikte çıkar, '
                           'kalanlar {op_summon_spawn_s} sn arayla gelir ve toplam en çok {beetles} böcek olur; Ana '
                           'Kovan öncesinde her böcek {op_summon_bite_s} sn arayla {bite} fiziksel hasar verir.',
                           'Kovan {decay_s} sn yıpranır; en çok {beetles} böcek, ısırıkta {bite} hasar'),
           'brood': ('Üreme',
                     'Kovandan gelen böcek bir düşmanı öldürünce bir böcek daha çıkar. Öldürmeyle doğan böcekler '
                     'yeni böcek çıkaramaz.',
                     'Kovan böceği bir düşmanı öldürünce yeni bir böcek çıkar'),
           'swarm_focus': ('Sürü Odağı',
                           'Böcekler bir düşmanı işaretler. Sürü, işaret sürdükçe bu hedefe öncelik verir.',
                           'Böcekler işaretli hedefe odaklanır'),
           'swarm_relay': ('Sürü Aktarımı',
                           'Bir böcek ilk kez ısırdığında, boştaki başka bir böcek aynı hedefi hemen ısırır.',
                           'İlk ısırık başka bir böceği çağırır'),
           'mother_hive': ('Ana Kovan',
                           'Kovan ayakta kaldıkça böcekleri %{mother_speed_pct} daha hızlı ısırır.',
                           'Böcekler %{mother_speed_pct} daha hızlı ısırır')}),
 'mana': ('Düşmana verilen hasarı manaya çevirir ve düşmanları mana taşı kazancı için işaretler.',
          {'mana_siphon': ('Mana Emme',
                           'Mana oku {hit} hasar verir. Gelir bütçesi içinde, eksilttiği canın %{siphon_pct} '
                           'kadarını manaya çevirir.',
                           '{hit} mana hasarı; eksilen canın %{siphon_pct} kadarı manaya döner'),
           'harvest': ('Hasat Vuruşu',
                       'İşaret {op_harvest_dur} sn sürer. Gelir bütçesi içinde, herhangi bir kule o düşmanın canını '
                       'bir sonraki kez eksilttiğinde {harvest} mana verir.',
                       'Can eksilten sonraki isabet {harvest} mana verir'),
           'mana_mark': ('Mana İşareti',
                         'Düşmanı {mark_dur} sn işaretler. Gelir bütçesi içinde, herhangi bir kulenin ondan '
                         'eksilttiği canın %{mark_pct_pct} kadarı manaya dönüşür.',
                         '{mark_dur} sn boyunca eksilen canın %{mark_pct_pct} kadarı manaya döner'),
           'mana_echo': ('Mana Yankısı',
                         'İşaretli düşman ölünce {op_mark_echo_range} karo içindeki en çok {echo} düşman yeni bir '
                         'Mana İşareti alır.',
                         'İşaretli düşman ölünce işaret en çok {echo} düşmana geçer'),
           'crystallize': ('Kristalleşme',
                           'Her işaretli ölüm mana taşı birikimine %{crystal_pct} ekler. İlerleme öldürmeler '
                           'arasında korunur.',
                           'İşaretli ölüm mana taşı birikimine %{crystal_pct} ekler')}),
 'wind': ('Düşmanları yolda bir araya toplar, sonra saldırıları yol boyunca gönderir.',
          {'wind_hit': ('Hava Kesiği',
                        'Hava bıçağı tek düşmana {hit} Rüzgâr hasarı verir.',
                        'İsabette {hit} Rüzgâr hasarı'),
           'confluence': ('Yakınsama',
                          'Yol boyunca isabetin {gather_radius} karo yakınındaki düşmanlar, isabete doğru en çok '
                          '{gather_dist} karo çekilir.',
                          'Komşuları isabete doğru en çok {gather_dist} karo çeker'),
           'countercurrent': ('Karşı Akım',
                              'Yol akımı {current_dur} sn sürer ve her {current_tick_s} sn düşmanları en çok '
                              '{current_dist} karo geri iter.',
                              '{current_dur} sn boyunca düzenli aralıklarla geri iter'),
           'wind_tunnel': ('Rüzgâr Tüneli',
                           'Saldırı yol boyunca {stream_length} karo geriye %{stream_frac_pct} güçle gider. Ulaştığı '
                           'her düşmana bir kez vurur.',
                           "Saldırının %{stream_frac_pct}'ini {stream_length} karo geriye yollar"),
           'vortex': ('Girdap',
                      "Girdap {vortex_dur} sn sürer. Her {vortex_tick_s} sn'de düşmanları merkeze doğru en fazla "
                      "{vortex_dist} karo çeker ve saldırının %{vortex_frac_pct}'ini uygular.",
                      "Düşmanları merkezine çeker ve saldırının %{vortex_frac_pct}'ini taşır")})}

STATUS = {
 "en": {"conductive": "conductive", "focus": "swarm focus", "harvest": "harvest mark", "imprint": "imprint", "guard": "guard", "held": "held", "death_watch": "death watch"},
 "tr": {"conductive": "iletken", "focus": "sürü odağı", "harvest": "hasat izi", "imprint": "iz", "guard": "koruma", "held": "tutulma", "death_watch": "ölüm izleme"},
}
FAMILIES = {
 "en": {"Fork": "Fork", "Line": "Fracture Line", "Wave": "Shock Wave", "Ring": "Delayed Ring", "Replay": "Backflow", "Volley": "Volley",
        "Relay": "Relay", "Aura": "Command Aura", "Link": "Link", "OnDeath": "On Death", "OnKill": "On Kill", "MeteorFall": "Meteor",
        "Guard": "Guard", "Transform": "Transform"},
 "tr": {"Fork": "Çatal", "Line": "Çatlak Hat", "Wave": "Sarsıntı Dalgası", "Ring": "Gecikmeli Halka", "Replay": "Geri Akış", "Volley": "Çift Atış",
        "Relay": "Aktarım", "Aura": "Komuta Alanı", "Link": "Bağ", "OnDeath": "Ölümde", "OnKill": "Öldürmede", "MeteorFall": "Meteor",
        "Guard": "Koruma", "Transform": "Dönüşüm"},
}
MINI_KIND = {
 "en": {"SummonVolcano": "volcano", "SummonGolem": "golem", "SummonHive": "hive", "MeteorCall": "meteor"},
 "tr": {"SummonVolcano": "volkan", "SummonGolem": "golem", "SummonHive": "kovan", "MeteorCall": "meteor"},
}
# New / replaced op templates. Fields must match rune_lib.op_text.
T_EN = {'op_mana_mark': 'Marks for {dur} s. Up to the tower’s mana gain limit, {pct}% of real damage to this enemy becomes mana.',
 'op_mini': 'Calls a mini {kind} at the trigger{life}. Each eligible event summons one, with no limit by default. '
            'Its attacks apply these effects. {effects}',
 'op_summon_wear': ', wearing down over {decay_s} s',
 'op_summon_golem': 'Summons a golem with {hp} base health (scales with wave/map); its health wears down over {decay_s} s without enemy damage. Punches every {period} s. Touching enemies damage it; it fades at zero health.',
 'op_mini_meteor': 'Drops {count} {kind} that land after {delay} s. Impact: {effects}',
 'op_off_carrier': '',
 'op_field_limits': ' {cadence}',
 'op_field_event': 'Each eligible trigger creates or refreshes a field. There is no limit on active fields.',
 'op_field_icd': 'Every triggering event creates one.',
 'op_field_single_discharge': ' The field releases its graft once on the first eligible entry or after {count} accepted contacts by its owner in the same cell; its ticks do not feed it.',
 'op_summon_hive': 'Summons a hive with up to {count} beetles whose health wears down over {decay_s} s; its first {initial} beetles appear together, then one every {period} s. Beetles bite every {bite} s.',
 'op_hive_brood': ' Beetle kills hatch more beetles (hatchlings never reproduce).',
 'op_contagion': ' A kill by this tower spreads the active stacks and their remaining time to up to {count} nearby '
                 'targets.',
 'op_crystal': ' Each marked death adds {pct}% progress toward a Mana Stone.',
 'op_fork': 'Sends {count} side branches at {pct}% of the triggering event’s power{every}.',
 'op_line': 'Cracks a {length}-tile line behind the target: {pct}% to enemies on it.',
 'op_wave': 'Sends a {length}-tile shock wave: {pct}% and a {stun} s stun.',
 'op_ring': '{delay} s later a {radius}-tile ring deals {pct}% to everyone inside.',
 'op_replay': 'Repeats the whole event {delay} s later at the same spot with {pct}% strength.',
 'op_volley': 'Hurls {count} blobs at different nearby enemies at {pct}% power.',
 'op_relay': 'A nearby unit of this tower strikes the target at once at {pct}% power (no unit: a helper strike).',
 'op_meteor_fall': 'Drops {count} meteors near the target after {delay} s. {effects}',
 'op_aura': "Opens a {radius}-tile command area for {dur} s: this tower's units inside attack {pct}% faster.",
 'op_link': 'Mirrors {pct}% of the damage dealt to another affected enemy nearby.',
 'op_guard': 'Guards this tower’s allied summons ({pct}% less damage for {dur} s); without summons it wards the '
             'tower, then the castle.',
 'op_on_death': 'If the enemy dies within {dur} s: {effects}',
 'op_on_kill': 'When this event kills, a helper beetle hatches for {life} s: {effects}',
 'op_every': ' Activates once every {n} triggers.',
 'op_every_target': ' Activates once every {n} triggers per enemy.',
 'op_conductive': 'Makes the target conductive for {dur} s: arcs and forks pick it first.',
 'op_focus': "Marks the target for {dur} s: this tower's units and bounces focus it.",
 'op_harvest': 'Leaves a harvest mark for {dur} s: the next real damage yields {mana} mana.',
 'op_imprint': 'Leaves a {dur} s {element} imprint; each stack makes this tower’s damage to the target +{amp_pct}%.',
 'op_transform': 'Changes the host {status}: {changes}.',
 'op_tf_stacks': 'stacks up to {stacks}, ticking every {interval} s at full stacks',
 'op_tf_intensity': 'each tick deepens it (+{step}% per level, up to {max})',
 'op_tf_contagion': 'on a kill it caused, it spreads to {n} enemies within {range} tiles ({pct}% of the time left)',
 'op_tf_persist': 'at the cap, re-applying renews the oldest stack by {pct}%',
 'op_tf_heal': 'the enemy heals {pct}% less',
 'op_tf_wound': 'every tile walked keeps it {ext} s longer',
 'op_tf_rupture': 'it ruptures for {damage} {element} damage at full intensity or every {n} valid host events',
 'op_tf_crystal': 'marked kills carry a {pct}% mana stone chance',
 'op_tf_summon': 'Changes the host’s {kind}',
 'op_pressure': ' ({n} contacts / 6 s vs {n0} native → ×{m} per contact{total})',
 'op_pressure_total': '; ≈{total} base damage / 6 s',
 'op_effect_name': '«{name}» ',
 'op_ramp': ' Erupts {pct}% faster for every {every} s alive.',
 'op_intercept': ' Punches hold enemies for {dur} s.',
 'op_quake': ' Slams send a {length}-tile shock wave.',
 'op_relay_unit': " A beetle's first bite triggers another beetle strike.",
 'op_mother': ' Beetles bite {pct}% faster.',
 'op_golem_slam': ' Every {n} punches, slams enemies within {r} tiles for punch damage.',
 'op_hive_focus': ' Beetles focus their attacks on the marked enemy.',
 'op_burn': 'Applies Burn for {dur} s, dealing {dps} {element} damage per tick.',
 'op_poison': 'Adds one Poison stack for {dur} s, at {dps} Poison damage per stack per tick.',
 'op_bleed': 'Deals {damage} {element} damage per tile moved for {dur} s.',
 'op_charge': 'At {max} Charge stacks, discharges for {burst} {element} damage and a base {stun} s Stun.',
 'op_stun': 'Staggers for {dur} s (repeated control builds resistance).',
 'op_cold': 'Adds Cold. At {threshold} stacks, freezes for up to {freeze} s, with {immunity} s of immunity after '
            'thawing.',
 'story_no_call': 'Only {ability} is added from {rune}. Meteor Call is excluded.',
 'story_no_summon': 'Only {ability} is added from {rune}. Its summon is excluded.',
 'slot_trigger_retarget': 'Each additional target reached',
 'slot_trigger_death': 'When the affected enemy dies',
 'slot_trigger_defense': 'When an enemy damages the golem',
 'slot_trigger_spawn': 'When a kill hatches a beetle, at the enemy that died'}

T_TR = {'op_mana_mark': '{dur} sn işaretler. Kulenin mana kazanma sınırına kadar, bu düşmana verilen gerçek hasarın %{pct} kadarı manaya dönüşür.',
 'op_mini': 'Tetiklenen yerde mini {kind} çağırır{life}. Her uygun olayda bir çağrı gelir. Varsayılan durumda sınır '
            'yok. Çağrı saldırdığında şu etkileri uygular. {effects}',
 'op_summon_wear': ', {decay_s} sn içinde yıpranır',
 'op_summon_golem': '{hp} taban canlı golem çağırır (can dalga/harita ile artar); düşman hasarı almazsa {decay_s} sn içinde yıpranır. Her {period} sn’de yumruk atar. Temas eden düşmanlar canını azaltır; canı biterse söner.',
 'op_mini_meteor': '{delay} sn sonra düşen {count} {kind} indirir. Çarpma: {effects}',
 'op_off_carrier': '',
 'op_field_limits': ' {cadence}',
 'op_field_event': 'Her uygun tetiklenme bir alan oluşturur veya alanı yeniler. Etkin alan sınırı yok.',
 'op_field_icd': 'Her tetikleyen olay bir tane oluşturur.',
 'op_field_single_discharge': ' Alan ilk uygun girişte veya sahibinin aynı hücredeki {count} kabul edilmiş temasından sonra aşıyı bir kez boşaltır; kendi tikleri alanı beslemez.',
 'op_summon_hive': 'Canı {decay_s} sn içinde yıpranan, en çok {count} böcekli kovanın ilk {initial} böceği birlikte çıkar, kalanlar her {period} sn’de gelir. Böcekler her {bite} sn’de ısırır.',
 'op_hive_brood': ' Böcek öldürmeleri yeni böcek doğurur (yavrular üremez).',
 'op_contagion': ' Bu kule öldürdüğünde etkin yığınlar ve kalan süreleri yakındaki en çok {count} hedefe yayılır.',
 'op_crystal': ' Her işaretli ölüm mana taşı birikimine %{pct} ekler.',
 'op_fork': 'Tetikleyen olayın gücünün %{pct} kadarıyla {count} yan dal gönderir{every}.',
 'op_line': 'Hedefin arkasında {length} karoluk çatlak: üzerindekilere %{pct}.',
 'op_wave': '{length} karoluk sarsıntı dalgası: %{pct} ve {stun} sn sersemletme.',
 'op_ring': '{delay} sn sonra {radius} karoluk halka içindekilere %{pct} vurur.',
 'op_replay': 'Bütün olayı {delay} sn sonra aynı yerde %{pct} güçle tekrarlar.',
 'op_volley': 'Yakındaki farklı düşmanlara %{pct} güçle {count} top fırlatır.',
 'op_relay': 'Bu kulenin yakındaki bir birimi hedefe anında %{pct} güçle vurur (birim yoksa yardımcı vuruş).',
 'op_meteor_fall': '{delay} sn sonra hedefin yakınına {count} meteor düşürür. {effects}',
 'op_aura': "{dur} sn'lik {radius} karoluk komuta alanı: içindeki birimler %{pct} hızlı saldırır.",
 'op_link': 'Verilen hasarın %{pct} kadarını yakındaki etkilenmiş başka düşmana yansıtır.',
 'op_guard': 'Bu kulenin dost çağrılarını korur ({dur} sn %{pct} az hasar); çağrı yoksa kuleyi, sonra kaleyi korur.',
 'op_on_death': 'Düşman {dur} sn içinde ölürse: {effects}',
 'op_on_kill': "Bu olay öldürünce {life} sn'lik yardımcı böcek doğar: {effects}",
 'op_every': ' Her {n} tetiklemede bir çalışır.',
 'op_every_target': ' Düşman başına her {n} tetiklemede bir çalışır.',
 'op_conductive': 'Hedefi {dur} sn iletken yapar: ark ve çatallar önce onu seçer.',
 'op_focus': 'Hedefi {dur} sn işaretler: bu kulenin birimleri ve sekmeleri ona odaklanır.',
 'op_harvest': '{dur} sn hasat izi: sonraki gerçek hasar {mana} mana getirir.',
 'op_imprint': 'Hedefte {dur} sn’lik {element} izi bırakır; her yığın bu kulenin hedefe verdiği hasarı +%{amp_pct} '
               'artırır.',
 'op_transform': 'Ev sahibi {status} değişir: {changes}.',
 'op_tf_stacks': "{stacks} yığına kadar birikir, tam yığında {interval} sn'de bir tikler",
 'op_tf_intensity': 'her tik derinleştirir (seviye başına +%{step}, en çok {max})',
 'op_tf_contagion': 'kendi öldürdüğünde {range} karo içindeki {n} düşmana bulaşır (kalan sürenin %{pct})',
 'op_tf_persist': 'tavanda tekrar uygulama en eski yığını %{pct} yeniler',
 'op_tf_heal': 'düşman %{pct} az iyileşir',
 'op_tf_wound': 'yürünen her karo {ext} sn uzatır',
 'op_tf_rupture': 'tam yoğunlukta ya da her {n} geçerli konak olayında {damage} {element} hasarıyla yırtılır',
 'op_tf_crystal': 'işaretli öldürmeler %{pct} mana taşı şansı taşır',
 'op_tf_summon': 'Konağın {kind} çağrısını değiştirir',
 'op_pressure': " (6 sn'de {n} temas, doğalı {n0} → temas başına ×{m}{total})",
 'op_pressure_total': "; 6 sn'de ≈{total} temel hasar",
 'op_effect_name': '«{name}» ',
 'op_ramp': " Hayatta kaldığı her {every} sn'de %{pct} hızlı püskürür.",
 'op_intercept': ' Yumruklar düşmanı {dur} sn tutar.',
 'op_quake': ' Darbeler {length} karoluk dalga yollar.',
 'op_relay_unit': ' Böceğin ilk ısırığı ek bir böcek vuruşu doğurur.',
 'op_mother': ' Böcekler %{pct} hızlı ısırır.',
 'op_golem_slam': ' Her {n} yumrukta {r} karo içindekilere yumruk hasarıyla vurur.',
 'op_hive_focus': ' Böcekler işaretli düşmana odaklanır.',
 'op_burn': '{dur} sn Yanma uygular ve her tikte {dps} {element} hasarı verir.',
 'op_poison': '{dur} sn süren bir Zehir yığını ekler. Her yığın tikte {dps} Zehir hasarı verir.',
 'op_bleed': '{dur} sn boyunca yürünen karo başına {damage} {element} hasarı.',
 'op_charge': '{max} Yük yığınında boşalarak {burst} {element} hasarı ve temel {stun} sn Sersemletme verir.',
 'op_stun': '{dur} sn sendeletir (tekrarlanan kontrol direnç biriktirir).',
 'op_cold': 'Soğuk biriktirir. {threshold} yığında en çok {freeze} sn dondurur ve çözülünce {immunity} sn bağışıklık '
            'verir.',
 'story_no_call': '{rune} rününden yalnız {ability} eklenir. Meteor Çağrısı dahil değildir.',
 'story_no_summon': '{rune} rününden yalnız {ability} eklenir. Rünün çağrısı dahil değildir.',
 'slot_trigger_retarget': 'Ulaşılan her ek hedefte',
 'slot_trigger_death': 'Etkilenen düşman öldüğünde',
 'slot_trigger_defense': 'Düşman goleme hasar verdiğinde',
 'slot_trigger_spawn': 'Öldürme böcek doğurduğunda, ölen düşmanın yerinde'}

UI = {
 "en": {"set_dev_mode": "Developer Mode", "set_dev_mode_note": "Shows the Developer Test Map: an isolated sandbox with unlimited resources, every rune, a wave lab and diagnostics. Nothing there reaches your saves or campaign.",
        "dev_enter": "Enter Developer Test Map", "dev_exit": "Exit Developer Test Map",
        "dev_banner": "DEVELOPER SANDBOX — unlimited resources; nothing here is saved. Your campaign is parked and comes back when you exit.",
        "dev_save_disabled": "Saving is disabled in the Developer Sandbox.", "dev_leave_first": "Leave the Developer Test Map first.",
        "dev_need_build": "The Developer Test Map opens between waves, so your run can be parked safely.",
        "dev_enter_failed": "The Developer Test Map could not be opened.",
        "vnext_migrated": "This save predates Rune Kit vNext: its {grafts} grafts ({picked} picked, {legacy} legacy bundles) keep their runes and branches but now use the new mechanics. The original file was backed up next to the save."},
 "tr": {"set_dev_mode": "Geliştirici Modu", "set_dev_mode_note": "Geliştirici Test Haritasını gösterir: sınırsız kaynak, tüm rünler, dalga laboratuvarı ve tanılama içeren ayrı bir kum havuzu. Oradaki hiçbir şey kayıtlarına veya kampanyana ulaşmaz.",
        "dev_enter": "Geliştirici Test Haritasına gir", "dev_exit": "Geliştirici Test Haritasından çık",
        "dev_banner": "GELİŞTİRİCİ KUM HAVUZU — sınırsız kaynak; burada hiçbir şey kaydedilmez. Kampanyan park edildi, çıkınca geri gelir.",
        "dev_save_disabled": "Geliştirici kum havuzunda kayıt kapalı.", "dev_leave_first": "Önce Geliştirici Test Haritasından çık.",
        "dev_need_build": "Geliştirici Test Haritası dalgalar arasında açılır; böylece koşun güvenle park edilir.",
        "dev_enter_failed": "Geliştirici Test Haritası açılamadı.",
        "vnext_migrated": "Bu kayıt Rune Kit vNext'ten eski: {grafts} aşısı ({picked} seçili, {legacy} eski paket) rünlerini ve dallarını korur ama artık yeni mekaniklerle çalışır. Özgün dosya kaydın yanına yedeklendi."},
}


EFFECT = {'en': {'fire_hit': '{el} Spark',
        'burn': '{el} Burn',
        'fire_trail': '{el} Trail',
        'ember_splash': '{el} Embers',
        'heat_wave': '{el} Heat Wave',
        'ice_hit': '{el} Needle',
        'chill': 'Chilling Touch',
        'freeze': 'Freezing {el}',
        'ice_shards': '{el} Shatter',
        'frost_nova': 'Frost Ring',
        'electric_hit': '{el} Arc',
        'chain': 'Bouncing {el}',
        'conductive': 'Conductive Mark',
        'overload': '{el} Overload',
        'fork_arc': 'Forked {el}',
        'poison_tick': 'Poison Stacks',
        'toxic_stack': 'Stacking {status}',
        'corrosion': 'Corroding {status}',
        'contagion': 'Contagious {status}',
        'resistant_toxin': 'Lingering {status}',
        'water_hit': '{el} Splash',
        'wet': 'Soaking Touch',
        'hydrostatic_head': 'Water Pressure',
        'decompression': '{el} Decompression',
        'pressure_wave': '{el} Pressure Wave',
        'stone_hit': 'Heavy {el}',
        'armor_shred': 'Armor Break',
        'fragments': '{el} Shards',
        'fracture_line': '{el} Fracture',
        'concussion': 'Stagger',
        'light_beam': '{el} Beam',
        'dazzle': 'Dazzle',
        'pierce': 'Piercing {el}',
        'prism': '{el} Prism',
        'illuminate': 'Illuminate',
        'bleed': '{el} Wound',
        'intensity': 'Intensifying {status}',
        'open_wound': 'Lasting {status}',
        'rupture': 'Rupturing {status}',
        'arterial_link': 'Linked {el}',
        'meteor_strike': '{el} Meteor',
        'meteor_area': '{el} Crater',
        'meteor_fragments': '{el} Shrapnel',
        'aftershock': '{el} Aftershock',
        'meteor_shower': '{el} Meteor Rain',
        'lava_blob': '{el} Volcano',
        'splash': '{el} Splash',
        'wide_eruption': 'Twin {el} Eruption',
        'lava_pool': '{el} Pool',
        'heating_crater': 'Heating {el} Crater',
        'golem_punch': '{el} Golem',
        'stone_skin': 'Stone Guard',
        'ground_slam': '{el} Slam',
        'intercept': 'Intercepting Wall',
        'quake_step': '{el} Quake',
        'beetle_bite': '{el} Swarm',
        'brood': 'Breeding Swarm',
        'swarm_focus': 'Swarm Focus',
        'swarm_relay': 'Swarm Relay',
        'mother_hive': 'Swarm Command',
        'mana_siphon': 'Mana Siphon',
        'harvest': 'Harvest Mark',
        'mana_mark': 'Mana Mark',
        'mana_echo': 'Echoing {status}',
        'crystallize': 'Crystallizing {status}',
        'wind_hit': '{el} Air Cut',
        'confluence': '{el} Confluence',
        'countercurrent': '{el} Countercurrent',
        'wind_tunnel': '{el} Tunnel',
        'vortex': '{el} Vortex'},
 'tr': {'fire_hit': '{el} Kıvılcımı',
        'burn': '{el} Yanması',
        'fire_trail': '{el} İzi',
        'ember_splash': '{el} Közü',
        'heat_wave': '{el} Hararet Dalgası',
        'ice_hit': '{el} İğnesi',
        'chill': 'Üşüten Dokunuş',
        'freeze': 'Donduran {el}',
        'ice_shards': '{el} Parçalanması',
        'frost_nova': 'Kırağı Halkası',
        'electric_hit': '{el} Arkı',
        'chain': 'Seken {el}',
        'conductive': 'İletken İz',
        'overload': '{el} Aşırı Yükü',
        'fork_arc': 'Çatallı {el}',
        'poison_tick': 'Zehir Yığını',
        'toxic_stack': 'Biriken {status}',
        'corrosion': 'Aşındıran {status}',
        'contagion': 'Bulaşıcı {status}',
        'resistant_toxin': 'Kalıcı {status}',
        'water_hit': '{el} Sıçraması',
        'wet': 'Islatan Dokunuş',
        'hydrostatic_head': 'Su Basıncı',
        'decompression': '{el} Basınç Boşalması',
        'pressure_wave': '{el} Basınç Dalgası',
        'stone_hit': 'Ağır {el}',
        'armor_shred': 'Zırh Kırma',
        'fragments': '{el} Parçaları',
        'fracture_line': '{el} Çatlağı',
        'concussion': 'Sarsıntı',
        'light_beam': '{el} Işını',
        'dazzle': 'Kamaşma',
        'pierce': 'Delen {el}',
        'prism': '{el} Prizması',
        'illuminate': 'Aydınlatma',
        'bleed': '{el} Yarası',
        'intensity': 'Şiddetlenen {status}',
        'open_wound': 'Süren {status}',
        'rupture': 'Yırtan {status}',
        'arterial_link': 'Bağlı {el}',
        'meteor_strike': '{el} Meteoru',
        'meteor_area': '{el} Krateri',
        'meteor_fragments': '{el} Şarapneli',
        'aftershock': '{el} Artçısı',
        'meteor_shower': '{el} Meteor Yağmuru',
        'lava_blob': '{el} Volkanı',
        'splash': '{el} Sıçraması',
        'wide_eruption': 'Çift {el} Püskürmesi',
        'lava_pool': '{el} Birikintisi',
        'heating_crater': 'Kızışan {el} Krateri',
        'golem_punch': '{el} Golemi',
        'stone_skin': 'Taş Koruma',
        'ground_slam': '{el} Darbesi',
        'intercept': 'Önleyen Duvar',
        'quake_step': '{el} Depremi',
        'beetle_bite': '{el} Sürüsü',
        'brood': 'Üreyen Sürü',
        'swarm_focus': 'Sürü Odağı',
        'swarm_relay': 'Sürü Aktarımı',
        'mother_hive': 'Sürü Komutası',
        'mana_siphon': 'Mana Sifonu',
        'harvest': 'Hasat İzi',
        'mana_mark': 'Mana İşareti',
        'mana_echo': 'Yankılanan {status}',
        'crystallize': 'Kristalleşen {status}',
        'wind_hit': '{el} Hava Kesiği',
        'confluence': '{el} Kavuşması',
        'countercurrent': '{el} Ters Akımı',
        'wind_tunnel': '{el} Tüneli',
        'vortex': '{el} Hortumu'}}

EFFECT["en"].update(hydrostatic_head="Water Pressure", decompression="{el} Decompression", pressure_wave="{el} Pressure Wave")
EFFECT["tr"].update(hydrostatic_head="Su Basıncı", decompression="{el} Basınç Boşalması", pressure_wave="{el} Basınç Dalgası")


def apply(path: Path, lang: str) -> str:
    d = json.loads(path.read_text())
    src = A_EN if lang == "en" else A_TR
    for rid, (identity, abilities) in src.items():
        r = d["runes"].setdefault(rid, {"name": rid.title(), "identity": "", "abilities": {}})
        r["identity"] = identity
        ab = {}
        for aid, (name, desc, short) in abilities.items():
            ab[aid] = {"name": name, "desc": desc, "short": short, "effect": EFFECT[lang][aid]}
        r["abilities"] = ab
    labels = {
        "en": ('Water Pressure', 'Decompression', 'on enemies reached by the pressure splash',
               'A graft triggers on each enemy hit by the pressure splash.',
               'Direct hits gain +{pct}% damage per point of pressure.',
               'At full pressure, direct hits gain +{bonus}% damage and splash {share}% within {radius} tiles.',
               ' Surviving wet neighbours gain {n} pressure.'),
        "tr": ('Su Basıncı', 'Basınç Boşalması', 'basınç sıçramasının ulaştığı düşmanlarda',
               'Aşı, basınç sıçramasının vurduğu her düşmanda tetiklenir.',
               'Doğrudan isabetler her basınç için +%{pct} hasar verir.',
               'Basınç doluyken doğrudan isabetler +%{bonus} hasar verir ve hasarın %{share} kadarını {radius} karoya sıçratır.',
               ' Sağ kalan ıslak komşulara +{n} basınç.'),
    }
    reader, burst, carrier, trigger, reader_text, burst_text, spread = labels[lang]
    d["families"].update(HeadReader=reader, Decompression=burst)
    d["carriers"]["decompression_splash"] = carrier
    d["templates"].update(slot_trigger_decompression_splash=trigger, op_head_reader=reader_text,
                          op_decompression=burst_text, op_pressure_wave_spread=spread)
    d["templates"]["carrier.decompression_splash"] = carrier
    d["verbs"]["carrier.decompression_splash"] = "splash" if lang == "en" else "sıçrama"   # chain_verb "sıçrama"
    d["statuses"].update(STATUS[lang])
    d["families"].update(FAMILIES[lang])
    d["family_ops"].update({k: v for k, v in FAMILIES[lang].items() if k in ("Fork",)})
    d["mini_kind"].update(MINI_KIND[lang])
    d["templates"].update(T_EN if lang == "en" else T_TR)
    d["ui"].update(UI[lang])
    # reviewed rewrites (tools/vnext/text_overrides.json) win over the tables above
    ov = json.loads((Path(__file__).with_name("text_overrides.json")).read_text()).get(lang, {})
    for rid, rv in ov.items():
        r = d["runes"][rid]
        if "identity" in rv: r["identity"] = rv["identity"]
        for aid, fields in rv.items():
            if aid == "identity": continue
            r["abilities"][aid].update(fields)
    return json.dumps(d, ensure_ascii=False, indent=2) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    assert set(T_EN) == set(T_TR)
    for rid in A_EN:
        assert set(A_EN[rid][1]) == set(A_TR[rid][1]), rid
    bad = 0
    for path, lang in ((EN, "en"), (TR, "tr")):
        text = apply(path, lang)
        if a.check:
            if path.read_text() != text:
                print(f"{path.relative_to(ROOT)} differs", file=sys.stderr)
                bad = 1
        else:
            path.write_text(text)
            print(f"wrote {path.relative_to(ROOT)}")
    return bad


if __name__ == "__main__":
    raise SystemExit(main())

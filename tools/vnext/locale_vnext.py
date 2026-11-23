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
A_EN = {
 "fire": ("Direct heat → burn → trail → ember splash → heat wave.", {
  "fire_hit": ("Spark", "Fires a bolt that deals {hit} fire damage.", "Deals {hit} fire damage."),
  "burn": ("Burn", "Hits set the enemy on fire for {burn_dur} s: {burn_dps} fire damage every second. One burn per tower; a new hit refreshes it.", "Burns for {burn_dur} s, {burn_dps} damage per tick."),
  "fire_trail": ("Fire Trail", "Burning enemies leave a burning strip behind them. Each piece lasts {trail_dur} s and deals {trail_dps} fire damage per second to enemies standing in it.", "Burning enemies leave a {trail_dur} s fire strip ({trail_dps}/s)."),
  "ember_splash": ("Ember Splash", "Every third burn tick on an enemy throws an ember at another enemy nearby: {ember_dmg} fire damage and the same burn.", "Every 3rd burn tick: an ember jumps to a nearby enemy ({ember_dmg} damage + burn)."),
  "heat_wave": ("Heat Wave", "When one enemy has taken {heat_ticks} burn ticks, a heat wave bursts around it: {heat_dmg} fire damage within {heat_r} tiles.", "Every {heat_ticks} burn ticks on one enemy: a {heat_r}-tile heat wave ({heat_dmg} damage)."),
 }),
 "ice": ("Ice needle → chill → freeze threshold → shards → frost ring.", {
  "ice_hit": ("Ice Needle", "Fires a needle that deals {hit} ice damage.", "Deals {hit} ice damage."),
  "chill": ("Chill", "Hits slow the enemy by {slow_pct}% for {slow_dur} s.", "Slows by {slow_pct}% for {slow_dur} s."),
  "freeze": ("Freeze", "Every {cold_threshold} cold hits freeze the enemy for {freeze} s; after thawing it cannot freeze again for {freeze_immunity} s. Repeated control on the same enemy builds its resistance.", "{cold_threshold} cold hits freeze for {freeze} s."),
  "ice_shards": ("Ice Shards", "An enemy that dies while frozen shatters into {shards} shards; each deals {shard_dmg} ice damage to a nearby enemy.", "Frozen deaths shatter into {shards} shards ({shard_dmg} damage each)."),
  "frost_nova": ("Frost Ring", "When an enemy freezes, every enemy within {nova_r} tiles freezes for half as long.", "Freezing also freezes enemies within {nova_r} tiles (half duration)."),
 }),
 "electric": ("Arc → bounce → conductive trace → overload → forked arc.", {
  "electric_hit": ("Arc Strike", "Fires an arc that deals {hit} electric damage.", "Deals {hit} electric damage."),
  "chain": ("Bounce", "The hit bounces to {chain} more enemies; each bounce keeps ×{chain_power} of the previous one.", "Bounces to {chain} more enemies (×{chain_power} per bounce)."),
  "conductive": ("Conductive Trace", "Struck enemies stay conductive for {conduct_dur} s; later bounces, forks and arcs pick them first.", "Struck enemies become conductive for {conduct_dur} s: arcs pick them first."),
  "overload": ("Overload", "Every {charge_max} electric contacts on the same enemy discharge: {discharge} electric damage and a {shock} s shock.", "Every {charge_max} contacts on one enemy: {discharge} damage + {shock} s shock."),
  "fork_arc": ("Forked Arc", "Every bounced enemy also throws one side arc at another nearby enemy ({fork_frac_pct}% of the bounce).", "Each bounce forks one side arc ({fork_frac_pct}%)."),
 }),
 "poison": ("Poison tick → stacking → healing pressure → contagion → resistant toxin.", {
  "poison_tick": ("Poison Tick", "Hits add a poison stack for {dur} s: {dps} poison damage per stack every second, partly ignoring armor. Up to {max_stacks} stacks.", "Adds a poison stack ({dps}/s each, up to {max_stacks})."),
  "toxic_stack": ("Toxic Stacks", "Poison can build up to {max_stacks} stacks; every extra stack makes it tick faster.", "Up to {max_stacks} stacks; more stacks tick faster."),
  "heal_suppression": ("Healing Pressure", "Poisoned enemies receive {heal_supp_pct}% less healing.", "Poisoned enemies heal {heal_supp_pct}% less."),
  "contagion": ("Contagion", "An enemy killed by poison passes at least one stack and half of the remaining time to the {contagion} nearest enemies.", "Poison kills spread poison to {contagion} nearby enemies."),
  "resistant_toxin": ("Resistant Toxin", "At the stack cap, new applications are not wasted: they renew the oldest stack by {persist_pct}% of its duration.", "At the cap, re-applying renews the oldest stack by {persist_pct}%."),
 }),
 "water": ("Water strike → soak → push back → backflow → tide.", {
  "water_hit": ("Water Strike", "Fires a water blast that deals {hit} water damage.", "Deals {hit} water damage."),
  "wet": ("Soak", "Hits soak the enemy for {wet_dur} s: wet enemies conduct electricity, freeze sooner and burn shorter.", "Soaks for {wet_dur} s."),
  "push": ("Push Back", "Hits push the enemy back {push} tiles along its path.", "Pushes back {push} tiles."),
  "backflow": ("Backflow", "0.8 s after a hit the water flows back over the same spot with {backflow_pct}% strength.", "The hit repeats 0.8 s later at {backflow_pct}% strength."),
  "wave": ("Tide", "Each hit sends a wave around the target: {wave_frac_pct}% of the hit (with soak and push) to enemies within {tide_r} tiles.", "Waves {wave_frac_pct}% of the hit around the target ({tide_r} tiles)."),
 }),
 "stone": ("Heavy blow → armor break → rock shards → fracture line → stagger.", {
  "stone_hit": ("Heavy Blow", "Throws a heavy stone that deals {hit} physical damage.", "Deals {hit} physical damage."),
  "armor_shred": ("Armor Break", "Hits reduce the enemy's armor by {shred_pct}% for 3 s.", "Reduces armor by {shred_pct}% for 3 s."),
  "fragments": ("Rock Shards", "On impact, {frags} rock shards fly at nearby enemies, each with 40% of the hit.", "{frags} shards hit nearby enemies (40% each)."),
  "fracture_line": ("Fracture Line", "The impact cracks the ground for 1 tile behind the target: enemies on the crack take {fracture_pct}% of the hit.", "Cracks a 1-tile line behind the target ({fracture_pct}%)."),
  "concussion": ("Stagger", "Hits stagger the enemy for {stagger} s. Repeated control builds resistance.", "Staggers for {stagger} s."),
 }),
 "light": ("Beam → dazzle → pierce → prism → illuminate.", {
  "light_beam": ("Beam", "Fires a beam that deals {hit} light damage instantly.", "Deals {hit} light damage."),
  "dazzle": ("Dazzle", "Dazzled enemies hit 30% less accurately and their support effects are 15% weaker for {blind_dur} s.", "Dazzles for {blind_dur} s."),
  "pierce": ("Pierce", "The beam goes on through {pierce} more enemies in line (×0.6 each).", "Pierces {pierce} more enemies (×0.6)."),
  "prism": ("Prism", "After the hit the beam splits into {prism} side beams, each with 35% of the hit.", "Splits into {prism} side beams (35% each)."),
  "illuminate": ("Illuminate", "Illuminated enemies take {lit_pct}% more damage from every tower for 3 s.", "Illuminated enemies take +{lit_pct}% damage from all towers."),
 }),
 "blood": ("Bleed → intensity → open wound → rupture → arterial link.", {
  "bleed": ("Bleed", "For {dur} s the enemy takes {per_tile} blood damage for every tile it moves; forced moves count.", "{per_tile} damage per tile moved for {dur} s."),
  "intensity": ("Intensity", "Every tile bled deepens the same wound: +25% damage per level, up to {max_int} levels. No new stacks.", "The wound deepens per tile: +25% per level, up to {max_int}."),
  "open_wound": ("Open Wound", "Every tile moved keeps the wound open {wound_ext} s longer.", "Each tile moved adds {wound_ext} s."),
  "rupture": ("Rupture", "At full intensity the wound ruptures for {rupture} blood damage and starts over.", "At full intensity: ruptures for {rupture} damage."),
  "arterial_link": ("Arterial Link", "{link_pct_pct}% of each bleed hit is mirrored onto another bleeding enemy nearby.", "Mirrors {link_pct_pct}% of bleed damage to a nearby bleeding enemy."),
 }),
 "meteor": ("Meteor fall → crater → sky shrapnel → aftershock ring → meteor shower.", {
  "meteor_strike": ("Meteor Fall", "Calls a big meteor every {period} s; it lands {delay} s later for {hit} impact damage.", "A meteor every {period} s: {hit} damage."),
  "meteor_area": ("Crater Impact", "Impacts deal {area_frac_pct}% damage within {area_r} tiles.", "{area_frac_pct}% damage within {area_r} tiles."),
  "meteor_fragments": ("Sky Shrapnel", "Each impact throws {frags} shrapnel pieces outward in a ring; each hits the nearest enemy in its direction for 40%.", "{frags} radial shrapnel pieces (40% each)."),
  "aftershock": ("Aftershock Ring", "0.7 s after impact a ring rolls out to 1 tile: {ring_pct}% damage to everyone inside.", "0.7 s later a 1-tile ring deals {ring_pct}%."),
  "meteor_shower": ("Meteor Shower", "{minis} small meteors land around each main meteor, each with 40% of its damage.", "{minis} extra small meteors per meteor (40% each)."),
 }),
 "volcano": ("Volcano call → lava splash → double eruption → lava pool → heating crater.", {
  "lava_blob": ("Volcano Call", "Raises a volcano beside the path for {life} s that hurls lava blobs every {period} s ({lava} lava damage).", "A {life} s volcano: lava every {period} s ({lava})."),
  "splash": ("Lava Splash", "Lava blobs splash {splash_frac_pct}% damage within {splash_r} tiles.", "Blobs splash {splash_frac_pct}% within {splash_r} tiles."),
  "wide_eruption": ("Double Eruption", "Every eruption hurls {blobs} blobs at different enemies.", "Each eruption fires {blobs} blobs."),
  "lava_pool": ("Lava Pool", "Blobs leave a lava pool for {pool_dur} s: {pool_dps} lava damage per second to enemies in it.", "Blobs leave a {pool_dur} s lava pool ({pool_dps}/s)."),
  "heating_crater": ("Heating Crater", "The volcano erupts {ramp_pct}% faster for every 2 s it stays alive.", "+{ramp_pct}% eruption speed per 2 s alive."),
 }),
 "golem": ("Golem call → stone skin → ground slam → intercept → quake step.", {
  "golem_punch": ("Golem Call", "Summons a golem for {life} s with {hp} health that walks to enemies and punches every second for {punch} physical damage.", "A {life} s golem punching for {punch}."),
  "stone_skin": ("Stone Skin", "The golem takes {armor_pct}% less contact damage.", "Golem takes {armor_pct}% less damage."),
  "ground_slam": ("Ground Slam", "Every 3rd punch slams the ground: punch damage to enemies within {slam_r} tiles.", "Every 3rd punch slams {slam_r} tiles."),
  "intercept": ("Intercept", "Punched enemies are held for {intercept} s and slowed while they push past.", "Punches hold enemies for {intercept} s."),
  "quake_step": ("Quake Step", "Every slam sends a shock wave {quake} tile forward that damages and briefly stuns.", "Slams send a {quake}-tile shock wave."),
 }),
 "hive": ("Hive call → reproduction → swarm focus → swarm relay → mother hive.", {
  "beetle_bite": ("Hive Call", "Places a hive for {life} s that releases {beetles} beetles; each bites every second for {bite} physical damage.", "A {life} s hive with {beetles} beetles ({bite} per bite)."),
  "brood": ("Reproduction", "A beetle kill hatches one more beetle. Hatchlings never reproduce themselves.", "Beetle kills hatch a beetle."),
  "swarm_focus": ("Swarm Focus", "Beetles mark one enemy and all attack it until it falls.", "Beetles focus the marked enemy."),
  "swarm_relay": ("Swarm Relay", "A beetle's first bite lets another beetle strike the same enemy at once.", "First bites trigger an extra beetle strike."),
  "mother_hive": ("Mother Hive", "While the hive lives its beetles bite {mother_speed_pct}% faster.", "Beetles bite {mother_speed_pct}% faster."),
 }),
 "mana": ("Mana siphon → harvest strike → mana mark → mana echo → crystallize.", {
  "mana_siphon": ("Mana Siphon", "Fires an arcane bolt ({hit} damage); {siphon_pct}% of the damage that really removes health becomes mana.", "{hit} damage; {siphon_pct}% of real damage becomes mana."),
  "harvest": ("Harvest Strike", "Leaves a harvest mark for 3 s: the next real damage from any tower to that enemy yields {harvest} mana.", "Marks for 3 s: the next real hit yields {harvest} mana."),
  "mana_mark": ("Mana Mark", "For {mark_dur} s, {mark_pct_pct}% of real damage other towers deal to the marked enemy becomes mana.", "Marks for {mark_dur} s: {mark_pct_pct}% of others' real damage becomes mana."),
  "mana_echo": ("Mana Echo", "When a marked enemy dies, its mark jumps to {echo} enemies within 1 tile with the time it had left.", "Marks jump to {echo} enemies on death."),
  "crystallize": ("Crystallize", "Marked kills carry a {crystal_pct}% mana stone chance (accumulated, one reward per enemy).", "{crystal_pct}% mana stone chance per marked kill."),
 }),
}

A_TR = {
 "fire": ("Doğrudan ısı → yanma → iz → köz sıçraması → hararet dalgası.", {
  "fire_hit": ("Kıvılcım", "{hit} ateş hasarı veren bir mermi atar.", "{hit} ateş hasarı verir."),
  "burn": ("Yanma", "İsabet düşmanı {burn_dur} sn tutuşturur: her saniye {burn_dps} ateş hasarı. Kule başına tek yanma; yeni isabet yeniler.", "{burn_dur} sn yakar, tik başına {burn_dps} hasar."),
  "fire_trail": ("Ateş İzi", "Yanan düşman arkasında yanan bir şerit bırakır. Her parça {trail_dur} sn sürer, içindekilere saniyede {trail_dps} ateş hasarı verir.", "Yanan düşman {trail_dur} sn'lik ateş izi bırakır ({trail_dps}/sn)."),
  "ember_splash": ("Köz Sıçraması", "Bir düşmandaki her üçüncü yanma tikinde yakındaki başka düşmana köz sıçrar: {ember_dmg} ateş hasarı ve aynı yanma.", "Her 3. yanma tikinde köz yakındakine sıçrar ({ember_dmg} hasar + yanma)."),
  "heat_wave": ("Hararet Dalgası", "Bir düşman {heat_ticks} yanma tiki aldığında çevresinde hararet dalgası patlar: {heat_r} karo içinde {heat_dmg} ateş hasarı.", "Bir düşmanda her {heat_ticks} tikte {heat_r} karo dalga ({heat_dmg} hasar)."),
 }),
 "ice": ("Buz iğnesi → üşütme → donma eşiği → buz parçaları → kırağı halkası.", {
  "ice_hit": ("Buz İğnesi", "{hit} buz hasarı veren bir iğne atar.", "{hit} buz hasarı verir."),
  "chill": ("Üşütme", "İsabet düşmanı {slow_dur} sn %{slow_pct} yavaşlatır.", "{slow_dur} sn %{slow_pct} yavaşlatır."),
  "freeze": ("Donma Eşiği", "Her {cold_threshold} soğuk isabet düşmanı {freeze} sn dondurur; çözüldükten sonra {freeze_immunity} sn yeniden donmaz. Aynı düşmana tekrarlanan kontrol direnç biriktirir.", "{cold_threshold} soğuk isabet {freeze} sn dondurur."),
  "ice_shards": ("Buz Parçaları", "Donmuşken ölen düşman {shards} parçaya ayrılır; her biri yakındaki bir düşmana {shard_dmg} buz hasarı verir.", "Donmuş ölümler {shards} parçaya ayrılır (her biri {shard_dmg})."),
  "frost_nova": ("Kırağı Halkası", "Bir düşman donduğunda {nova_r} karo içindeki herkes yarı süre donar.", "Donma {nova_r} karodaki düşmanları da yarı süre dondurur."),
 }),
 "electric": ("Ark → sekme → iletken iz → aşırı yük → çatal ark.", {
  "electric_hit": ("Ark Vuruşu", "{hit} elektrik hasarı veren bir ark atar.", "{hit} elektrik hasarı verir."),
  "chain": ("Sekme", "İsabet {chain} düşmana daha seker; her sekme öncekinin ×{chain_power} katını taşır.", "{chain} düşmana daha seker (sekme başına ×{chain_power})."),
  "conductive": ("İletken İz", "Çarpılan düşman {conduct_dur} sn iletken kalır; sonraki sekme, çatal ve arklar önce onu seçer.", "Çarpılan düşman {conduct_dur} sn iletken: arklar önce onu seçer."),
  "overload": ("Aşırı Yük", "Aynı düşmana her {charge_max} elektrik temasında boşalma: {discharge} elektrik hasarı ve {shock} sn şok.", "Bir düşmana her {charge_max} temasta {discharge} hasar + {shock} sn şok."),
  "fork_arc": ("Çatal Ark", "Seken her düşman yakındaki başka bir düşmana bir yan ark atar (sekmenin %{fork_frac_pct} gücü).", "Her sekme bir yan ark atar (%{fork_frac_pct})."),
 }),
 "poison": ("Zehir tiki → yığılma → iyileşme baskısı → bulaşma → dirençli toksin.", {
  "poison_tick": ("Zehir Tiki", "İsabet {dur} sn'lik bir zehir yığını ekler: yığın başına saniyede {dps} zehir hasarı, zırhı kısmen yok sayar. En çok {max_stacks} yığın.", "Zehir yığını ekler (her biri {dps}/sn, en çok {max_stacks})."),
  "toxic_stack": ("Yığılma", "Zehir {max_stacks} yığına kadar birikir; her ek yığın tikleri hızlandırır.", "{max_stacks} yığına kadar; yığın arttıkça tik hızlanır."),
  "heal_suppression": ("İyileşme Baskısı", "Zehirli düşman %{heal_supp_pct} daha az iyileşir.", "Zehirliler %{heal_supp_pct} az iyileşir."),
  "contagion": ("Bulaşma", "Zehirden ölen düşman en yakın {contagion} düşmana en az bir yığını ve kalan sürenin yarısını geçirir.", "Zehir ölümleri {contagion} yakına zehir bulaştırır."),
  "resistant_toxin": ("Dirençli Toksin", "Tavandayken yeni uygulamalar boşa gitmez: en eski yığını sürenin %{persist_pct} kadar yeniler.", "Tavanda tekrar uygulama en eski yığını %{persist_pct} yeniler."),
 }),
 "water": ("Su darbesi → ıslatma → geri itiş → geri akış → gelgit.", {
  "water_hit": ("Su Darbesi", "{hit} su hasarı veren bir su topu atar.", "{hit} su hasarı verir."),
  "wet": ("Islatma", "İsabet {wet_dur} sn ıslatır: ıslak düşman elektriği iletir, daha çabuk donar, daha kısa yanar.", "{wet_dur} sn ıslatır."),
  "push": ("Geri İtiş", "İsabet düşmanı yolunda {push} karo geri iter.", "{push} karo geri iter."),
  "backflow": ("Geri Akış", "İsabetten 0,8 sn sonra su aynı yere %{backflow_pct} güçle geri akar.", "İsabet 0,8 sn sonra %{backflow_pct} güçle tekrarlar."),
  "wave": ("Gelgit", "Her isabet hedefin çevresine dalga yollar: {tide_r} karo içindekilere isabetin %{wave_frac_pct} kadarı (ıslatma ve itişle).", "İsabetin %{wave_frac_pct} kadarını {tide_r} karoya dalgalar."),
 }),
 "stone": ("Ağır darbe → zırh aşındırma → kaya parçaları → çatlak hat → sarsıntı.", {
  "stone_hit": ("Ağır Darbe", "{hit} fiziksel hasar veren ağır bir taş atar.", "{hit} fiziksel hasar verir."),
  "armor_shred": ("Zırh Aşındırma", "İsabet düşmanın zırhını 3 sn %{shred_pct} azaltır.", "Zırhı 3 sn %{shred_pct} azaltır."),
  "fragments": ("Kaya Parçaları", "Çarpınca {frags} kaya parçası yakındaki düşmanlara uçar, her biri isabetin %40'ı.", "{frags} parça yakınlara çarpar (her biri %40)."),
  "fracture_line": ("Çatlak Hat", "Çarpma hedefin arkasında 1 karoluk zemini çatlatır: çatlaktakiler isabetin %{fracture_pct} kadarını alır.", "Hedefin arkasında 1 karoluk çatlak (%{fracture_pct})."),
  "concussion": ("Sarsıntı", "İsabet düşmanı {stagger} sn sendeletir. Tekrarlanan kontrol direnç biriktirir.", "{stagger} sn sendeletir."),
 }),
 "light": ("Işın → kamaşma → delme → prizma → aydınlatma.", {
  "light_beam": ("Işın", "Anında {hit} ışık hasarı veren bir ışın atar.", "{hit} ışık hasarı verir."),
  "dazzle": ("Kamaşma", "Kamaşan düşman {blind_dur} sn %30 daha az isabet eder, destek etkileri %15 zayıflar.", "{blind_dur} sn kamaştırır."),
  "pierce": ("Delme", "Işın hizadaki {pierce} düşmandan daha geçer (her biri ×0,6).", "{pierce} düşmanı daha deler (×0,6)."),
  "prism": ("Prizma", "İsabetten sonra ışın {prism} yan ışına ayrılır, her biri isabetin %35'i.", "{prism} yan ışına ayrılır (her biri %35)."),
  "illuminate": ("Aydınlatma", "Aydınlatılan düşman 3 sn her kuleden %{lit_pct} fazla hasar alır.", "Aydınlatılan düşman tüm kulelerden +%{lit_pct} hasar alır."),
 }),
 "blood": ("Kanama → yoğunluk → açık yara → yırtılma → atardamar bağı.", {
  "bleed": ("Kanama", "{dur} sn boyunca düşman yürüdüğü her karoda {per_tile} kan hasarı alır; zorla hareket de sayılır.", "{dur} sn karo başına {per_tile} hasar."),
  "intensity": ("Yoğunluk", "Kanayan her karo aynı yarayı derinleştirir: seviye başına +%25 hasar, en çok {max_int}. Yeni yığın yok.", "Yara karo başına derinleşir: seviye başına +%25, en çok {max_int}."),
  "open_wound": ("Açık Yara", "Yürünen her karo yarayı {wound_ext} sn daha açık tutar.", "Her karo {wound_ext} sn ekler."),
  "rupture": ("Yırtılma", "Tam yoğunlukta yara {rupture} kan hasarıyla yırtılır ve baştan başlar.", "Tam yoğunlukta {rupture} hasarla yırtılır."),
  "arterial_link": ("Atardamar Bağı", "Her kanama vuruşunun %{link_pct_pct} kadarı yakındaki başka bir kanayan düşmana yansır.", "Kanama hasarının %{link_pct_pct} kadarı yakındaki kanayana yansır."),
 }),
 "meteor": ("Meteor düşüşü → krater → gök şarapneli → artçı halka → meteor yağmuru.", {
  "meteor_strike": ("Meteor Düşüşü", "Her {period} sn'de büyük bir meteor çağırır; {delay} sn sonra düşer, {hit} çarpma hasarı verir.", "Her {period} sn bir meteor: {hit} hasar."),
  "meteor_area": ("Krater Darbesi", "Çarpmalar {area_r} karo içinde %{area_frac_pct} hasar verir.", "{area_r} karo içinde %{area_frac_pct} hasar."),
  "meteor_fragments": ("Gök Şarapneli", "Her çarpma dışarıya halka şeklinde {frags} şarapnel atar; her biri kendi yönündeki en yakın düşmana %40 vurur.", "{frags} radyal şarapnel (her biri %40)."),
  "aftershock": ("Artçı Halka", "Çarpmadan 0,7 sn sonra 1 karoya yayılan bir halka içindekilere %{ring_pct} hasar verir.", "0,7 sn sonra 1 karoluk halka %{ring_pct} vurur."),
  "meteor_shower": ("Meteor Yağmuru", "Her ana meteorun çevresine {minis} küçük meteor düşer, her biri onun hasarının %40'ı.", "Meteor başına {minis} küçük meteor (her biri %40)."),
 }),
 "volcano": ("Volkan çağrısı → lav sıçraması → çift püskürme → lav birikintisi → kızışan krater.", {
  "lava_blob": ("Volkan Çağrısı", "Yol kenarına {life} sn yaşayan bir volkan çıkarır; her {period} sn'de lav topu atar ({lava} lav hasarı).", "{life} sn volkan: her {period} sn lav ({lava})."),
  "splash": ("Lav Sıçraması", "Lav topları {splash_r} karo içine %{splash_frac_pct} hasar sıçratır.", "Toplar {splash_r} karoya %{splash_frac_pct} sıçrar."),
  "wide_eruption": ("Çift Püskürme", "Her püskürme farklı düşmanlara {blobs} top atar.", "Her püskürme {blobs} top atar."),
  "lava_pool": ("Lav Birikintisi", "Toplar {pool_dur} sn'lik lav birikintisi bırakır: içindekilere saniyede {pool_dps} lav hasarı.", "Toplar {pool_dur} sn lav birikintisi bırakır ({pool_dps}/sn)."),
  "heating_crater": ("Kızışan Krater", "Volkan hayatta kaldığı her 2 sn'de %{ramp_pct} daha hızlı püskürür.", "Her 2 sn'de püskürme hızı +%{ramp_pct}."),
 }),
 "golem": ("Golem çağrısı → taş deri → zemin darbesi → önleme → deprem adımı.", {
  "golem_punch": ("Golem Çağrısı", "{life} sn'lik, {hp} canlı bir golem çağırır; düşmanlara yürür, her saniye {punch} fiziksel hasarla yumruklar.", "{life} sn golem, yumruk {punch}."),
  "stone_skin": ("Taş Deri", "Golem %{armor_pct} daha az temas hasarı alır.", "Golem %{armor_pct} az hasar alır."),
  "ground_slam": ("Zemin Darbesi", "Her 3. yumruk yere vurur: {slam_r} karo içindekilere yumruk hasarı.", "Her 3. yumruk {slam_r} karoya vurur."),
  "intercept": ("Önleme", "Yumruklanan düşman {intercept} sn tutulur, geçerken yavaşlar.", "Yumruk düşmanı {intercept} sn tutar."),
  "quake_step": ("Deprem Adımı", "Her zemin darbesi {quake} karo ileri giden, hasar veren ve kısa sersemleten bir dalga yollar.", "Darbeler {quake} karoluk dalga yollar."),
 }),
 "hive": ("Kovan çağrısı → üreme → sürü odağı → sürü aktarımı → ana kovan.", {
  "beetle_bite": ("Kovan Çağrısı", "{life} sn'lik bir kovan kurar, {beetles} böcek salar; her biri saniyede bir {bite} fiziksel hasarla ısırır.", "{life} sn kovan, {beetles} böcek (ısırık {bite})."),
  "brood": ("Üreme", "Böcek öldürdüğünde bir böcek daha doğar. Yavrular kendileri üremez.", "Böcek öldürmeleri böcek doğurur."),
  "swarm_focus": ("Sürü Odağı", "Böcekler bir düşmanı işaretler, o düşene kadar hep ona saldırır.", "Böcekler işaretliye odaklanır."),
  "swarm_relay": ("Sürü Aktarımı", "Bir böceğin ilk ısırığı başka bir böceğe aynı düşmana anında vurma fırsatı verir.", "İlk ısırıklar ek bir böcek vuruşu doğurur."),
  "mother_hive": ("Ana Kovan", "Kovan yaşadıkça böcekleri %{mother_speed_pct} daha hızlı ısırır.", "Böcekler %{mother_speed_pct} daha hızlı ısırır."),
 }),
 "mana": ("Mana sifonu → hasat vuruşu → mana işareti → mana yankısı → kristalleşme.", {
  "mana_siphon": ("Mana Sifonu", "Arkan bir mermi atar ({hit} hasar); gerçekten can götüren hasarın %{siphon_pct} kadarı manaya döner.", "{hit} hasar; gerçek hasarın %{siphon_pct} kadarı mana olur."),
  "harvest": ("Hasat Vuruşu", "3 sn'lik hasat izi bırakır: herhangi bir kulenin o düşmana vereceği sonraki gerçek hasar {harvest} mana getirir.", "3 sn iz: sonraki gerçek isabet {harvest} mana getirir."),
  "mana_mark": ("Mana İşareti", "{mark_dur} sn boyunca diğer kulelerin işaretli düşmana verdiği gerçek hasarın %{mark_pct_pct} kadarı mana olur.", "{mark_dur} sn işaret: başkalarının gerçek hasarının %{mark_pct_pct} kadarı mana olur."),
  "mana_echo": ("Mana Yankısı", "İşaretli düşman ölünce işareti kalan süresiyle 1 karo içindeki {echo} düşmana atlar.", "Ölümde işaret {echo} düşmana atlar."),
  "crystallize": ("Kristalleşme", "İşaretli öldürmeler %{crystal_pct} mana taşı şansı taşır (birikir, düşman başına tek ödül).", "İşaretli öldürme başına %{crystal_pct} mana taşı şansı."),
 }),
}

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
T_EN = {
 "op_mini": "Summons a real {kind} at the event{life}. Each attack: {effects} Every triggering event summons one; no cooldown and no limit.",
 "op_mini_meteor": "Drops {count} {kind} that land after {delay} s. Impact: {effects}",
 "op_off_carrier": "",
 "op_field_limits": " {cadence}",
 "op_field_event": "Every triggering event creates one; there is no limit on fields.",
 "op_field_icd": "Every triggering event creates one.",
 "op_hive_brood": " Beetle kills hatch more beetles (hatchlings never reproduce).",
 "op_contagion": " On a kill it caused, spreads to {pct} nearby enemies.",
 "op_crystal": " Marked kills carry a {count}% mana stone chance.",
 "op_fork": "Forks {count} side branch(es) to nearby enemies with {pct}% of the event{every}.",
 "op_line": "Cracks a {length}-tile line behind the target: {pct}% to enemies on it.",
 "op_wave": "Sends a {length}-tile shock wave: {pct}% and a {stun} s stun.",
 "op_ring": "{delay} s later a {radius}-tile ring deals {pct}% to everyone inside.",
 "op_replay": "Repeats the whole event {delay} s later at the same spot with {pct}% strength.",
 "op_volley": "Hurls {count} blobs at different nearby enemies.",
 "op_relay": "A nearby unit of this tower strikes the target at once (no unit: a helper strike).",
 "op_meteor_fall": "Drops {count} meteor(s) near the target; each lands after {delay} s. Impact: {effects}",
 "op_aura": "Opens a {radius}-tile command area for {dur} s: this tower's units inside attack {pct}% faster.",
 "op_link": "Mirrors {pct}% of the damage dealt to another affected enemy nearby.",
 "op_guard": "Guards this tower's golems nearby ({pct}% less damage for {dur} s); without golems it wards the castle.",
 "op_on_death": "If the enemy dies within {dur} s: {effects}",
 "op_on_kill": "When this event kills, a helper beetle hatches for {life} s: {effects}",
 "op_every": " (every {n} events)",
 "op_every_target": " (every {n} events on the same enemy)",
 "op_conductive": "Makes the target conductive for {dur} s: arcs and forks pick it first.",
 "op_focus": "Marks the target for {dur} s: this tower's units and bounces focus it.",
 "op_harvest": "Leaves a harvest mark for {dur} s: the next real damage yields {mana} mana.",
 "op_imprint": "Leaves a {dur} s {element} imprint on the target (carries the grafted mechanic).",
 "op_transform": "Changes the host {status}: {changes}.",
 "op_tf_stacks": "stacks up to {stacks}, ticking every {interval} s at full stacks",
 "op_tf_intensity": "each tick deepens it (+{step}% per level, up to {max})",
 "op_tf_contagion": "on a kill it caused, it spreads to {n} enemies within {range} tiles ({pct}% of the time left)",
 "op_tf_persist": "at the cap, re-applying renews the oldest stack by {pct}%",
 "op_tf_heal": "the enemy heals {pct}% less",
 "op_tf_wound": "every tile walked keeps it {ext} s longer",
 "op_tf_rupture": "it ruptures for {damage} {element} damage at full intensity or every {n} ticks",
 "op_tf_crystal": "kills it caused carry a {pct}% mana stone chance",
 "op_tf_summon": "the host {kind} gains it",
 "op_pressure": " ({n} contacts / 6 s vs {n0} native → ×{m} per contact{total})",
 "op_pressure_total": "; ≈{total} base damage / 6 s",
 "op_effect_name": "«{name}» ",
 "op_ramp": " Erupts {pct}% faster for every {every} s alive.",
 "op_intercept": " Punches hold enemies for {dur} s.",
 "op_quake": " Slams send a {length}-tile shock wave.",
 "op_relay_unit": " A beetle's first bite triggers another beetle strike.",
 "op_mother": " Beetles bite {pct}% faster.",
 "op_golem_slam": " Every {n} punches, slams enemies within {r} tiles for punch damage.",
 "op_hive_focus": " Beetles focus their attacks on the marked enemy.",
 "op_burn": "Burns for {dur} s, dealing {dps} {element} damage per tick.",
 "op_poison": "Adds a poison stack for {dur} s, dealing {dps} damage per stack per second.",
 "op_bleed": "Deals {damage} {element} damage per tile moved for {dur} s.",
 "op_charge": "Every {max} contacts discharge for +{burst} {element} damage and a {stun} s shock.",
 "op_stun": "Staggers for {dur} s (repeated control builds resistance).",
 "op_cold": "Freezes for {freeze} s at {threshold} cold (repeated control builds resistance).",
 "story_no_call": "Only {ability} was picked: the {rune} rune's own meteor call is not included.",
 "story_no_summon": "Only {ability} was picked: no extra {rune} is summoned.",
 "slot_trigger_retarget": "Grafts trigger on each new target.",
 "slot_trigger_death": "Grafts trigger when the affected enemy dies.",
 "slot_trigger_defense": "Damage taken by the golem triggers grafts on its attacker.",
 "slot_trigger_spawn": "Grafts trigger on the enemy that caused the birth.",
}
T_TR = {
 "op_mini": "Olay noktasında gerçek bir {kind} çağırır{life}. Her saldırı: {effects} Her tetikleyen olay bir tane çağırır; bekleme süresi ve sınır yok.",
 "op_mini_meteor": "{delay} sn sonra düşen {count} {kind} indirir. Çarpma: {effects}",
 "op_off_carrier": "",
 "op_field_limits": " {cadence}",
 "op_field_event": "Her tetikleyen olay bir tane oluşturur; alan sınırı yok.",
 "op_field_icd": "Her tetikleyen olay bir tane oluşturur.",
 "op_hive_brood": " Böcek öldürmeleri yeni böcek doğurur (yavrular üremez).",
 "op_contagion": " Kendi öldürdüğünde yakındaki {pct} düşmana bulaşır.",
 "op_crystal": " İşaretli öldürmeler %{count} mana taşı şansı taşır.",
 "op_fork": "Olayın %{pct} gücüyle yakındaki düşmanlara {count} yan dal atar{every}.",
 "op_line": "Hedefin arkasında {length} karoluk çatlak: üzerindekilere %{pct}.",
 "op_wave": "{length} karoluk sarsıntı dalgası: %{pct} ve {stun} sn sersemletme.",
 "op_ring": "{delay} sn sonra {radius} karoluk halka içindekilere %{pct} vurur.",
 "op_replay": "Bütün olayı {delay} sn sonra aynı yerde %{pct} güçle tekrarlar.",
 "op_volley": "Yakındaki farklı düşmanlara {count} top fırlatır.",
 "op_relay": "Bu kulenin yakındaki bir birimi hedefe anında vurur (birim yoksa yardımcı vuruş).",
 "op_meteor_fall": "Hedefin yanına {count} meteor indirir; her biri {delay} sn sonra düşer. Çarpma: {effects}",
 "op_aura": "{dur} sn'lik {radius} karoluk komuta alanı: içindeki birimler %{pct} hızlı saldırır.",
 "op_link": "Verilen hasarın %{pct} kadarını yakındaki etkilenmiş başka düşmana yansıtır.",
 "op_guard": "Yakındaki golemleri korur ({dur} sn %{pct} az hasar); golem yoksa kaleyi korur.",
 "op_on_death": "Düşman {dur} sn içinde ölürse: {effects}",
 "op_on_kill": "Bu olay öldürünce {life} sn'lik yardımcı böcek doğar: {effects}",
 "op_every": " ({n} olayda bir)",
 "op_every_target": " (aynı düşmanda {n} olayda bir)",
 "op_conductive": "Hedefi {dur} sn iletken yapar: ark ve çatallar önce onu seçer.",
 "op_focus": "Hedefi {dur} sn işaretler: bu kulenin birimleri ve sekmeleri ona odaklanır.",
 "op_harvest": "{dur} sn hasat izi: sonraki gerçek hasar {mana} mana getirir.",
 "op_imprint": "Hedefte {dur} sn'lik {element} izi bırakır (aşılanan mekaniği taşır).",
 "op_transform": "Ev sahibi {status} değişir: {changes}.",
 "op_tf_stacks": "{stacks} yığına kadar birikir, tam yığında {interval} sn'de bir tikler",
 "op_tf_intensity": "her tik derinleştirir (seviye başına +%{step}, en çok {max})",
 "op_tf_contagion": "kendi öldürdüğünde {range} karo içindeki {n} düşmana bulaşır (kalan sürenin %{pct})",
 "op_tf_persist": "tavanda tekrar uygulama en eski yığını %{pct} yeniler",
 "op_tf_heal": "düşman %{pct} az iyileşir",
 "op_tf_wound": "yürünen her karo {ext} sn uzatır",
 "op_tf_rupture": "tam yoğunlukta ya da her {n} tikte {damage} {element} hasarıyla yırtılır",
 "op_tf_crystal": "kendi öldürmeleri %{pct} mana taşı şansı taşır",
 "op_tf_summon": "ev sahibi {kind} bunu kazanır",
 "op_pressure": " (6 sn'de {n} temas, doğalı {n0} → temas başına ×{m}{total})",
 "op_pressure_total": "; 6 sn'de ≈{total} temel hasar",
 "op_effect_name": "«{name}» ",
 "op_ramp": " Hayatta kaldığı her {every} sn'de %{pct} hızlı püskürür.",
 "op_intercept": " Yumruklar düşmanı {dur} sn tutar.",
 "op_quake": " Darbeler {length} karoluk dalga yollar.",
 "op_relay_unit": " Böceğin ilk ısırığı ek bir böcek vuruşu doğurur.",
 "op_mother": " Böcekler %{pct} hızlı ısırır.",
 "op_golem_slam": " Her {n} yumrukta {r} karo içindekilere yumruk hasarıyla vurur.",
 "op_hive_focus": " Böcekler işaretli düşmana odaklanır.",
 "op_burn": "{dur} sn yakar, tik başına {dps} {element} hasarı.",
 "op_poison": "{dur} sn'lik zehir yığını ekler, yığın başına saniyede {dps} hasar.",
 "op_bleed": "{dur} sn boyunca yürünen karo başına {damage} {element} hasarı.",
 "op_charge": "Her {max} temasta boşalır: +{burst} {element} hasarı ve {stun} sn şok.",
 "op_stun": "{dur} sn sendeletir (tekrarlanan kontrol direnç biriktirir).",
 "op_cold": "{threshold} soğukta {freeze} sn dondurur (tekrarlanan kontrol direnç biriktirir).",
 "story_no_call": "Yalnız {ability} seçildi: {rune} rününün kendi meteor çağrısı dahil değil.",
 "story_no_summon": "Yalnız {ability} seçildi: ek {rune} çağrılmaz.",
 "slot_trigger_retarget": "Aşılar her yeni hedefte tetiklenir.",
 "slot_trigger_death": "Aşılar etkilenen düşman öldüğünde tetiklenir.",
 "slot_trigger_defense": "Golemin aldığı hasar saldırganında aşıları tetikler.",
 "slot_trigger_spawn": "Aşılar doğuşa neden olan düşmanda tetiklenir.",
}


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


EFFECT = {"en": {'fire_hit': '{el} Spark', 'burn': '{el} Burn', 'fire_trail': '{el} Trail', 'ember_splash': '{el} Embers', 'heat_wave': '{el} Heat Wave', 'ice_hit': '{el} Needle', 'chill': 'Chilling Touch', 'freeze': 'Freezing {el}', 'ice_shards': '{el} Shatter', 'frost_nova': 'Frost Ring', 'electric_hit': '{el} Arc', 'chain': 'Bouncing {el}', 'conductive': 'Conductive Mark', 'overload': '{el} Overload', 'fork_arc': 'Forked {el}', 'poison_tick': 'Poison Stacks', 'toxic_stack': 'Stacking {status}', 'heal_suppression': 'Suppressing {status}', 'contagion': 'Contagious {status}', 'resistant_toxin': 'Lingering {status}', 'water_hit': '{el} Splash', 'wet': 'Soaking Touch', 'push': 'Push Back', 'backflow': '{el} Backflow', 'wave': '{el} Tide', 'stone_hit': 'Heavy {el}', 'armor_shred': 'Armor Break', 'fragments': '{el} Shards', 'fracture_line': '{el} Fracture', 'concussion': 'Stagger', 'light_beam': '{el} Beam', 'dazzle': 'Dazzle', 'pierce': 'Piercing {el}', 'prism': '{el} Prism', 'illuminate': 'Illuminate', 'bleed': '{el} Wound', 'intensity': 'Intensifying {status}', 'open_wound': 'Lasting {status}', 'rupture': 'Rupturing {status}', 'arterial_link': 'Linked {el}', 'meteor_strike': '{el} Meteor', 'meteor_area': '{el} Crater', 'meteor_fragments': '{el} Shrapnel', 'aftershock': '{el} Aftershock', 'meteor_shower': '{el} Meteor Rain', 'lava_blob': '{el} Volcano', 'splash': '{el} Splash', 'wide_eruption': 'Twin {el} Eruption', 'lava_pool': '{el} Pool', 'heating_crater': 'Heating {el} Crater', 'golem_punch': '{el} Golem', 'stone_skin': 'Stone Guard', 'ground_slam': '{el} Slam', 'intercept': 'Intercepting Wall', 'quake_step': '{el} Quake', 'beetle_bite': '{el} Swarm', 'brood': 'Breeding Swarm', 'swarm_focus': 'Swarm Focus', 'swarm_relay': 'Swarm Relay', 'mother_hive': 'Swarm Command', 'mana_siphon': 'Mana Siphon', 'harvest': 'Harvest Mark', 'mana_mark': 'Mana Mark', 'mana_echo': 'Echoing {status}', 'crystallize': 'Crystallizing {status}'}, "tr": {'fire_hit': '{el} Kıvılcımı', 'burn': '{el} Yanması', 'fire_trail': '{el} İzi', 'ember_splash': '{el} Közü', 'heat_wave': '{el} Hararet Dalgası', 'ice_hit': '{el} İğnesi', 'chill': 'Üşüten Dokunuş', 'freeze': 'Donduran {el}', 'ice_shards': '{el} Parçalanması', 'frost_nova': 'Kırağı Halkası', 'electric_hit': '{el} Arkı', 'chain': 'Seken {el}', 'conductive': 'İletken İz', 'overload': '{el} Aşırı Yükü', 'fork_arc': 'Çatallı {el}', 'poison_tick': 'Zehir Yığını', 'toxic_stack': 'Biriken {status}', 'heal_suppression': 'Baskılayan {status}', 'contagion': 'Bulaşıcı {status}', 'resistant_toxin': 'Kalıcı {status}', 'water_hit': '{el} Sıçraması', 'wet': 'Islatan Dokunuş', 'push': 'Geri İtiş', 'backflow': '{el} Geri Akışı', 'wave': '{el} Gelgiti', 'stone_hit': 'Ağır {el}', 'armor_shred': 'Zırh Kırma', 'fragments': '{el} Parçaları', 'fracture_line': '{el} Çatlağı', 'concussion': 'Sarsıntı', 'light_beam': '{el} Işını', 'dazzle': 'Kamaşma', 'pierce': 'Delen {el}', 'prism': '{el} Prizması', 'illuminate': 'Aydınlatma', 'bleed': '{el} Yarası', 'intensity': 'Şiddetlenen {status}', 'open_wound': 'Süren {status}', 'rupture': 'Yırtan {status}', 'arterial_link': 'Bağlı {el}', 'meteor_strike': '{el} Meteoru', 'meteor_area': '{el} Krateri', 'meteor_fragments': '{el} Şarapneli', 'aftershock': '{el} Artçısı', 'meteor_shower': '{el} Meteor Yağmuru', 'lava_blob': '{el} Volkanı', 'splash': '{el} Sıçraması', 'wide_eruption': 'Çift {el} Püskürmesi', 'lava_pool': '{el} Birikintisi', 'heating_crater': 'Kızışan {el} Krateri', 'golem_punch': '{el} Golemi', 'stone_skin': 'Taş Koruma', 'ground_slam': '{el} Darbesi', 'intercept': 'Önleyen Duvar', 'quake_step': '{el} Depremi', 'beetle_bite': '{el} Sürüsü', 'brood': 'Üreyen Sürü', 'swarm_focus': 'Sürü Odağı', 'swarm_relay': 'Sürü Aktarımı', 'mother_hive': 'Sürü Komutası', 'mana_siphon': 'Mana Sifonu', 'harvest': 'Hasat İzi', 'mana_mark': 'Mana İşareti', 'mana_echo': 'Yankılanan {status}', 'crystallize': 'Kristalleşen {status}'}}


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
    d["statuses"].update(STATUS[lang])
    d["families"].update(FAMILIES[lang])
    d["family_ops"].update({k: v for k, v in FAMILIES[lang].items() if k in ("Fork",)})
    d["mini_kind"].update(MINI_KIND[lang])
    d["templates"].update(T_EN if lang == "en" else T_TR)
    d["ui"].update(UI[lang])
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

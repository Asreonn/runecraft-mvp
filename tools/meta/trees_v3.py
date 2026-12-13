#!/usr/bin/env python3
"""Skill trees v3 (ST3, Claude 2026-11-23; user prompt RuneCraft_Iki_Skill_Tree_Rework_Uygulama_Promptu.md,
design + report docs/design/skill_trees_v3.md).

ONE composition, two trees, two economies, two state models:
  * Grace / Lütuf (DOWN from the centre): permanent content + feature unlocks, bought with Grace points (+1 per player
    level; the level comes from the account's settled real kill total). The whole tree is completable.
  * Specialization / Uzmanlık (UP from the centre): build tree, HRP allocated / refunded for free between runs; the
    allocation cap (progression rules `spec.points_cap`) is far below the tree total, so builds choose routes.

Every node is typed data: id, tree, category, branch, tier, cost, prerequisites (any-of: one owned/active neighbour
towards the root), excludes (explicit exclusive groups), tags, effects (generic modifier / unlock entries read by
scripts/meta/build_mods.gd and scripts/unlocks.gd — no per-node code), eligibility (derived-state requirements),
ui (name key, icon, position), migration_key (v1/v2 node ids or old effect ids this node replaces).

Writes data/meta/grace_v3.json, data/meta/spec_v3.json and the EN/TR names (scripts/locale/{en,tr}.json "ui"
keys st3_<id>). Deterministic. Run: python3 tools/meta/trees_v3.py
"""
import argparse
import json
import math
import os
from pathlib import Path

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
P = lambda *a: os.path.join(ROOT, *a)

# ----------------------------------------------------------------------------------------------- helpers

def fx(stat, kind, value, **flt):
    """One modifier: stat, kind (flat | inc | more | set | flag), value, optional context filter."""
    e = {"stat": stat, "kind": kind, "value": value}
    if flt:
        e["filter"] = flt
    return e


def flag(effect_id, **params):
    """Switch on an existing run effect (scripts/meta/spec_effects.gd) with its params."""
    return {"stat": "effect_flag", "kind": "flag", "value": effect_id, "params": params}


def unlock(category, value):
    return {"stat": "unlock", "kind": "unlock", "category": category, "value": value}


# ----------------------------------------------------------------------------------------------- GRACE (down)
# (id, branch, tier, cost, parents, tr, en, effects, extra)
#   start_open: owned for free from the start (the game's current starting content)
#   requirements: account experience gates (G4 / G5 kept from F4: meta_rules grade_gates)

RUNE_TR = {"fire": "Ateş", "water": "Su", "electric": "Elektrik", "ice": "Buz", "poison": "Zehir", "stone": "Taş",
           "wind": "Rüzgâr", "light": "Işık", "blood": "Kan", "meteor": "Meteor", "volcano": "Volkan", "golem": "Golem",
           "hive": "Kovan", "mana": "Mana"}
RUNE_EN = {"fire": "Fire", "water": "Water", "electric": "Electric", "ice": "Ice", "poison": "Poison", "stone": "Stone",
           "wind": "Wind", "light": "Light", "blood": "Blood", "meteor": "Meteor", "volcano": "Volcano", "golem": "Golem",
           "hive": "Hive", "mana": "Mana"}
BODY_TR = {"hunter": "Avcı", "ricochet": "Sekme", "prism": "Prizma", "sentinel": "Nöbetçi", "piercer": "Delici",
           "marker": "İşaretçi", "resonance": "Rezonans", "bell": "Çan", "harvest": "Hasat", "trapper": "Tuzakçı",
           "rhythm": "Ritim", "current": "Akıntı", "disruptor": "Bozucu", "executioner": "Cellat"}
BODY_EN = {"hunter": "Hunter", "ricochet": "Ricochet", "prism": "Prism", "sentinel": "Sentinel", "piercer": "Piercer",
           "marker": "Marker", "resonance": "Resonance", "bell": "Bell", "harvest": "Harvest", "trapper": "Trapper",
           "rhythm": "Rhythm", "current": "Current", "disruptor": "Disruptor", "executioner": "Executioner"}

GRACE = []


def g(i, branch, tier, cost, parents, tr, en, effects, **extra):
    GRACE.append(dict(id=i, branch=branch, tier=tier, cost=cost, parents=parents, tr=tr, en=en, effects=effects, **extra))


g("G00", "core", 0, 0, [], "Lütuf Çekirdeği", "Grace Core", [], start_open=True, migration=["D00"])

# Runes: one node per rune (the four starting runes are start-open anchors); themed visual clusters
for r, mig in [("fire", None), ("water", None), ("electric", None), ("ice", None)]:
    g("GR_" + r, "runes", 1, 0, ["G00"], RUNE_TR[r] + " Rünü", RUNE_EN[r] + " Rune", [unlock("rune_family", r)],
      start_open=True, sub="elements", icon="rune:" + r)
RUNE_NODES = [  # (rune, sub-cluster, cost, parent, old Grace id)
    ("poison", "nature", 1, "GR_water", "DR02"), ("stone", "nature", 1, "GR_poison", "DR03"), ("wind", "nature", 1, "GR_stone", "DR04"),
    ("light", "spirit", 1, "GR_electric", "DR09"), ("blood", "spirit", 1, "GR_light", "DR05"), ("mana", "spirit", 2, "GR_blood", "DR23"),
    ("meteor", "ruin", 1, "GR_fire", "DR06"), ("volcano", "ruin", 2, "GR_meteor", "DR24"),
    ("golem", "summon", 1, "GR_ice", "DR10"), ("hive", "summon", 2, "GR_golem", "DR10"),
]
for r, sub, cost, parent, mig in RUNE_NODES:
    g("GR_" + r, "runes", 2, cost, [parent], RUNE_TR[r] + " Rünü", RUNE_EN[r] + " Rune", [unlock("rune_family", r)],
      sub=sub, icon="rune:" + r, migration=[mig])
g("GR_G4", "runes", 3, 2, ["GR_poison", "GR_light", "GR_meteor", "GR_golem"], "Rün Derecesi IV", "Rune Grade IV",
  [unlock("max_rune_grade", 4)], requirements="DR13", migration=["DR13"], sub="grades")
g("GR_G5", "runes", 4, 3, ["GR_G4"], "Rün Derecesi V", "Rune Grade V", [unlock("max_rune_grade", 5)],
  requirements="DR14", migration=["DR14"], sub="grades")
g("GR_D2", "runes", 3, 1, ["GR_fire", "GR_water", "GR_electric", "GR_ice"], "İkinci Aşı Katmanı", "Second Graft Layer",
  [unlock("max_graft_depth", 2)], migration=["DF03"], sub="grades")
g("GR_D3", "runes", 4, 2, ["GR_D2"], "Derin Aşı Katmanı", "Deep Graft Layer", [unlock("max_graft_depth", 3)],
  migration=["DF04"], sub="grades")

# Tower bodies: one node per body (four start-open), clustered by role; Legendary access is its own node
for b in ["hunter", "ricochet", "prism", "sentinel"]:
    g("GT_" + b, "towers", 1, 0, ["G00"], BODY_TR[b] + " Gövdesi", BODY_EN[b] + " Body", [unlock("body", b)],
      start_open=True, sub="start", icon="body:" + b)
BODY_NODES = [  # (body, role cluster, cost, parent, old id)
    ("piercer", "precision", 1, "GT_hunter", "DT02"), ("rhythm", "precision", 1, "GT_piercer", "DT04"),
    ("trapper", "control", 1, "GT_sentinel", "DT03"), ("current", "control", 1, "GT_trapper", "DT03"),
    ("disruptor", "control", 2, "GT_current", "DT21"),
    ("marker", "support", 1, "GT_prism", "DT05"), ("resonance", "support", 2, "GT_marker", "DT06"), ("bell", "support", 2, "GT_resonance", "DT07"),
    ("harvest", "precision", 1, "GT_ricochet", "DT20"),
]
for b, sub, cost, parent, mig in BODY_NODES:
    g("GT_" + b, "towers", 2, cost, [parent], BODY_TR[b] + " Gövdesi", BODY_EN[b] + " Body", [unlock("body", b)],
      sub=sub, icon="body:" + b, migration=[mig])
g("GT_LEG", "towers", 3, 2, ["GT_rhythm", "GT_disruptor", "GT_bell", "GT_harvest"], "Efsanevi Mimari", "Legendary Architecture",
  [unlock("rarity", "legendary")], migration=["DT14"], sub="rarity")
g("GT_executioner", "towers", 4, 2, ["GT_LEG"], "Cellat Gövdesi", "Executioner Body", [unlock("body", "executioner")],
  sub="rarity", icon="body:executioner", migration=["DT14"])
g("GT_B4", "towers", 3, 2, ["GT_piercer", "GT_trapper", "GT_marker", "GT_harvest"], "Kule Derecesi IV", "Tower Grade IV",
  [unlock("max_body_grade", 4)], requirements="DT10", migration=["DT10"], sub="grades")
g("GT_B5", "towers", 4, 3, ["GT_B4"], "Kule Derecesi V", "Tower Grade V", [unlock("max_body_grade", 5)],
  requirements="DT11", migration=["DT11"], sub="grades")

# Supporter bodies (2026-11-24, data/supporter_bodies_v1.json, docs/design/supporter/): one unlock node each, their own
# "supporter" sub-branch. Çekirdek is the early access node (1 point from the core); Alan Rezonatörü also opens from the
# old Rezonans aura body (the tree's existing "support" line, any-of prerequisite). Legendary Takımyıldız still needs
# GT_LEG's rarity access to drop, like every legendary body.
SUP = json.load(open(os.path.join(ROOT, "data", "supporter_bodies_v1.json")))["bodies"]
SUPPORTER_NODES = [  # (body, cost, parents)
    ("support_core", 1, ["G00"]),
    ("support_horizon", 1, ["GT_support_core"]), ("support_director", 1, ["GT_support_core"]), ("support_pulse", 1, ["GT_support_core"]),
    ("support_annulus", 1, ["GT_support_horizon"]), ("support_twins", 1, ["GT_support_director"]),
    ("support_accumulator", 1, ["GT_support_pulse"]), ("support_resonator", 1, ["GT_support_pulse", "GT_resonance"]),
    ("support_crossing", 1, ["GT_support_annulus"]), ("support_tracker", 1, ["GT_support_twins"]), ("support_weaver", 1, ["GT_support_twins"]),
    ("support_sacrifice", 2, ["GT_support_tracker"]), ("support_threshold", 2, ["GT_support_accumulator"]),
    ("support_constellation", 2, ["GT_support_crossing", "GT_support_weaver"]),
]
for b, cost, parents in SUPPORTER_NODES:
    g("GT_" + b, "towers", 1 if parents == ["G00"] else 2, cost, parents, SUP[b]["tr"] + " Gövdesi", SUP[b]["en"] + " Body",
      [unlock("body", b)], sub="supporter", icon="body:" + b)

# Artifacts: first relic, rarity archives, family packages (each a real catalogue group).
# Quality pass 2026-11-27 (user-approved contract §2): every run starts with ARTIFACT_BASE_SLOTS (6) open relic slots
# (data/meta/progression_v1.json artifacts.base_slots, applied in scripts/meta/tree_engine.gd derived()), so GA_first no
# longer grants 2 slots and the old GA_slot3..GA_slot6 nodes are gone (an owner of one gets its points back
# automatically: grace_spent() only counts nodes that exist). The real maximum stays 8: Relic Slot 7 and 8 remain.
# Final polish 2026-11-27 (review forwarded by the user: "İlk Kutsal Eser başlangıçta açık olsun"): GA_first is open
# from the start at no cost, so a clean profile already earns common basic relics from the first camp boss; rarity
# archives and family packages stay Grace purchases. Owners get its 1 point back (grace_spent counts the cost, now 0).
g("GA_first", "artifacts", 1, 0, ["G00"], "İlk Kutsal Eser", "First Sacred Relic",
  [unlock("artifacts", "common"), unlock("artifact_group", "basic")], migration=["DA01", "DA02"], sub="slots", start_open=True)
prev = "GA_first"
for n in range(7, 9):
    g("GA_slot%d" % n, "artifacts", n - 5, 2, [prev], "%d. Eser Yuvası" % n, "Relic Slot %d" % n,
      [unlock("artifact_slots", n)], migration=["DA0%d" % n], sub="slots")
    prev = "GA_slot%d" % n
g("GA_rare", "artifacts", 2, 1, ["GA_first"], "Nadir Eser Arşivi", "Rare Relic Archive", [unlock("artifact_rarity", "rare")], migration=["DA14"], sub="rarity")
g("GA_epic", "artifacts", 3, 2, ["GA_rare"], "Destansı Eser Arşivi", "Epic Relic Archive", [unlock("artifact_rarity", "epic")], migration=["DA15"], sub="rarity")
g("GA_legendary", "artifacts", 4, 3, ["GA_epic"], "Efsanevi Eser Arşivi", "Legendary Relic Archive", [unlock("artifact_rarity", "legendary")], migration=["DA16"], sub="rarity")
for key, tr, en, parent in [("combat", "Savaş Eserleri", "War Relics", "GA_first"), ("fire", "Kor Ustalığı Eserleri", "Ember Mastery Relics", "GA_combat"),
                            ("chain", "Zincir Ustalığı Eserleri", "Chain Mastery Relics", "GA_combat"),
                            ("poison", "Zehir Ustalığı Eserleri", "Poison Mastery Relics", "GA_combat"),
                            ("graft", "Aşı Ustalığı Eserleri", "Graft Mastery Relics", "GA_combat"),
                            ("tower", "Kule Ustalığı Eserleri", "Tower Mastery Relics", "GA_combat")]:
    g("GA_" + key, "artifacts", 2 if key == "combat" else 3, 1, [parent], tr, en, [unlock("artifact_group", key)], sub="families")

# Merchants: each real V2 merchant its own node (the rune trader is open from the start) + base hosting
g("GM_rune_trader", "merchants", 1, 0, ["G00"], "Rün Taciri", "Rune Trader", [unlock("merchant", "rune_trader")], start_open=True, sub="types")
g("GM_tower_architect", "merchants", 2, 1, ["GM_rune_trader"], "Kule Mimarı", "Tower Architect", [unlock("merchant", "tower_architect")], sub="types")
g("GM_gambler", "merchants", 2, 1, ["GM_rune_trader"], "Kumarbaz", "Gambler", [unlock("merchant", "gambler")], sub="types")
g("GM_relic_dealer", "merchants", 3, 1, ["GM_tower_architect", "GM_gambler"], "Eser Sahafı", "Relic Dealer",
  [unlock("merchant", "relic_dealer"), unlock("flag", "merchant_relic_dealer")], migration=["DM08"], sub="types",
  eligibility={"requires_grace": "GA_first"})
g("GM_host1", "merchants", 2, 1, ["GM_rune_trader"], "Kale Konukluğu", "Castle Hosting", [unlock("merchant_hosts", 1)], sub="base")
g("GM_host2", "merchants", 3, 2, ["GM_host1"], "İkinci Konuk Tüccar", "Second Guest Merchant", [unlock("merchant_hosts", 2)], sub="base")

# Play features (only real optional features; damage info / stats / readability stay free for everyone)
g("GF_targeting", "features", 1, 1, ["G00"], "Nişan Talimatları", "Targeting Orders",
  [unlock("feature", "targeting"), unlock("flag", "targeting_policies")], migration=["DT15"], sub="play",
  grants=["target.run_default", "target.bulk_change", "target.poison_modes"])
g("GF_reroll", "features", 2, 1, ["GF_targeting", "GM_tower_architect"], "Pazar Yenileme", "Market Reroll",
  [unlock("feature", "shop_reroll")], sub="play")
g("GF_speed5", "features", 2, 1, ["GF_targeting"], "5× Hız", "5× Speed", [unlock("feature", "speed5")], sub="play")

# ----------------------------------------------------------------------------------------------- SPEC (up)
SPEC = []


def s(i, sector, tier, parents, tr, en, effects, **extra):
    cost = {"small": 1, "notable": 2, "keystone": 3}[tier]
    SPEC.append(dict(id=i, branch=sector, tier=tier, cost=extra.pop("cost", cost), parents=parents, tr=tr, en=en, effects=effects, **extra))


s("S00", "core", "small", [], "Kader Geçidi", "Fate Crossing", [], cost=0, root=True, migration=["U00"])

# I — DoT / Tick (+ Fire, Poison, Blood)
s("SD1", "dot", "small", ["S00"], "Kor Bilgisi", "Ember Lore", [fx("damage", "inc", 0.08, dot=True)])
s("SD2", "dot", "small", ["SD1"], "Uzun Yanış", "Long Burn", [fx("dot_duration", "inc", 0.12)])
s("SD3", "dot", "notable", ["SD2"], "Tik Ustalığı", "Tick Mastery", [fx("dot_tick_rate", "more", 0.25)])
s("SD4", "dot", "small", ["SD3"], "Süren Acı", "Lingering Pain", [fx("damage", "inc", 0.08, dot=True)])
s("SD5", "dot", "notable", ["SD4"], "Derin Yara", "Deep Wound", [fx("dot_max_stacks", "flat", 1)])
s("SD6", "dot", "keystone", ["SD5"], "Hızlı Çürüme", "Rapid Decay",
  [fx("dot_tick_rate", "more", 1.0), fx("damage", "more", -0.4, dot=True)], excludes="dot_tempo")
s("SD7", "dot", "keystone", ["SD5"], "Ağır Çürüme", "Heavy Decay",
  [fx("dot_tick_rate", "more", -0.34), fx("damage", "more", 0.6, dot=True)], excludes="dot_tempo")
s("SDF1", "dot", "small", ["SD2"], "Ateş Dili", "Tongue of Fire", [fx("damage", "inc", 0.12, status="burn")], rune="fire")
s("SDF2", "dot", "notable", ["SDF1"], "Kor Yatağı", "Ember Bed", [fx("dot_duration", "inc", 0.25, status="burn")], rune="fire")
s("SDP1", "dot", "small", ["SD4"], "Sinsi Zehir", "Insidious Venom", [fx("damage", "inc", 0.12, status="poison")], rune="poison")
s("SDP2", "dot", "notable", ["SDP1"], "Zehir Baskısı", "Venom Pressure", [fx("dot_max_stacks", "flat", 1, status="poison")], rune="poison")
s("SDB1", "dot", "small", ["SD3"], "Kan Bağı", "Blood Bond", [fx("damage", "inc", 0.12, status="bleed")], rune="blood")
s("SDB2", "dot", "notable", ["SDB1"], "Açık Damar", "Open Vein", [fx("dot_duration", "inc", 0.25, status="bleed")], rune="blood")

# II — Area / fields (+ Meteor, Volcano)
s("SA1", "area", "small", ["S00"], "Geniş Adım", "Wide Step", [fx("area_radius", "inc", 0.06)])
s("SA2", "area", "small", ["SA1"], "Zemin Bilgisi", "Ground Lore", [fx("field_duration", "inc", 0.12)])
s("SA3", "area", "notable", ["SA2"], "Alan Mimarisi", "Area Architecture", [fx("area_radius", "inc", 0.15), fx("field_radius", "inc", 0.1)])
s("SA4", "area", "notable", ["SA3"], "Uzun İz", "Long Trail", [fx("field_duration", "inc", 0.3)])
s("SA5", "area", "small", ["SA4"], "Yayılan Zemin", "Spreading Ground", [fx("field_radius", "inc", 0.1)])
s("SA6", "area", "keystone", ["SA5"], "Geniş Yıkım", "Wide Ruin", [fx("area_radius", "more", 0.3), fx("damage", "more", -0.12)])
s("SAM1", "area", "small", ["SA2"], "Gök Taşı Yazıtı", "Skystone Script", [fx("damage", "inc", 0.12, rune="meteor")], rune="meteor")
s("SAV1", "area", "small", ["SA3"], "Lav Damarı", "Lava Vein", [fx("damage", "inc", 0.12, rune="volcano")], rune="volcano")

# III — Status / control / thresholds (+ Ice, Water)
s("SK1", "control", "small", ["S00"], "Sıkı Tutuş", "Firm Grip", [fx("status_duration", "inc", 0.08)])
s("SK2", "control", "small", ["SK1"], "Ağır Adım", "Heavy Step", [fx("status_duration", "inc", 0.08)])
s("SK3", "control", "notable", ["SK2"], "Kalıcı Baskı", "Lasting Pressure", [fx("status_duration", "inc", 0.15)])
s("SK4", "control", "notable", ["SK3"], "Eşik Ustası", "Threshold Master", [fx("threshold_reduce", "flat", 1)])
s("SK5", "control", "keystone", ["SK4"], "Kontrol Ustası", "Control Master", [fx("status_duration", "more", 0.25), fx("damage", "more", -0.1)])
s("SKI1", "control", "small", ["SK2"], "Soğuk Nefes", "Cold Breath", [fx("status_duration", "inc", 0.2, element="ice")], rune="ice")
s("SKI2", "control", "notable", ["SKI1"], "Buz Zorlayıcısı", "Ice Enforcer", [fx("threshold_reduce", "flat", 1, status="cold")], rune="ice")
s("SKW1", "control", "small", ["SK3"], "Islak Zemin", "Soaked Ground", [fx("status_duration", "inc", 0.25, status="wet")], rune="water")

# IV — Critical (real combat crit engine: scripts/crit.gd)
s("SC1", "crit", "small", ["S00"], "Keskin Uç", "Keen Edge", [fx("crit_chance", "flat", 0.03)])
s("SC2", "crit", "small", ["SC1"], "Ağır El", "Heavy Hand", [fx("crit_mult", "flat", 0.15)])
s("SC3", "crit", "small", ["SC2"], "Zayıf Nokta", "Weak Spot", [fx("crit_chance", "flat", 0.03)])
s("SC4", "crit", "notable", ["SC3"], "Keskin Göz", "Keen Eye", [fx("crit_chance", "flat", 0.06)])
s("SC5", "crit", "notable", ["SC3"], "Ağır Darbe", "Crushing Blow", [fx("crit_mult", "flat", 0.35)])
s("SC6", "crit", "notable", ["SC5"], "Kanayan Kritik", "Bleeding Crit", [fx("crit_dot", "flat", 0.25)])
s("SC7", "crit", "notable", ["SC4"], "Ürperti", "Shiver", [fx("crit_status", "inc", 0.15)])
s("SC8", "crit", "keystone", ["SC4", "SC5"], "Tam Kritik", "Total Crit", [fx("graft_crit", "flag", True), fx("crit_mult", "more", -0.2)],
  excludes="crit_way")
s("SC9", "crit", "keystone", ["SC1"], "Sabit El", "Steady Hand", [fx("crit_chance", "set", 0.0), fx("damage", "more", 0.12)],
  excludes="crit_way")

# V — Tower / attack architecture
s("ST1", "towers", "small", ["S00"], "Kule Gücü", "Tower Might", [fx("damage", "inc", 0.06)])
s("ST2", "towers", "small", ["ST1"], "Hızlı Mekanizma", "Quick Mechanism", [fx("attack_speed", "inc", 0.05)])
s("ST3", "towers", "small", ["ST2"], "Yüksek Gözcü", "High Lookout", [fx("range", "flat", 0.25)])
s("ST4", "towers", "notable", ["ST3"], "Uzun Nişan", "Long Aim", [flag("tower.long_aim")], migration=["UT06"])
s("ST5", "towers", "notable", ["ST3"], "Boşa Atış Yok", "No Wasted Shot", [flag("tower.no_empty_shot")], migration=["UT10"])
s("ST6", "towers", "small", ["ST4", "ST5"], "Sabırlı Nişancı", "Patient Marksman", [fx("attack_speed", "inc", 0.06)])
s("ST7", "towers", "notable", ["ST2"], "İlk Tehdit", "First Threat", [flag("tower.first_threat", focus_s=2.0)], migration=["UT13"])
# Supporter build nodes (2026-11-24): the "separate aura branch" ST8 was waiting for — generic supporter stats read by
# scripts/support/support_runtime.gd (potency of every buff/debuff op, coverage radius of every provider).
s("ST11", "towers", "small", ["ST2"], "Destek Yoğunluğu", "Support Density", [fx("support_potency", "inc", 0.1)])
s("ST12", "towers", "notable", ["ST11"], "Geniş Kapsama", "Wide Coverage", [fx("support_radius", "flat", 0.5)])
# ST8 "Komuta Merkezi" (Rezonans aurası +1 kare, UT14) kullanıcı kararıyla (23 Kas 02:49) BEKLETİLİYOR: aura kuleleri için
# ayrı, geniş bir aura dalı gelecek. Çalışma zamanı etkisi (`tower.command_post`, spec_towers.aura_add) yerinde duruyor.
# s("ST8", "towers", "notable", ["ST6"], "Komuta Merkezi", "Command Center", [flag("tower.command_post", aura_add_tiles=1)], migration=["UT14"])
s("ST9", "towers", "keystone", ["ST6"], "Tek Taç", "Single Crown",
  [fx("tower_limit", "set", 4), fx("rune_power", "more", 0.75), fx("attack_speed", "inc", 0.1)], excludes="tower_doctrine", migration=["UT22"])
s("ST10", "towers", "keystone", ["ST6"], "Sürü Doktrini", "Swarm Doctrine",
  [fx("tower_cost", "more", -0.3), fx("rune_power", "more", -0.12)], excludes="tower_doctrine")

# VI — Chain / projectiles / bounces (+ Electric)
s("SZ1", "chain", "small", ["S00"], "Uzun Kol", "Long Reach", [fx("chain_range", "inc", 0.1)])
s("SZ2", "chain", "notable", ["SZ1"], "Ek Sekme", "Extra Jump", [fx("chain_bounces", "flat", 1)])
s("SZ3", "chain", "notable", ["SZ1"], "Sekme Rotası", "Ricochet Route", [fx("body_targets", "flat", 1, mechanic=["bounce", "pierce", "split"])])
s("SZ4", "chain", "small", ["SZ2", "SZ3"], "İletken Hava", "Conductive Air", [fx("chain_range", "inc", 0.1)])
s("SZ5", "chain", "keystone", ["SZ4"], "Fırtına Ağı", "Storm Web", [fx("chain_bounces", "flat", 2), fx("attack_speed", "more", -0.15)])
s("SZE1", "chain", "small", ["SZ2"], "Yük Taşıyıcı", "Charge Carrier", [fx("damage", "inc", 0.12, element="electric")], rune="electric")
s("SZE2", "chain", "notable", ["SZE1"], "Aşırı Yük", "Overload", [fx("threshold_reduce", "flat", 1, status="charge")], rune="electric")

# VII — Summon / graft (+ Golem, Hive) and the rune-pool exclusion keystone
s("SG1", "graft", "small", ["S00"], "Çağrı Sesi", "Summoning Call", [fx("damage", "inc", 0.1, summon=True)], eligibility={"requires_pool_tag": "summon"})
s("SG2", "graft", "small", ["SG1"], "Sürü Bağı", "Swarm Bond", [fx("damage", "inc", 0.1, summon=True)], eligibility={"requires_pool_tag": "summon"})
s("SG3", "graft", "notable", ["S00"], "Aşı Derinliği", "Graft Depth", [fx("damage", "inc", 0.15, native=False)])
s("SG4", "graft", "keystone", ["SG3"], "Aşı Ustası", "Graft Master", [fx("damage", "more", 0.3, native=False), fx("damage", "more", -0.15, native=True)])
s("SG5", "graft", "keystone", ["SG3"], "Element Saflığı", "Elemental Purity",
  [fx("rune_pool_exclude", "flag", "summon"), fx("damage", "more", 0.12, native=True)])
s("SGG1", "graft", "notable", ["SG2"], "Taş Muhafız", "Stone Warden", [fx("damage", "inc", 0.15, rune="golem")], rune="golem",
  eligibility={"requires_rune": "golem"})
s("SGH1", "graft", "notable", ["SG2"], "Kovan Kraliçesi", "Hive Queen", [fx("damage", "inc", 0.15, rune="hive")], rune="hive",
  eligibility={"requires_rune": "hive"})

# VIII — Merchant / product pools / reroll (needs the Grace Market Reroll feature where it says so)
s("SM1", "merchant", "small", ["S00"], "Pazarlık", "Haggling", [fx("shop_first_discount", "flat", 0.15)], migration=["UM01"])
s("SM2", "merchant", "notable", ["SM1"], "Ek Yenileme", "Extra Reroll", [fx("shop_rerolls", "flat", 1)], eligibility={"requires_feature": "shop_reroll"}, migration=["UM02"])
s("SM3", "merchant", "notable", ["SM2"], "Teklif Sabitleme", "Offer Lock", [fx("shop_offer_lock", "flat", 1)], eligibility={"requires_feature": "shop_reroll"})
s("SM4", "merchant", "small", ["SM1"], "Rün Kalitesi", "Rune Quality", [fx("shop_quality", "flat", 1, unit="rune")])
s("SM5", "merchant", "small", ["SM4"], "Gövde Kalitesi", "Body Quality", [fx("shop_quality", "flat", 1, unit="tower")])
s("SM6", "merchant", "notable", ["SM5"], "Eksiği Gör", "Spot the Gap", [flag("merchant.see_missing", weight=1.5)], excludes="inventory_focus", migration=["UM10"])
s("SM7", "merchant", "notable", ["SM5"], "Dar Uzmanlık", "Narrow Specialty", [flag("merchant.narrow_specialty", weight=1.6, tags=2)], excludes="inventory_focus", migration=["UM14"])
s("SM8", "merchant", "notable", ["SM2"], "Etiketli Teklif", "Tagged Offer", [flag("merchant.offer_tag")], eligibility={"requires_feature": "shop_reroll"}, migration=["UM06"])
s("SM9", "merchant", "keystone", ["SM3", "SM8"], "Toptancı", "Wholesaler", [fx("shop_price", "more", -0.2), fx("artifact_slots", "flat", -1)])

# IX — Artifacts
s("SE1", "artifacts", "small", ["S00"], "Eser Sevgisi", "Relic Affinity", [fx("artifact_power", "inc", 0.05)])
s("SE2", "artifacts", "small", ["SE1"], "Şanslı Kazı", "Lucky Dig", [fx("artifact_luck", "flat", 0.5)])
s("SE3", "artifacts", "notable", ["SE2"], "Seçkin Arşiv", "Select Archive", [fx("artifact_common_weight", "more", -0.5), fx("artifact_luck", "flat", 0.5)])
s("SE4", "artifacts", "notable", ["SE1"], "Odak Eseri", "Focus Relic", [flag("artifact.focus", head=1.2, others=0.95)], migration=["UA05"])
s("SE5", "artifacts", "keystone", ["SE3"], "Efsane Taşıyıcısı", "Legend Bearer", [fx("legendary_capacity", "flat", 1), fx("artifact_slots", "flat", -1)])
s("SE6", "artifacts", "keystone", ["SE4"], "Tam Koleksiyon", "Full Collection", [fx("artifact_power", "more", 0.15)],
  eligibility={"requires_derived": {"artifact_slots": 8}})
s("SE7", "artifacts", "small", ["SE4"], "Eser Bakımı", "Relic Care", [fx("artifact_power", "inc", 0.05)])

# X — Mana / economy
s("SN1", "mana", "small", ["S00"], "Mana Akışı", "Mana Flow", [fx("mana_income", "inc", 0.06)])
s("SN2", "mana", "small", ["SN1"], "Av Payı", "Hunter's Share", [fx("kill_mana", "inc", 0.06)])
s("SN3", "mana", "notable", ["SN2"], "Mana Kaynağı", "Mana Spring", [fx("mana_income", "inc", 0.15)])
s("SN4", "mana", "keystone", ["SN3"], "Mana Ekonomisi", "Mana Economy", [fx("mana_income", "more", 0.3), fx("kill_mana", "more", 0.15), fx("damage", "more", -0.08)])

# Bridges between neighbouring sectors (alternative routes; edges are two-way like PoE)
BRIDGES = [("SD3", "SA3"), ("SA4", "SK3"), ("SK4", "SC4"), ("SC7", "ST7"), ("ST3", "SZ1"), ("SZ4", "SG2"),
           ("SG3", "SN2"), ("SN3", "SM4"), ("SM5", "SE2"), ("SDF1", "SAM1")]

SECTORS = ["dot", "area", "control", "crit", "towers", "chain", "graft", "mana", "merchant", "artifacts"]
SECTOR_TR = {"dot": "Çürüme ve Tik", "area": "Alan ve Zemin", "control": "Kontrol ve Eşik", "crit": "Kritik",
             "towers": "Kule Mimarisi", "chain": "Zincir ve Sekme", "graft": "Çağrı ve Aşı", "mana": "Mana",
             "merchant": "Tüccar", "artifacts": "Eser"}
SECTOR_EN = {"dot": "Decay & Tick", "area": "Area & Ground", "control": "Control & Threshold", "crit": "Critical",
             "towers": "Tower Architecture", "chain": "Chain & Bounce", "graft": "Summon & Graft", "mana": "Mana",
             "merchant": "Merchant", "artifacts": "Relics"}
GRACE_BRANCHES = ["runes", "towers", "features", "merchants", "artifacts"]
GRACE_BR_TR = {"towers_support": "Destek Kuleleri", "runes": "Rünler", "towers": "Kuleler", "features": "Özellikler", "merchants": "Tüccarlar", "artifacts": "Eserler"}
GRACE_BR_EN = {"towers_support": "Supporters", "runes": "Runes", "towers": "Towers", "features": "Features", "merchants": "Merchants", "artifacts": "Relics"}


# ----------------------------------------------------------------------------------------------- layout

def depth_map(nodes, root):
    d = {root: 0}
    changed = True
    while changed:
        changed = False
        for n in nodes:
            ps = [d[p] for p in n["parents"] if p in d]
            if ps and (n["id"] not in d or d[n["id"]] > min(ps) + 1):
                d[n["id"]] = min(ps) + 1
                changed = True
    return d


RADIUS = {"small": 17.0, "notable": 25.0, "keystone": 40.0}


def layout(nodes, root, branches, up, r0, step, span, gap=36.0):
    """Tidy radial layout: a spanning tree (each node under its shallowest prerequisite), every subtree gets the
    angle it needs at its own radius (node size + gap; never less than its children together), the branches share the
    half-plane in data order, spare angle is spread proportionally. Up = the Specialization half (negative y)."""
    d = depth_map(nodes, root)
    by = {n["id"]: n for n in nodes}
    kids = {n["id"]: [] for n in nodes}
    for n in nodes:
        if n["id"] == root:
            continue
        ps = sorted([p for p in n["parents"] if p in d], key=lambda p: (d[p], n["parents"].index(p)))
        kids[ps[0]].append(n["id"])
    rad = lambda i: (28.0 if by[i].get("start_open") and by[i]["branch"] != "core" and False else RADIUS.get(str(by[i]["tier"]), 19.0))
    R = lambda i: r0 + step * (d[i] - 1)
    need = {}

    def calc(i):
        own = (2.0 * rad(i) + gap) / R(i)
        s_k = sum(calc(k) for k in kids[i])
        need[i] = max(own, s_k)
        return need[i]

    top = []
    for br in branches:
        top += [k for k in kids[root] if by[k]["branch"] == br]
    total = sum(calc(k) for k in top)
    a0, a1 = math.radians(span[0]), math.radians(span[1])
    scale = (a1 - a0) / total
    print("layout %s: need %.2f rad of %.2f (scale %.2f)" % (root, total, a1 - a0, scale))
    pos = {root: [0.0, 0.0]}

    def place(i, lo, hi):
        mid = (lo + hi) / 2.0
        r = R(i)
        y = -math.sin(mid) * r if up else math.sin(mid) * r
        pos[i] = [round(math.cos(mid) * r, 1), round(y, 1)]
        ks = kids[i]
        if not ks:
            return
        tot = sum(need[k] for k in ks)
        a = lo
        for k in ks:
            w = (hi - lo) * need[k] / tot
            place(k, a, a + w)
            a += w

    a = a0
    for k in top:
        w = need[k] * scale
        place(k, a, a + w)
        a += w
    return pos


# ----------------------------------------------------------------------------------------------- V6 PoE-style wheels
# User 3 Dec 2026 ("does it look like this in PoE2? it is very bad"): the Path of Exile look is one dense web of WHEELS:
# an anchor stone (notable, keystone or a branching point) sits at a wheel centre; the chain of single-child stones
# that leads into it sits on the wheel's orbit, on the side facing the parent wheel, consecutive slots joined by orbit
# ARCS; wheels hang outward from each other on short links around a small start ring at the root. No region discs,
# no names on the map (hover / selection show them). Positions in screen proportions (x / XS).
LAYOUT_VERSION = "v6_wheels"
XS = 1.35
ORBIT = 92.0


def layout_wheels(nodes, root, branches, up, span, r0=420.0, step=215.0, gap=34.0):
    by = {n["id"]: n for n in nodes}
    d = depth_map(nodes, root)
    par = {}
    kids = {n["id"]: [] for n in nodes}
    for n in nodes:
        if n["id"] == root:
            continue
        ps = sorted([p for p in n["parents"] if p in d], key=lambda p: (d[p], n["parents"].index(p)))
        par[n["id"]] = ps[0]
        kids[ps[0]].append(n["id"])
    tier = lambda i: str(by[i]["tier"])
    anchor = lambda i: i == root or tier(i) in ("notable", "keystone") or len(kids[i]) != 1 or (
        par.get(i) == root and False)
    # group of every stone: its own wheel if it is an anchor, else the wheel of the anchor its single-child chain ends in
    group = {}
    def end_of(i):
        while not anchor(i):
            i = kids[i][0]
        return i
    for n in nodes:
        group[n["id"]] = n["id"] if anchor(n["id"]) else end_of(n["id"])
    chain = {g: [] for g in sorted(set(group.values()))}
    for n in nodes:
        if group[n["id"]] != n["id"]:
            chain[group[n["id"]]].append(n["id"])
    for g in chain:
        chain[g].sort(key=lambda i: d[i])
    # wheel tree: the parent wheel of g = group of the parent of g's first stone
    gpar, gkids = {}, {g: [] for g in chain}
    for g in chain:
        if g == root:
            continue
        first = chain[g][0] if chain[g] else g
        gp = group[par[first]]
        gpar[g] = gp
        gkids[gp].append(g)
    gd = {root: 0}
    def setgd(g):
        for c in gkids[g]:
            gd[c] = gd[g] + 1
            setgd(c)
    setgd(root)
    size = lambda g: ORBIT + RADIUS.get(tier(g), 19.0) + gap if chain[g] else RADIUS.get(tier(g), 19.0) + gap
    need = {}
    R = lambda g: r0 + step * (gd[g] - 1)
    def calc(g):
        own = 2.0 * size(g) / max(R(g), 1.0)
        need[g] = max(own, sum(calc(c) for c in gkids[g]))
        return need[g]
    top = []
    for br in branches:
        top += sorted([g for g in gkids[root] if by[g]["branch"] == br], key=lambda g: g)
    total = sum(calc(g) for g in top)
    a0, a1 = math.radians(span[0]), math.radians(span[1])
    for _ in range(40):                              # not enough angle: widen only the start ring, rings keep their step
        if total <= (a1 - a0):
            break
        r0 *= 1.08
        R = lambda g: r0 + step * (gd[g] - 1)
        total = sum(calc(g) for g in top)
    sign = -1.0 if up else 1.0
    centre, ang = {root: (0.0, 0.0)}, {}
    def place(g, lo, hi):
        th = (lo + hi) / 2.0
        ang[g] = th
        centre[g] = (math.cos(th) * R(g), sign * math.sin(th) * R(g))
        tot = sum(need[c] for c in gkids[g])
        a = lo
        for c in gkids[g]:
            w = (hi - lo) * need[c] / tot
            place(c, a, a + w)
            a += w
    a = a0 + ((a1 - a0) - total) / 2.0
    for g in top:
        place(g, a, a + need[g])
        a += need[g]
    pos, meta = {root: (0.0, 0.0)}, {}
    for g, (cx, cy) in centre.items():
        if g == root:
            continue
        pos[g] = (cx, cy)
        meta[g] = {"wheel": g, "orbit": 0}
        ps = centre[gpar[g]]
        face = math.atan2(ps[1] - cy, ps[0] - cx)          # towards the parent wheel
        k = len(chain[g])
        slot = math.radians(56.0)
        for idx, i in enumerate(chain[g]):
            th = face + (idx - (k - 1) / 2.0) * slot * (1 if idx % 1 == 0 else 1)
            pos[i] = (cx + math.cos(th) * ORBIT, cy + math.sin(th) * ORBIT)
            meta[i] = {"wheel": g, "orbit": 1}
    wheels = [{"id": g, "center": [round(c[0] / XS, 1), round(c[1], 1)], "orbit": ORBIT, "branch": by[g]["branch"]}
              for g, c in centre.items() if g != root and chain[g]]
    out = {i: [round(p[0] / XS, 1), round(p[1], 1)] for i, p in pos.items()}
    return out, wheels, meta


# ----------------------------------------------------------------------------------------------- V7 tree (round-2 decision)
# User 3 Dec: "it should look like a TREE and feel BRANCHED; majestic from afar, ordered by category up close".
# Round-2 decision (Claude, after Neon + C2 critiques of work/skill_tree_poe/DECISION.md, docs/design/SKILL_TREE_V4.md
# §6): B's silhouette — a trunk from the root, Specialization crown up, Grace roots down — drawn with smooth tapered
# branches. Categories in the bridge-friendly order (every Specialization bridge joins neighbours); categories grouped
# into three boughs with clear gaps; every subtree gets the angle its leaves need (tidy radial tree), so paths never
# cross. Root entries run along their bough (ui.route) instead of a star of long spokes. Grace towers split into
# Towers + Supporters (two sibling roots). Positions in screen proportions (x / XS).
LAYOUT_TREE = "v7_tree"
SPEC_BOUGHS = [["dot", "area", "control"], ["crit", "towers", "chain"], ["graft", "mana", "merchant", "artifacts"]]
GRACE_BOUGHS = [["runes"], ["towers", "towers_support"], ["features", "merchants", "artifacts"]]


def grace_cat(n):
    return "towers_support" if n["id"].startswith("GT_support_") else n["branch"]


def layout_tree(nodes, root, boughs, up, span, cat_of=lambda n: n["branch"], r0=300.0, step=132.0, gap=30.0,
                cat_gap=0.045, bough_gap=0.16):
    by = {n["id"]: n for n in nodes}
    d = depth_map(nodes, root)
    kids = {n["id"]: [] for n in nodes}
    for n in nodes:
        if n["id"] == root:
            continue
        ps = sorted([p for p in n["parents"] if p in d], key=lambda p: (d[p], n["parents"].index(p)))
        kids[ps[0]].append(n["id"])
    for k in kids:
        kids[k].sort(key=lambda i: (-len(kids[i]), i))
    # spacing radii: the view keeps a screen-size floor per tier at the fitted zoom (~0.26), so notables and keystones
    # (with its outer ring) need more world room than their nominal radius
    rad = lambda i: {"small": 17.0, "notable": 30.0, "keystone": 52.0}.get(str(by[i]["tier"]), 19.0)
    leaves = {}

    def count(i):
        leaves[i] = 1 if not kids[i] else sum(count(k) for k in kids[i])
        return leaves[i]
    count(root)
    cats = [c for b in boughs for c in b]
    top = {c: [k for k in kids[root] if cat_of(by[k]) == c] for c in cats}
    for c in cats:                      # widest subtree in the middle of its category fan
        t = sorted(top[c], key=lambda i: -leaves[i])
        mid = []
        for idx, i in enumerate(t):
            (mid.append if idx % 2 == 0 else (lambda x: mid.insert(0, x)))(i)
        top[c] = mid
    need = {}

    def solve(r0_, step_):
        R = lambda i: r0_ + step_ * (d[i] - 1)

        def calc(i):
            own = (2.0 * rad(i) + gap) / R(i)
            need[i] = max(own, sum(calc(k) for k in kids[i]))
            return need[i]
        tot = sum(calc(k) for c in cats for k in top[c])
        tot += cat_gap * (len(cats) - len(boughs)) + bough_gap * (len(boughs) - 1)
        return tot, R
    a0, a1 = math.radians(span[0]), math.radians(span[1])
    total, R = solve(r0, step)
    for _ in range(60):
        if total <= (a1 - a0):
            break
        r0 *= 1.05
        step *= 1.03
        total, R = solve(r0, step)
    spare = (a1 - a0) - total
    fixed = cat_gap * (len(cats) - len(boughs)) + bough_gap * (len(boughs) - 1)
    k_scale = ((a1 - a0) - fixed) / max(total - fixed, 1e-6)
    sign = -1.0 if up else 1.0
    polar = lambda r, th: (math.cos(th) * r, sign * math.sin(th) * r)
    pos, meta = {root: (0.0, 0.0)}, {}

    def place(i, lo, hi):
        th = (lo + hi) / 2.0
        pos[i] = polar(R(i), th)
        meta[i] = {"leaves": leaves[i]}
        ks = kids[i]
        tot = sum(need[k] for k in ks)
        a = lo
        for k in ks:
            w = (hi - lo) * need[k] / tot
            place(k, a, a + w)
            a += w
    a = a0
    trunk = (0.0, sign * r0 * 0.30)
    for bi, bough in enumerate(boughs):
        b_lo = a
        cat_mid = {}
        for ci, c in enumerate(bough):
            c_lo = a
            for k in top[c]:
                w = need[k] * k_scale
                place(k, a, a + w)
                a += w
            cat_mid[c] = (c_lo + a) / 2.0
            if ci < len(bough) - 1:
                a += cat_gap
        b_mid = (b_lo + a) / 2.0
        bough_base = polar(r0 * 0.58, b_mid)
        for c in bough:
            limb = polar(r0 * 0.84, cat_mid[c])
            for k in top[c]:
                meta[k]["route"] = [[round(p[0] / XS, 1), round(p[1], 1)] for p in (trunk, bough_base, limb)]
        if bi < len(boughs) - 1:
            a += bough_gap
    print("tree %s: r0 %.0f step %.0f, spare %.2f rad" % (root, r0, step, spare))
    for n in nodes:
        meta.setdefault(n["id"], {})["cat"] = cat_of(n)
    out = {i: [round(p[0] / XS, 1), round(p[1], 1)] for i, p in pos.items()}
    return out, meta


# ----------------------------------------------------------------------------------------------- write

def build(entries, tree, root, currency, branches, up, r0, step, span, gap=24.0, rc=None, boughs=None, cat_of=None):
    regions, routes, meta = [], {}, {}
    if boughs:
        pos, meta = layout_tree(entries, root, boughs, up, span, cat_of=cat_of or (lambda n: n["branch"]), gap=gap)
    elif rc:
        pos, regions, meta = layout_wheels(entries, root, branches, up, span)
    else:
        pos = layout(entries, root, branches, up, r0, step, span, gap)
    nodes = []
    for e in entries:
        n = {"id": e["id"], "tree": tree, "category": e["branch"], "branch": e["branch"], "sub": e.get("sub", e.get("rune", "")),
             "tier": e["tier"], "cost": e["cost"], "prerequisites": e["parents"], "excludes": e.get("excludes", ""),
             "tags": [t for t in [e.get("rune", ""), e["branch"]] if t], "effects": e["effects"],
             "eligibility": e.get("eligibility", {}), "start_open": bool(e.get("start_open", False) or e.get("root", False)),
             "ui": dict({"name_key": "st3_" + e["id"], "icon": e.get("icon", ""), "pos": pos[e["id"]]},
                        **(meta.get(e["id"], {}))),
             "migration_key": [m for m in e.get("migration", []) if m]}
        if e.get("requirements"):
            n["requirements_ref"] = e["requirements"]
        if e.get("grants"):
            n["effects"] = n["effects"] + [flag(x) for x in e["grants"]]
        nodes.append(n)
    return {"version": 3, "tree": tree, "currency": currency, "root": root, "source": "tools/meta/trees_v3.py",
            "layout": LAYOUT_TREE if boughs else (LAYOUT_VERSION if rc else "v3"),
            "boughs": boughs or [], "branches": branches, "wheels": regions, "nodes": nodes}


def keep_authored_positions(path, tree):
    """A data refresh of the same topology keeps the approved node layout (TEXT-V2, 30 Nov)."""
    if not path.exists():
        return
    previous = json.loads(path.read_text(encoding="utf-8"))
    if previous.get("layout", "v3") != tree.get("layout", "v3") or tree.get("layout") in (LAYOUT_VERSION, LAYOUT_TREE):
        return                       # v4 orbit layout is fully generated (deterministic); v3 kept hand-tuned positions
    old = {node["id"]: node for node in previous.get("nodes", [])}
    nodes = tree["nodes"]
    if (old.keys() == {node["id"] for node in nodes}
            and previous.get("bridges", []) == tree.get("bridges", [])
            and all(old[node["id"]]["prerequisites"] == node["prerequisites"] for node in nodes)):
        for node in nodes:
            node["ui"]["pos"] = old[node["id"]]["ui"]["pos"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify generated content without writing")
    args = parser.parse_args()
    stale = []
    grace = build(GRACE, "grace", "G00", "grace_points", GRACE_BRANCHES, False, 360.0, 190.0, (10.0, 170.0), 46.0,
                  boughs=GRACE_BOUGHS, cat_of=grace_cat)
    spec = build(SPEC, "spec", "S00", "hrp", SECTORS, True, 460.0, 190.0, (8.0, 172.0), 30.0, boughs=SPEC_BOUGHS)
    edges = []
    for a, b in BRIDGES:
        edges.append([a, b])
    spec["bridges"] = edges
    # requirements (G4/G5, tower IV/V experience gates) come from meta_rules grade_gates
    rules = json.load(open(P("data/meta/meta_rules_v1.json")))
    for n in grace["nodes"]:
        ref = n.pop("requirements_ref", None)
        if ref:
            n["requirements"] = rules["grade_gates"][ref]["requirements"]
    for relative, tree in (("data/meta/grace_v3.json", grace), ("data/meta/spec_v3.json", spec)):
        path = Path(P(relative))
        keep_authored_positions(path, tree)
        generated = json.dumps(tree, indent=1, ensure_ascii=False) + "\n"
        if not path.exists() or path.read_text(encoding="utf-8") != generated:
            if args.check:
                stale.append(relative)
            else:
                path.write_text(generated, encoding="utf-8")
    loc = {lang: json.loads(Path(P(f"scripts/locale/{lang}.json")).read_text(encoding="utf-8")) for lang in ("en", "tr")}
    original_ui = {lang: document["ui"].copy() for lang, document in loc.items()}
    for e in GRACE + SPEC:
        loc["tr"]["ui"]["st3_" + e["id"]] = e["tr"]
        loc["en"]["ui"]["st3_" + e["id"]] = e["en"]
    for k in SECTORS:
        loc["tr"]["ui"]["st3_sector_" + k] = SECTOR_TR[k]
        loc["en"]["ui"]["st3_sector_" + k] = SECTOR_EN[k]
    for k in GRACE_BRANCHES + ["towers_support"]:
        loc["tr"]["ui"]["st3_branch_" + k] = GRACE_BR_TR[k]
        loc["en"]["ui"]["st3_branch_" + k] = GRACE_BR_EN[k]
    for lang, document in loc.items():
        if document["ui"] == original_ui[lang]:
            continue
        relative = f"scripts/locale/{lang}.json"
        if args.check:
            stale.append(relative)
        else:
            Path(P(relative)).write_text(json.dumps(document, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    if stale:
        parser.exit(1, "Stale generated ST3 output: " + ", ".join(stale) + "\n")
    buy = [n for n in grace["nodes"] if not n["start_open"]]
    print("grace: %d nodes (%d purchasable, %d points)" % (len(grace["nodes"]), len(buy), sum(n["cost"] for n in buy)))
    print("spec: %d nodes, %d points total, %d keystones" % (len(spec["nodes"]), sum(n["cost"] for n in spec["nodes"]),
          sum(1 for n in spec["nodes"] if n["tier"] == "keystone")))


if __name__ == "__main__":
    main()

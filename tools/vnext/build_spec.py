#!/usr/bin/env python3
"""Rune Kit vNext: writes the 14 runes x 5 abilities into the ONE mechanics spec (data/rune_mechanics_v1.json).

Source design: docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md (user spec RUNECRAFT_RUNE_KIT_VNEXT.md, 2026-11-09).
The script is the tuning source of the vNext grade tables and ability definitions; the JSON it writes stays the
single runtime/reference spec read by Godot (scripts/rune_lib.gd) and Python (rules/python/resolver.py).

    python3 tools/vnext/build_spec.py            # rewrite data/rune_mechanics_v1.json in place
    python3 tools/vnext/build_spec.py --check    # exit 1 if the file differs from what this script writes

Grade budgets B = 8/18/41/93/210 per reference 1.5 s attack (spec §4.1) are shared by every native mechanic of a
grade. The per-rune numbers below are hand-split from those budgets with the value model in tools/vnext/README.md
(base attack 45-70 %, unlocked mechanics 30-55 %). They are prototype tunables, not measured balance.

Op definitions may use:
  "$stat"     the rune's own grade stat (donor stat when grafted)
  "@element"  the HOST element (graft definitions only; resolved by the compiler from the receiving context)
  "under": [op_key, slot]  native op attached below another native op's sub-event slot (e.g. ember under burn.tick)
  "every": n, "every_scope": "node"|"target"   a propagator runs on every n-th event only (generic counter)
  nested "attack" / "impact" / "then" lists      compiled into that slot of the op
"""
from __future__ import annotations

import argparse
import json
import sys
from copy import deepcopy
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPEC = ROOT / "data" / "rune_mechanics_v1.json"

BUDGET = [8, 18, 41, 93, 210]


def dmg(element, amount):
    return {"family": "Damage", "element": element, "amount": amount}


def ab(id_, grade, ops, slot, carrier, tr, verb, graft, *, trigger=None, operation=None, anchor="event_target",
       inherit=("element", "target", "position", "owner", "lineage"), desc_tr="", native_trigger="",
       v4_op="", v4_requires=("target",), **extra):
    craft_mode = "native_attack" if int(grade) == 1 else "mechanic_fusion"
    out = {"id": id_, "grade": grade, "ops": list(ops), "slot": slot, "carrier": carrier, "tr": tr,
           "desc_tr": desc_tr or tr, "source": "v4",
           "vnext": {"verb": verb, "trigger": trigger or carrier, "operation": operation or verb,
                     "anchor": anchor, "inherit": list(inherit), "native_trigger": native_trigger},
           "v4": {"craft_mode": craft_mode, "operator": v4_op or ("InvokeNativeAttack" if int(grade) == 1 else verb),
                  "requires": list(v4_requires)},
           "graft": graft}
    out.update(extra)
    return out


# ------------------------------------------------------------------------------------------------ runes

RUNES: dict = {}

# ---- Fire: status / movement trail / spreading burn ------------------------------------------------
RUNES["fire"] = {
    "tr": "Ateş", "order": 1, "kind": "projectile", "element": "fire", "buy": "default",
    "identity_tr": "Doğrudan ısı → yanma → iz → köz sıçraması → hararet dalgası.",
    "balance": {"role": "dot", "damage_stats": ["hit", "burn_dps"]},
    "grades": {
        "1": {"hit": 8.0},
        "2": {"hit": 11.0, "burn_dps": 4.6, "burn_dur": 4.0},
        "3": {"hit": 23.0, "burn_dps": 6.5, "burn_dur": 4.5, "trail_dps": 2.0, "trail_dur": 4.0, "trail_r": 0.6},
        "4": {"hit": 50.0, "burn_dps": 14.0, "burn_dur": 5.0, "trail_dps": 4.0, "ember_every": 3, "ember_dmg": 14.0},
        "5": {"hit": 110.0, "burn_dps": 30.0, "burn_dur": 5.5, "trail_dps": 9.0, "ember_dmg": 30.0,
              "heat_ticks": 5, "heat_r": 0.8, "heat_dmg": 45.0},
    },
    "ops": {
        "hit": dmg("fire", "$hit"),
        "burn": {"family": "ApplyStatus", "status": "burn", "element": "fire", "dps": "$burn_dps", "dur": "$burn_dur",
                 "max_stacks": 1, "trail_dps": "$trail_dps", "trail_dur": "$trail_dur", "trail_r": "$trail_r"},
        "ember": {"family": "Fork", "under": ["burn", "tick"], "every": "$ember_every", "every_scope": "target",
                  "k": 1, "range": 1.5, "frac": 0.0, "carry_status": True,
                  "native": [dmg("fire", "$ember_dmg")]},
        "heat": {"family": "AreaImpact", "under": ["burn", "tick"], "every": "$heat_ticks", "every_scope": "target",
                 "r": "$heat_r", "frac": 0.0, "native": [dmg("fire", "$heat_dmg")]},
    },
    "abilities": [
        ab("fire_hit", 1, ["hit"], "event", "projectile_hit", "Kıvılcım", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("fire", "$hit")}}, v4_op="InvokeNativeAttack"),
        ab("burn", 2, ["burn"], "tick", "dot_tick", "Yanma", "periodic_damage",
           {"mode": "add", "ops": {"burn": {"family": "ApplyStatus", "status": "burn", "element": "@element",
                                            "dps": "$burn_dps", "dur": "$burn_dur", "max_stacks": 1}}},
           trigger_key="slot_trigger_burn_tick", v4_op="AddPeriodicPayload"),
        ab("fire_trail", 3, ["burn"], "trail", "field", "Ateş İzi", "leave_field",
           {"mode": "add", "ops": {"field": {"family": "CreateGroundField", "kind": "fire_field", "r": "$trail_r",
                                             "dur": "$trail_dur", "native": [dmg("@element", "$trail_dps")],
                                             "delivery": "event_position"}}},
           v4_op="CreateField", v4_requires=("world_position",)),
        ab("ember_splash", 4, ["burn", "ember"], "ember", "retarget", "Köz Sıçraması", "fork",
           {"mode": "add", "ops": {"ember": {"family": "Fork", "every": 3, "every_scope": "node", "k": 1,
                                             "range": 1.5, "frac": 0.5, "native": [dmg("@element", "$ember_dmg")]}}},
           trigger="on_tick", operation="every_third_tick_fork", v4_op="ShortFork"),
        ab("heat_wave", 5, ["burn", "heat"], "wave", "impact_area", "Hararet Dalgası", "area_pulse",
           {"mode": "add", "ops": {"wave": {"family": "ExpandingRing", "every": 5, "every_scope": "target",
                                            "r": "$heat_r", "speed": 3.2, "front_width": 0.4, "frac": 0.5,
                                            "native": [dmg("@element", "$heat_dmg")]}}},
           trigger="threshold", operation="threshold_area_pulse", v4_op="ExpandingRing", v4_requires=("world_position",)),
    ],
}

# ---- Ice: delay / control threshold / shatter --------------------------------------------------------
COLD = {"family": "ApplyStatus", "status": "cold", "per_hit": 1, "threshold": "$cold_threshold", "freeze": "$freeze",
        "shards": "$shards", "shard_dmg": "$shard_dmg", "nova_r": "$nova_r"}
RUNES["ice"] = {
    "tr": "Buz", "order": 2, "kind": "projectile", "element": "ice", "buy": "default",
    "identity_tr": "Buz iğnesi → üşütme → donma eşiği → buz parçaları → kırağı halkası.",
    "balance": {"role": "control", "damage_stats": ["hit", "shard_dmg"]},
    "grades": {
        "1": {"hit": 8.0},
        "2": {"hit": 13.0, "slow": 0.30, "slow_dur": 3.0},
        "3": {"hit": 27.0, "slow": 0.35, "cold_threshold": 2, "freeze": 1.3},
        "4": {"hit": 58.0, "slow": 0.40, "freeze": 1.7, "shards": 3, "shard_dmg": 16.0},
        "5": {"hit": 125.0, "slow": 0.50, "cold_threshold": 1, "freeze": 2.2, "shard_dmg": 34.0, "nova_r": 0.8},
    },
    "ops": {
        "hit": dmg("ice", "$hit"),
        "slow": {"family": "ApplyStatus", "status": "slow", "pct": "$slow", "dur": "$slow_dur"},
        "cold": COLD,
    },
    "abilities": [
        ab("ice_hit", 1, ["hit"], "event", "projectile_hit", "Buz İğnesi", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("ice", "$hit")}}, v4_op="InvokeNativeAttack"),
        ab("chill", 2, ["slow"], "apply", "status_apply", "Üşütme", "apply_status",
           {"mode": "add", "ops": {"slow": {"family": "ApplyStatus", "status": "slow", "pct": "$slow",
                                            "dur": "$slow_dur"}}}, v4_op="ApplySlow"),
        ab("freeze", 3, ["cold"], "freeze", "threshold", "Donma Eşiği", "threshold_control",
           {"mode": "add", "ops": {"cold": {"family": "ApplyStatus", "status": "cold", "per_hit": 1,
                                            "threshold": 3, "freeze": "$freeze"}}},
           trigger_key="slot_trigger_freeze", v4_op="CountControl"),
        ab("ice_shards", 4, ["cold"], "shards", "retarget", "Buz Parçaları", "fragment",
           {"mode": "add", "ops": {"watch": {"family": "OnDeath", "dur": 3.0, "condition": "host",
                                             "then": [{"family": "SpawnFragments", "n": "$shards", "frac": 0.0,
                                                       "native": [dmg("@element", "$shard_dmg")]}]}},
            "owner": "watch.then.0"},
           trigger="on_death", operation="death_fragments", trigger_key="slot_trigger_frozen_death",
           native_trigger="freeze", v4_op="OnDeathFragments"),
        ab("frost_nova", 5, ["cold"], "nova", "impact_area", "Kırağı Halkası", "area_status",
           {"mode": "add", "ops": {"nova": {"family": "ExpandingRing", "every": 2, "every_scope": "target",
                                            "r": "$nova_r", "speed": 1.8, "front_width": 0.18, "center_exclude": 0.15,
                                            "frac": 0.5, "carry_status": True}}},
           trigger="on_freeze", operation="area_status", native_trigger="freeze",
           v4_op="ExpandingRing", v4_requires=("world_position",)),
    ],
}

# ---- Electric: bounce / charge / retargeting -------------------------------------------------------
RUNES["electric"] = {
    "tr": "Elektrik", "order": 3, "kind": "projectile", "element": "electric", "buy": "default", "attack_s": 1.3,
    "identity_tr": "Ark → sekme → iletken iz → aşırı yük → çatal ark.",
    "balance": {"role": "damage", "damage_stats": ["hit", "discharge"]},
    "grades": {
        "1": {"hit": 7.0},
        "2": {"hit": 8.5, "chain": 2, "chain_power": 0.70},
        "3": {"hit": 20.0, "chain": 3, "chain_power": 0.72, "conduct_dur": 3.0},
        "4": {"hit": 24.0, "chain": 4, "chain_power": 0.75, "charge_max": 3, "discharge": 22.0, "shock": 0.4},
        "5": {"hit": 32.0, "chain": 5, "chain_power": 0.78, "discharge": 35.0, "fork_frac": 0.4},
    },
    "ops": {
        "hit": dmg("electric", "$hit"),
        "chain": {"family": "ChainTransfer", "hops": "$chain", "power": "$chain_power"},
        "conduct": {"family": "ApplyStatus", "status": "conductive", "dur": "$conduct_dur"},
        "charge": {"family": "ApplyStatus", "status": "charge", "max": "$charge_max", "burst": "$discharge",
                   "stun": "$shock", "element": "electric"},
        "fork": {"family": "Fork", "under": ["chain", "jump"], "k": 1, "range": 1.5, "frac": "$fork_frac"},
    },
    "abilities": [
        ab("electric_hit", 1, ["hit"], "event", "projectile_hit", "Ark Vuruşu", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("electric", "$hit")}}, v4_op="InvokeNativeAttack"),
        ab("chain", 2, ["chain"], "jump", "retarget", "Sekme", "bounce",
           {"mode": "add", "ops": {"chain": {"family": "ChainTransfer", "hops": "$chain", "power": "$chain_power"}}},
           v4_op="SerialChain"),
        ab("conductive", 3, ["conduct"], "conduct", "status_apply", "İletken İz", "mark",
           {"mode": "add", "ops": {"conduct": {"family": "ApplyStatus", "status": "conductive", "dur": 3.0,
                                               "link_graph": True, "link_range": 2.5}}},
           operation="mark_target_priority", v4_op="TargetLinkGraph"),
        ab("overload", 4, ["charge"], "discharge", "threshold", "Aşırı Yük", "threshold_burst",
           {"mode": "add", "ops": {"charge": {"family": "ApplyStatus", "status": "charge", "max": "$charge_max",
                                              "burst": "$discharge", "stun": "$shock", "element": "@element"}}},
           trigger_key="slot_trigger_discharge", v4_op="CountDischarge"),
        ab("fork_arc", 5, ["chain", "fork"], "fork", "retarget", "Çatal Ark", "fork",
           {"mode": "add", "ops": {"fork": {"family": "Fork", "k": 2, "range": 1.5, "frac": "$fork_frac"}}},
           v4_op="DualFork"),
    ],
}

# ---- Poison: stacks / pressure / contagion -----------------------------------------------------------
POISON = {"family": "ApplyStatus", "status": "poison", "element": "poison", "dps": "$dps", "dur": "$dur",
          "max_stacks": "$max_stacks", "accel": "$accel", "heal_supp": "$heal_supp", "armor_bypass": 0.5,
          "contagion_n": "$contagion", "contagion_range": 1.5, "contagion_frac": 0.5, "persist": "$persist",
          "acid_shred": "$acid_shred"}
RUNES["poison"] = {
    "tr": "Zehir", "order": 4, "kind": "projectile", "element": "poison", "buy": "default",
    "identity_tr": "Zehir tiki (zehirli düşman az iyileşir) → yığılma → aşındırma → bulaşma → dirençli toksin.",
    "balance": {"role": "dot", "damage_stats": ["dps"]},
    "grades": {
        # user 9 Dec 2026: healing cut is poison's own nature (every grade), not a mechanic; G3 is Corrosion
        "1": {"dps": 2.6, "dur": 4.0, "max_stacks": 2, "accel": 1.0, "heal_supp": 0.20},
        "2": {"dps": 3.6, "dur": 4.5, "max_stacks": 3, "accel": 0.92, "heal_supp": 0.25},
        "3": {"dps": 7.0, "dur": 5.0, "max_stacks": 4, "heal_supp": 0.30, "acid_shred": 0.02},
        "4": {"dps": 14.0, "dur": 5.5, "max_stacks": 5, "contagion": 2, "heal_supp": 0.35, "acid_shred": 0.025},
        "5": {"dps": 28.0, "dur": 6.0, "max_stacks": 8, "heal_supp": 0.40, "persist": 0.35, "acid_shred": 0.03},
    },
    "ops": {"poison": POISON},
    "abilities": [
        ab("poison_tick", 1, ["poison"], "tick", "dot_tick", "Zehir Tiki", "apply_status",
           {"mode": "native_attack", "ops": {"poison": {"family": "ApplyStatus", "status": "poison", "element": "poison",
                                                        "dps": "$dps", "dur": "$dur", "max_stacks": "$max_stacks",
                                                        "armor_bypass": 0.5, "heal_supp": "$heal_supp"}}},
           trigger_key="slot_trigger_poison_tick", operation="add_status_stack", v4_op="InvokeNativeAttack"),
        ab("toxic_stack", 2, ["poison"], "threshold", "threshold", "Yığılma", "stack_count",
           {"mode": "transform", "patch": {"extra_max_stacks": 2, "accel": 0.85}},
           trigger_key="slot_trigger_poison_cap", operation="stack_count+accelerate_tick", anchor="host_status",
           v4_op="StackScaling"),
        ab("corrosion", 3, ["poison"], "corrode", "status_apply", "Aşındırma", "armor_reduction",
           {"mode": "transform", "patch": {"acid_shred": "$acid_shred"}}, anchor="host_status", v4_op="StatusArmorCorrode"),
        ab("contagion", 4, ["poison"], "infect", "death", "Bulaşma", "spread_on_death",
           {"mode": "transform", "patch": {"contagion_n": 2, "contagion_range": 1.5, "contagion_frac": 0.5}},
           anchor="host_status", v4_op="DeathStatusTransfer"),
        ab("resistant_toxin", 5, ["poison"], "refresh", "status_apply", "Dirençli Toksin", "persist_on_refresh",
           {"mode": "transform", "patch": {"persist": "$persist"}}, anchor="host_status", v4_op="RefreshPersist"),
    ],
}

# ---- Water: wet / hydrostatic head / decompression / pressure wave -------------------------------------
HEAD_READER = {"family": "HeadReader", "head_rate": "$head_dmg"}
DECOMPRESSION = {"family": "Decompression", "head_bonus": 0.35, "splash_frac": 0.35, "r": 0.7, "spread_head": 0}
PRESSURE_WAVE = dict(DECOMPRESSION, r=1.2, spread_head=1)

RUNES["water"] = {
    "tr": "Su", "order": 5, "kind": "projectile", "element": "water", "buy": "default",
    "identity_tr": "Su darbesi → ıslatma → su basıncı → basınç boşalması → basınç dalgası.",
    "balance": {"role": "debuff", "damage_stats": ["hit"]},
    "grades": {
        "1": {"hit": 8.0},
        "2": {"hit": 14.0, "wet_dur": 3.0},
        "3": {"hit": 28.0, "wet_dur": 3.5, "head_dmg": 0.05},
        "4": {"hit": 58.0, "wet_dur": 4.0, "head_dmg": 0.06,
              "decomp_r": 0.7, "decomp_spread_head": 0},
        "5": {"hit": 120.0, "head_dmg": 0.07,
              "decomp_r": 1.2, "decomp_spread_head": 1},
    },
    "ops": {
        "hit": dmg("water", "$hit"),
        "wet": {"family": "ApplyStatus", "status": "wet", "dur": "$wet_dur", "control_resist_down": 0.2},
        "head": HEAD_READER,
        "decompression": dict(DECOMPRESSION, r="$decomp_r", spread_head="$decomp_spread_head"),
    },
    "abilities": [
        ab("water_hit", 1, ["hit"], "event", "projectile_hit", "Su Darbesi", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("water", "$hit")}}, v4_op="InvokeNativeAttack"),
        ab("wet", 2, ["wet"], "apply", "status_apply", "Islatma", "apply_status",
           {"mode": "add", "ops": {"prime": {"family": "ApplyStatus", "status": "prime", "element": "@element",
                                             "prime_bonus": 0.25, "dur": "$wet_dur", "consume_on_hit": True}}},
           v4_op="PrimeStatus"),
        ab("hydrostatic_head", 3, ["head"], "event", "impact_hit", "Su Basıncı", "hit",
           {"mode": "add", "ops": {"head": HEAD_READER}, "inline_grafts": True}, v4_op="HeadReader"),
        ab("decompression", 4, ["decompression"], "decompression", "decompression_splash",
           "Basınç Boşalması", "area_pulse", {"mode": "add", "ops": {"decompression": DECOMPRESSION}},
           trigger="impact_hit", v4_op="Decompression"),
        ab("pressure_wave", 5, ["decompression"], "pressure_wave", "decompression_splash",
           "Basınç Dalgası", "area_pulse", {"mode": "add", "ops": {"decompression": PRESSURE_WAVE}},
           trigger="impact_hit", v4_op="Decompression"),
    ],
}

# ---- Stone: armour break / shrapnel / stagger --------------------------------------------------------------
RUNES["stone"] = {
    "tr": "Taş", "order": 6, "kind": "projectile", "element": "physical", "buy": "default", "attack_s": 2.2,
    "identity_tr": "Ağır darbe → zırh aşındırma → kaya parçaları → çatlak hat → sarsıntı.",
    "balance": {"role": "damage", "damage_stats": ["hit"]},
    "grades": {
        "1": {"hit": 11.7},
        "2": {"hit": 21.0, "shred": 0.12},
        "3": {"hit": 40.0, "shred": 0.18, "frags": 2},
        "4": {"hit": 64.0, "shred": 0.24, "fracture": 0.4},
        "5": {"hit": 135.0, "shred": 0.30, "frags": 3, "stagger": 0.4},
    },
    "ops": {
        "hit": dmg("physical", "$hit"),
        "shred": {"family": "ApplyStatus", "status": "shred", "pct": "$shred", "dur": 3},
        "frags": {"family": "SpawnFragments", "n": "$frags", "frac": 0.4},
        "line": {"family": "Line", "length": 1.0, "width": 0.35, "frac": "$fracture"},
        "stun": {"family": "ApplyStatus", "status": "stun", "dur": "$stagger"},
    },
    "abilities": [
        ab("stone_hit", 1, ["hit"], "event", "projectile_hit", "Ağır Darbe", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("physical", "$hit")}}, v4_op="InvokeNativeAttack"),
        ab("armor_shred", 2, ["shred"], "apply", "status_apply", "Zırh Aşındırma", "resistance_shred",
           {"mode": "add", "ops": {"shred": {"family": "ApplyStatus", "status": "shred", "pct": "$shred", "dur": 3}}},
           v4_op="ArmorDebuff"),
        ab("fragments", 3, ["frags"], "fragment", "retarget", "Kaya Parçaları", "fragment",
           {"mode": "add", "ops": {"frags": {"family": "SpawnFragments", "n": "$frags", "frac": 0.6}}},
           v4_op="BallisticFragments", v4_requires=("world_position",)),
        ab("fracture_line", 4, ["line"], "line", "retarget", "Çatlak Hat", "line_fracture",
           {"mode": "add", "ops": {"line": {"family": "Line", "length": 1.4, "width": 0.35, "frac": 0.55}}},
           v4_op="LineDelivery", v4_requires=("world_position", "direction")),
        ab("concussion", 5, ["stun"], "stun", "status_apply", "Sarsıntı", "stagger",
           {"mode": "add", "ops": {"stun": {"family": "ApplyStatus", "status": "stun", "dur": "$stagger"}}},
           trigger_key="slot_trigger_stun", v4_op="Stagger"),
    ],
}

# ---- Light: beam / pierce / mark ----------------------------------------------------------------------------
RUNES["light"] = {
    "tr": "Işık", "order": 7, "kind": "beam", "element": "light", "buy": "default", "attack_s": 1.2,
    "identity_tr": "Işın → kamaşma → delme → prizma → aydınlatma.",
    "balance": {"role": "damage", "damage_stats": ["hit"]},
    "grades": {
        "1": {"hit": 6.4},
        "2": {"hit": 12.0, "blind_dur": 2.0},
        "3": {"hit": 22.0, "pierce": 1},
        "4": {"hit": 33.0, "pierce": 2, "prism": 2},
        "5": {"hit": 72.0, "lit": 0.15},
    },
    "ops": {
        "hit": dmg("light", "$hit"),
        "blind": {"family": "ApplyStatus", "status": "blind", "pct": 0.3, "dur": "$blind_dur",
                  "support_down": 0.15, "control_resist_down": 0.2, "slow_pct": 0.05},
        "pierce": {"family": "Pierce", "n": "$pierce", "power": 0.6, "directional": True, "range": 2.5, "width": 0.35},
        "prism": {"family": "Fork", "k": "$prism", "range": 1.8, "frac": 0.35, "angle_split": True, "spread_deg": 35.0},
        "lit": {"family": "ApplyStatus", "status": "lit", "pct": "$lit", "dur": 3},
    },
    "abilities": [
        ab("light_beam", 1, ["hit"], "event", "projectile_hit", "Işın", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("light", "$hit")}}, v4_op="InvokeNativeAttack"),
        ab("dazzle", 2, ["blind"], "apply", "status_apply", "Kamaşma", "accuracy_debuff",
           {"mode": "add", "ops": {"blind": {"family": "ApplyStatus", "status": "blind", "pct": 0.3,
                                             "dur": "$blind_dur", "support_down": 0.15,
                                             "control_resist_down": 0.2, "slow_pct": 0.05}}},
           v4_op="AccuracyDebuff"),
        ab("pierce", 3, ["pierce"], "pierce", "retarget", "Delme", "pierce",
           {"mode": "add", "ops": {"pierce": {"family": "Pierce", "n": "$pierce", "power": 0.6,
                                              "directional": True, "range": 2.5, "width": 0.35}}},
           v4_op="DirectionalPierce", v4_requires=("target", "direction")),
        ab("prism", 4, ["prism"], "prism", "retarget", "Prizma", "split_beam",
           {"mode": "add", "ops": {"prism": {"family": "Fork", "k": "$prism", "range": 1.8, "frac": 0.35,
                                             "angle_split": True, "spread_deg": 35.0}}},
           v4_op="AngleSplit", v4_requires=("target", "direction")),
        ab("illuminate", 5, ["lit"], "lit", "status_apply", "Aydınlatma", "team_damage_mark",
           {"mode": "add", "ops": {"lit": {"family": "ApplyStatus", "status": "lit", "pct": "$lit", "dur": 3}}},
           v4_op="TeamVulnerability"),
    ],
}

# ---- Blood: movement damage / intensity / rupture -----------------------------------------------------------
BLEED = {"family": "ApplyStatus", "status": "bleed", "element": "blood", "per_tile": "$per_tile", "dur": "$dur",
         "max_int": "$max_int", "int_step": 0.25, "wound_ext": "$wound_ext", "rupture": "$rupture",
         "link_pct": "$link_pct", "link_range": 1.5}
RUNES["blood"] = {
    "tr": "Kan", "order": 8, "kind": "projectile", "element": "blood", "buy": "default",
    "identity_tr": "Kanama → yoğunluk → açık yara → yırtılma → atardamar bağı.",
    "balance": {"role": "dot", "damage_stats": ["per_tile", "rupture"]},
    "grades": {
        "1": {"per_tile": 4.5, "dur": 4.0, "max_int": 2},
        "2": {"per_tile": 9.0, "dur": 4.5, "max_int": 3},
        "3": {"per_tile": 18.0, "dur": 5.0, "max_int": 4, "wound_ext": 0.4},
        "4": {"per_tile": 35.0, "max_int": 4, "rupture": 45.0},
        "5": {"per_tile": 72.0, "dur": 5.5, "max_int": 5, "rupture": 100.0, "link_pct": 0.35},
    },
    "ops": {"bleed": BLEED},
    "abilities": [
        ab("bleed", 1, ["bleed"], "move", "movement", "Kanama", "move_damage",
           {"mode": "native_attack", "ops": {"bleed": {"family": "ApplyStatus", "status": "bleed", "element": "blood",
                                                       "per_tile": "$per_tile", "dur": "$dur"}}},
           v4_op="InvokeNativeAttack"),
        ab("intensity", 2, ["bleed"], "threshold", "threshold", "Yoğunluk", "intensity",
           {"mode": "transform", "patch": {"max_int": "$max_int", "int_step": 0.20}},
           trigger_key="slot_trigger_bleed_cap", anchor="host_status", v4_op="IntensityScaling"),
        ab("open_wound", 3, ["bleed"], "wound", "movement", "Açık Yara", "wound_extend",
           {"mode": "transform", "patch": {"wound_ext": "$wound_ext"}}, anchor="host_status", v4_op="MovementRefresh"),
        ab("rupture", 4, ["bleed"], "rupture", "impact_hit", "Yırtılma", "threshold_burst",
           {"mode": "transform", "patch": {"rupture": "$rupture", "rupture_every": 4},
            "counter_fallback": {"family": "ThresholdCounter", "counter_kind": "rupture", "threshold": 3,
                                 "burst": "$rupture", "element": "@element"}},
           anchor="host_status", v4_op="CounterRupture"),
        ab("arterial_link", 5, ["bleed"], "link", "retarget", "Atardamar Bağı", "linked_damage",
           {"mode": "add", "ops": {"link": {"family": "Link", "pct": "$link_pct", "range": 1.5, "element": "@element"}}},
           v4_op="LinkedDamage"),
    ],
}

# ---- Meteor: big impact / crater / radial shrapnel / shower ---------------------------------------------------
RUNES["meteor"] = {
    "tr": "Meteor", "order": 9, "kind": "meteor", "element": "impact", "buy": "summon",
    "identity_tr": "Meteor düşüşü → krater → gök şarapneli → artçı halka → meteor yağmuru.",
    "balance": {"role": "area", "damage_stats": ["hit"]},
    "grades": {
        "1": {"hit": 17.0, "period": 3.2, "delay": 0.8},
        "2": {"hit": 21.0, "period": 3.1, "area_r": 0.45},
        "3": {"hit": 29.0, "period": 2.0, "area_r": 0.55, "frags": 3},
        "4": {"hit": 60.0, "period": 1.8, "area_r": 0.65, "ring": 0.35},
        "5": {"hit": 110.0, "period": 1.6, "area_r": 0.75, "minis": 2},
    },
    "ops": {
        "call": {"family": "MeteorCall", "period": "$period", "delay": "$delay"},
        "hit": dmg("impact", "$hit"),
        "area": {"family": "AreaImpact", "shape": "disc", "r": "$area_r", "frac": 0.6},
        "frags": {"family": "SpawnFragments", "n": "$frags", "frac": 0.4, "radial": True, "impact_group": True},
        "ring": {"family": "ExpandingRing", "delay": 0.7, "r": 1.0, "speed": 3.0, "front_width": 0.35, "frac": "$ring", "impact_group": True},
        "shower": {"family": "MultiImpact", "n": "$minis", "frac": 0.4, "spread": 0.6, "impact_group": True},
    },
    "abilities": [
        ab("meteor_strike", 1, ["call", "hit"], "event", "impact_hit", "Meteor Düşüşü", "spawn_meteor",
           {"mode": "native_attack", "ops": {"meteor": {"family": "MeteorFall", "n": 1, "delay": "$delay", "spread": 0.0,
                                                        "r": 0.65, "frac": 1.0, "impact": [dmg("impact", "$hit")]}},
            "owner": "meteor", "owner_slot": "impact"}, v4_op="InvokeNativeAttack"),
        ab("meteor_area", 2, ["area"], "area", "impact_area", "Krater Darbesi", "impact_area",
           {"mode": "add", "ops": {"area": {"family": "AreaImpact", "shape": "disc", "r": "$area_r", "frac": 0.8}}},
           v4_op="PointImpactDisc", v4_requires=("world_position",)),
        ab("meteor_fragments", 3, ["frags"], "fragment", "retarget", "Gök Şarapneli", "radial_fragment",
           {"mode": "add", "ops": {"frags": {"family": "SpawnFragments", "n": 3, "frac": 1.4, "radial": True, "impact_group": True}}},
           v4_op="ImpactShards", v4_requires=("world_position",)),
        ab("aftershock", 4, ["ring"], "ring", "impact_area", "Artçı Halka", "delay_ring",
           {"mode": "add", "ops": {"ring": {"family": "ExpandingRing", "delay": 0.7, "r": 1.25, "speed": 3.0,
                                            "front_width": 0.35, "frac": 0.7, "impact_group": True}}},
           v4_op="DelayedRing", v4_requires=("world_position",)),
        ab("meteor_shower", 5, ["shower"], "mini", "impact_hit", "Meteor Yağmuru", "meteor_shower",
           {"mode": "add", "ops": {"shower": {"family": "ScatteredImpacts", "n": 3, "spread": 0.75, "r": 0.45,
                                              "delay": 0.25, "stagger_s": 0.15, "frac": 0.55, "impact_group": True}}},
           v4_op="ScatteredImpacts", v4_requires=("world_position",)),
    ],
}

# ---- Volcano: persistent eruption factory -------------------------------------------------------------------
RUNES["volcano"] = {
    "tr": "Volkan", "order": 10, "kind": "volcano", "element": "lava", "buy": "summon",
    "identity_tr": "Volkan çağrısı → lav sıçraması → çift püskürme → lav birikintisi → kızışan krater.",
    "balance": {"role": "summon", "damage_stats": ["lava", "pool_dps"]},
    "grades": {
        "1": {"life": 6, "lava": 25.0, "period": 2.5, "blobs": 1},
        "2": {"life": 7, "lava": 32.0, "period": 2.3, "splash_r": 0.35},
        "3": {"life": 8, "lava": 33.0, "period": 2.1, "blobs": 2},
        "4": {"life": 10, "lava": 51.0, "period": 1.9, "pool_dps": 10.0, "pool_dur": 4.0},
        "5": {"life": 12, "lava": 80.0, "period": 1.7, "pool_dps": 16.0, "ramp": 0.12},
    },
    "ops": {
        "summon": {"family": "SummonVolcano", "life": "$life", "period": "$period", "blobs": "$blobs",
                   "reach": 2.5, "flight": 0.6, "ramp": "$ramp", "ramp_every": 2.0},
        "lava": dmg("lava", "$lava"),
        "splash": {"family": "AreaImpact", "shape": "splash", "r": "$splash_r", "max_targets": 3, "frac": 0.6},
        "pool": {"family": "CreateGroundField", "kind": "lava_pool", "r": 0.35, "dur": "$pool_dur",
                 "field_charge_cap": 3, "merge_owner_cell": True,
                 "native": [dmg("lava", "$pool_dps")]},
    },
    "abilities": [
        ab("lava_blob", 1, ["summon", "lava"], "event", "entity_attack", "Volkan Çağrısı", "spawn_volcano",
           {"mode": "native_attack", "ops": {"summon": {"family": "SummonVolcano", "life": "$life", "period": "$period",
                                                        "blobs": "$blobs", "reach": 2.5, "flight": 0.6,
                                                        "attack": [dmg("lava", "$lava")]}},
            "owner": "summon", "owner_slot": "attack"},
           chain_verb="lav topu düşmandan düşmana zıplayarak", v4_op="InvokeNativeAttack"),
        ab("splash", 2, ["splash"], "area", "impact_area", "Lav Sıçraması", "splash",
           {"mode": "add", "ops": {"splash": {"family": "AreaImpact", "shape": "splash", "r": "$splash_r",
                                              "max_targets": 3, "frac": 0.6}}},
           v4_op="LocalSplash", v4_requires=("world_position",)),
        ab("wide_eruption", 3, ["summon"], "extra_blobs", "entity_attack", "Çift Püskürme", "volley",
           {"mode": "add", "ops": {"volley": {"family": "Volley", "n": 2, "range": 2.0, "frac": 0.65,
                                              "carry_host": True}},
            "summon_patch": {"family": "SummonVolcano", "params": {"blobs": 2}}},
           chain_verb="ek toplar düşmandan düşmana zıplayarak", v4_op="ParallelVolley"),
        ab("lava_pool", 4, ["pool"], "field", "field_enter", "Lav Birikintisi", "leave_field",
           {"mode": "add", "ops": {"pool": {"family": "CreateGroundField", "kind": "lava_pool", "r": 0.45,
                                            "dur": "$pool_dur", "field_charge_cap": 3, "merge_owner_cell": True,
                                            "native": [dmg("@element", "$pool_dps")],
                                            "delivery": "event_position"}}},
           v4_op="StationaryField", v4_requires=("world_position",)),
        ab("heating_crater", 5, ["summon"], "ramp", "entity_attack", "Kızışan Krater", "ramp_attack_rate",
           {"mode": "transform", "patch": {"cadence_ramp": "$ramp", "cadence_step_s": 2.0, "cadence_cap": 0.6},
            "cadence_fallback": {"family": "CadenceRamp", "ramp": "$ramp", "step_s": 2.0, "cap": 0.6, "dur": 4.0},
            "summon_patch": {"family": "SummonVolcano", "params": {"ramp": "$ramp", "ramp_every": 2.0}}},
           anchor="host_status", v4_op="CadenceRamp"),
    ],
}

# ---- Golem: body block / guard / slam -------------------------------------------------------------------------
GOLEM = {"family": "SummonGolem", "hp": "$hp", "life": "$life", "attack_s": 1.0, "speed": 1.5,
         "slam_r": "$slam_r", "slam_every": "$slam_every", "slam_grounded_only": True, "slam_stagger_dur": 0.25,
         "intercept": "$intercept", "quake": "$quake"}
RUNES["golem"] = {
    "tr": "Golem", "order": 11, "kind": "golem", "element": "physical", "buy": "summon",
    "identity_tr": "Golem çağrısı → taş deri → zemin darbesi → önleme → deprem adımı.",
    "balance": {"role": "summon", "damage_stats": ["punch"]},
    "grades": {
        "1": {"hp": 60, "punch": 6.1, "life": 10},
        "2": {"hp": 75, "punch": 13.6, "life": 11, "armor": 0.10},
        "3": {"hp": 90, "punch": 23.0, "life": 12, "armor": 0.15, "slam_r": 0.7, "slam_every": 2},
        "4": {"hp": 110, "punch": 47.0, "life": 14, "armor": 0.20, "intercept": 0.4},
        "5": {"hp": 135, "punch": 85.0, "life": 15, "armor": 0.25, "quake": 1.0},
    },
    "ops": {
        "summon": GOLEM,
        "punch": dmg("physical", "$punch"),
        "armor": {"family": "ModifyIncomingDamage", "pct": "$armor"},
    },
    "abilities": [
        ab("golem_punch", 1, ["summon", "punch"], "event", "entity_attack", "Golem Çağrısı", "spawn_golem",
           {"mode": "native_attack", "ops": {"summon": {"family": "SummonGolem", "hp": "$hp", "life": "$life",
                                                        "attack_s": 1.0, "speed": 1.8, "slam_r": "$slam_r", "slam_every": "$slam_every",
                                                        "slam_grounded_only": True, "slam_stagger_dur": 0.25,
                                                        "attack": [dmg("physical", "$punch")]}},
            "owner": "summon", "owner_slot": "attack"},
           chain_verb="yumruk şok dalgası yandakine geçerek", v4_op="InvokeNativeAttack"),
        ab("stone_skin", 2, ["armor"], "defense", "defense", "Taş Deri", "guard",
           {"mode": "add", "ops": {"guard": {"family": "Guard", "pct": "$armor", "dur": 3.0, "ally_only": True}},
            "summon_patch": {"family": "SummonGolem", "incoming": {"family": "ModifyIncomingDamage",
                                                                    "pct": "$armor"}}},
           v4_op="DefensiveGuard", v4_requires=("ally_anchor",)),
        ab("ground_slam", 3, ["summon"], "slam", "impact_area", "Zemin Darbesi", "slam",
           {"mode": "add", "ops": {"slam": {"family": "AreaImpact", "shape": "ground_slam", "grounded_only": True,
                                            "every": 2, "every_scope": "node", "r": "$slam_r", "frac": 0.8,
                                            "stagger_dur": 0.25}},
            "summon_patch": {"family": "SummonGolem", "params": {"slam_r": "$slam_r", "slam_every": 2,
                                                                  "slam_grounded_only": True, "slam_stagger_dur": 0.25}}},
           v4_op="GroundedShockwave", v4_requires=("world_position",)),
        ab("intercept", 4, ["summon"], "intercept", "defense", "Önleme", "intercept",
           {"mode": "add", "ops": {"intercept": {"family": "Intercept", "r": 0.8, "dur": 2.5,
                                                 "hold_dur": "$intercept", "ally_only": True}},
            "summon_patch": {"family": "SummonGolem", "params": {"intercept": "$intercept"}}},
           v4_op="AllyIntercept", v4_requires=("ally_anchor",)),
        ab("quake_step", 5, ["summon"], "quake", "impact_area", "Deprem Adımı", "traveling_wave",
           {"mode": "add", "ops": {"quake": {"family": "TravelingWave", "shape": "strip", "length": 1.6,
                                             "width": 0.45, "speed": 3.2, "front_width": 0.35, "frac": 0.6}}},
           v4_op="PropagatingWave", v4_requires=("world_position", "direction")),
    ],
}

# ---- Hive: swarm / reproduction / coordination ----------------------------------------------------------------
HIVE = {"family": "SummonHive", "life": "$life", "beetles": "$beetles", "spawn_s": 1.5,
        "initial_beetles": "$initial_beetles", "bite_s": "$bite_s",
        "speed": 2.5, "brood": "$brood", "focus": "$focus", "relay": "$relay", "mother": "$mother"}
RUNES["hive"] = {
    "tr": "Kovan", "order": 12, "kind": "hive", "element": "physical", "buy": "summon",
    "identity_tr": "Kovan çağrısı → üreme → sürü odağı → sürü aktarımı → ana kovan.",
    "balance": {"role": "summon", "damage_stats": ["bite"]},
    "grades": {
        "1": {"life": 10, "bite": 4.2, "beetles": 2, "initial_beetles": 2, "bite_s": 1.0},
        "2": {"life": 11, "bite": 8.2, "brood": 1, "initial_beetles": 2, "bite_s": 1.0},
        "3": {"life": 12, "bite": 11.6, "beetles": 3, "initial_beetles": 2, "bite_s": 1.0, "focus": 1},
        "4": {"life": 14, "bite": 16.5, "beetles": 4, "initial_beetles": 2, "bite_s": 1.0, "relay": 1},
        "5": {"life": 16, "bite": 25.0, "beetles": 5, "initial_beetles": 2, "bite_s": 0.5, "mother": 0.85, "mother_speed": 0.15},
    },
    "ops": {"summon": HIVE, "bite": dmg("physical", "$bite")},
    "abilities": [
        ab("beetle_bite", 1, ["summon", "bite"], "event", "entity_attack", "Kovan Çağrısı", "spawn_hive",
           {"mode": "native_attack", "ops": {"summon": {"family": "SummonHive", "life": "$life", "beetles": "$beetles",
                                                        "spawn_s": 1.5, "initial_beetles": "$initial_beetles",
                                                        "bite_s": "$bite_s", "speed": 2.5,
                                                        "attack": [dmg("physical", "$bite")]}},
            "owner": "summon", "owner_slot": "attack"},
           chain_verb="ısırık yandakine sıçrayarak", v4_op="InvokeNativeAttack"),
        ab("brood", 2, ["summon"], "birth", "spawn", "Üreme", "reproduce",
           {"mode": "add", "ops": {"brood": {"family": "OnKill", "child_event": True, "range": 1.5, "frac": 0.8}},
            "summon_patch": {"family": "SummonHive", "params": {"brood": 1}}},
           v4_op="OnKillOffspringEvent"),
        ab("swarm_focus", 3, ["summon"], "mark", "mark", "Sürü Odağı", "focus",
           {"mode": "add", "ops": {"focus": {"family": "ApplyStatus", "status": "focus", "dur": 3.0}},
            "summon_patch": {"family": "SummonHive", "params": {"focus": 1}}},
           v4_op="FocusTarget"),
        ab("swarm_relay", 4, ["summon"], "relay", "entity_attack", "Sürü Aktarımı", "relay",
           {"mode": "add", "ops": {"relay": {"family": "Relay", "range": 2.5, "network_ttl": 4.0, "frac": 0.75}},
            "summon_patch": {"family": "SummonHive", "params": {"relay": 1}}},
           v4_op="RelayNetwork"),
        ab("mother_hive", 5, ["summon"], "command", "status_apply", "Ana Kovan", "spawn_support",
           {"mode": "add", "ops": {"command": {"family": "Aura", "r": 1.5, "dur": 3.0, "mult": "$mother",
                                               "ally_only": True, "dedupe_by_uid": True}},
            "summon_patch": {"family": "SummonHive", "params": {"mother": "$mother"}}},
           v4_op="AllySupportAura", v4_requires=("ally_anchor",)),
    ],
}

# ---- Mana: actual-damage economy -----------------------------------------------------------------------------------
MARK = {"family": "ApplyStatus", "status": "mana_mark", "mark_pct": "$mark_pct", "r": 1.0, "dur": "$mark_dur",
        "echo_n": "$echo", "echo_range": 1.2, "echo_fresh": True, "crystal_chance": "$crystal"}
RUNES["mana"] = {
    "tr": "Mana", "order": 13, "kind": "projectile", "element": "arcane", "buy": "default", "attack_s": 1.4,
    "identity_tr": "Mana sifonu → hasat vuruşu → mana işareti → mana yankısı → kristalleşme.",
    "balance": {"role": "economy", "damage_stats": ["hit"]},
    "grades": {
        "1": {"hit": 5.0, "siphon": 0.20, "income_cap": 3},
        "2": {"hit": 11.0, "siphon": 0.23, "harvest": 2.0, "income_cap": 5},
        "3": {"hit": 24.0, "siphon": 0.26, "mark_pct": 0.10, "mark_dur": 4, "income_cap": 10},
        "4": {"hit": 52.0, "siphon": 0.47, "mark_pct": 0.15, "echo": 2, "income_cap": 21.5},
        "5": {"hit": 115.0, "siphon": 0.53, "mark_pct": 0.20, "crystal": 0.20, "income_cap": 26},
    },
    "ops": {
        "hit": dmg("arcane", "$hit"),
        "siphon": {"family": "ManaSiphon", "siphon": "$siphon"},
        "harvest": {"family": "ApplyStatus", "status": "harvest", "dur": 3.0, "mana": "$harvest"},
        "mark": MARK,
    },
    "abilities": [
        ab("mana_siphon", 1, ["hit", "siphon"], "event", "projectile_hit", "Mana Sifonu", "siphon_actual_damage",
           {"mode": "native_attack", "ops": {"siphon": {"family": "ManaSiphon", "siphon": "$siphon"}}},
           v4_op="InvokeNativeAttack"),
        ab("harvest", 2, ["harvest"], "harvest", "status_apply", "Hasat Vuruşu", "mark_on_hit",
           {"mode": "add", "ops": {"harvest": {"family": "ApplyStatus", "status": "harvest", "dur": 3.0,
                                               "mana": "$harvest"}}},
           v4_op="NextRealDamagePayout"),
        ab("mana_mark", 3, ["mark"], "mark", "status_apply", "Mana İşareti", "shared_damage_mark",
           {"mode": "add", "ops": {"mark": {"family": "ApplyStatus", "status": "mana_mark", "mark_pct": "$mark_pct",
                                            "r": 1.0, "dur": "$mark_dur"}}},
           v4_op="NearbyDamagePayout"),
        ab("mana_echo", 4, ["mark"], "echo", "death", "Mana Yankısı", "spread_mark",
           {"mode": "transform", "patch": {"echo_n": "$echo", "echo_range": 1.2, "echo_fresh": True},
            "adapter": "micro_mark"}, anchor="host_status", v4_op="DeathMarkEcho"),
        ab("crystallize", 5, ["mark"], "crystal", "death", "Kristalleşme", "mana_stone",
           {"mode": "transform", "patch": {"crystal_chance": "$crystal"}, "adapter": "micro_mark"},
           trigger_key="slot_trigger_crystal_death", anchor="host_status", v4_op="DeathResourceContribution"),
    ],
}

# ---- Wind: path gather / countercurrent / path stream / converging vortex ----------------------------
# Provisional starting values from docs/design/wind_rune.md; the original 13 rune tables stay unchanged.
WIND_GATHER = {"family": "PathGather", "element": "wind", "route_radius": "$gather_radius", "dist": "$gather_dist",
               "anchor": "event_progress", "exclude_seed": True, "carry_host": False}
WIND_CURRENT = {"family": "CreateGroundField", "element": "wind", "kind": "route_current", "shape": "route_band",
                "r": "$current_radius", "route_radius": "$current_radius", "dur": "$current_dur",
                "tick_interval": "$current_tick_s", "tick_slot": "current",
                "route_flow": {"mode": "rewind", "dist": "$current_dist"}, "carry_host": False, "native": []}
WIND_STREAM = {"family": "PathStream", "element": "wind", "length": "$stream_length", "speed": "$stream_speed",
               "front_width": "$stream_front_width", "direction": -1, "frac": "$stream_frac", "carry_host": True}
WIND_VORTEX = {"family": "CreateGroundField", "element": "wind", "kind": "route_vortex", "shape": "route_band",
               "r": "$vortex_radius", "route_radius": "$vortex_radius", "dur": "$vortex_dur",
               "tick_interval": "$vortex_tick_s", "tick_slot": "vortex",
               "route_flow": {"mode": "converge", "dist": "$vortex_dist"}, "carry_host": True,
               "frac": "$vortex_frac", "native": []}
RUNES["wind"] = {
    "tr": "Rüzgâr", "order": 14, "kind": "projectile", "element": "wind", "buy": "default", "attack_s": 1.5,
    "identity_tr": "Hava kesiği → kavuşma → ters akım → rüzgâr tüneli → hortum.",
    "balance": {"role": "control", "damage_stats": ["hit"], "provisional": True},
    "grades": {
        "1": {"hit": 4.8},
        "2": {"hit": 8.0, "gather_radius": 0.8, "gather_dist": 0.22},
        "3": {"hit": 16.0, "gather_radius": 0.9, "gather_dist": 0.26, "current_radius": 0.7,
              "current_dist": 0.10, "current_dur": 1.5, "current_tick_s": 0.5},
        "4": {"hit": 30.0, "gather_radius": 1.0, "gather_dist": 0.30, "current_radius": 0.8,
              "current_dist": 0.12, "stream_length": 1.6, "stream_speed": 2.0,
              "stream_front_width": 0.15, "stream_frac": 0.30},
        "5": {"hit": 60.0, "gather_radius": 1.1, "gather_dist": 0.34, "current_radius": 0.9,
              "current_dist": 0.14, "current_dur": 2.0, "stream_length": 2.0, "stream_frac": 0.35,
              "vortex_radius": 1.1, "vortex_dist": 0.10, "vortex_dur": 2.0,
              "vortex_tick_s": 0.5, "vortex_frac": 0.15},
    },
    "ops": {"hit": dmg("wind", "$hit"), "gather": WIND_GATHER, "current": WIND_CURRENT,
            "stream": WIND_STREAM, "vortex": WIND_VORTEX},
    "abilities": [
        ab("wind_hit", 1, ["hit"], "event", "projectile_hit", "Hava Kesiği", "hit",
           {"mode": "native_attack", "ops": {"hit": dmg("wind", "$hit")}},
           trigger_key="slot_trigger_wind_hit", v4_op="InvokeNativeAttack"),
        ab("confluence", 2, ["gather"], "gather", "forced_move", "Kavuşma", "path_gather",
           {"mode": "add", "ops": {"gather": dict(WIND_GATHER, element="@element", delivery="event_position")}},
           trigger_key="slot_trigger_confluence", anchor="event_progress", v4_op="PathGather",
           v4_requires=("world_position",)),
        ab("countercurrent", 3, ["current"], "current", "field", "Ters Akım", "route_current",
           {"mode": "add", "ops": {"current": dict(WIND_CURRENT, element="@element", delivery="event_position")}},
           trigger_key="slot_trigger_countercurrent", anchor="event_progress", v4_op="CreateField",
           v4_requires=("world_position",)),
        ab("wind_tunnel", 4, ["stream"], "pass", "retarget", "Rüzgâr Tüneli", "path_stream",
           {"mode": "add", "ops": {"stream": dict(WIND_STREAM, element="@element", delivery="event_position")}},
           trigger_key="slot_trigger_wind_tunnel", anchor="event_progress", v4_op="PathStream",
           v4_requires=("world_position",)),
        ab("vortex", 5, ["vortex"], "vortex", "field", "Hortum", "route_vortex",
           {"mode": "add", "ops": {"vortex": dict(WIND_VORTEX, element="@element", delivery="event_position")}},
           trigger_key="slot_trigger_vortex", anchor="event_progress", v4_op="CreateField",
           v4_requires=("world_position",)),
    ],
}

for _rid, _r in RUNES.items():
    # Ability order matters for compilation (ops are built in ability order); keep grades 1..5.
    assert [a["grade"] for a in _r["abilities"]] == [1, 2, 3, 4, 5], _rid
    _r["abilities"].sort(key=lambda a: a["grade"])

VNEXT = {
    "version": "vnext-1",
    "date": "2026-11-09",
    "source": "user spec RUNECRAFT_RUNE_KIT_VNEXT.md (2026-11-09); implementation report docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md",
    "grade_budget": BUDGET,
    "grade_budget_note": "Total native effect budget per reference 1.5 s attack, shared by every native mechanic of the grade (spec §4.1).",
    "pressure": {
        "window_s": 6.0,
        "alpha": 0.30,
        "economy_alpha": 0.70,
        "depth_base": 1.35,
        "economy_depth_base": 1.0,
        "quality_host_grade": 0.15,
        "realized_window": True,
        "crowd_density": 0.6,
        "route_density": 1.0,
        "success": 0.8,
        "kill_share": 0.15,
        "heal_share": 0.1,
        "field_targets": 1.2,
        "move_tiles_s": 1.0,
        "default_threshold": 3,
        "note": "R = max(1, N/N0) for one graft node; per-contact damage x R^-alpha x depth_base^(depth-1) x Q; economy uses economy_alpha. N = projected effective contacts in window_s at the receiving slot, N0 = the same mechanic natively. Counts, durations, radii and spawns are never scaled. At runtime the realized contacts of the node in the last window_s replace the projection when larger (scheduled bursts count at scheduling).",
    },
    "removed_caps": ["applications_per_root_event", "fields_per_tower", "max_generation / propagation ring cap",
                     "off_carrier ICD and x0.5 power", "mini summon ICD, x0.5 power, x0.5 life, one blob/beetle, no slam",
                     "meteor graft period x2", "extra_beetles_from_brood", "status_tick_only_first_propagates",
                     "stun ICD", "carrier coefficients / width decay / sibling diminishing / depth x0.72"],
    "lineage": "A trigger node (propagator, counter, replay, spawn, spread, relay) never runs again inside its own event lineage. Natural later events (status ticks, summon attacks, field ticks, deaths) start a new lineage.",
    "adapters": {
        "imprint": {"status": "imprint", "dur": 3.0, "amp_per_level": 0.08,
                    "note": "Host has no status/DoT: a 3 s host-element carrier status receives the transform. No damage of its own; each extra stack/intensity level makes the owning tower's damage on that target +amp_per_level."},
        "micro_mark": {"status": "mana_mark", "dur": 3.0, "mark_pct": 0.05,
                       "note": "Mana transforms on a host without a status create a small 3 s mana mark."},
        "virtual_impact": "tick/area events act as an impact at the same target/position",
        "death_listener": "OnDeath: a host-conditioned watch; the death runs its sub-event",
        "area_seed": "field mechanics on a host without a field create one at the event position",
        "summon": "summon mechanics spawn a real unit at the event position (every event, full lifetime)",
        "support_anchor": "Guard / Aura target the tower's summons, then the castle ward",
        "actual_damage": "economy only converts damage that removed HP",
    },
    "control": {"resist_per_s": 0.25, "resist_max": 0.75, "decay_after_s": 4.0, "boss_base": 0.0,
                "note": "Repeated freeze/stun/hold on one target builds control_resistance (target-specific); it fades after decay_after_s without control. Applies to duration, never to whether the event happens. Bosses' base resistance is their data trait (enemies.boss.control_resist), so boss_base stays 0 to avoid counting it twice."},
    "route_control": {"credit_max": 1.0, "regen_per_tile": 0.25,
                      "note": "Provisional route-flow rewind credit, shared by all sources on one target. Only actual natural forward walking regenerates credit; actual backward route movement consumes it. Requests soften by credit/credit_max. Does not change legacy ForceMove."},
    "statuses_dot": ["burn", "poison", "bleed", "imprint"],
    "transform_keys": {
        "extra_max_stacks": "add", "accel": "min", "heal_supp": "max", "acid_shred": "max", "contagion_n": "max",
        "contagion_range": "max", "contagion_frac": "max", "echo_n": "max", "echo_range": "max",
        "persist": "max", "max_int": "max", "int_step": "max", "wound_ext": "max", "rupture": "max",
        "rupture_every": "min", "crystal_chance": "max", "cadence_ramp": "max", "cadence_step_s": "min",
        "cadence_cap": "min",
    },
}

V4 = {
    "version": "v4-1",
    "date": "2026-11-22",
    "decisions": ["K-V4-01", "K-V4-02", "K-V4-03", "K-V4-04", "K-V4-05",
                  "K-V4-06", "K-V4-07", "K-V4-08", "K-V4-09", "K-V4-10"],
    "craft_modes": ["mechanic_fusion", "native_attack", "root_replacement", "legacy_bundle"],
    "save_version": 13,
    "field_first_tick_deferred": True,
}


def build(spec: dict) -> dict:
    out = deepcopy(spec)
    out["summon_decay"] = {"stretch": 1.6, "hive_hp": 100.0}
    out.setdefault("summon_defense", {})["contact_window_s"] = 1.0
    out["summon_defense"]["note"] = (
        "D6: normal-enemy HP ratio W/M over W1/M1 scales both summon HP and contact DPS. "
        "Strongest incoming reduction wins; frozen/stunned enemies cannot attack; navigation unchanged. "
        "Golem defense grafts react once per attacker per contact cycle."
    )
    out["version"] = 2
    out["date"] = "2026-11-22"
    out["status"] = "Crafting Engine V4 (70 abilities, 3 craft modes, K-V4-01..K-V4-10; Wind provisional)"
    out["runes"] = deepcopy(RUNES)
    out["ability_migrations"] = {"water": {"push": "hydrostatic_head", "backflow": "decompression",
                                           "wave": "pressure_wave"},
                                 "poison": {"heal_suppression": "corrosion"}}   # user 9 Dec 2026
    out["statuses"]["wet"]["head"] = {"step_s": 0.5, "cap": 5}
    out["carriers"]["decompression_splash"] = dict(out["carriers"]["impact_area"], tr="basınç sıçraması",
                                                   chain_verb="sıçrama")  # unique verb key (Claude 2026-12-02)
    out["vnext"] = VNEXT
    out["v4"] = V4
    c = out["coefficients"]
    c["model"] = "vnext"
    c["note_vnext"] = "vNext/V4: one central frequency normalization (vnext.pressure). Legacy carrier coefficients, width decay, sibling diminishing, off-carrier and mini multipliers are not applied."
    c["damage_params"] = sorted(set(c["damage_params"]) | {"heat_dmg", "ember_dmg", "lava", "punch", "bite", "trail_dps", "burst"})
    out["graft_pick_mode"] = "picked"
    wv = out["waves"]
    wv["hp_growth"] = round(2.25 ** 0.2, 4)
    wv["hp_growth_note"] = "vNext (2026-11-09): enemy HP growth per wave = vNext grade budget growth per camp^(1/5); was 1.22 (pre-vNext grade curve x2.7 per camp). Provisional, measured in docs/research/vnext_balance/."
    b = out["budgets"]
    for k in ("applications_per_root_event", "max_generation", "generation_per_depth", "max_generation_hard",
              "fields_per_tower", "extra_beetles_from_brood", "status_spread_once", "note_v2"):
        b.pop(k, None)
    b["note"] = "vNext/V4: no gameplay caps on applications, fields, generations or summons (vnext.removed_caps). Lineage stops semantic self-recursion."
    ge = out.get("graft_everywhere", {})
    out["graft_everywhere"] = {"note": "V4: every donor mechanic adapts via typed capabilities and universal adapters (vnext.adapters + v4). No pair-specific code.",
                               "attack_families": ge.get("mini_summon", {}).get("attack_families", [])}
    st = out["statuses"]
    st.update({
        "conductive": {"tr": "iletken", "kind": "mark"},
        "focus": {"tr": "sürü odağı", "kind": "mark"},
        "harvest": {"tr": "hasat izi", "kind": "mark"},
        "prime": {"tr": "hazırlık", "kind": "mark"},
        "imprint": {"tr": "iz", "kind": "carrier"},
        "guard": {"tr": "koruma", "kind": "support"},
        "held": {"tr": "tutulma", "kind": "control"},
        "death_watch": {"tr": "ölüm izleme", "kind": "carrier"},
    })
    st["stun"].pop("icd", None)
    fam = out["family_tr"]
    fam.update({"Fork": "çatal", "Line": "çatlak hat", "Replay": "geri akış", "Ring": "artçı halka",
                "ExpandingRing": "genişleyen halka", "TravelingWave": "ilerleyen dalga",
                "ScatteredImpacts": "dağınık darbeler", "ThresholdCounter": "eşik patlaması",
                "InvokeNativeAttack": "doğal saldırı", "Intercept": "önleme", "CadenceRamp": "hızlanan tempo",
                "Volley": "çift atış", "Relay": "aktarım", "Aura": "komuta alanı", "Link": "bağ",
                "OnDeath": "ölümde", "OnKill": "öldürmede", "MeteorFall": "meteor", "Wave": "sarsıntı dalgası",
                "Guard": "koruma", "HeadReader": "su basıncı", "Decompression": "basınç boşalması", "PathGather": "yolda yakınsama", "PathStream": "yol tüneli"})
    out["element_tr"]["wind"] = "rüzgâr"
    out["principles"] = [
        "V4 (2026-11-22): 3 distinct crafting modes — Mode A MECHANIC_FUSION (G2-G5, host element/payload), Mode B NATIVE_ATTACK (G1, full donor native attack at actual item grade + G1 subtree only), Mode C ROOT_REPLACEMENT (same-family prepared A replaces B's root, never A+B).",
        "No gameplay caps: every meteor, volcano, fragment, wave and field is real. Power per contact falls with trigger pressure R = N/N0.",
        "Distinct geometries, valid_hit_uid deduplication, per-impact branch target groups, ally-only support anchors, and zero rune-pair code.",
    ]
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    spec = json.loads(SPEC.read_text())
    if spec.get("coefficients", {}).get("model") == "vnext":
        # Idempotent: rebuild from the current file (non-rune sections are preserved).
        pass
    new = build(spec)
    text = json.dumps(new, ensure_ascii=False, indent=1) + "\n"
    if a.check:
        if SPEC.read_text() != text:
            print("data/rune_mechanics_v1.json differs from tools/vnext/build_spec.py output", file=sys.stderr)
            return 1
        print("vnext spec up to date")
        return 0
    SPEC.write_text(text)
    n = sum(len(r["abilities"]) for r in new["runes"].values())
    print(f"wrote {SPEC.relative_to(ROOT)}: {len(new['runes'])} runes, {n} abilities")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

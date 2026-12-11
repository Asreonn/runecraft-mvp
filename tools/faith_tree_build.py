#!/usr/bin/env python3
"""Faith tree layout v2 — "the rune world-tree" (Claude design, 2026-12-08; user: "ağaç yapısına benzesin, dallanma
olsun, tasarımsal açıdan şaheser olsun, boş bir örüntü değil").

Rewrites ONLY `edges`, `pos` and `icon` of data/meta/faith_tree_v1.json (ids, kinds, ranks, costs, effects and unlocks
stay; the 54 v3_* stats keep working). The composition:

  canopy (up)   Four starting runes are knots on boughs that grow out of the trunk. Every rune knot forks into two
                twigs (its own nodes; the keystone sits at the tip of the longer twig). Between two neighbouring runes a
                shared "axis" twig grows from the facing first nodes of both (area between fire and ice, control between
                ice and water, conduction between water and electric; tick on fire's far side, chain on electric's far
                side) and forks into the two locked runes it leads to (tick -> blood / poison, area -> volcano / meteor,
                control -> golem / stone, conduction -> hive / wind, chain -> mana / light). Each locked rune is a knot
                with two short twigs of its own. So a build reads as one branch: fire -> tick -> poison.
  craft         The trunk's two side shoots at trunk height (grade caps left, graft/body caps right).
  roots (down)  The tower taproot fans into five roots (marksman, multi, special, support, siege); the merchant and
                event roots run down the left and right flanks.

Icons: rune knots draw their 3D rune render; every other node names a factory icon ("ability:<id>" / "ui:<id>") or a
tower body render ("body:<id>"). Run: python3 tools/faith_tree_build.py  (then tools/tree_layout_check.py).
"""
from __future__ import annotations

import json
import math
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parents[1]
DATA = ROOT_DIR / "data/meta/faith_tree_v1.json"

INNER = ["FIRE", "ICE", "WATER", "ELECTRIC"]
INNER_X = [-960.0, -320.0, 320.0, 960.0]
HUB_Y = -330.0
AXES = ["TICK", "AREA", "CONTROL", "CONDUCT", "CHAIN"]
AXIS_X = [-1280.0, -640.0, 0.0, 640.0, 1280.0]
AXIS_OUT = {"TICK": ("BLOOD", "POISON"), "AREA": ("VOLCANO", "METEOR"), "CONTROL": ("GOLEM", "STONE"),
            "CONDUCT": ("HIVE", "WIND"), "CHAIN": ("MANA", "LIGHT")}
# per inner rune: (left twig, right twig); the first node of each twig carries the neighbouring axis.
TWIGS = {
    "FIRE": (["FIRE_K2", "FIRE_K3", "FIRE_KEY"], ["FIRE_K1", "FIRE_N1"]),          # tick twig -> TICK, damage -> AREA
    "ICE": (["ICE_K1", "ICE_N1"], ["ICE_K2", "ICE_K3", "ICE_KEY"]),                # slow -> AREA, freeze -> CONTROL
    "WATER": (["WATER_K1", "WATER_K3", "WATER_KEY"], ["WATER_K2", "WATER_N1"]),     # status -> CONTROL, wet dmg -> CONDUCT
    "ELECTRIC": (["ELECTRIC_K1", "ELECTRIC_N1"], ["ELECTRIC_K2", "ELECTRIC_K3", "ELECTRIC_KEY"]),  # -> CONDUCT, chain -> CHAIN
}
# twig node offsets from the knot (x mirrored for the left twig): a twig rises steeply and leans out a little
TWIG_STEPS = [(115.0, -150.0), (160.0, -300.0), (175.0, -450.0)]
AXIS_E1_Y = HUB_Y - 190.0
AXIS_E2_Y = HUB_Y - 360.0
OUTER_Y = HUB_Y - 620.0
OUTER_SPREAD = 160.0
OUTER_TWIG = [(-70.0, -150.0), (-80.0, -300.0)]           # left twig K1 -> N1; right twig mirrored K2 -> KEY

CANOPY_SCALE = 1.5
# merchant / event root clusters (v3): ordered branches, each a short chain hanging from the cluster root
MERCHANT_BRANCHES = [
    # merchants v4 (docs/design/MERCHANTS_V4.md §4)
    ["MERCH_K1", "MERCH_K4", "MERCH_K6"],                       # castle lodging (resident merchants)
    ["MERCH_M1", "MERCH_M2", "MERCH_K3", "MERCH_M4"],           # rune merchant -> packer -> champion chest -> gambler
    ["MERCH_M3", "MERCH_N1", "MERCH_M5"],                       # money changer -> old friend -> priest
    ["MERCH_K2", "MERCH_K5", "MERCH_M6"],                       # invitation -> prices -> blacksmith
]
EVENT_BRANCHES = [
    ["EV_K1", "EV_K3", "EV_K5", "EV_K7"],                       # starting resources
    ["EV_K2", "EV_K6"],                                         # castle
    ["EV_M2", "EV_K4", "EV_M4", "EV_N1"],                       # event groups
    ["EV_M1", "EV_M3", "EV_M5", "EV_N2"],                       # map elements
]
ROOT_SCALE_X = 1.3
ROOT_SCALE_Y = 1.0

ICONS = {
    # inner runes
    "FIRE_K1": "ability:fire_hit", "FIRE_K2": "ability:burn", "FIRE_K3": "ability:intensity",
    "FIRE_N1": "ability:ember_splash", "FIRE_KEY": "ability:heat_wave",
    "ICE_K1": "ability:chill", "ICE_K2": "ability:freeze", "ICE_K3": "ability:crystallize",
    "ICE_N1": "ability:ice_shards", "ICE_KEY": "ability:frost_nova",
    "WATER_K1": "ability:wet", "WATER_K2": "ability:water_hit", "WATER_K3": "ability:hydrostatic_head",
    "WATER_N1": "ability:splash", "WATER_KEY": "ability:countercurrent",
    "ELECTRIC_K1": "ability:electric_hit", "ELECTRIC_K2": "ability:chain", "ELECTRIC_K3": "ability:fork_arc",
    "ELECTRIC_N1": "ability:confluence", "ELECTRIC_KEY": "ability:overload",
    # axes
    "AXIS_TICK_E1": "ability:poison_tick", "AXIS_TICK_E2": "ability:toxic_stack",
    "AXIS_AREA_E1": "ability:pressure_wave", "AXIS_AREA_E2": "ability:meteor_area",
    "AXIS_CONTROL_E1": "ability:concussion", "AXIS_CONTROL_E2": "ability:chill",
    "AXIS_CONDUCT_E1": "ability:conductive", "AXIS_CONDUCT_E2": "ability:wet",
    "AXIS_CHAIN_E1": "ability:pierce", "AXIS_CHAIN_E2": "ability:fork_arc",
    # locked runes (K1, K2, N1, KEY)
    "BLOOD_K1": "ability:bleed", "BLOOD_K2": "ability:open_wound", "BLOOD_N1": "ability:rupture", "BLOOD_KEY": "ability:arterial_link",
    "POISON_K1": "ability:poison_tick", "POISON_K2": "ability:toxic_stack", "POISON_N1": "ability:contagion", "POISON_KEY": "ability:resistant_toxin",
    "VOLCANO_K1": "ability:lava_pool", "VOLCANO_K2": "ability:lava_blob", "VOLCANO_N1": "ability:wide_eruption", "VOLCANO_KEY": "ability:heating_crater",
    "METEOR_K1": "ability:meteor_shower", "METEOR_K2": "ability:meteor_area", "METEOR_N1": "ability:aftershock", "METEOR_KEY": "ability:meteor_strike",
    "GOLEM_K1": "ability:stone_skin", "GOLEM_K2": "ability:golem_punch", "GOLEM_N1": "ability:quake_step", "GOLEM_KEY": "ability:ground_slam",
    "STONE_K1": "ability:armor_shred", "STONE_K2": "ability:fragments", "STONE_N1": "ability:fracture_line", "STONE_KEY": "ability:stone_hit",
    "HIVE_K1": "ability:beetle_bite", "HIVE_K2": "ability:brood", "HIVE_N1": "ability:swarm_focus", "HIVE_KEY": "ability:mother_hive",
    "WIND_K1": "ability:vortex", "WIND_K2": "ability:wind_hit", "WIND_N1": "ability:wind_tunnel", "WIND_KEY": "ability:decompression",
    "MANA_K1": "ability:mana_siphon", "MANA_K2": "ability:mana_echo", "MANA_N1": "ability:mana_mark", "MANA_KEY": "ability:overload",
    "LIGHT_K1": "ability:light_beam", "LIGHT_K2": "ability:dazzle", "LIGHT_N1": "ability:prism", "LIGHT_KEY": "ability:illuminate",
}
SMALL_UI = {"crit_chance": "ability:pierce", "crit_mult": "ability:intercept", "attack_speed": "ability:overload",
            "rune_power": "ability:intensity", "range": "ability:illuminate", "support_potency": "ability:swarm_relay",
            "v3_combine_fee": "ui:hammer", "v3_graft_fee": "ui:hammer", "v3_body_combine_fee": "ui:hammer",
            "catalogue_capacity": "ui:plus", "resident_capacity": "ui:plus", "trade_open_price": "ui:scales", "showcase_extra": "ui:expand",
            "shop_price": "ui:scales", "extra_merchant": "ui:scales", "v3_start_mana": "ui:mana",
            "v3_castle_max_hp": "ui:castle", "v3_start_stones": "ui:gain", "v3_event_extra_choice": "ui:plus",
            "v3_champion_artifact_choices": "ui:skull_badge", "v3_start_artifact_rerolls": "ui:refresh",
            "v3_high_ground_range": "ui:up", "v3_crit_hunt_mark": "ability:intercept",
            "v3_multi_flow_haste": "ability:fork_arc", "v3_siege_tremor_slow": "ability:quake_step",
            "v3_support_dual_bond": "ability:arterial_link"}


def _icon(n: dict) -> str:
    nid = n["id"]
    if nid in ICONS:
        return ICONS[nid]
    unlock = n.get("unlock") or {}
    if unlock.get("type") == "rune_family":
        return "rune:" + str(unlock["value"])
    if unlock.get("type") == "body":
        v = unlock["value"]
        return "body:" + str(v[0] if isinstance(v, list) else v)
    if unlock.get("type") == "cap":
        return "ui:hammer"
    if unlock.get("type") == "map_element":
        return "ui:up"
    if unlock.get("type") == "event_group":
        return "ui:castle"
    if nid == "MERCHANT_ROOT" or n.get("region") == "merchant":
        return "ui:scales"
    for e in n.get("effects", []):
        if e.get("stat") in SMALL_UI:
            return SMALL_UI[e["stat"]]
    return "ui:gear"


def _p(x: float, y: float) -> list[float]:
    return [round(x, 1), round(y, 1)]


def build(data: dict) -> dict:
    by = {n["id"]: n for n in data["nodes"]}
    pos: dict[str, list[float]] = {"ROOT": _p(0, 0)}
    edges: dict[str, list[str]] = {nid: list(n.get("edges", [])) for nid, n in by.items()}

    # canopy: rune knots, their two twigs
    first_of: dict[tuple[str, str], str] = {}
    for fam, x in zip(INNER, INNER_X):
        hub = f"{fam}_ROOT"
        pos[hub] = _p(x, HUB_Y)
        edges[hub] = ["ROOT"]
        for side, twig in zip((-1.0, 1.0), TWIGS[fam]):
            prev = hub
            for k, nid in enumerate(twig):
                dx, dy = TWIG_STEPS[k]
                pos[nid] = _p(x + side * dx, HUB_Y + dy)
                edges[nid] = [prev]
                prev = nid
            first_of[(fam, "L" if side < 0 else "R")] = twig[0]

    # shared axes between neighbours, forking into the two locked runes
    neighbours = {"TICK": [("FIRE", "L")], "AREA": [("FIRE", "R"), ("ICE", "L")],
                  "CONTROL": [("ICE", "R"), ("WATER", "L")], "CONDUCT": [("WATER", "R"), ("ELECTRIC", "L")],
                  "CHAIN": [("ELECTRIC", "R")]}
    for axis, ax in zip(AXES, AXIS_X):
        e1, e2 = f"AXIS_{axis}_E1", f"AXIS_{axis}_E2"
        pos[e1] = _p(ax, AXIS_E1_Y)
        pos[e2] = _p(ax, AXIS_E2_Y)
        edges[e1] = [first_of[k] for k in neighbours[axis]]
        edges[e2] = [e1]
        for side, fam in zip((-1.0, 1.0), AXIS_OUT[axis]):
            hx = ax + side * OUTER_SPREAD
            hub = f"{fam}_M"
            pos[hub] = _p(hx, OUTER_Y)
            edges[hub] = [e2]
            for tw_side, twig in ((-1.0, [f"{fam}_K1", f"{fam}_N1"]), (1.0, [f"{fam}_K2", f"{fam}_KEY"])):
                prev = hub
                for k, nid in enumerate(twig):
                    dx, dy = OUTER_TWIG[k]
                    pos[nid] = _p(hx + tw_side * -dx, OUTER_Y + dy)
                    edges[nid] = [prev]
                    prev = nid

    # craft: two side shoots at trunk height, wide apart so the centre's name and the shoots' names never touch
    for side, prefix in ((-1.0, "CRAFT_L"), (1.0, "CRAFT_R")):
        for i in range(1, 5):
            pos[f"{prefix}{i}"] = _p(side * (300.0 + 210.0 * (i - 1)), 0.0)

    # roots v3 (Claude 2026-12-09; user: "tüccar zinciri sıkışık ve düz, sıkıcı"): the taproot sits well below the
    # centre; every root zig-zags (alternate stones lean left/right) instead of running as a ruler line; the merchant
    # and event roots are no longer one long chain but small root clusters with 3-4 short branches each.
    pos["TOWER_ROOT"] = _p(0, 330)
    fans = [("tw_marksman", -840.0), ("tw_multi", -420.0), ("tw_special", 0.0), ("tw_support", 420.0), ("tw_siege", 840.0)]
    for arm, fx in fans:
        chain = [n["id"] for n in data["nodes"] if n.get("arm") == arm]
        for k, nid in enumerate(chain):
            lean = 46.0 if k % 2 else -46.0
            pos[nid] = _p(fx + lean + (fx / 840.0) * 30.0 * k, 540.0 + 195.0 * k)
    for root_id, sx, branches in (("MERCHANT_ROOT", -1.0, MERCHANT_BRANCHES), ("EVENT_ROOT", 1.0, EVENT_BRANCHES)):
        rx = sx * 1640.0
        pos[root_id] = _p(rx, 360.0)
        edges[root_id] = ["ROOT"]
        nb = len(branches)
        for b, chain in enumerate(branches):
            # branches fan outward from the cluster root: the inner one points at the towers, the outer one away
            bx = rx + sx * (b - (nb - 1) * 0.5) * 270.0
            prev = root_id
            for k, nid in enumerate(chain):
                lean = 34.0 if k % 2 else -34.0
                pos[nid] = _p(bx + sx * lean, 560.0 + 195.0 * k)
                edges[nid] = [prev]
                prev = nid

    for nid, n in by.items():
        if nid not in pos:
            raise SystemExit(f"no position for {nid}")
        x, y = pos[nid]
        # breathing room: the canopy is drawn 1.5x apart (stones + names never touch at reading zoom), the roots a bit less
        n["pos"] = _p(x * CANOPY_SCALE, y * CANOPY_SCALE) if y < 0 else _p(x, y)
        n["edges"] = edges[nid]
        n["icon"] = _icon(n)
    data["layout"] = {"style": "world_tree", "node_radius": 22, "label_size": [120, 18], "label_gap": 4,
                      "doc": "tools/faith_tree_build.py (Claude 2026-12-08, roots v3 2026-12-09)"}
    data["version"] = max(int(data.get("version", 1)), 2)
    return data


def main() -> None:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    data = build(data)
    DATA.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"faith tree v2 layout written: {len(data['nodes'])} nodes")


if __name__ == "__main__":
    main()

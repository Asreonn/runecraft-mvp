"""Stateless Crafting Engine V4 mode, capability-adapter and sibling-transform registry.

Exact Python twin of scripts/rune_modes.gd. Zero rune-pair branches.
"""
from __future__ import annotations

MODE_NATIVE_ROOT = "native_root"
MODE_MECHANIC_FUSION = "mechanic_fusion"
MODE_NATIVE_ATTACK = "native_attack"
MODE_ROOT_REPLACEMENT = "root_replacement"
MODE_LEGACY_BUNDLE = "legacy_bundle"
MAX_ROOT_REPLACE_DEPTH = 16


def _ability(spec: dict, rune_id: str, ability_id: str):
    if not ability_id or rune_id not in spec["runes"]:
        return None
    r = spec["runes"][rune_id]
    if "ability_by_id" in r:
        return r["ability_by_id"].get(ability_id)
    for a in r.get("abilities", []):
        if a.get("id") == ability_id:
            return a
    return None


def is_g1_pick(spec: dict, rune_id: str, pick: str) -> bool:
    a = _ability(spec, rune_id, pick)
    return a is not None and int(a["grade"]) == 1


def resolve_craft_mode(spec: dict, node, depth: int) -> str:
    rr = getattr(node, "root_replacement", None) if not isinstance(node, dict) else node.get("root_replacement")
    if depth == 0:
        return MODE_ROOT_REPLACEMENT if rr is not None else MODE_NATIVE_ROOT
    pick = getattr(node, "pick", "") if not isinstance(node, dict) else node.get("pick", "")
    if not pick:
        return MODE_LEGACY_BUNDLE
    rid = getattr(node, "rune", "") if not isinstance(node, dict) else node.get("rune", "")
    if is_g1_pick(spec, str(rid), str(pick)):
        return MODE_NATIVE_ATTACK
    return MODE_MECHANIC_FUSION


def max_used_grade(spec: dict, node, _seen=None) -> int:
    if node is None:
        return 1
    seen = set() if _seen is None else set(_seen)
    if id(node) in seen:
        return 5
    seen.add(id(node))
    grade = getattr(node, "grade", 1) if not isinstance(node, dict) else node.get("grade", 1)
    rid = str(getattr(node, "rune", "") if not isinstance(node, dict) else node.get("rune", ""))
    grafts = getattr(node, "grafts", {}) if not isinstance(node, dict) else node.get("grafts", {})
    rr = getattr(node, "root_replacement", None) if not isinstance(node, dict) else node.get("root_replacement")
    mg = max(1, min(5, int(grade)))
    if rid in spec["runes"]:
        for ab, kids in grafts.items():
            if kids:
                ab_def = _ability(spec, rid, str(ab))
                if ab_def is not None:
                    mg = max(mg, int(ab_def["grade"]))
    if rr is not None:
        mg = max(mg, max_used_grade(spec, rr, seen))
    return mg


def effective_root(node):
    cur = node
    steps = 0
    while cur is not None and steps < MAX_ROOT_REPLACE_DEPTH:
        rr = getattr(cur, "root_replacement", None) if not isinstance(cur, dict) else cur.get("root_replacement")
        if rr is None:
            break
        cur = rr
        steps += 1
    return cur


def collect_replacement_grafts(node, outer_only_ability: str = "") -> dict:
    chain = []
    cur = node
    seen = set()
    while cur is not None and len(chain) <= MAX_ROOT_REPLACE_DEPTH:
        if id(cur) in seen:
            break
        seen.add(id(cur))
        chain.append(cur)
        rr = getattr(cur, "root_replacement", None) if not isinstance(cur, dict) else cur.get("root_replacement")
        if rr is None:
            break
        cur = rr
    chain.reverse()
    merged: dict = {}
    for i, layer in enumerate(chain):
        is_outer = (i == len(chain) - 1) and len(chain) > 1
        gmap = getattr(layer, "grafts", {}) if not isinstance(layer, dict) else layer.get("grafts", {})
        if not isinstance(gmap, dict):
            continue
        for ab, kids in gmap.items():
            if is_outer and outer_only_ability and str(ab) != outer_only_ability:
                continue
            if kids:
                merged.setdefault(ab, []).extend(kids)
    return merged


def any_blessed_in_chain(node) -> bool:
    cur = node
    steps = 0
    while cur is not None and steps <= MAX_ROOT_REPLACE_DEPTH:
        blessed = getattr(cur, "blessed", False) if not isinstance(cur, dict) else cur.get("blessed", False)
        if blessed:
            return True
        rr = getattr(cur, "root_replacement", None) if not isinstance(cur, dict) else cur.get("root_replacement")
        if rr is None:
            break
        cur = rr
        steps += 1
    return False


def validate_root_replacement(spec: dict, carrier_b, prepared_a) -> dict:
    if carrier_b is None or prepared_a is None:
        return {"code": "root_invalid", "reason": "invalid_node"}
    br = str(getattr(carrier_b, "rune", "") if not isinstance(carrier_b, dict) else carrier_b.get("rune", ""))
    ar = str(getattr(prepared_a, "rune", "") if not isinstance(prepared_a, dict) else prepared_a.get("rune", ""))
    if br not in spec["runes"] or ar not in spec["runes"]:
        return {"code": "unknown_rune", "reason": ar if ar not in spec["runes"] else br}
    if ar != br:
        return {"code": "root_family_mismatch", "reason": "family_mismatch"}
    seen = {id(carrier_b)}
    cur = prepared_a
    depth = 0
    while cur is not None:
        if id(cur) in seen:
            return {"code": "root_cycle", "reason": "cycle"}
        seen.add(id(cur))
        depth += 1
        if depth > MAX_ROOT_REPLACE_DEPTH:
            return {"code": "root_cycle", "reason": "depth"}
        cur = getattr(cur, "root_replacement", None) if not isinstance(cur, dict) else cur.get("root_replacement")
    need = max_used_grade(spec, prepared_a)
    have = int(getattr(carrier_b, "grade", 0) if not isinstance(carrier_b, dict) else carrier_b.get("grade", 0))
    if have < need:
        return {"code": "root_grade_too_low", "need": need, "have": have, "reason": "grade"}
    return {}


def host_capabilities(spec: dict, host: dict) -> dict:
    carrier = str(host.get("carrier", "event"))
    st = host.get("status")
    sm = host.get("summon")
    dot_list = spec.get("vnext", {}).get("statuses_dot", ["burn", "poison", "bleed", "imprint"])
    st_name = str(st.params.get("status", "")) if st is not None else ""
    return {
        "carrier": carrier,
        "has_target": True,
        "has_world_position": True,
        "has_direction": True,
        "has_status": st is not None,
        "has_dot_status": st is not None and st_name in dot_list,
        "has_mark_status": st is not None and st_name == "mana_mark",
        "has_summon": sm is not None,
        "summon_family": str(sm.family) if sm is not None else "",
        "has_ally_anchor": True,
        "ally_anchor_kind": "summon" if sm is not None else "tower_or_castle",
        "has_damage": carrier in (
            "projectile_hit", "impact_hit", "entity_attack", "dot_tick", "impact_area", "decompression_splash",
            "field", "retarget", "movement", "threshold", "event",
        ),
        "has_link_graph": True,
        "is_repeatable": carrier != "death",
    }


def resolve_adapter(spec: dict, ability: dict, host: dict) -> dict:
    caps = host_capabilities(spec, host)
    v4 = ability.get("v4", {})
    reqs = v4.get("requires", [])
    for req in reqs:
        r = str(req)
        if r == "strict_ally_unit" and not caps["has_summon"]:
            return {"ok": False, "adapter": "", "anchor_fallback": "", "reason": "requires_ally_unit"}
        if r == "world_position" and not caps["has_world_position"]:
            return {"ok": False, "adapter": "", "anchor_fallback": "", "reason": "requires_world_position"}
        if r == "target" and not caps["has_target"]:
            return {"ok": False, "adapter": "", "anchor_fallback": "", "reason": "requires_target"}
        if r == "repeatable" and not caps["is_repeatable"]:
            return {"ok": False, "adapter": "", "anchor_fallback": "", "reason": "requires_repeatable_event"}
    g = ability.get("graft", {})
    adapter = "direct"
    fallback = ""
    if "counter_fallback" in g and not caps["has_dot_status"]:
        adapter = "threshold_counter"
        fallback = "valid_event_counter"
    elif (
        "cadence_fallback" in g
        and not caps["has_dot_status"]
        and not (g.get("summon_patch") and caps["summon_family"] == g["summon_patch"].get("family", ""))
    ):
        adapter = "cadence_ramp"
        fallback = "host_cadence_ramp"
    elif "ally_anchor" in reqs:
        adapter = "ally_summon" if caps["has_summon"] else "ally_tower_castle"
        fallback = "" if caps["has_summon"] else "tower_or_castle"
    elif g.get("mode", "") == "transform" and not caps["has_status"]:
        adapter = str(g.get("adapter", "imprint"))
        fallback = adapter
    return {"ok": True, "adapter": adapter, "anchor_fallback": fallback, "reason": ""}


def apply_transform_normalized(spec: dict, status_op, patch: dict, depth: int) -> float:
    p = status_op.params
    rules = spec["vnext"]["transform_keys"]
    base = getattr(status_op, "_tf_base", None)
    if base is None:
        base = {
            "max_stacks": max(1.0, float(p.get("max_stacks", 1))),
            "accel": float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0,
            "dps": float(p.get("dps", 0.0)),
            "has_dps": "dps" in p,
            "per_tile": float(p.get("per_tile", 0.0)),
            "has_per_tile": "per_tile" in p,
            "min_depth": depth,
        }
        status_op._tf_base = base
    base["min_depth"] = min(int(base["min_depth"]), depth)
    for k, v in patch.items():
        if isinstance(v, bool):
            p[k] = bool(p.get(k, False)) or v
            continue
        if k == "extra_max_stacks":
            p["extra_max_stacks"] = max(int(p.get("extra_max_stacks", 0)), int(v))
            continue
        rule = rules.get(k, "max")
        if k not in p or (not isinstance(p[k], bool) and float(p.get(k, 0)) == 0.0):
            p[k] = v
        elif rule == "min":
            p[k] = min(float(p[k]), float(v))
        elif rule == "add":
            p[k] = float(p[k]) + float(v)
        else:
            p[k] = max(float(p[k]), float(v))
    old_max = float(base["max_stacks"])
    old_acc = float(base["accel"])
    new_max = old_max + float(p.get("extra_max_stacks", 0))
    new_acc = float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0
    before = old_max / (old_acc ** (old_max - 1.0))
    after = new_max / (new_acc ** (new_max - 1.0))
    f = max(1.0, after / before)
    if f > 1.0:
        pv = spec["vnext"]["pressure"]
        mt = (f ** -float(pv["alpha"])) * (float(pv["depth_base"]) ** max(0, int(base["min_depth"]) - 1))
        if base["has_dps"]:
            p["dps"] = float(base["dps"]) * mt
        if base["has_per_tile"]:
            p["per_tile"] = float(base["per_tile"]) * mt
        p["transform_r"] = f
    return f

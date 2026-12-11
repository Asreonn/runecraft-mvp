"""Data-driven Enemies V3 behaviours; geometry is projected onto the route axis.

Runtime models lanes and 2D range; reference positions, field membership and
portal endpoints use route tiles. Portal jumps are relocation, never movement
for bleed or natural-forward credit.
"""
from __future__ import annotations
from copy import deepcopy

KIND_STATS = {
    "normal": {"hp": 1.0, "speed": 1.0, "armor": .10, "stones": 1},
    "fast": {"hp": .55, "speed": 1.45, "armor": 0.0, "stones": 1},
    "brute": {"hp": 2.6, "speed": .84, "armor": .25, "stones": 3},
    "shielded": {"hp": 1.2, "speed": .88, "armor": .15, "control_resist": .10, "stones": 1, "shield": 1.2},
    "support": {"hp": 1.1, "speed": .90, "armor": .05, "control_resist": .05, "stones": 2,
                "support": {"type": "blessed", "radius": 2.0, "linger": .5, "hp_regen": .02, "armor_up": .08}},
    "mage": {"hp": 1.1, "speed": .95, "armor": .05, "control_resist": .10, "stones": 2,
             "support": {"type": "marching", "radius": 2.0, "linger": .5, "speed_up": .15, "control_resist_up": .10}},
    "boss": {"hp": 12.0, "speed": .72, "armor": .20, "stones": 10},
    "splitter": {"hp": 1.6, "speed": .90, "armor": .05, "stones": 2,
                 "on_death_children": {"kind": "mudling", "count": 2, "generation": 1, "hp_mult": .45, "speed_mult": 1.15}},
    "mudling": {"hp": .45, "speed": 1.15, "armor": .05, "stones": 0,
                "on_death_children": {"kind": "mudlet", "count": 2, "generation": 2, "hp_mult": .20, "speed_mult": 1.30}},
    "mudlet": {"hp": .20, "speed": 1.30, "armor": .05, "stones": 0},
    "necromancer": {"hp": 1.4, "speed": .80, "armor": .10, "stones": 3,
                    "summon": {"kind": "rattle", "count": 2, "every": 6.0, "pause": 1.0, "ahead": .3}},
    "rattle": {"hp": .25, "speed": 1.30, "armor": 0.0, "stones": 0},
    "portal": {"hp": 1.2, "speed": .95, "armor": .05, "stones": 2,
               "on_death_portal": {"ahead": 4.0, "duration": 5.0}},
    "clockwright": {"hp": 1.5, "speed": .80, "armor": .15, "stones": 3,
                    "tower_pulse": {"type": "stop", "radius": 2.0, "every": 7.0, "duration": 1.2}},
    "piper": {"hp": 1.3, "speed": .90, "armor": .10, "stones": 2,
              "tower_aura": {"type": "slow_attack", "radius": 2.0, "value": .25}},
    "armadillo": {"hp": 1.8, "speed": .85, "armor": .30, "stones": 2,
                  "on_first_hit": {"haste": .80, "duration": 3.0}},
    "oiler": {"hp": .90, "speed": 1.15, "armor": .05, "stones": 1,
              "on_death_zone": {"type": "haste", "radius": 1.5, "duration": 4.0, "value": .35}},
}


def apply_kind(enemy, kind, base_hp, spec=None, wave=1, map_index=1):
    from enemy_scaling import BEHAVIOR_KEYS, scaled_stats
    row = deepcopy(KIND_STATS.get(kind, KIND_STATS["normal"]))
    row.update(deepcopy((spec or {}).get("enemies", {}).get(kind, {})))
    stats = scaled_stats(row, base_hp, spec, wave, map_index)
    enemy.kind = kind
    enemy.max_hp = enemy.hp = stats["hp"]
    enemy.armor = stats["armor"]
    enemy.base_speed = stats["speed"]
    enemy.stones = int((spec or {}).get("economy", {}).get("stones_per_kill", {}).get(kind, row["stones"]))
    enemy.control_resist = stats["control_resist"]
    enemy.shield = enemy.max_shield = stats["shield"]
    enemy.support, enemy.aura = stats["support"], stats["aura"]
    for key in ("speed_cap", "armor_cap", "control_resist_cap"):
        setattr(enemy, key, stats[key])
    enemy.behavior = {k: deepcopy(stats[k]) for k in BEHAVIOR_KEYS if k in stats}
    enemy.root_hp = enemy.max_hp


def spawn(world, kind, x, parent=None, generation=0, root_hp=None, spawn_stats=None):
    from sim import Enemy
    eid = max((e.id for e in world.enemies), default=-1) + 1
    enemy = Enemy(eid, min(float(x), world.route_end - .01), 1, 1, kind=kind)
    apply_kind(enemy, kind, float(getattr(world, "enemy_base_hp", 1.0)),
               getattr(world, "enemy_spec", None), getattr(world, "enemy_wave", 1), getattr(world, "enemy_map", 1))
    if parent is not None:
        spawn_stats = spawn_stats or {}
        if "hp_mult" in spawn_stats:
            enemy.max_hp = enemy.hp = max(.001, parent.max_hp * float(spawn_stats["hp_mult"]))
        if "speed_mult" in spawn_stats:
            enemy.base_speed = min(enemy.speed_cap, parent.base_speed * float(spawn_stats["speed_mult"]))
        enemy.route_id = parent.route_id
    enemy.generation = int(generation)
    enemy.root_hp = float(root_hp if root_hp is not None else enemy.max_hp)
    enemy.spawn_s = enemy.x
    initialize_timers(enemy, world.t)
    world.enemies.append(enemy)
    return enemy


def initialize_timers(enemy, now):
    enemy.v3_state["summon_next_at"] = now + float(enemy.behavior.get("summon", {}).get("every", 6.))
    enemy.v3_state["tower_pulse_next_at"] = now + float(enemy.behavior.get("tower_pulse", {}).get("every", 7.))


def step(world, dt):
    now = world.t
    for status in world.enemy_tower_status.values():
        status["slow_attack"] = 0.0
        status["slow_until"] = -1.0
    # Snapshot: newly summoned actors get their first behaviour tick next frame.
    for source in list(world.alive()):
        aura = source.behavior.get("tower_aura", {})
        if aura.get("type") == "slow_attack":
            for tower in world.towers:
                if abs(tower.x - source.x) <= float(aura.get("radius", 0)):
                    state = world.enemy_tower_status.setdefault(tower.id, {})
                    state["slow_attack"] = max(float(state.get("slow_attack", 0)), float(aura.get("value", 0)))
                    state["slow_until"] = now + dt

        controlled = now < source.frozen_until or now < source.stun_until
        summon = source.behavior.get("summon", {})
        if summon:
            next_at = source.v3_state.setdefault("summon_next_at", now + float(summon["every"]))
            if controlled:
                if "summon_cast_until" in source.v3_state:
                    source.v3_state["summon_cast_until"] += dt
            elif "summon_cast_until" in source.v3_state:
                if now + 1e-9 >= source.v3_state["summon_cast_until"]:
                    for _ in range(int(summon["count"])):
                        spawn(world, summon["kind"], source.x + float(summon.get("ahead", .3)), source,
                              source.generation, source.root_hp)
                    source.v3_state.pop("summon_cast_until")
                    if source.v3_state["summon_next_at"] <= now:
                        source.v3_state["summon_next_at"] = now + float(summon["every"])
            elif now + 1e-9 >= next_at:
                source.v3_state["summon_cast_until"] = now + float(summon["pause"])
                source.v3_state["summon_next_at"] = now + float(summon["every"])

        pulse = source.behavior.get("tower_pulse", {})
        if pulse.get("type") == "stop" and not controlled:
            next_at = source.v3_state.setdefault("tower_pulse_next_at", now + float(pulse["every"]))
            if now + 1e-9 >= next_at:
                for tower in world.towers:
                    if abs(tower.x - source.x) <= float(pulse["radius"]):
                        state = world.enemy_tower_status.setdefault(tower.id, {})
                        state["stopped_until"] = max(float(state.get("stopped_until", 0)), now + float(pulse["duration"]))
                source.v3_state["tower_pulse_next_at"] = now + float(pulse["every"])

    for zone in world.enemy_v3_zones:
        zone["left"] -= dt
        for enemy in world.enemies:
            enemy.st.pop(("haste", f"zone_{zone['id']}"), None)
        if zone["type"] == "haste" and zone["left"] > 0:
            for enemy in world.alive():
                if abs(enemy.x - zone["x"]) <= zone["radius"]:
                    enemy.st[("haste", f"zone_{zone['id']}")] = {"left": zone["left"] + dt, "speed_up": zone["value"]}
    world.enemy_v3_zones[:] = [z for z in world.enemy_v3_zones if z["left"] > 0]
    for portal in world.enemy_v3_portals:
        portal["left"] -= dt
    world.enemy_v3_portals[:] = [p for p in world.enemy_v3_portals if p["left"] > 0]
    for source in world.alive():
        cfg = source.support
        if cfg and cfg.get("type") in ("blessed", "marching"):
            for ally in world.alive():
                if abs(ally.x - source.x) <= max(0., float(cfg.get("radius", 0))):
                    ally.st[(cfg["type"], str(source.id))] = {
                        "left": float(cfg.get("linger", .5)) + dt,
                        **{p: float(cfg.get(p, 0)) for p in ("hp_regen", "armor_up", "control_resist_up", "speed_up")},
                    }


def regenerate(enemy, dt, stats=None):
    """Regeneration, like armor, takes the strongest active source through linger."""
    from enemy_support import heal_suppression
    # Integrate a final partial tick without granting a full dt after expiry.
    regen = max((float(v.get("hp_regen", 0)) * min(dt, max(0., float(v.get("left", 0))))
                 for v in enemy.st.values()), default=0.)
    if enemy.alive and not enemy.leaked:
        missing = max(0., enemy.max_hp - enemy.hp)
        amount = enemy.max_hp * regen
        actual = min(missing, amount * (1 - heal_suppression(enemy)))
        enemy.hp += actual
        if stats is not None and regen > 0:
            stats["support.healed"] = stats.get("support.healed", 0.) + actual
            stats["support.heal_suppressed"] = stats.get("support.heal_suppressed", 0.) + min(missing, amount) - actual


def on_first_hit(world, enemy):
    cfg = enemy.behavior.get("on_first_hit", {})
    if cfg and not enemy.first_hit_used:
        enemy.first_hit_used = True
        enemy.st[("haste", "first_hit")] = {"left": float(cfg["duration"]), "speed_up": float(cfg["haste"])}


def on_death(world, enemy):
    if enemy.v3_state.get("death_used", False):
        return
    enemy.v3_state["death_used"] = True
    child_cfg = enemy.behavior.get("on_death_children", {})
    if child_cfg and enemy.generation < 2:
        for _ in range(int(child_cfg["count"])):
            spawn(world, child_cfg["kind"], enemy.x, enemy, enemy.generation + 1,
                  enemy.root_hp, child_cfg)
    zone = enemy.behavior.get("on_death_zone", {})
    if zone:
        world.enemy_v3_zone_seq += 1
        world.enemy_v3_zones.append({"id": world.enemy_v3_zone_seq, "type": zone["type"], "x": enemy.x,
                                     "radius": float(zone["radius"]), "left": float(zone["duration"]),
                                     "value": float(zone["value"])})
    portal_cfg = enemy.behavior.get("on_death_portal", {})
    if portal_cfg:
        world.enemy_v3_portals.append({"route_id": enemy.route_id, "in": enemy.x,
                                       "out": max(enemy.x, min(world.route_end - .01, enemy.x + float(portal_cfg["ahead"]))),
                                       "left": float(portal_cfg["duration"]), "used": set()})


def walking_distance(world, enemy, distance):
    for portal in world.enemy_v3_portals:
        if portal["left"] <= 0 or portal["route_id"] != enemy.route_id or enemy.id in portal["used"]:
            continue
        if enemy.x <= portal["in"] + 1e-9 and enemy.x + distance >= portal["in"] - 1e-9:
            distance = min(distance, max(0., portal["in"] - enemy.x))
    return distance


def after_move(world, enemy, start):
    if not enemy.alive or enemy.leaked:
        return
    for portal in world.enemy_v3_portals:
        if portal["left"] <= 0 or portal["route_id"] != enemy.route_id or enemy.id in portal["used"]:
            continue
        if start <= portal["in"] + 1e-9 and enemy.x >= portal["in"] - 1e-9:
            portal["used"].add(enemy.id)
            if portal["out"] <= enemy.x:
                continue
            world.relocate_enemy(enemy, portal["out"])
            break

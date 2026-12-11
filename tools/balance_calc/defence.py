"""Range and DPS approximations for the analytic calculator."""
from __future__ import annotations

import hashlib
import json
import math
from functools import cache
from pathlib import Path

import model as M

CACHE = M.ROOT / "tools" / "balance_calc" / "sim_dps.json"
SCENARIOS = {"single": (1, 0.35), "crowd": (48, 0.35)}


def cache_key():
    """Invalidate on mechanics, reference implementation or measurement changes."""
    inputs = ("data/rune_mechanics_v1.json", "data/artifacts_v3.json", "data/artifacts_v1.json",
              "data/meta/faith_tree_v1.json", "data/meta/progression_v1.json", "data/towers_v1.json",
              "data/tower_bodies_v2.json", "data/support_projections_v1.json",
              "data/supporter_bodies_v1.json", "data/camps_v2.json", "data/run_v3.json",
              "scripts/locale/tr.json", "scripts/locale/en.json")
    files = [*(M.ROOT / name for name in inputs), Path(__file__).resolve(),
             *sorted((M.ROOT / "rules/python").glob("*.py"))]
    digest = hashlib.sha256()
    for file in files:
        digest.update(str(file.relative_to(M.ROOT)).encode())
        digest.update(hashlib.sha256(file.read_bytes()).digest())
    return digest.hexdigest()


def damage_fractions(causes):
    parts = dict(direct=0.0, tick=0.0, field=0.0)
    for cause, amount in causes.items():
        if cause in {"burn_tick", "poison_tick", "bleed_tick"}:
            bucket = "tick"
        elif cause == "trail":
            bucket = "field"
        else:
            bucket = "direct"
        parts[bucket] += amount
    total = sum(parts.values())
    return {k: part / total if total else 0.0 for k, part in parts.items()}


def reference_case(recipe, count, spacing, *, armor=0, speed=None, control_resist=0,
                   artifacts=(), seconds=None):
    """Run Python's resolver and combat reference, in isolation from global spec changes."""
    import sim

    world = sim.World([recipe], hp=1_000_000, count=count, artifacts=artifacts)
    speed = M.REF["wave"]["speed_tiles_s"] if speed is None else speed
    radius = M.REF["tower_range_tiles"]
    offset = M.REF["tower_offset_from_path_tiles"]
    half = math.sqrt(radius ** 2 - offset ** 2)
    pos = world.towers[0].x
    span = (count - 1) * spacing
    window = (2 * half + span) / speed
    world.seconds = seconds if seconds is not None else (pos + half + span) / speed
    for i, enemy in enumerate(world.enemies):
        enemy.x = -i * spacing
        enemy.armor = armor
        enemy.base_speed = speed / M.REF["wave"]["speed_tiles_s"]
        enemy.speed_cap = 0.0
        enemy.control_resist = control_resist
    result = world.run()
    return {"damage": result["damage"], "dps": result["damage"] / (window if seconds is None else seconds),
            "fractions": damage_fractions(result["by_cause"]), "window_s": window}


def measure_recipe(recipe, artifacts=()):
    return {name: reference_case(recipe, *scenario, artifacts=artifacts) for name, scenario in SCENARIOS.items()}


@cache
def dps_rows(families, cap, force=False):
    key = cache_key()
    saved = {}
    if CACHE.is_file() and not force:
        raw = json.loads(CACHE.read_text(encoding="utf-8"))
        if raw.get("source_sha256") == key and raw.get("scenarios") == {k: list(v) for k, v in SCENARIOS.items()}:
            saved = raw.get("recipes", {})
    return {recipe: saved[recipe] if recipe in saved else measure_recipe(recipe)
            for family in families for grade in range(1, cap + 1) for recipe in [f"{family}{grade}"]}


def rune_mult(body, grade):
    """scripts/bodies.gd:167; uses base damage, independent of dmg_mult."""
    row = M.BODIES["bodies"][body]
    power = M.BODIES["rune_power"]
    return power["base"] + power["per_damage"] * row["damage"] / max(0.01, power["damage_ref"]) * (
        1 + power["grade_step"] * (grade - 1))


def _body_value(body, grade, field, default=0):
    v = M.BODIES["bodies"][body].get("values", {}).get(field, default)
    return v[grade - 1] if isinstance(v, list) else v


def mechanic_factor(body, grade, crowd=True):
    """Attack context only, approximating targets/ramp. scripts/bodies.gd:246–350."""
    row = M.BODIES["bodies"][body]
    def value(key, default=0):
        return _body_value(body, grade, key, default)

    match row.get("mechanic"):
        case "focus":
            return 1 + value("per_stack") * (value("focus_stacks", 1) - 1) / 2
        case "bounce":
            return sum(value("falloff") ** i for i in range(1 + (value("bounces") if crowd else 0)))
        case "pierce":
            return sum(value("falloff") ** i for i in range(value("targets", 1) if crowd else 1))
        case "split":
            return (value("targets", 1) if crowd else 1) * value("split_power", 1)
        case "echo":
            return 1 + value("echo_power") / max(1, value("every", 1))
        case "rhythm":
            return 1 + (value("mult", 1) - 1) / max(1, value("every", 1))
        case "execute":
            mult = value("mult", 1)
            if not crowd:
                mult = min(mult, value("boss_mult_cap", 1.25))
            return 1 + (mult - 1) * value("threshold")
        case "proximity":
            return 1 + value("near_bonus") / 2
    return 1.0


def runtime_dps(sample, body, grade, family, *, crowd=True, native=True):
    """Runtime-unit estimate, without reference target armor baked into DPS."""
    row = M.BODIES["bodies"][body]
    aura = 1 + _body_value(body, grade, "aps_aura") if row.get("mechanic") == "aura" else 1
    speed = M.PACE.get("attack_speed", 1) * aura
    riding = M.SPEC["runes"][family]["kind"] in ("projectile", "beam")
    rate = (max(0.05, row["aps"] * row["aps_mult"][grade - 1] * speed)
            * M.REF["attack_period_s"]) if riding else speed
    mechanic = mechanic_factor(body, grade, crowd) if riding else 1
    crit = 1 + row.get("crit_chance", 0) * (row.get("crit_mult", 1) - 1) if native else 1
    power = rune_mult(body, grade)
    fractions = sample["fractions"]
    return sample["dps"] * (fractions["direct"] * M.PACE.get("hit_damage", 1) * rate * mechanic * crit * power
                            + fractions["tick"] * crit * power + fractions["field"])


def support_effect(amp=0, vulnerability=0):
    """One matching hit at full uptime, scripts/support/support_runtime.gd:432–457."""
    cap = M.SUPPORT["stack"]
    return (1 + min(amp, cap["amp_cap"])) * (1 + min(vulnerability, cap["vuln_cap"]))


def effect_examples():
    """Conditional examples with different units. None is part of the baseline."""
    new = M.ARTIFACTS["new"]
    oath = M.ARTIFACTS["start"]["V3S_BLOOD_OATH"]
    return {
        "amp_cap": M.SUPPORT["stack"]["amp_cap"],
        "vulnerability_cap": M.SUPPORT["stack"]["vuln_cap"],
        "max_matching_hit_mult": support_effect(M.SUPPORT["stack"]["amp_cap"], M.SUPPORT["stack"]["vuln_cap"]),
        "jolt": {k: M.SUPPORT["jolt"][k] for k in ("stop_s", "recover_s", "merge_below")},
        "jolt_unresisted_lost_travel_s": M.SUPPORT["jolt"]["stop_s"] + M.SUPPORT["jolt"]["recover_s"] / 2,
        "high_tower_hit_mult_on_high_ground": new["V3_HIGH_TOWER"]["params"]["mult"],
        "castle_hp": M.RUN["run"]["castle_hp"],
        "blood_oath_castle_hp": oath["params"]["castle_hp"],
        "blood_oath_damage_mult": 1 + next(mod["value"] for mod in oath["mods"] if mod["stat"] == "damage"),
        "stone_giant_golem_hp_mult": new["V3_STONE_GIANT"]["params"]["hp_mult"],
    }


def reference_geometry(index):
    """Two abstract strips sharing a tail. Dimensions follow data/map_v3.json."""
    kind = M.map_info(index)["kind"]
    size = M.MAP["strips"][kind]
    config = M.MAP["geometry"]
    width, height = size["width"], size["height"]
    margin, middle = config["strip_road_margin"], height // 2
    end = width - margin - 1
    merge = round(end * (1 - config["merge_ratio_target"]))
    offset = min(middle - margin, (config["parallel_min_sep"] + 1) // 2)
    routes = []
    for y in (middle - offset, middle + offset):
        step = 1 if y < middle else -1
        routes.append([(x, y) for x in range(margin, merge)]
                      + [(merge, r) for r in range(y, middle, step)]
                      + [(x, middle) for x in range(merge, end)])
    roads = set(routes[0]) | set(routes[1])
    radius = config["castle_compound_radius"]
    cells = [(x, y) for x in range(width) for y in range(height)
             if (x, y) not in roads and (abs(x - end) > radius or abs(y - middle) > radius)]
    return {"map_index": index, "template": "reference", "routes": [{"route": row} for row in routes],
            "high": [], "buildable": cells}


class Geometry:
    def __init__(self, raw):
        castle = raw.get("castle")
        self.routes = []
        for entry in raw["routes"]:
            route = entry["route"]
            # Old dumps include the castle cell. StripNet ends at the gate (strip_net.gd:37–39).
            if route and route[-1] == castle:
                route = route[:-1]
            if not route:
                raise ValueError("Geometri rotası boş")
            self.routes.append(route)
        self.source = raw["template"]
        self.seed = raw.get("seed")
        self.masks = {}
        high = {tuple(c) for c in raw["high"]}
        for x, y in raw["buildable"]:
            radius = M.REF["tower_range_tiles"] + int((x, y) in high)
            masks = tuple(sum(1 << j for j, (px, py) in enumerate(route)
                              if math.hypot(x - px, y - py) <= radius + 0.01)
                          for route in self.routes)
            if any(masks):
                self.masks[x, y] = masks

    def place(self, n):
        # Fixed placement per map, weighted by coverage of both entries.
        pending = dict(self.masks)
        covered = (0,) * len(self.routes)
        placed = []
        for _ in range(min(n, len(pending))):
            def score(cell):
                masks = pending[cell]
                marginal = sum((mask & ~seen).bit_count() / len(route)
                               for mask, seen, route in zip(masks, covered, self.routes))
                return marginal, sum(mask.bit_count() for mask in masks)

            cell = max(pending, key=score)
            masks = pending.pop(cell)
            covered = tuple(mask | seen for mask, seen in zip(masks, covered))
            placed.append((cell, masks))
        return placed


def _intervals(mask, speed, first, last):
    """Translate consecutive covered cells into nominal arrival/exit windows."""
    start = 0
    while mask:
        while mask & 1 == 0:
            start += 1
            mask >>= 1
        end = start
        while mask & 1:
            end += 1
            mask >>= 1
        yield first + max(0, start - 0.5) / speed, last + (end - 0.5) / speed
        start = end


def _duration(intervals):
    end, total = 0.0, 0.0
    for start, stop in sorted(intervals):
        total += max(0.0, stop - max(start, end))
        end = max(end, stop)
    return total


def capacity(demand, geometry, placed, rates):
    """Sum tower opportunities. Simultaneous routes share each tower's time."""
    overall = 0.0
    champ_capacity = {}
    boss_speed = M.enemy_stats("boss", demand["hp_base"], demand["wave"],
                               demand["map"], demand["variant"])["speed"]
    for (_cell, masks), (crowd_dps, single_dps) in zip(placed, rates):
        crowds, bosses = [], []
        for camp in demand["camps"]:
            cid = camp["camp_id"]
            mask = masks[cid]
            regular = camp["count"] - int(camp["champion"])
            if regular and mask:
                speed = camp["speed_sum"] / regular
                crowds.extend(_intervals(mask, speed, camp["first_regular_release_s"], camp["last_regular_release_s"]))
            if camp["champion"]:
                spawn = camp["boss_release_s"]
                intervals = list(_intervals(mask, boss_speed, spawn, spawn))
                bosses.extend(intervals)
                champ_capacity[cid] = champ_capacity.get(cid, 0) + single_dps * _duration(intervals)
        crowd_time = _duration(crowds)
        overall += crowd_time * crowd_dps + (_duration(crowds + bosses) - crowd_time) * single_dps
    return overall, champ_capacity

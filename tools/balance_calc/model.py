"""Run v3 paper model. Source anchors refer to the audited 10 Dec 2026 checkout."""
from __future__ import annotations

import json
import math
import random
import sys
from collections import Counter
from functools import cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "rules" / "python"))

from camp_threat import _threat_values, director_wave
from enemy_scaling import scaled_stats
from enemy_v3 import KIND_STATS


def load(name):
    return json.loads((ROOT / "data" / name).read_text(encoding="utf-8"))


RUN = load("run_v3.json")
SPEC = load("rune_mechanics_v1.json")
CAMPS = load("camps_v2.json")
BODIES = load("tower_bodies_v2.json")
MERCH3 = load("merchants_v3.json")
MERCH4 = load("merchants_v4.json")
MAP = load("map_v3.json")
START = load("unlocks_v1.json")["start"]
FAITH_TREE = load("meta/faith_tree_v1.json")
LEVEL = load("meta/progression_v1.json")["level"]
ARTIFACTS = load("artifacts_v3.json")
SUPPORT = load("support_projections_v1.json")
REF = SPEC["reference"]
PACE = SPEC["scale"]
ECON = SPEC["economy"]
SHOP = {key: CAMPS["economy"].get(key, value) for key, value in (
    ECON["shop"] | {"tower_price": {}}).items()}
GRACE = load("meta/grace_v3.json")
# scripts/meta/faith_tree.gd:164–168; starter body IDs are declared in code.
START_BODIES = ("sentinel", "hunter")
THREAT = _threat_values(SPEC)
MAP_COUNT = len(RUN["run"]["maps"])
SAMPLE_SEEDS = tuple(range(1, 33))
VARIANTS = ("actual", "pre-fix")
ELITE_ESCORT = "elite_brute_escort"


def roundi(value):
    """Godot roundi, with halfway cases away from zero."""
    rounded = math.floor(abs(value) + 0.5)
    return -rounded if value < 0 else rounded


def map_info(index):
    return RUN["run"]["maps"][index - 1]


def tier_of(index, tier_add=0):
    """scripts/run_v3.gd:39; tier_add is the numeric start/seal step only."""
    info = map_info(index)
    tier = RUN["tier"]
    biome = min(len(tier["biome_base"]), max(1, info["biome"]))
    return tier["biome_base"][biome - 1] + (tier["boss_add"] if info["kind"] == "boss" else 0) + tier_add


def wave_hp_base(index, wave, tier_add=0, hp_growth=None):
    """scripts/game.gd:1943,1960; scripts/run_v3.gd:47."""
    tier = tier_of(index, tier_add)
    growth = RUN["tier"]["hp_growth"] if hp_growth is None else hp_growth
    w = RUN["wave"]
    initial = SPEC["waves"].get("initial_hp_mult", 1) if wave == 1 else 1
    return (SPEC["waves"]["hp_base"] * PACE.get("enemy_hp", 1) * initial
            * growth ** (tier - 1) * w["hp_growth_in_map"] ** (wave - 1) * w["enemy_hp_scale"])


def schedule(index):
    return RUN["wave"]["schedule"][map_info(index)["kind"]]


def plan_ids(index):
    """scripts/run_v3.gd:159; the current unmodified two-entry maps."""
    return [list(dict.fromkeys(0 if letter.startswith("A") else 1 for letter in row))
            for row in schedule(index)]


def kind_row(kind):
    return {**KIND_STATS.get(kind, KIND_STATS["normal"]), **SPEC["enemies"].get(kind, {})}


@cache
def enemy_stats(kind, hp_base, wave, index, variant="actual", tier=0):
    """scripts/game.gd:1937,2080; scripts/enemy.gd:342,373. Units: tiles/s."""
    if variant not in VARIANTS:
        raise ValueError(f"Bilinmeyen ölçek: {variant}")
    row = kind_row(kind)
    if variant == "actual":
        row["hp"] = RUN["bestiary"]["hp_override"].get(kind, row["hp"])
    stats = scaled_stats(row, hp_base, SPEC, wave, 1 if variant == "actual" else index)
    if tier > 0 and variant == "actual":
        add = min(RUN["tier"]["armor_cap"], RUN["tier"]["armor_add"] * (tier - 1))
        stats["armor"] = min(stats["armor_cap"], stats["armor"] + add)
    return {
        **stats,
        "speed": stats["speed"] * REF["wave"]["speed_tiles_s"],
        "mana": row.get("mana", ECON.get("mana_per_kill", 8)),
        "stones": ECON["stones_per_kill"].get(kind, row["stones"]),
    }


def effective_hp(hp, shield, armor):
    """Ordinary hit, scripts/combat.gd:965,1034. Armor reduces the shield hit too."""
    return (hp + shield) / (1 - armor) if armor < 1 else math.inf


def double_wave_allowed(index, wave):
    """Structural rule only, scripts/game.gd:1508. The baseline uses single waves."""
    plan = plan_ids(index)
    if map_info(index)["kind"] == "boss" or wave >= len(plan):
        return False
    left, right = set(plan[wave - 1]), set(plan[wave])
    later = set(cid for row in plan[wave + 1:] for cid in row)
    return left.isdisjoint(right) and (left | right) <= later


def spawn_gap(wave):
    """Nominal per-camp cadence, scripts/game.gd:1730,1765."""
    waves = SPEC["waves"]
    army = waves.get("army", {})
    patterns = army.get("camp_patterns", [])
    if patterns:
        army = {**army, **patterns[((wave - 1) // 5) % len(patterns)]}
    pack = waves["packs"][0]
    for row in waves["packs"]:
        if wave >= row[0]:
            pack = row
    return min(army.get("cadence", pack[2]), army.get("gap_cap", 0.24))


def nominal_releases(troops, gap):
    """Reference cadence for contiguous same-kind ranks, scripts/game.gd:1209–1264.

    No lane wait or mix-release. Lanes.COUNT is 3 in scripts/enemy_lanes.gd:6.
    """
    start, elapsed = 0, 0.0
    timeline = []
    while start < len(troops):
        kind = troops[start]
        count = 1
        while kind != "boss" and count < 3 and start + count < len(troops) and troops[start + count] == kind:
            count += 1
        timeline.extend([elapsed] * count)
        elapsed += min(count * gap, 0.6)
        start += count
    return timeline


def _elite_quota(tier):
    rules = RUN["wave"]["elite"]
    return next((quota for minimum, quota in reversed(rules["per_wave"])
                 if tier >= minimum and tier >= rules["from_tier"]), 0)


def _known_kinds(index, seen):
    bestiary = RUN["bestiary"]
    return [kind for kind in bestiary["order"]
            if bestiary["earliest_map"].get(kind, 1) <= index and (seen is None or kind in seen)]


@cache
def _campaign_armies(tier_add, veteran, seeds, legacy_champions=False):
    """Reuse rules/python/camp_threat.py:123 for the real discrete draw.

    Python samples the Godot hash-selected profile/opening uniformly and keeps
    each choice on the map. It takes no Godot hash or terrain seed as input.
    scripts/world/strip_net.gd:54; scripts/run_v3.gd:203,214,236;
    scripts/enemy_camps.gd:224,341.
    """
    config = RUN["wave"]
    samples = {}
    for seed in seeds:
        rng = random.Random(seed)
        seen = None if veteran else {"normal"}
        introductions = 0
        for index in range(1, MAP_COUNT + 1):
            info = map_info(index)
            # scripts/world/campaign.gd:17 and scripts/game.gd:1362.
            map_seed = (seed + (index - 1) * 104729) % 2147483647
            archetypes = info["camps"]
            profiles = [rng.choice(CAMPS["archetypes"][arch]["profiles"]) for arch in archetypes]
            openings = config["opening_templates"]
            opening = "soft" if index == 1 and not veteran else rng.choice(sorted(set(openings) - {"soft"}))
            all_kinds = _known_kinds(index, None)
            intro = (next((k for k in all_kinds if k not in seen), None)
                     if seen is not None and introductions < config["max_new_per_run"] else None)
            introductions += int(intro is not None)
            plan = plan_ids(index)
            tier = tier_of(index, tier_add)
            for wave, ids in enumerate(plan, 1):
                allowed = _known_kinds(index, seen)
                gated = {**CAMPS, "kind_first_biome": {},
                         "kind_first_wave": {k: 1 if k in allowed else 999
                                             for k in RUN["bestiary"]["order"]}}
                intro_now = intro if wave == config["intro_wave"] else None
                budget = config["budgets"][info["kind"]][wave - 1] * RUN["tier"]["count_growth"] ** (tier - 1)
                if intro_now:
                    budget *= config["intro_budget_keep"]
                total_class = sum(CAMPS["archetypes"][archetypes[cid]]["threat"] for cid in ids)
                previous_s = set()
                camps = []
                for cid in ids:
                    arch = archetypes[cid]
                    rules = CAMPS["archetypes"][arch]
                    appearances = [w for w, ids_w in enumerate(plan, 1) if cid in ids_w]
                    champion, champion_hp, elite_guards = {}, 0.0, []
                    if wave == appearances[-1]:
                        if legacy_champions:
                            champion = CAMPS["champions"][rules["champion"]]
                            champion_hp = THREAT["boss"] * champion["factor"]
                        else:
                            rule = RUN["champions"][arch]
                            elite_guards = rule["escort"]
                            champion = {"escorts": ["brute" if k == "elite" else k for k in elite_guards]}
                            champion_hp = rule["hp"]
                    regular = budget * rules["threat"] / total_class
                    total = regular + champion_hp
                    attack = {"regular": regular, "total": total, "champion": champion,
                              "index": appearances.index(wave) + 1}
                    if info["kind"] == "normal" and wave <= 2:
                        attack["weights"] = {k: weight for k, weight in openings[opening].items()
                                             if k in allowed} or {"normal": 1}
                    draw = director_wave({"id": cid, "composition": profiles[cid]}, attack,
                                         wave, map_seed, SPEC, gated, info["biome"], sorted(previous_s))
                    previous_s.update(draw["s_kinds"])
                    troops = draw["troops"]
                    if elite_guards:
                        first = troops.index("boss") - len(elite_guards)
                        for i, escort in enumerate(elite_guards):
                            slot = first + i
                            if escort == "elite" and slot >= 0 and troops[slot] == "brute":
                                troops[slot] = ELITE_ESCORT
                    if intro_now and cid == ids[0]:
                        troops = [k for k in troops if k != intro_now]
                        if "normal" in troops:
                            troops[troops.index("normal")] = intro_now
                        else:
                            troops.append(intro_now)
                    # Stable rear grouping per game.gd:1753. Fast redistribution,
                    # lane admission and actual spawn order are runtime effects.
                    troops.sort(key=lambda k: k in ("support", "mage"))
                    camps.append((cid, arch, champion.get("factor", 1), regular, total, troops))
                samples.setdefault((index, wave), []).append((budget, intro_now, camps))
                if seen is not None:
                    seen.update("brute" if k == ELITE_ESCORT else k for *_, troops in camps for k in troops if k != "boss")
    return samples


def _champion_rewards(arch, tier):
    """scripts/enemy_camps.gd:398–408, all-killed/no-artifact branch."""
    ch = RUN["champions"].get(arch, RUN["champions"]["camp"])
    mult = 1 + RUN["tier"]["money_growth"] * (tier - 1)
    return ch["mana"] * mult, roundi(ch["stones"] * mult)


def _wave_clear(wave):
    """scripts/game.gd:1662; passive mana, when enabled, needs elapsed time."""
    reward = ECON["wave_clear_mana"]
    folded = 0 if ECON.get("passive_mana", True) else ECON["mana_regen_per_s"] * reward.get("regen_equivalent_s", 0)
    return reward["base"] + reward["per_wave"] * wave + folded


def wave_demand(index, wave, variant="actual", *, tier_add=0, veteran=False, hp_growth=None,
                seeds=SAMPLE_SEEDS, legacy_income=False, legacy_champions=False):
    """Average initial roster, ordinary-hit EHP and full-clear income.

    Elite assignment uses first nominal releases across camps with camp ID
    breaking ties. Elites multiply HP and stones only (game.gd:1476).
    """
    samples = _campaign_armies(tier_add, veteran, tuple(seeds), legacy_champions)[index, wave]
    tier = tier_of(index, tier_add)
    hp_base = wave_hp_base(index, wave, tier_add, hp_growth)
    gap = spawn_gap(wave)
    elite = RUN["wave"]["elite"]
    faith = RUN["bestiary"]["faith"]
    faith_mult = 1 + RUN["tier"]["faith_growth"] * (tier - 1)
    income_mult = 1 + RUN["tier"]["money_growth"] * (tier - 1)
    totals = Counter()
    sample_totals = []
    camp_totals = {}
    n = len(samples)
    for budget, intro, camps in samples:
        times = {cid: nominal_releases(troops, gap) for cid, *_, troops in camps}
        spawn_order = sorted((times[cid][slot], cid, slot) for cid, *_, troops in camps
                             for slot, kind in enumerate(troops) if kind not in ("boss", ELITE_ESCORT))
        elited = {(cid, slot) for _, cid, slot in spawn_order[:_elite_quota(tier)]}
        sample_ehp = 0.0
        for cid, arch, factor, regular, target, troops in camps:
            row = camp_totals.setdefault(cid, {
                "camp_id": cid, "archetype": arch, "budget_regular": regular,
                "budget_total": target, "champion": False, "kind_counts": Counter(),
                "elite_counts": Counter(), "elite_escorts": 0.0, "ehp": 0.0, "champion_ehp": 0.0, "champion_hp": 0.0,
                "count": 0.0, "speed_sum": 0.0, "boss_release_s": 0.0, "last_regular_release_s": 0.0,
                "first_regular_release_s": 0.0,
            })
            regular_releases = [t for t, kind in zip(times[cid], troops) if kind != "boss"]
            if regular_releases:
                row["first_regular_release_s"] += regular_releases[0]
                row["last_regular_release_s"] += regular_releases[-1]
            for slot, troop in enumerate(troops):
                kind = "brute" if troop == ELITE_ESCORT else troop
                stats = enemy_stats(kind, hp_base, wave, index, variant, tier)
                hp, stones = stats["hp"], stats["stones"]
                points = faith.get(kind, 1.0)
                if troop == ELITE_ESCORT:
                    row["elite_escorts"] += 1
                if (cid, slot) in elited or troop == ELITE_ESCORT:
                    hp *= elite["hp"]
                    stones *= elite["stones_mult"]
                    points = elite["faith"]
                    row["elite_counts"][kind] += 1
                if kind == "boss":
                    if legacy_champions:
                        hp *= factor
                    else:
                        hp = hp_base * RUN["champions"][arch]["hp"]
                    row["champion_hp"] += hp
                    row["champion"] = True
                    row["boss_release_s"] += times[cid][slot]
                    mana, bonus_stones = _champion_rewards(arch, tier)
                    totals["champion_mana"] += mana
                    totals["champion_stones"] += bonus_stones
                else:
                    row["speed_sum"] += stats["speed"]
                ehp = effective_hp(hp, stats["shield"], stats["armor"])
                sample_ehp += ehp
                row["ehp"] += ehp
                if kind == "boss":
                    row["champion_ehp"] += ehp
                row["kind_counts"][kind] += 1
                row["count"] += 1
                if legacy_income:
                    totals["kill_mana"] += stats["mana"]
                elif legacy_champions or stats["mana"] > 0:
                    totals["kill_mana"] += RUN["economy"]["kill_mana"] * income_mult
                totals["kill_stones"] += stones if legacy_income else roundi(stones * RUN["economy"]["stones_per_kill_scale"])
                totals["faith"] += points * faith_mult
        sample_totals.append(sample_ehp)
    for row in camp_totals.values():
        row["type_stats"] = {
            kind: {key: enemy_stats(kind, hp_base, wave, index, variant, tier)[key]
                   for key in ("hp", "speed", "armor", "shield", "control_resist")}
            for kind in sorted(row["kind_counts"])
        }
        for key in ("count", "ehp", "champion_ehp", "champion_hp", "elite_escorts", "speed_sum", "boss_release_s",
                    "first_regular_release_s", "last_regular_release_s"):
            row[key] /= n
        if row["champion"]:
            row["type_stats"]["boss"]["hp"] = row["champion_hp"]
        for key in ("kind_counts", "elite_counts"):
            row[key] = {kind: count / n for kind, count in sorted(row[key].items())}
    averages = {key: totals[key] / n for key in
                ("kill_mana", "kill_stones", "champion_mana", "champion_stones", "faith")}
    clear = RUN["economy"]["wave_clear"]
    averages["wave_clear_mana"] = (_wave_clear(wave) if legacy_income else
                                   (clear["base"] + clear["per_wave"] * wave) * income_mult)
    return {"map": index, "wave": wave, "tier": tier, "variant": variant,
            "hp_base": hp_base, "budget_regular": budget, "intro": intro,
            "count": sum(row["count"] for row in camp_totals.values()),
            "spawn_gap_s": gap, "double_wave_allowed": double_wave_allowed(index, wave),
            "manual_start": SPEC["waves"].get("manual_start", False),
            "countdown_s": None if SPEC["waves"].get("manual_start", False) else (20 if wave == 1 else 0),
            "camps": list(camp_totals.values()), "ehp": math.fsum(sample_totals) / n,
            "sample_ehp_min": min(sample_totals), "sample_ehp_max": max(sample_totals), "income": averages}


def merchant_map_scale(index):
    return 1 + MERCH4["price_scale_per_map"] * (index - 1)


def catalogue_body_quote(index, buys, rarity="common", grade=1, premium=1):
    """Unmodified quote, scripts/bazaar_v3.gd:860."""
    t, p = RUN["economy"]["tower"], MERCH3["prices"]
    return max(1, roundi(t["base"] * t["growth"] ** buys * p["body_rarity_mult"].get(rarity, 1)
                         * p["body_grade_mult"][grade - 1] * p["body_mult"] * merchant_map_scale(index) * premium))


def paid_body_price(buys, rarity="common", grade=1, index=1):
    """Castle checkout in run v3. Since 10 Dec 2026 game.castle_body_price delegates to the bazaar
    (scripts/game.gd castle_body_price -> scripts/bazaar_v3.gd castle_body_price), so the charge IS the catalogue quote.
    """
    return catalogue_body_quote(index, buys, rarity, grade)


def roads_body_price(buys, rarity="common", grade=1):
    """Pre-10-Dec castle checkout (old roads economy, scripts/economy.gd tower_cost); still the classic-run price.
    Runtime rarity/grade constants currently match merchants_v3.json.
    """
    price = SHOP["tower_price"]
    growth = price.get("growth", SHOP["tower_cost_growth"])
    model = price.get("model", "exp")
    if model == "piecewise":
        knee = price.get("knee", 0)
        mult = growth ** min(buys, knee) * price.get("growth_after", growth) ** max(0, buys - knee)
    elif model == "linear":
        mult = 1 + price.get("step", 0) * buys
    else:
        mult = growth ** buys
    base = roundi(price.get("base", SHOP["tower_cost_base"]) *
                  min(mult, price.get("max_mult", SHOP["tower_price_max_mult"])))
    p = MERCH3["prices"]
    return math.ceil(base * p["body_rarity_mult"][rarity] *
                     p["body_grade_mult"][grade - 1] * SHOP["tower_body_price_mult"])


def rune_price(family, index, buys, premium=1):
    """scripts/economy.gd:51; no decay in run v3."""
    base = ECON["rune_buy_g1_mana"][SPEC["runes"][family]["buy"]]
    growth = min(SHOP["rune_price_growth"] ** buys, SHOP["rune_price_max_mult"])
    return roundi(base * growth * merchant_map_scale(index) * premium)


def pack_price(kind, size, index, shown=3, premium=1):
    """scripts/bazaar_v3.gd:184,234,435,877; quote conditional on stock."""
    prices = MERCH3["prices"]
    table = {"body": "packs", "rune": "rune_packs", "artifact": "artifact_packs"}
    pack = prices[table[kind]].get(size, {})
    if kind == "artifact":
        weights = pack["rarity_weights"]
        base = sum(prices["artifacts"][rarity] * weight for rarity, weight in weights.items()) / sum(weights.values())
        base *= prices["artifact_pack_pricing"]["shown_factor"][str(shown)]
    else:
        base = pack.get("price", prices["packs"][size]["price"])
    return max(1, roundi(base * merchant_map_scale(index) * premium))


def combine_fee(input_grade):
    return roundi(ECON["combine"]["fee_mana_per_target_grade_minus_1"] * input_grade)


def rune_build_cost(family, grade, index, buys):
    """scripts/economy.gd:70,85 and scripts/game.gd:3286."""
    copies = 1 << (grade - 1)
    fees = sum((1 << (grade - g - 1)) * combine_fee(g) for g in range(1, grade))
    return fees + sum(rune_price(family, index, buys + i) for i in range(copies)), buys + copies


def graft_fee(nodes_after):
    row = ECON["graft_fee"]
    return row["base_mana"] * row["growth"] ** (nodes_after - 2)


def starting_grade_cap():
    return max([START["max_rune_grade"]] + [n["unlock"]["value"].get("max_rune_grade", 0)
                for n in FAITH_TREE["nodes"] if n.get("start_open") and (n.get("unlock") or {}).get("type") == "cap"])


def xp_to_next(level):
    """scripts/meta/progression.gd:42. Legacy Lütuf curve, also settled in run v3."""
    curve = LEVEL["curve"]
    return max(1, roundi(curve["a"] * level ** curve["p"]))


@cache
def _legacy_level_cap():
    return 1 + sum(n["cost"] for n in GRACE["nodes"] if not n.get("start_open")) // LEVEL["points_per_level"]


def progression(kills, faith):
    maximum = _legacy_level_cap()
    xp, used, level = kills * LEVEL["xp_per_kill"], 0, 1
    while level < maximum and used + xp_to_next(level) <= xp:
        used += xp_to_next(level)
        level += 1
    a, b = (RUN["faith"]["level_threshold"][k] for k in ("a", "b"))
    faith_level = 0
    while a * (faith_level + 1) + b * (faith_level + 1) * faith_level <= faith:
        faith_level += 1
    return {"xp": xp, "legacy_level": level, "legacy_grace": (level - 1) * LEVEL["points_per_level"],
            "faith": faith, "faith_level": faith_level,
            "new_mechanics_after_run_max": min(faith_level, RUN["faith"]["max_new_mechanics_between_runs"])}


def simulate_economy(demands, body, family, max_towers, grade_cap):
    """Full-clear affordability scenario, conditional on castle shelf stock.

    Engine quotes round per transaction. Expected kill income is fractional
    across samples and remains fractional in the projected wallet.
    """
    config = RUN["economy"]
    mana, stones = config["start"]["mana"], config["start"]["stones"]
    rarity = BODIES["bodies"][body]["rarity"]
    rows = {}
    kills, faith = 0.0, 0.0
    for index in range(1, max(index for index, _ in demands) + 1):
        buys, paid = 0, 0
        grades = []
        for wave in range(1, len(schedule(index)) + 1):
            while len(grades) < max_towers:
                quote = paid_body_price(len(grades), rarity, index=index)
                if quote > stones:
                    break
                stones -= quote
                paid += quote
                grades.append(0)
            for slot, grade in enumerate(grades):
                if grade == 0:
                    price, new_buys = rune_build_cost(family, 1, index, buys)
                    if price <= mana:
                        mana -= price
                        buys = new_buys
                        grades[slot] = 1
            while any(0 < g < grade_cap for g in grades):
                slot = min((i for i, g in enumerate(grades) if 0 < g < grade_cap), key=grades.__getitem__)
                price, new_buys = rune_build_cost(family, grades[slot], index, buys)
                price += combine_fee(grades[slot])
                if price > mana:
                    break
                mana -= price
                buys = new_buys
                grades[slot] += 1
            demand = demands[index, wave]
            income = demand["income"]
            row = {"towers": len(grades), "grades": sorted(grades, reverse=True),
                   "mana_before": mana, "stones_before": stones}
            rows[index, wave] = row
            mana += income["kill_mana"] + income["champion_mana"] + income["wave_clear_mana"]
            stones += income["kill_stones"] + income["champion_stones"]
            kills += demand["count"]
            faith += income["faith"]
            row["progress_if_cleared"] = progression(kills, faith)
        if index == MAP_COUNT:
            row.update(mana_after_map=mana, stones_after_map=stones)
            continue
        # scripts/game.gd:1608 uses base map tier here, unlike champion bonus.
        bonus = config["map_bonus"]
        mult = 1 + RUN["tier"]["money_growth"] * (tier_of(index) - 1)
        salvage_mana = math.floor(config["salvage"] * sum(rune_build_cost(family, g, index, buys)[0]
                                                        for g in grades if g))
        salvage_stones = math.floor(config["salvage"] * paid)
        mana += salvage_mana + bonus["mana"] * mult
        stones += salvage_stones + roundi(bonus["stones"] * mult)
        row.update(salvage_mana=salvage_mana, salvage_stones=salvage_stones,
                   mana_after_map=mana, stones_after_map=stones)
    return rows

#!/usr/bin/env python3
"""Read-only structure EV and acquisition-price proxies; never runs Godot.

Progression mirrors scripts/structures.gd. One rule multiplies a base by
max(0, 1 + per_map*(map-1) + per_camp*(camp-1) + per_depth*depth), then rounds
half away from zero and applies optional min/max. Missing rules are identity.
Pools_by_depth repeats its last authored pool; it never guarantees bottom loot.
All mana/stone vectors stay separate. Explicit conversion rates only provide
sensitivity, never assert currencies are fungible or items can be resold.
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
import math
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "rules/python"))
from data_override import load_data


def roundi(value: float) -> int:
    return math.floor(value + 0.5) if value >= 0 else math.ceil(value - 0.5)


def scaled_value(base, rule, map_index=1, camp=1, depth=0):
    growth = 1 + sum(float(rule.get(key, 0)) * max(0, index)
                     for key, index in (("per_map", map_index - 1),
                                        ("per_camp", camp - 1), ("per_depth", depth)))
    return min(int(rule.get("max", 2147483647)),
               max(int(rule.get("min", 0)), roundi(base * max(0, growth))))


class StructureValues:
    def __init__(self, structures=None, mechanics=None, towers=None, shop=None):
        self.structures = structures if structures is not None else load_data(ROOT / "data/structures_v1.json")
        self.mechanics = mechanics if mechanics is not None else load_data(ROOT / "data/rune_mechanics_v1.json")
        self.towers = towers if towers is not None else load_data(ROOT / "data/towers_v1.json")
        self.shop = shop if shop is not None else load_data(ROOT / "data/shop_v1.json")

    def reward_config(self, kind, map_index=1, camp=1, depth=0):
        cfg = copy.deepcopy(self.structures["rewards"][kind])
        rules = self.structures.get("progression", {}).get("rewards", {}).get(kind, {})
        if not rules:
            return cfg
        for key in ("amount", "grade", "tier"):
            if key in cfg and rules.get(key):
                value = scaled_value(cfg[key], rules[key], map_index, camp, depth)
                if key in ("grade", "tier"):
                    value = min(5, max(1, value))
                if value != cfg[key]:
                    cfg[key] = value
        if "rarity" in cfg and rules.get("rarity"):
            rarities = list(self.towers["rarities"])
            rank = scaled_value(rarities.index(cfg["rarity"]) + 1,
                                rules.get("rarity", {}), map_index, camp, depth)
            cfg["rarity"] = rarities[min(len(rarities), max(1, rank)) - 1]
        return cfg

    def costs(self, kind, map_index=1, camp=1, depth=0):
        out = {"mana": 0, "stones": 0}
        rules = self.structures.get("progression", {})
        if kind == "tribe":
            out["stones"] = scaled_value(self.structures["tribe"]["stones_cost"],
                                         rules.get("tribe_stones_cost", {}), map_index, camp, depth)
        if kind == "cave" and 0 <= depth < len(self.structures["cave"]["depth_costs"]):
            out["mana"] = scaled_value(self.structures["cave"]["depth_costs"][depth],
                                       rules.get("cave_mana_cost", {}), map_index, camp, depth)
            stone_costs = self.structures["cave"].get("depth_stones_costs", [])
            if stone_costs:
                out["stones"] = scaled_value(stone_costs[min(depth, len(stone_costs) - 1)],
                                             rules.get("cave_stones_cost", {}), map_index, camp, depth)
        return out

    def reward_pool(self, kind, depth=0):
        pools = self.structures.get("pools_by_depth", {}).get(kind, [])
        return pools[min(len(pools) - 1, max(0, depth))] if pools else self.structures["pools"].get(kind, [])

    def rune_quote(self, rid, grade, recent_buys=0):
        """Native merchant rune_quote: sequential purchases plus every combine fee."""
        economy = self.mechanics["economy"]
        prices = economy["shop"]
        count = 2 ** (grade - 1)
        base = economy["rune_buy_g1_mana"][self.mechanics["runes"][rid]["buy"]]
        price = sum(roundi(base * min(prices["rune_price_growth"] ** (recent_buys + i),
                                      prices["rune_price_max_mult"])) for i in range(count))
        price += sum(economy["combine"]["fee_mana_per_target_grade_minus_1"] * level
                     * 2 ** (grade - level - 1) for level in range(1, grade))
        return price

    def item_proxy(self, kind, cfg):
        """Uncursed native direct-item list quote at fresh rune purchase counters.

        This measures replacement acquisition cost, not sale value or combat utility.
        Rune kinds are uniform in runtime. Passive/body classes are uniform too;
        direct merchant price depends only on tier/rarity, not the class.
        """
        if kind == "rune":
            values = [self.rune_quote(rid, cfg["grade"]) for rid in self.mechanics["runes"]]
            return {"mana": sum(values) / len(values), "stones": 0.0}
        if kind in ("passive", "body"):
            quality = cfg["rarity"] if kind == "body" else list(self.towers["rarities"])[cfg["tier"] - 1]
            base = roundi(self.mechanics["economy"]["shop"]["tower_cost_base"])
            multiplier = self.shop["prices"]["quality_mult"][quality]
            if kind == "passive":
                multiplier *= self.shop["prices"]["passive_mult"]
            return {"mana": 0.0, "stones": roundi(base * multiplier)}
        return {"mana": 0.0, "stones": 0.0}

    def expected(self, kind, map_index=1, camp=1, depth=0, rights=1,
                 exploration_mana=0, conversion_rates=(5, 10, 20)):
        pool = ([{"kind": kind, "weight": 1}] if kind in self.structures["rewards"]
                else self.reward_pool(kind, depth))
        if any(not isinstance(entry, dict) for entry in pool):
            raise ValueError("A choice pool needs a selected reward kind, not an averaged choice")
        total = sum(max(0, float(entry["weight"])) for entry in pool)
        if total <= 0:
            raise ValueError(f"Empty/nonpositive weighted pool: {kind} at depth {depth}")
        probability = {}
        currency = {"mana": 0.0, "stones": 0.0}
        proxy = {"mana": 0.0, "stones": 0.0}
        resolved = {}
        for entry in pool:
            reward_kind = entry["kind"]
            chance = max(0, float(entry["weight"])) / total
            probability[reward_kind] = probability.get(reward_kind, 0) + chance
            cfg = self.reward_config(reward_kind, map_index, camp, depth)
            resolved[reward_kind] = cfg
            if reward_kind in ("mana", "stones"):
                currency[reward_kind] += rights * chance * cfg["amount"]
            elif reward_kind == "trap" and kind != "cave":
                # caravan traps cost mana; a cave trap instead burns the carried bag (see report())
                currency["mana"] -= rights * chance * cfg["amount"]
            item_value = self.item_proxy(reward_kind, cfg)
            for wallet in proxy:
                proxy[wallet] += rights * chance * item_value[wallet]
        cost = self.costs(kind, map_index, camp, depth)
        net = {wallet: currency[wallet] - cost[wallet] - (exploration_mana if wallet == "mana" else 0)
               for wallet in currency}
        net_proxy = {wallet: net[wallet] + proxy[wallet] for wallet in net}
        return {
            "kind": kind, "depth": depth + 1, "rights": rights,
            "probability_per_roll": probability, "reward_config": resolved,
            "cost": cost, "exploration_mana": exploration_mana,
            "expected_currency": currency, "expected_item_price_proxy": proxy,
            "net_currency": net, "net_with_item_price_proxy": net_proxy,
            "conversion_sensitivity": [
                {"assumed_mana_per_stone": rate,
                 "net_mana_equivalent": net["mana"] + rate * net["stones"],
                 "net_with_item_proxy_mana_equivalent": net_proxy["mana"] + rate * net_proxy["stones"]}
                for rate in conversion_rates],
        }

    def report(self, map_index=1, camp=1, exploration_mana=0, conversion_rates=(5, 10, 20)):
        rows = [self.expected("cave", map_index, camp, depth, conversion_rates=conversion_rates)
                for depth in range(len(self.structures["cave"]["depth_costs"]))]
        prefixes = []
        for rate in conversion_rates:
            # Crash rule: loot waits in the bag and is carried out only when leaving at a fixed depth;
            # a trap at any paid depth burns the bag. Stopping after k depths is worth
            # P(no trap in k) * bag_k - E[step prices actually paid] - exploration.
            prefix = [-exploration_mana]
            alive, paid, bag = 1.0, 0.0, 0.0
            for row in rows:
                cost = row["cost"]["mana"] + rate * row["cost"]["stones"]
                paid += alive * cost
                gain = (row["expected_currency"]["mana"] + row["expected_item_price_proxy"]["mana"]
                        + rate * (row["expected_currency"]["stones"] + row["expected_item_price_proxy"]["stones"]))
                trap = row["probability_per_roll"].get("trap", 0.0)
                # rights rolls per depth: any trap among them collapses the cave
                survive = (1.0 - trap) ** row["rights"]
                bag = bag + gain / max(survive, 1e-9) if survive > 0 else bag
                alive *= survive
                prefix.append(alive * bag - paid - exploration_mana)
            best = max(range(len(prefix)), key=prefix.__getitem__)
            prefixes.append({"assumed_mana_per_stone": rate,
                             "prefix_net_with_item_proxy_mana_equivalent": prefix,
                             "best_fixed_stop_depth": best,
                             "entry_net_at_best_stop": prefix[best],
                             "entry_positive_at_best_stop": prefix[best] > 0})
        return {
            "map": map_index, "camp": camp, "exploration_mana_per_visit": exploration_mana,
            "tribe_cost": self.costs("tribe", map_index, camp),
            "caravan": self.expected("caravan", map_index, camp, exploration_mana=exploration_mana,
                                      conversion_rates=conversion_rates),
            "runestone_choices": [self.expected(kind, map_index, camp, exploration_mana=exploration_mana,
                                                 conversion_rates=conversion_rates)
                                  for kind in self.reward_pool("runestone")],
            "cave_depths": rows, "cave_fixed_stop_sensitivity": prefixes,
        }


LIMITATIONS = [
    "Mana and stones remain separate wallets. Conversion rates are assumptions, not an exchange mechanic.",
    "Item price proxies are native uncursed direct merchant list quotes, not resale or combat value; random items can be useless.",
    "Rune proxy assumes fresh purchase counters, then includes sequential G1 price growth and combine fees; curse/merchant markups omitted.",
    "Altar blessing/curse and tribe information utility are not priced. Tribe cost is shown without inventing its benefit.",
    "Artifact tokens have zero present value. Seraph and boss-reveal features remain disabled; default EV uses one normal right.",
    "Trap loss assumes sufficient mana and is conservative when runtime clips the loss at zero; capacity and opportunity costs omitted.",
    "Cave best fixed stop compares all paid prefixes, including stopping at zero; it is not an adaptive policy or a guarantee of profit.",
    "Exploration mana is an explicit marginal flight-cost assumption per visit; it excludes scout travel sharing, visibility and terrain routing.",
    "Map/camp inputs are one-based; callers must cap camp to the runtime camp owner. Cave depth input is zero-based internally.",
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--maps", default="1", help="comma-separated one-based map indices")
    parser.add_argument("--camps", default="1", help="comma-separated one-based camp indices")
    parser.add_argument("--exploration-tiles", type=float, default=0)
    parser.add_argument("--mana-per-tile", type=float, default=None)
    parser.add_argument("--mana-per-stone", default="5,10,20", help="explicit sensitivity assumptions only")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    maps = [int(value) for value in args.maps.split(",")]
    camps = [int(value) for value in args.camps.split(",")]
    rates = [float(value) for value in args.mana_per_stone.split(",")]
    world = load_data(ROOT / "data/world_v1.json")
    mana_per_tile = args.mana_per_tile if args.mana_per_tile is not None else world["probe"]["mana_per_tile"]
    if min(maps + camps) < 1 or any(not math.isfinite(v) or v < 0 for v in rates + [args.exploration_tiles, mana_per_tile]):
        parser.error("indices must be positive; rates, tiles and mana per tile must be finite and nonnegative")
    model = StructureValues()
    sources = {name: getattr(model, name) for name in ("structures", "mechanics", "towers", "shop")}
    sources["world"] = world
    result = {"schema": 1, "limitations": LIMITATIONS,
              "resolved_data_sha256": {name: hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()
                                       for name, data in sources.items()},
              "exploration": {"tiles_per_visit": args.exploration_tiles, "mana_per_tile": mana_per_tile},
              "cases": [model.report(m, c, args.exploration_tiles * mana_per_tile, rates) for m in maps for c in camps]}
    payload = json.dumps(result, ensure_ascii=False, indent=2, allow_nan=False) + "\n"
    if args.output:
        path = args.output.resolve()
        if not path.is_relative_to(ROOT):
            parser.error("output must remain inside the project")
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(payload, encoding="utf-8")
    else:
        print(payload, end="")


if __name__ == "__main__":
    main()

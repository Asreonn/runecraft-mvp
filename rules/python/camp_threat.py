"""Camp threat budget and seeded random army composition (v2) matching scripts/camp_threat.gd.
Constrains drawn army threat to camp budget (+-10 %) and respects special unit caps.
"""
from __future__ import annotations
import math

THREAT_VALUES = {
    "normal": 1.0,
    "fast": 1.15,
    "brute": 2.6,
    "shielded": 2.2,
    "mage": 2.6,
    "support": 3.0,
    "splitter": 3.0,
    "mudling": 0.0,
    "mudlet": 0.0,
    "necromancer": 3.4,
    "rattle": 0.3,
    "portal": 3.2,
    "clockwright": 4.0,
    "piper": 2.8,
    "armadillo": 2.2,
    "oiler": 1.4,
    "boss": 14.0,
}

from pathlib import Path
import json
_RULES_PATH = Path(__file__).resolve().parents[2] / "data/camps_v2.json"
KIND_RULES = json.loads(_RULES_PATH.read_text(encoding="utf-8"))

SPECIAL_KINDS = ["mage", "shielded", "support"]

DEFAULT_CAMP_TEMPLATES = [
    {
        "camp": 1,
        "weights": {"normal": 60, "fast": 30, "brute": 10},
        "caps": {"mage": 0, "shielded": 0, "support": 0},
        "min_wave": {},
        "threat_per_wave": [8.0, 10.0, 12.0, 14.0, 24.0]
    },
    {
        "camp": 2,
        "weights": {"normal": 45, "fast": 35, "brute": 15, "mage": 10},
        "caps": {"mage": 1, "shielded": 0, "support": 0},
        "min_wave": {"mage": 9},
        "threat_per_wave": [14.0, 16.0, 18.0, 20.0, 32.0]
    },
    {
        "camp": 3,
        "weights": {"normal": 40, "fast": 30, "brute": 15, "shielded": 15},
        "caps": {"shielded": 2, "mage": 0, "support": 0},
        "min_wave": {"shielded": 11},
        "threat_per_wave": [20.0, 22.0, 24.0, 26.0, 40.0]
    },
    {
        "camp": 4,
        "weights": {"normal": 35, "fast": 25, "brute": 15, "shielded": 15, "support": 10},
        "caps": {"support": 2, "shielded": 2, "mage": 0},
        "min_wave": {"support": 16},
        "threat_per_wave": [26.0, 28.0, 30.0, 32.0, 48.0]
    },
    {
        "camp": 5,
        "weights": {"normal": 30, "fast": 20, "brute": 15, "shielded": 15, "mage": 10, "support": 10},
        "caps": {"mage": 2, "shielded": 2, "support": 1},
        "min_wave": {},
        "threat_per_wave": [32.0, 35.0, 38.0, 41.0, 58.0]
    },
    {
        "camp": 6,
        "weights": {"normal": 25, "fast": 20, "brute": 15, "shielded": 15, "mage": 12, "support": 13},
        "caps": {"mage": 2, "shielded": 3, "support": 2},
        "min_wave": {},
        "threat_per_wave": [40.0, 44.0, 48.0, 52.0, 72.0]
    }
]


def threat_of_army(troops, threat_values=None):
    if threat_values is None:
        threat_values = THREAT_VALUES
    return sum(float(threat_values.get(k, 1.0)) for k in troops)


class LCG:
    def __init__(self, seed: int):
        self.state = seed % 2147483647
        if self.state <= 0:
            self.state += 2147483646

    def randf(self) -> float:
        self.state = (self.state * 48271) % 2147483647
        return (self.state - 1) / 2147483646.0


def template_for(camp_index, wave_in_camp, spec=None):
    import copy
    templates = (spec or {}).get("waves", {}).get("camp_templates") or DEFAULT_CAMP_TEMPLATES
    template = copy.deepcopy(templates[camp_index % len(templates)])
    overrides = template.get("wave_overrides", [])
    if overrides:
        template.update(copy.deepcopy(overrides[min(max(0, wave_in_camp - 1), len(overrides) - 1)]))
    return template


def _threat_values(spec):
    values = dict(THREAT_VALUES)
    values.update((spec or {}).get("waves", {}).get("threat_values", {}))
    return values


def generate_wave(camp_index, wave_in_camp, global_wave, seed_val, spec=None, budget_mult=1.0, biome=1):
    template = template_for(camp_index, wave_in_camp, spec)
    index = min(max(0, wave_in_camp - 1), len(template["threat_per_wave"]) - 1)
    values = _threat_values(spec)
    champion = float(values.get("boss", 14.0)) if wave_in_camp == 5 else 0.0
    return _draw(template, float(template["threat_per_wave"][index]) * budget_mult,
                 champion, [], values, camp_index, wave_in_camp, global_wave, seed_val,
                 False, KIND_RULES, biome)


def director_wave(camp, attack, wave, seed_val, spec, data, biome=1, previous_s_kinds=()):
    """Multi-front draw matching Godot, including champion power and wave-wide S kinds."""
    import copy
    template = copy.deepcopy(data["compositions"][camp["composition"]])
    template["min_wave"] = data.get("kind_first_wave", {})
    if "weights" in attack:
        template["weights"] = dict(attack["weights"])
    return _draw(template, float(attack["total"]), float(attack["total"]) - float(attack["regular"]),
                 attack.get("champion", {}).get("escorts", []), _threat_values(spec),
                 int(camp["id"]), int(attack["index"]), wave, seed_val, True, data, biome, previous_s_kinds)


def _draw(template, target_budget, champion, escorts, threat_values, camp_index, wave_in_camp,
          global_wave, seed_val, round_small=False, rules=None, biome=1, previous_s_kinds=()):
    rules = rules or {}
    is_boss_wave = champion > 0.0
    min_budget, max_budget = target_budget * .90, target_budget * 1.10
    caps, min_waves, weights = (dict(template.get(k, {})) for k in ("caps", "min_wave", "weights"))
    rng = LCG(seed_val * 65537 + global_wave * 104729 + camp_index * 31 + wave_in_camp * 7)
    troops, special_counts = [], {str(k): 0 for k in caps}
    tiers = rules.get("kind_tiers", {})
    first_biome, first_wave = rules.get("kind_first_biome", {}), rules.get("kind_first_wave", {})
    s_limit, s_kinds = (2 if biome >= 2 else 1), dict.fromkeys(previous_s_kinds, True)
    sa_power, current = 0.0, 0.0
    if is_boss_wave:
        troops.append("boss")
        current += champion
        for escort in escorts:
            if caps.get(escort, 1) <= 0:
                continue
            troops.append(escort)
            cost = float(threat_values[escort])
            current += cost
            if escort in special_counts:
                special_counts[escort] += 1
            if tiers.get(escort) == "S":
                s_kinds[escort] = True
            if tiers.get(escort) in ("S", "A"):
                sa_power += cost
    if current > max_budget:
        raise ValueError("champion threat exceeds the authored camp budget")
    for kind, count in template.get("minimum", {}).items():
        existing = troops.count(kind)
        n = min(max(0, int(count) - existing), max(0, int(caps.get(kind, count)) - existing))
        for _ in range(n):
            if global_wave < max(int(min_waves.get(kind, 1)), int(first_wave.get(kind, 1))) or biome < int(first_biome.get(kind, 1)):
                break
            if tiers.get(kind) == "S" and kind not in s_kinds and len(s_kinds) >= s_limit:
                break
            cost = float(threat_values.get(kind, 1.0))
            if current + cost > max_budget:
                break
            troops.append(kind)
            current += cost
            if kind in special_counts:
                special_counts[kind] += 1
            if tiers.get(kind) == "S":
                s_kinds[kind] = True
            if tiers.get(kind) in ("S", "A"):
                sa_power += cost
    mandatory_count = len(troops)
    if len(s_kinds) > s_limit:
        raise ValueError("mandatory troops exceed the S-kind limit")
    if sa_power > max_budget * .35 + 1e-9:
        raise ValueError("mandatory troops exceed the S/A power allowance")
    for _ in range(200):
        if current >= target_budget * .92:
            break
        candidates = []
        for kind, weight in weights.items():
            tier = tiers.get(kind)
            if biome < int(first_biome.get(kind, 1)) or global_wave < max(int(first_wave.get(kind, 1)), int(min_waves.get(kind, 1))):
                continue
            if kind in special_counts and (special_counts[kind] >= int(caps.get(kind, 0)) or global_wave < int(min_waves.get(kind, 1))):
                continue
            if tier == "S" and kind not in s_kinds and len(s_kinds) >= s_limit:
                continue
            if tier in ("S", "A") and sa_power + float(threat_values.get(kind, 1.0)) > target_budget * .35 + 1e-9:
                continue
            candidates.append((kind, float(weight)))
        if not candidates:
            candidates = [("normal", 1.0)]
        roll = rng.randf() * sum(weight for _, weight in candidates)
        chosen, acc = candidates[0][0], 0.0
        for kind, weight in candidates:
            acc += weight
            if roll <= acc:
                chosen = kind
                break
        cost = float(threat_values.get(chosen, 1.0))
        if current + cost <= max_budget:
            troops.append(chosen)
            current += cost
            if chosen in special_counts:
                special_counts[chosen] += 1
            if tiers.get(chosen) == "S":
                s_kinds[chosen] = True
            if tiers.get(chosen) in ("S", "A"):
                sa_power += cost
        else:
            normal_cost = float(threat_values.get("normal", 1.0))
            if chosen != "normal" and current + normal_cost <= max_budget:
                troops.append("normal")
                current += normal_cost
            break
    normal_cost = float(threat_values.get("normal", 1.0))
    while current < min_budget:
        troops.append("normal")
        current += normal_cost
    trim = len(troops) - 1
    while trim >= mandatory_count and current > max_budget:
        kind = troops[trim]
        cost = float(threat_values.get(kind, 1.0))
        closer = round_small and len(troops) > 1 and abs(current - cost - target_budget) < abs(current - target_budget)
        if kind != "boss":
            if current - cost >= min_budget or closer:
                troops.pop(trim)
                current -= cost
                if kind in special_counts:
                    special_counts[kind] -= 1
                if tiers.get(kind) in ("S", "A"):
                    sa_power -= cost
            elif kind != "normal" and min_budget <= current - cost + normal_cost <= max_budget:
                troops[trim] = "normal"
                current += normal_cost - cost
                if kind in special_counts:
                    special_counts[kind] -= 1
                if tiers.get(kind) in ("S", "A"):
                    sa_power -= cost
        trim -= 1
    while sa_power > current * .35 + 1e-9:
        if current + normal_cost <= max_budget + 1e-9:
            troops.append("normal")
            current += normal_cost
            continue
        victim = next((i for i in range(len(troops) - 1, mandatory_count - 1, -1)
                       if tiers.get(troops[i]) in ("S", "A")), -1)
        if victim < 0:
            raise ValueError("mandatory troops cannot satisfy actual-power ratio within budget")
        removed_cost = float(threat_values.get(troops[victim], 1.0))
        troops[victim] = "normal"
        current += normal_cost - removed_cost
        sa_power -= removed_cost
        while current < min_budget and current + normal_cost <= max_budget + 1e-9:
            troops.append("normal")
            current += normal_cost
    s_kinds = dict.fromkeys((k for k in troops if tiers.get(k) == "S"), True)
    special_counts = {k: troops.count(k) for k in caps}
    if is_boss_wave:
        troops.remove("boss")
        for escort in escorts:
            troops.remove(escort)
        at = min(len(troops), math.floor(len(troops) * float(template.get("boss_position", .75))))
        troops.insert(at, "boss")
        for escort in escorts:
            troops.insert(at, escort)
            at += 1
    return {"troops": troops, "threat": current, "target_budget": target_budget,
            "min_budget": min_budget, "max_budget": max_budget, "caps": caps,
            "special_counts": special_counts, "s_count": len(s_kinds), "s_kinds": list(s_kinds), "sa_power": sa_power}

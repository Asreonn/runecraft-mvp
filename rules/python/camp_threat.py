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
    "mage": 2.8,
    "support": 2.5,
    "boss": 14.0,
}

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


def generate_wave(camp_index: int, wave_in_camp: int, global_wave: int, seed_val: int, spec: dict = None, budget_mult=1.0):
    threat_values = dict(THREAT_VALUES)
    if spec and "waves" in spec and "threat_values" in spec["waves"]:
        threat_values.update(spec["waves"]["threat_values"])

    template = template_for(camp_index, wave_in_camp, spec)
    wave_idx = min(max(0, wave_in_camp - 1), len(template["threat_per_wave"]) - 1)
    target_budget = float(template["threat_per_wave"][wave_idx]) * budget_mult
    min_budget = target_budget * 0.90
    max_budget = target_budget * 1.10

    is_boss_wave = (wave_in_camp == 5)
    caps = dict(template.get("caps", {}))
    min_waves = dict(template.get("min_wave", {}))
    weights = dict(template.get("weights", {}))

    seed_formula = (seed_val * 65537 + global_wave * 104729 + camp_index * 31 + wave_in_camp * 7) % 2147483647
    rng = LCG(seed_formula)

    troops = []
    special_counts = {"mage": 0, "shielded": 0, "support": 0}
    current_threat = 0.0

    if is_boss_wave:
        troops.append("boss")
        current_threat += float(threat_values.get("boss", 14.0))

    if current_threat > max_budget:
        raise ValueError("champion threat exceeds the authored camp budget")
    for k, value in template.get("minimum", {}).items():
        for _ in range(min(int(value), int(caps.get(k, value)))):
            if global_wave < int(min_waves.get(k, 1)):
                break
            cost = float(threat_values.get(k, 1.0))
            if current_threat + cost > max_budget:
                break
            troops.append(k)
            current_threat += cost
            if k in special_counts:
                special_counts[k] += 1

    attempts = 0
    while current_threat < target_budget * 0.92 and attempts < 200:
        attempts += 1
        candidate_keys = []
        candidate_weights = []
        total_w = 0.0

        for k, w in weights.items():
            allowed = True
            if k in special_counts:
                if special_counts[k] >= int(caps.get(k, 0)):
                    allowed = False
                if global_wave < int(min_waves.get(k, 1)):
                    allowed = False
            if allowed and float(w) > 0.0:
                candidate_keys.append(k)
                candidate_weights.append(float(w))
                total_w += float(w)

        if not candidate_keys:
            candidate_keys = ["normal"]
            candidate_weights = [1.0]
            total_w = 1.0

        roll = rng.randf() * total_w
        chosen = candidate_keys[0]
        acc = 0.0
        for j, cw in enumerate(candidate_weights):
            acc += cw
            if roll <= acc:
                chosen = candidate_keys[j]
                break

        t_cost = float(threat_values.get(chosen, 1.0))
        if current_threat + t_cost <= max_budget:
            troops.append(chosen)
            current_threat += t_cost
            if chosen in special_counts:
                special_counts[chosen] += 1
        else:
            if chosen != "normal":
                norm_cost = float(threat_values.get("normal", 1.0))
                if current_threat + norm_cost <= max_budget:
                    troops.append("normal")
                    current_threat += norm_cost
            break

    while current_threat < min_budget:
        troops.append("normal")
        current_threat += float(threat_values.get("normal", 1.0))

    trim_idx = len(troops) - 1
    while trim_idx >= 0 and current_threat > max_budget:
        k = troops[trim_idx]
        if k != "boss":
            t_cost = float(threat_values.get(k, 1.0))
            if current_threat - t_cost >= min_budget:
                troops.pop(trim_idx)
                current_threat -= t_cost
                if k in special_counts:
                    special_counts[k] -= 1
            elif k != "normal":
                norm_cost = float(threat_values.get("normal", 1.0))
                if min_budget <= current_threat - t_cost + norm_cost <= max_budget:
                    troops[trim_idx] = "normal"
                    current_threat = current_threat - t_cost + norm_cost
                    if k in special_counts:
                        special_counts[k] -= 1
        trim_idx -= 1

    if is_boss_wave:
        troops.remove("boss")
        troops.insert(min(len(troops), math.floor(len(troops) * float(template.get("boss_position", 0.75)))), "boss")
    return {
        "troops": troops,
        "threat": current_threat,
        "target_budget": target_budget,
        "min_budget": min_budget,
        "max_budget": max_budget,
        "caps": caps,
        "special_counts": special_counts
    }

#!/usr/bin/env python3
"""Compile the approved QA v2 scenario descriptions into deterministic test data."""
import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "docs/design/crafting_v4/RuneCraft_130_Fuzyon_Senaryosu_QA_v2.json"
SPEC = ROOT / "data/rune_mechanics_v1.json"
FIXTURE = ROOT / "tests/fixtures/crafting_v4/scenarios_130.json"
SCENARIO_IDS = tuple(f"F{i:03}" for i in range(1, 131))

NATIVE_FAMILIES = {
    "projectile": "InvokeNativeAttack",
    "beam": "InvokeNativeAttack",
    "meteor": "MeteorFall",
    "volcano": "SummonVolcano",
    "golem": "SummonGolem",
    "hive": "SummonHive",
}
FAMILY_OVERRIDES = {
    "heat_wave": "ExpandingRing",
    "frost_nova": "ExpandingRing",
    "aftershock": "ExpandingRing",
    "quake_step": "TravelingWave",
    "meteor_shower": "ScatteredImpacts",
    "wet": "ApplyStatus:prime",
    "contagion": "Transform:contagion",
    "mana_echo": "Transform:echo",
    "conductive": "ApplyStatus:conductive",
    "heating_crater": "CadenceRamp",
    "intercept": "Intercept",
}
# Other in-place transforms retain their mechanics-spec patch identity.
TRANSFORM_PATCHES = {
    "toxic_stack": "extra_max_stacks",
    "corrosion": "acid_shred",
    "resistant_toxin": "persist",
    "intensity": "max_int",
    "open_wound": "wound_ext",
    "crystallize": "crystal_chance",
}
PARAMETER_EXPECTATIONS = {
    "conductive": {"link_graph": True},
    "brood": {"child_event": True},
    "meteor_area": {"expected_shape": "disc"},
    "splash": {"expected_shape": "splash"},
    "ground_slam": {"expected_shape": "ground_slam"},
    "pierce": {"directional": True},
    "prism": {"angle_split": True},
}
FORBIDDEN_STATS = {
    "frost_nova": ("status.slow", "freeze"),
    "meteor_area": ("meteor.graft.scheduled",),
    "meteor_shower": ("meteor.graft.scheduled",),
    "heating_crater": ("unit.spawn.volcano",),
    "brood": ("unit.spawn.helper",),
    "wet": ("status.wet",),
    "rupture": ("status.bleed", "dmg.blood"),
    "quake_step": ("stun.wave",),
}
# The retired operators ran on secondary carriers. Exercise their replacements on
# direct hits, while keeping the original scenario IDs and item grades where possible.
DIRECT_WATER_HOSTS = {
    "F045": ("wind", 1, "wind_hit"),
    "F046": ("fire", 3, "fire_hit"),
    "F047": ("light", 2, "light_beam"),
    "F048": ("stone", 1, "stone_hit"),
    "F050": ("electric", 2, "electric_hit"),
}


COMPARISONS = {
    "ring_disc_splash": ("F019", "F084", "F093"),
    "disc_vs_ground_slam": ("F083", "F105"),
    "contagion_vs_echo": ("F037", "F127"),
    "rupture_counter": ("F077", "F078"),
    "hard_cc_resist": ("F059", "F087"),
    "field_first_tick": ("F098",),
}

sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "rules/python"))
from resolver import canonical, parse


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def expected_family(donor, ability, host, host_ability):
    ability_id = ability["id"]
    if ability["grade"] == 1:
        return NATIVE_FAMILIES[donor["kind"]]
    if ability_id == "rupture":
        statuses = [host["ops"][key] for key in host_ability["ops"] if key in host["ops"]]
        return ("Transform:rupture" if any("dps" in op or "per_tile" in op for op in statuses)
                else "ThresholdCounter")
    if ability_id in FAMILY_OVERRIDES:
        return FAMILY_OVERRIDES[ability_id]
    if ability_id in TRANSFORM_PATCHES:
        return "Transform:" + TRANSFORM_PATCHES[ability_id]
    ops = list(ability["graft"]["ops"].values())
    require(len(ops) == 1, f"{ability_id} needs an explicit family mapping")
    op = ops[0]
    return f"ApplyStatus:{op['status']}" if op["family"] == "ApplyStatus" else op["family"]


def build():
    examples = read_json(SOURCE)["examples"]
    spec = read_json(SPEC)
    runes = spec["runes"]
    # Both labels come from the archived QA source, whose wording predates the current locale.
    source_abilities = {}
    for row in examples:
        key = (row["donor_rune"], row["donor_ability"].split(" / ", 1)[0])
        aid = row["donor_ability_id"]
        require(source_abilities.get(key, aid) == aid, f"ambiguous QA ability label {key}")
        source_abilities[key] = aid
    rune_names = {rune["tr"]: rune_id for rune_id, rune in runes.items()}
    require(len(rune_names) == len(runes), "Ambiguous Turkish rune names in the mechanics spec")
    source_ids = Counter(row["id"] for row in examples)
    require(source_ids == Counter(SCENARIO_IDS), "The QA source must contain F001–F130 exactly once")
    comparison_by_id = {scenario: group for group, ids in COMPARISONS.items() for scenario in ids}
    result = []
    for row in sorted(examples, key=lambda row: row["id"]):
        scenario = row["id"]
        try:
            donor_id = row["donor_rune"]
            donor = runes[donor_id]
            unlock_grade = row["donor_grade"]
            source_grade = row["source_rune_grade_for_example"]
            require(type(unlock_grade) is int and type(source_grade) is int
                    and 1 <= unlock_grade <= source_grade <= 5, "invalid donor grades")
            require(str(unlock_grade) in donor["grades"] and str(source_grade) in donor["grades"],
                    "donor grade absent from the mechanics spec")
            original_ability_id = row["donor_ability_id"]
            ability_id = spec.get("ability_migrations", {}).get(donor_id, {}).get(original_ability_id, original_ability_id)
            donor_abilities = [a for a in donor["abilities"] if a["id"] == ability_id]
            require(len(donor_abilities) == 1 and donor_abilities[0]["grade"] == unlock_grade,
                    f"donor ability {donor_id}.{ability_id} does not unlock at G{unlock_grade}")

            label = re.fullmatch(r"(.+) G([1-5]) (.+)", row["host"])
            require(label is not None, f"invalid host label {row['host']!r}")
            name, grade, host_ability_name = label.groups()
            host_grade = int(grade)
            host_id = rune_names[name]
            host = runes[host_id]
            require(grade in host["grades"], f"host {host_id} has no grade {grade}")
            original_host_ability = source_abilities.get((host_id, host_ability_name))
            host_ability_id = spec.get("ability_migrations", {}).get(host_id, {}).get(original_host_ability, original_host_ability)
            affected = (donor_id == "water" and original_ability_id != ability_id
                        or host_id == "water" and original_host_ability != host_ability_id)
            if scenario in DIRECT_WATER_HOSTS:
                host_id, host_grade, host_ability_id = DIRECT_WATER_HOSTS[scenario]
                host = runes[host_id]
            hosts = [a for a in host["abilities"] if a["grade"] <= host_grade and a["id"] == host_ability_id]
            require(len(hosts) == 1, f"host label does not identify one ability: {row['host']!r}")
            host_ability = hosts[0]
            host_ability_id = host_ability["id"]

            recipe = f"{host_id}{host_grade}{{{host_ability_id}:[{donor_id}{source_grade}:{ability_id}]}}"
            require(canonical(parse(recipe, spec), spec) == recipe, f"noncanonical recipe: {recipe}")
            native = unlock_grade == 1
            # User 2026-11-24: a grafted STATUS keeps its own element (burn stays fire); see rune_lib._compile_graft
            gops = list(donor_abilities[0].get("graft", {}).get("ops", {}).values())
            keeps = bool(gops) and all(o.get("family") == "ApplyStatus" for o in gops)
            forbidden = []
            if not native:
                forbidden.extend(FORBIDDEN_STATS.get(ability_id, ()))
                if donor["element"] != host["element"] and not keeps:
                    damage = f"dmg.{donor['element']}"
                    if damage not in forbidden:
                        forbidden.append(damage)
            result.append({
                "id": scenario,
                "craft_mode": "native_attack" if native else "mechanic_fusion",
                "donor_rune": donor_id,
                "donor_ability_id": ability_id,
                "donor_unlock_grade": unlock_grade,
                "source_item_grade": source_grade,
                "host_rune": host_id,
                "host_ability_id": host_ability_id,
                "host_grade": host_grade,
                "recipe": recipe,
                "operator_class": {"hydrostatic_head": "HEAD_READER", "pressure_wave": "DECOMPRESSION",
                                   "decompression": "DECOMPRESSION",
                                   "corrosion": "ARMOR_DEBUFF"}.get(ability_id, row["operator_class"]),
                "host_event_class": "decompression_splash" if host_ability["carrier"] == "decompression_splash"
                                    else "direct_hit" if scenario in DIRECT_WATER_HOSTS else row["host_event_class"],
                "expected_v4_family": expected_family(donor, donor_abilities[0], host, host_ability),
                **PARAMETER_EXPECTATIONS.get(ability_id, {}),
                "expected_element": (donor if native or keeps else host)["element"],
                "forbidden_stats": forbidden,
                "comparison_group": comparison_by_id.get(scenario),
                **({"seed_wet_head": True} if affected else {}),
            })
        except (KeyError, TypeError, ValueError) as exc:
            raise ValueError(f"{scenario}: {exc}") from exc
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if the fixture differs from the generated data")
    args = parser.parse_args()
    try:
        rows = build()
        generated = json.dumps(rows, ensure_ascii=False, indent=2) + "\n"
        if args.check:
            require(FIXTURE.is_file() and FIXTURE.read_text(encoding="utf-8") == generated,
                    f"{FIXTURE.relative_to(ROOT)} is out of date; regenerate it with {Path(__file__).relative_to(ROOT)}")
        else:
            FIXTURE.parent.mkdir(parents=True, exist_ok=True)
            FIXTURE.write_text(generated, encoding="utf-8")
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    print(f"{'Checked' if args.check else 'Generated'} {len(rows)}/130 scenarios in {FIXTURE.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

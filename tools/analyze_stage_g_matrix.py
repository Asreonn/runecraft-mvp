#!/usr/bin/env python3
"""Aggregate and diagnose Gameplay V2 Stage G campaign telemetry JSONs."""
from __future__ import annotations

import json
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
ART_ROOT = REPO_ROOT / "tests" / "artifacts" / "stage_g"

TIER_SEEDS = [1, 3, 7, 11, 19, 23, 42, 83244]
TIERS = ["novice", "competent", "advanced"]
SPREAD_SEEDS = [7, 11, 19]
POLICIES = [
    "concentrated_builder",
    "multi_front_defender",
    "mechanic_crafter",
    "economy_specialist",
    "explorer",
    "artifact_adapter",
    "support_architect",
    "adaptive_generalist",
]
CAP_VARIANTS = ["cap12", "cap8", "nocap"]


def stats_summary(vals: list[float]) -> dict:
    if not vals:
        return {"n": 0, "med": 0.0, "mean": 0.0, "min": 0.0, "max": 0.0, "p25": 0.0, "p75": 0.0}
    s = sorted(vals)
    n = len(s)
    med = statistics.median(s)
    mean = statistics.mean(s)
    if n >= 4:
        qs = statistics.quantiles(s, n=4)
        p25, p75 = qs[0], qs[2]
    else:
        p25, p75 = s[0], s[-1]
    return {
        "n": n,
        "med": round(med, 2),
        "mean": round(mean, 2),
        "min": round(s[0], 2),
        "max": round(s[-1], 2),
        "p25": round(p25, 2),
        "p75": round(p75, 2),
    }


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def fmt_front(d: dict) -> str:
    fid = d.get("most_leaked_front_by_damage", -1)
    if fid < 0:
        return "none"
    cnt = d.get("leaks_by_front", {}).get(str(fid), 0)
    dmg = d.get("castle_damage_by_front", {}).get(str(fid), 0)
    return f"R{fid} ({cnt}e/{dmg}hp)"


def summarize_run(d: dict) -> dict:
    mana_avail = d["start_mana"] + d["total_mana_earned"]
    stones_avail = d["start_stones"] + d["total_stones_earned"]
    wave_logs = d.get("wave_logs", [])
    n_waves = max(1, len(wave_logs))
    return {
        "policy": d["policy"],
        "tier": d["tier"],
        "seed": d["seed"],
        "cap_mult": d["economy_params"]["tower_price_max_mult"],
        "outcome": d["outcome"],
        "map_reached": d["map_reached"],
        "map1_cleared": d["map1_cleared"],
        "waves_reached": d["waves_cleared"],
        "death_wave": d["death_wave"],
        "death_map": d["death_map"],
        "total_waves_attempted": d["total_waves_attempted"],
        "total_waves_cleared": d["total_waves_cleared"],
        "castle_hp": d["castle_hp"],
        "towers_final": d["towers_final"],
        "supporters_final": d["supporters_final"],
        "towers_bought_total": d["towers_bought_total"],
        "max_towers_bought_in_map": d["max_towers_bought_in_map"],
        "last_tower_stone_price": d["last_tower_stone_price"],
        "max_tower_stone_price": d["max_tower_stone_price"],
        "next_tower_cost_at_end": d["next_tower_cost_at_end"],
        "cap_bound_buy": d["tower_price_cap_bound_any_buy"],
        "cap_bound_next": d["tower_price_cap_bound_next_quote"],
        "total_grafts": d["total_grafts"],
        "distinct_families": d["distinct_families"],
        "families_used": d["families_used"],
        "champion_leaks_count": d["champion_leaks_count"],
        "champion_leaks_damage": d["champion_leaks_castle_damage"],
        "non_champion_leaks_count": d["non_champion_leaks_count"],
        "non_champion_leaks_damage": d["non_champion_leaks_castle_damage"],
        "total_castle_damage": d["total_leaks"],
        "most_leaked_front": fmt_front(d),
        "most_leaked_front_id": d["most_leaked_front_by_damage"],
        "leaks_by_front": d["leaks_by_front"],
        "castle_damage_by_front": d["castle_damage_by_front"],
        "total_mana_earned": d["total_mana_earned"],
        "total_mana_spent": d["total_mana_spent"],
        "mana_end": d["mana_end"],
        "mana_spend_pct": round(100.0 * d["total_mana_spent"] / max(1.0, mana_avail), 1),
        "mana_earned_per_wave": round(d["total_mana_earned"] / n_waves, 1),
        "mana_spent_per_wave": round(d["total_mana_spent"] / n_waves, 1),
        "rune_income_total": d["rune_income_total"],
        "total_stones_earned": d["total_stones_earned"],
        "total_stones_spent": d["total_stones_spent"],
        "stones_end": d["stones_end"],
        "stones_spend_pct": round(100.0 * d["total_stones_spent"] / max(1.0, stones_avail), 1),
        "stones_earned_per_wave": round(d["total_stones_earned"] / n_waves, 2),
        "stones_spent_per_wave": round(d["total_stones_spent"] / n_waves, 2),
        "artifacts_count": len(d["artifacts"]),
        "artifacts": d["artifacts"],
        "total_scouts": d["total_scouts"],
        "total_pois": d["total_pois"],
        "total_merchant_buys": d["total_merchant_buys"],
        "camps_destroyed": d["camps_last_map"]["destroyed"],
        "camps_routed": d["camps_last_map"]["routed"],
        "camps_standing": d["camps_last_map"]["standing"],
        "champion_leaks_detail": d["champion_leaks"],
    }


def per_wave_economy(runs: list[dict]) -> list[dict]:
    by_w = defaultdict(list)
    for d in runs:
        for wl in d.get("wave_logs", []):
            if wl["map"] == 1:
                by_w[wl["wave"]].append(wl)
    rows = []
    for w in sorted(by_w.keys()):
        wls = by_w[w]
        rows.append(
            {
                "wave": w,
                "n": len(wls),
                "mana_earned_mean": round(statistics.mean(x["mana_earned"] for x in wls), 1),
                "mana_spent_mean": round(statistics.mean(x["mana_spent"] for x in wls), 1),
                "mana_end_mean": round(statistics.mean(x["mana_end"] for x in wls), 1),
                "stones_earned_mean": round(statistics.mean(x["stones_earned"] for x in wls), 1),
                "stones_spent_mean": round(statistics.mean(x["stones_spent"] for x in wls), 1),
                "stones_end_mean": round(statistics.mean(x["stones_end"] for x in wls), 1),
                "leaks_hp_mean": round(statistics.mean(x["leaks"] for x in wls), 2),
                "champ_dmg_mean": round(statistics.mean(x["champion_castle_damage"] for x in wls), 2),
                "towers_mean": round(statistics.mean(x["towers"] for x in wls), 2),
            }
        )
    return rows


def main() -> int:
    tier_raw = {t: [load_json(ART_ROOT / "tier_ladder" / f"{t}_s{s}.json") for s in TIER_SEEDS] for t in TIERS}
    spread_raw = {p: [load_json(ART_ROOT / "strategy_spread" / f"{p}_s{s}.json") for s in SPREAD_SEEDS] for p in POLICIES}
    cap_raw = {c: [load_json(ART_ROOT / "cap_ab" / f"{c}_s{s}.json") for s in SPREAD_SEEDS] for c in CAP_VARIANTS}

    out: dict = {"tier_ladder": {}, "strategy_spread": {}, "cap_ab": {}, "diagnostics": {}}

    # 1. Tier ladder
    for t in TIERS:
        rows = [summarize_run(d) for d in tier_raw[t]]
        out["tier_ladder"][t] = {
            "runs": rows,
            "map1_clears": sum(1 for r in rows if r["map1_cleared"]),
            "total_runs": len(rows),
            "waves_attempted": stats_summary([r["total_waves_attempted"] for r in rows]),
            "waves_cleared": stats_summary([r["total_waves_cleared"] for r in rows]),
            "death_wave_map1": stats_summary([r["death_wave"] for r in rows if r["death_wave"] > 0 and r["death_map"] == 1]),
            "towers_bought": stats_summary([r["towers_bought_total"] for r in rows]),
            "last_tower_price": stats_summary([r["last_tower_stone_price"] for r in rows]),
            "grafts": stats_summary([r["total_grafts"] for r in rows]),
            "families": stats_summary([r["distinct_families"] for r in rows]),
            "champion_leaks_count": stats_summary([r["champion_leaks_count"] for r in rows]),
            "champion_leaks_damage": stats_summary([r["champion_leaks_damage"] for r in rows]),
            "mana_earned": stats_summary([r["total_mana_earned"] for r in rows]),
            "mana_spent": stats_summary([r["total_mana_spent"] for r in rows]),
            "mana_end": stats_summary([r["mana_end"] for r in rows]),
            "stones_earned": stats_summary([r["total_stones_earned"] for r in rows]),
            "stones_spent": stats_summary([r["total_stones_spent"] for r in rows]),
            "stones_end": stats_summary([r["stones_end"] for r in rows]),
            "cap_bound_count": sum(1 for r in rows if r["cap_bound_buy"]),
            "cap_bound_next_count": sum(1 for r in rows if r["cap_bound_next"]),
            "per_wave_map1": per_wave_economy(tier_raw[t]),
        }

    # 2. Strategy spread
    for p in POLICIES:
        rows = [summarize_run(d) for d in spread_raw[p]]
        out["strategy_spread"][p] = {
            "runs": rows,
            "map1_clears": sum(1 for r in rows if r["map1_cleared"]),
            "total_runs": len(rows),
            "waves_attempted": stats_summary([r["total_waves_attempted"] for r in rows]),
            "waves_cleared": stats_summary([r["total_waves_cleared"] for r in rows]),
            "towers_bought": stats_summary([r["towers_bought_total"] for r in rows]),
            "last_tower_price": stats_summary([r["last_tower_stone_price"] for r in rows]),
            "grafts": stats_summary([r["total_grafts"] for r in rows]),
            "families": stats_summary([r["distinct_families"] for r in rows]),
            "champion_leaks_count": stats_summary([r["champion_leaks_count"] for r in rows]),
            "champion_leaks_damage": stats_summary([r["champion_leaks_damage"] for r in rows]),
            "mana_end": stats_summary([r["mana_end"] for r in rows]),
            "stones_end": stats_summary([r["stones_end"] for r in rows]),
            "rune_income": stats_summary([r["rune_income_total"] for r in rows]),
            "scouts": stats_summary([r["total_scouts"] for r in rows]),
            "pois": stats_summary([r["total_pois"] for r in rows]),
            "supporters": stats_summary([r["supporters_final"] for r in rows]),
            "cap_bound_count": sum(1 for r in rows if r["cap_bound_buy"]),
        }

    # 3. Cap A/B
    for c in CAP_VARIANTS:
        rows = [summarize_run(d) for d in cap_raw[c]]
        out["cap_ab"][c] = {
            "runs": rows,
            "map1_clears": sum(1 for r in rows if r["map1_cleared"]),
            "waves_attempted": stats_summary([r["total_waves_attempted"] for r in rows]),
            "towers_bought": stats_summary([r["towers_bought_total"] for r in rows]),
            "last_tower_price": stats_summary([r["last_tower_stone_price"] for r in rows]),
            "cap_bound_count": sum(1 for r in rows if r["cap_bound_buy"]),
            "cap_bound_next_count": sum(1 for r in rows if r["cap_bound_next"]),
        }

    # 4. Global diagnostics across the 48 primary runs (24 tier + 24 spread)
    all_48 = [d for t in TIERS for d in tier_raw[t]] + [d for p in POLICIES for d in spread_raw[p]]
    champ_archetypes = Counter()
    champ_waves = Counter()
    lethal_champ_runs = 0
    front_share_top1 = []
    fam_counter = Counter()
    for d in all_48:
        if d["outcome"] == "castle_lost" and d["wave_logs"]:
            last_w = d["wave_logs"][-1]
            if last_w["champion_leaks"] > 0:
                lethal_champ_runs += 1
        for cl in d["champion_leaks"]:
            champ_archetypes[cl["archetype"]] += 1
            champ_waves[cl["wave"]] += 1
        dmg_f = d["castle_damage_by_front"]
        tot_f = sum(dmg_f.values())
        if tot_f > 0:
            front_share_top1.append(max(dmg_f.values()) / tot_f)
        for f in d["families_used"]:
            fam_counter[f] += 1

    out["diagnostics"] = {
        "total_primary_runs": len(all_48),
        "castle_lost_runs": sum(1 for d in all_48 if d["outcome"] == "castle_lost"),
        "lethal_wave_had_champion_leak": lethal_champ_runs,
        "total_champ_leaks": sum(d["champion_leaks_count"] for d in all_48),
        "total_champ_nominal_dmg": sum(d["champion_leaks_castle_damage"] for d in all_48),
        "total_non_champ_dmg": sum(d["non_champion_leaks_castle_damage"] for d in all_48),
        "champ_archetypes": dict(champ_archetypes.most_common()),
        "champ_leak_waves": dict(sorted(champ_waves.items())),
        "top_front_dmg_share": stats_summary([round(100.0 * x, 1) for x in front_share_top1]),
        "family_presence_counts": dict(fam_counter.most_common()),
        "any_cap_bound_in_48": sum(1 for d in all_48 if d["tower_price_cap_bound_any_buy"]),
        "max_tower_buys_in_48": max(d["max_towers_bought_in_map"] for d in all_48),
        "max_tower_price_in_48": max(d["max_tower_stone_price"] for d in all_48),
        "zero_artifact_runs_in_48": sum(1 for d in all_48 if len(d["artifacts"]) == 0),
        "zero_poi_runs_in_48": sum(1 for d in all_48 if d["total_pois"] == 0),
        "zero_scout_runs_in_48": sum(1 for d in all_48 if d["total_scouts"] == 0),
    }

    summary_path = ART_ROOT / "summary.json"
    summary_path.write_text(json.dumps(out, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {summary_path}")

    # Print concise console digest
    print("\n=== TIER LADDER (8 seeds, --maps 3) ===")
    for t in TIERS:
        blk = out["tier_ladder"][t]
        print(
            f"{t:10s} m1={blk['map1_clears']}/{blk['total_runs']} "
            f"wave_att med={blk['waves_attempted']['med']} ({blk['waves_attempted']['min']}-{blk['waves_attempted']['max']}) "
            f"bought med={blk['towers_bought']['med']} lastP med={blk['last_tower_price']['med']} "
            f"grafts med={blk['grafts']['med']} fams med={blk['families']['med']} "
            f"champDmg med={blk['champion_leaks_damage']['med']} "
            f"manaEnd med={blk['mana_end']['med']} stoneEnd med={blk['stones_end']['med']} "
            f"capBound={blk['cap_bound_count']}"
        )

    print("\n=== STRATEGY SPREAD (advanced, 3 seeds, --maps 1) ===")
    for p in POLICIES:
        blk = out["strategy_spread"][p]
        print(
            f"{p:22s} m1={blk['map1_clears']}/{blk['total_runs']} "
            f"wave_att med={blk['waves_attempted']['med']} ({blk['waves_attempted']['min']}-{blk['waves_attempted']['max']}) "
            f"bought med={blk['towers_bought']['med']} lastP med={blk['last_tower_price']['med']} "
            f"grafts med={blk['grafts']['med']} fams med={blk['families']['med']} "
            f"sup med={blk['supporters']['med']} champDmg med={blk['champion_leaks_damage']['med']} "
            f"manaEnd med={blk['mana_end']['med']} stoneEnd med={blk['stones_end']['med']}"
        )

    print("\n=== CAP A/B (advanced adaptive_generalist, seeds 7/11/19, --maps 3) ===")
    for c in CAP_VARIANTS:
        blk = out["cap_ab"][c]
        print(
            f"{c:8s} m1={blk['map1_clears']}/3 wave_att med={blk['waves_attempted']['med']} "
            f"bought med={blk['towers_bought']['med']} lastP med={blk['last_tower_price']['med']} "
            f"capBound={blk['cap_bound_count']}/3 nextBound={blk['cap_bound_next_count']}/3"
        )

    print("\n=== DIAGNOSTICS (48 primary runs) ===")
    print(json.dumps(out["diagnostics"], indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())

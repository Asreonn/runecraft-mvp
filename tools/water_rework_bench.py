#!/usr/bin/env python3
"""Stage F 3-Way Water Rework Sandbox Benchmark (Gameplay V2).

Compares four complete G1-G5 Water designs head-to-head under identical enemy specs
from data/rune_mechanics_v1.json across all 7 camp profiles (swarm, raiders, armored,
distributed, shielded, healers, boss), multiple roles (Native G3, Native G5, Graft Host
with Poison/Fire, Supporter + Carry), and a 300-enemy stress/recursion test:

  - baseline: Current Water (water_hit, wet, push, backflow, wave)
  - cand_e:   Candidate E - Hydrostatic Head (head_pressure, decompression, pressure_wave)
  - cand_b:   Candidate B - Fixed Waterlog (<= base_duration cap, haste suppress, +25% DoT tick, pressure_crush)
  - cand_a:   Candidate A - Fixed-Budget Basin Share (fixed 30% puddle split, non_shareable, carry_current, deluge)
"""

from __future__ import annotations

import json
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List

ROOT = Path(__file__).resolve().parents[1]
SPEC = json.loads((ROOT / "data" / "rune_mechanics_v1.json").read_text())

PROFILES = {
    "swarm":       {"kinds": ["normal", "fast", "normal", "fast"], "interval": 0.45, "hp": 55.0, "duration": 15.0},
    "raiders":     {"kinds": ["fast", "fast", "mage"],             "interval": 0.55, "hp": 60.0, "duration": 15.0},
    "armored":     {"kinds": ["brute", "normal", "brute"],         "interval": 0.85, "hp": 75.0, "duration": 16.0},
    "distributed": {"kinds": ["normal", "fast", "brute", "mage"],  "interval": 0.65, "hp": 65.0, "duration": 15.0},
    "shielded":    {"kinds": ["shielded", "normal", "shielded"],   "interval": 0.75, "hp": 65.0, "duration": 16.0},
    "healers":     {"kinds": ["support", "brute", "normal", "support"], "interval": 0.75, "hp": 70.0, "duration": 16.0},
    "boss":        {"kinds": ["boss"],                             "interval": 4.00, "hp": 80.0, "duration": 15.0},
}

WATER = SPEC["runes"]["water"]
WET_HEAD = SPEC["statuses"]["wet"]["head"]
LEGACY_PUSH = {3: 0.35, 4: 0.45, 5: 0.55}
PATH_LEN = 18.0
DT = 0.05


@dataclass
class Enemy:
    eid: int
    kind: str
    hp: float
    max_hp: float
    shield: float
    armor: float
    ctrl_resist: float
    base_speed: float
    s: float = 0.0
    alive: bool = True
    leaked: bool = False
    wet_left: float = 0.0
    wet_base: float = 0.0
    head: int = 0
    head_accum: float = 0.0
    burn_left: float = 0.0
    burn_base: float = 0.0
    burn_dps: float = 0.0
    burn_accum: float = 0.0
    poison_left: float = 0.0
    poison_base: float = 0.0
    poison_stacks: int = 0
    poison_accum: float = 0.0
    haste: float = 0.0
    heal_cd: float = 2.0
    refresh_icd_until: float = -1.0

    def distinct_statuses(self) -> int:
        n = 0
        if self.wet_left > 0.0:
            n += 1
        if self.burn_left > 0.0:
            n += 1
        if self.poison_left > 0.0 and self.poison_stacks > 0:
            n += 1
        return n


@dataclass
class Puddle:
    s: float
    r: float
    left: float


@dataclass
class ReplayEv:
    fire_at: float
    target_eid: int
    dmg: float


def make_enemy(eid: int, kind: str, base_hp: float) -> Enemy:
    ecfg = SPEC["enemies"][kind]
    hp = base_hp * float(ecfg["hp"])
    sh = base_hp * float(ecfg.get("shield", 0.0))
    return Enemy(
        eid=eid,
        kind=kind,
        hp=hp,
        max_hp=hp,
        shield=sh,
        armor=float(ecfg.get("armor", 0.0)),
        ctrl_resist=float(ecfg.get("control_resist", 0.0)),
        base_speed=float(ecfg.get("speed", 1.0)) * float(SPEC["reference"]["wave"]["speed_tiles_s"]),
    )


def simulate(candidate: str, grade: int, profile_id: str, role: str = "native", *, stress=False) -> Dict[str, float]:
    prof = PROFILES[profile_id]
    dur = float(prof["duration"])
    interval = float(prof["interval"])
    kinds = prof["kinds"]
    base_hp = float(prof["hp"])
    water = {}
    for tier in range(1, grade + 1):
        water.update(WATER["grades"][str(tier)])
    wet_dur = water.get("wet_dur", 0.0)
    head_dmg = water.get("head_dmg", 0.0) if candidate == "cand_e" else 0.0
    head_cap = WET_HEAD["cap"]
    head_step = WET_HEAD["step_s"]
    decomp_bonus = WATER["ops"]["decompression"]["head_bonus"]
    decomp_frac = WATER["ops"]["decompression"]["splash_frac"]
    decomp_radius = water.get("decomp_r", 0.0)
    decomp_spread = water.get("decomp_spread_head", 0)

    enemies: List[Enemy] = []
    puddles: List[Puddle] = []
    replays: List[ReplayEv] = []

    next_spawn = 0.0
    spawn_idx = 0
    atk_cd = 0.0
    carry_cd = 0.0
    atk_period = 1.0  # standard 1.0 attacks/s Hunter reference

    total_real_dmg = 0.0
    total_overkill = 0.0
    kills = 0
    leaks = 0
    decomps = 0
    cascade_decomps = 0
    damage_calls = 0
    head_max_ticks = 0
    douse_resets = 0
    t = 0.0
    steps = int(round(dur / DT))

    def deal_direct(e: Enemy, raw: float, is_water: bool = True, allow_decomp: bool = True, allow_share: bool = True,
                    decomp_depth: int = 0) -> float:
        nonlocal total_real_dmg, total_overkill, kills, decomps, cascade_decomps, damage_calls
        if not e.alive or raw <= 0.0:
            return 0.0
        damage_calls += 1
        amt = raw * (1.0 - e.armor)

        decomp_splash = 0.0
        if head_dmg > 0.0 and e.wet_left > 0.0:
            amt *= 1.0 + head_dmg * e.head
            if is_water and allow_decomp and decomp_bonus > 0.0 and e.head >= head_cap:
                amt *= 1.0 + decomp_bonus
                decomp_splash = amt * decomp_frac
                decomps += 1
                cascade_decomps += int(decomp_depth > 0)

        # Candidate B G4: Hydrostatic Crush (+20% per distinct active status on wet target, cap 5)
        if candidate == "cand_b" and grade >= 4 and is_water and e.wet_left > 0.0:
            amt *= 1.0 + 0.20 * min(5, e.distinct_statuses())

        applied = amt
        if e.shield > 0.0:
            s_hit = min(e.shield, applied)
            e.shield -= s_hit
            total_real_dmg += s_hit
            applied -= s_hit
        if applied > 0.0:
            hp_hit = min(e.hp, applied)
            total_real_dmg += hp_hit
            total_overkill += max(0.0, applied - hp_hit)
            e.hp -= hp_hit
            if e.hp <= 1e-6:
                e.alive = False
                kills += 1

        if decomp_splash > 0.0:
            for other in enemies:
                if not other.alive or other.leaked or other is e or abs(other.s - e.s) > decomp_radius:
                    continue
                deal_direct(other, decomp_splash, allow_decomp=False, allow_share=False, decomp_depth=decomp_depth + 1)
                if decomp_spread > 0 and other.alive and other.wet_left > 0.0 and other.head > 0:
                    other.head = min(head_cap, other.head + decomp_spread)

        # Candidate A G3: Fixed-budget Basin Share (30% fixed budget split across up to 8 puddle neighbors, non_shareable!)
        if candidate == "cand_a" and grade >= 3 and allow_share:
            in_puddles = [p for p in puddles if abs(e.s - p.s) <= p.r]
            if in_puddles:
                neighbors = [
                    o for o in enemies
                    if o.alive and o.eid != e.eid and any(abs(o.s - p.s) <= p.r for p in in_puddles)
                ][: (12 if grade >= 5 else 8)]
                if neighbors:
                    share_each = (amt * 0.30) / float(len(neighbors))
                    for o in neighbors:
                        deal_direct(o, share_each, is_water=True, allow_decomp=False, allow_share=False)
        return amt

    def apply_wet(e: Enemy, dur_s: float) -> None:
        if not e.alive or e.shield > 0.0:
            return
        e.wet_left = max(e.wet_left, dur_s)
        e.wet_base = max(e.wet_base, dur_s)
        if head_dmg > 0.0:
            e.head = max(e.head, 1)

    def apply_burn(e: Enemy, dps: float, dur_s: float) -> None:
        nonlocal douse_resets
        if not e.alive or e.shield > 0.0:
            return
        # wet_douses_burn: halves burn duration and clears wet (which immediately resets Hydrostatic Head!)
        if e.wet_left > 0.0:
            dur_s *= 0.5
            e.wet_left = 0.0
            if candidate == "cand_e" and e.head > 0:
                e.head = 0
                e.head_accum = 0.0
                douse_resets += 1
        e.burn_left = max(e.burn_left, dur_s)
        e.burn_base = max(e.burn_base, dur_s)
        e.burn_dps = max(e.burn_dps, dps)

    def apply_poison(e: Enemy, dur_s: float) -> None:
        if not e.alive or e.shield > 0.0:
            return
        e.poison_left = max(e.poison_left, dur_s)
        e.poison_base = max(e.poison_base, dur_s)
        e.poison_stacks = min(6, e.poison_stacks + 1)

    def fire_water_attack(target: Enemy, dmg_scale: float = 1.0) -> None:
        raw = water["hit"] * dmg_scale
        is_supporter = (role == "supporter_poison")

        # Supporter deals 0 direct damage, only projects statuses/puddles!
        if not is_supporter:
            deal_direct(target, raw, is_water=True)

        if not target.alive:
            return

        if grade >= 2:
            if candidate == "cand_a":
                pr = 1.0 if grade >= 5 else 0.6
                pd = 5.0 if grade >= 5 else wet_dur
                puddles.append(Puddle(s=target.s, r=pr, left=pd))
                for o in enemies:
                    if o.alive and abs(o.s - target.s) <= pr:
                        apply_wet(o, pd)
            else:
                apply_wet(target, wet_dur)

        # Baseline G3 push, G4 backflow replay, G5 area splash
        if candidate == "baseline":
            if grade >= 3 and target.shield <= 0.0:
                target.s = max(0.0, target.s - LEGACY_PUSH[grade] * (1.0 - target.ctrl_resist))
            if grade >= 4 and not is_supporter:
                replays.append(ReplayEv(fire_at=t + 0.8, target_eid=target.eid, dmg=raw * 0.35))
            if grade >= 5 and not is_supporter:
                for o in enemies:
                    if o.alive and o.eid != target.eid and abs(o.s - target.s) <= 0.8:
                        deal_direct(o, raw * 0.40, is_water=True, allow_decomp=False, allow_share=False)

        # Candidate B G5: Abyssal Refresh (<= base_duration strict cap, 1.5s ICD) + wet splash r=1.0
        if candidate == "cand_b" and grade >= 5 and target.wet_left > 0.0:
            if t >= target.refresh_icd_until:
                target.refresh_icd_until = t + 1.5
                if target.burn_left > 0.0:
                    target.burn_left = min(target.burn_base, target.burn_left + 1.0)
                if target.poison_left > 0.0:
                    target.poison_left = min(target.poison_base, target.poison_left + 1.0)
            for o in enemies:
                if o.alive and o.eid != target.eid and abs(o.s - target.s) <= 1.0:
                    apply_wet(o, wet_dur)

        # Host graft payloads
        if role == "host_poison":
            apply_poison(target, 4.0)
            if candidate == "cand_a" and grade >= 4:
                in_p = [p for p in puddles if abs(target.s - p.s) <= p.r]
                if in_p:
                    for o in [x for x in enemies if x.alive and x.eid != target.eid and any(abs(x.s - p.s) <= p.r for p in in_p)][:8]:
                        apply_poison(o, 2.0)
        elif role == "host_fire":
            apply_burn(target, 9.0, 4.0)

    if stress:
        for i in range(300):
            enemy = make_enemy(i + 1, "normal", 1e9)
            enemy.s = 5.0 + (i % 40) * 0.1
            enemy.wet_left = wet_dur
            enemy.head = head_cap if head_dmg > 0.0 else 0
            enemies.append(enemy)
        if candidate == "cand_a":
            puddles = [Puddle(s=5.0 + k * 0.5, r=1.0, left=5.0) for k in range(8)]
        root_hits = 500
        started = time.perf_counter()
        for hit in range(root_hits):
            deal_direct(enemies[hit % len(enemies)], 10.0)
        elapsed_ms = (time.perf_counter() - started) * 1000.0
        return {"ms": round(elapsed_ms, 2), "root_hits": root_hits, "damage_calls": damage_calls,
                "damage": round(total_real_dmg, 2), "decompressions": decomps, "cascade_decompressions": cascade_decomps}

    for _ in range(steps):
        if t + 1e-9 >= next_spawn:
            k = kinds[spawn_idx % len(kinds)]
            enemies.append(make_enemy(spawn_idx + 1, k, base_hp))
            spawn_idx += 1
            next_spawn += interval

        # Mage haste aura + Support healer pulse
        for e in enemies:
            e.haste = 0.0
        for m in enemies:
            if m.alive and m.kind == "mage":
                for o in enemies:
                    if o.alive and o.kind not in ("mage", "boss") and abs(o.s - m.s) <= 2.5:
                        o.haste = max(o.haste, 0.35)
            if m.alive and m.kind == "support":
                m.heal_cd -= DT
                if m.heal_cd <= 0.0:
                    m.heal_cd = 2.0
                    for o in enemies:
                        if o.alive and o.eid != m.eid and abs(o.s - m.s) <= 2.5:
                            o.hp = min(o.max_hp, o.hp + o.max_hp * 0.10)

        # Puddles (Candidate A)
        puddles = [Puddle(p.s, p.r, p.left - DT) for p in puddles if p.left - DT > 0.0]
        if candidate == "cand_a":
            for e in enemies:
                if e.alive and any(abs(e.s - p.s) <= p.r for p in puddles):
                    apply_wet(e, 0.5)

        # Scheduled baseline replays
        still_replays = []
        for rv in replays:
            if t >= rv.fire_at:
                tgt = next((e for e in enemies if e.eid == rv.target_eid and e.alive), None)
                if tgt is not None:
                    deal_direct(tgt, rv.dmg, is_water=True, allow_decomp=False, allow_share=False)
            else:
                still_replays.append(rv)
        replays = still_replays

        # Water tower fire (frontmost enemy in range [2.0, 12.0])
        atk_cd -= DT
        if atk_cd <= 0.0:
            in_rng = [e for e in enemies if e.alive and 2.0 <= e.s <= 12.0]
            if in_rng:
                tgt = max(in_rng, key=lambda x: x.s)
                fire_water_attack(tgt)
                atk_cd = atk_period

        # Supporter pairing: carry Poison G3 firing on same range
        if role == "supporter_poison":
            carry_cd -= DT
            if carry_cd <= 0.0:
                in_rng = [e for e in enemies if e.alive and 2.0 <= e.s <= 12.0]
                if in_rng:
                    tgt = max(in_rng, key=lambda x: x.s)
                    deal_direct(tgt, 24.0, is_water=False, allow_decomp=True, allow_share=False)
                    apply_poison(tgt, 4.5)
                    carry_cd = 0.85

        # Status ticking & movement
        for e in enemies:
            if not e.alive:
                continue
            # Wet timer + Hydrostatic Head ramp (Candidate E G3)
            if e.wet_left > 0.0:
                e.wet_left = max(0.0, e.wet_left - DT)
                if head_dmg > 0.0 and e.wet_left > 0.0:
                    e.head_accum += DT
                    while e.head_accum >= head_step:
                        e.head_accum -= head_step
                        e.head = min(head_cap, e.head + 1)
                    if e.head >= head_cap:
                        head_max_ticks += 1
                elif e.head > 0:
                    e.head = 0
                    e.head_accum = 0.0

            # Candidate B G3: Waterlog (+25% DoT tick rate & haste suppression while wet)
            dot_rate = 1.25 if (candidate == "cand_b" and grade >= 3 and e.wet_left > 0.0) else 1.0
            haste_eff = 0.0 if (candidate == "cand_b" and grade >= 3 and e.wet_left > 0.0) else e.haste

            if e.burn_left > 0.0:
                e.burn_left = max(0.0, e.burn_left - DT)
                e.burn_accum += DT * dot_rate
                while e.burn_accum >= 0.5 and e.alive:
                    e.burn_accum -= 0.5
                    dmg = e.burn_dps * 0.5 * (1.0 - e.armor)
                    hp_hit = min(e.hp, dmg)
                    total_real_dmg += hp_hit
                    e.hp -= hp_hit
                    if e.hp <= 1e-6:
                        e.alive = False
                        kills += 1

            if e.alive and e.poison_left > 0.0 and e.poison_stacks > 0:
                e.poison_left = max(0.0, e.poison_left - DT)
                e.poison_accum += DT * dot_rate
                while e.poison_accum >= 0.5 and e.alive:
                    e.poison_accum -= 0.5
                    # Poison bypasses 50% armor
                    dmg = (4.0 * e.poison_stacks) * 0.5 * (1.0 - e.armor * 0.5)
                    hp_hit = min(e.hp, dmg)
                    total_real_dmg += hp_hit
                    e.hp -= hp_hit
                    if e.hp <= 1e-6:
                        e.alive = False
                        kills += 1

            if e.alive:
                e.s += e.base_speed * (1.0 + haste_eff) * DT
                if e.s >= PATH_LEN:
                    e.alive = False
                    e.leaked = True
                    leaks += 1
        t += DT

    return {
        "real_dps": round(total_real_dmg / dur, 2),
        "kills": kills,
        "leaks": leaks,
        "decomps": decomps,
        "head_max_s": round(head_max_ticks * DT, 2),
        "douse_resets": douse_resets,
    }


def graft_benchmark():
    """Real reference combat for the same role recipes as build_bench.gd."""
    sys.path.insert(0, str(ROOT / "rules/python"))
    import sim

    roles = json.loads((ROOT / "tools/bench/water_roles.json").read_text())
    results = {}
    for role, listed in roles.items():
        results[role] = {}
        for profile in ("boss", "dense"):
            cfg = PROFILES["boss"] if profile == "boss" else {
                "kinds": ["brute", "normal", "brute", "support"], "interval": 0.2, "hp": 180, "duration": 20,
            }
            recipes = listed[:2] if role.startswith("support_") else listed
            world = sim.World(recipes, tower_xs=[6.0] * len(recipes), seconds=cfg["duration"])
            world.dt = 1 / 60 if profile == "dense" else DT
            world.enemies.clear()
            if role.startswith("support_"):
                # SupportProgram lives in Godot. Feed its equivalent compiled
                # carry into the reference attack without simulating support coverage.
                carry = [op for op in sim.compile_recipe(listed[2]).ops
                         if op.family in ("HeadReader", "Decompression")]
                world.towers[0].hit_ops.extend(carry)
            next_spawn = 0.0
            spawned = 0
            for step in range(round(cfg["duration"] / world.dt)):
                if step * world.dt + 1e-9 >= next_spawn and (profile != "boss" or spawned < 1):
                    kind = cfg["kinds"][spawned % len(cfg["kinds"])]
                    enemy = make_enemy(spawned, kind, cfg["hp"])
                    world.enemies.append(sim.Enemy(enemy.eid, 0.0, enemy.hp, enemy.hp,
                        armor=enemy.armor, base_speed=enemy.base_speed, control_resist=enemy.ctrl_resist,
                        shield=enemy.shield, kind=kind, support=SPEC["enemies"][kind].get("support", {})))
                    spawned += 1
                    next_spawn += cfg["interval"]
                world.step()
            results[role][profile] = {
                "real_dps": round(world.damage_real / cfg["duration"], 2),
                "decompressions": world.stats.get("water.decompression", 0),
                "head_reads": world.stats.get("water.head_amp", 0),
                "head_spread": world.stats.get("water.pressure_wave_spread", 0),
            }
    if not results:
        raise RuntimeError("No Water role recipes found")
    out = ROOT / "tests/artifacts/water_bench/grafts.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(results, indent=2) + "\n")
    print(f"Water reference DPS: {len(results)} roles × 2 profiles, {out.relative_to(ROOT)}")


def main() -> None:
    candidates = [
        ("baseline", "Current Water Baseline"),
        ("cand_e", "Candidate E: Hydrostatic Head"),
        ("cand_b", "Candidate B: Fixed Waterlog (<= base_dur)"),
        ("cand_a", "Candidate A: Fixed-Budget Basin Share"),
    ]
    roles = [
        ("native_g3", 3, "native"),
        ("native_g5", 5, "native"),
        ("host_poison_g3", 3, "host_poison"),
        ("host_fire_g3", 3, "host_fire"),
        ("supporter_poison_g3", 3, "supporter_poison"),
    ]
    all_out: Dict[str, dict] = {}
    for cid, label in candidates:
        all_out[cid] = {"label": label, "roles": {}, "stress_300": simulate(cid, 5, "swarm", stress=True)}
        for rname, g, rmode in roles:
            prof_res = {}
            for pid in PROFILES:
                prof_res[pid] = simulate(cid, g, pid, rmode)
            mean_dps = round(sum(v["real_dps"] for v in prof_res.values()) / len(PROFILES), 2)
            boss_dps = prof_res["boss"]["real_dps"]
            swarm_dps = prof_res["swarm"]["real_dps"]
            raiders_dps = prof_res["raiders"]["real_dps"]
            total_kills = sum(v["kills"] for v in prof_res.values())
            all_out[cid]["roles"][rname] = {
                "mean_dps": mean_dps,
                "boss_dps": boss_dps,
                "swarm_dps": swarm_dps,
                "raiders_dps": raiders_dps,
                "total_kills": total_kills,
                "profiles": prof_res,
            }

    out_dir = ROOT / "tests" / "artifacts" / "water_bench"
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "results.json").write_text(json.dumps(all_out, indent=2))

    # Build markdown report
    md = [
        "# Stage F — Water Rework Python Benchmark",
        "",
        "The profile rows come from the standalone Python candidate model using the current mechanics spec. "
        "The stress test delivers 500 equal root hits into 300 fixed, high-HP enemies through the same damage function. "
        "Secondary damage inside that function runs when eligible. Setup, status ticks and legacy attack extras "
        "(push, AreaImpact, and replay scheduling) are outside the timed loop. "
        "Raw JSON: `tests/artifacts/water_bench/results.json`.",
        "",
        "## 1. Head-to-Head Summary Across All 5 Roles",
        "",
        "| Candidate | Native G3 Mean (Boss / Swarm) | Native G5 Mean (Boss / Swarm) | Host+Poison G3 Mean (Boss) | Host+Fire G3 Mean (Douse) | Supporter+Poison Carry Mean |",
        "|---|---:|---:|---:|---:|---:|",
    ]
    for cid, label in candidates:
        r = all_out[cid]["roles"]
        n3 = r["native_g3"]
        n5 = r["native_g5"]
        hp = r["host_poison_g3"]
        hf = r["host_fire_g3"]
        sp = r["supporter_poison_g3"]
        douse = sum(v["douse_resets"] for v in hf["profiles"].values())
        md.append(
            f"| **{label}** | **{n3['mean_dps']}** ({n3['boss_dps']} / {n3['swarm_dps']}) | "
            f"**{n5['mean_dps']}** ({n5['boss_dps']} / {n5['swarm_dps']}) | "
            f"{hp['mean_dps']} ({hp['boss_dps']}) | {hf['mean_dps']} (resets={douse}) | "
            f"{sp['mean_dps']} |"
        )

    md += [
        "",
        "## 2. Native G5 Per-Profile Real DPS Breakdown",
        "",
        "| Candidate | Swarm | Raiders | Armored | Distributed | Shielded | Healers | Boss | Total Kills |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for cid, label in candidates:
        p = all_out[cid]["roles"]["native_g5"]["profiles"]
        tk = all_out[cid]["roles"]["native_g5"]["total_kills"]
        md.append(
            f"| {label} | {p['swarm']['real_dps']} | {p['raiders']['real_dps']} | {p['armored']['real_dps']} | "
            f"{p['distributed']['real_dps']} | {p['shielded']['real_dps']} | {p['healers']['real_dps']} | "
            f"{p['boss']['real_dps']} | {tk} |"
        )

    md += [
        "",
        "## 3. Damage Stress",
        "",
        "| Candidate | Wall time (ms) | Damage calls | Damage | Decompressions | Cascade decompressions |",
        "|---|---:|---:|---:|---:|---:|",
    ]
    for cid, label in candidates:
        st = all_out[cid]["stress_300"]
        md.append(f"| {label} | {st['ms']} | {st['damage_calls']} | {st['damage']} | "
                  f"{st['decompressions']} | {st['cascade_decompressions']} |")

    (out_dir / "results.md").write_text("\n".join(md) + "\n")
    print("\n".join(md))
    print("WATER_BENCH_DONE")


if __name__ == "__main__":
    graft_benchmark() if "--grafts" in sys.argv else main()

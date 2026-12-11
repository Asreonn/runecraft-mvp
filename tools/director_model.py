#!/usr/bin/env python3
"""Pure-math model of the Gameplay V2 global wave director (docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md §3).

Design validation, not the game: random camp layouts (archetype mix, roads, rank on road) → the scheduling rules →
schedule statistics over many seeds: completeness / deadlocks, parallel frequency, front activity, repeats, idle
streaks, first-wave rules, threat growth with the k^-e front split. The runtime director (C1) must reproduce the
same invariants; this script fixes the parameter ranges first.

    python3 tools/director_model.py --seeds 10000 --out docs/gameplay_v2/sim/director_model.json
"""
import argparse
import json
import random
from collections import Counter
from pathlib import Path

ARCH = {"outpost": 2, "camp": 3, "town": 4, "fortress": 5}
THREAT = {"outpost": 0.75, "camp": 1.0, "town": 1.3, "fortress": 1.7}


def layout(rng, n_camps):
    roads = [0, 1, 2, 3]
    rng.shuffle(roads)
    hostile = roads[:3] if rng.random() < 0.8 or n_camps < 9 else roads[:4]
    per = {r: 0 for r in hostile}
    base = [2, 2, 3] + [0] * (len(hostile) - 3)
    for r, b in zip(hostile, base):
        per[r] = b
    extra = n_camps - sum(per.values())
    for _ in range(max(0, extra)):
        per[rng.choice(hostile)] += 1
    camps = []
    fortress_used = False
    for r in hostile:
        for rank in range(per[r]):
            last = rank == per[r] - 1
            if last and not fortress_used and rank >= 1 and rng.random() < 0.5:
                a = "fortress"; fortress_used = True
            elif rank == 0:
                a = rng.choice(["outpost", "outpost", "camp"])
            else:
                a = rng.choice(["camp", "camp", "town"])
            camps.append({"id": len(camps), "road": r, "rank": rank, "arch": a, "left": ARCH[a], "attacked": 0})
    return camps


def cap(w, caps):
    c = 1
    for start, k in caps:
        if w >= start:
            c = k
    return c


def schedule(camps, W, rng, p):
    A = sum(c["left"] for c in camps)
    caps = [cap(w, p["caps"]) for w in range(1, W + 1)]
    while A > sum(caps):           # never drop attacks: extend
        W += 1
        caps.append(caps[-1])
    # slots: 1 each, then add parallel slots from the end with jitter
    slots = [1] * W
    need = A - W
    if need < 0:                   # fewer attacks than waves: shorten the map
        W = A; slots = [1] * W; caps = caps[:W]; need = 0
    order = sorted(range(W), key=lambda i: (-i + rng.random() * p["jitter"] * W))
    while need > 0:
        progressed = False
        for i in order:
            if need == 0:
                break
            if slots[i] < caps[i]:
                slots[i] += 1; need -= 1; progressed = True
        if not progressed:
            break
    sched = []
    prev = set(); prev2 = set()
    road_active = []
    for w in range(W):
        alive = [c for c in camps if c["left"] > 0]
        waves_left = W - w
        def score(c):
            s = c["left"] / max(1, waves_left)
            ahead = [o for o in camps if o["road"] == c["road"] and o["rank"] < c["rank"]]
            if any(o["attacked"] == 0 for o in ahead):
                s *= p["rear_weight"]
            if c["id"] in prev and sum(1 for o in alive if o["road"] == c["road"]) > 1:
                s *= p["repeat_penalty"]
            recent = {camps[i]["road"] for i in prev | prev2}
            if c["road"] not in recent:
                s *= 1 + p["idle_bonus"]
            return s + rng.random() * 1e-3
        k = min(slots[w], len(alive))
        if w < 2:
            k = 1
            pool = [c for c in alive if c["rank"] == 0] or alive
        else:
            pool = alive
        picked = sorted(pool, key=score, reverse=True)[:k]
        # feasibility: remaining attacks after this wave must fit remaining slot capacity, counting the one-per-wave
        # per camp limit (a camp can attack at most once per wave)
        def feasible(pk):
            rem = {c["id"]: c["left"] - (1 if c in pk else 0) for c in alive}
            cap_rest = sum(slots[w + 1:])
            return sum(rem.values()) <= cap_rest and all(v <= W - w - 1 for v in rem.values())
        if not feasible(picked):
            picked = sorted(alive, key=lambda c: c["left"], reverse=True)[:max(k, 1)]
            if not feasible(picked) and w + 1 < W:
                slots[w + 1] = min(slots[w + 1] + 1, len(alive))
        for c in picked:
            c["left"] -= 1; c["attacked"] += 1
        sched.append([c["id"] for c in picked])
        prev2, prev = prev, {c["id"] for c in picked}
        road_active.append({camps[i]["road"] for i in prev})
    leftover = sum(c["left"] for c in camps)
    return sched, leftover, road_active


def threat(w, k, p):
    t = p["T0"] * p["g"] ** (w - 1)
    return t * k ** (1 - p["front_exp"]), t * k ** (-p["front_exp"])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", type=int, default=10000)
    ap.add_argument("--out", default="docs/gameplay_v2/sim/director_model.json")
    ap.add_argument("--camps", default="7,8,9,10,11,12")
    ap.add_argument("--waves", type=int, default=17)
    a = ap.parse_args()
    p = {"caps": [(1, 1), (3, 2), (9, 3)], "jitter": 0.25, "rear_weight": 0.35, "repeat_penalty": 0.25, "idle_bonus": 0.4,
         "T0": 8.0, "g": 1.12, "front_exp": 0.6}
    results = {}
    for n in [int(x) for x in a.camps.split(",")]:
        stats = Counter(); par = Counter(); idle_max = []; front_share = []; waves = []; repeats = 0; champ_early = 0
        first_rank0 = 0
        for s in range(a.seeds):
            rng = random.Random(s * 7919 + n)
            camps = layout(rng, n)
            sched, left, active = schedule(camps, a.waves, rng, p)
            waves.append(len(sched))
            stats["deadlock"] += left > 0
            for w, ids in enumerate(sched):
                par[len({camps[i]["road"] for i in ids})] += 1
                if w > 0 and set(ids) & set(sched[w - 1]):
                    repeats += 1
            first_rank0 += all(camps[i]["rank"] == 0 for i in sched[0])
            hostile = {c["road"] for c in camps}
            for r in hostile:
                streak = best = 0
                for act in active:
                    streak = 0 if r in act else streak + 1
                    best = max(best, streak)
                idle_max.append(best)
                front_share.append(sum(1 for act in active if r in act) / len(active))
        tot = sum(par.values())
        idle_max.sort(); front_share.sort()
        results[n] = {"seeds": a.seeds, "deadlock_runs": stats["deadlock"], "waves_mean": sum(waves) / len(waves),
                      "waves_max": max(waves), "fronts_per_wave": {k: round(v / tot, 3) for k, v in sorted(par.items())},
                      "camp_repeat_rate": round(repeats / tot, 4), "first_wave_rank0": round(first_rank0 / a.seeds, 4),
                      "front_idle_streak_p50": idle_max[len(idle_max) // 2], "front_idle_streak_p95": idle_max[int(len(idle_max) * 0.95)],
                      "front_active_share_p05": round(front_share[int(len(front_share) * 0.05)], 3),
                      "front_active_share_p50": round(front_share[len(front_share) // 2], 3)}
        print(n, json.dumps(results[n]))
    curve = [{"wave": w, "k": k, "total": round(threat(w, k, p)[0], 1), "per_front": round(threat(w, k, p)[1], 1)}
             for w in (1, 5, 9, 13, 17) for k in (1, 2, 3)]
    out = Path(a.out); out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({"params": p, "waves_target": a.waves, "by_camp_count": results, "threat_curve": curve}, indent=1))


if __name__ == "__main__":
    main()

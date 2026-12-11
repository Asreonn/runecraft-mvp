#!/usr/bin/env python3
"""Finite fork matrices and exact integer-mana matching using useful paid upgrades."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import itertools
import json
import hashlib
from pathlib import Path

from run_personas import ROOT, WORK, run_one

RUNS = WORK / "runs"
SPEC = json.loads((ROOT/"data/rune_mechanics_v1.json").read_text())


def upgrade_cost(rid, grade, counters):
    shop = SPEC["economy"]["shop"]
    base = SPEC["economy"]["rune_buy_g1_mana"][SPEC["runes"][rid]["buy"]]
    count = 2 ** (grade-1)
    k = counters.get(rid,0)
    # All amounts positive: Godot roundi rounds halves away from zero.
    cost = sum(int(base * min(shop["rune_price_growth"]**(k+i),shop["rune_price_max_mult"])+0.5) for i in range(count))
    fee = SPEC["economy"]["combine"]["fee_mana_per_target_grade_minus_1"]
    cost += sum(fee*g*2**(grade-g-1) for g in range(1,grade)) + fee*grade
    counters[rid] = k+count
    return cost


def reachable(cp):
    save = cp["save"]
    towers = save["towers"]
    choices = [range(min(2,5-int(t["rune"]["grade"]))+1) for t in towers]
    possible = {}
    for amounts in itertools.product(*choices):
        counters = dict(save["economy"]["rune_buys"])
        extra = 0
        commands = []
        for t, n in zip(towers, amounts):
            for g in range(int(t["rune"]["grade"]),int(t["rune"]["grade"])+n):
                extra += upgrade_cost(t["rune"]["rune"],g,counters)
                commands.append({"kind":"upgrade","tower":int(t["serial"])})
        if extra <= save["mana"] + 1e-7:
            total = int(cp["spent"]) + extra
            # Deterministic choice: fewer interventions, then first enumeration.
            if total not in possible or len(commands)<len(possible[total]): possible[total] = commands
    # A human can also add one or two inexpensive defenders rather than wait
    # for an unaffordable G5. They are paid, equipped, and kept in the test.
    bases = list(possible.items())
    ids = {"simple":["ice","electric"],"builder":["water","poison","fire","light"],"crafter":["water","poison"]}[cp["persona"]]
    def add_defenders(total, commands, counters, n):
        if n == 2: return
        for rid in ids:
            for grade in [1,2,3]:
                state = dict(counters)
                shop = SPEC["economy"]["shop"]
                base = SPEC["economy"]["rune_buy_g1_mana"][SPEC["runes"][rid]["buy"]]
                k = state.get(rid,0)
                cost = int(base*min(shop["rune_price_growth"]**k,shop["rune_price_max_mult"])+0.5)
                state[rid] = k+1
                tid = int(save["next_tid"])+n
                cls = "volley" if cp["persona"]=="simple" else ["volley","focus","nova","trapper","siege","sharpshooter"][(len(towers)+n)%6]
                steps = [{"kind":"build","rune":rid,"class":cls,"mana_position":-1}]
                for g in range(1,grade):
                    cost += upgrade_cost(rid,g,state)
                    steps.append({"kind":"upgrade","tower":tid})
                new_total = total+cost
                if new_total > int(cp["spent"])+save["mana"]+1e-7: continue
                path = commands+steps
                if new_total not in possible or len(path)<len(possible[new_total]): possible[new_total]=path
                add_defenders(new_total,path,state,n+1)
    for total, commands in bases:
        counters = dict(save["economy"]["rune_buys"])
        upgraded = {}
        for c in commands:
            t = next(t for t in towers if int(t["serial"])==c["tower"])
            # Replay the prior upgrade grades to reproduce per-rune shop growth.
            completed = upgraded.get(c["tower"],0)
            upgrade_cost(t["rune"]["rune"],int(t["rune"]["grade"])+completed,counters)
            upgraded[c["tower"]] = completed+1
        add_defenders(total,commands,counters,0)
    return possible


def equal_tasks():
    tasks = []
    matching = []
    for seed in [3,17,42]:
        checkpoints = [RUNS/f"funded-{p}-s{seed}.save.json" for p in ["simple","builder","crafter"]]
        data = [json.loads(p.read_text()) for p in checkpoints]
        options = [reachable(cp) for cp in data]
        common = sorted(set.intersection(*(set(o) for o in options)))
        if not common:
            raise RuntimeError(f"No exact affordable matching at seed {seed}; do not approximate it")
        # Keep the test near the intended 5k cap, with useful grade investments.
        target = min(common, key=lambda v: (abs(v-4000),v))
        matching.append({"seed":seed,"target":target,"common_targets":common,"base_spending":[d["spent"] for d in data]})
        for cp, d, opts in zip(checkpoints,data,options):
            plan = {"target_spending":target,"commands":opts[target],"base_spending":d["spent"],"checkpoint":str(cp)}
            path = RUNS/f"equal-{d['persona']}-s{seed}.plan.json"
            path.write_text(json.dumps(plan,indent=2))
            world = d['save'].get('world', {}).get('kind', 'classic')
            tasks.append((f"equal-{d['persona']}-s{seed}",["--world",world,"--seed",seed,"--checkpoint",cp,"--plan",path,"--waves",25]))
    (RUNS/"equal-matching.json").write_text(json.dumps(matching,indent=2))
    return tasks


def passive_tasks(tag="study"):
    tasks = []
    for persona in ["builder","crafter","greedy"]:
        for seed in [3,17,42]:
            for origin in [15,20]:
                cp = RUNS/f"{tag}-{persona}-s{seed}-w{origin}.save.json"
                if not cp.exists(): continue
                d = json.loads(cp.read_text())
                ids = sorted({p["passive"] for t in d["save"]["towers"] for p in t["passives"] if p})
                if not ids: continue
                for remove in ["none","all",*ids]:
                    tasks.append((f"passive-{persona}-s{seed}-w{origin}-{remove}",["--world","classic","--seed",seed,"--checkpoint",cp,"--remove-passive",remove,"--waves",min(25,origin+5)]))
    return tasks


def fund_tasks():
    tasks = []
    for persona in ("simple", "builder", "crafter"):
        for seed in (3, 17, 42):
            checkpoint = RUNS / f"budget-{persona}-s{seed}-w10.save.json"
            save = json.loads(checkpoint.read_text())["save"]
            world = save.get("world", {}).get("kind", "classic")
            export = RUNS / f"funded-{persona}-s{seed}.save.json"
            tasks.append((f"fund-{persona}-s{seed}", ["--world", world, "--seed", seed,
                "--checkpoint", checkpoint, "--waves", 11, "--export-checkpoint", export]))
    return tasks


def main():
    p = argparse.ArgumentParser()
    p.add_argument("mode",choices=["equal","passive","fund"])
    p.add_argument("--jobs",type=int,default=3)
    p.add_argument("--source-tag",default="study")
    p.add_argument("--resume",action="store_true",help="Keep validated receipts and rerun only missing/interrupted tasks")
    a = p.parse_args()
    if a.mode == "fund":
        tasks = fund_tasks()
    else:
        tasks = equal_tasks() if a.mode == "equal" else passive_tasks(a.source_tag)
    kept = {}
    pending = []
    for name, args in tasks:
        valid = False
        if a.resume:
            try:
                receipt = json.loads((RUNS/f"{name}.process.json").read_text())
                result = json.loads((RUNS/f"{name}.json").read_text())
                checkpoint = Path(args[args.index("--checkpoint")+1])
                valid = (receipt.get("valid_result") is True and receipt.get("returncode") == 0
                         and result.get("checkpoint_sha256") == hashlib.sha256(checkpoint.read_bytes()).hexdigest())
                if valid: kept[name] = receipt
            except (OSError,ValueError,KeyError,TypeError):
                pass
        if not valid: pending.append((name,args))
    print(f"matrix={len(tasks)} kept={len(kept)} pending={len(pending)}",flush=True)
    with ThreadPoolExecutor(max_workers=a.jobs) as pool:
        finished = list(pool.map(lambda t: run_one(*t,script="persona_fork.gd",seconds=240),pending))
    for (name,_), result in zip(pending,finished): kept[name] = result
    results = [kept[name] for name,_ in tasks]
    (RUNS/f"{a.mode}-manifest.json").write_text(json.dumps(results,indent=2))
    return 0 if results and all(r["valid_result"] for r in results) else 1


if __name__ == "__main__": raise SystemExit(main())

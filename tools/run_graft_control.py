#!/usr/bin/env python3
"""Finite paired public-checkpoint experiment; every child has timeout and PID receipt."""
import argparse
import concurrent.futures
import json
from run_personas import run_one, WORK


def run_seed(seed, tag, waves, cap):
    checkpoint=WORK/'runs'/f'{tag}-baseline-s{seed}-w10.save.json'
    common=['--world','classic','--seed',seed,'--checkpoint',checkpoint,'--waves',waves,'--budget-cap',cap]
    baseline=run_one(f'{tag}-baseline-s{seed}',[*common,'--arm','baseline'],'graft_control.gd')
    results=[baseline]
    if not baseline['valid_result'] or baseline.get('result',{}).get('completed',0)<10:
        return results
    for arm in ['root','shallow','deep']:
        results.append(run_one(f'{tag}-{arm}-s{seed}',[*common,'--arm',arm],'graft_control.gd'))
    return results


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--seeds',nargs='+',type=int,default=[3,17,42,1,7,11,23,31,59,73])
    p.add_argument('--tag',default='graft-accepted')
    p.add_argument('--waves',type=int,default=25)
    p.add_argument('--budget-cap',type=float,default=1600)
    p.add_argument('--jobs',type=int,default=2)
    a=p.parse_args()
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        batches=list(pool.map(lambda s: run_seed(s,a.tag,a.waves,a.budget_cap),a.seeds))
    results=[r for batch in batches for r in batch]
    (WORK/'runs'/f'{a.tag}-manifest.json').write_text(json.dumps({'design':'W10 common public checkpoint, paid intervention then freeze; budget cap not equal spend','seeds':a.seeds,'waves':a.waves,'budget_cap':a.budget_cap,'results':results},indent=2))
    return 0 if len(results)==4*len(a.seeds) and all(r['valid_result'] for r in results) else 1

if __name__=='__main__':
    raise SystemExit(main())

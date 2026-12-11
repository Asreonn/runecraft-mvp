#!/usr/bin/env python3
"""Read-only progress of a finite, manifest-backed targeted matrix."""
import argparse
import collections
import json
from pathlib import Path
import statistics

from run_personas import WORK

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--manifest', type=Path, default=WORK/'runs/targeted-manifest.json')
    manifest = parser.parse_args().manifest
    m = json.loads(manifest.read_text())
    expected = len(m['seeds']) * len(m['checkpoints']) * sum(4 if case in ('ice4_chain', 'ice5_chain') else 3 for case in m['scenarios'])
    runs={};bad=[]
    for rec in m['results']:
        cmd=rec.get('command',[])
        if not cmd:bad.append(rec);continue
        path=Path(cmd[cmd.index('--out')+1])
        if not rec.get('valid_result'):bad.append(str(path));continue
        x=json.loads(path.read_text())
        if x['arm']!='baseline':runs[x['scenario'],x['origin_wave'],x['seed'],x['arm']]=x
    pairs=collections.defaultdict(list)
    for (sc,w,seed,arm),x in runs.items():
        if arm not in ['depth2','deep']:continue
        s=runs.get((sc,w,seed,'shallow'))
        if s:pairs[sc,w,arm].append(x['completed']-s['completed'])
    summary=[{'scenario':sc,'wave':w,'arm':arm,'n':len(v),'mean_delta':statistics.mean(v),'sd':statistics.stdev(v) if len(v)>1 else 0,'wins':sum(d>0 for d in v),'ties':sum(d==0 for d in v),'losses':sum(d<0 for d in v)} for (sc,w,arm),v in sorted(pairs.items())]
    out={'physical_interventions_in_manifest':len(runs),'expected':expected,'invalid':bad,'paired_survival':summary}
    (manifest.parent/'progress-summary.json').write_text(json.dumps(out,indent=2))
    print(json.dumps({'interventions':len(runs),'expected':expected,'invalid':len(bad),'n_per_pair_range': [min([v['n'] for v in summary],default=0),max([v['n'] for v in summary],default=0)]}))

if __name__=='__main__':main()

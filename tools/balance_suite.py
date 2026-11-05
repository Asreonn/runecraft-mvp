#!/usr/bin/env python3
"""Bounded serial number audit, real combat, equal-wallet craft and campaign policies."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
from balance_common import ROOT, fingerprints, output_dir, patches

BASELINE = ROOT / 'docs/research/balance_v1/baseline_data.json'


def read(path):
    return json.loads(path.read_text()) if path.exists() else {}


def snapshot(out, successful=None):
    def stage(name, file):
        return read(out/name/file) if successful is None or name in successful else {}
    numbers = stage('audit','numbers.json')
    metrics = stage('metrics','metrics.json')
    craft = stage('craft','craft.json')
    profiles = stage('profiles','summary.json')
    if profiles:
        profiles['details'] = {f"{r['profile']}|{r['seed']}": read(out/'profiles'/f"{r['profile']}-{r['seed']}.json")
                               for r in profiles.get('runs', [])}
    return dict(schema=1, source_hashes=numbers.get('source_hashes', {}),
                numbers={r['id']:r['value'] for r in numbers.get('numbers', [])},
                metrics=metrics, craft=craft, profiles=profiles)


def flatten(value, prefix=''):
    if isinstance(value, dict):
        for key, child in value.items():
            yield from flatten(child, prefix+'/'+str(key))
    elif isinstance(value, list):
        for i, child in enumerate(value): yield from flatten(child, prefix+'/'+str(i))
    elif isinstance(value, (float,int)) and not isinstance(value,bool): yield prefix, value


def comparables(snap):
    values = {'number/'+k:v for k,v in snap.get('numbers', {}).items()}
    for stage in ('metrics', 'craft'):
        for row in snap.get(stage, {}).get('rows', []):
            if stage == 'metrics':
                ident = '|'.join(str(row.get(k,'')) for k in ('rune','grade','tower_class','wave','map_index','kind','formation'))
                meta=snap.get(stage,{}).get('metadata',{})
                ident += '|dt='+str(meta.get('dt_s'))+'|cap='+str(meta.get('seconds_limit'))
            else:
                ident = '|'.join(str(row.get(k,'')) for k in ('id','map_index','start_wave','mana_budget','stone_budget','simulation_cap_s','wave_cap'))
            for key,value in flatten(row): values[stage+'/'+ident+key]=value
    profile_cfg = snap.get('profiles', {})
    window = '|engine_cap='+str(profile_cfg.get('engine_timeout_seconds'))
    window += '|horizon='+str((profile_cfg.get('mode'), profile_cfg.get('map_limit'), profile_cfg.get('attempt_limit')))
    for row in profile_cfg.get('runs', []):
        if row.get('stop') == 'wall_time_cap':
            continue  # Host load changes the observed trajectory at a wall cutoff.
        # summary contains lightweight records; stable profile/seed is the join key.
        ident = str(row.get('profile',''))+'|'+str(row.get('seed',''))+'|dt='+str(snap.get('profiles',{}).get('dt'))
        ident += window
        for key,value in flatten(row): values['profiles/'+ident+key]=value
    for ident,detail in snap.get('profiles', {}).get('details', {}).items():
        if detail.get('stop') == 'wall_time_cap':
            continue
        ident += '|dt='+str(detail.get('dt'))
        ident += window
        for key,value in flatten(detail): values['profile_detail/'+ident+key]=value
    return values


def summary(out, current, baseline, stages, elapsed, untouched):
    old, new = comparables(baseline), comparables(current)
    changes = [(k,old[k],v) for k,v in new.items() if k in old and old[k] != v]
    added = [k for k in new if k not in old]
    removed = [k for k in old if k not in new]
    rows = ['# Denge ölçüm koşusu', '',
            f"Süre: {elapsed:.1f} sn. Kaynak data JSON değişmedi: **{untouched}**. Override: `{os.environ.get('RUNECRAFT_BALANCE_OVERRIDE','yok')}`.", '',
            '| Aşama | Durum | Süre sn |', '|---|---|---|']
    for stage in stages: rows.append(f"| {stage['name']} | {stage['status']} | {stage['seconds']:.1f} |")
    measured=current.get('metrics',{}).get('rows',[])
    profile_runs=current.get('profiles',{}).get('runs',[])
    rows += ['', f"Savaş satırları: {len(measured)}; sansürlü TTK: {sum(bool(r.get('ttk_censored')) for r in measured)}. "
             f"Profil sonuçları: {len(profile_runs)}; terminal ölüm dışındaki sınırlı sonuç: {sum(bool(r.get('censored')) for r in profile_runs)}.",
             '', '| Profil / seed | Önce | Sonra |', '|---|---|---|']
    prior={(r['profile'],r['seed']):r for r in baseline.get('profiles',{}).get('runs',[])}
    def point(r):
        return f"{r.get('stop')} M{r.get('map')} C{r.get('camp')} W{r.get('wave')} HP={r.get('castle_hp')}" if r else 'temel yok'
    for r in profile_runs:
        rows.append(f"| {r['profile']}/{r['seed']} | {point(prior.get((r['profile'],r['seed'])))} | {point(r)} |")
    rows += ['', f"Karşılaştırılan sayısal alan: {len(set(old)&set(new))}; değişen: {len(changes)}; yeni/karşılıksız: {len(added)}; eski olup yeni koşuda ölçülmeyen: {len(removed)}.",
             'Ölçülmeyen satırlar sıfır başarı sayılmaz. Önceki ölçümün aynı koşul kimliği yoksa delta yoktur. Kontrol payı, TTK sansürü ve hata listeleri ham JSON içinde korunur.', '',
             '| Ölçüm / anahtar | Önce | Sonra | Delta |', '|---|---|---|---|']
    if not baseline: rows.append('| Henüz saklı temel yok | — | İlk ölçüm | — |')
    for key,before,after in changes: rows.append(f"| `{key.replace('|',' / ')}` | {before:.6g} | {after:.6g} | {after-before:+.6g} |")
    rows += ['', 'Ham kanıt: `snapshot.json`, `audit/numbers.json`, `metrics/metrics.json`, `craft/craft.json`, `profiles/summary.json`.',
             'Başsız ölçüm görsel/GPU kabulü değildir. Kaynak sabit kalır; çalışma zamanı override etkin değerleri farklı olabilir.']
    (out/'SUMMARY.md').write_text('\n'.join(rows)+'\n')
    (out/'deltas.json').write_text(json.dumps(dict(changed=changes, unmatched=added, unmeasured_old=removed),ensure_ascii=False,indent=2)+'\n')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    mode=parser.add_mutually_exclusive_group(); mode.add_argument('--quick',action='store_true'); mode.add_argument('--full',action='store_true')
    parser.add_argument('--override',type=Path)
    parser.add_argument('--out',required=True)
    parser.add_argument('--baseline',type=Path)
    args=parser.parse_args(); out=output_dir(args.out)
    if args.baseline is None:
        quick_baseline=BASELINE.with_name('baseline_quick.json')
        args.baseline=quick_baseline if not args.full and quick_baseline.exists() else BASELINE
    if args.override:
        patches(args.override.resolve())  # Validate before invoking either runtime.
        os.environ['RUNECRAFT_BALANCE_OVERRIDE']=str(args.override.resolve())
    patches()
    overlay=os.environ.get('RUNECRAFT_BALANCE_OVERRIDE')
    overlay_hash=hashlib.sha256(Path(overlay).read_bytes()).hexdigest() if overlay else None
    before=fingerprints(); started=time.monotonic(); mode='--full' if args.full else '--quick'
    # Hard time limits include lock wait; no two Godot processes run concurrently.
    commands=[('audit',['tools/balance_audit.py','--out',str(out/'audit')],1440),
              ('metrics',['tools/balance_metrics.py',mode,'--out',str(out/'metrics'),'--timeout','1800' if args.full else '600'],3800 if args.full else 1280),
              ('craft',['tools/craft_value_ab.py',mode,'--out',str(out/'craft'),'--timeout','1800' if args.full else '300'],3800 if args.full else 680),
              ('profiles',['tools/profile_bot.py',mode,'--out',str(out/'profiles'),*([] if args.full else ['--seeds','3','--timeout','120'])],6000 if args.full else 900)]
    stages=[]
    for name,command,limit in commands:
        tick=time.monotonic()
        logfile=output_dir(ROOT/'tests/artifacts/balance-suite-logs'/out.name)/(name+'.log')
        print(f'BALANCE_STAGE {name} start',flush=True)
        try:
            with logfile.open('w') as log:
                result=subprocess.run([sys.executable,*command],cwd=ROOT,stdout=log,stderr=subprocess.STDOUT,timeout=limit)
            status='ok' if result.returncode==0 else f'failed rc={result.returncode}'
        except subprocess.TimeoutExpired: status='timeout'
        stages.append(dict(name=name,status=status,seconds=time.monotonic()-tick,log=str(logfile.relative_to(ROOT))))
        print(f'BALANCE_STAGE {name} {status}',flush=True)
        if before != fingerprints(): break
    current=snapshot(out, {s['name'] for s in stages if s['status']=='ok'})
    current['override_sha256']=overlay_hash
    (out/'snapshot.json').write_text(json.dumps(current,ensure_ascii=False,indent=2)+'\n')
    untouched=before==fingerprints()
    if overlay:
        untouched = untouched and overlay_hash==hashlib.sha256(Path(overlay).read_bytes()).hexdigest()
    summary(out,current,read(args.baseline),stages,time.monotonic()-started,untouched)
    (out/'run.json').write_text(json.dumps(dict(stages=stages,source_unchanged=untouched,override_sha256=overlay_hash,elapsed_s=time.monotonic()-started),indent=2)+'\n')
    return 0 if untouched and len(stages)==4 and all(s['status']=='ok' for s in stages) else 1

if __name__=='__main__': raise SystemExit(main())

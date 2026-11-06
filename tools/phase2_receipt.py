#!/usr/bin/env python3
"""Record source identity around one explicitly invoked Phase 2 measurement."""
from pathlib import Path
import argparse,hashlib,json,os,subprocess,time
ROOT=Path(__file__).resolve().parents[1]
PROFILE_UNLOADED_TOOLS={'tools/craft_target.py','tools/craft_target.gd','tools/balance_trace_combat.gd'}

def identity(scope='all'):
    out={}
    for folder,suffixes in [('data',{'.json'}),('scripts',{'.gd'}),('rules/python',{'.py'}),('tools',{'.gd','.py','.sh'})]:
        for p in sorted((ROOT/folder).rglob('*')):
            if p.is_file() and p.suffix in suffixes and '__pycache__' not in p.parts:
                key=p.relative_to(ROOT).as_posix()
                if scope=='profiles' and key in PROFILE_UNLOADED_TOOLS:continue
                out[key]=hashlib.sha256(p.read_bytes()).hexdigest()
    return out

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--out',required=True);ap.add_argument('--scope',choices=('all','profiles'),default='all',help='profiles excludes only the three crafting measurement files never imported by campaign bots');ap.add_argument('command',nargs=argparse.REMAINDER);a=ap.parse_args()
    p=Path(a.out).resolve()
    if not p.is_relative_to(ROOT/'tests/artifacts'):ap.error('receipt must stay in tests/artifacts')
    p.parent.mkdir(parents=True,exist_ok=True)
    cmd=a.command[1:] if a.command[:1]==['--'] else a.command
    if not cmd:ap.error('command required')
    before=identity(a.scope);start=time.time()
    overlay=os.environ.get('RUNECRAFT_BALANCE_OVERRIDE','')
    receipt={'command':cmd,'started_unix':start,'source_scope':a.scope,'excluded_unloaded_sources':sorted(PROFILE_UNLOADED_TOOLS) if a.scope=='profiles' else [],'source_before':before,'override':overlay,'override_sha256':hashlib.sha256(Path(overlay).read_bytes()).hexdigest() if overlay else None,'complete':False}
    p.write_text(json.dumps(receipt,indent=2)+'\n')
    run=subprocess.run(cmd,cwd=ROOT)
    after=identity(a.scope)
    receipt.update({'complete':True,'rc':run.returncode,'seconds':time.time()-start,'source_unchanged':before==after,'changed_during_run':sorted(k for k in before.keys()|after.keys() if before.get(k)!=after.get(k))})
    p.write_text(json.dumps(receipt,indent=2)+'\n')
    return run.returncode or (0 if before==after else 2)
if __name__=='__main__':raise SystemExit(main())

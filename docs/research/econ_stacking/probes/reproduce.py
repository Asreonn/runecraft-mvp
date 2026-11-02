#!/usr/bin/env python3
"""Run the complete measurement without touching tracked source files."""
import argparse, hashlib, json, pathlib, re, subprocess, sys, time
sys.dont_write_bytecode = True
from run_all import ROOT, REPO, RESULTS, environment
EXPECTED='5065a12c7e3afd63c90af3e1e395711dc87101c0'
def integrity():
    head=subprocess.check_output(['git','-C',str(REPO),'rev-parse','HEAD'],text=True).strip()
    assert head==EXPECTED, head
    diff=subprocess.check_output(['git','-C',str(REPO),'diff','HEAD','--name-only'],text=True)
    assert not diff, 'Tracked files changed: '+diff
    files=subprocess.check_output(['git','-C',str(REPO),'ls-files','-z']).decode().split('\0')
    hashes={p:hashlib.sha256((REPO/p).read_bytes()).hexdigest() for p in files if p and (REPO/p).is_file()}
    return {'commit':head,'tracked_diff':diff,'tracked_sha256':hashes,
      'status':subprocess.check_output(['git','-C',str(REPO),'status','--short'],text=True),
      'note':'Godot generated untracked import metadata/UID sidecars. No tracked source, spec or game rule was changed.'}
def run_engine(label,args,completion):
    start=time.time()
    cmd=['godot','--headless','--fixed-fps','60','--path',str(REPO),'--log-file',str(RESULTS/'logs'/f'{label}.engine.log')]+args
    proc=subprocess.run(cmd,env=environment(),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=240)
    (RESULTS/'logs'/f'{label}.log').write_text(proc.stdout)
    errors=[s for s in proc.stdout.splitlines() if re.search(r'SCRIPT ERROR:|Parse Error:|^ERROR:',s)]
    allowed=r'ERROR: (Pages in use exist at exit in PagedAllocator: .*|[0-9]+ RID allocations .*were leaked at exit\.|Lambda capture at index [0-9]+ was freed\. Passed "null" instead\.)'
    unexpected=[s for s in errors if not re.fullmatch(allowed,s)]
    info={'command':cmd,'returncode':proc.returncode,'wall_seconds':time.time()-start,'completed':completion in proc.stdout,'unexpected_errors':unexpected,'all_errors':errors}
    (RESULTS/'logs'/f'{label}.execution.json').write_text(json.dumps(info,indent=2)+'\n')
    assert not proc.returncode and info['completed'] and not unexpected, info
    print(label,'completed',round(info['wall_seconds'],2),'s',flush=True)
def main():
    p=argparse.ArgumentParser()
    p.add_argument('--jobs',type=int,default=3)
    p.add_argument('--only',choices=['all','components','integrity'],default='all')
    p.add_argument('--force',action='store_true')
    a=p.parse_args()
    RESULTS.mkdir(exist_ok=True);(RESULTS/'logs').mkdir(exist_ok=True)
    before=integrity()
    if a.only=='all':
        cmd=[sys.executable,str(ROOT/'probes/run_all.py'),'--jobs',str(a.jobs)]
        if a.force: cmd.append('--force')
        subprocess.run(cmd,check=True,env=environment())
    if a.only in ['all','components']:
        for label in ['micro','extra','density']:
            run_engine(label,['--script',str(ROOT/'probes'/f'{label}.gd'),'--','--seed','3'],label.upper()+'_DONE')
        run_engine('builtin_mana3',['--','--econ','mana3','--front','--seed','3','--waves','8'],'ECON mana3 wave=8')
        for label,cmd in [('python_tests',[sys.executable,str(REPO/'rules/python/test_mechanics.py')]),('second_opinion',[sys.executable,str(ROOT/'probes/second_opinion.py')])]:
            proc=subprocess.run(cmd,env=environment(),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=120)
            (RESULTS/'logs'/f'{label}.log').write_text(proc.stdout)
            assert proc.returncode==0,proc.stdout
    after=integrity()
    assert before['tracked_sha256']==after['tracked_sha256']
    (RESULTS/'source_integrity.json').write_text(json.dumps(after,indent=2)+'\n')
    print('Tracked source integrity verified',len(after['tracked_sha256']),'files',flush=True)
if __name__=='__main__': main()

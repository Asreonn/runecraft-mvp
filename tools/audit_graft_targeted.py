#!/usr/bin/env python3
"""Audit repo_base -> repo, excluding requested generated data; write unified diff without Git."""
import difflib
import hashlib
import json
from pathlib import Path

WORK=Path(__file__).resolve().parents[2]

def files(root):
    found={}
    for p in root.rglob('*'):
        r=p.relative_to(root)
        if not p.is_file() or '.godot' in r.parts or '__pycache__' in r.parts or r.suffix=='.uid' or r.parts[:2]==('tests','artifacts'):
            continue
        found[str(r)]=p
    return found

def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest() if p else None

def main():
    before,after=files(WORK/'repo_base'),files(WORK/'repo')
    changed=[];diff=[]
    for key in sorted(set(before)|set(after)):
        b,a=before.get(key),after.get(key)
        bh,ah=sha(b),sha(a)
        if bh==ah:continue
        changed.append({'path':key,'before_sha256':bh,'after_sha256':ah})
        try:
            old=b.read_text().splitlines(keepends=True) if b else []
            new=a.read_text().splitlines(keepends=True) if a else []
            diff.extend(difflib.unified_diff(old,new,fromfile='repo_base/'+key,tofile='repo/'+key))
        except UnicodeError:
            diff.append(f'Binary files repo_base/{key} and repo/{key} differ\n')
    protected=[c for c in changed if c['path']!='TODO.md' and not c['path'].startswith('tools/')]
    (WORK/'graft_v4.diff').write_text(''.join(diff))
    result={'compared_before':len(before),'compared_after':len(after),'changed':changed,'runtime_or_data_changes':protected,'game_rules_unchanged':not protected,'diff_sha256':sha(WORK/'graft_v4.diff'),'excluded':['.godot','tests/artifacts','*.uid','__pycache__']}
    (WORK/'runs/source-audit.json').write_text(json.dumps(result,indent=2))
    print(json.dumps({'changed':[r['path'] for r in changed],'game_rules_unchanged':not protected,'diff_lines':len(''.join(diff).splitlines())}))
    return bool(protected)

if __name__=='__main__':raise SystemExit(main())

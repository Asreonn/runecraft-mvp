#!/usr/bin/env python3
"""Task-local scope/hash inventory and text-only unified handoff (no git).

Run from this copy: python3 tools/model_polish_handoff.py. The user-supplied
repo_base sibling is read-only; REPORT.md / model_polish.diff go in the task
folder. Engine caches, bytecode and disposable test logs are not patch inputs.
"""
import difflib
import hashlib
import json
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT.parent/'repo_base'
TASK=ROOT.parent

def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def paths(root):
    excluded={'.godot','__pycache__','.git','.agent-cache'}
    return {str(p.relative_to(root)):p for p in root.rglob('*') if p.is_file() and not excluded.intersection(p.relative_to(root).parts)
            and not str(p.relative_to(root)).startswith('tests/artifacts/')}


def main():
    before=paths(BASE);after=paths(ROOT);changed=[];binary=[];patch=[]
    for rel in sorted(before.keys()|after.keys()):
        a=before.get(rel);b=after.get(rel)
        raw_a=a.read_bytes() if a else b'';raw_b=b.read_bytes() if b else b''
        if raw_a==raw_b:continue
        if rel in ('docs/research/model_polish/scope.json','docs/research/model_polish/binary_changes.md'):continue
        changed.append(rel)
        try:
            if b'\0' in raw_a or b'\0' in raw_b:raise UnicodeDecodeError('utf-8',b'',0,0,'binary')
            ta=raw_a.decode('utf-8');tb=raw_b.decode('utf-8')
        except UnicodeDecodeError:
            binary.append({'path':rel,'before_sha256':digest(a) if a else None,'after_sha256':digest(b) if b else None});continue
        patch.extend(difflib.unified_diff(ta.splitlines(True),tb.splitlines(True),fromfile='a/'+rel,tofile='b/'+rel))
    protected=['production/vox/user/','production/vox/final/','production/approved_models/',
               'production/exports/claude_mvp_v1/','production/exports/claude_runes_v4/','production/exports/claude_terrain_v13/',
               'production/mesh_originals/','data/','rules/','assets/units/tower.glb']
    protected_rows={}
    for prefix in protected:
        rows={rel:digest(path) for rel,path in before.items() if rel==prefix or rel.startswith(prefix)}
        mismatches=[rel for rel,h in rows.items() if rel not in after or digest(after[rel])!=h]
        additions=[rel for rel in after.keys()-before.keys() if rel==prefix or rel.startswith(prefix)]
        protected_rows[prefix]={'files':len(rows),'changed':mismatches,'added':additions}
        if mismatches or additions:raise AssertionError((prefix,mismatches,additions))
    assets=[r for r in changed if r.startswith('assets/')]
    assert assets==['assets/summons/golem.glb','assets/summons/meteor_rock.glb','assets/units/castle.glb'],assets
    images={}
    for p in (ROOT/'docs/research/model_polish').glob('*.png'):
        with Image.open(p) as im:
            assert im.width<=2048 and im.format=='PNG';images[p.name]=list(im.size)
    result={'protected':protected_rows,'changed_files':changed,'binary_changes':binary,'images':images,
            'baseline_files':len(before),'baseline_tree_sha256':hashlib.sha256(''.join(f'{k}\0{digest(before[k])}\n' for k in sorted(before)).encode()).hexdigest(),
            'excluded':'engine caches, Python bytecode, tests/artifacts logs; retained in task copy but not in source patch'}
    out=ROOT/'docs/research/model_polish/scope.json';out.write_text(json.dumps(result,indent=2)+'\n')
    listing=ROOT/'docs/research/model_polish/binary_changes.md'
    listing.write_text('# İkili dosya değişiklikleri\n\nMetin yamasına dahil değildir. Yollar proje köküne göredir; tam SHA-256 değerleri scope.json içindedir.\n\n'+''.join(f'- `{r["path"]}`\n' for r in binary))
    for p in (out,listing):
        rel=str(p.relative_to(ROOT));ta=before[rel].read_text() if rel in before else ''
        patch.extend(difflib.unified_diff(ta.splitlines(True),p.read_text().splitlines(True),fromfile='a/'+rel,tofile='b/'+rel))
    (TASK/'model_polish.diff').write_text(''.join(patch))
    print(json.dumps({'changed_files':len(changed),'binary_files':len(binary),'patch_bytes':(TASK/'model_polish.diff').stat().st_size,'images':len(images),'protected_files':sum(v['files'] for v in protected_rows.values())}))

if __name__=='__main__':main()

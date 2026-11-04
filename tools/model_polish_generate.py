#!/usr/bin/env python3
"""Reproduce the reviewed polish fixes; never overwrite historical exports.

1) python3 tools/model_polish_generate.py generate
2) Run optimize_meshes.gd headless under the shared lock, one batch at a time:
   -- --source-root res://production/exports/claude_mvp_v3/raw
      --out-root res://production/exports/claude_mvp_v3/optimized --best-cover
   (repeat for claude_runes_v8)
3) python3 tools/model_polish_generate.py publish

Generation uses the existing VOX/GLB pipeline. Publication verifies occupancy,
bounds and the complete surface-colour map against the new VOX, and requires
triangle counts not to grow versus the currently shipped model. Production
sources/old exports/mesh_originals remain untouched. No approval is implied.
"""
import argparse
import json
from pathlib import Path
import shutil
import sys
import numpy as np
from model_audit import ROOT,glb,mesh_faces,source_volume,exposed,sha
sys.path.insert(0,str(ROOT/'production/units/pipeline'))
import mvp_kit as U
sys.path.insert(0,str(ROOT/'production/runes/pipeline'))
import template_kit as K
import vfx_kit as F
sys.path.insert(0,str(ROOT/'production/tools/export'))
from vox_to_glb import convert
from voxcore.vox_io import write_vox,Scene,Instance,bottom_translation

BATCHES=[('claude_mvp_v3','units/castle.glb',U.castle,U.palette,
          ['production/units/pipeline/mvp_kit.py']),
         ('claude_runes_v8','summons/golem.glb',lambda:K.crop(F.golem()),lambda:K.palette('golem',5),
          ['production/runes/pipeline/vfx_kit.py','production/runes/pipeline/template_kit.py']),
         ('claude_runes_v8','summons/meteor_rock.glb',lambda:K.crop(F.meteor_rock()),lambda:K.palette('meteor',5),
          ['production/runes/pipeline/vfx_kit.py','production/runes/pipeline/template_kit.py'])]


def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('stage',choices=['generate','publish']);ap.add_argument('--only',help='comma-separated runtime paths');a=ap.parse_args();manifest={};created=set();pending=[]
    manifest_path=ROOT/'production/exports/model_polish_manifest.json'
    if a.stage=='publish' and manifest_path.exists():manifest=json.loads(manifest_path.read_text())
    for version,rel,build,palette,generators in BATCHES:
        if a.only and rel not in a.only.split(','):continue
        folder=ROOT/'production/exports'/version
        src=folder/'sources'/Path(rel).with_suffix('.vox')
        raw=folder/'raw'/rel;optimized=folder/'optimized'/rel;receipt=folder/(Path(rel).stem+'.provenance.json') if rel.startswith('summons/') else folder/'provenance.json'
        if a.stage=='generate':
            if folder not in created:
                if folder.exists():raise FileExistsError(f'bump version: {folder}')
                created.add(folder)
            v=build();scene=Scene(models=[v],instances=[Instance(0,bottom_translation(v.shape),name=Path(rel).stem)],
                                 palette=palette(),notes=['model polish candidate; no user approval implied'])
            src.parent.mkdir(parents=True,exist_ok=True);write_vox(src,scene)
            convert(src,raw,'prop')
            data={'approval_status':'candidate','runtime_path':'assets/'+rel,
                  'source':str(src.relative_to(ROOT)),'source_sha256':sha(src),
                  'generators':{p:sha(ROOT/p) for p in generators},
                  'optimizer_sha256':sha(ROOT/'tools/optimize_meshes.gd'),
                  'scale_sha256':sha(ROOT/'production/specs/voxel_scale.json'),
                  'raw':str(raw.relative_to(ROOT)),'raw_sha256':sha(raw),
                  'previous_runtime_sha256':sha(ROOT/'assets'/rel),
                  'previous_triangles':sum(len(p[2]) for p in glb(ROOT/'assets'/rel))}
        else:
            data=json.loads(receipt.read_text())
            if data.get('optimizer_sha256',sha(ROOT/'tools/optimize_meshes.gd'))!=sha(ROOT/'tools/optimize_meshes.gd'):raise ValueError('optimizer drift')
            if sha(src)!=data['source_sha256'] or sha(raw)!=data['raw_sha256']:raise ValueError('source/export drift')
            if any(sha(ROOT/p)!=h for p,h in data['generators'].items()):raise ValueError('generator drift')
            if sha(ROOT/'assets'/rel)!=data['previous_runtime_sha256']:raise ValueError('runtime changed since generation')
            fs,bad,tris,lo,hi=mesh_faces(glb(optimized));v,pal,_=source_volume(src);expected=exposed(v,pal)
            if any(bad.values()) or fs.keys()!=expected.keys() or any(max(abs(np.array(fs[k])-expected[k]))>1 for k in fs):
                raise ValueError('optimized surfaces differ from new source')
            before=np.concatenate([p[0] for p in glb(ROOT/'assets'/rel)])
            if not np.allclose(lo,before.min(0),atol=1e-5) or not np.allclose(hi,before.max(0),atol=1e-5):raise ValueError('bounds changed')
            if tris>data['previous_triangles']:raise ValueError(f'triangle growth: {tris} > {data["previous_triangles"]}')
            data.update(optimized=str(optimized.relative_to(ROOT)),optimized_sha256=sha(optimized),triangles=tris,
                        meshing='optimize_meshes.gd --best-cover; exact best of eight rectangle scans; one vertex-colour surface')
            pending.append((optimized,ROOT/'assets'/rel,receipt,data))
            manifest[rel]={'source':str(src.relative_to(ROOT)),'receipt':str(receipt.relative_to(ROOT))}
        if a.stage=='generate':receipt.write_text(json.dumps(data,indent=2)+'\n')
        print(version,a.stage)
    for source,destination,receipt,data in pending:
        shutil.copyfile(source,destination)
        receipt.write_text(json.dumps(data,indent=2)+'\n')
    if a.stage=='publish':(ROOT/'production/exports/model_polish_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')

if __name__=='__main__':main()

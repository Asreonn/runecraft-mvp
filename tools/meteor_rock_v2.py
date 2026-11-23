#!/usr/bin/env python3
"""Versioned rock-only derivative of the receipt-linked meteor; no historical writes.

generate -> locked headless optimize_meshes.gd -> publish. The original generator
is executed with only its tail operation disabled, restoring stone under the tail.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import sys
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'production/runes/pipeline'))
import vfx_kit as F
import template_kit as K
from voxcore.vox_io import read_vox, write_vox
sys.path.insert(0, str(ROOT / 'production/tools/export'))
from vox_to_glb import convert
sys.path.insert(0, str(ROOT / 'tools'))
from model_audit import glb, mesh_faces, source_volume, exposed
from model_polish_preview import render, sheet

BATCH = ROOT / 'production/exports/meteor_rock_v2'
OLD = ROOT / 'production/exports/claude_runes_v8/sources/summons/meteor_rock.vox'
NEW = BATCH / 'sources/summons/meteor_rock_v2.vox'
RAW = BATCH / 'raw/summons/meteor_rock_v2.glb'
OPT = BATCH / 'optimized/summons/meteor_rock_v2.glb'
RUNTIME = ROOT / 'assets/summons/meteor_rock_v2.glb'
RECEIPT = BATCH / 'provenance.json'


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('stage', choices=['generate', 'publish', 'verify'])
    a = ap.parse_args()
    if a.stage == 'generate':
        if BATCH.exists() or RUNTIME.exists():
            raise FileExistsError('Choose a new version; never overwrite a batch')
        old = read_vox(OLD)['models'][0]
        assert np.array_equal(old, K.crop(F.meteor_rock())), 'Historical source drift'
        tail = F.trail
        try:
            F.trail = lambda volume, cubes: None
            rock = K.crop(F.meteor_rock())
        finally:
            F.trail = tail
        assert rock.shape == (12, 12, 12)
        assert set(np.unique(rock)) <= {0, F.CB, F.CT, F.CD, F.GEM}
        NEW.parent.mkdir(parents=True)
        write_vox(NEW, K.scene(rock, 'meteor_rock_v2', K.palette('meteor', 5),
                              'M01 rock-only derivative; candidate, no visual approval'))
        convert(NEW, RAW, 'prop')
        export_receipt = RAW.with_suffix('.export.json')
        exported = json.loads(export_receipt.read_text())
        for key in ['source', 'output']:
            exported[key] = str(Path(exported[key]).relative_to(ROOT))
        export_receipt.write_text(json.dumps(exported, indent=2) + '\n')
        data = {'approval_status': 'candidate; Claude GPU and user visual review pending',
                'source_parent': str(OLD.relative_to(ROOT)), 'parent_sha256': sha(OLD),
                'previous_runtime_sha256': sha(ROOT/'assets/summons/meteor_rock.glb'),
                'source': str(NEW.relative_to(ROOT)), 'source_sha256': sha(NEW),
                'generator': str(Path(__file__).relative_to(ROOT)), 'generator_sha256': sha(Path(__file__)),
                'upstream': {str(p.relative_to(ROOT)): sha(p) for p in [
                    ROOT/'production/runes/pipeline/vfx_kit.py', ROOT/'production/runes/pipeline/template_kit.py',
                    ROOT/'production/specs/voxel_scale.json', ROOT/'tools/optimize_meshes.gd']},
                'operation': 'Execute unchanged meteor_rock generator with trail() disabled; recover covered stone, keep cracks/palette/0.04 voxel size. Bottom-centre pivot recomputed for rock alone.',
                'before_voxels': int(np.count_nonzero(old)), 'after_voxels': int(np.count_nonzero(rock)),
                'rock_bounds_voxels': [12, 12, 12], 'raw_sha256': sha(RAW)}
        RECEIPT.write_text(json.dumps(data, indent=2) + '\n')
        entries = [(f'{tag} / yaw {yaw}', render(v, K.palette('meteor', 5), yaw, 240, scale=9))
                   for yaw in [45, 135, 225, 315] for tag, v in [('before', old), ('rock only', rock)]]
        sheet(entries, 4, ROOT/'docs/research/meteor_graft/rock-before-after.png', cell=260)
        print('GENERATED', NEW.relative_to(ROOT))
        return
    data = json.loads(RECEIPT.read_text())
    assert sha(Path(__file__)) == data['generator_sha256']
    assert sha(OLD) == data['parent_sha256']
    assert sha(NEW) == data['source_sha256'] and sha(RAW) == data['raw_sha256']
    assert all(sha(ROOT/p) == h for p, h in data['upstream'].items())
    assert sha(ROOT/'assets/summons/meteor_rock.glb') == data['previous_runtime_sha256']
    faces, bad, triangles, lo, hi = mesh_faces(glb(OPT))
    v, pal, _ = source_volume(NEW)
    expected = exposed(v, pal)
    assert not any(bad.values()), bad
    assert faces.keys() == expected.keys()
    assert all(max(abs(np.array(faces[k])-expected[k])) <= 1 for k in faces)
    assert np.allclose(hi-lo, [.48, .48, .48], atol=1e-6)
    if a.stage == 'publish':
        if RUNTIME.exists(): raise FileExistsError('Versioned runtime already exists')
        shutil.copyfile(OPT, RUNTIME)
        data.update(runtime=str(RUNTIME.relative_to(ROOT)), runtime_sha256=sha(RUNTIME),
                    optimized=str(OPT.relative_to(ROOT)), optimized_sha256=sha(OPT), triangles=triangles,
                    exact_surface_color_check=True, bounds_world=(hi-lo).tolist())
        RECEIPT.write_text(json.dumps(data, indent=2) + '\n')
    else:
        assert sha(RUNTIME) == data['runtime_sha256']
    print('VERIFIED', triangles, 'triangles; rock surface colours and voxel scale exact')


if __name__ == '__main__':
    main()

#!/usr/bin/env python3
"""Integration tests retain asymmetric fixtures under production/validation/."""
from pathlib import Path
import hashlib
import json
import struct
import sys
from contextlib import contextmanager
from datetime import datetime, timezone
import unittest
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'export'))
from vox_to_glb import convert
from validate_glb import validate
from vox_scene import read_scene, rotation, apply

ROOT = Path(__file__).resolve().parents[3]


@contextmanager
def fixture_directory(label):
    stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    folder = ROOT/'production/validation'/f'{stamp}-{label}'
    folder.mkdir(parents=True,exist_ok=False)
    yield folder


def chunk(name,data):
    return name+struct.pack('<II',len(data),0)+data


def model(dims,points):
    return chunk(b'SIZE',struct.pack('<III',*dims))+chunk(b'XYZI',struct.pack('<I',len(points))+b''.join(bytes(p) for p in points))


def fixture(path,models):
    content = b''.join(model(*m) for m in models)
    content += chunk(b'RGBA',bytes((128,64,32,255))*256)
    path.write_bytes(b'VOX '+struct.pack('<I',200)+chunk(b'MAIN',b'')[:8]+struct.pack('<I',len(content))+content)


class ExportTests(unittest.TestCase):
    def test_asymmetric_orientation_and_culling(self):
        with fixture_directory(self._testMethodName) as folder:
            src,dest = Path(folder)/'shape.vox',Path(folder)/'shape.glb'
            # Two touching cubes along source +Y must extend along Godot -Z.
            fixture(src,[((2,3,4),[(0,0,0,1),(0,1,0,1)])])
            before = src.read_bytes();result = convert(src,dest)
            checked = validate(dest)
            self.assertEqual(result['exposed_voxel_faces'],10)
            self.assertEqual(checked['triangles'],20)
            self.assertEqual(result['world_min'],[-.02,0,-.04])
            self.assertEqual(result['world_max'],[.02,.04,.04])
            self.assertEqual(src.read_bytes(),before)
            with self.assertRaises(FileExistsError):convert(src,dest)

    def test_terrain_surface_pivot(self):
        with fixture_directory(self._testMethodName) as folder:
            src,dest = Path(folder)/'terrain-fixture.vox',Path(folder)/'terrain-fixture.glb'
            fixture(src,[((50,50,4),[(0,0,0,1),(49,49,3,1)])])
            result = convert(src,dest,'terrain');validate(dest)
            self.assertEqual(result['world_min'],[-1,-.16,-1])
            self.assertEqual(result['world_max'],[1,0,1])

    def test_ambiguous_models_and_invalid_files_rejected(self):
        with fixture_directory(self._testMethodName) as folder:
            src,dest = Path(folder)/'bad.vox',Path(folder)/'bad.glb'
            fixture(src,[((1,1,1),[(0,0,0,1)])]*2)
            with self.assertRaisesRegex(ValueError,'ambiguous'):convert(src,dest)
            src.write_bytes(src.read_bytes()[:-1])
            with self.assertRaises(ValueError):read_scene(src)
            self.assertFalse(dest.exists())

    def test_outputs_cannot_escape_project_or_enter_protected_sources(self):
        src = ROOT/'production/vox/final/standartTower.vox'
        with self.assertRaisesRegex(ValueError,'project root'):
            convert(src,ROOT.parent/'outside-project.glb')
        with self.assertRaisesRegex(ValueError,'user sources or approved assets'):
            convert(src,ROOT/'production/vox/user/forbidden.glb')

    def test_rotation_encoding(self):
        self.assertEqual(apply(rotation(4),(1,2,3)),(1,2,3))
        self.assertEqual(apply(rotation(1 | (2<<2) | (1<<5) | (1<<6)),(1,2,3)),(2,-3,-1))

    def test_selected_scene_and_deterministic_export(self):
        src = ROOT/'production/vox/final/standartTower.vox'
        scene = read_scene(src)
        self.assertEqual([len(m['voxels']) for m in scene['models']],[24676,0])
        with fixture_directory(self._testMethodName) as folder:
            result = convert(src,Path(folder)/'tower.glb')
            self.assertEqual(result['mesh_count'],1)
            self.assertEqual(result['empty_or_hidden_nodes'],1)
            self.assertEqual(result['world_min'],[-.8,0,-.8])
            self.assertEqual(result['world_max'],[.8,1.6,.8])
            self.assertEqual(result['sha256'],hashlib.sha256((ROOT/'production/approved_models/standartTower.glb').read_bytes()).hexdigest())
            self.assertEqual(validate(Path(folder)/'tower.glb')['vertices'],result['vertices'])


if __name__ == '__main__':unittest.main(verbosity=2)

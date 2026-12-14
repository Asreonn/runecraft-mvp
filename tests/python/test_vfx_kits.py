"""V4 replaces asset recipes with shared, opaque solid geometry."""
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


class Facets(unittest.TestCase):
    def test_ability_catalogue(self):
        spec = json.loads((ROOT / 'data/rune_mechanics_v1.json').read_text())
        coverage = json.loads((ROOT / 'data/vfx_coverage_v1.json').read_text())
        self.assertEqual(set(coverage['abilities']), {a['id'] for r in spec['runes'].values() for a in r['abilities']})
        self.assertTrue(set(spec['statuses']) <= set(coverage['statuses']))

    def test_solid_paths(self):
        for file in ['scripts/vfx/vfx_kit.gd', 'scripts/vfx/facets.gd', 'scripts/vfx/enemy_fx.gd',
                     'scripts/vfx/vfx_monitor.gd', 'scripts/vfx/vfx_waves.gd']:
            code = (ROOT / file).read_text()
            for forbidden in ('Sprite3D', 'QuadMesh', 'flipbook', 'assets/vfx/', 'GPUParticles3D', 'OmniLight3D'):
                self.assertNotIn(forbidden, code, file)

    def test_no_screen_sampling_or_transparency(self):
        for shader in ['facets', 'inlay']:
            code = (ROOT / f'shaders/vfx/{shader}.gdshader').read_text()
            for forbidden in ('hint_screen_texture', 'ALPHA', 'sampler2D', 'TIME'):
                self.assertNotIn(forbidden, code)


if __name__ == '__main__':
    unittest.main()

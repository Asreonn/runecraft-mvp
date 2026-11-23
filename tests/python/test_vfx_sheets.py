"""Evidence pages must retain every indexed age, full frame and camera."""
import json
from pathlib import Path
import runpy
import tempfile
import unittest
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHEETS = runpy.run_path(str(ROOT / 'tools/agents/vfx_critic/make_sheets.py'))


class VfxSheetsTest(unittest.TestCase):
    def setUp(self):
        artifact = ROOT / 'tests/artifacts/vfx_stage/round_4/sheet_fixtures'
        artifact.mkdir(parents=True, exist_ok=True)
        self.tmp = tempfile.TemporaryDirectory(dir=artifact)
        self.root = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def fixture(self, count=37):
        group = self.root / 'projectile'
        group.mkdir()
        shots = []
        for i in range(count):
            name = f'shot_{i:03d}.png'
            image = Image.new('RGB', (192, 108), (120, 20, 30))
            image.putpixel((0, 0), (0, 255, 0))
            image.save(group / name)
            shots.append(dict(file=name, group='projectile', name=f'fire {i}',
                              age=.143 + i * .017, camera='game' if i % 2 else 'close'))
        (group / 'index.json').write_text(json.dumps(dict(shots=shots)))
        return shots

    def test_every_age_and_camera_survives_pagination(self):
        shots = self.fixture()
        out = self.root / 'sheets'
        manifest = SHEETS['make_sheets'](self.root, out)
        self.assertEqual(len(manifest), 37)
        self.assertEqual(len(list(out.glob('*.jpg'))), 4)
        self.assertEqual({s['age'] for s in shots}, {s['age'] for s in manifest})
        self.assertEqual({s['camera'] for s in manifest}, {'game', 'close'})
        self.assertEqual(len({s['source'] for s in manifest}), 37)

    def test_nested_duplicate_index_never_duplicates_exact_file(self):
        self.fixture(1)
        # A root aggregate refers to the same shot as the per-group index.
        (self.root / 'index.json').write_text(json.dumps(dict(shots=[dict(
            file='projectile/shot_000.png', group='projectile', name='fire', age=.143)])))
        self.assertEqual(len(SHEETS['collect_shots'](self.root)), 1)

    def test_missing_frame_fails_instead_of_silent_coverage_loss(self):
        self.fixture(1)
        (self.root / 'projectile/shot_000.png').unlink()
        with self.assertRaises(FileNotFoundError):
            SHEETS['collect_shots'](self.root)

    def test_no_index_is_not_a_pass(self):
        with self.assertRaises(ValueError):
            SHEETS['make_sheets'](self.root, self.root / 'out')

    def test_screen_effect_uses_entire_frame(self):
        self.fixture(1)
        # Four quadrants persist; a centre crop would remove corner colours.
        path = self.root / 'projectile/shot_000.png'
        img = Image.new('RGB', (1920, 1080), (0, 0, 0))
        img.paste((255, 0, 0), (0, 0, 300, 300))
        img.paste((0, 255, 0), (1620, 780, 1920, 1080))
        img.save(path)
        out = self.root / 'sheets'
        SHEETS['make_sheets'](self.root, out)
        sheet = Image.open(next(out.glob('*.jpg')))
        self.assertGreater(sheet.getpixel((10, 10))[0], 230)
        self.assertGreater(sheet.getpixel((630, 350))[1], 230)


if __name__ == '__main__':
    unittest.main()

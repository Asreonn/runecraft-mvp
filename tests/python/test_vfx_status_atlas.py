"""Every authored active status frame has nonempty cropped coverage; no blank loop tail."""
import json
from pathlib import Path
import runpy
import unittest
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]
AUTHOR = runpy.run_path(str(ROOT / 'tools/vfx_packs/status_recipes.py'))

class StatusAtlasTest(unittest.TestCase):
    def test_authoring_matches_runtime(self):
        runtime = json.loads((ROOT / 'data/vfx_styles_v1.json').read_text())['statuses']
        for status, row in AUTHOR['recipes']().items():
            if row: self.assertEqual(row['loop'], runtime[status]['loop'])

    def test_every_active_frame_is_occupied(self):
        books = AUTHOR['BOOKS']
        for status, row in AUTHOR['recipes']().items():
            for card in row.get('loop', {}).get('cards', []):
                with self.subTest(status=status, texture=card['tex']):
                    image = Image.open(ROOT / 'assets/vfx/flipbooks' / (card['tex'] + '.png')).getchannel('A')
                    gx, gy = books[card['tex']]['grid']; w, h = image.width // gx, image.height // gy
                    x,y,cw,ch = card['crop']
                    for i in range(card['first'], card['last'] + 1):
                        frame = image.crop((i%gx*w+round(x*w), i//gx*h+round(y*h), i%gx*w+round((x+cw)*w), i//gx*h+round((y+ch)*h)))
                        count = sum(v > 107 for v in frame.get_flattened_data())
                        self.assertGreater(count / (frame.width * frame.height), .01, (status, i))

if __name__ == '__main__': unittest.main()

import json
import shutil
import subprocess
import unittest
import xml.etree.ElementTree as ET
from io import BytesIO
from pathlib import Path

from PIL import Image

from ..core.cache import digest
from ..core.errors import FACTORY, ROOT, read_json, write_json
from ..exporters import nine_slice
from ..renderer.resvg import Resvg
from ..renderer.svg import FontBook, SVG
from .test_core import Fixture

CLI = ROOT / "tools/factory2d"
FRAME = "primitive.frame.sample"


def run_cli(*args, input=None):
    return subprocess.run([str(CLI), *args], text=True, input=input, capture_output=True, timeout=30)


@unittest.skipUnless(shutil.which("resvg"), "resvg unavailable")
class RenderTests(Fixture):
    def setUp(self):
        super().setUp()
        self.fonts = FontBook()
        self.fonts.refresh()
        self.runner = Resvg(self.fonts.directory, 2)

    def draw(self, layers):
        spec = {"id": "icon.test.paint", "size": {"w": 120, "h": 96}, "layers": layers}
        svg = SVG(self.fonts)
        data = svg.compile(spec)
        png = self.runner.render(data).png
        self.assertEqual(data, SVG(self.fonts).compile(spec))
        self.assertEqual(png, self.runner.render(data).png)
        tree = ET.fromstring(data)
        ids = [node.attrib["id"] for node in tree.iter() if "id" in node.attrib]
        self.assertEqual(len(ids), len(set(ids)))
        return Image.open(BytesIO(png)).convert("RGBA"), svg, data

    def test_geometry_compound_paths_and_group_clip(self):
        img, _, _ = self.draw([
            {"type": "rect", "w": 20, "h": 18, "corner": [4, {"chamfer": 4}, 1, 0], "fill": "#FFFFFF"},
            {"type": "polygon", "points": [[24, 0], [40, 0], [32, 16]], "fill": "#FFFFFF"},
            {"type": "regular_polygon", "cx": 53, "cy": 9, "r": 8, "n": 6, "fill": "#FFFFFF"},
            {"type": "circle", "cx": 71, "cy": 9, "r": 8, "fill": "#FFFFFF"},
            {"type": "ellipse", "cx": 89, "cy": 9, "rx": 8, "ry": 4, "fill": "#FFFFFF"},
            {"type": "arc", "cx": 108, "cy": 9, "r": 8, "start": 0, "end": 360,
             "stroke": {"width": 2, "color": "#FFFFFF"}},
            {"type": "line", "x1": 0, "x2": 20, "y1": 25, "y2": 25,
             "stroke": {"width": 2, "color": "#FFFFFF"}},
            {"type": "polyline", "points": [[24, 27], [30, 22], [40, 27]],
             "stroke": {"width": 2, "color": "#FFFFFF", "join": "round", "dash": [2, 1]}},
            {"type": "path", "d": "M45 20 H61 V38 H45 Z", "fill": "#FFFFFF"},
            {"type": "compound_path", "paths": ["M65 20 H94 V40 H65 Z", "M73 25 H86 V35 H73 Z"],
             "fill": "#FFFFFF"},
            {"type": "group", "transform": {"translate": [8, 55], "rotate": 0, "scale": [2, 1]}, "opacity": 0.5,
             "clip": {"type": "group", "transform": {"translate": [1, 0]}, "layers": [
                 {"type": "rect", "w": 5, "h": 8}]},
             "mask": {"type": "group", "layers": [{"type": "rect", "w": 9, "h": 8}]},
             "layers": [{"type": "rect", "w": 15, "h": 8, "fill": "#FFFFFF"}]},
            {"type": "repeat", "count": 3, "step": [12, 0], "mirror": "x",
             "transform": {"translate": [8, 75]}, "layer": {"type": "rect", "w": 3, "h": 6, "fill": "#FFFFFF"}},
        ])
        for xy in ((5, 5), (32, 6), (53, 9), (71, 9), (89, 9), (108, 16), (6, 25),
                   (53, 30), (68, 30), (9, 77), (18, 77), (33, 77)):
            with self.subTest(xy=xy):
                self.assertGreater(img.getpixel(xy)[3], 0)
        for xy in ((0, 0), (80, 30), (26, 58), (21, 77)):
            self.assertEqual(img.getpixel(xy)[3], 0)
        self.assertLess(img.getpixel((12, 58))[3], 255)
        self.assertGreater(img.getpixel((12, 58))[3], 0)

    def test_gradients_stroke_alignment_bevel_shadows_and_borders(self):
        stops = [{"position": 0, "color": "#FF0000"}, {"position": 1, "color": "#0000FF"}]
        base = {"type": "rect", "w": 20, "h": 20, "y": 8}
        shadow = {"color": "#00FF00", "offsetX": 6, "offsetY": 0, "spread": 1, "blur": 0}
        img, _, svg = self.draw([
            base | {"x": 5, "fill": {"type": "linear", "from": [0, 0], "to": [1, 0], "stops": stops},
                    "stroke": {"color": "#FFFFFF", "width": 2, "align": "inside"}},
            base | {"x": 40, "fill": {"type": "radial", "stops": stops},
                    "stroke": {"color": "#FFFFFF", "width": 2, "align": "outside"}},
            base | {"x": 74, "fill": "#808080", "bevel": {"width": 3, "light": "#FFFFFF", "dark": "#202020"},
                    "shadow": shadow},
            base | {"x": 5, "y": 44, "fill": "#303030",
                    "border": {"color": "#FFFFFF", "width": 3, "style": "double"}},
            base | {"x": 40, "y": 44, "fill": "#303030",
                    "double_border": {"outer": {"color": "#FFFFFF", "width": 1},
                                      "inner": {"color": "#FF0000", "width": 1}, "gap": 2}},
            base | {"x": 74, "y": 44, "fill": "#303030", "inset": {"color": "#00FFFF", "width": 2}},
            base | {"x": 100, "y": 44, "fill": "#808080",
                    "inner_shadow": shadow | {"color": "#000000", "offsetX": 2, "spread": 0}},
        ])
        self.assertIn(b"<feComposite", svg)
        self.assertEqual(img.getpixel((4, 17))[3], 0)
        self.assertEqual(img.getpixel((5, 17))[:3], (255, 255, 255))
        self.assertGreater(img.getpixel((9, 18))[0], img.getpixel((9, 18))[2])
        self.assertGreater(img.getpixel((21, 18))[2], img.getpixel((21, 18))[0])
        self.assertEqual(img.getpixel((38, 18))[:3], (255, 255, 255))
        self.assertGreater(img.getpixel((50, 18))[0], img.getpixel((50, 18))[2])
        self.assertGreater(img.getpixel((78, 8))[0], img.getpixel((91, 26))[0])
        self.assertEqual(img.getpixel((97, 18))[:3], (0, 255, 0))
        self.assertEqual(img.getpixel((100, 54))[:3], (0, 0, 0))
        self.assertEqual(img.getpixel((103, 54))[:3], (128, 128, 128))
        self.assertEqual(img.getpixel((5, 53))[:3], (255, 255, 255))
        self.assertEqual(img.getpixel((6, 53))[:3], (48, 48, 48))
        self.assertEqual(img.getpixel((7, 53))[:3], (255, 255, 255))
        self.assertEqual(img.getpixel((43, 53))[:3], (255, 0, 0))
        self.assertEqual(img.getpixel((74, 53))[:3], (48, 48, 48))
        self.assertEqual(img.getpixel((75, 53))[:3], (0, 255, 255))

    def test_images_typography_and_batch(self):
        png = self.folder / "mark.png"
        svg = self.folder / "mark.svg"
        Image.new("RGBA", (2, 2), (255, 0, 0, 255)).save(png)
        svg.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="2" height="2"><rect width="2" height="2" fill="blue"/></svg>')
        img, compiler, data = self.draw([
            {"type": "image", "src": png.relative_to(ROOT).as_posix(), "x": 6, "y": 2, "w": 10, "h": 10},
            {"type": "image", "src": svg.relative_to(ROOT).as_posix(), "x": 20, "y": 2, "w": 10, "h": 10},
            {"type": "text", "fontFamily": "fonts/NotoSans-Regular.ttf", "size": 13, "weight": 400,
             "align": "center", "letterSpacing": 0.5, "text": "A&B <Rune>", "x": 60, "y": 40,
             "fill": "#FFFFFF", "outline": {"width": 1, "color": "#00FF00"}},
        ])
        self.assertEqual(img.getpixel((8, 6)), (255, 0, 0, 255))
        self.assertEqual(img.getpixel((22, 6)), (0, 0, 255, 255))
        self.assertIsNotNone(img.crop((0, 20, 120, 50)).getbbox())
        pixels = img.crop((0, 20, 120, 50)).getcolors(120 * 30)
        self.assertIn((0, 255, 0, 255), {color for _, color in pixels})
        self.assertEqual(len(compiler.used_images), 2)
        self.assertIn("fonts/NotoSans-Regular.ttf", compiler.used_fonts)
        self.assertIn(b"A&amp;B &lt;Rune&gt;", data)
        batch = self.runner.batch([data, data])
        self.assertEqual(batch[0].png, batch[1].png)
        self.assertTrue(all(item.ms > 0 for item in batch))

    def test_nine_slice_corners_pixel_identical_at_three_sizes_and_two_scales(self):
        source = FACTORY / "primitives/frame/sample.json"
        self.put(FRAME, data=read_json(source))
        results = self.service().render(FRAME, scales=(1, 2))
        for job in results["jobs"]:
            scale = job["scale"]
            png = next(Path(path) for path in job["out"] if path.endswith(".png"))
            info = read_json(next(Path(path) for path in job["out"] if path.endswith(".slice.json")))
            tres = next(Path(path) for path in job["out"] if path.endswith(".tres")).read_text()
            self.assertIn(f'texture_margin_left = {8 * scale}.0', tres)
            self.assertIn(f'res://{png.relative_to(ROOT).as_posix()}', tres)
            self.assertEqual(info["min_size"], [20 * scale, 20 * scale])
            with Image.open(png) as original:
                original = original.convert("RGBA")
                for w, h in ((25, 28), (80, 57), (150, 130)):
                    with self.subTest(zoom=scale, width=w, height=h):
                        preview = nine_slice.compose(original, (w * scale, h * scale), info)
                        margin = 8 * scale
                        boxes = lambda image: [(x, y, x + margin, y + margin)
                                                for x in (0, image.width - margin)
                                                for y in (0, image.height - margin)]
                        for original_box, dest_box in zip(boxes(original), boxes(preview)):
                            self.assertEqual(original.crop(original_box).tobytes(), preview.crop(dest_box).tobytes())

    def test_nine_slice_independent_modes_and_render_receipts(self):
        source = read_json(FACTORY / "primitives/frame/sample.json")
        source["stretch"]["center"] = "tile"
        self.put(FRAME, data=source)
        result = self.service().render(FRAME, size=(123, 65))
        outputs = result["out"]
        receipt = read_json(Path(outputs[-1]))
        self.assertEqual(receipt["size"], [123, 65])
        for path in map(Path, outputs[:-1]):
            self.assertEqual(receipt["outputs"][path.name], digest(path.read_bytes()))
        result_png = next(Path(p) for p in outputs if p.endswith(".png") and not p.endswith(".source.png"))
        source_png = next(Path(p) for p in outputs if p.endswith(".source.png"))
        with Image.open(result_png) as image:
            self.assertEqual(image.size, (123, 65))
        with Image.open(source_png) as image:
            self.assertEqual(image.size, (80, 40))
        metadata = read_json(next(Path(p) for p in outputs if p.endswith(".slice.json")))
        self.assertEqual((metadata["center"], metadata["edges"]), ("tile", "stretch"))
        self.assertEqual(result["warnings"][0]["code"], "W_SLICE_NATIVE_MODE")

    def test_independent_slice_modes_change_only_the_named_patches(self):
        image = Image.new("RGBA", (5, 5))
        image.putdata([(x * 50, y * 50, 0, 255) for y in range(5) for x in range(5)])
        meta = {"margins": [1, 1, 1, 1], "min_size": [2, 2], "edges": "stretch", "center": "tile"}
        target = (11, 8)
        mix = nine_slice.compose(image, target, meta)
        stretch = nine_slice.compose(image, target, meta | {"center": "stretch"})
        tile = nine_slice.compose(image, target, meta | {"edges": "tile"})
        self.assertEqual(mix.getpixel((4, 4)), image.getpixel((1, 1)))
        self.assertNotEqual(mix.getpixel((4, 4)), stretch.getpixel((4, 4)))
        self.assertEqual(mix.getpixel((4, 0)), stretch.getpixel((4, 0)))
        self.assertNotEqual(mix.getpixel((4, 0)), tile.getpixel((4, 0)))

    def test_cache_hits_and_token_dependent_closure(self):
        self.put("icon.test.a", layers=[{"type": "circle", "r": 4, "fill": "@button.surface"}])
        self.put("icon.test.b", layers=[{"ref": "icon.test.a"}])
        self.put("icon.test.c", layers=[{"type": "circle", "r": 4, "fill": "@surface.text"}])
        service = self.service()
        self.assertEqual(service.build()["misses"], 3)
        self.assertEqual(service.build()["hits"], 3)
        self.assertEqual(service.validate(changed=True)["validated"], [])
        token = self.tokens / "primitive.tokens.json"
        document = read_json(token)
        document["raw"]["color"]["paper"]["$value"] = "#102030"
        write_json(token, document)
        affected = ["icon.test.a", "icon.test.b"]
        self.assertEqual(service.validate(changed=True)["validated"], affected)
        result = service.build(changed=True)
        self.assertEqual(result["built"], affected)
        self.assertEqual(result["misses"], 2)
        self.assertEqual(service.build(changed=True)["built"], [])
        self.assertEqual(service.build()["hits"], 3)
        self.assertTrue(service.cache.index.exists())

    def test_partial_build_leaves_other_changed_assets_pending(self):
        a, b = "icon.test.a", "icon.test.b"
        self.put(a)
        self.put(b, extends=a)
        service = self.service()
        self.assertEqual(service.build(a)["built"], [a])
        self.assertEqual(service.build(changed=True)["built"], [b])
        self.put(a, layers=[{"type": "circle", "r": 8}])
        self.assertEqual(service.build(b)["built"], [b])
        self.assertEqual(service.build(changed=True)["built"], [a])

    def test_changed_image_invalidates_users_and_cache_repairs_corrupt_entry(self):
        image = self.folder / "mark.png"
        Image.new("RGBA", (4, 4), "#777788").save(image)
        a, b = "icon.test.a", "icon.test.b"
        self.put(a, layers=[{"type": "image", "src": image.relative_to(ROOT).as_posix(), "w": 16, "h": 16}])
        self.put(b)
        service = self.service()
        self.assertEqual(service.build()["misses"], 2)
        Image.new("RGBA", (4, 4), "#998811").save(image)
        self.assertEqual(service.validate(changed=True)["validated"], [a])
        self.assertEqual(service.build(changed=True)["misses"], 1)
        self.assertEqual(service.build()["hits"], 2)
        keys = service.cache.read_index()
        for key, entry in keys.items():
            if entry["format"] == "png":
                service.cache.path(key, "png").write_bytes(b"corrupt")
        self.assertEqual(service.build()["misses"], 2)
        self.assertEqual(service.build()["hits"], 2)


class CLITests(unittest.TestCase):
    def test_cli_usage_and_validation_exit_codes(self):
        for args, status, code in ((["bad-command"], 2, "E_USAGE"),
                                   (["render", "icon.missing.asset"], 1, "E_ID_MISSING")):
            with self.subTest(args=args):
                result = run_cli(*args, "--json")
                self.assertEqual(result.returncode, status, result.stderr)
                self.assertEqual(json.loads(result.stdout)["errors"][0]["code"], code)

    def test_cli_queries(self):
        for args, key in ((["capabilities"], "commands"), (["catalog", "icon"], "assets"),
                          (["inspect", FRAME, "--resolved"], "spec"), (["schema", "screen"], "schema"),
                          (["inspect", "component.button.sample", "--layout-tree"], "layout_tree"),
                          (["inspect", "component.button.sample", "--dependencies"], "dependencies"),
                          (["--fixture-tokens", "tokens", "validate"], "count"),
                          (["validate", "--all"], "validated")):
            with self.subTest(args=args):
                result = run_cli(*args, "--json")
                self.assertEqual(result.returncode, 0, result.stderr or result.stdout)
                self.assertIn(key, json.loads(result.stdout))

    @unittest.skipUnless(shutil.which("resvg"), "resvg unavailable")
    def test_worker_recovers_after_invalid_request_and_reuses_cache(self):
        request = json.dumps({"cmd": "render", "id": "icon.sample.diamond"})
        result = run_cli("serve", "--json", input="garbage\n" + request + "\n" + request + "\n")
        self.assertEqual(result.returncode, 0, result.stderr)
        invalid, first, second = map(json.loads, result.stdout.splitlines())
        self.assertFalse(invalid["ok"])
        self.assertTrue(first["ok"])
        self.assertEqual(first["out"], second["out"])
        self.assertEqual(second["hits"], 1)
        self.assertEqual(second["ms"], 0)

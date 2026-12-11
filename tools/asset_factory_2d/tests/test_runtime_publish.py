import shutil
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from ..core.cache import digest
from ..core.errors import ARTIFACTS, read_json
from ..core.service import Service
from ..exporters.runtime import publish


@unittest.skipUnless(shutil.which("resvg"), "resvg unavailable")
class RuntimePublishTests(unittest.TestCase):
    def test_publish_is_deterministic_and_keeps_runtime_metadata(self):
        ARTIFACTS.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(prefix="publish-test-", dir=ARTIFACTS) as directory:
            output = Path(directory) / "out"
            service = Service()
            report = publish(service, output=output)
            first = {p.relative_to(output): digest(p.read_bytes()) for p in output.rglob("*") if p.is_file()}
            self.assertEqual(report["published"], len(first) - 1)
            self.assertEqual(publish(service, output=output), report)
            second = {p.relative_to(output): digest(p.read_bytes()) for p in output.rglob("*") if p.is_file()}
            self.assertEqual(first, second)

            entries = read_json(output / "manifest.json")["entries"]
            manifest_paths = set()
            for states in entries.values():
                for selection in states.values():
                    self.assertEqual(set(selection), {"1", "2"})
                    self.assertEqual(selection["2"]["size"], [2 * n for n in selection["1"]["size"]])
                    for entry in selection.values():
                        path = Path(entry["path"])
                        manifest_paths.add(path)
                        self.assertEqual(first[path], entry["sha256"])
                        with Image.open(output / path) as image:
                            self.assertEqual(list(image.size), entry["size"])
                            if not path.parent.name.startswith("portrait.body_mask"):   # masks may be empty (no tint region)
                                self.assertIsNotNone(image.getbbox(), str(path))
                        x, y, w, h = entry["content_rect"]
                        self.assertLessEqual(x + w, entry["size"][0])
                        self.assertLessEqual(y + h, entry["size"][1])
            self.assertEqual(manifest_paths, set(first) - {Path("manifest.json")})
            self.assertEqual(entries["tooltip.rich"]["default"]["2"]["margins"],
                             [2 * n for n in entries["tooltip.rich"]["default"]["1"]["margins"]])
            self.assertNotEqual(entries["button.icon"]["default"]["1"]["sha256"],
                                entries["button.icon"]["remove_default"]["1"]["sha256"])

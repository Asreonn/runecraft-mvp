#!/usr/bin/env python3
"""Unit tests for procedural VFX mesh_kit, texture_kit, receipts, and vfx_styles_v1 v2 pass."""
from __future__ import annotations

import hashlib
import json
import struct
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
MESH_DIR = ROOT / "assets" / "vfx" / "mesh_kit"
TEX_DIR = ROOT / "assets" / "vfx" / "textures"
RAMPS_DIR = TEX_DIR / "ramps"
STYLES_PATH = ROOT / "data" / "vfx_styles_v1.json"
RUNE_SPEC_PATH = ROOT / "data" / "rune_mechanics_v1.json"

EXPECTED_MESHES = [
    "shock_ring_band",
    "thin_ring",
    "ico_sphere",
    "cone",
    "ground_disc",
    "twisted_curve",
    "fake_trail_strip",
]
EXPECTED_NOISES = [
    "noise_cellular.png",
    "noise_perlin.png",
    "noise_smooth.png",
    "noise_contrasted.png",
    "noise_packed.png",
]
EXPECTED_MASKS_SHAPES = [
    "mask_radial.png",
    "mask_edge.png",
    "mask_ring_soft.png",
    "mask_slash_arc.png",
    "mask_trail.png",
    "ember_stretched.png",
    "glow_dot.png",
    "star_core.png",
    "flipbook_sparks_2x2.png",
    "flipbook_lightning_4x4.png",
]


class TestVfxMeshKit(unittest.TestCase):
    def test_all_glb_files_valid_and_receipted(self) -> None:
        readme = (MESH_DIR / "README.md").read_text(encoding="utf-8")
        for name in EXPECTED_MESHES:
            p = MESH_DIR / f"{name}.glb"
            self.assertTrue(p.is_file(), f"missing {p}")
            blob = p.read_bytes()
            # Valid glTF 2.0 binary header
            magic, version, length = struct.unpack_from("<3I", blob, 0)
            self.assertEqual(magic, 0x46546C67, f"bad glTF magic in {name}")
            self.assertEqual(version, 2)
            self.assertEqual(length, len(blob))
            # JSON chunk parseable with POSITION / NORMAL / TEXCOORD_0
            jlen, jtype = struct.unpack_from("<2I", blob, 12)
            self.assertEqual(jtype, 0x4E4F534A)
            doc = json.loads(blob[20 : 20 + jlen].decode("utf-8"))
            attrs = doc["meshes"][0]["primitives"][0]["attributes"]
            self.assertIn("POSITION", attrs)
            self.assertIn("NORMAL", attrs)
            self.assertIn("TEXCOORD_0", attrs)
            pos_acc = doc["accessors"][attrs["POSITION"]]
            for axis in (0, 2):
                self.assertLessEqual(abs(pos_acc["min"][axis]), 1.01, f"{name} min axis {axis}")
                self.assertLessEqual(abs(pos_acc["max"][axis]), 1.01, f"{name} max axis {axis}")
            sha = hashlib.sha256(blob).hexdigest()[:16]
            self.assertIn(sha, readme, f"receipt hash missing for {name}")


class TestVfxTextureKit(unittest.TestCase):
    def test_noises_exist_and_tile_cleanly(self) -> None:
        readme = (TEX_DIR / "README.md").read_text(encoding="utf-8")
        for fname in EXPECTED_NOISES:
            p = TEX_DIR / fname
            self.assertTrue(p.is_file(), f"missing {p}")
            arr = np.asarray(Image.open(p), dtype=np.float32) / 255.0
            self.assertEqual(arr.shape[:2], (256, 256))
            self.assertGreater(float(arr.max() - arr.min()), 0.3, f"{fname} has flat contrast")
            # Seamless periodicity check: opposite borders should differ modestly
            edge_h = float(np.mean(np.abs(arr[:, 0] - arr[:, -1])))
            edge_v = float(np.mean(np.abs(arr[0, :] - arr[-1, :])))
            self.assertLess(edge_h, 0.12, f"{fname} horizontal seam too large: {edge_h}")
            self.assertLess(edge_v, 0.12, f"{fname} vertical seam too large: {edge_v}")
            self.assertIn(hashlib.sha256(p.read_bytes()).hexdigest()[:16], readme)

    def test_masks_and_shapes_valid(self) -> None:
        readme = (TEX_DIR / "README.md").read_text(encoding="utf-8")
        for fname in EXPECTED_MASKS_SHAPES:
            p = TEX_DIR / fname
            self.assertTrue(p.is_file(), f"missing {p}")
            arr = np.asarray(Image.open(p), dtype=np.float32) / 255.0
            self.assertGreater(float(arr.max()), 0.5, f"{fname} too dark")
            self.assertLess(float(arr.min()), 0.05, f"{fname} does not fade to zero")
            self.assertIn(hashlib.sha256(p.read_bytes()).hexdigest()[:16], readme)

    def test_ramps_cover_all_elements_and_runes(self) -> None:
        styles = json.loads(STYLES_PATH.read_text(encoding="utf-8"))
        runes = json.loads(RUNE_SPEC_PATH.read_text(encoding="utf-8")).get("runes", {})
        readme = (TEX_DIR / "README.md").read_text(encoding="utf-8")

        required = set(styles["elements"].keys()) | set(runes.keys()) | {"physical", "crit", "luminance"}
        for name in sorted(required):
            p = RAMPS_DIR / f"ramp_{name}.png"
            self.assertTrue(p.is_file(), f"missing ramp {p}")
            arr = np.asarray(Image.open(p).convert("RGBA"), dtype=np.float32) / 255.0
            self.assertEqual(arr.shape, (4, 256, 4))
            # Left end (dark) should have lower luminance than right end (hot)
            l_left = float(arr[0, 0, :3].mean())
            l_right = float(arr[0, -1, :3].mean())
            self.assertGreater(l_right, l_left, f"ramp_{name} does not brighten dark -> hot")
            self.assertIn(hashlib.sha256(p.read_bytes()).hexdigest()[:16], readme)


class TestVfxStylesV2Contract(unittest.TestCase):
    def test_styles_have_v2_layers_and_quality_gates(self) -> None:
        styles = json.loads(STYLES_PATH.read_text(encoding="utf-8"))
        self.assertFalse(styles["quality"]["low"]["distortion"])
        self.assertFalse(styles["quality"]["medium"]["distortion"])
        self.assertTrue(styles["quality"]["high"]["distortion"])
        self.assertTrue(styles["quality"]["ultra"]["distortion"])
        for el, row in styles["elements"].items():
            self.assertTrue(any(L.get("layer") == "uber_embers" for L in row["impact"]), f"{el} impact missing uber_embers")
            grades = {int(L.get("min_grade", 1)) for L in row["area"] if L.get("v2_pass")}
            self.assertEqual(grades, {1, 2, 3, 4, 5}, f"{el} area missing G1..G5 grade scaling: {grades}")
            self.assertTrue(any(L.get("layer") == "distort_ring" for L in row["area"]), f"{el} area missing distort_ring")
        self.assertGreaterEqual(len(styles["events"]["crit_hit"]), 4)
        self.assertEqual(len(styles["events"]["death_finish"]), 2)
        self.assertTrue(any(L.get("layer") == "distort_ring" for L in styles["deaths"]["boss"]))
        self.assertTrue(any(L.get("layer") == "distort_ring" for L in styles["events"]["boss_spawn"]))


if __name__ == "__main__":
    unittest.main()

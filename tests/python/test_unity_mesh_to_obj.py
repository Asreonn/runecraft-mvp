#!/usr/bin/env python3
"""Tests for tools/vfx/unity_mesh_to_obj.py and converted Gatekeeper VFX meshes."""

from __future__ import annotations

import json
import shutil
import struct
import subprocess
import sys
import unittest
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(PROJECT_ROOT / "tools" / "vfx"))

import unity_mesh_to_obj as conv  # noqa: E402


GATEKEEPER_ROOT = PROJECT_ROOT / "production" / "vfx_sources" / "gatekeeper"
RECEIPTS_PATH = GATEKEEPER_ROOT / "RECEIPTS.json"
MESHES_DIR = GATEKEEPER_ROOT / "meshes"
TEST_SCRATCH = PROJECT_ROOT / "tests" / "artifacts" / "test_unity_mesh_to_obj"

# Expected exact geometry counts for key converted Gatekeeper VFX meshes
EXPECTED_MESH_COUNTS = {
    "VFXMesh_07v2": (66, 64),
    "VFXRing_01": (198, 320),
    "VFXCircle_03": (170, 128),
    "VFXOptiCircle_01": (32, 32),
    "VFXOptiCircle_02": (32, 32),
    "VFXOptiCircle_03": (32, 32),
    "VFXOptiCircle_03v4": (32, 32),
    "VFXOptiCircle_05": (17, 16),
    "VFXOptiCircle_06": (17, 16),
    "VFXSphereICO_02": (766, 1280),
    "VFXSphere_04add3": (231, 384),
    "VFXMesh_04": (32, 16),
    "VFXMesh_05": (128, 64),
    "VFXMesh_06": (102, 96),
    "VFXCurveSpecial_01": (297, 512),
    "VFXCurveSpecial_02": (231, 384),
    "VFXCurveCenter02": (104, 144),
    "FakeTrail_02": (4, 2),
    "VFXMesh_Meteor_01v2": (864, 480),
    "Echo_Pulse_Mesh": (363, 640),
}


def _make_synthetic_unity_quad_asset(path: Path) -> None:
    """Write a minimal valid Unity YAML Mesh .asset (quad = 4 verts, 2 tris, 52B stride w/ UNorm8 color)."""
    # 4 verts in XY plane facing +Z (Unity LH CW -> RH CCW)
    verts = [
        (-0.5, -0.5, 0.0),
        (0.5, -0.5, 0.0),
        (0.5, 0.5, 0.0),
        (-0.5, 0.5, 0.0),
    ]
    norm = (0.0, 0.0, 1.0)
    tang = (1.0, 0.0, 0.0, 1.0)
    color = (255, 128, 64, 255)
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]

    vb = bytearray()
    for p, uv in zip(verts, uvs):
        vb += struct.pack("<3f3f4f4B2f", *p, *norm, *tang, *color, *uv)

    ib = struct.pack("<6H", 0, 1, 2, 0, 2, 3)

    channels = [
        (0, 0, 0, 3),    # Position: Float32x3
        (0, 12, 0, 3),   # Normal: Float32x3
        (0, 24, 0, 4),   # Tangent: Float32x4
        (0, 40, 2, 4),   # Color: UNorm8x4
        (0, 44, 0, 2),   # UV0: Float32x2
    ] + [(0, 0, 0, 0)] * 9

    ch_yaml = "\n".join(
        f"    - stream: {s}\n      offset: {o}\n      format: {f}\n      dimension: {d}"
        for s, o, f, d in channels
    )
    yaml_text = f"""%YAML 1.1
%TAG !u! tag:unity3d.com,2011:
--- !u!43 &4300000
Mesh:
  serializedVersion: 11
  m_Name: SyntheticQuad
  m_SubMeshes:
  - serializedVersion: 2
    firstByte: 0
    indexCount: 6
    topology: 0
    baseVertex: 0
    firstVertex: 0
    vertexCount: 4
  m_MeshCompression: 0
  m_IndexFormat: 0
  m_IndexBuffer: {ib.hex()}
  m_VertexData:
    serializedVersion: 3
    m_VertexCount: 4
    m_Channels:
{ch_yaml}
    m_DataSize: {len(vb)}
    _typelessdata: {vb.hex()}
"""
    path.write_text(yaml_text, encoding="utf-8")


def _make_multistream_submesh_asset(path: Path) -> None:
    """Write a 2-stream, 2-submesh, 32-bit index Unity YAML Mesh .asset with Float16 UV0."""
    # Stream 0: 6 verts * 12 bytes = 72 bytes -> padded to 80 bytes (16-byte alignment)
    verts = [
        (0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0),
        (0.0, 0.0, 1.0), (1.0, 0.0, 1.0), (0.0, 1.0, 1.0),
    ]
    uvs = [
        (0.0, 0.0), (0.5, 0.0), (0.0, 0.5),
        (0.5, 0.5), (1.0, 0.5), (0.5, 1.0),
    ]
    s0 = b"".join(struct.pack("<3f", *p) for p in verts)
    pad = b"\x00" * ((16 - len(s0) % 16) % 16)
    s1 = b"".join(struct.pack("<2e", *uv) for uv in uvs)
    vb = s0 + pad + s1
    # 32-bit indices: submesh 0 = tri (0,1,2), submesh 1 = tri (3,4,5)
    ib = struct.pack("<6I", 0, 1, 2, 3, 4, 5)

    channels = [
        (0, 0, 0, 3),  # Position in stream 0
        (0, 0, 0, 0),  # Normal unused
        (0, 0, 0, 0),  # Tangent unused
        (0, 0, 0, 0),  # Color unused
        (1, 0, 1, 2),  # UV0 in stream 1, Float16x2
    ] + [(0, 0, 0, 0)] * 9
    ch_yaml = "\n".join(
        f"    - stream: {s}\n      offset: {o}\n      format: {f}\n      dimension: {d}"
        for s, o, f, d in channels
    )
    yaml_text = f"""%YAML 1.1
%TAG !u! tag:unity3d.com,2011:
--- !u!43 &4300000
Mesh:
  serializedVersion: 11
  m_Name: MultiStreamTest
  m_SubMeshes:
  - serializedVersion: 2
    firstByte: 0
    indexCount: 3
    topology: 0
    baseVertex: 0
    firstVertex: 0
    vertexCount: 3
  - serializedVersion: 2
    firstByte: 12
    indexCount: 3
    topology: 0
    baseVertex: 0
    firstVertex: 3
    vertexCount: 3
  m_MeshCompression: 0
  m_IndexFormat: 1
  m_IndexBuffer: {ib.hex()}
  m_VertexData:
    serializedVersion: 3
    m_VertexCount: 6
    m_Channels:
{ch_yaml}
    m_DataSize: {len(vb)}
    _typelessdata: {vb.hex()}
"""
    path.write_text(yaml_text, encoding="utf-8")


class TestUnityMeshToObj(unittest.TestCase):
    def setUp(self) -> None:
        TEST_SCRATCH.mkdir(parents=True, exist_ok=True)

    def tearDown(self) -> None:
        if TEST_SCRATCH.exists():
            shutil.rmtree(TEST_SCRATCH)

    def test_synthetic_quad_conversion_and_cli(self) -> None:
        src = TEST_SCRATCH / "SyntheticQuad.asset"
        dst = TEST_SCRATCH / "SyntheticQuad.obj"
        _make_synthetic_unity_quad_asset(src)

        proc = subprocess.run(
            [sys.executable, str(PROJECT_ROOT / "tools/vfx/unity_mesh_to_obj.py"), str(src), "-o", str(dst)],
            capture_output=True,
            text=True,
            check=True,
        )
        self.assertIn("SyntheticQuad", proc.stdout)
        stats = conv.parse_obj_stats(dst)
        self.assertEqual(stats["vertex_count"], 4)
        self.assertEqual(stats["uv_count"], 4)
        self.assertEqual(stats["normal_count"], 4)
        self.assertEqual(stats["triangle_count"], 2)
        self.assertEqual(stats["group_count"], 1)
        self.assertTrue(stats["all_finite"])
        self.assertTrue(stats["indices_valid"])
        self.assertAlmostEqual(stats["uv0_range"]["u_min"], 0.0, places=5)
        self.assertAlmostEqual(stats["uv0_range"]["u_max"], 1.0, places=5)
        self.assertAlmostEqual(stats["uv0_range"]["v_min"], 0.0, places=5)
        self.assertAlmostEqual(stats["uv0_range"]["v_max"], 1.0, places=5)

    def test_multistream_submesh_uint32_float16(self) -> None:
        src = TEST_SCRATCH / "MultiStream.asset"
        dst = TEST_SCRATCH / "MultiStream.obj"
        _make_multistream_submesh_asset(src)

        rec = conv.convert_file(src, dst, flip_x=True)
        self.assertEqual(rec["vertex_count"], 6)
        self.assertEqual(rec["triangle_count"], 2)
        self.assertEqual(rec["submesh_count"], 2)
        self.assertFalse(rec["has_normals"])
        self.assertTrue(rec["has_uv0"])
        self.assertAlmostEqual(rec["uv0_range"]["u_min"], 0.0, places=3)
        self.assertAlmostEqual(rec["uv0_range"]["u_max"], 1.0, places=3)
        self.assertAlmostEqual(rec["uv0_range"]["v_min"], 0.0, places=3)
        self.assertAlmostEqual(rec["uv0_range"]["v_max"], 1.0, places=3)

        stats = conv.parse_obj_stats(dst)
        self.assertEqual(stats["group_count"], 2)
        self.assertEqual(stats["triangle_count"], 2)

    def test_compressed_mesh_raises_clean_error(self) -> None:
        src = TEST_SCRATCH / "Compressed.asset"
        src.write_text(
            "%YAML 1.1\n--- !u!43 &4300000\nMesh:\n  m_Name: Comp\n"
            "  m_MeshCompression: 2\n  m_VertexData:\n    m_VertexCount: 0\n    m_DataSize: 0\n",
            encoding="utf-8",
        )
        with self.assertRaises(ValueError) as ctx:
            conv.parse_unity_mesh(src)
        self.assertIn("m_MeshCompression=2", str(ctx.exception))

    def test_converted_gatekeeper_meshes_match_receipts_and_invariants(self) -> None:
        self.assertTrue(RECEIPTS_PATH.is_file(), f"Missing {RECEIPTS_PATH}")
        receipts = json.loads(RECEIPTS_PATH.read_text(encoding="utf-8"))

        meshes = receipts["meshes"]
        self.assertEqual(len(meshes), len(EXPECTED_MESH_COUNTS))

        seen = set()
        for rec in meshes:
            name = rec["mesh_name"]
            seen.add(name)
            obj_path = PROJECT_ROOT / rec["dest_path"]
            self.assertTrue(obj_path.is_file(), f"Missing converted mesh {obj_path}")
            self.assertEqual(conv.sha256_file(obj_path), rec["sha256"], f"SHA mismatch for {name}")

            stats = conv.parse_obj_stats(obj_path)
            exp_v, exp_t = EXPECTED_MESH_COUNTS[name]
            self.assertEqual(stats["vertex_count"], exp_v, f"Vertex count mismatch for {name}")
            self.assertEqual(stats["triangle_count"], exp_t, f"Triangle count mismatch for {name}")
            self.assertEqual(stats["normal_count"], exp_v, f"Normal count mismatch for {name}")
            self.assertEqual(stats["uv_count"], exp_v, f"UV0 count mismatch for {name}")
            self.assertEqual(stats["group_count"], rec["submesh_count"], f"Group count mismatch for {name}")
            self.assertGreaterEqual(rec["submesh_count"], 1)
            self.assertTrue(stats["all_finite"], f"Non-finite values in {name}")
            self.assertTrue(stats["indices_valid"], f"Invalid indices in {name}")

            uv = stats["uv0_range"]
            self.assertIsNotNone(uv, f"Missing UV0 in {name}")
            self.assertGreaterEqual(uv["u_min"], -1e-4, f"UV u_min out of range in {name}: {uv}")
            self.assertLessEqual(uv["u_max"], 1.0 + 1e-4, f"UV u_max out of range in {name}: {uv}")
            self.assertGreaterEqual(uv["v_min"], -1e-4, f"UV v_min out of range in {name}: {uv}")
            self.assertLessEqual(uv["v_max"], 1.0 + 1e-4, f"UV v_max out of range in {name}: {uv}")

            nw = rec["normal_winding_check"]
            self.assertEqual(nw["inverted"], 0, f"Inverted normals in {name}: {nw}")
            self.assertEqual(nw["consistent"], exp_t, f"Normal winding check mismatch in {name}: {nw}")

        self.assertEqual(seen, set(EXPECTED_MESH_COUNTS.keys()))

    def test_licence_boundary_exclusions_enforced(self) -> None:
        banned_tokens = (
            "cfxr",
            "tcp2_",
            "mmcellnoise",
            "mmsimplexnoise",
            "cone.obj",
            "cylinder001",
            "sm_vfx_",
        )
        for p in GATEKEEPER_ROOT.rglob("*"):
            if p.is_file() and p.name not in ("RECEIPTS.json", "README.md"):
                low = p.name.lower()
                for tok in banned_tokens:
                    self.assertNotIn(tok, low, f"Banned licence-boundary asset found: {p}")


if __name__ == "__main__":
    unittest.main(verbosity=2)

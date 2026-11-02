"""Prove the validator FAILS on real defects (run: python3 tests/test_validator_negative.py)."""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "pipeline"))
import cli  # noqa: E402
from generator import catalog as cat  # noqa: E402
from validators import checks  # noqa: E402
from voxcore.volume import N, E, S, W  # noqa: E402

checks.init_classes(cli.PAL)
canon = cli.canon()
pal = set(cli.PAL.values())


def run(name, vol, land, water, expect):
    r = checks.validate_tile(vol, {"id": name, "land_mask": land, "water_mask": water}, canon, pal)
    hit = any(expect in e for e in r["errors"])
    print(f"{'ok ' if hit else 'BAD'} {name:34s} -> {r['errors'][:2]}")
    return hit


good = cat.b_path(cli.PAL, N | S).build().v
river = cat.b_river(cli.PAL, E | W).build().v
bridge = cat.b_bridge(cli.PAL).build().v
results = []
import numpy as np  # noqa: E402
shifted = np.roll(good, 1, axis=0)                                     # path off-centre by 1 voxel
results.append(run("path shifted 1 voxel", shifted, N | S, 0, "edge does not match"))
results.append(run("metadata lies (says E|W)", good, E | W, 0, "edge does not match"))
fl = good.copy()
fl = np.concatenate([fl, np.zeros((50, 50, 3), np.uint8)], axis=2); fl[5, 5, 6] = cli.PAL["stone"]
results.append(run("floating voxel", fl, N | S, 0, "not connected"))
blk = bridge.copy(); blk[20:30, 24, 2:5] = cli.PAL["wood_dark"]        # post inside the water
results.append(run("post blocking river under bridge", blk, N | S, E | W, "obstructed"))
gap = bridge.copy(); gap[:, 14:20, 4] = 0                                # missing deck boards over the water
results.append(run("bridge deck gap", gap, N | S, E | W, "land route"))
cut = river.copy(); cut[24:27, 12:38, 0:4] = cli.PAL["grass"]             # dam across the channel incl. the water layer
results.append(run("river dammed", cut, 0, E | W, "water"))
bad_idx = good.copy(); bad_idx[0, 0, 0] = 200
results.append(run("palette index outside palette", bad_idx, N | S, 0, "palette indices"))
print("negative tests:", "ALL DETECTED" if all(results) else "SOME DEFECTS MISSED")
sys.exit(0 if all(results) else 1)

#!/usr/bin/env python3
"""Accept only expected structure footprint/decor changes from terrain_gpu_audit --decor-counts.

Generate measurements under COMMON.md's shared Godot lock using:
  godot --headless --path . --script res://tools/terrain_gpu_audit.gd -- \
    --decor-counts --reference-root . --out tests/artifacts/structure-decor-baseline.json
Then run this script from any directory. Refuses changes in terrain, trees, camps or merchants.
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--measured", default="tests/artifacts/structure-decor-baseline.json")
    args = parser.parse_args()
    measured = (ROOT / args.measured).resolve()
    if not measured.is_relative_to(ROOT / "tests" / "artifacts"):
        parser.error("measurements must be inside tests/artifacts")
    target = ROOT / "tests/fixtures/decor_baseline.json"
    before = json.loads(target.read_text())
    after = json.loads(measured.read_text())
    indexed = {(r["world"], int(r["seed"])): r for r in after["rows"]}
    changes = []
    for old in before["rows"]:
        identity = old["world"], int(old["seed"])
        new = indexed[identity]
        for key, value in old["hashes"].items():
            if old["world"] == "large" and key in ("pois", "buildable"):
                if value != new["hashes"][key]:
                    changes.append([*identity, key])
            else:
                assert value == new["hashes"][key], f"unexpected terrain drift {identity}: {key}"
        for key in ("large_hash", "merchants_hash", "camp_cells_hash"):
            assert old[key] == new[key], f"unexpected protected drift {identity}: {key}"
        if old["world"] == "classic":
            assert old["heads_hash"] == new["heads_hash"], f"classic decor drift {identity}"
        elif old["heads_hash"] != new["heads_hash"]:
            changes.append([*identity, "heads_hash"])
        # Preserve the compact fixture's existing schema, with new explicit map revision hash.
        for key in ("hashes", "heads_hash"):
            old[key] = new[key]
    before["source_sha256"] = after["source_sha256"]
    before["scope"] = "structures v1 placement baseline; legacy terrain, trees, camps and merchant snapshots verified unchanged"
    before["note_structures_v1"] = (
        "Yapı ayak izleri chest/event yer tutucularının yerine geçer; buildable/pois ve küçük dekor başlıkları "
        "terrain_gpu_audit.gd ile yeniden ölçüldü. update_structure_baselines.py arazi, büyük props, kamp ve "
        "tüccar sapmasını reddeder; bu alanların önceki hashleri değişmedi."
    )
    target.write_text(json.dumps(before, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps({"changed": changes, "protected_rows_unchanged": len(indexed)}, ensure_ascii=False))


if __name__ == "__main__":
    main()

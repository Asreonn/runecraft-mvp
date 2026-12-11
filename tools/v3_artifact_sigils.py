#!/usr/bin/env python3
"""Run v3 artifact sigils (Claude design, 2026-12-08; user: "yeni artefact ikonlarını sen tasarla").
One engraved stroke path per artifact on the ±10 sigil canvas, in the same groove + inlay construction as the existing
artifact sigils (tools/asset_factory_2d/icons/sigil/artifact/c01.json). Writes icons/sigil/artifact/v3_*.json; then
`tools/factory2d publish` exports them as icon.artifact.v3_* and data/artifacts_v3.json points at "f2d:artifact.v3_*".
Shape rules: one readable object per artifact, chunky strokes, symmetric where the object allows, no tiny details."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SIGILS = {
    # run artifacts
    "V3_FAST_TICK": "M-5 -8 H5 M-5 8 H5 M-4 -8 Q-4 -2 0 0 Q4 -2 4 -8 M-4 8 Q-4 2 0 0 Q4 2 4 8 M7 -3 L9 -6 M7 1 L10 1",
    "V3_DEEP_WOUND": "M-8 -7 L7 8 M-3 -8 L8 3 M-7 3 L-6 7 L-5 3",
    "V3_POISON_TRAIL": "M-8 6 Q-4 2 0 6 Q4 10 8 6 M-6 -6 Q-6 -2 -4 -2 Q-2 -2 -2 -6 Q-4 -10 -6 -6 Z M3 -2 Q3 1 4.5 1 Q6 1 6 -2 Q4.5 -5 3 -2 Z",
    "V3_BLOOD_MOON": "M2 -8 A8 8 0 1 0 2 8 A6 6 0 1 1 2 -8 Z M7 -1 Q9 2 7 4 Q5 2 7 -1 Z",
    "V3_WIDE_RINGS": "M-2.5 0 A2.5 2.5 0 1 0 2.5 0 A2.5 2.5 0 1 0 -2.5 0 M-8.5 0 A8.5 8.5 0 1 0 8.5 0 A8.5 8.5 0 1 0 -8.5 0",
    "V3_GROWING_FIELD": "M-8 6 H8 M-8 9 H8 M0 6 V-4 M0 -1 Q-6 -2 -7 -8 Q-1 -7 0 -1 M0 -4 Q5 -5 6 -9 Q1 -9 0 -4",
    "V3_HOT_GROUND": "M-9 7 H9 M-6 3 Q-4 0 -6 -3 Q-8 -6 -6 -9 M0 3 Q2 0 0 -3 Q-2 -6 0 -9 M6 3 Q8 0 6 -3 Q4 -6 6 -9",
    "V3_BRITTLE_ICE": "M0 -9 L6 -2 L3 9 H-3 L-6 -2 Z M0 -9 L-1 -2 L2 2 L-1 6",
    "V3_BLIND_AIM": "M-9 -1 Q0 7 9 -1 M-6 3 L-8 7 M0 5 V9 M6 3 L8 7 M-5 -6 H5",
    "V3_GROUNDING": "M2 -9 L-3 0 H2 L-2 6 M-8 7 H8 M-5 9.5 H5",
    "V3_FLOOD_BED": "M-9 -3 Q-6 -6 -3 -3 Q0 0 3 -3 Q6 -6 9 -3 M-9 2 Q-6 -1 -3 2 Q0 5 3 2 Q6 -1 9 2 M-9 8 H9",
    "V3_STEAM": "M-6 8 Q-3 3 0 8 Q3 3 6 8 M-3 2 Q-6 -2 -3 -5 Q0 -8 -3 -10 M3 2 Q0 -2 3 -5 Q6 -8 3 -10",
    "V3_STORM_CLOUD": "M-8 0 Q-9 -6 -3 -6 Q-1 -10 4 -7 Q9 -7 8 -1 Z M1 1 L-2 6 H1 L-1 10",
    "V3_BOUNCE_MASTER": "M-9 7 L-5 -5 L0 6 L5 -5 L9 5 M9 5 L9 1 M9 5 L5 5",
    "V3_PIERCING_LIGHT": "M-9 0 H9 M0 -6 L5 0 L0 6 L-5 0 Z M6 -3 L9 0 L6 3",
    "V3_ECHO_ARC": "M-8 -2 L-3 -7 L1 -1 L6 -6 M-8 4 L-3 -1 L1 5 L6 0 M-8 9 L-4 6",
    "V3_STAR_RAIN": "M-6 -8 L-6 -2 M-9 -5 L-3 -5 M4 -4 L4 2 M1 -1 L7 -1 M-2 4 L-6 9 M6 5 L3 9",
    "V3_BOILING_LAVA": "M-8 -1 H8 L6 8 H-6 Z M-4 -4 A1.5 1.5 0 1 0 -1 -4 A1.5 1.5 0 1 0 -4 -4 M2 -6 A2 2 0 1 0 6 -6 A2 2 0 1 0 2 -6",
    "V3_STONE_GIANT": "M-6 -8 H6 V2 H-6 Z M-3 -4 H-1 M1 -4 H3 M-8 2 H8 V8 H-8 Z",
    "V3_QUEEN_BEE": "M-4 -9 L-2 -6 L0 -9 L2 -6 L4 -9 V-5 H-4 Z M-4 -2 Q0 -5 4 -2 V5 Q0 10 -4 5 Z M-4 1 H4 M-4 -2 Q-9 -6 -8 1 M4 -2 Q9 -6 8 1",
    "V3_ROCK_BREAKER": "M-9 9 L-1 1 M-6 -2 Q0 -9 7 -4 M2 4 L8 3 L9 8 L3 9 Z",
    "V3_BARE_TARGET": "M-7 0 A7 7 0 1 0 7 0 A7 7 0 1 0 -7 0 M-3 0 A3 3 0 1 0 3 0 A3 3 0 1 0 -3 0 M0 -10 V-7 M0 7 V10 M-10 0 H-7 M7 0 H10",
    "V3_HEAVY_HAMMER": "M-8 -7 H6 V-1 H-8 Z M-1 -1 V9 M6 -5 H9",
    "V3_HIGH_TOWER": "M-3 -8 H3 V1 H-3 Z M-4 -8 H4 M-9 9 L-5 1 H5 L9 9 M-1 -5 H1",
    "V3_DOCK_MASTER": "M-8 0 H8 V3 H-8 Z M-5 0 V-7 L2 -4 L-5 -2 M-9 7 Q-6 5 -3 7 Q0 9 3 7 Q6 5 9 7",
    "V3_MASTER_GRAFTER": "M0 9 V1 M0 1 L-6 -6 M0 1 L6 -6 M-2 -1 H2 V3 H-2 Z M-8 -8 L-6 -6 M8 -8 L6 -6",
    "V3_SPOILS": "M-6 -2 Q-9 8 0 9 Q9 8 6 -2 Z M-3 -2 L-5 -7 H5 L3 -2 M-2 3 A2 2 0 1 0 2 3 A2 2 0 1 0 -2 3",
    # start relics
    "V3S_FLAME_CHAIN": "M-6 -1 Q-9 -5 -6 -9 Q-5 -5 -3 -6 Q-1 -3 -3 -1 Z M-1 2 H3 A2 2 0 1 1 3 6 H-1 A2 2 0 1 1 -1 2 Z M5 4 H9",
    "V3S_WET_GROUND": "M0 -9 Q6 -1 0 3 Q-6 -1 0 -9 Z M-9 6 H9 M-6 9 H6",
    "V3S_EARLY_MASTER": "M-9 6 H9 M-6 6 A6 6 0 0 1 6 6 M0 -2 V-7 M-5 0 L-8 -3 M5 0 L8 -3",
    "V3S_THREE_OATH": "M-6 8 V-2 M0 8 V-7 M6 8 V-2 M-9 9.5 H9",
    "V3S_CROWD": "M-8 -3 A2 2 0 1 0 -4 -3 A2 2 0 1 0 -8 -3 M-2 -5 A2 2 0 1 0 2 -5 A2 2 0 1 0 -2 -5 M4 -3 A2 2 0 1 0 8 -3 A2 2 0 1 0 4 -3 M-10 7 Q-6 1 -2 7 M-3 5 Q0 -1 3 5 M2 7 Q6 1 10 7",
    "V3S_ICE_HEART": "M0 8 L-7 0 Q-9 -7 -3 -7 Q-1 -7 0 -4 Q1 -7 3 -7 Q9 -7 7 0 Z M0 -3 V4 M-3 -1 L3 2 M3 -1 L-3 2",
    "V3S_POISON_MASTER": "M-2 -9 H2 V-4 L7 6 Q7 9 4 9 H-4 Q-7 9 -7 6 L-2 -4 Z M-4 3 H4",
    "V3S_STORM_SEED": "M0 -9 Q7 -2 0 9 Q-7 -2 0 -9 Z M1 -4 L-2 1 H2 L-1 5",
    "V3S_METEOR_CALLER": "M-2 3 A4 4 0 1 0 6 3 A4 4 0 1 0 -2 3 M-1 0 L-9 -8 M-2 4 L-9 -2 M3 -1 L-3 -9",
    "V3S_BLOOD_OATH": "M0 -9 L2 -2 H-2 Z M-5 -2 H5 M0 -2 V3 M0 4 Q3 8 0 9 Q-3 8 0 4 Z",
    "V3S_TRADER": "M0 -8 V8 M-5 8 H5 M-8 -5 H8 M-8 -5 L-10 1 H-6 Z M8 -5 L10 1 H6 Z",
    "V3S_CRYSTAL_HEART": "M0 -9 L4 -3 L2 8 H-2 L-4 -3 Z M-4 -3 L-8 1 L-6 8 H-2 M4 -3 L8 1 L6 8 H2",
    "V3S_HEIGHTS": "M-9 8 L-3 -3 L1 3 L5 -5 L9 8 Z M5 -5 V-9 M3 -7 L5 -9 L7 -7",
    "V3S_SUPPORT_RING": "M-8 0 A4 4 0 1 0 0 0 A4 4 0 1 0 -8 0 M0 0 A4 4 0 1 0 8 0 A4 4 0 1 0 0 0",
    "V3S_ASH_RITE": "M-8 2 H8 Q6 9 0 9 Q-6 9 -8 2 Z M-2 -1 Q-5 -5 -2 -9 Q-1 -6 1 -7 Q3 -4 0 -1 Z",
    "V3S_DEEP_ROOT": "M0 -9 V2 M0 2 Q-6 4 -8 9 M0 2 Q-2 6 -3 9 M0 2 Q2 6 3 9 M0 2 Q6 4 8 9 M-5 -9 H5",
}


def main() -> None:
    base_dir = ROOT / "tools/asset_factory_2d/icons/sigil/artifact"
    template = json.loads((base_dir / "c01.json").read_text(encoding="utf-8"))
    for aid, d in SIGILS.items():
        spec = json.loads(json.dumps(template))
        key = aid.lower()
        spec["id"] = f"icon.sigil.artifact.{key}"
        spec["layers"][0]["layers"][0]["d"] = d
        (base_dir / f"{key}.json").write_text(json.dumps(spec, indent=2) + "\n", encoding="utf-8")
    data_p = ROOT / "data/artifacts_v3.json"
    data = json.loads(data_p.read_text(encoding="utf-8"))
    n = 0
    for grp in ("new", "start"):
        for aid, row in data[grp].items():
            if aid in SIGILS:
                row["icon"] = f"f2d:artifact.{aid.lower()}"
                n += 1
    data_p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(SIGILS)} sigil specs written, {n} artifacts point at them")


if __name__ == "__main__":
    main()

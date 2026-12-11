#!/usr/bin/env python3
"""Summarize the per-seed JSON from tools/road_coverage.gd."""
import argparse
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_REPORT = ROOT / "tests/artifacts/road-coverage.json"
GATES = ("N", "E", "S", "W")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", nargs="?", type=Path, default=DEFAULT_REPORT)
    args = parser.parse_args()
    report = json.loads(args.report.read_text())
    seeds = report["seeds"]
    if not seeds:
        parser.error("the report contains no generated worlds")

    total = sum(row["buildable_cells"] for row in seeds)
    near_total = sum(row["near_castle_cells"] for row in seeds)
    multi = sum(row["multi_road_count"] for row in seeds)
    near_multi = sum(row["near_castle_multi_road_count"] for row in seeds)
    print(f"Valid seeds       {len(seeds)}/{report['requested_seeds']}")
    print(f"Multi-road cells  {multi:,}/{total:,} ({multi / total:.3%})")
    print(f"Near-castle cells seeing two roads  {near_multi:,}/{near_total:,}")

    for index, gate in enumerate(GATES):
        count = sum(seed["per_road"][index]["cells_with_at_least_three"] for seed in seeds)
        print(f"{gate} covering at least three tiles     {count:,}/{total:,} ({count / total:.3%})")

    def coverage_rank(row):
        cell = row["best_universal_cell"]
        return cell["roads"], cell["touched"], cell["tiles"]

    best = max(seeds, key=coverage_rank)
    cell = best["best_universal_cell"]
    print(f"Best cell         seed {best['seed']} at {tuple(cell['cell'])}, tiles by road {cell['tiles_by_road']}")
    print(f"Rejected seeds    {report['rejected_seeds']}")


if __name__ == "__main__":
    main()

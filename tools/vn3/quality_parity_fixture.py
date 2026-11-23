#!/usr/bin/env python3
"""Write tests/fixtures/vn3_quality_parity.json from the Python reference (rules/python/quality.py): probability
tables over kind x level x background x pack quality x biome x gambler, and every single / pack / gambler price.
tests/test_vn3_quality.gd checks the Godot port (scripts/quality.gd) against it.
    python3 tools/vn3/quality_parity_fixture.py [--check]"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "rules" / "python"))
import quality as Q  # noqa: E402

OUT = ROOT / "tests" / "fixtures" / "vn3_quality_parity.json"


def build() -> dict:
    probs = []
    for kind in Q.KINDS:
        for level in Q.LEVELS:
            for bg in Q.RANKS:
                for pq in Q.RANKS:
                    for biome in (1, 2, 3):
                        for gambler in (False, True):
                            if gambler and kind != "grade":
                                continue
                            p = Q.probs(kind, level, bg, pq, biome=biome, gambler=gambler)
                            probs.append({"kind": kind, "level": level, "bg": bg, "pq": pq, "biome": biome,
                                          "gambler": gambler, "p": p})
    probs.append({"kind": "grade", "level": 5, "bg": "legendary", "pq": "legendary", "biome": 3, "gambler": False,
                  "eligible": [0, 1, 0, 1, 1], "p": Q.probs("grade", 5, "legendary", "legendary", biome=3, eligible=[0, 1, 0, 1, 1])})
    probs.append({"kind": "grade", "level": 3, "bg": "common", "pq": "common", "biome": 1, "gambler": False,
                  "eligible": [0, 0, 0, 0, 0], "p": None})
    prices = []
    for kind in ("rune", "tower", "artifact"):
        for rank in range(5):
            for br in (Q.RANKS if kind == "tower" else [None]):
                prices.append({"what": "single", "kind": kind, "rank": rank, "body_rarity": br or "",
                               "price": Q.price_single(kind, rank, br)})
    for kind in ("rune", "tower", "artifact"):
        for fmt in Q.FORMAT_ORDER:
            for pq in Q.RANKS:
                prices.append({"what": "pack", "kind": kind, "format": fmt, "pq": pq, "price": Q.price_pack(kind, fmt, pq)})
                prices.append({"what": "gambler", "kind": kind, "format": fmt, "pq": pq,
                               "price": Q.price_pack_gambler(kind, fmt, pq)})
    return {"doc": __doc__.strip().splitlines()[0], "probs": probs, "prices": prices}


if __name__ == "__main__":
    text = json.dumps(build(), indent=1) + "\n"
    if "--check" in sys.argv:
        ok = OUT.exists() and OUT.read_text() == text
        print("vn3 quality parity fixture", "up to date" if ok else "STALE")
        sys.exit(0 if ok else 1)
    OUT.write_text(text)
    print("wrote", OUT.relative_to(ROOT))

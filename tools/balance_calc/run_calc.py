#!/usr/bin/env python3
"""Koşu v3 denge hesabı. Python referansı ve mevcut oyun verileriyle çalışır."""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from tempfile import NamedTemporaryFile

import defence as D
import model as M

HERE = Path(__file__).resolve().parent
ARMIES = {
    "focused": ("sentinel", "fire", 6),
    "crowd": ("sentinel", "fire", 12),
    "hunter": ("hunter", "electric", 6),
}


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = json.dumps(data, ensure_ascii=False, indent=2, allow_nan=False) + "\n"
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as stream:
        pending = Path(stream.name)
        try:
            stream.write(payload)
            stream.close()
            pending.replace(path)
        finally:
            pending.unlink(missing_ok=True)


def select_maps(values):
    picked = []
    for value in values.split(","):
        first, dash, last = value.partition("-")
        try:
            start, end = int(first), int(last if dash else first)
        except ValueError as exc:
            raise argparse.ArgumentTypeError("Harita örneği: 1,3-6") from exc
        if not 1 <= start <= end <= M.MAP_COUNT:
            raise argparse.ArgumentTypeError(f"Geçerli haritalar 1–{M.MAP_COUNT}")
        picked.extend(range(start, end + 1))
    return sorted(set(picked))


def geometry_rows(path, maps):
    if path is None:
        return {index: D.Geometry(D.reference_geometry(index)) for index in maps}
    rows = json.loads(path.read_text(encoding="utf-8"))["maps"]
    picked = {}
    for index in maps:
        available = sorted((r for r in rows if r["map_index"] == index),
                           key=lambda r: (len(r["routes"][0]["route"]), r["seed"]))
        if not available:
            raise ValueError(f"Geometri kaydında harita {index} eksik")
        length = len(available[len(available) // 2]["routes"][0]["route"])
        row = min(available, key=lambda r: (abs(len(r["routes"][0]["route"]) - length), r["seed"]))
        if len(row["routes"]) != len(M.map_info(index)["camps"]):
            raise ValueError(f"Harita {index} için rota sayısı kamp sayısıyla eşleşmiyor")
        picked[index] = D.Geometry(row)
    return picked


def ratio(demand, capacity):
    return demand / capacity if capacity else None


def merchant_quotes(index):
    premium = M.MERCH4["merchant"]["buy_once_mult"]
    packs = {}
    for kind, table in (("body", "packs"), ("rune", "rune_packs"), ("artifact", "artifact_packs")):
        packs[kind] = {size: {"currency": item["currency"],
                              "resident": M.pack_price(kind, size, index),
                              "visitor": M.pack_price(kind, size, index, premium=premium)}
                       for size, item in M.MERCH3["prices"][table].items()}
    return {
        "map_scale": M.merchant_map_scale(index),
        "tower_shelf_limit": min(M.MERCH4["castle"]["tower_limit"], M.MERCH4["castle"]["tower_start"] + index - 1),
        "rune_shelf_limit": M.MERCH4["castle"]["rune_limit"],
        "common_g1_body_next_12": [{"checkout": M.paid_body_price(buys, index=index), "roads_pre_fix": M.roads_body_price(buys),
                                    "catalogue": M.catalogue_body_quote(index, buys)}
                                   for buys in range(12)],
        "pack_quotes": packs,
    }


def calculate(maps, tiers, armies, variants, veteran, hp_growth, grade_cap, geometry_path=None, refresh=False):
    geometry = geometry_rows(geometry_path, maps)
    families = tuple(sorted({ARMIES[army][1] for army in armies}))
    measured = D.dps_rows(families, grade_cap, refresh)
    output = {"schema": "runecraft.balance_calc.v2", "account": "veteran" if veteran else "fresh",
              "army_sample_count": len(M.SAMPLE_SEEDS), "hp_growth": M.RUN["tier"]["hp_growth"] if hp_growth is None else hp_growth,
              "grade_cap": grade_cap, "start_unlocks": {"bodies": M.START_BODIES, "runes": M.START["rune_families"],
                                                          "rune_grade_cap": M.starting_grade_cap()},
              "dps_source_sha256": D.cache_key(),
              "castle_quotes": {str(index): merchant_quotes(index) for index in maps},
              "graft_fees_mana": {str(nodes): M.graft_fee(nodes) for nodes in range(2, 9)},
              "conditional_effects": D.effect_examples(), "scenarios": []}
    for tier_add in tiers:
        for variant in variants:
            # Affordability for a requested later map still carries the earlier wallets.
            demands = {(index, wave): M.wave_demand(index, wave, variant, tier_add=tier_add,
                                                   veteran=veteran, hp_growth=hp_growth)
                       for index in range(1, max(maps) + 1)
                       for wave in range(1, len(M.schedule(index)) + 1)}
            for name in armies:
                body, family, limit = ARMIES[name]
                economy = M.simulate_economy(demands, body, family, limit, grade_cap)
                rows = []
                for index in maps:
                    geo = geometry[index]
                    placed = geo.place(limit)
                    for wave in range(1, len(M.schedule(index)) + 1):
                        d, wallet = demands[index, wave], economy[index, wave]
                        rates = []
                        for grade in wallet["grades"]:
                            if grade == 0:
                                rates.append((0, 0))
                                continue
                            sample = measured[f"{family}{grade}"]
                            rates.append((D.runtime_dps(sample["crowd"], body, 1, family),
                                          D.runtime_dps(sample["single"], body, 1, family, crowd=False)))
                        capacity, champion = D.capacity(d, geo, placed, rates)
                        rows.append({**d, **wallet, "geometry": geo.source, "geometry_seed": geo.seed,
                                     "capacity": capacity, "ratio": ratio(d["ehp"], capacity),
                                     "champions": [{"camp_id": c["camp_id"], "ehp": c["champion_ehp"],
                                                    "single_target_capacity": champion.get(c["camp_id"], 0),
                                                    "ratio": ratio(c["champion_ehp"], champion.get(c["camp_id"], 0))}
                                                   for c in d["camps"] if c["champion"]]})
                output["scenarios"].append({"tier_add": tier_add, "variant": variant, "army": name,
                                            "body": body, "rune": family, "rows": rows})
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--maps", type=select_maps, default=f"1-{M.MAP_COUNT}", help="ör. 1,3-6")
    parser.add_argument("--tier-add", type=int, action="append", help="bütün haritalara kademe artışı, tekrarlanabilir")
    parser.add_argument("--army", choices=ARMIES, action="append", help="ordu politikası, tekrarlanabilir (varsayılan focused)")
    parser.add_argument("--variant", choices=(*M.VARIANTS, "both"), default="actual", help="güncel veya eski çift ölçek")
    parser.add_argument("--account", choices=("fresh", "veteran"), default="fresh", help="bestiary profili")
    parser.add_argument("--grade-cap", type=int, choices=range(M.starting_grade_cap(), 6),
                        default=M.starting_grade_cap(), help="başlangıç veya varsayılan açılmış derece sınırı")
    parser.add_argument("--hp-growth", type=float, help="veriyi değiştirmeden aday kademe can büyümesi")
    parser.add_argument("--geometry", type=Path, help="önceden kaydedilmiş strip_geometry_raw.json")
    parser.add_argument("--recipe", help="kıyas için ek Python reçetesi, ör. fire3{burn:[ice3:freeze]}")
    parser.add_argument("--artifact", action="append", help="yalnız --recipe ölçümünde kullanılacak eser kimliği")
    parser.add_argument("--refresh-sim", action="store_true", help="seçili ölçümleri yeniden hesapla")
    parser.add_argument("--write-cache", action="store_true", help="bütün yerli rün/derece Python önbelleğini yeniden üret")
    parser.add_argument("--out", type=Path, default=HERE / "results.json", help="JSON çıktı yolu (proje içinde)")
    args = parser.parse_args()
    tiers = list(dict.fromkeys(args.tier_add or [0]))
    max_tier_add = M.RUN["run"]["max_start_tier"] + max(map(int, M.RUN["seals"]["tier_add_weights"]))
    if any(not 0 <= tier <= max_tier_add for tier in tiers):
        parser.error(f"--tier-add 0–{max_tier_add} olmalı")
    if args.hp_growth is not None and (not math.isfinite(args.hp_growth) or args.hp_growth <= 0):
        parser.error("--hp-growth sonlu ve sıfırdan büyük olmalı")
    if not args.out.resolve().is_relative_to(M.ROOT) or args.out.resolve() == D.CACHE:
        parser.error("--out proje içinde bir sonuç dosyasını göstermeli")
    if args.artifact and not args.recipe:
        parser.error("--artifact için --recipe gerekli")
    if args.artifact:
        owned_ids = set().union(*(M.ARTIFACTS[k] for k in ("keep", "new", "start")))
        if unknown := sorted(set(args.artifact) - owned_ids):
            parser.error(f"Bilinmeyen eser: {', '.join(unknown)}")
    variants = M.VARIANTS if args.variant == "both" else (args.variant,)
    try:
        if args.write_cache:
            recipes = D.dps_rows(tuple(sorted(M.SPEC["runes"])), 5, True)
            write_json(D.CACHE, {"source_sha256": D.cache_key(), "scenarios": D.SCENARIOS, "recipes": recipes})
        result = calculate(args.maps, tiers, list(dict.fromkeys(args.army or ["focused"])), variants,
                           args.account == "veteran", args.hp_growth, args.grade_cap, args.geometry, args.refresh_sim)
        if args.recipe:
            result["python_recipe"] = {"recipe": args.recipe, "base": D.measure_recipe(args.recipe)}
            if args.artifact:
                result["python_recipe"].update(artifacts=args.artifact,
                                               with_artifacts=D.measure_recipe(args.recipe, args.artifact))
        write_json(args.out, result)
    except (ValueError, OSError, OverflowError, KeyError, TypeError) as exc:
        parser.error(str(exc))
    print("Ordu       Ölçek    +K  H   Dalga   Kule       EHP   Kapasite   EHP/Kap.")
    for scenario in result["scenarios"]:
        for row in scenario["rows"]:
            if len(args.maps) == 1 or row["wave"] in (1, len(M.schedule(row["map"]))):
                pressure = "—" if row["ratio"] is None else f"{row['ratio']:.2f}"
                print(f"{scenario['army']:<10} {scenario['variant']:<8} {scenario['tier_add']:>2}"
                      f"  {row['map']:>2} {row['wave']:>6} {row['towers']:>6} {row['ehp']:>9.1f}"
                      f" {row['capacity']:>10.1f} {pressure:>10}")
    print(f"JSON  {args.out.resolve().relative_to(M.ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

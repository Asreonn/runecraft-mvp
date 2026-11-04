#!/usr/bin/env python3
"""Bounded, one-process AP6 coefficient experiment using the Python reference.

No source data is changed. Run under ``timeout 180 nice -n 10 python3 ...``.
The reference deliberately excludes Godot's runtime pace, grid, fog and economy
purchase bot; these rows isolate graft coefficients, not wave acceptance.
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "rules/python"))
import resolver  # noqa: E402
import sim  # noqa: E402


def use_spec(spec):
    """Sim's module-level constants and its imported compiler share one spec."""
    sim.SPEC = spec
    sim.REF = spec["reference"]
    sim.BUD = spec["budgets"]
    sim.INTER = {item["id"]: item for item in spec["interactions"]}
    sim.compile_recipe = lambda recipe: resolver.compile_recipe(recipe, spec)


class ObservedWorld(sim.World):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.frozen_seconds = 0.0
        self.prevented_walk_seconds = 0.0
        self.alive_seconds = 0.0

    def step(self):
        # Sample at the beginning of a step, before movement, matching status
        # ownership. This is person-time, not a count of overlapping freezes.
        for enemy in self.alive():
            self.alive_seconds += self.dt
            if self.t < max(enemy.frozen_until, enemy.stun_until):
                self.prevented_walk_seconds += self.dt
                if self.t < enemy.frozen_until:
                    self.frozen_seconds += self.dt
            else:
                slow = max([item["pct"] for item in enemy.get("slow")] + [0.0])
                self.prevented_walk_seconds += min(0.8, slow) * self.dt
        super().step()


def picked_adaptation(node, spec, root=True):
    """Explicitly rebuild legacy stress as 24 selected-ability nodes.

    The original fixture exports multiple abilities. For each donor choose its
    open ability with the largest authored branch (highest unlock breaks ties),
    then attach its other children there. This is a NEW stress recipe, not a
    claim that old saves or the crafting migration perform this transformation.
    """
    result = copy.deepcopy(node)
    if not root:
        available = [a for a in spec["runes"][node.rune]["abilities"] if a["grade"] <= node.grade]
        chosen = max(available, key=lambda a: (sum(k.size() for k in node.grafts.get(a["id"], [])), a["grade"]))
        result.pick = chosen["id"]
        children = [child for branch in node.grafts.values() for child in branch]
        result.grafts = {result.pick: [picked_adaptation(child, spec, False) for child in children]} if children else {}
    else:
        result.grafts = {key: [picked_adaptation(child, spec, False) for child in children] for key, children in node.grafts.items()}
    return result


def cases(spec):
    rows = [
        ("single_hit", "fire3{fire_hit:[water3:water_hit]}"),
        ("single_dot", "fire3{burn:[electric3:electric_hit]}"),
        ("single_status", "water3{wet:[electric3:electric_hit]}"),
        ("single_field", "fire3{fire_trail:[electric3:electric_hit]}"),
        ("single_control", "fire3{fire_hit:[ice2:chill]}"),
        ("af2", "ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}"),
        ("nested_4", "fire5{fire_hit:[electric5:chain{chain:[fire5:fire_hit{fire_hit:[water5:water_hit]}]}]}"),
        ("mini_summon", "fire3{fire_hit:[golem3:ground_slam]}"),
    ]
    for count in (1, 3, 8, 16):
        rows.append((f"siblings_damage_{count}", "fire3{fire_hit:[" + ",".join(["water3:water_hit"] * count) + "]}"))
    for count in (1, 3, 8):
        rows.append((f"siblings_mana_{count}", "fire3{fire_hit:[" + ",".join(["mana3:mana_siphon"] * count) + "]}"))
    rows.append(("nested_mana", "fire3{burn:[electric3:chain{chain:[mana3:mana_siphon]}]}"))
    scenarios = json.loads((ROOT / "rules/python/scenarios.json").read_text())["scenarios"]
    stress = next(row for row in scenarios if row["id"] == "stress-24")["towers"][0]
    rows.append(("stress24_legacy", stress))
    adapted = picked_adaptation(resolver.parse(stress, spec), spec)
    assert adapted.size() == 24
    rows.append(("stress24_picked_rebuild", resolver.canonical(adapted, spec)))
    save = json.loads((ROOT / "tests/artifacts/am4/player-save.json").read_text())
    rows.append(("player_save", resolver.canonical(resolver.Node.from_json(save["towers"][0]["rune"]), spec)))
    return rows


def measure(recipe, spec, seconds, count):
    use_spec(spec)
    world = ObservedWorld([recipe], hp=1e7, count=count, seconds=seconds)
    stats = world.run()
    cost = resolver.cost(recipe, spec)
    return {
        "damage": stats["damage"], "dps": stats["damage"] / seconds,
        "mana": stats["mana"], "frozen_events": stats["frozen"],
        "frozen_person_seconds": world.frozen_seconds,
        "frozen_share": world.frozen_seconds / max(world.alive_seconds, 1e-9),
        "prevented_walk_person_seconds": world.prevented_walk_seconds,
        "control_share": world.prevented_walk_seconds / max(world.alive_seconds, 1e-9),
        "kills": stats["kills"], "leaks": stats["leaked"],
        "max_budget_used": stats["max_budget_used"], "max_generation": stats["max_gen"],
        "rejected_events": stats["rejected_events"],
        "cost": cost, "dps_per_1000_mana": stats["damage"] / seconds / cost["total_mana"] * 1000,
    }


def model(source, depth, width, carriers, economy_depth=None):
    spec = copy.deepcopy(source)
    spec["coefficients"]["depth_damage"] = depth
    spec["coefficients"]["width_decay"] = width
    if economy_depth is not None:
        spec["coefficients"]["depth_economy"] = economy_depth
    if carriers == "old":
        for key, val in {"dot_tick": 0.35, "status_apply": 0.5, "field": 0.2}.items():
            spec["carriers"][key]["coef"] = val
    return spec


def attach_deltas(row, host):
    row["host_alone"] = host
    row["damage_gain_pct"] = 100 * (row["damage"] / host["damage"] - 1) if host["damage"] > 0 else None
    row["control_gain_person_seconds"] = row["prevented_walk_person_seconds"] - host["prevented_walk_person_seconds"]
    row["mana_gain"] = row["mana"] - host["mana"]
    row["additional_cost_mana"] = row["cost"]["total_mana"] - host["cost"]["total_mana"]


def write_markdown(data, out):
    def pct(value):
        return f"%{value:.1f}" if value is not None else "ölçülemedi"
    lines = ["# AP6 — aşı katsayısı taraması", "",
             "Tek süreçli Python referansı; dalga/bot kabulü değildir. Godot hızı, keşif ve karo seçimi modellenmez.",
             f"{data['metadata']['count']} ölümsüz hedef (HP 10 milyon), {data['metadata']['seconds']} sn, aynı yerleşim. Donma ve yavaşlatma kişi-zamanı adım başında örneklenir.", "",
             "Eski olay katsayıları tik 0,35 / durum 0,50 / alan 0,20; güncel değerler doğrudan spec'ten okunur. Her karşılaştırmada ekonomi derinliği spec değerinde sabittir; ayrı ekonomi taraması aşağıdadır.", "",
             "## Derinlik ve genişlik (güncel olay katsayıları)", "",
             "| Derinlik | Genişlik | Tek hasar aşısı artışı | İç içe 4 düğüm DPS | 3 kardeş DPS | 8 kardeş DPS | 24 seçilmiş düğüm DPS | 24 düğüm mana maliyeti |",
             "|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for entry in data["models"]:
        if entry["carriers"] != "current":
            continue
        rows = {row["id"]: row for row in entry["rows"]}
        lines.append(f"| {entry['depth']:.2f} | {entry['width']:.2f} | {pct(rows['single_hit']['damage_gain_pct'])} | {rows['nested_4']['dps']:.2f} | {rows['siblings_damage_3']['dps']:.2f} | {rows['siblings_damage_8']['dps']:.2f} | {rows['stress24_picked_rebuild']['dps']:.2f} | {rows['stress24_picked_rebuild']['cost']['total_mana']} |")
    lines += ["", "## Olay katsayısı (spec derinlik/genişliği)", "",
              "| Model | Yanma tikine elektrik DPS | Islatmaya elektrik DPS | İz tikine elektrik DPS | AF2 DPS | AF2 donmuş zaman | AF2 kontrol zamanı | Derin Mana geliri |", "|---|---:|---:|---:|---:|---:|---:|---:|"]
    for entry in data["models"]:
        if entry["depth"] != data["metadata"]["source_depth"] or entry["width"] != data["metadata"]["source_width"]:
            continue
        rows = {row["id"]: row for row in entry["rows"]}
        lines.append(f"| {entry['carriers']} | {rows['single_dot']['dps']:.2f} | {rows['single_status']['dps']:.2f} | {rows['single_field']['dps']:.2f} | {rows['af2']['dps']:.2f} | %{rows['af2']['frozen_share']*100:.2f} | %{rows['af2']['control_share']*100:.2f} | {rows['nested_mana']['mana']:.2f} |")
    lines += ["", "## Ekonomi derinliği (diğer ayarlar güncel spec)", "",
              "| Mana derinliği | Tek Mana aşısı geliri | 3 kardeş geliri | 8 kardeş geliri | Derin Mana geliri |", "|---:|---:|---:|---:|---:|"]
    for entry in data["economy_depth_models"]:
        rows = {row["id"]: row for row in entry["rows"]}
        lines.append(f"| {entry['economy_depth']:.2f} | {rows['siblings_mana_1']['mana']:.2f} | {rows['siblings_mana_3']['mana']:.2f} | {rows['siblings_mana_8']['mana']:.2f} | {rows['nested_mana']['mana']:.2f} |")
    lines += ["", "## Yorum ve sınırlar", "",
              "Genişlik zayıflaması aynı tür katkının geometrik toplamını sınırlar: 0,75 ile üst sınır en güçlü aşının 4 katı; 0,90 ile 10 katı; 1,00 ile rün sayısıyla sınırsız artar. Uygulama bütçesi bu tavanın yerine geçmez: tek hedefe aynı payload içindeki sayısız hasar işlemi tek uygulama sayılır.",
              "Derinlik 1,00 yapmak yalnız tek aşıyı etkilemez; derin taşıyıcının taşıdığı ve kendi eklediği güç birlikte büyür. Ham satırlardaki DPS/maliyet, derin tarifin yüksek bedelini görünür tutar. Kayıtlı 24 düğümlü özgün tarif eski çok-yetenekli biçimdir; 'picked_rebuild' ayrı, açıkça yeniden yazılmış bir stres tarifidir, kayıt göçü değildir.",
              "Mana karşılaştırması hasardan kazanılan gerçek simülasyon geliridir; derlenmiş oran sabitken hasarın artması geliri de artırabilir. Satın alma, yeniden yatırım ve dalga ekonomisi bu deneyin dışında; ana rapordaki bot sonucu gereklidir.", "",
              f"Süre: {data['metadata']['elapsed_seconds']:.3f} sn; tüm tam tarifler, host sonuçları, maliyetler ve kaynak SHA-256 değerleri `{out.name}` içindedir.", ""]
    out.with_suffix(".md").write_text("\n".join(lines))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--spec", type=Path, default=ROOT / "data/rune_mechanics_v1.json")
    parser.add_argument("--out", type=Path, default=ROOT / "tests/artifacts/army_balance/ap6.json")
    parser.add_argument("--seconds", type=float, default=14.0)
    parser.add_argument("--count", type=int, default=8)
    args = parser.parse_args()
    if not 0 < args.seconds <= 60 or not 1 <= args.count <= 32:
        parser.error("bounded probe requires seconds in (0,60], count in [1,32]")
    started = time.perf_counter()
    paths = [args.spec, ROOT / "rules/python/resolver.py", ROOT / "rules/python/sim.py", Path(__file__), ROOT / "rules/python/scenarios.json", ROOT / "tests/artifacts/am4/player-save.json"]
    def source_hashes():
        return {str(path.relative_to(ROOT) if path.is_relative_to(ROOT) else path): hashlib.sha256(path.read_bytes()).hexdigest() for path in paths}
    hashes = source_hashes()
    source = resolver.load_spec(args.spec)
    recipes = cases(source)
    # Add the actual source values if tuning selected values outside the named
    # matrix, so the event comparison always has a measured current row.
    depths = sorted({0.72, 0.8, 0.9, 1.0, float(source['coefficients']['depth_damage'])})
    widths = sorted({0.75, 0.9, 1.0, float(source['coefficients']['width_decay'])})
    models = []
    for depth in depths:
        for width in widths:
            for carriers in ("old", "current"):
                spec = model(source, depth, width, carriers)
                host_cache = {}
                rows = []
                for name, recipe in recipes:
                    root = resolver.parse(recipe, spec)
                    host_recipe = f"{root.rune}{root.grade}"
                    if host_recipe not in host_cache:
                        host_cache[host_recipe] = measure(host_recipe, spec, args.seconds, args.count)
                    row = measure(recipe, spec, args.seconds, args.count)
                    attach_deltas(row, host_cache[host_recipe])
                    row.update(id=name, recipe=recipe, host_recipe=host_recipe)
                    rows.append(row)
                models.append({"depth": depth, "width": width, "carriers": carriers, "rows": rows})
    economy_models = []
    for economy_depth in (0.72, 0.8, 0.9, 1.0):
        spec = copy.deepcopy(source)
        spec['coefficients']['depth_economy'] = economy_depth
        rows = []
        for name, recipe in recipes:
            if "mana" not in name:
                continue
            row = measure(recipe, spec, args.seconds, args.count)
            row.update(id=name, recipe=recipe)
            rows.append(row)
        economy_models.append({"economy_depth": economy_depth, "rows": rows})
    end_hashes = source_hashes()
    data = {
        "metadata": {"source_hashes": hashes, "source_unchanged_during_probe": hashes == end_hashes,
                     "end_source_hashes": end_hashes, "seconds": args.seconds, "count": args.count,
                     "source_depth": source['coefficients']['depth_damage'], "source_width": source['coefficients']['width_decay'],
                     "source_carriers": {key: source['carriers'][key]['coef'] for key in ('dot_tick', 'status_apply', 'field')},
                     "source_economy_depth": source['coefficients'].get('depth_economy', source['coefficients']['depth_damage']),
                     "reference_only": True, "runtime_scale_modeled": False, "models": len(models), "case_count": len(recipes),
                     "elapsed_seconds": time.perf_counter() - started},
        "models": models, "economy_depth_models": economy_models,
    }
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    write_markdown(data, args.out)
    print(json.dumps({"out": str(args.out), "models": len(models), "cases": len(recipes), "elapsed_seconds": data['metadata']['elapsed_seconds']}))


if __name__ == "__main__":
    main()

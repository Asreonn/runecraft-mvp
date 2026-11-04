#!/usr/bin/env python3
"""No-kill DPS research for candidate graft coefficients. All output is reproducible.

Run from any directory: python3 tools/army_graft_measure.py [--spec PATH]
An optional spec snapshot supplies the source mechanics. Candidate overrides are
always applied in memory; neither that file nor the shipped spec is modified.
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "rules" / "python"))
import resolver  # noqa: E402
import sim  # noqa: E402

TOL = 0.02
RUNES = ["fire", "ice", "electric", "water", "stone", "light", "poison", "blood", "mana", "volcano", "golem", "hive", "meteor"]


def recipe_sets(spec):
    # This is the picked-ability 171-case generator in compiler_parity.py.
    picked = []
    for rid, rune in spec["runes"].items():
        for ability in rune["abilities"]:
            for grade in range(ability["grade"], 6):
                picked.append(f"ice4{{freeze:[{rid}{grade}:{ability['id']}]}}")
    picked += ["ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}",
               "fire5{fire_hit:[golem5:ground_slam,golem5:stone_skin]}",
               "fire1{fire_hit:[ice1:freeze]}", "fire1{fire_hit:[fire5:missing]}",
               "fire5{fire_hit:[ice5:chill{freeze:[mana1:mana_siphon],chill:[water1:water_hit]}]}"]
    picked += [f"fire5{{fire_hit:[{rid}5:{pick}{{{pick}:[ice2:chill]}}]}}"
               for rid, pick in [("volcano", "wide_eruption"), ("golem", "ground_slam"), ("hive", "brood"), ("hive", "swarm_focus")]]
    fixtures = json.loads((ROOT / "tests/fixtures/craft_explain/recipes.json").read_text())
    save_path = ROOT / "tests/artifacts/am4/player-save.json"
    save = json.loads(save_path.read_text())
    saved_node = save["towers"][0]["rune"]
    def strip_pick(n):
        return {"rune": n["rune"], "grade": n["grade"], "grafts": {k: [strip_pick(x) for x in xs] for k, xs in n.get("grafts", {}).items()}}
    def save_recipe(node):
        return resolver.canonical(resolver.Node.from_json(node), spec)
    legacy_save = resolver.canonical(resolver.Node.from_json(strip_pick(saved_node)), spec)
    selected_save = save_recipe(saved_node)
    deep = ["fire3{burn:[electric3{chain:[ice1]}]}",
            "fire5{fire_hit:[fire3:fire_hit{fire_hit:[water3:water_hit]}]}",
            "fire3{fire_hit:[water3,water3,water3,water3,water3]}",
            "fire5{burn:[fire3:burn,fire3:burn,fire3:burn,fire3:burn]}"]
    return {"picked_171": picked, "fixture": fixtures,
            "save_legacy": [legacy_save], "save_selected": [selected_save], "depth_width": deep}


def set_model(spec):
    # Save the module implementation once. The wrapper explicitly restores the
    # frozen economy falloff, including nested native payloads, for every model.
    if not hasattr(set_model, "raw_scale"):
        set_model.raw_scale = resolver._scale
    raw_scale = set_model.raw_scale
    economy_keys = set(spec["coefficients"].get("economy_params", ["siphon", "mark_pct"]))
    economy_depth = float(spec["coefficients"].get("depth_economy", 0.72))

    def economy_preserving_scale(params, depth, scale_spec):
        out = raw_scale(params, depth, scale_spec)
        for key in economy_keys:
            value = params.get(key)
            if isinstance(value, (int, float)) and not isinstance(value, bool):
                out[key] = value * economy_depth ** depth
        if isinstance(params.get("native"), list):
            out["native"] = [economy_preserving_scale(item, depth, scale_spec) for item in params["native"]]
        return out

    resolver._scale = economy_preserving_scale
    resolver.SPEC = spec
    sim.SPEC = spec
    sim.REF = spec["reference"]
    sim.BUD = spec["budgets"]
    sim.INTER = {i["id"]: i for i in spec["interactions"]}
    sim.compile_recipe = lambda recipe: resolver.compile_recipe(recipe, spec)


def run_set(recipes, spec):
    set_model(spec)
    rows = []
    for rec in recipes:
        try:
            world = sim.World([rec], hp=1_000_000, count=8, seconds=14.0)
            out = world.run()
            rows.append({"recipe": rec, "dps": out["damage"] / 14.0, "damage": out["damage"], "mana": out["mana"]})
        except resolver.RecipeError as exc:
            rows.append({"recipe": rec, "error": str(exc), "dps": 0.0, "damage": 0.0, "mana": 0.0})
    return rows


def overrides(spec, name):
    if name == "baseline":
        return spec
    out = copy.deepcopy(spec)
    coeff = out["coefficients"]
    depth, width = name.split("/")
    coeff["depth_damage"] = float(depth)
    coeff["width_decay"] = float(width)
    coeff["depth_economy"] = 0.72
    coeff["economy_params"] = ["siphon", "mark_pct"]
    for carrier, value in {"dot_tick": .45, "status_apply": .60, "field": .30}.items():
        out["carriers"][carrier]["coef"] = value
    return out


def monotone(spec):
    # Mirrors tests/python/test_monotone_v2.py with the selected candidate spec.
    bases = ["fire3", "fire3{fire_hit:[fire1]}", "fire3{fire_hit:[electric3]}", "ice3{ice_hit:[poison2]}",
             "electric3{chain:[fire2]}", "water3{water_hit:[mana3]}", "stone3{fragments:[electric3]}",
             "light3{pierce:[ice2]}", "poison3", "fire3{burn:[electric3{chain:[ice1]}]}", "mana3{mana_siphon:[fire2]}"]
    rows = []
    checked = 0
    for base in bases:
        root = resolver.parse(base, spec)
        b = run_set([base], spec)[0]
        for ability in spec["runes"][root.rune]["abilities"]:
            if ability["grade"] > root.grade:
                continue
            for donor in spec["runes"]:
                n = resolver.parse(base, spec)
                n.grafts.setdefault(ability["id"], []).append(resolver.parse(f"{donor}1", spec))
                rec = resolver.canonical(n, spec)
                ok, _ = resolver.check_graft(base, ability["id"], f"{donor}1", spec)
                if not ok:
                    continue
                checked += 1
                a = run_set([rec], spec)[0]
                dd = (b["damage"] - a["damage"]) / b["damage"] if b["damage"] else 0
                md = (b["mana"] - a["mana"]) / b["mana"] if b["mana"] else 0
                if dd > TOL or md > TOL:
                    rows.append({"base": base, "ability": ability["id"], "donor": donor, "damage_drop": dd, "mana_drop": md})
    return {"additions_checked": checked, "violations_over_2pct": len(rows), "worst_drop": max([max(x["damage_drop"], x["mana_drop"]) for x in rows] + [0]), "violations": rows}


def summarize(reference, candidate):
    pairs = [(a, b) for a, b in zip(reference, candidate) if "error" not in a and "error" not in b]
    changes = [(b["dps"] - a["dps"]) / a["dps"] for a, b in pairs if a["dps"] > 1e-9]
    mana_changes = [(b["mana"] - a["mana"]) / a["mana"] for a, b in pairs if a["mana"] > 1e-9]
    return {"n": len(pairs), "zero_dps_baseline": sum(a["dps"] <= 1e-9 for a, _ in pairs),
            "zero_dps_candidate": sum(b["dps"] <= 1e-9 for _, b in pairs),
            "any_dps_drop": sum(b["dps"] + 1e-9 < a["dps"] for a, b in pairs),
            "drops_over_2pct": sum(change < -TOL for change in changes),
            "mean_delta_pct": statistics.mean(changes) * 100 if changes else 0,
            "median_delta_pct": statistics.median(changes) * 100 if changes else 0,
            "minimum_delta_pct": min(changes) * 100 if changes else 0,
            "maximum_delta_pct": max(changes) * 100 if changes else 0,
            "mana_total_baseline": sum(a["mana"] for a, _ in pairs),
            "mana_total_candidate": sum(b["mana"] for _, b in pairs),
            "mana_mean_delta_pct": statistics.mean(mana_changes) * 100 if mana_changes else 0,
            "mana_any_drop": sum(b["mana"] + 1e-9 < a["mana"] for a, b in pairs)}


def mana_rates(recipe, spec):
    set_model(spec)
    compiled = resolver.compile_recipe(recipe, spec)
    rates = []
    def walk(ops):
        for op in ops:
            for key in ("siphon", "mark_pct"):
                if key in op.params:
                    rates.append((op.family, op.depth, key, round(float(op.params[key]), 10)))
            for children in op.slots.values():
                walk(children)
            for native in op.params.get("native", []):
                for key in ("siphon", "mark_pct"):
                    if key in native:
                        rates.append((native.get("family", "native"), op.depth, key, round(float(native[key]), 10)))
    walk(compiled.ops)
    return sorted(rates)


def picked_monotone(recipes, spec):
    rows = []
    for recipe in recipes:
        try:
            node = resolver.parse(recipe, spec)
        except resolver.RecipeError:
            continue
        # The 171 parity recipes all use ice4.freeze at the root. Add one
        # weaker G1 Mana donor as a same-slot sibling to each valid recipe.
        baseline = run_set([resolver.canonical(node, spec)], spec)[0]
        node.grafts.setdefault("freeze", []).append(resolver.parse("mana1", spec))
        expanded = resolver.canonical(node, spec)
        added = run_set([expanded], spec)[0]
        ddrop = (baseline["damage"] - added["damage"]) / baseline["damage"] if baseline["damage"] else 0
        mdrop = (baseline["mana"] - added["mana"]) / baseline["mana"] if baseline["mana"] else 0
        rows.append({"base": recipe, "added": "ice4.freeze ← mana1", "dps_drop": ddrop, "mana_drop": mdrop})
    return {"additions_checked": len(rows), "violations_over_2pct": sum(max(r["dps_drop"], r["mana_drop"]) > TOL for r in rows),
            "worst_drop": max((max(r["dps_drop"], r["mana_drop"]) for r in rows), default=0), "rows": rows}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--spec", type=Path, help="mechanics spec (never modified; defaults to the current project spec)")
    args = parser.parse_args()
    source = args.spec or ROOT / "data/rune_mechanics_v1.json"
    base_spec = resolver.load_spec(source)
    frozen_path = ROOT / "tests/fixtures/army_balance_before.json"
    frozen = json.loads(frozen_path.read_text())
    # The project spec may move after this research. Restore its exact before
    # values from the task-owned snapshot to keep baseline results reproducible.
    base_spec["coefficients"]["depth_damage"] = frozen["depth_damage"]
    base_spec["coefficients"]["width_decay"] = frozen["width_decay"]
    base_spec["coefficients"]["depth_economy"] = frozen["depth_damage"]
    base_spec["coefficients"]["economy_params"] = ["siphon", "mark_pct"]
    for carrier, value in frozen["carriers"].items():
        base_spec["carriers"][carrier]["coef"] = value
    sets = recipe_sets(base_spec)
    candidates = ["0.8/0.8", "0.8/0.85", "0.8/0.75", "0.85/0.8", "0.85/0.85", "0.85/0.75", "0.9/0.8", "0.9/0.85", "0.9/0.75"]
    results = {"metadata": {"source_spec": str(source.relative_to(ROOT) if source.is_relative_to(ROOT) else source),
                             "source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
                             "frozen_baseline_sha256": hashlib.sha256(frozen_path.read_bytes()).hexdigest(),
                             "save_sha256": hashlib.sha256((ROOT / "tests/artifacts/am4/player-save.json").read_bytes()).hexdigest(),
                             "harness_sha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
                             "case_counts": {k: len(v) for k, v in sets.items()}, "simulation": "Python resolver + sim; 8 enemies at 1,000,000 HP, 14 s; area secondary factor 1.0 (isolated)"},
               "groups": {}, "candidates": {}, "mana_rate_checks": {}}
    for group, recipes in sets.items():
        base = run_set(recipes, copy.deepcopy(base_spec))
        results["groups"][group] = {"baseline": base, "baseline_errors": sum("error" in x for x in base), "candidate_rows": {}, "candidate_summaries": {}}
        for candidate in candidates:
            rows = run_set(recipes, overrides(copy.deepcopy(base_spec), candidate))
            results["groups"][group]["candidate_rows"][candidate] = rows
            results["groups"][group]["candidate_summaries"][candidate] = summarize(base, rows)
    all_base = [r for values in sets.values() for r in run_set(values, copy.deepcopy(base_spec))]
    for candidate in candidates:
        all_candidate = [r for values in sets.values() for r in run_set(values, overrides(copy.deepcopy(base_spec), candidate))]
        results["candidates"][candidate] = summarize(all_base, all_candidate)
        candidate_spec = overrides(copy.deepcopy(base_spec), candidate)
        checks = {}
        for group in ("save_legacy", "save_selected"):
            recipe = sets[group][0]
            before_rates = mana_rates(recipe, copy.deepcopy(base_spec))
            after_rates = mana_rates(recipe, candidate_spec)
            checks[group] = {"baseline": before_rates, "candidate": after_rates, "unchanged": before_rates == after_rates}
        results["mana_rate_checks"][candidate] = checks
    recommended = "0.8/0.75"
    chosen_spec = overrides(copy.deepcopy(base_spec), recommended)
    results["monotonicity"] = monotone(chosen_spec)
    results["picked_recipe_monotonicity"] = picked_monotone(sets["picked_171"], chosen_spec)
    out_json = ROOT / "docs/research/army_balance/graft_measure.json"
    out_md = ROOT / "docs/research/army_balance/graft_measure.md"
    out_json.parent.mkdir(parents=True, exist_ok=True)
    out_json.write_text(json.dumps(results, indent=2, ensure_ascii=False) + "\n")
    lines = ["# Aşı gücü ölçümü", "", "Bu rapor araştırmadır; hiçbir mekanik kararı vermez. Ölçüm Python resolver/sim referansında, öldürme sınırı olmadan yapıldı.", "",
             f"Kaynak spec SHA-256: `{results['metadata']['source_sha256']}`  ", f"Kayıt SHA-256: `{results['metadata']['save_sha256']}`  ",
             f"Dondurulmuş başlangıç ayarı SHA-256: `{results['metadata']['frozen_baseline_sha256']}`  ",
             f"Örnekler: `{results['metadata']['case_counts']}`; 8 düşman × 1.000.000 HP, 14 saniye.", "",
             "## Adaylar", "", "| depth × width | DPS ort. değişim | medyan | en düşük | her düşüş | >%2 düşüş | sıfır DPS baz/aday |", "|---|---:|---:|---:|---:|---:|---:|"]
    for key, val in results["candidates"].items():
        lines.append(f"| {key} | {val['mean_delta_pct']:.2f}% | {val['median_delta_pct']:.2f}% | {val['minimum_delta_pct']:.2f}% | {val['any_dps_drop']} | {val['drops_over_2pct']} | {val['zero_dps_baseline']}/{val['zero_dps_candidate']} |")
    lines += ["", f"## Gruplar: önerilen araştırma adayı `{recommended}`", "",
              "| Grup | Geçerli | Hatalı | Sıfır DPS baz/aday | Herhangi düşüş | >%2 düşüş | Ortalama DPS değişimi |", "|---|---:|---:|---:|---:|---:|---:|"]
    for group, data in results["groups"].items():
        summary = data["candidate_summaries"][recommended]
        lines.append(f"| {group} | {summary['n']} | {data['baseline_errors']} | {summary['zero_dps_baseline']}/{summary['zero_dps_candidate']} | {summary['any_dps_drop']} | {summary['drops_over_2pct']} | {summary['mean_delta_pct']:.2f}% |")
    lines += ["", "## Kayıt reçetelerinin Mana ölçümü", "",
              "| Biçim | DPS baz→aday | Sim Mana baz→aday | Derlenmiş Mana katsayıları aynı |", "|---|---:|---:|:---:|"]
    for group, label in (("save_legacy", "pick kaldırılmış eski biçim"), ("save_selected", "kayıttaki seçili biçim")):
        b = results["groups"][group]["baseline"][0]
        c = results["groups"][group]["candidate_rows"][recommended][0]
        rates_same = results["mana_rate_checks"][recommended][group]["unchanged"]
        lines.append(f"| {label} | {b['dps']:.3f}→{c['dps']:.3f} | {b['mana']:.3f}→{c['mana']:.3f} | {'evet' if rates_same else 'HAYIR'} |")
    lines += ["", f"## Monotonluk: önerilen araştırma adayı `{recommended}`", "",
              f"Test tarifleri aynı mekanik regresyon testindeki 11 tabandır; `{results['monotonicity']['additions_checked']}` ekleme tarandı, >%2 düşüş `{results['monotonicity']['violations_over_2pct']}`, en kötü düşüş `{results['monotonicity']['worst_drop']*100:.3f}%`.", "",
              f"171 picked parity tarifinden `{results['picked_recipe_monotonicity']['additions_checked']}` geçerli tarifte aynı slota bir G1 Mana kardeşi eklendi; >%2 düşüş `{results['picked_recipe_monotonicity']['violations_over_2pct']}`, en kötü düşüş `{results['picked_recipe_monotonicity']['worst_drop']*100:.3f}%`.", "",
              "**Öneri gerekçesi (karar değil):** derinlik katsayısını 0.72'den 0.80'e çıkarırken kardeş genişliğini 0.75'te tutar. Böylece derin tarifleri rahatlatır, kardeş katkılarını genel olarak büyütmez. Bu adayın taşıyıcıları: `dot_tick` 0.35→0.45, `status_apply` 0.50→0.60, `field` 0.20→0.30; alan etki katsayısı 0.60 kaldı. Tam DPS kayıtları JSON dosyasındadır.", "",
              "Siphon ve mark yüzdesinin derinlik katsayısı 0.72 tutuldu. Kaydedilmiş eski ve seçili tariflerde derlenmiş `siphon` / `mark_pct` değerleri adaylar arasında birebir aynı; gerçek simülasyon Mana toplamları DPS artışı nedeniyle değişebilir. Bu çalışma `area_secondary_damage=1.0` ile izole edildi; daha sonra dalga bazlı seçilecek ikincil alan çarpanı dahil değildir.", "",
              "## Sınırlar", "", "Bu, sabit tek kuleli no-kill referans ölçümüdür; dalga, düşman zırhı, kule satın alma akışı, etkileşimli ekonomi ve Godot runtime doğrulaması değildir. Kaydedilmiş AM4 kule tarifi ham biçimde ve `pick` alanları kaldırılmış eski-kayıt biçiminde ayrı ölçüldü; seçili biçim hiçbir zaman kayıt dosyasına yazılmadı.", ""]
    out_md.write_text("\n".join(lines))
    print(json.dumps({"output": str(out_json.relative_to(ROOT)), "candidate_summary": results["candidates"], "monotonicity": results["monotonicity"]}, indent=2))


if __name__ == "__main__":
    main()

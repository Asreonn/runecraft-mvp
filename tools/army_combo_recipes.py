#!/usr/bin/env python3
"""Enumerate AP5 scenarios, fixture trees, picked parity and the user's AM4 save.

This manifest keeps malformed test recipes and provenance separate from runnable
cases. No source save or fixture is rewritten. Run with --out inside the project.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'rules/python'))
import resolver

AF2 = 'ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}'

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--out', type=Path, default=ROOT / 'tests/artifacts/army_balance/combo-recipes.json')
    args = parser.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(ROOT):
        parser.error('output must stay inside project')
    cases, invalid, hashes = {}, [], {}
    attempted = {}
    prefix = re.compile(r'^(?:' + '|'.join(resolver.SPEC['runes']) + r')[1-9](?:$|[{:])')

    def add(recipes, source):
        if not recipes:
            return
        if isinstance(recipes, str):
            recipes = [recipes]
        attempted[source] = attempted.get(source, 0) + 1
        try:
            nodes = [resolver.parse(r) for r in recipes]
            canonical = [resolver.canonical(n) for n in nodes]
            for r in canonical:
                resolver.compile_recipe(r)
            hosts = [f'{n.rune}{n.grade}' for n in nodes]
            encoded = json.dumps(canonical, separators=(',', ':'))
            ident = hashlib.sha256(encoded.encode()).hexdigest()[:16]
            if ident not in cases:
                cases[ident] = dict(id=ident, recipes=canonical, hosts=hosts,
                    max_host_grade=max(n.grade for n in nodes),
                    has_graft=any(n.grafts for n in nodes), sources=[],
                    cost_mana=sum(resolver.cost(n)['total_mana'] for n in nodes),
                    host_cost_mana=sum(resolver.cost(r)['total_mana'] for r in hosts))
            cases[ident]['sources'].append(source)
        except (resolver.RecipeError, KeyError, TypeError, ValueError, RecursionError) as exc:
            invalid.append(dict(source=source, recipes=recipes, reason=str(exc)))

    def walk(value, source):
        if isinstance(value, str) and prefix.match(value):
            add(value, source)
        elif isinstance(value, dict):
            if isinstance(value.get('rune'), str) and 'grade' in value:
                try:
                    add(resolver.canonical(resolver.Node.from_json(value)), source)
                except (resolver.RecipeError, KeyError, TypeError, ValueError, AttributeError, RecursionError) as exc:
                    invalid.append(dict(source=source, node=value, reason=str(exc)))
                return
            for key, child in value.items():
                walk(child, f'{source}.{key}')
        elif isinstance(value, list):
            for index, child in enumerate(value):
                walk(child, f'{source}[{index}]')

    def load(path):
        hashes[path.relative_to(ROOT).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
        return json.loads(path.read_text())

    for path in sorted((ROOT / 'tests/fixtures').rglob('*.json')):
        try:
            walk(load(path), path.relative_to(ROOT).as_posix())
        except (json.JSONDecodeError, UnicodeDecodeError) as exc:
            invalid.append(dict(source=path.relative_to(ROOT).as_posix(), reason='invalid JSON: ' + str(exc)))
    scenarios = load(ROOT / 'rules/python/scenarios.json')['scenarios']
    for scenario in scenarios:
        add(scenario.get('towers', [scenario['recipe']] if 'recipe' in scenario else []), 'scenario:' + scenario['id'])
        if scenario.get('graft'):
            receiver, ability, donor = scenario['graft']
            add(receiver + '{' + ability + ':[' + donor + ']}', 'scenario_graft:' + scenario['id'])
        if scenario.get('compare_to'):
            add(scenario['compare_to'], 'scenario_compare:' + scenario['id'])
    parity = []
    for rid, rune in resolver.SPEC['runes'].items():
        for ability in rune['abilities']:
            for grade in range(ability['grade'], 6):
                parity.append(f"ice4{{freeze:[{rid}{grade}:{ability['id']}]}}")
    parity += ['ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}',
               'fire5{fire_hit:[golem5:ground_slam,golem5:stone_skin]}',
               'fire1{fire_hit:[ice1:freeze]}', 'fire1{fire_hit:[fire5:missing]}',
               'fire5{fire_hit:[ice5:chill{freeze:[mana1:mana_siphon],chill:[water1:water_hit]}]}']
    parity += [f'fire5{{fire_hit:[{rid}5:{pick}{{{pick}:[ice2:chill]}}]}}'
               for rid, pick in [('volcano', 'wide_eruption'), ('golem', 'ground_slam'), ('hive', 'brood'), ('hive', 'swarm_focus')]]
    for i, recipe in enumerate(parity):
        add(recipe, f'picked_parity:{i + 1:03d}')
    save = ROOT / 'tests/artifacts/am4/player-save.json'
    if save.exists():
        value = load(save)
        walk(value, save.relative_to(ROOT).as_posix())
        roots = [t['rune'] for t in value.get('towers', []) if isinstance(t.get('rune'), dict)]
        if roots:
            add([resolver.canonical(resolver.Node.from_json(n)) for n in roots], 'am4:full_saved_towers')
    else:
        invalid.append(dict(source='tests/artifacts/am4/player-save.json', reason='missing source save'))
    add(AF2, 'AF2:exact_user_recipe')
    data = dict(metadata=dict(generator='tools/army_combo_recipes.py',
        generator_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        source_sha256=hashes, scenario_count=len(scenarios), v4_scenario_count=sum(x['id'].startswith('v4-') for x in scenarios), picked_parity_input_count=len(parity),
        valid_unique_cases=len(cases), invalid_inputs=len(invalid),
        source_attempt_counts=attempted), cases=list(cases.values()), invalid=invalid)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    print(f'COMBO_MANIFEST_OK {out.relative_to(ROOT)} valid={len(cases)} invalid={len(invalid)} v4={data['metadata']['v4_scenario_count']} picked={len(parity)}')

if __name__ == '__main__':
    main()

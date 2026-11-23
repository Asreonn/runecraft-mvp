#!/usr/bin/env python3
"""Cross-engine compiler parity for every base/ability/donor and nested cases."""
from pathlib import Path
import copy
import json
import math
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'rules/python'))
import resolver


def equal(a, b):
    if isinstance(a, (float, int)) and isinstance(b, (float, int)):
        return math.isclose(a, b, rel_tol=1e-6, abs_tol=1e-6)
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(equal(a[k], b[k]) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(equal(x,y) for x,y in zip(a,b))
    return a == b


def main():
    recipes = set()
    for rid, rune in resolver.SPEC['runes'].items():
        for grade in range(1, 6):
            recipes.add(f'{rid}{grade}')
            for ability in rune['abilities']:
                if ability['grade'] > grade:
                    continue
                for donor in resolver.SPEC['runes']:
                    recipes.add(f'{rid}{grade}'+'{'+ability['id']+':['+donor+'1]}')
    recipes.update(['fire3{burn:[electric3{chain:[ice1]}]}',
                    'ice5{ice_shards:[electric3{chain:[ice2]}]}',
                    'fire3{fire_hit:[mana5,mana1,mana3]}',
                    'hive3{brood:[ice3]}',
                    'water3{push:[blood3]}',
                    'ice5{ice_shards:[electric3{chain:[ice3]}]}',
                    'ice5{freeze:[mana1]}',
                    'fire3{burn:[ice3]}',
                    'electric5{electric_hit:[water2]}',
                    'fire3{fire_hit:[golem3{golem_punch:[ice3]}]}',
                    'fire3{burn:[volcano4{lava_blob:[electric3{chain:[ice3]}]}]}',
                    'fire3{fire_hit:[hive3{beetle_bite:[ice3],brood:[water3]}]}',
                    'fire3{fire_hit:[meteor3{meteor_strike:[ice3]}]}',
                    'fire3{fire_hit:[golem3{golem_punch:[hive3{beetle_bite:[ice3]}]}]}',
                    'fire3{fire_hit:[water3,water3,water3,water3,water3]}'])
    # Altar marker, every base grade, nested unions, picked fields and mini payloads.
    recipes.update(f'{rid}{grade}!' for rid in resolver.SPEC['runes'] for grade in range(1, 6))
    recipes.update(['fire3!{burn:[electric3!{chain:[ice3!]}]}',
                    'fire3{fire_hit:[golem3!{golem_punch:[fire3:fire_trail]}]}',
                    'ice5!{freeze:[fire3:fire_trail!]}',
                    'fire3{fire_hit:[ice3!,water3]}'])
    recipes = sorted(recipes)
    artifacts = ROOT/'tests/artifacts'
    artifacts.mkdir(parents=True, exist_ok=True)
    inp, out = artifacts/'parity-recipes.json', artifacts/'parity-godot.json'
    inp.write_text(json.dumps(recipes))
    out.unlink(missing_ok=True)
    env = dict(os.environ)
    for key, folder in [('XDG_DATA_HOME','xdg-data'),('XDG_CONFIG_HOME','xdg-config'),('XDG_CACHE_HOME','xdg-cache')]:
        env[key] = str(artifacts/folder)
    p = subprocess.run([os.environ.get('GODOT_BIN','godot'), '--headless', '--path', str(ROOT),
                        '--script', 'res://tests/manual/compile_dump.gd', '--', str(inp), str(out)],
                       capture_output=True, text=True, env=env, timeout=120)
    (artifacts/'parity-engine.log').write_text(p.stdout+p.stderr)
    if p.returncode or 'SCRIPT ERROR' in p.stdout+p.stderr or not out.exists():
        raise RuntimeError('Godot compiler dump failed; see tests/artifacts/parity-engine.log')
    actual = json.loads(out.read_text())
    failures = []
    for recipe in recipes:
        try:
            expected = resolver.compile_recipe(recipe).to_json()
        except resolver.RecipeError as e:
            expected = {'error': e.code}
        if not equal(expected, actual.get(recipe)):
            failures.append({'recipe': recipe, 'python': expected, 'godot': actual.get(recipe)})
    (artifacts/'parity-failures.json').write_text(json.dumps(failures, indent=2))
    print(f'compiler parity: {len(recipes)-len(failures)}/{len(recipes)} recipes passed')
    picked = []
    for rid, rune in resolver.SPEC['runes'].items():
        for ability in rune['abilities']:
            for grade in range(ability['grade'], 6):
                picked.append('ice4{freeze:[' + rid + str(grade) + ':' + ability['id'] + ']}')
    picked += ['ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}',
               'fire5{fire_hit:[golem5:ground_slam,golem5:stone_skin]}',
               'fire1{fire_hit:[ice1:freeze]}', 'fire1{fire_hit:[fire5:missing]}',
               'fire5{fire_hit:[ice5:chill{freeze:[mana1:mana_siphon],chill:[water1:water_hit]}]}']
    picked += [f'fire5{{fire_hit:[{rid}5:{pick}{{{pick}:[ice2:chill]}}]}}' for rid,pick in [('volcano','wide_eruption'),('golem','ground_slam'),('hive','brood'),('hive','swarm_focus')]]
    inp.write_text(json.dumps(picked))
    out.unlink(missing_ok=True)
    p = subprocess.run([os.environ.get('GODOT_BIN','godot'), '--headless', '--path', str(ROOT),
                        '--script', 'res://tests/manual/compile_dump.gd', '--', str(inp), str(out)],
                       capture_output=True, text=True, env=env, timeout=120)
    (artifacts/'parity-picked-engine.log').write_text(p.stdout+p.stderr)
    if p.returncode or 'SCRIPT ERROR' in p.stdout+p.stderr or not out.exists():
        raise RuntimeError('Picked compiler dump failed; see parity-picked-engine.log')
    actual = json.loads(out.read_text())
    picked_failures = []
    for recipe in picked:
        try:
            expected = resolver.compile_recipe(recipe).to_json()
        except resolver.RecipeError as e:
            expected = {'error': e.code}
        if not equal(expected, actual.get(recipe)):
            picked_failures.append(dict(recipe=recipe, python=expected, godot=actual.get(recipe)))
    (artifacts/'parity-picked-failures.json').write_text(json.dumps(picked_failures, indent=2))
    print(f'picked compiler parity: {len(picked)-len(picked_failures)}/{len(picked)} recipes passed')
    # Test-only mechanics specification: shipped abilities stay untouched.
    spec = copy.deepcopy(resolver.SPEC)
    rune = spec['runes']['fire']
    rune['ops']['test_field'] = dict(family='CreateGroundField', r=1, dur=2, kind='test', native=[])
    for carrier in ('field_enter', 'field_exit'):
        rune['abilities'].append(dict(id='test_'+carrier, grade=5, tr='test', ops=['test_field'],
            slot='custom_'+carrier, carrier=carrier, exit_reasons=['died'], allow_dead=True))
    for carrier in ('field_enter', 'field_exit'):
        rune['abilities'].append(dict(id='test_trail_'+carrier, grade=3, tr='test', ops=['burn'],
            slot='trail_'+carrier, carrier=carrier))
    rune['ability_by_id'] = {a['id']: a for a in rune['abilities']}
    cases = ['fire5{test_'+carrier+':['+donor+'3]}'
             for carrier in ('field_enter','field_exit') for donor in spec['runes']]
    cases += ['fire5{test_field_enter:[electric3{chain:[ice3]}],test_field_exit:[water3{push:[blood3]}]}']
    cases += ['fire3{test_trail_'+carrier+':[electric3{chain:[stone1]}]}'
              for carrier in ('field_enter','field_exit')]
    override = artifacts/'parity-field-spec.json' 
    override.write_text(json.dumps(spec))
    inp.write_text(json.dumps(cases))
    out.unlink(missing_ok=True)
    p = subprocess.run([os.environ.get('GODOT_BIN','godot'), '--headless', '--path', str(ROOT),
                        '--script', 'res://tests/manual/compile_dump.gd', '--', str(inp), str(out), str(override)],
                       capture_output=True, text=True, env=env, timeout=120)
    (artifacts/'parity-field-engine.log').write_text(p.stdout+p.stderr)
    if p.returncode or 'SCRIPT ERROR' in p.stdout+p.stderr or not out.exists():
        raise RuntimeError('Field compiler dump failed; see parity-field-engine.log')
    actual = json.loads(out.read_text())
    field_failures = []
    for recipe in cases:
        compiled = resolver.compile_recipe(recipe, spec)
        expected = compiled.to_json()
        def metadata(ops, encoded):
            for op, item in zip(ops, encoded):
                item['slot_meta'] = op.slot_meta
                for slot in op.slots:
                    metadata(op.slots[slot], item['slots'][slot])
        metadata(compiled.ops, expected['ops'])
        if not equal(expected, actual.get(recipe)):
            field_failures.append(dict(recipe=recipe, python=expected, godot=actual.get(recipe)))
    (artifacts/'parity-field-failures.json').write_text(json.dumps(field_failures, indent=2))
    print(f'field compiler parity (test-only spec): {len(cases)-len(field_failures)}/{len(cases)} recipes passed')
    # Wind extends the approved 130 runtime matrix with 650 directed graft compiler cases.
    wind_cases = json.loads((ROOT/'tests/fixtures/wind/parity_recipes_650.json').read_text())
    assert len(wind_cases) == 650 and len(set(wind_cases)) == 650
    inp.write_text(json.dumps(wind_cases))
    out.unlink(missing_ok=True)
    p = subprocess.run([os.environ.get('GODOT_BIN','godot'), '--headless', '--path', str(ROOT),
                        '--script', 'res://tests/manual/compile_dump.gd', '--', str(inp), str(out)],
                       capture_output=True, text=True, env=env, timeout=120)
    (artifacts/'parity-wind-engine.log').write_text(p.stdout+p.stderr)
    if p.returncode or 'SCRIPT ERROR' in p.stdout+p.stderr or not out.exists():
        raise RuntimeError('Wind compiler dump failed; see parity-wind-engine.log')
    actual = json.loads(out.read_text())
    wind_failures = []
    for recipe in wind_cases:
        expected = resolver.compile_recipe(recipe).to_json()
        if not equal(expected, actual.get(recipe)):
            wind_failures.append(dict(recipe=recipe, python=expected, godot=actual.get(recipe)))
    (artifacts/'parity-wind-failures.json').write_text(json.dumps(wind_failures, indent=2))
    print(f'Wind directed compiler parity: {len(wind_cases)-len(wind_failures)}/{len(wind_cases)} recipes passed')
    return bool(failures or field_failures or picked_failures or wind_failures)


if __name__ == '__main__':
    sys.exit(main())

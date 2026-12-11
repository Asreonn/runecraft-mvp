"""Picked graft mode semantics, full picked-export parity and per-mode monotonicity."""
import contextlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'rules/python'))
import resolver
import compiler_parity
import test_monotone_v2 as monotone

MODES = ('picked',)
ART = ROOT / 'tests/artifacts/army_balance/graft_modes'


def flattened(ops):
    for op in ops:
        yield op
        for children in op.slots.values():
            yield from flattened(children)


def dump_recipes(recipes):
    ART.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='dump-', dir=ART) as run:
        run_dir = Path(run)
        inp, out = run_dir / 'recipes.json', run_dir / 'godot.json'
        inp.write_text(json.dumps(recipes))
        env = dict(os.environ)
        for key in ('XDG_DATA_HOME', 'XDG_CACHE_HOME', 'XDG_CONFIG_HOME'):
            env[key] = str(run_dir / key.lower())
        lock = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')
        command = ['flock', '-w', '1200', str(lock), 'timeout', '1200', 'nice', '-n', '10',
                   os.environ.get('GODOT_BIN', 'godot'), '--headless', '--path', str(ROOT),
                   '--script', 'res://tests/manual/graft_modes_dump.gd', '--', str(inp), str(out)]
        proc = subprocess.run(command, capture_output=True, text=True, env=env, timeout=2420)
        log = proc.stdout + proc.stderr
        (ART / 'engine.log').write_text(log)
        if proc.returncode != 0 or any(line.startswith(('ERROR:', 'SCRIPT ERROR:', 'Parse Error:')) for line in log.splitlines()):
            raise RuntimeError('Godot graft dump failed; see graft_modes/engine.log')
        actual = json.loads(out.read_text())
    if not isinstance(actual, dict) or set(actual) != {'picked', 'picked_plus_hit', 'all_open'}:
        raise ValueError('Godot graft dump has unexpected modes')
    for mode, rows in actual.items():
        if not isinstance(rows, dict) or set(rows) != set(recipes):
            raise ValueError(f'Godot graft dump has unexpected {mode} recipe coverage')
    return actual


def main():
    ART.mkdir(parents=True, exist_ok=True)
    original = resolver.SPEC.get('graft_pick_mode')
    recipes = set()
    for rid, rune in resolver.SPEC['runes'].items():
        for ability in rune['abilities']:
            for grade in range(ability['grade'], 6):
                for slot in ('fire_hit', 'burn'):
                    recipes.add(f'fire5{{{slot}:[{rid}{grade}:{ability["id"]}]}}')
                recipes.add(f'fire5{{fire_hit:[{rid}{grade}:{ability["id"]}{{{ability["id"]}:[ice3:freeze]}}]}}')
    recipes.update([
        'fire5{fire_hit:[ice5:chill{chill:[water1:water_hit],freeze:[electric3:chain]}]}',
        'fire5{burn:[fire3:fire_trail{fire_trail:[ice3:freeze]}]}',
        'fire5{fire_hit:[ice5:freeze,ice5:frost_nova,ice1:ice_hit]}',
        'ice5{ice_shards:[electric3{chain:[ice3]}]}',
        'fire1{fire_hit:[ice1:freeze]}',
    ])
    recipes = sorted(recipes)
    actual = dump_recipes(recipes)
    failures, totals = [], {}
    try:
        for mode in MODES:
            resolver.SPEC['graft_pick_mode'] = mode
            for recipe in recipes:
                try:
                    expected = resolver.compile_recipe(recipe).to_json()
                except resolver.RecipeError as exc:
                    expected = {'error': exc.code}
                if not compiler_parity.equal(expected, actual[mode][recipe]):
                    failures.append({'mode': mode, 'recipe': recipe, 'python': expected, 'godot': actual[mode][recipe]})
            totals[mode] = len(recipes)
            print(f'graft mode {mode}: {len(recipes)} parity recipes, {sum(f["mode"] == mode for f in failures)} failures', flush=True)
            # The existing broad no-kill monotonicity matrix, with picked donors
            # so each switch is actually exercised (legacy donors ignore it).
            old_add = monotone.add_donor
            def picked_add(recipe, ability, donor):
                node = resolver.parse(donor)
                node.pick = next(a['id'] for a in resolver.SPEC['runes'][node.rune]['abilities'] if a['grade'] == 1)
                return old_add(recipe, ability, resolver.canonical(node))
            monotone.add_donor = picked_add
            try:
                assert monotone.main() == 0, mode
            finally:
                monotone.add_donor = old_add
            (ART/f'monotone-{mode}.json').write_text((ROOT/'tests/artifacts/monotone_v2.json').read_text())
        # Strong control can change enemy movement/DoT exposure. Record this wider
        # diagnostic independently of the weak-G1 monotonicity contract.
        for mode in MODES:
            resolver.SPEC['graft_pick_mode'] = mode
            old_add = monotone.add_donor
            def advanced_add(recipe, ability, donor):
                node = resolver.parse(donor)
                node.grade = 5
                node.pick = resolver.SPEC['runes'][node.rune]['abilities'][-1]['id']
                return old_add(recipe, ability, resolver.canonical(node))
            monotone.add_donor = advanced_add
            log = io.StringIO()
            try:
                with contextlib.redirect_stdout(log):
                    monotone.main()
            finally:
                monotone.add_donor = old_add
            result = json.loads((ROOT/'tests/artifacts/monotone_v2.json').read_text())
            result['donor_policy'] = 'G5 highest open selected ability; diagnostic, includes control/movement changes'
            for row in result['violations']:
                ability, donor = row['added'].split(' ← ')
                node = resolver.parse(donor)
                node.grade = 5
                node.pick = resolver.SPEC['runes'][node.rune]['abilities'][-1]['id']
                row['added'] = ability + ' ← ' + resolver.canonical(node)
                row['recipe'] = advanced_add(row['base'], ability, donor)
            (ART/f'monotone-advanced-{mode}.json').write_text(json.dumps(result, indent=2))
            (ART/f'monotone-advanced-{mode}.log').write_text(log.getvalue())
            print(f'advanced diagnostic {mode}: {result["checked"]} additions, {len(result["violations"])} drops >2%, worst {result["worst_drop"]:.2%}', flush=True)

        # Under vNext, only the picked ability and its open slot are grafted.
        resolver.SPEC.pop('graft_pick_mode', None)
        default = resolver.compile_recipe('fire5{fire_hit:[ice5:chill]}').to_json()
        resolver.SPEC['graft_pick_mode'] = 'picked'
        assert default == resolver.compile_recipe('fire5{fire_hit:[ice5:chill]}').to_json()

        # The picked ability's own slot accepts grafts at depth 2
        ops = list(flattened(resolver.compile_recipe('fire5{fire_hit:[ice5:freeze{freeze:[electric3:chain]}]}').ops))
        assert any(o.depth == 2 and o.family == 'ChainTransfer' for o in ops)
        assert sum(o.depth == 1 and o.family == 'ApplyStatus' and o.params.get('status') == 'cold' for o in ops) == 1

        # An unpicked slot is ignored under picked mode
        ops_unpicked = list(flattened(resolver.compile_recipe('fire5{fire_hit:[ice5:chill{freeze:[electric3:chain]}]}').ops))
        assert not any(o.depth == 2 and o.family == 'ChainTransfer' for o in ops_unpicked)
    finally:
        if original is None:
            resolver.SPEC.pop('graft_pick_mode', None)
        else:
            resolver.SPEC['graft_pick_mode'] = original
        (ART/'failures.json').write_text(json.dumps(failures, indent=2))
        (ART/'totals.json').write_text(json.dumps(totals, indent=2))
    assert not failures, f'{len(failures)} parity failures; see {ART}/failures.json'


if __name__ == '__main__':
    main()

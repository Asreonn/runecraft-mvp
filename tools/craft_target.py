#!/usr/bin/env python3
"""Targeted crafting value test (BA2.6): 12x1 / 6x2 / 4x3 / 3x4 at a real camp start.

Design (the user's 2026-11-05 review):
1. Affordability is quoted in Python first; unaffordable layouts never start Godot.
2. The budget is what the measured profile player has at the band start: cash plus every
   mana / stone already invested in defence (towers, runes, combines, grafts, packs, bodies).
   Exploration and merchant joins are excluded. The layout is rebuilt from that budget.
3. 16 cases: 4 layouts x 2 recipe sets (generic / synergy) x 2 conditions (profile, seed, band).
4. Each case climbs an enemy-HP ladder (test only, never written to data) over the real
   five-wave camp until the band is lost: first-leak and first-loss multipliers compare power
   even when every layout wins at 1.0x.
5. Exploration runs at a coarse research step in parallel shards; `--validate` repeats each
   case's last-won and first-lost rungs at 1/60.

  python3 tools/craft_target.py --out tests/artifacts/craft_target/run1 --jobs 3
"""
from __future__ import annotations
import argparse, copy, hashlib, json, math, shutil, sys, threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
sys.path.insert(0, str(ROOT / 'rules/python'))
from balance_combat import run_probe, write_csv, project_output, LOCK  # noqa: E402
from resolver import Node, SPEC, graft_fee  # noqa: E402

DEFAULT_PROFILES = ROOT / 'tests/artifacts/balance_v15/profiles'
LAYOUTS = (('A', 12, 1, 'branch'), ('B', 6, 2, 'chain'), ('C', 4, 3, 'chain'), ('D', 3, 4, 'chain'))
WIDE = (('C', 4, 3, 'branch'), ('D', 3, 4, 'branch'))
PHASE20_FORMS = (
    # Fixed host grades and tower counts within each pair; positions are selected by the same
    # deterministic _best_cell policy in craft_target.gd.
    ('L4x2', 4, 2, 'chain'), ('L4x3', 4, 3, 'chain'),
    ('L3x3', 3, 3, 'chain'), ('L3x4', 3, 4, 'chain'),
    # Affordable early-game pairings with same-count plain baselines; remaining mana is host-grade filled.
    ('E4_plain', 4, 0, 'chain'), ('E4x1', 4, 1, 'chain'),
    ('E3_plain', 3, 0, 'chain'), ('E3x2', 3, 2, 'chain'),
)
PHASE20_MIXES = ('natural', 'fast', 'armored', 'boss_heavy')
PHASE20_LAYER_FORMS = PHASE20_FORMS[:4]
PHASE20_EARLY_FORMS = PHASE20_FORMS[4:]
PHASE20_LAYER_PAIRS = {
    'L4x2': ('L4x2', 'L4x3'), 'L4x3': ('L4x2', 'L4x3'),
    'L3x3': ('L3x3', 'L3x4'), 'L3x4': ('L3x3', 'L3x4'),
}
PHASE20_PARTS = ('layers', 'early', 'mixes')
BANDS = ((1, 1), (1, 6), (1, 11), (1, 16), (1, 21), (2, 1), (2, 6), (2, 11), (2, 16), (2, 21))
LADDER = (1.0, 1.5, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0)
DEFENCE_SINKS = ('towers', 'runes', 'combine', 'grafts', 'packs', 'merchant_single')
MAX_JOBS = 5


def rounded(x):
    return math.floor(x + .5)


def layout(layout_id, towers, layers, shape, recipe_set, host_grade=None):
    if recipe_set == 'generic':
        root = ('fire', 1, 'fire_hit')
        donors = [('stone', 1, 'stone_hit'), ('light', 1, 'light_beam'), ('poison', 1, 'poison_tick'), ('blood', 1, 'bleed')]
    else:
        # Intent behaviours: chain carries burn trail, freeze, hydrostatic head (Water push retired 2026-12-02) and poison.
        root = ('electric', 2, 'chain')
        donors = [('fire', 3, 'fire_trail'), ('ice', 3, 'freeze'), ('water', 3, 'hydrostatic_head'), ('poison', 1, 'poison_tick')]
    host = Node(root[0], int(host_grade) if host_grade is not None else root[1])
    cursor, attach = host, root[2]
    for rid, grade, pick in donors[:layers]:
        child = Node(rid, grade, pick=pick)
        cursor.grafts.setdefault(attach, []).append(child)
        if shape == 'chain':
            cursor, attach = child, pick
    nodes = [copy.deepcopy(host) for _ in range(towers)]
    return dict(layout=layout_id, towers=towers, layers=layers, shape=shape, recipe_set=recipe_set,
                recipes=[n.to_json() for n in nodes], graft_nodes=sum(n.size() - 1 for n in nodes))


def quote(nodes, spec=SPEC):
    """Recursive purchase order, price growth, combines and graft fees (same as the native quote)."""
    buys, sinks = {}, dict(runes=0, combine=0, grafts=0)
    shop = spec['economy']['shop']

    def visit(n):
        rid, grade = n['rune'], int(n['grade'])
        count, k = 2 ** (grade - 1), buys.get(rid, 0)
        base = spec['economy']['rune_buy_g1_mana'][spec['runes'][rid]['buy']]
        for i in range(count):
            sinks['runes'] += rounded(base * min(shop['rune_price_growth'] ** (k + i), shop['rune_price_max_mult']))
        buys[rid] = k + count
        for g in range(1, grade):
            sinks['combine'] += spec['economy']['combine']['fee_mana_per_target_grade_minus_1'] * g * 2 ** (grade - g - 1)
        size = 1
        for kids in n.get('grafts', {}).values():
            for child in kids:
                visit(child)
                size += Node.from_json(child).size()
                sinks['grafts'] += rounded(graft_fee(size, spec))
    for n in nodes:
        visit(n)
    return sum(sinks.values()), sinks


def tower_stones(n, spec=SPEC):
    shop = spec['economy']['shop']
    discounted_base = shop['tower_cost_base'] * shop.get('tower_body_price_mult', 1.0)
    return sum(rounded(discounted_base * min(shop['tower_cost_growth'] ** i, shop['tower_price_max_mult'])) for i in range(n))


def choose_shared_layer_host_grade(form_id, recipe_set, mana_budget, stone_budget):
    """Highest common host grade affordable for both members of a layer pair."""
    pair_ids = PHASE20_LAYER_PAIRS[form_id]
    forms = {form[0]: form for form in PHASE20_LAYER_FORMS}
    base_grade = 1 if recipe_set == 'generic' else 2
    tower_count = forms[pair_ids[0]][1]
    stones = tower_stones(tower_count)
    if stones > int(stone_budget):
        return None
    for grade in range(5, base_grade - 1, -1):
        quotes = {}
        for pair_id in pair_ids:
            candidate = layout(*forms[pair_id], recipe_set, host_grade=grade)
            quotes[pair_id] = quote(candidate['recipes'])[0]
        if all(cost <= float(mana_budget) for cost in quotes.values()):
            return {'host_grade': grade, 'quote_mana_by_layout': quotes,
                    'quote_stones': stones, 'pair_layouts': list(pair_ids)}
    return None


def band_budget(result, map_index, start):
    """Cash at the band start + defence already invested; None if the profile never got there."""
    waves = result['waves']
    first = next((i for i, w in enumerate(waves) if w['map'] == map_index and w['wave'] == start), None)
    if first is None:
        return None
    mana, stones = result['initial_wallet']['mana'], result['initial_wallet']['stones']
    invested = {'mana': 0.0, 'stones': 0.0}
    for w in waves[:first]:
        for sink in DEFENCE_SINKS:
            invested['mana'] += w['sinks'].get(sink, {}).get('mana', 0.0)
            invested['stones'] += w['sinks'].get(sink, {}).get('stones', 0.0)
    cash = waves[first]['wallet_start']
    return dict(map_index=map_index, start_wave=start, cash=cash, invested=invested,
                mana_budget=cash['mana'] + invested['mana'], stone_budget=int(cash['stones'] + invested['stones']))


def affordability(profiles_dir: Path, seeds, profiles=('average', 'expert'), forms=LAYOUTS, allowed_profile_steps=(1 / 60,)):
    profiles_dir = profiles_dir.resolve()
    rows = []
    for profile in profiles:
        for seed in seeds:
            p = profiles_dir / f'{profile}-{seed}.json'
            if not p.exists():
                continue
            result = json.loads(p.read_text())
            profile_dt = float(result.get('dt', 0))
            if not any(abs(profile_dt - step) < 1e-9 for step in allowed_profile_steps):
                wanted = ', '.join(str(step) for step in allowed_profile_steps)
                raise ValueError(f'profile step {profile_dt} not in required set ({wanted}): {p}')
            for map_index, start in BANDS:
                b = band_budget(result, map_index, start)
                if b is None:
                    continue
                for recipe_set in ('generic', 'synergy'):
                    for form in forms:
                        lay = layout(*form, recipe_set)
                        qm, qs = quote(lay['recipes'])
                        st = tower_stones(lay['towers'])
                        rows.append(dict(profile=profile, seed=seed, **b, recipe_set=recipe_set, layout=lay['layout'], shape=lay['shape'],
                                         quote_mana=qm, quote_sinks=qs, quote_stones=st,
                                         affordable=qm <= b['mana_budget'] and st <= b['stone_budget'],
                                         profile_dt=profile_dt, source=str(p.relative_to(ROOT)), source_sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
    return rows


def pick_conditions(rows):
    """Earliest band where all 8 builds are affordable for the average and the expert profile."""
    chosen = []
    for profile in ('average', 'expert'):
        groups = {}
        for r in rows:
            if r['profile'] == profile:
                groups.setdefault((r['seed'], r['map_index'], r['start_wave']), []).append(r)
        ok = sorted(k for k, g in groups.items() if len(g) == 2 * len(LAYOUTS) and all(r['affordable'] for r in g))
        ok.sort(key=lambda k: (k[1], k[2], k[0]))
        taken = {c['seed'] for c in chosen}
        for k in ok:
            if k[0] not in taken:
                chosen.append(dict(profile=profile, seed=k[0], map_index=k[1], start_wave=k[2]))
                break
    return chosen


def build_cases(rows, conditions, dt, ladder, forms=LAYOUTS, mixes=('natural',), phase20=False,
                phase20_parts=('layers', 'early')):
    cases = []
    for cond in conditions:
        part = cond.get('phase20_part', '')
        if phase20:
            selected_forms = {'layers': PHASE20_LAYER_FORMS, 'early': PHASE20_EARLY_FORMS,
                              'mixes': LAYOUTS}[part]
            selected_mixes = PHASE20_MIXES if part == 'mixes' else ('natural',)
        else:
            selected_forms, selected_mixes = forms, mixes
        for recipe_set in ('generic', 'synergy'):
            for form in selected_forms:
                r = next(x for x in rows if x['profile'] == cond['profile'] and x['seed'] == cond['seed'] and x['map_index'] == cond['map_index']
                         and x['start_wave'] == cond['start_wave'] and x['recipe_set'] == recipe_set and x['layout'] == form[0] and x['shape'] == form[3])
                pair = {'L4x2': 'L4x2-L4x3', 'L4x3': 'L4x2-L4x3', 'L3x3': 'L3x3-L3x4', 'L3x4': 'L3x3-L3x4',
                        'E4_plain': 'E4_plain-E4x1', 'E4x1': 'E4_plain-E4x1', 'E3_plain': 'E3_plain-E3x2',
                        'E3x2': 'E3_plain-E3x2', 'A': 'legacy', 'B': 'legacy', 'C': 'legacy', 'D': 'legacy'}[form[0]]
                root_grade = 1 if recipe_set == 'generic' else 2
                selection = choose_shared_layer_host_grade(form[0], recipe_set, r['mana_budget'], r['stone_budget']) \
                    if phase20 and part == 'layers' else None
                host_grade = int(selection['host_grade']) if selection else root_grade
                lay = layout(*form, recipe_set, host_grade=host_grade)
                quote_mana, quote_sinks = quote(lay['recipes'])
                quote_stones = tower_stones(lay['towers'])
                for mix in selected_mixes:
                    c = dict(lay, profile=cond['profile'], seed=cond['seed'], map_index=cond['map_index'], start_wave=cond['start_wave'],
                         mana_budget=r['mana_budget'], stone_budget=r['stone_budget'], cash=r['cash'], invested=r['invested'],
                         quote_mana=quote_mana, quote_sinks=quote_sinks, quote_stones=quote_stones, dt=dt, ladder=list(ladder), wave_cap=5, wave_seconds=600,
                         mix=mix, phase20=phase20, phase20_part=part,
                         host_grade=host_grade, paired_host_grade=(int(selection['host_grade']) if selection else None),
                         paired_host_grade_available=(selection is not None) if phase20 and part == 'layers' else True,
                         paired_host_quotes=selection if selection else {})
                    c['pair_id'] = f"{cond.get('phase20_part', '')}|{pair}|{recipe_set}|{mix}"
                    c['id'] = f"{cond['profile']}-{cond['seed']}-m{cond['map_index']}w{cond['start_wave']}-{recipe_set}-{form[0]}-{form[3]}-{mix}"
                    cases.append(c)
    return cases


def same_native_plan(actual, expected):
    """Godot JSON rounds floats; tolerate serialization noise, never a different step/plan."""
    if isinstance(expected, dict):
        return isinstance(actual, dict) and all(k in actual and same_native_plan(actual[k], v) for k, v in expected.items())
    if isinstance(expected, list):
        return isinstance(actual, list) and len(actual) == len(expected) and all(same_native_plan(a, b) for a, b in zip(actual, expected))
    if isinstance(expected, float):
        return isinstance(actual, (float, int)) and math.isclose(actual, expected, rel_tol=1e-12, abs_tol=1e-9)
    return actual == expected


def run_shards(cases, out: Path, jobs: int, timeout: int, stem: str, resume=False, batch_size=4):
    recovered = []
    if resume:
        wanted = {c['id']: c for c in cases}
        checkpoints = []
        checkpoint_paths = list(out.glob(f'shard*/{stem}.json')) + list(out.glob(f'shard*/batch*/{stem}.json'))
        for path in sorted(checkpoint_paths):
            previous = json.loads(path.read_text())
            checkpoints.extend(previous.get('rows', []))
        archive = out / 'recovered.json'
        if archive.exists():
            checkpoints.extend(json.loads(archive.read_text()))
        for row in checkpoints:
            case = wanted.get(row['id'])
            if case is None or not same_native_plan(row, case):
                continue
            rungs = row.get('rungs', [])
            complete_case = (len(rungs) == len(case['ladder']) or
                             (rungs and not rungs[-1]['complete_band'] and case.get('stop_on_loss', True)))
            if complete_case:
                recovered.append(row)
        # Preserve the original checkpoints before run_probe writes fresh shard outputs.
        if recovered:
            recovered = list({r['id']: r for r in recovered}.values())
            archive.write_text(json.dumps(recovered, indent=2))
        completed = {r['id'] for r in recovered}
        pending = [c for c in cases if c['id'] not in completed]
        print(f'Resume: {len(recovered)} completed cases retained, {len(pending)} pending', flush=True)
    else:
        pending = cases
    locks = [LOCK] + [LOCK.with_name(f'sim_slot{k}.lock') for k in range(2, jobs + 1)]
    shards = [pending[i::jobs] for i in range(jobs)]
    rows, errors = recovered[:], []
    lock = threading.Lock()

    def one(i):
        if not shards[i]:
            return
        # Release the shared slot between bounded batches. A whole 50-case shard
        # can otherwise starve campaign/test queue budgets for tens of minutes.
        for offset in range(0, len(shards[i]), batch_size):
            batch = shards[i][offset:offset + batch_size]
            plan = dict(metadata=dict(schema=1, complete=False, shard=i), cases=batch)
            directory = out / f'shard{i}' / f'batch{offset // batch_size}'
            checkpoint = directory / (stem + '.json')
            if checkpoint.exists():
                shutil.copy2(checkpoint, checkpoint.with_name(f'{stem}.checkpoint-{time.time_ns()}.json'))
            res = run_probe('res://tools/craft_target.gd', plan, directory, stem, timeout, lock=locks[i])
            with lock:
                rows.extend(res['rows'])
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        for fut in [pool.submit(one, i) for i in range(jobs)]:
            try:
                fut.result()
            except Exception as exc:  # report every failed shard, never a partial success
                errors.append(str(exc))
    if errors:
        raise RuntimeError('; '.join(errors))
    order = {c['id']: n for n, c in enumerate(cases)}
    rows.sort(key=lambda r: order[r['id']])
    return rows


def summarise(rows):
    out = []
    for r in rows:
        rungs = r.get('rungs', [])
        first_leak = next((x['hp_mult'] for x in rungs if x['leaked'] > 0), None)
        first_loss = next((x['hp_mult'] for x in rungs if not x['complete_band']), None)
        won = [x['hp_mult'] for x in rungs if x['complete_band']]
        base = rungs[0] if rungs else {}
        out.append(dict(id=r['id'], layout=r['layout'], shape=r['shape'], recipe_set=r['recipe_set'], profile=r['profile'], seed=r['seed'],
                        band=f"m{r['map_index']} W{r['start_wave']}-{r['start_wave'] + 4}", affordable=r.get('affordable'),
                        spent_mana=r.get('spent_mana'), unspent_mana=r.get('unspent_mana'), spent_stones=r.get('spent_stones'), unspent_stones=r.get('unspent_stones'),
                        first_leak_mult=first_leak, first_loss_mult=first_loss, max_won_mult=max(won) if won else None,
                        base_leaks=base.get('leaked'), base_castle_hp=base.get('castle_hp'), base_damage=base.get('damage_real'),
                        base_controlled_share=base.get('controlled_share'), base_frozen_share=base.get('frozen_share'),
                        base_graft_firing_share=base.get('graft_firing_share'), base_clear_s=base.get('duration_s')))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--profiles', type=Path, default=DEFAULT_PROFILES)
    ap.add_argument('--profile-names', default='average,expert', help='Comma-separated profile files to include (Phase 2.0 also accepts novice)')
    ap.add_argument('--seeds', default='3,7,11,19,23')
    ap.add_argument('--out', type=Path, required=True)
    ap.add_argument('--jobs', type=int, default=1)
    ap.add_argument('--dt', type=float, default=0.05, help='Ladder step; 0.05 research, --validate uses 1/60')
    ap.add_argument('--ladder', default=','.join(map(str, LADDER)))
    ap.add_argument('--wide', action='store_true', help='Also C/D wide-branch variants (24 cases)')
    ap.add_argument('--phase20', action='store_true', help='Run paired layer, early-band and four-mix measurement matrix; no case truncation')
    ap.add_argument('--phase20-parts', default='layers,early', help='Comma-separated subset: layers,early,mixes (default: layers,early)')
    ap.add_argument('--timeout', type=int, default=3000)
    ap.add_argument('--afford-only', action='store_true')
    ap.add_argument('--limit', type=int, default=0, help='Smoke: only the first N cases')
    ap.add_argument('--validate', action='store_true', help='Re-run last-won and first-lost rungs at 1/60 from <out>/craft_target.json')
    ap.add_argument('--resume', action='store_true', help='Reuse completed matching cases; caller must verify source identity')
    a = ap.parse_args()
    if not 1 <= a.jobs <= MAX_JOBS:
        ap.error(f'--jobs 1..{MAX_JOBS}')
    out = project_output(a.out)
    out.mkdir(parents=True, exist_ok=True)
    if a.phase20 and a.wide:
        ap.error('--phase20 defines its own forms; omit --wide')
    phase20_parts = tuple(x.strip() for x in a.phase20_parts.split(',') if x.strip())
    if a.phase20 and (not phase20_parts or any(x not in PHASE20_PARTS for x in phase20_parts)):
        ap.error('--phase20-parts must contain layers, early and/or mixes')
    forms = (tuple(form for part in phase20_parts for form in
                   ({'layers': PHASE20_LAYER_FORMS, 'early': PHASE20_EARLY_FORMS, 'mixes': LAYOUTS}[part]))) if a.phase20 else LAYOUTS + (WIDE if a.wide else ())
    if a.validate:
        prev = json.loads((out / 'craft_target.json').read_text())
        cases = []
        for r in prev['rows']:
            s = next(x for x in prev['summary'] if x['id'] == r['id'])
            rungs = [m for m in (s['max_won_mult'], s['first_loss_mult']) if m is not None]
            if rungs:
                c = {k: v for k, v in r.items() if k in prev['cases_keys']}
                c.update(dt=1 / 60, ladder=rungs, stop_on_loss=False)
                cases.append(c)
        rows = run_shards(cases, out / 'validate', a.jobs, a.timeout, 'validate')
        check = []
        for r in rows:
            coarse = next(x for x in prev['rows'] if x['id'] == r['id'])
            for rung in r['rungs']:
                c = next(x for x in coarse['rungs'] if x['hp_mult'] == rung['hp_mult'])
                check.append(dict(id=r['id'], hp_mult=rung['hp_mult'], complete_coarse=c['complete_band'], complete_60=rung['complete_band'],
                                  leaks_coarse=c['leaked'], leaks_60=rung['leaked'], castle_coarse=c['castle_hp'], castle_60=rung['castle_hp']))
        agree = sum(x['complete_coarse'] == x['complete_60'] for x in check)
        (out / 'validate.json').write_text(json.dumps(dict(agree=agree, total=len(check), rows=check, raw=rows), indent=2))
        print(json.dumps(dict(validated_rungs=len(check), outcome_agree=agree)))
        return
    seeds = [int(s) for s in a.seeds.split(',')]
    profile_names = tuple(x.strip() for x in a.profile_names.split(',') if x.strip())
    if any(x not in ('novice', 'average', 'expert') for x in profile_names):
        ap.error('--profile-names must contain novice, average and/or expert')
    allowed_profile_steps = (0.05,) if a.phase20 else (1 / 60,)
    afford = affordability(a.profiles, seeds, profiles=profile_names, forms=forms,
                           allowed_profile_steps=allowed_profile_steps)
    (out / 'affordability.json').write_text(json.dumps(afford, indent=2))
    write_csv(afford, out / 'affordability.csv')
    if a.phase20:
        wanted_bands = set()
        if 'early' in phase20_parts: wanted_bands.update(((1, 6), (1, 11)))
        if 'layers' in phase20_parts: wanted_bands.add((1, 16))
        if 'mixes' in phase20_parts: wanted_bands.add((1, 16))
        conditions = []
        for part in phase20_parts:
            part_bands = {'early': {(1, 6), (1, 11)}, 'layers': {(1, 16)}, 'mixes': {(1, 16)}}[part]
            conditions.extend(dict(profile=p, seed=s, map_index=m, start_wave=w, phase20_part=part)
                              for p, s, m, w in sorted({(r['profile'], r['seed'], r['map_index'], r['start_wave'])
                                                       for r in afford if (r['map_index'], r['start_wave']) in part_bands}))
    else:
        conditions = pick_conditions(afford)
    print(json.dumps(dict(affordability_rows=len(afford), affordable=sum(r['affordable'] for r in afford), conditions=conditions)), flush=True)
    if a.afford_only or not conditions:
        return
    # Keep the source profiles with the result: the work copy is disposable.
    src = out / 'source_profiles'
    src.mkdir(exist_ok=True)
    for c in conditions:
        shutil.copy2(a.profiles / f"{c['profile']}-{c['seed']}.json", src)
    ladder = [float(x) for x in a.ladder.split(',')]
    cases = build_cases(afford, conditions, a.dt, ladder, forms,
                        mixes=PHASE20_MIXES if a.phase20 else ('natural',), phase20=a.phase20,
                        phase20_parts=phase20_parts)
    if a.limit and a.phase20:
        ap.error('--limit is disabled in --phase20 so it cannot hide matrix coverage')
    if a.limit:
        cases = cases[:a.limit]
    runnable, rows = [], []
    for case in cases:
        if not bool(case.get('paired_host_grade_available', True)):
            rows.append(dict(case, affordable=False,
                             not_measured_reason='no shared affordable host grade for both layouts in the layer pair', rungs=[]))
            continue
        if float(case['quote_mana']) > float(case['mana_budget']) or int(case['quote_stones']) > int(case['stone_budget']):
            rows.append(dict(case, affordable=False, not_measured_reason='layout exceeds the band-start budget', rungs=[]))
        else:
            runnable.append(case)
    if runnable:
        rows.extend(run_shards(runnable, out, a.jobs, a.timeout, 'craft_target', resume=a.resume))
    case_order = {c['id']: i for i, c in enumerate(cases)}
    rows.sort(key=lambda r: case_order[r['id']])
    summary = summarise(rows)
    result = dict(metadata=dict(schema=1, phase20=a.phase20, phase20_parts=list(phase20_parts) if a.phase20 else [],
                                mixes=list(PHASE20_MIXES if a.phase20 and 'mixes' in phase20_parts else ('natural',)), dt=a.dt, ladder=ladder, jobs=a.jobs, conditions=conditions,
                                budget='cash at band start + defence invested so far (towers, runes, combines, grafts, packs, single offers); exploration and joins excluded',
                                hp_ladder='test-only enemy HP multiplier applied at spawn; never written to data',
                                limits=['Layout rebuilt from the budget, common bodies, generic placement policy; no passives.',
                                        'Kill income during the band is banked, not reinvested.',
                                        f'Coarse research step {a.dt}; use --validate for 1/60 on the threshold rungs.']),
                  cases_keys=sorted(cases[0].keys()), conditions=conditions, rows=rows, summary=summary)
    (out / 'craft_target.json').write_text(json.dumps(result, indent=2, ensure_ascii=False))
    write_csv(summary, out / 'summary.csv')
    for s in summary:
        print(s['id'], 'leak@', s['first_leak_mult'], 'loss@', s['first_loss_mult'], 'base_leaks', s['base_leaks'], 'unspent', round(s['unspent_mana'] or 0), flush=True)


if __name__ == '__main__':
    main()

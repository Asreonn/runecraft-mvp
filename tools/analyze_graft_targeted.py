#!/usr/bin/env python3
"""Manifest ile seçilen dört kollu hedefli deneyi denetle ve eşleştir."""
import argparse
import collections
import hashlib
import json
from pathlib import Path
from analyze_graft_control import flatten, compact, summary

WORK = Path(__file__).resolve().parents[2]
ARMS = ('root', 'shallow', 'depth2', 'deep')
COUNTERS = ('graft_trigger', 'graft_burst', 'freeze', 'freeze_nova', 'kill_frozen', 'shard', 'shard_miss', 'mini_payload.attack')


def metrics(rows, run):
    duration = sum(r['duration'] for r in rows)
    damage = sum(r['real_damage'] for r in rows)
    dps = damage / duration if duration else 0
    obs = collections.defaultdict(float)
    counters = collections.defaultdict(float)
    for row in rows:
        for k, v in row.get('observation', {}).items():
            if isinstance(v, (int, float)) and k not in ('mean_max_progress', 'max_progress'):
                obs[k] += v
        for k, v in row['combat_stats'].items():
            counters[k] += v
    for k in COUNTERS:
        counters.setdefault(k, 0)
    return {'available': bool(rows), 'waves': [r['wave'] for r in rows], 'includes_loss': any(r['lost'] for r in rows),
            'duration': duration, 'real_damage': damage, 'real_dps': dps,
            'dps_per_total_mana': dps / run['spent'] if run['spent'] else None,
            'dps_per_intervention_mana': dps / run['setup_spent'] if run['setup_spent'] else None,
            'hp_lost': sum(r['hp_lost'] for r in rows), 'leaks': sum(r['leaks'] for r in rows),
            'kills': sum(r['kills'] for r in rows), **dict(obs),
            'mean_max_progress': obs['sum_max_progress'] / obs['observed_enemies'] if obs['observed_enemies'] else None,
            'controlled_fraction': obs.get('controlled_s',0)/max(1e-9,obs.get('enemy_s',0)),
            'speed_denial_fraction': obs.get('speed_denial_s',0)/max(1e-9,obs.get('enemy_s',0)),
            'pushes': counters.get('push', 0),
            'combat_stats': dict(counters)}


def fixed_window(run, seconds):
    found = [w for row in run['waves'] for w in row.get('fixed_time_windows', []) if w['seconds'] == seconds]
    if len(found) != 1: return None
    w = found[0]
    return {'available': True, 'duration': w['duration'], 'real_damage': w['real_damage'], 'real_dps': w['real_dps'],
            'dps_per_total_mana': w['real_dps']/run['spent'],
            'dps_per_intervention_mana': w['real_dps']/run['setup_spent'] if run['setup_spent'] else None,
            'hp_lost': w['hp_lost'], 'leaks': w['leaks'], **w['observation'],
            'observed_enemies': w['observed_enemies'], 'late_path_enemies': w['late_path_enemies'],
            'controlled_fraction': w['observation'].get('controlled_s',0)/max(1e-9,w['observation'].get('enemy_s',0)),
            'speed_denial_fraction': w['observation'].get('speed_denial_s',0)/max(1e-9,w['observation'].get('enemy_s',0)),
            'mean_max_progress': w['mean_max_progress'], 'capture_wave': next(r['wave'] for r in run['waves'] if w in r.get('fixed_time_windows',[])), 'pushes': w['combat_stats'].get('push', 0), 'combat_stats': w['combat_stats']}


def resolve(path):
    path = Path(path)
    return path if path.is_absolute() else WORK / path


def analyze(manifest):
    errors, diagnostics, controls, groups = [], [], [], collections.defaultdict(dict)
    baselines = {}
    seen = set()
    data_by_path = {}
    def error(s): errors.append(s)
    for receipt in manifest.get('results', []):
        try:
            cmd = receipt['command']
            path = resolve(cmd[cmd.index('--out') + 1])
            if path in seen:
                raise ValueError('tekrarlanan sonuç yolu')
            seen.add(path)
            data = json.loads(path.read_text())
            key = (data['scenario'], int(data['origin_wave']), int(data['seed']))
            logpath = path.with_suffix('.log')
            log = logpath.read_text() if logpath.exists() else ''
            engine_errors = [s for s in log.splitlines() if ('SCRIPT ERROR:' in s or 'Parse Error:' in s or (s.startswith('ERROR:') and not ('were leaked at exit.' in s or 'was leaked at exit.' in s or 'Pages in use exist at exit' in s)))]
            valid = receipt.get('valid_result') is True and receipt.get('returncode') == 0 and not receipt.get('script_error') and bool(log) and not engine_errors
            diagnostics.append({'path': str(path), 'log': str(logpath), 'valid': valid,
                                'engine_errors': engine_errors, 'warnings': sum(s.startswith('WARNING:') for s in log.splitlines()),
                                'cleanup_leak': 'leaked at exit' in log})
            if not valid:
                error(f'{key}/{data["arm"]}: geçersiz süreç veya günlük')
                continue
            data_by_path[path] = data
            dest = baselines if data['arm'] == 'baseline' else groups
            if data['arm'] == 'baseline':
                if key in baselines: error(f'{key}: yinelenen başlangıç')
                baselines[key] = data
            elif data['arm'] in ARMS:
                if data['arm'] in groups[key]: error(f'{key}: yinelenen kol {data["arm"]}')
                groups[key][data['arm']] = data
            else: error(f'{key}: bilinmeyen kol')
        except (KeyError, ValueError, OSError, TypeError) as exc:
            error(f'Manifest kaydı okunamadı: {exc}')
    for alias in manifest.get('root_aliases', []):
        key = (alias['scenario'], int(alias['origin_wave']), int(alias['seed']))
        source = data_by_path.get(resolve(alias['source']))
        if source is None or source['arm'] != 'root' or source['origin_wave'] != key[1] or source['seed'] != key[2] or source['scenario'] != 'ice5_chain' or key[0] == 'ice4_chain':
            error(f'Geçersiz ortak kök kolu: {key}')
        elif 'root' in groups[key]:
            error(f'Çift kök kolu: {key}')
        else:
            groups[key]['root'] = source
    expected = {(sc, w, sd) for sc in manifest.get('scenarios', []) for w in manifest.get('checkpoints', []) for sd in manifest.get('seeds', [])}
    for missing in sorted(expected - set(groups)): error(f'Eksik deney grubu: {missing}')
    rows, costs, pairs = [], [], []
    all_hashes = set()
    for key, ds in sorted(groups.items()):
        scenario, origin, seed = key
        label = f'{scenario}/W{origin}/s{seed}'
        checks = {}
        def check(name, value):
            checks[name] = bool(value)
            if not value: error(f'{label}: {name}')
        check('dört_kol', set(ds) == set(ARMS))
        if set(ds) != set(ARMS):
            controls.append({'scenario': scenario, 'origin_wave': origin, 'seed': seed, 'checks': checks})
            continue
        try:
            r = ds['root']
            def same(values): return len({json.dumps(v, sort_keys=True) for v in values}) == 1
            for field in ('checkpoint_sha256', 'checkpoint_wallet', 'budget_cap', 'before_setup', 'map_path_sha256', 'hashes', 'stones_spent'):
                check(field + '_eşit', same([x[field] for x in ds.values()]))
            check('kule_kimlikleri_eşit', same([[{**compact(t), 'passives': t['passives']} for t in x['setup']] for x in ds.values()]))
            baseline = baselines.get(('ice4_chain' if scenario == 'ice4_chain' else 'ice5_chain', origin, seed))
            check('başlangıç_dalgasına_ulaşıldı', baseline is not None and baseline['completed'] == origin and baseline['lost_wave'] is None)
            for x in ds.values():
                all_hashes.add(json.dumps(x['hashes'], sort_keys=True))
            check('pasif_yok', all(p is None for x in ds.values() for t in x['setup'] for p in t['passives']))
            check('kök_kimliği_korundu', all(t['rune']['rune'] == b['rune']['rune'] and t['rune']['grade'] >= b['rune']['grade'] for t, b in zip(r['setup'], r['before_setup'])))
            check('başlangıç_hashi_aynı', baseline is not None and baseline['checkpoint_sha256'] == r['checkpoint_sha256'] and baseline['setup'] == r['before_setup'])
            check('kaynaklar_değişmedi', all(x['hashes_at_start'] == x['hashes'] for x in ds.values()))
            check('başlangıç_kaynakları_değişmedi', baseline is not None and baseline['hashes_at_start'] == baseline['hashes'])
            check('başlangıç_oyun_kaynakları_eşit', baseline is not None and all(v == r['hashes'].get(k) for k,v in baseline['hashes'].items() if not k.startswith('res://tools/')))
            checkpoints = [json.loads(resolve(x['checkpoint']).read_text()) for x in ds.values()]
            check('checkpoint_hash_geçerli', all(hashlib.sha256(resolve(x['checkpoint']).read_bytes()).hexdigest() == x['checkpoint_sha256'] for x in ds.values()))
            check('checkpoint_sınırı', all(c['origin_wave'] == origin and c['setup'] == x['before_setup'] for c, x in zip(checkpoints, ds.values())))
            if scenario.startswith('ice'):
                grade = 4 if scenario.startswith('ice4') else 5
                check('hedef_buz_derecesi', all(len(x['before_setup']) > 2 and x['before_setup'][2]['rune']['rune'] == 'ice' and x['before_setup'][2]['rune']['grade'] == grade for x in ds.values()))
            grafts = [ds[a] for a in ARMS[1:]]
            check('graft_kökleri_eşit', same([[(t['rune']['rune'], t['rune']['grade']) for t in x['setup']] for x in grafts]))
            donor_sets = [[sorted((rid, g) for rid, g, dep in flatten(t['rune']) if dep) for t in x['setup']] for x in grafts]
            check('donör_çoklukları_eşit', same(donor_sets) and any(donor_sets[0]))
            check('graft_harcaması_eşit', same([x['setup_spent'] for x in grafts]))
            for arm, x in ds.items():
                check(arm + '_derinlik', max(t['depth'] for t in x['setup']) == {'root': 0, 'shallow': 1, 'depth2': 2, 'deep': 3}[arm])
                check(arm + '_dondurulmuş', all(w['setup'] == x['setup'] for w in x['waves']))
                check(arm + '_ücret', abs(sum(p['mana'] for p in x['setup_purchases']) - x['setup_spent']) < 1e-6 and 0 <= x['setup_spent'] <= x['budget_cap'] + 1e-6)
                check(arm + '_satın_alma_dalgası', all(p['wave'] == origin for p in x['setup_purchases']))
                check(arm + '_hasar_atfı', all(abs(w['tower_damage_residual']) < .001 and abs(sum(w['damage_by_tower'].values()) - w['real_damage']) < .001 for w in x['waves']))
                check(arm + '_mini_doğum_korunumu', all(sum(w['mini_spawned'].get(k,0) for w in x['waves']) == x['mini_spawned_total'].get(k,0) for k in ['golem','hive','volcano','meteor']))
                check(arm + '_ödenen_mana_korunumu', abs(sum(w['conversion_paid_mana'] for w in x['waves'])-x['rune_income']) < 1e-6)
                check(arm + '_sabit_zaman_pencereleri', all(abs(z['duration']-z['seconds']) < 0.001 and 0 <= z['observation']['controlled_s'] <= z['observation']['enemy_s']+0.001 and 0 <= z['mean_max_progress'] <= 1 for w in x['waves'] for z in w.get('fixed_time_windows',[])))
                check(arm + '_dalga_sırası', [w['wave'] for w in x['waves']] == list(range(origin + 1, origin + 1 + len(x['waves']))) and bool(x['waves']))
            observed = min(max(w['wave'] for w in x['waves']) for x in ds.values())
            common_observed = list(range(origin + 1, observed + 1))
            common_complete = [w for w in common_observed if all(not next(z for z in x['waves'] if z['wave'] == w)['lost'] for x in ds.values())]
            first3 = list(range(origin + 1, origin + 4))
            first3_available = all(w in common_observed for w in first3)
            group_rows = {}
            for arm, x in ds.items():
                select = lambda waves: [w for w in x['waves'] if w['wave'] in waves]
                row = {'scenario': scenario, 'origin_wave': origin, 'seed': seed, 'arm': arm,
                       'completed_absolute': x['completed'], 'completed_since_origin': x['completed'] - origin,
                       'censored_at_25': x['lost_wave'] is None and x['completed'] >= 25,
                       'lost_wave': x['lost_wave'], 'hp_end': x['hp'], 'spent_total': x['spent'], 'spent_intervention': x['setup_spent'],
                       'full_lifetime': metrics(x['waves'], x), 'common_observed': metrics(select(common_observed), x),
                       'common_complete': metrics(select(common_complete), x), 'first3_available': first3_available,
                       'first3': metrics(select(first3), x) if first3_available else None,
                       **{f'fixed{seconds}': fixed_window(x, seconds) for seconds in (30,60,120)}}
                rows.append(row)
                group_rows[arm] = row
                nodes = collections.Counter(dep for t in x['setup'] for _, _, dep in flatten(t['rune']))
                by_depth = collections.defaultdict(float)
                for purchase in x['setup_purchases']: by_depth[str(purchase.get('graft_depth', 0))] += purchase['mana']
                costs.append({'scenario': scenario, 'origin_wave': origin, 'seed': seed, 'arm': arm, 'spent': x['setup_spent'], 'cap': x['budget_cap'], 'receipt_cost_by_final_depth': dict(by_depth), 'nodes_by_final_depth': dict(nodes)})
            for arm in ('depth2', 'deep'):
                left, right = group_rows['shallow'], group_rows[arm]
                delta = {k: right[k] - left[k] for k in ('completed_absolute', 'completed_since_origin', 'hp_end')}
                for horizon in ('full_lifetime', 'common_observed', 'common_complete', 'first3', 'fixed30', 'fixed60', 'fixed120'):
                    if left[horizon] is None or right[horizon] is None or not left[horizon]['available'] or not right[horizon]['available']: continue
                    for k, value in left[horizon].items():
                        if isinstance(value, (int, float)) and not isinstance(value, bool) and isinstance(right[horizon].get(k), (int, float)):
                            delta[horizon + '.' + k] = right[horizon][k] - value
                complete_left={w['wave'] for w in ds['shallow']['waves'] if not w['lost']}
                complete_right={w['wave'] for w in ds[arm]['waves'] if not w['lost']}
                pair_waves=sorted(complete_left & complete_right)
                lm=metrics([w for w in ds['shallow']['waves'] if w['wave'] in pair_waves],ds['shallow'])
                rm=metrics([w for w in ds[arm]['waves'] if w['wave'] in pair_waves],ds[arm])
                if pair_waves:
                    for k,v in lm.items():
                        if isinstance(v,(int,float)) and not isinstance(v,bool) and isinstance(rm.get(k),(int,float)):
                            delta['pair_common_complete.'+k]=rm[k]-v
                pairs.append({'scenario': scenario, 'origin_wave': origin, 'seed': seed, 'comparison': arm + '-shallow', 'delta': delta,
                              'pair_common_complete_waves':pair_waves,'pair_common_complete_left':lm,'pair_common_complete_right':rm})
        except (KeyError, ValueError, OSError, TypeError, StopIteration) as exc:
            error(f'{label}: eksik veya bozuk şema: {exc}')
        controls.append({'scenario': scenario, 'origin_wave': origin, 'seed': seed, 'checks': checks})
    if not groups: error('Manifest içinde kabul edilmiş deney kolu yok')
    if len(all_hashes) != 1: error('Koşular arasında çalışma zamanı kaynak hashleri farklı veya yok')
    arm_summary = []
    for scenario, origin, arm in sorted({(r['scenario'], r['origin_wave'], r['arm']) for r in rows}):
        selected = [r for r in rows if (r['scenario'], r['origin_wave'], r['arm']) == (scenario, origin, arm)]
        values = {k: summary([r[k] for r in selected]) for k in ('completed_absolute', 'completed_since_origin', 'hp_end')}
        for horizon in ('full_lifetime', 'common_observed', 'common_complete', 'first3', 'fixed30', 'fixed60', 'fixed120'):
            valid = [r[horizon] for r in selected if r[horizon] is not None and r[horizon]['available']]
            values[horizon] = {'available_seeds': len(valid), 'missing_seeds': len(selected)-len(valid), 'metrics': {k: summary([v[k] for v in valid if isinstance(v.get(k), (int, float))]) for k in ('real_dps', 'hp_lost', 'leaks', 'dps_per_total_mana', 'dps_per_intervention_mana', 'frozen_s', 'slowed_s', 'stunned_s', 'pushes', 'late_path_enemies', 'mean_max_progress', 'controlled_fraction', 'speed_denial_fraction')}}
        arm_summary.append({'scenario': scenario, 'origin_wave': origin, 'arm': arm, 'metrics': values, 'censored_at_25': sum(r['censored_at_25'] for r in selected)})
    aggregate = []
    for scenario, origin, comparison in sorted({(p['scenario'], p['origin_wave'], p['comparison']) for p in pairs}):
        selected = [p for p in pairs if (p['scenario'], p['origin_wave'], p['comparison']) == (scenario, origin, comparison)]
        aggregate.append({'scenario': scenario, 'origin_wave': origin, 'comparison': comparison,
                          'metrics': {k: summary([p['delta'][k] for p in selected if k in p['delta']]) for k in sorted(set().union(*(p['delta'] for p in selected)))}})
    return {'valid_controls': not errors, 'errors': errors, 'checks_total': sum(len(c['checks']) for c in controls), 'checks_passed': sum(sum(c['checks'].values()) for c in controls), 'controls': controls, 'diagnostics': diagnostics, 'per_seed': rows, 'paired_per_seed': pairs, 'paired_summary': aggregate, 'arm_summary': arm_summary, 'costs': costs, 'limitations': ['Başlangıç koşuları istatistiklere dahil değildir; tüm ölçümler yatırım sonrasıdır. fixed30/60/120 eşit simülasyon zamanıdır; pencereyi dolduramayan kayıp açıkça None kalır.', 'Tam ömür ufukları farklıdır; bunlardan DPS üstünlüğü çıkarılmaz. Ortak gözlenen ufuk kayıp dalgasını içerir; o dalga daha kısa olabilir.', 'Boş ortak ufuklarda available=false; sıfır süreli DPS gösterimi ölçülmüş sıfır performans değildir.', 'DPS için her tohumda dört kolun ortak tamamladığı dalgalar kullanılır. Erken kaybeden hiçbir tohum sessizce çıkarılmaz; boş ufuk açıkça gösterilir.', 'İlk üç dalga tüm kollarda gözlendiyse ayrıca verilir; kayıp dalgası işaretlidir. Yoksa eksik ölçümdür, başarı sayılmaz.', '25 dalgada yaşayanlar sağdan sansürlüdür; gerçek hayatta kalma süreleri bilinmez.', 'Kök kolu farklı derece dağıtır; aynı donör ve gerçekleşen harcama şartı yalnız graft kollarınadır.', 'Başsız simülasyon GPU veya arayüz kabulü değildir.']}


def tables(result):
    lines = ['# Hedefli graft ölçümleri', '', f"Kontroller: {result['checks_passed']}/{result['checks_total']}; hata: {len(result['errors'])}.", '', '| Senaryo | Başlangıç | Tohum | Kol | Tamamlanan | Kazanılan | Sansür@25 | HP | Tam ömür HP kaybı/sızıntı | Ortak HP kaybı/sızıntı | Ortak tam DPS | DPS/toplam mana | DPS/yatırım mana | Donma/yavaşlama/sersemleme sn | İtme | Geç düşman | Ort. en ileri yol |', '|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|']
    def fmt(v): return '—' if v is None else f'{v:.4g}' if isinstance(v, float) else str(v)
    for r in result['per_seed']:
        m, o, f = r['common_complete'], r['common_observed'], r['full_lifetime']
        vals = [r['scenario'], r['origin_wave'], r['seed'], r['arm'], r['completed_absolute'], r['completed_since_origin'], r['censored_at_25'], r['hp_end'], f"{f['hp_lost']}/{f['leaks']}", f"{o['hp_lost']}/{o['leaks']}", m['real_dps'], m['dps_per_total_mana'], m['dps_per_intervention_mana'], '/'.join(fmt(m.get(k, 0)) for k in ('frozen_s', 'slowed_s', 'stunned_s')), m['pushes'], m.get('late_path_enemies', 0), m['mean_max_progress']]
        lines.append('| ' + ' | '.join(map(fmt, vals)) + ' |')
    lines += ['', 'Ufuklar (tam ömür kontrol/hasar sayıları farklı süreler nedeniyle doğrudan karşılaştırılamaz):', '', '| Senaryo/başlangıç/tohum/kol | Ortak gözlenen dalgalar | Kayıp içerir | Ortak tamamlanan dalgalar | İlk 3 mevcut | İlk 3 kayıp içerir | İlk 3 DPS | Tam ömür donma/yavaşlama/sersemleme sn |', '|---|---|---|---|---|---|---|---|']
    for r in result['per_seed']:
        f = r['full_lifetime']
        lines.append('| ' + ' | '.join(fmt(v) for v in ['/'.join(str(r[k]) for k in ('scenario', 'origin_wave', 'seed', 'arm')), r['common_observed']['waves'], r['common_observed']['includes_loss'], r['common_complete']['waves'], r['first3_available'], r['first3']['includes_loss'] if r['first3'] else None, r['first3']['real_dps'] if r['first3'] else None, '/'.join(fmt(f.get(k, 0)) for k in ('frozen_s', 'slowed_s', 'stunned_s'))]) + ' |')
    lines += ['', 'Sabit simülasyon zamanı pencereleri (DPS / HP kaybı / kaçak; eksik pencere —):', '', '| Senaryo/başlangıç/tohum/kol | 30 sn | 60 sn | 120 sn |', '|---|---|---|---|']
    for r in result['per_seed']:
        cells = []
        for seconds in (30,60,120):
            w = r[f'fixed{seconds}']
            cells.append('—' if w is None else f"{w['real_dps']:.4g} / {w['hp_lost']} / {w['leaks']}")
        lines.append('| ' + '/'.join(str(r[k]) for k in ('scenario','origin_wave','seed','arm')) + ' | ' + ' | '.join(cells) + ' |')
    lines += ['', 'Maliyetler (dekontlar ve son ağaç düğüm sayıları):', '', '| Senaryo/başlangıç/tohum/kol | Harcama/tavan | Derinliğe göre ücret | Derinliğe göre düğüm |', '|---|---|---|---|']
    for r in result['costs']:
        lines.append('| ' + '/'.join(str(r[k]) for k in ('scenario', 'origin_wave', 'seed', 'arm')) + ' | ' + str(r['spent']) + '/' + str(r['cap']) + ' | ' + json.dumps(r['receipt_cost_by_final_depth'], sort_keys=True) + ' | ' + json.dumps(r['nodes_by_final_depth'], sort_keys=True) + ' |')
    lines += ['', 'Sayaçlar (ortak tamamlanan dalgalar; olay adetleri):', '', '| Senaryo/başlangıç/tohum/kol | Sayaçlar |', '|---|---|']
    for r in result['per_seed']:
        lines.append('| ' + '/'.join(str(r[k]) for k in ('scenario', 'origin_wave', 'seed', 'arm')) + ' | ' + json.dumps(r['common_complete']['combat_stats'], ensure_ascii=False, sort_keys=True) + ' |')
    lines += ['', 'Eşleşmiş farklar (kol − shallow):', '', '| Senaryo | Başlangıç | Karşılaştırma | Ölçü | n | Ortalama | SS | Min | Maks |', '|---|---|---|---|---|---|---|---|---|']
    for p in result['paired_summary']:
        for k, s in p['metrics'].items():
            lines.append('| ' + ' | '.join(fmt(v) for v in [p['scenario'], p['origin_wave'], p['comparison'], k, s['n'], s.get('mean'), s.get('sd'), s.get('min'), s.get('max')]) + ' |')
    lines += ['', *('- ' + s for s in result['limitations']), '', *('- HATA: ' + e for e in result['errors'])]
    return '\n'.join(lines) + '\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--manifest', type=Path, default=WORK / 'runs/targeted-manifest.json')
    parser.add_argument('--out', type=Path, default=WORK / 'runs/targeted-analysis.json')
    parser.add_argument('--tables', type=Path, default=WORK / 'runs/targeted-tables.md')
    args = parser.parse_args()
    result = analyze(json.loads(args.manifest.read_text()))
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    args.tables.write_text(tables(result))
    print(json.dumps({k: result[k] for k in ('valid_controls', 'checks_total', 'checks_passed', 'errors')}, ensure_ascii=False))
    return int(not result['valid_controls'])


if __name__ == '__main__':
    raise SystemExit(main())

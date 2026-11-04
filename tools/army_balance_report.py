#!/usr/bin/env python3
"""Validate completed measurements, retain portable data and write per-wave Turkish tables."""
from pathlib import Path
import argparse
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/research/army_balance'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--final-tag', default='final')
    args = ap.parse_args()
    tags = ['pre_an9', 'an9', 'ranks', args.final_tag]
    labels = ['AN9 öncesi', 'AN9', 'Saflar (eski hasar)', 'Son seçim']
    payload = {'profiles': {}, 'sha256': {}}
    for tag in tags:
        data = {}
        for kind in ['damage', 'econ', 'persona']:
            path = ROOT / f'tests/artifacts/army_balance/{tag}-{kind}.json'
            obj = json.loads(path.read_text())
            payload['sha256'][path.relative_to(ROOT).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
            if kind == 'damage':
                assert len(obj) == 60
                assert all(r['complete'] and r['killed'] + r['leaked'] == r['total'] for r in obj)
                for r in obj:
                    assert abs(sum(r['damage_by_role'].values()) - r['real_damage']) < 1e-5
                    assert abs(sum(r['damage_by_delivery'].values()) - r['real_damage']) < 1e-5
            else:
                assert obj['waves']
                obj = {k: obj[k] for k in ['waves', 'lost_wave', 'seed', 'world', 'purchases'] if k in obj}
            data[kind] = obj
        payload['profiles'][tag] = data
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'wave_measure.json').write_text(json.dumps(payload, ensure_ascii=False, indent=1) + '\n')
    lines = ['# AO6 dalga ölçümleri', '',
             'Seed 3, klasik harita; mevcut sandbox yerleşimi, gerçek `_process` ve VFX zamanlayıcıları, 50 ms adım.',
             'Her sabit kurulum 1–15 arası 495 düşmanla karşılaşır. Sekiz common sharpshooter aynı konumlardadır.',
             'Arketipler fiyat eşit değildir; karşılaştırma her arketipin kendi eski eğrisine göredir.',
             'DPS gerçek kaldırılan HP / dalga süresidir (overkill yok). K/L = öldürülen / kaçan.', '']
    for build in ['single', 'area', 'field', 'mixed']:
        maps = [{r['wave']: r for r in payload['profiles'][tag]['damage'] if r['archetype'] == build} for tag in tags]
        lines += [f'## {build}', '', 'Tarifler: `' + '`, `'.join(maps[0][1]['recipes']) + '`.', '',
                  '| Dalga | ' + ' | '.join(label + ' DPS; K/L' for label in labels) + ' |',
                  '|---:|' + '---:|' * len(labels)]
        for n in range(1, 16):
            cells = [f'{m[n]["real_dps"]:.2f}; {m[n]["killed"]}/{m[n]["leaked"]}' for m in maps]
            lines.append(f'| {n} | ' + ' | '.join(cells) + ' |')
        lines += ['', '| Toplam | ' + ' | '.join(f'{sum(r["real_damage"] for r in m.values())/sum(r["seconds"] for r in m.values()):.2f}; {sum(r["killed"] for r in m.values())}/{sum(r["leaked"] for r in m.values())}' for m in maps) + ' |', '']
    lines += ['## Karma kurulumda alan kulelerinin gerçek hasar payı', '',
              'Bu olay türü ayrıştırması değildir: meteor kulelerinin bütün HP kaldırması alan rolüne, Light kulelerininki tek hedef rolüne yazılır.', '',
              '| Dalga | ' + ' | '.join(labels) + ' |', '|---:|' + '---:|' * len(labels)]
    for n in range(1, 16):
        values = []
        for tag in tags:
            r = next(r for r in payload['profiles'][tag]['damage'] if r['wave'] == n and r['archetype'] == 'mixed')
            values.append(f'%{100*r["damage_by_role"]["area"]/r["real_damage"]:.1f}')
        lines.append(f'| {n} | ' + ' | '.join(values) + ' |')
    for build in ['area', 'field', 'mixed']:
        lines += ['', f'## {build}: gerçek alan/zemin teslimlerinin hasar payı', '',
                  'HP kaldırması teslim yerinde, overkill hariç ölçülür; doğrudan isabet/DoT ve sekme/delme/parçalar ayrı kalır.', '',
                  '| Dalga | ' + ' | '.join(labels) + ' |', '|---:|' + '---:|' * len(labels)]
        for n in range(1, 16):
            cells = []
            for tag in tags:
                r = next(r for r in payload['profiles'][tag]['damage'] if r['wave'] == n and r['archetype'] == build)
                d = r['damage_by_delivery']
                cells.append(f'%{100*(d["area"]+d["field"])/r["real_damage"]:.1f}')
            lines.append(f'| {n} | ' + ' | '.join(cells) + ' |')
    for kind in ['econ', 'persona']:
        maps = [{r['wave']: r for r in payload['profiles'][tag][kind]['waves']} for tag in tags]
        lines += ['', f'## Gerçek satın alan {kind} botu', '',
                  '| Dalga | ' + ' | '.join(label + ' K/L; HP' for label in labels) + ' |', '|---:|' + '---:|' * len(labels)]
        for n in sorted(set().union(*(m.keys() for m in maps))):
            cells = []
            for m in maps:
                r = m.get(n)
                cells.append('—' if r is None else f'{r.get("kills", r.get("killed", "?"))}/{r.get("leaks", r.get("leaked", "?"))}; {r.get("castle_hp",r.get("hp","?"))}')
            lines.append(f'| {n} | ' + ' | '.join(cells) + ' |')
        lines += ['', 'Kaybedilen dalga: ' + ', '.join(f'{label}={payload["profiles"][tag][kind]["lost_wave"]}' for tag,label in zip(tags,labels)) + '.', '']
    (OUT / 'waves.md').write_text('\n'.join(lines) + '\n')
    print('ARMY_REPORT_OK:', len(tags) * 60, 'controlled build-waves; two real buying bots per profile')


if __name__ == '__main__': main()

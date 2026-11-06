#!/usr/bin/env python3
"""Inventory every JSON numeric leaf and runtime-script numeric literal with provenance.

Evaluated runtime tables complement (and never disguise) literal/source inventory.
Run from anywhere; outputs must remain inside this project.
"""
from __future__ import annotations
import argparse
import bisect
import json
from pathlib import Path
import re
from balance_common import ROOT, fingerprints, load_data, output_dir, run_godot


def leaves(value, key=''):
    if isinstance(value, dict):
        for k, child in value.items():
            yield from leaves(child, f'{key}.{k}' if key else str(k))
    elif isinstance(value, list):
        for i, child in enumerate(value):
            yield from leaves(child, f'{key}[{i}]')
    elif isinstance(value, (float, int)) and not isinstance(value, bool):
        yield key, value


def json_lines(text):
    """Exact JSON path -> original source line, including inline objects/arrays."""
    decoder = json.JSONDecoder()
    newlines = [-1] + [m.start() for m in re.finditer('\n', text)]
    positions = {}
    def ws(i):
        while i < len(text) and text[i].isspace(): i += 1
        return i
    def parse(i, key):
        i = ws(i)
        if text[i] == '{':
            i = ws(i + 1)
            while text[i] != '}':
                name, i = decoder.raw_decode(text, i)
                i = ws(i)
                assert text[i] == ':'
                i = ws(parse(i + 1, f'{key}.{name}' if key else name))
                if text[i] == ',': i = ws(i + 1)
            return i + 1
        if text[i] == '[':
            i = ws(i + 1); index = 0
            while text[i] != ']':
                i = ws(parse(i, f'{key}[{index}]')); index += 1
                if text[i] == ',': i = ws(i + 1)
            return i + 1
        positions[key] = bisect.bisect_right(newlines, i)
        return decoder.raw_decode(text, i)[1]
    parse(0, '')
    return positions


def category(file, key):
    if file == 'data/towers_v1.json':
        return 'passives' if key.startswith('passives.') else 'towers'
    if file == 'data/shop_v1.json' or file == 'data/merchants_v1.json': return 'costs/merchant'
    if key.startswith('runes.'): return 'runes'
    if key.startswith('economy.'): return 'income/costs'
    if key.startswith(('waves.', 'campaign.', 'entry.')): return 'enemies/campaign'
    return 'other/source inventory'


def inventory():
    rows = []
    for path in sorted((ROOT / 'data').glob('*.json')):
        file = path.relative_to(ROOT).as_posix()
        text = path.read_text(); positions = json_lines(text)
        base = dict(leaves(json.loads(text)))
        for key, value in leaves(load_data(path)):
            rows.append(dict(id=f'{file}:{key}', file=file, key=key, line=positions.get(key),
                             value=value, base_value=base.get(key), origin='data',
                             usage='historical' if '.superseded.' in key or key.startswith('coefficients.v1.') else ('reference target' if key.startswith('balance.') else 'declared'),
                             category=category(file, key), overridden=base.get(key) != value))
    # Preserve full expressions and function context: formula constants alone are not effective stats.
    tokens = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|#[^\n]*|(?<![\w.])-?(?:0[xX][0-9a-fA-F]+|0[bB][01]+|(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)(?!\w)')
    for path in sorted((ROOT / 'scripts').rglob('*.gd')):
        if path.name == 'data_override.gd': continue
        context = 'top-level'
        for number, line in enumerate(path.read_text().splitlines(), 1):
            if line.startswith(('func ', 'static func ')): context = line.split('func ', 1)[1].split('(')[0]
            for token in tokens.finditer(line):
                value = token.group()
                if value[0] in "\"'#": continue
                file = path.relative_to(ROOT).as_posix()
                rows.append(dict(id=f'{file}:{number}:{token.start()+1}', file=file,
                                 key=f'{context} literal column {token.start()+1}', line=number,
                                 value=int(value, 0) if value.lstrip('-').lower().startswith(('0x', '0b')) else (float(value) if any(c in value for c in '.eE') else int(value)),
                                 expression=line.strip(), origin='code', category='code candidates (includes visual/guards)'))
    return rows


def divergences(runtime):
    spec = load_data(ROOT / 'data/rune_mechanics_v1.json')
    result = []
    for kind, definition in runtime.get('enemies', {}).items():
        configured = spec['economy']['stones_per_kill'].get(kind)
        result.append(dict(kind='consumed_spec' if configured == definition['stones'] else 'value_mismatch',
                           subject=f'{kind} stones_per_kill', spec=configured, runtime=definition['stones'],
                           source='scripts/enemy.gd:get_types / scripts/game.gd:on_enemy_killed',
                           detail='Gerçek taş ödülü economy.stones_per_kill anahtarından yüklenen tür tanımından okunur.'))
    result.extend([
        dict(kind='data_driven_rule', subject='wave count / composition / champion', source='scripts/game.gd:army_rule, wave_schedule; scripts/world/campaign.gd:boss_wave', detail='waves.army ve camp_patterns sayı, karışım ve aralık adaylarını belirler; eksik alanlar 6+2n, tavan34, fast her3, brute her5 değerlerini korur. Boss her5 dalga. Eski paket grubu ve dış boşluk kullanılmaz.'),
        dict(kind='documented_runtime_reference_difference', subject='runtime scale and targeting', source='docs/DECISIONS.md:12-21; scripts/tower.gd; rules/python/sim.py', detail='Python reference scale ve kule sınıfı/pasif katmanını modellemez; hücre merkezli hedefleme farklıdır. Formül DPS gerçek Godot DPS yerine kullanılamaz.'),
        dict(kind='cost_semantics', subject='reference recipe cost vs actual shopping', source='scripts/rune_lib.gd:cost; scripts/economy.gd:rune_cost', detail='rl.cost referans taban maliyetidir; gerçek alım çarpanı, dalga sonrası fiyat soğuması, paket/tüccar ve paid stone fiyatı için satın alma defteri gerekir.'),
        dict(kind='legacy_default', subject='sharpshooter neutral legacy body', source='scripts/tower.gd:class_def', detail='Boş rolls olan tarihsel sharpshooter sınıf katsayılarını atlar. Ölçüm yeni ortak gövde zarlarıyla açık sınıfı kullanır.'),
        dict(kind='unconsumed_spec', subject='waves.packs group pause fields', source='scripts/game.gd:wave_schedule', detail='Paket boyutu ve dış boşluğu geçmiş zamanlayıcıya ait; güncel sürekli ordu packs[*][0] eşik ve [2] iç aralığını okur. waves.army.cadence ve gap_cap override edebilir; aralık tavanı varsayılan0.24sn.'),
        dict(kind='unconsumed_spec', subject='economy.sell.tower_refund_pct_of_paid', source='scripts/economy.gd:tower_refund', detail='Gerçek oran economy.shop.tower_sell_refund alanından okunur; min(paid,rebuild) tabanına uygulanır. Eski sell/superseded mana iadesi uygulanmaz.'),
        dict(kind='stale_comment', subject='scale.note / shop.note', source='data/rune_mechanics_v1.json:scale.note, economy.shop.note', detail='scale.note içindeki No campaign ramp güncel akışı anlatmaz: campaign.ramp uygulanır. Shop notundaki owned üssünün gerçeği satın alınan gövde sayısıdır, satış azaltmaz.'),
        dict(kind='implemented_carry', subject='map carry-over', source='scripts/game.gd:_next_map / _clear_run', detail='Mana ve taş bakiyesi %100 taşınır; yeni haritada kale HP yenilenir, kuleler/rünler/armory temizlenir. Artifact taşıması henüz boş liste kancasıdır; ek oran yaması yoktur.'),
        dict(kind='same_sink_alias', subject='light / scout exploration', source='scripts/world/probe.gd:step; data/world_v1.json:probe.mana_per_tile', detail='Bugünkü ışık/keşif maliyeti wisp uçuşunun karo başına mana ücretidir. Ayrı bir ışık satın alımı veya taşlı keşif ücreti uygulanmaz; iki kez sayılmaz.'),
    ])
    return result


def render(data):
    rt = data['runtime']; rows = data['numbers']
    out = ['# RuneCraft — oyun sayıları denetimi', '',
           'Üretilen kaynak envanteri + gerçek Godot metotlarıyla değerlendirilmiş tablolar. Denge önerisi değildir.', '',
           f"Sayısal kayıt: **{len(rows)}**; veri/kod ayrımı JSON `origin` alanında. Kod adayları görsel sabitleri, indeksleri ve korumaları da içerir; bunlar otomatik olarak denge ayarı sayılmaz.", '',
           'Satır numarası özgün kaynak içindir. Override ile yeni anahtarın kaynak satırı yoktur (`null`); `base_value` önceki değerdir. Tam derlenmiş her rün G1–G5 programı `numbers.json/runtime/runes` içinde.', '',
           '## Spec ↔ kod / referans sapmaları', '', '| Tür | Konu | Bulgular | Kaynak |', '|---|---|---|---|']
    for d in data['divergences']:
        detail = d['detail']
        if 'runtime' in d: detail += f" Spec={d['spec']}, runtime={d['runtime']}."
        out.append(f"| {d['kind']} | {d['subject']} | {detail} | `{d['source']}` |")
    out += ['', '## Düşmanlar', '', '| Tür | Can çarpanı | Hız karo/sn | Zırh | Taş/öldürme | Mana/öldürme |', '|---|---|---|---|---|---|']
    economy = load_data(ROOT / 'data/rune_mechanics_v1.json')['economy']
    for kind, d in rt.get('enemies', {}).items():
        out.append(f"| {kind} | {d['hp']} | {d['speed']} | {d['armor']} | {d['stones']} | {d.get('mana', economy['mana_per_kill'])} |")
    out += ['', '## Harita / kamp / dalga çalışma zamanı', '', 'Her harita 1–3 için kamp çarpanları uygulanır. Geometri map1 seed3; sonraki haritalar burada yeniden üretilmez. Kamp mesafeleri `runtime.camps`; gerçek kampanya profilleri ayrı araçtadır.', '', '| Harita | Kamp | Dalga | Ordu | Normal HP | Brute HP | Boss HP | Temizleme mana |', '|---|---|---|---|---|---|---|---|']
    for w in rt.get('waves', []):
        out.append(f"| {w['map']} | {w['camp']} | {w['wave']} | {w['count']} | {w['hp']['normal']:.3f} | {w['hp']['brute']:.3f} | {w['hp']['boss']:.3f} | {w['wave_clear_mana']} |")
    out += ['', '## Yeni ortak kule gövdeleri', '', '| Sınıf | Aralık sn | Kök güç çarpanı | Kale kotunda menzil | Özel değerler |', '|---|---|---|---|---|']
    for t in rt.get('towers', []):
        out.append(f"| {t['class']} | {t['interval_s']:.5f} | {t['power']:.5f} | {t['range_at_castle_level']:.3f} | `{json.dumps(t['special'])}` |")
    out += ['', '## Tek kaynak tablosu — tüm sayısal yapraklar ve kod sabitleri', '', 'Historical kayıtlar eski modeldir; reference target otomatik referans hedefidir. Declared alanlar için kullanım semantiği yukarıdaki sapma listesiyle birlikte okunur.', '', '| Kategori / kullanım | Kaynak:satır | Anahtar / bağlam | Değer |', '|---|---|---|---|']
    for row in rows:
        key = row['key'].replace('|', '\\|')
        out.append(f"| {row['category']} / {row.get('usage','candidate')} | `{row['file']}:{row['line'] or 'override'}` | `{key}` | {row['value']} |")
    return '\n'.join(out) + '\n'


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out', default=str(ROOT / 'docs/research/balance_v1'))
    p.add_argument('--source-only', action='store_true', help='Explicit incomplete audit without runtime dump')
    args = p.parse_args(); out = output_dir(args.out)
    before = fingerprints()
    runtime = {} if args.source_only else run_godot('tools/balance_dump.gd', out / 'runtime.json')
    data = dict(schema=1, complete=not args.source_only, source_hashes=before,
                numbers=inventory(), runtime=runtime, divergences=divergences(runtime))
    assert before == fingerprints(), 'Source JSON changed during audit'
    (out / 'numbers.json').write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    (out / 'NUMBERS.md').write_text(render(data))
    print(f"AUDIT_OK {len(data['numbers'])} numbers; runtime={not args.source_only}")


if __name__ == '__main__': main()

#!/usr/bin/env python3
"""Penpot PNG staging, conservative audit, visual diff and receipted apply.

Only Pillow is external. No engine, database or Docker is needed for audit/tests.
Exit codes: 0 clean/success, 1 findings or skipped apply, 2 invalid input/tool failure.
"""
from __future__ import annotations

import argparse
from collections import Counter, deque
import configparser
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import uuid

from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parents[1]
POLICY = ROOT / 'production/ui_design/pipeline_policy.json'
RARITY = r'(common|uncommon|rare|epic|legendary)'
NAME = re.compile(r'^[A-Za-z0-9][A-Za-z0-9_-]*$')
LABELS = {
    'empty': 'boş', 'edge_touch': 'kenara değiyor', 'islands': 'kopuk adacık',
    'opaque_background': 'opak dikdörtgen', 'corner_bracket': 'köşe/levha kalıntısı',
    'scale': '2x ölçü', 'dimensions': 'beklenen boyut', 'family_size': 'aile boyutu',
    'family_alignment': 'aile merkezi kaymış', 'nine_patch_size': '9-dilim payı',
    'nine_patch_seam': '9-dilim tekrar izi', 'invalid_png': 'geçersiz PNG',
}


def now():
    return datetime.now(timezone.utc).isoformat()


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def inside(path, root=ROOT):
    path = Path(path).resolve()
    if not path.is_relative_to(Path(root).resolve()):
        raise ValueError(f'Proje dışı yol: {path}')
    return path


def artifact(path, root=ROOT):
    path = inside(path, root)
    if not path.is_relative_to((Path(root) / 'tests/artifacts').resolve()):
        raise ValueError('Üretilen çıktı tests/artifacts altında olmalı')
    return path


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    # Validate the temporary sibling too; refuse an existing symlink.
    temp = path.with_name(path.name + '.pending')
    if temp.is_symlink() or path.is_symlink():
        raise ValueError('Çıktı sembolik bağ olamaz')
    temp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    temp.replace(path)


def valid_name(name):
    if not isinstance(name, str) or not NAME.fullmatch(name):
        raise ValueError(f'Geçersiz sprite adı: {name!r}')
    return name


def png(path):
    with Image.open(path) as im:
        if im.format != 'PNG':
            raise ValueError('PNG biçimi gerekli')
        return im.convert('RGBA')


class MediaAdapter:
    """All Postgres/Docker operations live here; fixture mode has the same rows.

    Fixture JSON: [{name, media_id: UUID, created_at: ISO8601, path: relative PNG}].
    """
    def __init__(self, fixture=None, root=ROOT, timeout=60):
        self.root = Path(root).resolve()
        self.fixture = inside(fixture, self.root) if fixture else None
        self.timeout = timeout

    def command(self, args):
        try:
            return subprocess.run(args, check=True, text=True, capture_output=True,
                                  timeout=self.timeout).stdout
        except subprocess.CalledProcessError as error:
            raise ValueError(f'{args[0]} çıkış {error.returncode}: {error.stderr.strip()[:1000]}') from error

    def rows(self, sources=None):
        if self.fixture:
            rows = json.loads(self.fixture.read_text())
            if not isinstance(rows, list):
                raise ValueError('Fixture liste olmalı')
        else:
            where = 'name in (' + ','.join("'" + s.replace("'", "''") + "'" for s in sources) + ')' if sources else "left(name, 6) = 'rcui__'"
            sql = ('select row_to_json(m) from (select distinct on (name) name, '
                   'media_id, created_at from file_media_object where ' + where +
                   ' order by name, created_at desc, media_id desc) m')
            output = self.command(['docker', 'exec', 'penpot-penpot-postgres-1',
                                   'psql', '-U', 'penpot', '-d', 'penpot', '-At', '-c', sql])
            rows = [json.loads(line) for line in output.splitlines() if line.strip()]
        latest = {}
        for row in rows:
            name = row['name']
            if sources and name not in sources or not sources and not name.startswith('rcui__'):
                continue
            uuid.UUID(row['media_id'])
            stamp = datetime.fromisoformat(row['created_at'].replace('Z', '+00:00'))
            if stamp.tzinfo is None:
                raise ValueError('Kaynak tarihi saat dilimi içermeli')
            key = (stamp, row['media_id'])
            previous = latest.get(name)
            if previous is None or key > previous[0]:
                latest[name] = (key, row)
        return {name: pair[1] for name, pair in latest.items()}

    def copy(self, row, target):
        if self.fixture:
            source = inside(self.fixture.parent / row['path'], self.root)
            shutil.copyfile(source, target)
        else:
            key = uuid.UUID(row['media_id']).hex
            self.command(['docker', 'cp', '-q',
                          'penpot-penpot-backend-1:/opt/data/assets/' + key[:2] + '/' + key[2:4] + '/' + key[4:], str(target)])


def pull(stage, adapter, names=None, manifest=None, root=ROOT):
    root = Path(root).resolve()
    stage = artifact(stage, root)
    if stage.exists() and any(stage.iterdir()):
        raise ValueError('Hazırlık klasörü boş olmalı; yeni bir --stage seçin')
    mapping = None
    if manifest:
        mapping = json.loads(inside(manifest, root).read_text())
        if not isinstance(mapping, dict) or not mapping:
            raise ValueError('Manifest {çıktı_adı: medya_adı} olmalı')
        for name, source in mapping.items():
            valid_name(name)
            if not isinstance(source, str) or not source or '\n' in source:
                raise ValueError('Geçersiz kaynak medya adı')
    elif names:
        mapping = {valid_name(n): 'rcui__' + n for n in names}
    rows = adapter.rows(set(mapping.values()) if mapping else None)
    if mapping is None:
        mapping = {valid_name(n[6:]): n for n in rows}
    if not mapping:
        raise ValueError('Kaynakta rcui medyası yok')
    missing = sorted(set(mapping.values()) - rows.keys())
    if missing:
        raise ValueError('Eksik medya: ' + ', '.join(missing))
    stage.mkdir(parents=True, exist_ok=True)
    records = []
    # A failed pull has no stage.json and cannot be applied.
    for name, source in sorted(mapping.items()):
        target = inside(stage / (name + '.png'), root)
        row = rows[source]
        adapter.copy(row, target)
        im = png(target)
        records.append({'name': name, 'source_media_name': source, 'media_id': row['media_id'],
                        'created_at': row['created_at'], 'pulled_at': now(),
                        'sha256': sha(target), 'size': list(im.size)})
    result = {'schema': 1, 'source': 'fixture' if adapter.fixture else 'docker',
              'selection': 'manifest' if manifest else ('names' if names else 'all_rcui'),
              'pulled_at': now(), 'records': records}
    write_json(stage / 'stage.json', result)
    return result


def components(mask):
    """8-connected alpha components, linear time, no scipy/numpy dependency."""
    w, h = mask.size
    bits = bytearray(mask.tobytes())
    groups = []
    for seed in range(w * h):
        if not bits[seed]:
            continue
        bits[seed] = 0
        queue = deque([seed])
        count, left, top, right, bottom = 0, w, h, 0, 0
        while queue:
            i = queue.popleft()
            y, x = divmod(i, w)
            count += 1
            left, top, right, bottom = min(left, x), min(top, y), max(right, x), max(bottom, y)
            for yy in range(max(0, y - 1), min(h, y + 2)):
                for xx in range(max(0, x - 1), min(w, x + 2)):
                    j = yy * w + xx
                    if bits[j]:
                        bits[j] = 0
                        queue.append(j)
        groups.append({'pixels': count, 'bbox': [left, top, right + 1, bottom + 1],
                       'edge': left <= 1 or top <= 1 or right >= w - 2 or bottom >= h - 2})
    return sorted(groups, key=lambda g: -g['pixels'])


def family(name):
    match = re.fullmatch('(.*)_' + RARITY, name)
    return match[1] if match else None


def policy_for(name, policy):
    result = {}
    for rule in policy.get('rules', []):
        if re.fullmatch(rule['pattern'], name):
            result.update(rule)
    result.update(policy.get('sprites', {}).get(name, {}))
    return result


def nine_patch(im, margins):
    w, h = im.size
    left, top, right, bottom = [round(x * 2) for x in margins]
    result = {'design_margins': margins, 'pixel_margins': [left, top, right, bottom]}
    if left + right >= w or top + bottom >= h or min(left, top, right, bottom) < 0:
        result['invalid'] = True
        return result
    # Premultiply over black and compare repeated ends of all three middle bands.
    # This catches an RGBA/alpha discontinuity, not merely a different transparent RGB.
    premult = Image.new('RGBA', im.size, (0, 0, 0, 0))
    premult.paste(im, mask=im.getchannel('A'))
    premult.putalpha(im.getchannel('A'))
    comparisons = []
    for a, b, axis in [(0, top, 'x'), (top, h - bottom, 'x'), (h - bottom, h, 'x'),
                       (0, left, 'y'), (left, w - right, 'y'), (w - right, w, 'y')]:
        if a == b:
            continue
        if axis == 'x':
            x = premult.crop((left, a, left + 1, b))
            y = premult.crop((w - right - 1, a, w - right, b))
        else:
            x = premult.crop((a, top, b, top + 1))
            y = premult.crop((a, h - bottom - 1, b, h - bottom))
        comparisons.append({'axis': axis, 'band': [a, b],
                            'mean_delta': round(max(ImageStat.Stat(ImageChops.difference(x, y)).mean), 3)})
    result['seams'] = comparisons
    # Vertical centre/edges matter only for panels (tile_details); most skins tile X only.
    return result


def audit_image(path, policy):
    name = valid_name(path.stem)
    row = {'name': name, 'sha256': sha(path), 'findings': [], 'family': family(name)}
    def flag(code, **detail):
        row['findings'].append({'code': code, 'label': LABELS[code], **detail})
    try:
        im = png(path)
    except (OSError, ValueError, Image.DecompressionBombError) as error:
        flag('invalid_png', detail=str(error))
        return row
    rule = policy_for(name, policy)
    w, h = im.size
    alpha = im.getchannel('A')
    bbox = alpha.getbbox()
    mask = alpha.point(lambda p: 255 if p >= 16 else 0)
    body = alpha.point(lambda p: 255 if p >= 96 else 0).getbbox()
    row.update(size=[w, h], alpha_bbox=list(bbox) if bbox else None,
               body_bbox=list(body) if body else None,
               center=[(body[0] + body[2]) / 2, (body[1] + body[3]) / 2] if body else None)
    if w % 2 or h % 2:
        flag('scale', scale=2)
    if 'design_size' in rule and [w, h] != [2 * x for x in rule['design_size']]:
        flag('dimensions', expected=[2 * x for x in rule['design_size']])
    if not bbox:
        flag('empty')
        return row
    edges = []
    for side, box in [('left', (0, 0, 1, h)), ('top', (0, 0, w, 1)),
                      ('right', (w - 1, 0, w, h)), ('bottom', (0, h - 1, w, h))]:
        if alpha.crop(box).getbbox():
            edges.append(side)
    row['edges'] = edges
    if edges:
        flag('edge_touch', sides=edges)
    groups = components(mask)
    row['components'] = groups
    islands = [g for g in groups[1:] if g['pixels'] <= max(8, groups[0]['pixels'] * .08)] if groups else []
    if islands:
        flag('islands', count=len(islands), edge_count=sum(g['edge'] for g in islands))
    x0, y0, x1, y1 = bbox
    region = alpha.crop(bbox)
    opaque = sum(region.histogram()[250:]) / ((x1 - x0) * (y1 - y0))
    row['opaque_bbox_fraction'] = round(opaque, 4)
    if opaque >= .97:
        flag('opaque_background', fraction=round(opaque, 4))
    # Color-connected edge rectangles/brackets may join the gem in the alpha mask.
    # Detect dominant flat-color contamination at corners, independent of gem hue.
    colors = Counter(im.get_flattened_data() if hasattr(im, 'get_flattened_data') else im.getdata())
    brackets = []
    for color, count in colors.most_common(12):
        if color[3] < 240 or count < w * h * .07:
            continue
        corner_count = sum(im.getpixel((x, y)) == color for x in (0, w - 1) for y in (0, h - 1))
        edge_count = sum(im.getpixel((x, y)) == color for x in range(w) for y in (0, h - 1))
        edge_count += sum(im.getpixel((x, y)) == color for y in range(1, h - 1) for x in (0, w - 1))
        if corner_count and edge_count >= (w + h) * .2:
            brackets.append({'rgba': list(color), 'pixels': count, 'edge_pixels': edge_count})
    if brackets:
        flag('corner_bracket', regions=brackets)
    if 'nine_patch' in rule:
        result = nine_patch(im, rule['nine_patch'])
        row['nine_patch'] = result
        if result.get('invalid'):
            flag('nine_patch_size')
        else:
            axes = ('x', 'y') if rule.get('tile_y') else ('x',)
            bad = [s for s in result['seams'] if s['axis'] in axes and s['mean_delta'] > policy.get('seam_tolerance', 12)]
            if bad:
                flag('nine_patch_seam', seams=bad)
    return row


def audit_directory(source, policy, reference=None, root=ROOT):
    source = inside(source, root)
    paths = {valid_name(p.stem): inside(p, root) for p in sorted(source.glob('*.png'))}
    if not paths:
        raise ValueError('Denetlenecek PNG yok')
    rows = [audit_image(p, policy) for p in paths.values()]
    peers = {}
    # Partial stages still have to match the installed siblings.
    if reference and inside(reference, root) != source:
        for p in sorted(Path(reference).glob('*.png')):
            if p.stem not in paths and family(p.stem):
                peers[p.stem] = audit_image(inside(p, root), policy)
    peers.update({r['name']: r for r in rows})
    families = {}
    for row in peers.values():
        if row['family'] and row.get('size'):
            families.setdefault(row['family'], []).append(row)
    for row in rows:
        siblings = families.get(row['family'], [])
        sizes = sorted({tuple(p['size']) for p in siblings})
        if len(sizes) > 1:
            row['findings'].append({'code': 'family_size', 'label': LABELS['family_size'], 'sizes': sizes})
        centers = [p['center'] for p in siblings if p.get('center') and p['size'] == row.get('size')]
        if len(centers) > 1:
            spread = [max(p[i] for p in centers) - min(p[i] for p in centers) for i in (0, 1)]
            if max(spread) > policy.get('alignment_tolerance_px', 2):
                row['findings'].append({'code': 'family_alignment', 'label': LABELS['family_alignment'], 'spread_px': spread})
    counts = Counter(f['code'] for r in rows for f in r['findings'])
    return {'schema': 1, 'audited_at': now(), 'source': str(source.relative_to(Path(root).resolve())),
            'policy_sha256': hashlib.sha256(json.dumps(policy, sort_keys=True).encode()).hexdigest(),
            'summary': {'total': len(rows), 'clean': sum(not r['findings'] for r in rows),
                        'flagged': sum(bool(r['findings']) for r in rows), 'findings': dict(sorted(counts.items()))},
            'images': rows}


def checker(size):
    im = Image.new('RGBA', size, '#d0d0d0')
    draw = ImageDraw.Draw(im)
    for y in range(0, size[1], 8):
        for x in range(0, size[0], 8):
            if (x // 8 + y // 8) % 2:
                draw.rectangle((x, y, x + 7, y + 7), fill='#eeeeee')
    return im


def contact(rows, source, out):
    """Native pixels ×4; shelf-packed pages bounded to ~16M pixels per sheet."""
    files, placements, cursor_x, cursor_y, line_h = [], [], 0, 0, 0
    width = max(2048, max(r.get('size', [32, 32])[0] * 4 + 16 for r in rows))
    limit = max(4096, max(r.get('size', [32, 32])[1] * 4 + 100 for r in rows))

    def flush():
        if not placements:
            return
        sheet = Image.new('RGB', (width, max(y + h for _, x, y, w, h in placements)), '#202128')
        draw = ImageDraw.Draw(sheet)
        for row, x, y, w, h in placements:
            color = '#ff7e7e' if row['findings'] else '#99ddaa'
            draw.rectangle((x + 2, y + 2, x + w - 3, y + h - 3), outline=color, width=3)
            draw.text((x + 8, y + 8), row['name'], fill=color)
            codes = [f['code'] for f in row['findings']] or ['CLEAN']
            for j, code in enumerate(codes):
                draw.text((x + 8, y + 24 + j * 9), code, fill=color)
            try:
                im = png(source / (row['name'] + '.png')).resize((row['size'][0] * 4, row['size'][1] * 4), Image.Resampling.NEAREST)
                base = checker(im.size)
                base.alpha_composite(im)
                sheet.paste(base.convert('RGB'), (x + 8, y + 84))
            except (OSError, ValueError, KeyError):
                pass
        target = out / ('contact.png' if not files else f'contact-{len(files) + 1:03}.png')
        inside(target, out)
        sheet.save(target)
        files.append(target.name)

    for row in rows:
        w = max(200, row.get('size', [32, 32])[0] * 4 + 16)
        h = row.get('size', [32, 32])[1] * 4 + 100
        if cursor_x + w > width:
            cursor_x, cursor_y, line_h = 0, cursor_y + line_h, 0
        if cursor_y + h > limit and placements:
            flush()
            placements, cursor_x, cursor_y, line_h = [], 0, 0, 0
        placements.append((row, cursor_x, cursor_y, w, h))
        cursor_x += w
        line_h = max(line_h, h)
    flush()
    return files


def save_audit(result, source, out, root=ROOT):
    out = artifact(out, root)
    out.mkdir(parents=True, exist_ok=True)
    # Include all entries; flagged-first ordering keeps the defects easy to find.
    rows = sorted(result['images'], key=lambda r: (not bool(r['findings']), r['name']))
    result['contact_sheets'] = contact(rows, Path(source), out)
    write_json(inside(out / 'audit.json', root), result)
    summary = result['summary']
    text = f"{summary['total']} PNG: {summary['clean']} temiz, {summary['flagged']} sorun şüpheli.\n"
    text += '\n'.join(f"{r['name']}: " + ', '.join(f['label'] for f in r['findings']) for r in rows if r['findings']) + '\n'
    inside(out / 'summary.txt', root).write_text(text)
    return summary


def diff(stage, installed, out, root=ROOT):
    stage, installed, out = inside(stage, root), inside(installed, root), artifact(out, root)
    staged = {valid_name(p.stem): inside(p, root) for p in stage.glob('*.png')}
    current = {valid_name(p.stem): inside(p, root) for p in installed.glob('*.png')}
    if not staged:
        raise ValueError('Hazırlıkta PNG yok')
    out.mkdir(parents=True, exist_ok=True)
    result = {'schema': 1, 'created_at': now(), 'scope': 'stage snapshot; missing_in_stage is not proof of deletion in Penpot',
              'new': [], 'changed': [], 'unchanged': [], 'missing_in_stage': sorted(current.keys() - staged.keys()),
              'missing_in_penpot': None}
    manifest = stage / 'stage.json'
    if manifest.exists():
        meta = json.loads(inside(manifest, root).read_text())
        records = meta.get('records', [])
        complete = (meta.get('schema') == 1 and meta.get('source') == 'docker' and
                    meta.get('selection') == 'all_rcui' and
                    {r['name'] for r in records} == staged.keys() and
                    all(sha(staged[r['name']]) == r['sha256'] for r in records))
        if complete:
            result['scope'] = 'full rcui media catalog at pull time; not live board deletion evidence'
            result['missing_in_penpot'] = result['missing_in_stage']
    for name, path in sorted(staged.items()):
        after = png(path)
        before = png(current[name]) if name in current else None
        if before is None:
            result['new'].append(name)
            continue
        size = (max(before.width, after.width), max(before.height, after.height))
        a, b = Image.new('RGBA', size), Image.new('RGBA', size)
        a.paste(before); b.paste(after)
        delta = ImageChops.difference(a, b)
        channels = delta.split()
        mask = channels[0]
        for channel in channels[1:]:
            mask = ImageChops.lighter(mask, channel)
        changed = size[0] * size[1] - mask.histogram()[0]
        if not changed and before.size == after.size:
            result['unchanged'].append(name)
            continue
        preview = Image.new('RGB', (520, 280), '#25252b')
        d = ImageDraw.Draw(preview)
        for i, (label, im) in enumerate([('BEFORE', before), ('AFTER', after)]):
            d.text((i * 260 + 8, 8), label + ' ' + str(im.size), fill='white')
            thumb = im.copy(); thumb.thumbnail((248, 248))
            base = checker(thumb.size); base.alpha_composite(thumb)
            preview.paste(base.convert('RGB'), (i * 260 + 8, 28))
        target = inside(out / (name + '.png'), root)
        preview.save(target)
        result['changed'].append({'name': name, 'changed_pixels': changed,
                                  'pixel_fraction': changed / (size[0] * size[1]),
                                  'mean_channel_delta': ImageStat.Stat(delta).mean,
                                  'before_size': list(before.size), 'after_size': list(after.size),
                                  'preview': target.name})
    result['summary'] = {k: len(result[k]) for k in ('new', 'changed', 'unchanged', 'missing_in_stage')}
    write_json(inside(out / 'diff.json', root), result)
    return result


def import_status(path):
    sidecar = Path(str(path) + '.import')
    if not sidecar.exists():
        return {'status': 'missing', 'detail': 'Skin.tex uses Image.load_from_file; mipmaps generated at runtime; no import sidecar changed'}
    cfg = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        cfg.read_string(sidecar.read_text())
        params = cfg['params']
        actual = {k: params.get(k) for k in ('mipmaps/generate', 'compress/mode')}
        # Existing runtime needs lossless UI; .import is normally bypassed by Skin.tex.
        issues = [k for k, v in {'mipmaps/generate': 'false', 'compress/mode': '0'}.items() if actual.get(k) != v]
        return {'status': 'inconsistent' if issues else 'consistent', 'actual': actual, 'issues': issues,
                'filter': 'Godot 4 filter is runtime CanvasItem/project setting, not .import; Skin rune uses linear+mipmaps'}
    except (configparser.Error, KeyError, OSError) as error:
        return {'status': 'inconsistent', 'detail': str(error)}


def apply(stage, policy, allow=(), root=ROOT):
    root = Path(root).resolve()
    stage = artifact(stage, root)
    meta = json.loads(inside(stage / 'stage.json', root).read_text())
    if meta.get('schema') != 1 or meta.get('source') not in ('fixture', 'docker'):
        raise ValueError('Geçersiz hazırlık makbuzu')
    records = meta['records']
    by_name = {valid_name(r['name']): r for r in records}
    if len(by_name) != len(records) or not records:
        raise ValueError('Boş/çift hazırlık kaydı')
    files = {p.stem for p in stage.glob('*.png')}
    if files != by_name.keys():
        raise ValueError('PNG/kaynak kayıt kümesi uyuşmuyor')
    allow = set(allow)
    if allow - files:
        raise ValueError('Hazırlıkta olmayan --allow adı')
    for name, record in by_name.items():
        uuid.UUID(record['media_id'])
        datetime.fromisoformat(record['created_at'].replace('Z', '+00:00'))
        if not record.get('source_media_name') or sha(inside(stage / (name + '.png'), root)) != record['sha256']:
            raise ValueError('Kaynak hash/kimlik uyuşmazlığı: ' + name)
    dest = inside(root / 'assets/ui', root)
    # Never trust an earlier audit.json: re-audit current bytes and current siblings.
    audit = audit_directory(stage, policy, reference=dest, root=root)
    selected, skipped = [], []
    for row in audit['images']:
        if any(f['code'] == 'invalid_png' for f in row['findings']):
            raise ValueError('Geçersiz PNG --allow ile geçilemez: ' + row['name'])
        (selected if not row['findings'] or row['name'] in allow else skipped).append(row)
    stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ') + '-' + uuid.uuid4().hex[:8]
    receipts = inside(root / 'production/ui_design/receipts', root)
    backup = inside(receipts / (stamp + '-backup'), root)
    receipt_path = inside(receipts / (stamp + '.json'), root)
    # Validate every destination before the first mutation; retain exact previous bytes.
    for row in selected:
        inside(dest / (row['name'] + '.png'), root)
    receipt = {'schema': 1, 'applied_at': now(), 'stage_source': meta['source'],
               'policy_sha256': audit['policy_sha256'], 'status': 'prepared', 'files': [],
               'skipped': [{'name': r['name'], 'findings': r['findings']} for r in skipped]}
    for row in selected:
        target = dest / (row['name'] + '.png')
        record = dict(by_name[row['name']])
        inside(Path(str(target) + '.import'), root)
        record.update(output=str(target.relative_to(root)), previous_sha256=sha(target) if target.exists() else None,
                      allowed=row['name'] in allow, findings=row['findings'], import_settings=import_status(target))
        if target.exists():
            backup.mkdir(parents=True, exist_ok=True)
            saved = inside(backup / target.name, root)
            shutil.copyfile(target, saved)
            record['backup'] = str(saved.relative_to(root))
        receipt['files'].append(record)
    write_json(receipt_path, receipt)
    applied = []
    try:
        dest.mkdir(parents=True, exist_ok=True)
        for row in selected:
            name = row['name']; target = dest / (name + '.png')
            temp = inside(dest / (name + '.png.pending'), root)
            if temp.is_symlink():
                raise ValueError('Geçici hedef sembolik bağ')
            shutil.copyfile(stage / (name + '.png'), temp)
            if sha(temp) != by_name[name]['sha256']:
                raise ValueError('Apply sırasında kaynak değişti: ' + name)
            temp.replace(target)
            applied.append(name)
        receipt['status'] = 'applied'
        write_json(receipt_path, receipt)
    except Exception:
        for name in applied:
            record = next(r for r in receipt['files'] if r['name'] == name)
            target = dest / (name + '.png')
            if record['previous_sha256']:
                shutil.copyfile(root / record['backup'], target)
            else:
                target.unlink(missing_ok=True)
        receipt['status'] = 'rolled_back'
        write_json(receipt_path, receipt)
        raise
    receipt['receipt'] = str(receipt_path.relative_to(root))
    return receipt


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    p = sub.add_parser('pull', help='Penpot → yalnız hazırlık')
    selection = p.add_mutually_exclusive_group()
    selection.add_argument('--names', nargs='+')
    selection.add_argument('--manifest')
    p.add_argument('--fixture', help='Docker yerine fixture JSON')
    p.add_argument('--stage', default='tests/artifacts/penpot_stage')
    p = sub.add_parser('audit', help='PNG denetimi + 4x kontak sayfaları')
    p.add_argument('source', nargs='?', default='assets/ui')
    p.add_argument('--out', default='tests/artifacts/penpot_audit')
    p.add_argument('--reference', default='assets/ui')
    p = sub.add_parser('diff', help='hazırlık ↔ mevcut PNG piksel farkı')
    p.add_argument('--stage', default='tests/artifacts/penpot_stage')
    p.add_argument('--installed', default='assets/ui')
    p.add_argument('--out', default='tests/artifacts/penpot_diff')
    p = sub.add_parser('apply', help='taze audit + açık isim istisnası + makbuz')
    p.add_argument('--stage', default='tests/artifacts/penpot_stage')
    p.add_argument('--allow', nargs='+', default=[])
    args = parser.parse_args(argv)
    # Relative paths always resolve against project, never caller's staging cwd.
    for key in ('source', 'out', 'stage', 'installed', 'fixture', 'manifest', 'reference'):
        value = getattr(args, key, None)
        if value:
            setattr(args, key, inside(ROOT / value))
    policy = json.loads(POLICY.read_text())
    if args.command == 'pull':
        result = pull(args.stage, MediaAdapter(args.fixture), args.names, args.manifest)
        print(f"{len(result['records'])} PNG hazırlığa çekildi; assets/ui değişmedi.")
        return 0
    if args.command == 'audit':
        result = audit_directory(args.source, policy, args.reference)
        summary = save_audit(result, args.source, args.out)
        print(f"{summary['total']} PNG: {summary['clean']} temiz, {summary['flagged']} sorun şüpheli; {args.out.relative_to(ROOT)}/audit.json")
        return int(summary['flagged'] > 0)
    if args.command == 'diff':
        result = diff(args.stage, args.installed, args.out)
        print(json.dumps(result['summary'], ensure_ascii=False))
        return 0
    result = apply(args.stage, policy, args.allow)
    print(f"{len(result['files'])} uygulandı, {len(result['skipped'])} engellendi; makbuz: {result['receipt']}")
    return int(bool(result['skipped']))


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (ValueError, OSError, KeyError, TypeError, subprocess.SubprocessError) as error:
        print('HATA: ' + str(error), file=sys.stderr)
        raise SystemExit(2)

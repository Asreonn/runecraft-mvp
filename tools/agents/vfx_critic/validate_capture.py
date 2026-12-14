"""Reject incomplete GPU evidence before making contact sheets; no quality score.
Round 9 (REVIEW_8-8): camp-cleared captures must cover the ceremony's END state —
the final frame reaches >= 1.70 s and no loot pack is still live or pending.
Round 10 (REVIEW_9-3/5): tower captures must carry real-body evidence (full view
scale, visible meshes, the true socket anchor) and the summon captures must include
a frame inside the unsummon dissolve window, not just six files.
Round 11 (REVIEW_10-5): the tower body is proven by REAL bounds and is_visible_in_tree()
counts — the genuine current/prism fixtures show TWO visible meshes, so the old
unconditional ">= 3 meshes" rule rejected every real tower capture.
"""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[3]
INVENTORY = json.loads((PROJECT / 'tests/visual/vfx_inventory.json').read_text())
REQUIRED_EVENTS = INVENTORY['required_events']
MECHANICS = json.loads((PROJECT / 'data/rune_mechanics_v1.json').read_text())
SCALE = json.loads((PROJECT / 'production/specs/voxel_scale.json').read_text())
BODIES_META = json.loads((PROJECT / 'assets/units/bodies/bodies_meta.json').read_text())['models']
TOWER_VIEW_SCALE = 0.72
SUMMON_DISSOLVE = ('golem + punch + slam', 'volcano eruption + blobs', 'hive + beetles + focus')
SUPPORT_RADII = {
    'support pulse': MECHANICS['enemies']['support']['support']['radius'] * SCALE['tile_world_units'],
    'support small radius': 1.0 * SCALE['tile_world_units'],
    'support suppressed': 3.0 * SCALE['tile_world_units'],
}


def validate_support_rows(rows, context):
    """Check radius evidence independently of the newer camera/frame contract."""
    assert rows, f'{context}: missing support sequence'
    radius = SUPPORT_RADII[rows[-1]['name']]
    for row in rows:
        assert math.isclose(row.get('support_radius', -1), radius, abs_tol=1e-6), f'{context}: wrong support radius'
    contacts = rows[-1].get('support_contacts', [])
    assert contacts and all(math.isclose(c['radius'], radius, abs_tol=1e-6) for c in contacts), f'{context}: missing support contacts'
    assert all(0 <= c['distance'] <= radius + 1e-8 for c in contacts), f'{context}: support contact outside radius'


def _yaw_delta(a, b):
    return (a - b + math.pi) % math.tau - math.pi


def validate_actor(row):
    actor = row.get('actor', {})
    scale = actor.get('scale', [])
    assert len(scale) == 3 and all(math.isclose(x, 1.0, abs_tol=1e-6) for x in scale), f"{row['file']}: actor frozen in spawn scale"
    bounds = actor.get('world_bounds', [])
    assert len(bounds) == 3 and all(math.isfinite(x) and x > 0 for x in bounds) and bounds[1] > .1, f"{row['file']}: missing real model bounds"
    assert abs(actor.get('ground_gap', float('inf'))) < .15, f"{row['file']}: model detached from ground"
    if row['group'] in ('burst', 'projectile', 'status', 'beam', 'tick'):
        assert actor.get('visible_actors') == 1, f"{row['file']}: single-target fixture must show one actor"


def validate_tower(row):
    """R10 (REVIEW_9-3): a tower capture is valid only if it photographed the real body —
    the pop tween's flat leftover is rejected — at the true socket anchor height.
    R11 (REVIEW_10-5): the body is proven by REAL mesh/bounds evidence and
    is_visible_in_tree() counts, not by a guessed fixed 'three meshes' threshold (the
    genuine current/prism bodies show two visible meshes)."""
    ev = row.get('tower_evidence')
    assert ev, f"{row['file']}: tower capture missing real-body evidence"
    assert all(math.isclose(x, TOWER_VIEW_SCALE, abs_tol=1e-6) for x in ev.get('model_scale', [])), \
        f"{row['file']}: tower body frozen in a pop-tween scale, not the real view scale"
    assert ev.get('visible_meshes', 0) >= 1, f"{row['file']}: tower body shows no real meshes"
    bounds = ev.get('model_bounds', [])
    assert len(bounds) == 3 and all(math.isfinite(x) and x > 0.05 for x in bounds) and bounds[1] > 0.3, \
        f"{row['file']}: tower body has no real 3D bounds (flat pop leftover)"
    socket = ev.get('socket_world', [])
    assert len(socket) == 3 and all(math.isfinite(x) for x in socket), f"{row['file']}: missing socket world anchor"
    meta = BODIES_META.get(f"{ev.get('body')}_g{ev.get('grade')}", {})
    expected = float(meta.get('rune_y', 2.05)) * TOWER_VIEW_SCALE
    assert math.isclose(socket[1], expected, abs_tol=1e-4), \
        f"{row['file']}: socket anchor {socket[1]:.4f} is not the body's real rune_y ({expected:.4f})"
    base, _, _ = row['name'].partition(' prism')
    if base in ('rune socket', 'rune unsocket'):
        expected_body = 'prism' if row['name'].endswith(' prism') else 'current'
        assert ev.get('body') == expected_body, f"{row['file']}: wrong fixture body for {row['name']}"


def validate_camera(row):
    file = row['file']
    zoom = 8.0 if row['camera'] == 'close' else 24.0
    assert all(math.isclose(row.get(key, -1), zoom, abs_tol=1e-5) for key in ('zoom', 'requested_zoom')), f'{file}: wrong measured camera zoom'
    basis = row.get('camera_basis', [])
    assert len(basis) == 3 and all(len(v) == 3 and all(math.isfinite(x) for x in v) for v in basis), f'{file}: missing measured camera basis'
    dot = lambda a, b: sum(x * y for x, y in zip(a, b))
    assert all(abs(dot(a, b) - (1 if i == j else 0)) < 1e-5 for i, a in enumerate(basis) for j, b in enumerate(basis)), f'{file}: invalid camera basis'
    right = basis[0]
    yaw = math.atan2(-right[2], right[0])
    recorded_yaw = row.get('camera_yaw', float('nan'))
    assert math.isfinite(recorded_yaw) and abs(_yaw_delta(recorded_yaw, yaw)) < 1e-5, f'{file}: camera yaw/basis mismatch'
    corner = 1 if row['name'].endswith(' turned') else 0
    assert row.get('yaw_index') == corner, f'{file}: wrong camera corner'
    assert abs(_yaw_delta(yaw, math.pi / 4 + corner * math.pi / 2)) < 1e-5, f'{file}: wrong measured camera corner'
    assert abs(right[1]) < 1e-5 and abs(basis[2][1] - math.sqrt(.5)) < 1e-5, f'{file}: wrong camera pitch'


def validate_camera_turn(base, turned, context):
    assert abs(_yaw_delta(turned['camera_yaw'], base['camera_yaw']) - math.pi / 2) < 1e-5, f'{context}: camera did not turn 90 degrees'
    for before, after in zip(base['camera_basis'], turned['camera_basis']):
        # Godot Basis(Vector3.UP, PI / 2): (x, y, z) -> (z, y, -x).
        assert math.dist([before[2], before[1], -before[0]], after) < 1e-5, f'{context}: camera basis did not turn 90 degrees'


def validate_capture(root, groups):
    # Fixtures exercise visible states. Internal markers use the host state.
    states = set(MECHANICS['statuses']) - {'static', 'ramp', 'conductive', 'focus', 'harvest', 'guard', 'held', 'death_watch'}
    states.update(['haste', 'support_buff', 'trailing', 'blessed', 'marching'])
    assert states <= set(INVENTORY['groups']['status']), 'inventory omits an authored status'
    bursts = {rune['element'] for rune in MECHANICS['runes'].values()} | {'shield'}
    assert bursts <= set(INVENTORY['groups']['burst']), 'inventory omits an authored element burst'
    contacts = {'contact ' + el for el in bursts}
    assert contacts <= set(INVENTORY['groups']['burst']), 'inventory omits an authored element contact'
    root = Path(root)
    total = 0
    samples = 0
    for group in groups:
        path = root / group / 'index.json'
        data = json.loads(path.read_text())
        assert data.get('device') and data.get('renderer') != 'dummy', f'{path}: real renderer required'
        deltas = data.get('clock_deltas', [])
        assert len(deltas) >= 8 and all(math.isfinite(d) and abs(d - 1 / 60) <= 1e-7 for d in deltas), f'{path}: unverified engine clock'
        shots = data['shots']
        assert shots, f'{path}: empty index'
        by_sample = defaultdict(list)
        files = set()
        for row in shots:
            assert row['group'] == group, f'{path}: wrong group'
            file = row['file']
            assert file not in files, f'{path}: duplicate frame {file}'
            files.add(file)
            image = path.parent / file
            assert image.is_file() and image.stat().st_size > 0, f'{image}: missing frame'
            frame = row['frame']
            age = row['age']
            expected = max(0, math.ceil(row['requested_age'] * 60 - .000001))
            assert row['clock'] == 'engine_fixed_fps_60', f'{file}: wrong clock'
            assert frame == expected == row['engine_frames'], f'{file}: frame clock mismatch'
            assert all(abs(row[key] - frame / 60) <= .00001 for key in ('age', 'game_age', 'kit_age')), f'{file}: age mismatch'
            assert row['camera'] in ('close', 'game'), f'{file}: wrong camera'
            for event in row.get('fixture_events', {}).values():
                assert event['emitted'] > 0 and 0 <= event['age'] <= age + .00001, f'{file}: invalid emission evidence'
            validate_camera(row)
            validate_actor(row)
            if row.get('tower_evidence') or row['group'] == 'tower' and row['name'].startswith('rune '):
                validate_tower(row)
            for contact in row.get('support_contacts', []):
                assert 0 <= contact['distance'] <= contact['radius'] + 1e-8, f'{file}: support contact outside radius'
            by_sample[(row['name'], row['camera'])].append(row)
        names = {name for name, _ in by_sample}
        assert group in INVENTORY['groups'], f'{path}: unknown inventory group'
        expected_names = set(INVENTORY['groups'][group])
        assert names == expected_names, f'{path}: inventory mismatch missing={sorted(expected_names - names)} extra={sorted(names - expected_names)}'
        for name in names:
            for camera in ('close', 'game'):
                rows = sorted(by_sample[(name, camera)], key=lambda r: r['frame'])
                assert len({row['frame'] for row in rows}) >= 6, f'{group}/{name}/{camera}: missing six-frame sequence'
                if name.endswith(' turned'):
                    base = {row['frame']: row for row in by_sample[(name.removesuffix(' turned'), camera)]}
                    assert set(base) == {row['frame'] for row in rows}, f'{group}/{name}/{camera}: unmatched turned frame sequence'
                    for row in rows:
                        validate_camera_turn(base[row['frame']], row, f'{group}/{name}/{camera}')
                if name.startswith(('water push', 'route gather', 'route stream')):
                    paths = [p for row in rows for p in row.get('flow_paths', [])]
                    assert paths and all(math.dist(p['from'], p['to']) > .00001 for p in paths), f'{group}/{name}/{camera}: missing directed travel'
                if name in SUPPORT_RADII:
                    validate_support_rows(rows, f'{group}/{name}/{camera}')
                if name == 'camp cleared':
                    # REVIEW_8-8: the last frame must cover the ceremony's END state — every
                    # staged loot pop released, nothing live or still pending (age >= 1.70 s).
                    last = rows[-1]
                    assert last['age'] >= 1.70, f'{group}/{name}/{camera}: final frame does not reach the ladder end'
                    stats = last.get('stats', {})
                    live = stats.get('packfx', {}).get('live', -1)
                    pending = stats.get('pending_packs', -1)
                    assert live == 0 and pending == 0, f'{group}/{name}/{camera}: loot ladder still live/pending in the final frame'
                if name in SUMMON_DISSOLVE:
                    # R10 (REVIEW_9-5): six files are not enough — one frame must sit INSIDE
                    # the unsummon's active dissolve window (event age .. +0.45 s).
                    un = rows[-1].get('fixture_events', {}).get('unsummon')
                    assert un and un['emitted'] > 0, f'{group}/{name}/{camera}: missing unsummon emission evidence'
                    active = [row for row in rows if un['age'] <= row['age'] <= un['age'] + 0.45]
                    assert active, f'{group}/{name}/{camera}: no frame inside the unsummon dissolve window'
                for event_name in REQUIRED_EVENTS.get(name, ()):
                    assert rows[-1].get('fixture_events', {}).get(event_name, {}).get('emitted', 0) > 0, f'{group}/{name}/{camera}: missing {event_name}'
        total += len(shots)
        samples += len(by_sample)
    return {'groups': len(groups), 'camera_sequences': samples, 'frames': total, 'ok': True}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('groups', nargs='+')
    args = parser.parse_args()
    result = validate_capture(args.root, args.groups)
    (args.root / 'capture_validation.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result))

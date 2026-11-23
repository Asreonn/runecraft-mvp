"""Capture evidence must prove fixed clocks, both cameras and actual enemy events."""
import copy
import json
import math
from pathlib import Path
import runpy
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
MODULE = runpy.run_path(str(ROOT / 'tools/agents/vfx_critic/validate_capture.py'))
VALIDATE = MODULE['validate_capture']
INVENTORY = MODULE['INVENTORY']
SUPPORT_RADII = MODULE['SUPPORT_RADII']
BODIES_META = MODULE['BODIES_META']
TOWER_VIEW_SCALE = MODULE['TOWER_VIEW_SCALE']
FRAMES = [3, 8, 15, 30, 42, 54]
# The camp reward ladder lives until ~1.68 s; its capture ages must cover the END state
# (REVIEW_8-8): the six frames are the authored showcase ages 0.05..1.75 s.
CAMP_FRAMES = [3, 21, 51, 75, 93, 105]
# R10 (REVIEW_9-5): the golem's dissolve runs 1.60..2.05 s; its frames are the authored
# showcase ages 0.05..2.05 s so one frame lands inside the active window.
GOLEM_FRAMES = [3, 18, 36, 66, 102, 123]
VOLCANO_FRAMES = [3, 18, 36, 72, 129, 150]


def tower_evidence(name):
    """R11 (REVIEW_10-5): mirrors the REAL capture evidence — the genuine current/prism
    bodies photograph with two visible meshes and true 3D world bounds, never the old
    invented 'nine meshes' that hid the validator mismatch."""
    body = 'prism' if name.endswith('prism') else 'current'
    socket_y = float(BODIES_META[f'{body}_g1']['rune_y']) * TOWER_VIEW_SCALE
    return dict(body=body, grade=1, model_scale=[TOWER_VIEW_SCALE] * 3,
        view_scale=TOWER_VIEW_SCALE, visible_meshes=2, model_bounds=[.98, 1.62, .98],
        socket_world=[.5, socket_y, .5], rune_scale=[.5] * 3)


def sample_frames(group: str, name: str) -> list:
    if group == 'tower' and name == 'camp cleared':
        return CAMP_FRAMES
    if group == 'summon' and name == 'golem + punch + slam':
        return GOLEM_FRAMES
    if group == 'summon' and name in ('volcano eruption + blobs', 'hive + beetles + focus'):
        return VOLCANO_FRAMES
    return FRAMES


def camera_evidence(name, camera):
    corner = 1 if name.endswith(' turned') else 0
    yaw = math.pi / 4 + corner * math.pi / 2
    c, s, p = math.cos(yaw), math.sin(yaw), math.sqrt(.5)
    zoom = 8.0 if camera == 'close' else 24.0
    return dict(yaw_index=corner, camera_yaw=yaw, zoom=zoom, requested_zoom=zoom,
        actor=dict(scale=[1, 1, 1], model_scale=[.448]*3, world_bounds=[.2, .3, .2], ground_gap=.02, visible_actors=1),
        camera_basis=[[c, 0, -s], [-s*p, p, -c*p], [s*p, p, c*p]])


class CaptureTest(unittest.TestCase):
    def setUp(self):
        artifacts = ROOT / 'tests/artifacts/vfx_stage/round_6/capture_fixtures'
        artifacts.mkdir(parents=True, exist_ok=True)
        self.tmp = tempfile.TemporaryDirectory(dir=artifacts)
        self.root = Path(self.tmp.name)
        self.group = self.root / 'enemy'
        self.group.mkdir()
        self.shots = []
        self.deltas = [1 / 60] * 8
        for name in INVENTORY['groups']['enemy']:
            events = INVENTORY['required_events'].get(name, [])
            for camera in ['close', 'game']:
                for frame in FRAMES:
                    file = f'{len(self.shots)}.png'
                    (self.group / file).write_bytes(b'frame-content')
                    self.shots.append(dict(file=file, group='enemy', name=name, camera=camera,
                        frame=frame, engine_frames=frame, requested_age=frame/60,
                        age=frame/60, game_age=frame/60, kit_age=frame/60,
                        clock='engine_fixed_fps_60', support_radius=SUPPORT_RADII.get(name, 5.0),
                        support_contacts=[dict(distance=1.0, radius=SUPPORT_RADII.get(name, 5.0))], fixture_events={
                            event: dict(emitted=3, age=.04, eid=7) for event in events},
                        **camera_evidence(name, camera)))

    def tearDown(self):
        self.tmp.cleanup()

    def validate(self):
        (self.group / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=self.shots)))
        return VALIDATE(self.root, ['enemy'])

    def test_complete_capture(self):
        self.assertEqual(self.validate(), dict(groups=1, camera_sequences=16, frames=96, ok=True))

    def test_unmeasured_or_wrong_engine_clock_is_rejected(self):
        for deltas in [[], [1 / 60] * 7, [1 / 30] * 8, [float('nan')] * 8, [1 / 60] * 7 + [.017]]:
            with self.subTest(deltas=deltas):
                self.deltas = deltas
                with self.assertRaisesRegex(AssertionError, 'unverified engine clock'):
                    self.validate()

    def test_each_clock_mismatch_is_rejected(self):
        original = copy.deepcopy(self.shots[0])
        for key in ['engine_frames', 'game_age', 'kit_age', 'age', 'requested_age']:
            with self.subTest(key=key):
                self.shots[0] = copy.deepcopy(original)
                self.shots[0][key] += 1
                with self.assertRaises(AssertionError): self.validate()

    def test_missing_camera_is_rejected(self):
        self.shots = [r for r in self.shots if r['camera'] == 'close']
        with self.assertRaises(AssertionError): self.validate()

    def test_missing_late_frame_is_rejected(self):
        self.shots.pop()
        with self.assertRaises(AssertionError): self.validate()

    def test_old_three_frame_sequence_is_rejected(self):
        self.shots = [row for row in self.shots if row['frame'] in [3, 15, 54]]
        with self.assertRaisesRegex(AssertionError, 'missing six-frame sequence'): self.validate()

    def test_missing_enemy_sample_is_rejected(self):
        self.shots = [r for r in self.shots if r['name'] == 'support pulse']
        with self.assertRaises(AssertionError): self.validate()

    def test_catalog_label_without_emission_is_rejected(self):
        for row in self.shots: row['fixture_events'] = {}
        with self.assertRaises(AssertionError): self.validate()

    def test_zero_emission_is_rejected(self):
        for row in self.shots:
            for event in row['fixture_events'].values(): event['emitted'] = 0
        with self.assertRaises(AssertionError): self.validate()

    def test_missing_png_is_rejected(self):
        (self.group / self.shots[0]['file']).unlink()
        with self.assertRaises(AssertionError): self.validate()

    def test_duplicate_frame_is_rejected(self):
        self.shots.append(copy.deepcopy(self.shots[0]))
        with self.assertRaises(AssertionError): self.validate()

    def test_any_whole_sample_removal_is_rejected(self):
        original = copy.deepcopy(self.shots)
        for name in INVENTORY['groups']['enemy']:
            with self.subTest(name=name):
                self.shots = [r for r in original if r['name'] != name]
                with self.assertRaisesRegex(AssertionError, 'inventory mismatch'): self.validate()

    def test_other_groups_require_full_inventory(self):
        for group, names in INVENTORY['groups'].items():
            if group == 'enemy': continue
            folder = self.root / group
            folder.mkdir(exist_ok=True)
            complete = []
            for name in names:
                for camera in ['close', 'game']:
                    for frame in sample_frames(group, name):
                        file = f'{len(complete)}.png'
                        (folder / file).write_bytes(b'frame-content')
                        row = copy.deepcopy(self.shots[0])
                        row.update(group=group, name=name, camera=camera, file=file,
                            frame=frame, engine_frames=frame, requested_age=frame/60,
                            age=frame/60, kit_age=frame/60, game_age=frame/60,
                            flow_paths=[{'from': [0,0,0], 'to': [1,0,0]}],
                            fixture_events={event: dict(emitted=3, age=.04, eid=7)
                                for event in INVENTORY['required_events'].get(name, [])})
                        if group == 'tower' and name.startswith('rune '):
                            # R10 (REVIEW_9-3): rune captures must carry real-body evidence.
                            row['tower_evidence'] = tower_evidence(name)
                        # real capture rows carry the live-pack counters the camp rule reads
                        row['stats'] = {'packfx': dict(live=0), 'pending_packs': 0}
                        row.update(camera_evidence(name, camera))
                        complete.append(row)
            def write(rows):
                (folder / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=rows)))
            write(complete)
            self.assertTrue(VALIDATE(self.root, [group])['ok'])
            if group == 'chain':
                without_motion = copy.deepcopy(complete)
                for row in without_motion: row['flow_paths'] = []
                write(without_motion)
                with self.assertRaisesRegex(AssertionError, 'missing directed travel'): VALIDATE(self.root, [group])
                label_only = copy.deepcopy(complete)
                for row in label_only:
                    if row['name'].endswith(' turned'):
                        row.update(camera_evidence(row['name'].removesuffix(' turned'), row['camera']))
                        row['yaw_index'] = 1
                write(label_only)
                with self.assertRaisesRegex(AssertionError, 'wrong measured camera corner'): VALIDATE(self.root, [group])
            for name in names:
                with self.subTest(group=group, name=name):
                    write([r for r in complete if r['name'] != name])
                    with self.assertRaises(AssertionError): VALIDATE(self.root, [group])

    def _write_tower_camp(self, frames, live):
        folder = self.root / 'tower'
        folder.mkdir(exist_ok=True)
        rows = []
        for camera in ['close', 'game']:
            for frame in frames:
                file = f'camp_{len(rows)}.png'
                (folder / file).write_bytes(b'frame-content')
                row = copy.deepcopy(self.shots[0])
                row.update(group='tower', name='camp cleared', camera=camera, file=file,
                    frame=frame, engine_frames=frame, requested_age=frame/60,
                    age=frame/60, kit_age=frame/60, game_age=frame/60,
                    flow_paths=[{'from': [0,0,0], 'to': [1,0,0]}],
                    fixture_events={}, stats={'packfx': dict(live=live), 'pending_packs': 0})
                row.update(camera_evidence('camp cleared', camera))
                rows.append(row)
        (folder / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=rows)))

    def test_camp_capture_without_end_state_is_rejected(self):
        # REVIEW_8-8: the old 1.20 s tower ages hid the loot ladder's end state; a capture
        # that stops early, or whose final frame still has live/pending packs, is not valid evidence.
        original = list(INVENTORY['groups']['tower'])
        try:
            INVENTORY['groups']['tower'] = ['camp cleared']
            self._write_tower_camp(FRAMES, 0)
            with self.assertRaisesRegex(AssertionError, 'does not reach the ladder end'):
                VALIDATE(self.root, ['tower'])
            self._write_tower_camp(CAMP_FRAMES, 2)
            with self.assertRaisesRegex(AssertionError, 'still live/pending'):
                VALIDATE(self.root, ['tower'])
            self._write_tower_camp(CAMP_FRAMES, 0)
            self.assertTrue(VALIDATE(self.root, ['tower'])['ok'])
        finally:
            INVENTORY['groups']['tower'][:] = original

    def _write_summon_golem(self, frames, unsummon_age):
        folder = self.root / 'summon'
        folder.mkdir(exist_ok=True)
        rows = []
        for camera in ['close', 'game']:
            for frame in frames:
                file = f'golem_{len(rows)}.png'
                (folder / file).write_bytes(b'frame-content')
                row = copy.deepcopy(self.shots[0])
                row.update(group='summon', name='golem + punch + slam', camera=camera, file=file,
                    frame=frame, engine_frames=frame, requested_age=frame/60,
                    age=frame/60, kit_age=frame/60, game_age=frame/60,
                    flow_paths=[{'from': [0,0,0], 'to': [1,0,0]}],
                    fixture_events={'unsummon': dict(emitted=3, age=unsummon_age, eid=-1)}
                        if frame / 60 >= unsummon_age else {},
                    stats={'packfx': dict(live=0), 'pending_packs': 0})
                row.update(camera_evidence('golem + punch + slam', camera))
                rows.append(row)
        (folder / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=rows)))

    def test_summon_capture_without_active_unsummon_frame_is_rejected(self):
        # R10 (REVIEW_9-5): the R9 golem ages jumped 1.10 -> 2.30 s, so the 1.60 s dissolve
        # never appeared in any frame. A capture without a frame inside the unsummon window
        # (or without its emission evidence) is not valid evidence.
        original = list(INVENTORY['groups']['summon'])
        try:
            INVENTORY['groups']['summon'] = ['golem + punch + slam']
            # the R9 ages: nothing between 1.60 and 2.05 s
            self._write_summon_golem([3, 18, 36, 66, 138, 180], 1.6)
            with self.assertRaisesRegex(AssertionError, 'unsummon dissolve window'):
                VALIDATE(self.root, ['summon'])
            # evidence missing entirely
            self._write_summon_golem(GOLEM_FRAMES, 1.6)
            rows = json.loads((self.root / 'summon' / 'index.json').read_text())['shots']
            for row in rows: row['fixture_events'] = {}
            (self.root / 'summon' / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=rows)))
            with self.assertRaisesRegex(AssertionError, 'missing unsummon emission'):
                VALIDATE(self.root, ['summon'])
            # the R10 ages: 1.70 and 2.05 sit inside the window
            self._write_summon_golem(GOLEM_FRAMES, 1.6)
            self.assertTrue(VALIDATE(self.root, ['summon'])['ok'])
        finally:
            INVENTORY['groups']['summon'][:] = original

    def _write_tower_rune(self, frames, ev_over=None):
        folder = self.root / 'tower'
        folder.mkdir(exist_ok=True)
        rows = []
        for camera in ['close', 'game']:
            for frame in frames:
                file = f'rune_{len(rows)}.png'
                (folder / file).write_bytes(b'frame-content')
                row = copy.deepcopy(self.shots[0])
                row.update(group='tower', name='rune socket', camera=camera, file=file,
                    frame=frame, engine_frames=frame, requested_age=frame/60,
                    age=frame/60, kit_age=frame/60, game_age=frame/60,
                    flow_paths=[{'from': [0,0,0], 'to': [1,0,0]}],
                    fixture_events={}, stats={'packfx': dict(live=0), 'pending_packs': 0},
                    tower_evidence=tower_evidence('rune socket'))
                if ev_over:
                    row['tower_evidence'].update(ev_over)
                row.update(camera_evidence('rune socket', camera))
                rows.append(row)
        (folder / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=rows)))

    def test_tower_capture_with_flat_body_or_wrong_socket_is_rejected(self):
        # R10 (REVIEW_9-3): the isolation left the pop tween's flat platform on camera; a
        # rune capture without full-scale real-body evidence is not valid evidence.
        # R11 (REVIEW_10-5): the body is judged by REAL bounds + is_visible_in_tree()
        # counts; the genuine two-mesh fixtures pass, flat or missing bounds are rejected.
        original = list(INVENTORY['groups']['tower'])
        try:
            INVENTORY['groups']['tower'] = ['rune socket']
            self._write_tower_rune(FRAMES, dict(model_scale=[.9, .05, .9]))
            with self.assertRaisesRegex(AssertionError, 'pop-tween scale'):
                VALIDATE(self.root, ['tower'])
            self._write_tower_rune(FRAMES, dict(visible_meshes=0))
            with self.assertRaisesRegex(AssertionError, 'no real meshes'):
                VALIDATE(self.root, ['tower'])
            self._write_tower_rune(FRAMES, dict(model_bounds=[.9, .01, .9]))
            with self.assertRaisesRegex(AssertionError, 'no real 3D bounds'):
                VALIDATE(self.root, ['tower'])
            self._write_tower_rune(FRAMES, dict(model_bounds=[]))
            with self.assertRaisesRegex(AssertionError, 'no real 3D bounds'):
                VALIDATE(self.root, ['tower'])
            self._write_tower_rune(FRAMES, dict(socket_world=[.5, .45, .5]))
            with self.assertRaisesRegex(AssertionError, 'real rune_y'):
                VALIDATE(self.root, ['tower'])
            rows = json.loads((self.root / 'tower' / 'index.json').read_text())['shots']
            for row in rows: row.pop('tower_evidence')
            (self.root / 'tower' / 'index.json').write_text(json.dumps(dict(device='test GPU', renderer='gl_compatibility', clock_deltas=self.deltas, shots=rows)))
            with self.assertRaisesRegex(AssertionError, 'missing real-body evidence'):
                VALIDATE(self.root, ['tower'])
            # the REAL current/prism proof: two visible meshes with true 3D bounds pass
            self._write_tower_rune(FRAMES)
            self.assertTrue(VALIDATE(self.root, ['tower'])['ok'])
        finally:
            INVENTORY['groups']['tower'][:] = original

    def test_authored_status_cannot_be_removed_from_inventory(self):
        original = list(INVENTORY['groups']['status'])
        try:
            INVENTORY['groups']['status'].remove('imprint')
            with self.assertRaisesRegex(AssertionError, 'omits an authored status'): self.validate()
        finally:
            INVENTORY['groups']['status'][:] = original

    def test_authored_burst_cannot_be_removed_from_inventory(self):
        original = list(INVENTORY['groups']['burst'])
        try:
            INVENTORY['groups']['burst'].remove('wind')
            with self.assertRaisesRegex(AssertionError, 'omits an authored element burst'): self.validate()
        finally:
            INVENTORY['groups']['burst'][:] = original

    def test_authored_contact_cannot_be_removed_from_inventory(self):
        original = list(INVENTORY['groups']['burst'])
        try:
            INVENTORY['groups']['burst'].remove('contact light')
            with self.assertRaisesRegex(AssertionError, 'omits an authored element contact'): self.validate()
        finally:
            INVENTORY['groups']['burst'][:] = original

    def test_flat_spawn_actor_is_rejected(self):
        self.shots[0]['actor']['scale'] = [.2, .05, .2]
        with self.assertRaisesRegex(AssertionError, 'spawn scale'): self.validate()

    def test_buried_model_is_rejected(self):
        self.shots[0]['actor']['ground_gap'] = -.5
        with self.assertRaisesRegex(AssertionError, 'detached from ground'): self.validate()

    def test_flat_model_bounds_are_rejected(self):
        self.shots[0]['actor']['world_bounds'][1] = .01
        with self.assertRaisesRegex(AssertionError, 'real model bounds'): self.validate()

    def test_single_target_cannot_have_five_visible_actors(self):
        row = copy.deepcopy(self.shots[0])
        row['group'] = 'status'
        row['actor']['visible_actors'] = 5
        with self.assertRaisesRegex(AssertionError, 'show one actor'): MODULE['validate_actor'](row)

    def test_every_tick_sample_rejects_multiple_visible_actors(self):
        for name in INVENTORY['groups']['tick']:
            for camera in ('close', 'game'):
                with self.subTest(name=name, camera=camera):
                    row = copy.deepcopy(self.shots[0])
                    row.update(group='tick', name=name, camera=camera)
                    row['actor']['visible_actors'] = 5
                    with self.assertRaisesRegex(AssertionError, 'show one actor'):
                        MODULE['validate_actor'](row)
                    row['actor']['visible_actors'] = 1
                    MODULE['validate_actor'](row)

    def test_camera_corner_mismatch_is_rejected(self):
        self.shots[0]['yaw_index'] = 1
        with self.assertRaises(AssertionError): self.validate()

    def test_camera_measurements_are_required(self):
        original = copy.deepcopy(self.shots[0])
        for key in ('camera_basis', 'camera_yaw', 'zoom', 'requested_zoom', 'yaw_index'):
            with self.subTest(key=key):
                self.shots[0] = copy.deepcopy(original)
                del self.shots[0][key]
                with self.assertRaises(AssertionError): self.validate()

    def test_camera_yaw_must_match_actual_basis(self):
        self.shots[0]['camera_yaw'] += math.pi / 2
        with self.assertRaisesRegex(AssertionError, 'camera yaw/basis mismatch'): self.validate()

    def test_camera_basis_must_be_orthonormal(self):
        self.shots[0]['camera_basis'][0][0] *= 2
        with self.assertRaisesRegex(AssertionError, 'invalid camera basis'): self.validate()

    def test_actual_camera_zoom_is_required(self):
        for camera, wrong_zoom in [('close', 4.2), ('game', 8.0)]:
            with self.subTest(camera=camera):
                row = next(row for row in self.shots if row['camera'] == camera)
                row['zoom'] = wrong_zoom
                with self.assertRaisesRegex(AssertionError, 'wrong measured camera zoom'): self.validate()
                row['zoom'] = 8.0 if camera == 'close' else 24.0

    def test_real_round6_support_index_uses_mechanical_default_radius(self):
        path = ROOT / 'tests/artifacts/vfx_stage/claude_r6/enemy/index.json'
        if not path.is_file(): self.skipTest('Claude round6 GPU evidence unavailable')
        shots = json.loads(path.read_text())['shots']
        validate = MODULE['validate_support_rows']
        self.assertEqual(SUPPORT_RADII['support pulse'], 5.0)
        for name, radius in [('support pulse', 5.0), ('support small radius', 2.0), ('support suppressed', 6.0)]:
            for camera in ['close', 'game']:
                with self.subTest(name=name, camera=camera):
                    rows = sorted((r for r in shots if r['name'] == name and r['camera'] == camera), key=lambda r: r['frame'])
                    self.assertTrue(rows)
                    self.assertEqual({row['support_radius'] for row in rows}, {radius})
                    validate(rows, f'claude_r6/{name}/{camera}')
                    wrong = copy.deepcopy(rows)
                    for row in wrong:
                        row['support_radius'] = 6.0 if name == 'support pulse' else 5.0
                    with self.assertRaisesRegex(AssertionError, 'wrong support radius'):
                        validate(wrong, f'claude_r6/{name}/{camera}')

    def test_support_contact_radius_must_match_mechanics(self):
        for row in self.shots:
            if row['name'] == 'support pulse': row['support_contacts'] = [dict(distance=1.0, radius=6.0)]
        with self.assertRaisesRegex(AssertionError, 'missing support contacts'): self.validate()

    def test_wrong_group_is_rejected(self):
        self.shots[0]['group'] = 'death'
        with self.assertRaisesRegex(AssertionError, 'wrong group'): self.validate()

    def test_support_radius_mismatch_is_rejected(self):
        for row in self.shots: row['support_radius'] = 99.0
        with self.assertRaises(AssertionError): self.validate()

    def test_contact_outside_support_radius_is_rejected(self):
        self.shots[0]['support_contacts'] = [dict(distance=6.01, radius=6.0)]
        with self.assertRaises(AssertionError): self.validate()

    def test_empty_index_is_rejected(self):
        self.shots.clear()
        with self.assertRaises(AssertionError): self.validate()


if __name__ == '__main__':
    unittest.main()

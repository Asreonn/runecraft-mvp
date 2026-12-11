"""Generic motion behavior and unmodified C2 semantic data compatibility."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from PIL import Image

from ..core.errors import ARTIFACTS, FactoryError
from ..core.registry import Registry
from ..motion import ease, export_motion, load_motion, sample_spec, sample_track, render_spec, validate_motion

FIXTURE = "tools/asset_factory_2d/tests/fixtures/motion_numeric.json"


class MotionTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.registry = Registry()

    def test_keyframes_random_access_vector_and_hold(self):
        track = {'target': 'fixture', 'property': 'transform.translate', 'duration': 200,
                 'keyframes': [{'time': 0, 'value': [0, 2]}, {'time': 100, 'value': [10, 4]}, {'time': 200, 'value': [0, 8]}]}
        self.assertEqual(sample_track(track, .3), [0, 8])
        self.assertAlmostEqual(sample_track(track, .05)[0], 5)
        self.assertEqual(sample_track(track, 0), [0, 2])
        self.assertAlmostEqual(sample_track(track, .05)[0], 5)

    def test_easing_overshoot(self):
        self.assertGreater(ease(.7, [1/3, 1.6, 2/3, 1]), 1)

    def test_all_c2_specs_and_reduced_forms(self):
        for name in ('ritual', 'drag_drop', 'graft_ring'):
            motion = load_motion(self.registry, 'motion.craft.'+name)
            sampled = sample_spec(motion, .1)
            self.assertTrue(sampled['tracks'])
            self.assertTrue(sample_spec(motion, 0, reduced_motion=True)['actions'])
            with self.assertRaisesRegex(FactoryError, 'authored scene'):
                render_spec(self.registry, motion, 0)

    def test_invalid_timing(self):
        with self.assertRaises(FactoryError):
            validate_motion({'duration': 10, 'tracks': [{'start': 20, 'until': 10}],
                             'reduced_motion': {'duration': 0, 'tracks': []}})

    def test_reduced_tracks_are_independent(self):
        spec = {'duration': 100, 'tracks': [], 'reduced_motion': {'duration': 0, 'tracks': [
            {'target': 'a', 'property': 'opacity', 'duration': 0, 'from': 0, 'to': 1}]}}
        self.assertEqual(sample_spec(spec, 0, reduced_motion=True)['tracks'][0]['value'], 1)
        self.assertEqual(sample_spec(spec, 1, reduced_motion=True)['tracks'][0]['value'], 1)

    def test_numeric_fixture_binds_screen_blend_and_reduced_pose(self):
        motion = load_motion(self.registry, FIXTURE)
        spec = render_spec(self.registry, motion, .1)
        self.assertAlmostEqual(spec['layers'][0]['opacity'], .5)
        self.assertEqual(spec['layers'][0]['blend'], 'screen')
        reduced = render_spec(self.registry, motion, 0, reduced_motion=True)
        self.assertEqual(reduced['layers'][0]['opacity'], 1)

    def test_time_rejects_nonfinite_and_negative(self):
        for time in (-1, float('nan'), float('inf')):
            with self.assertRaises(FactoryError):
                sample_spec({'duration': 1, 'tracks': []}, time)

    def test_semantic_effects_use_application_handlers(self):
        motion = load_motion(self.registry, "motion.craft.ritual")
        fixture = load_motion(self.registry, FIXTURE)["scene"]
        events = []

        def collect(frame, event, time):
            self.assertEqual(frame["size"], {"w": 32, "h": 32})
            events.append((event, time))

        effects = {track["effect"]: collect for track in motion["tracks"]}
        returned = render_spec(self.registry, motion, 1.3, scene=fixture, effects=effects)
        self.assertEqual(fixture["layers"], returned["layers"])
        self.assertEqual(len(events), len(motion["tracks"]))
        self.assertTrue(any(event.get("active") and time == 1.3 for event, time in events))
        reduced = motion["reduced_motion"]["actions"]
        events.clear()
        render_spec(self.registry, motion, 0, scene=fixture, reduced_motion=True,
                    effects={action["effect"]: collect for action in reduced})
        self.assertEqual([event for event, _ in events], reduced)

    def test_gif_encoding_and_png_bytes_are_repeatable(self):
        ARTIFACTS.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(dir=ARTIFACTS, prefix="motion-test-") as folder:
            destination = Path(folder)
            first = export_motion(self.registry, FIXTURE, destination / "first", fps=10, format="gif")
            again = export_motion(self.registry, FIXTURE, destination / "again", fps=10)
            self.assertEqual(first["frames"], 2)
            self.assertEqual(again["frames"], 2)
            for left, right in zip(first["out"], again["out"]):
                self.assertEqual(Path(left).read_bytes(), Path(right).read_bytes())
            with Image.open(destination / "first/motion.gif") as clip:
                self.assertEqual((clip.size, clip.n_frames), ((32, 32), 2))

    def test_conflicting_vector_shapes_and_invalid_keyframe_easing(self):
        template = {"target": "x", "property": "opacity", "duration": 20}
        reduced = {"duration": 0, "tracks": []}
        cases = (
            template | {"from": [0], "to": 1},
            template | {"keyframes": [{"time": 0, "value": 0}, {"time": 20, "value": 1, "easing": [3, 0, 0, 1]}]},
        )
        for track in cases:
            with self.subTest(track=track), self.assertRaises(FactoryError):
                validate_motion({"duration": 20, "tracks": [track], "reduced_motion": reduced})

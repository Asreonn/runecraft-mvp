#!/usr/bin/env python3
"""Client transport boundary tests, without starting an engine or using desktop user data."""
from argparse import Namespace
import contextlib
import fcntl
import io
from pathlib import Path
import sys
import tempfile
import threading
import time
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
import player_transport as transport


class ClientBoundary(unittest.TestCase):
    def setUp(self):
        artifacts = ROOT / 'tests/artifacts'
        artifacts.mkdir(parents=True, exist_ok=True)
        self.temporary = tempfile.TemporaryDirectory(prefix='player-client-', dir=artifacts)
        self.out = Path(self.temporary.name)
        for folder in ('inbox', 'outbox'):
            (self.out / folder).mkdir()
        self.live = (self.out / 'server.lock').open('a')
        fcntl.flock(self.live, fcntl.LOCK_EX)
        transport.atomic(self.out / 'server.json', {'status': 'ready', 'request_id': 0})
        self.actions = self.out / 'input.json'
        transport.atomic(self.actions, [])
        self.args = Namespace(send=[str(self.out), str(self.actions)], timeout=1)

    def tearDown(self):
        self.live.close()
        self.temporary.cleanup()

    def test_acknowledged_client_prints_only_matching_summary(self):
        # A transport peer publishes only after the client atomically publishes its request.
        def peer():
            request = self.out / 'inbox/actions_1.json'
            deadline = time.monotonic() + 1
            while not request.exists() and time.monotonic() < deadline:
                time.sleep(.005)
            if request.exists():
                transport.atomic(self.out / 'outbox/done_1', {'ok': True, 'summary': 'wave=1 castle_hp=20 mana=80.000 stones=6 kills=0 leaks=0 refused=0'})
        worker = threading.Thread(target=peer)
        worker.start()
        printed = io.StringIO()
        try:
            with contextlib.redirect_stdout(printed):
                transport.send(self.args)
        finally:
            worker.join(timeout=2)
        self.assertEqual(transport.read(self.out / 'inbox/actions_1.json'), [])
        self.assertEqual(printed.getvalue(), 'wave=1 castle_hp=20 mana=80.000 stones=6 kills=0 leaks=0 refused=0\n')

    def test_timeout_preserves_exact_submitted_request(self):
        self.args.timeout = .03
        transport.atomic(self.actions, [{'type': 'start_wave'}])
        with self.assertRaises(TimeoutError):
            transport.send(self.args)
        self.assertEqual(transport.read(self.out / 'inbox/actions_1.json'), [{'type': 'start_wave'}])
        self.assertFalse((self.out / 'outbox/done_1').exists())

    def test_malformed_json_never_publishes_a_request(self):
        for text in ['{"type":"start_wave"}', '[{"type":"wait","seconds":NaN}]', '[{"type":"wait","seconds":1e999}]']:
            self.actions.write_text(text)
            with self.assertRaises(ValueError):
                transport.send(self.args)
            self.assertEqual(list((self.out / 'inbox').iterdir()), [])

    def test_dead_server_and_external_output_are_rejected(self):
        fcntl.flock(self.live, fcntl.LOCK_UN)
        with self.assertRaisesRegex(RuntimeError, 'not running'):
            transport.send(self.args)
        with self.assertRaises(ValueError):
            transport.project_path(ROOT.parent / 'external-player-output')
        self.assertEqual(list((self.out / 'inbox').iterdir()), [])


if __name__ == '__main__':
    unittest.main()

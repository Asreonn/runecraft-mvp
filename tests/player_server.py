#!/usr/bin/env python3
"""Real serve/send vs replay acceptance and seed-3 wave timings; all artifacts stay in project."""
import argparse
import copy
import fcntl
import json
import math
import os
from pathlib import Path
import signal
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import player_transport as transport


def invoke(*args, timeout=1200):
    result = subprocess.run(['bash', 'tools/play_turn.sh', *map(str, args)], cwd=ROOT,
                            capture_output=True, text=True, timeout=timeout)
    if result.returncode:
        raise AssertionError(result.stdout + result.stderr)
    return result.stdout.strip()


def wait_until(predicate, timeout=180):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(.02)
    raise AssertionError('Timed out waiting for server')


def start(out, cap=600):
    (out / 'stop').unlink(missing_ok=True)
    old_pid = transport.read(out / 'server.json').get('pid') if (out / 'server.json').exists() else None
    process = subprocess.Popen(['bash', 'tools/play_turn.sh', '--serve', '--seed', '3', '--out', str(out),
                                '--max-seconds', str(cap)], cwd=ROOT,
                               stdout=(out / 'supervisor.log').open('w'), stderr=subprocess.STDOUT)
    def ready():
        if process.poll() is not None:
            raise AssertionError((out / 'supervisor.log').read_text() + (out / 'server-console.log').read_text())
        return (out / 'server.json').exists() and transport.read(out / 'server.json')['status'] == 'ready' and transport.read(out / 'server.json')['pid'] != old_pid
    try:
        wait_until(ready, timeout=1200)
    except BaseException:
        process.terminate()
        process.wait(timeout=15)
        raise
    return process


def stop(process, out):
    (out / 'stop').touch()
    process.wait(timeout=30)
    assert process.returncode == 0, (out / 'supervisor.log').read_text()
    assert transport.read(out / 'server.json')['status'] == 'stopped'


class Plan:
    """Scripted legal UI operations. Prices come from the shared spec; map choices from observations."""
    def __init__(self, observation):
        self.obs = observation
        self.actions = [{'type': 'early_call'}]
        self.spec = json.loads((ROOT / 'data/rune_mechanics_v1.json').read_text())
        self.econ = self.spec['economy']
        self.shop = self.econ['shop']
        self.mana = observation['hud']['mana'] + observation['hud']['countdown'] * self.econ['mana_regen_per_s']
        self.stones = observation['hud']['stones']
        self.inv = [copy.deepcopy(row['item']) for row in observation['inventory']]
        self.counts = {}
        for row in observation['shop']:
            if row['kind'] == 'rune':
                base = self.econ['rune_buy_g1_mana'][self.spec['runes'][row['rune']]['buy']]
                self.counts[row['rune']] = next(k for k in range(100) if self.price(base, k) == row['price'])
        self.next_tower = max([row['id'] for row in observation['towers']] + [-1]) + 1
        self.occupied = [row['cell'] for row in observation['towers']]
        self.armory = [row['item'] for row in observation['armory']]

    @staticmethod
    def rounded(number):
        return math.floor(number + .5)

    def price(self, base, count):
        return self.rounded(base * min(self.shop['rune_price_growth'] ** count, self.shop['rune_price_max_mult']))

    def action(self, kind, **fields):
        self.actions.append(dict(type=kind, **fields))

    def free(self):
        return self.inv.index(None)

    def combine(self, a, b):
        grade = self.inv[a]['grade']
        self.mana -= self.econ['combine']['fee_mana_per_target_grade_minus_1'] * grade
        self.action('combine', a=a, b=b)
        self.inv[a]['grade'] += 1
        self.inv[b] = None
        return a

    def acquire(self, rune, grade):
        if grade > 1:
            a = self.acquire(rune, grade - 1)
            b = self.acquire(rune, grade - 1)
            return self.combine(a, b)
        slot = self.free()
        base = self.econ['rune_buy_g1_mana'][self.spec['runes'][rune]['buy']]
        self.mana -= self.price(base, self.counts[rune])
        self.counts[rune] += 1
        self.action('buy_rune', rune=rune)
        self.inv[slot] = dict(rune=rune, grade=1)
        return slot

    def socket(self, tower, slot):
        self.action('socket', tower=tower, inventory=slot)
        self.inv[slot] = None

    def upgrade(self, tower):
        slot = self.free()
        self.action('unsocket', tower=tower['id'])
        self.inv[slot] = copy.deepcopy(tower['rune'])
        donor = self.acquire(tower['rune']['rune'], tower['rune']['grade'])
        self.combine(slot, donor)
        self.socket(tower['id'], slot)

    def build(self, rune, grade, cell):
        body = next(row for row in self.obs['shop'] if row['kind'] == 'tower' and row['body'] == 'hunter')
        self.stones -= body['price']
        armory = self.armory.index(None)
        self.action('buy_tower', body=body['body'], grade=1)
        self.action('build', armory=armory, cell=cell)
        slot = self.acquire(rune, grade)
        self.socket(self.next_tower, slot)
        self.next_tower += 1
        self.occupied.append(cell)

    def affordable(self, operation):
        candidate = copy.deepcopy(self)
        operation(candidate)
        if candidate.mana >= 1 and candidate.stones >= 0:
            self.__dict__ = candidate.__dict__
            return True
        return False


def bot(observation):
    plan = Plan(observation)
    path = [row['cell'] for row in observation['map']['cells'] if row['path']]
    levels = {tuple(row['cell']): row['level'] for row in observation['map']['cells']}
    legal = next(row for row in observation['actions'] if row['type'] == 'build')['arguments']['cell']
    def coverage(cell):
        reach = plan.spec['reference']['tower_range_tiles'] + (levels[tuple(cell)] >= 1)
        return sum(math.dist(cell, point) <= reach for point in path)

    positions = [cell for cell in legal if cell not in plan.occupied and coverage(cell) > 0]
    positions.sort(key=lambda cell: (
        -coverage(cell) + sum(max(0.0, 3.0 - math.dist(cell, other)) for other in plan.occupied), cell[1], cell[0]
    ))
    if len(plan.occupied) < 2:
        rune = 'light' if not plan.occupied else 'stone'
        assert positions and plan.affordable(lambda p: p.build(rune, 2, positions[0])), 'Paid opening defence is unavailable'
        return plan.actions
    for tower in sorted(observation['towers'], key=lambda t: (t['rune']['grade'], t['id'])):
        if tower['rune']['grade'] < 5:
            plan.affordable(lambda p, tower=tower: p.upgrade(tower))
    if positions and len(plan.occupied) < 10:
        rune = ('light', 'stone', 'ice', 'fire')[len(plan.occupied) % 4]
        plan.affordable(lambda p: p.build(rune, 2, positions[0]))
    return plan.actions


def equal(a, b):
    # Same six-decimal canonicalization as the replay snapshot gate; compare EVERY field.
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return abs(a-b) <= 1e-6
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(equal(a[key], b[key]) for key in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(equal(x, y) for x, y in zip(a, b))
    return a == b


def run(args):
    out = transport.project_path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    served, replay = out / 'served', out / 'replay'
    served.mkdir(exist_ok=True)
    replay.mkdir(exist_ok=True)
    assert not (served / 'save.json').exists(), 'Use a fresh artifact directory'
    process = start(served)
    rows = []
    turns_by_wave = {}
    request_id = 0
    try:
        # The shared Godot lock must be available while the one headless process is idle.
        with transport.GODOT_LOCK.open('a') as shared:
            transport.acquire(shared, time.monotonic() + 120, process)
            fcntl.flock(shared, fcntl.LOCK_UN)
        engine_pid = transport.read(served / 'server.json')['child_pid']
        initial = transport.read(served / 'observation.json')
        time.sleep(.15)
        assert transport.read(served / 'observation.json') == initial
        if not args.benchmark:
            invoke('--new', '--seed', 3, '--out', replay)
            assert equal(transport.read(replay / 'observation.json'), initial)
        for wave in range(1, args.waves + 1):
            observation = transport.read(served / 'observation.json')
            assert observation['decision'] == 'build', observation['decision']
            actions = bot(observation)
            turn_files = turns_by_wave[wave] = []
            served_seconds = replay_seconds = lock_wait_seconds = 0.0
            for decision in range(9):
                suffix = f'_decision_{decision}' if decision else ''
                action_file = out / f'wave_{wave}{suffix}.json'
                transport.atomic(action_file, actions)
                turn_files.append(action_file)
                started = time.monotonic()
                line = invoke('--send', served, action_file)
                served_seconds += time.monotonic() - started
                request_id += 1
                wait_until(lambda: transport.read(served / 'server.json')['request_id'] == request_id, timeout=5)
                server = transport.read(served / 'server.json')
                assert server['child_pid'] == engine_pid, 'Engine restarted between turns'
                assert server['request_id'] == request_id
                ack = transport.read(served / 'outbox' / f'done_{request_id}')
                lock_wait_seconds += ack.get('lock_wait_seconds', 0.0)
                observed = transport.read(served / 'observation.json')
                assert all(row['ok'] for row in observed['results']), observed['results']
                if not args.benchmark:
                    started = time.monotonic()
                    invoke('--load', replay / 'save.json', '--actions', action_file, '--out', replay)
                    replay_seconds += time.monotonic() - started
                    replay_obs = transport.read(replay / 'observation.json')
                    assert equal(observed, replay_obs), f'Observation mismatch at wave {wave}, turn {request_id}'
                # Journal grows once per request, including native camp decisions.
                assert len(transport.read(served / 'save.json')['player_turn']['journal']) == request_id + 1
                if observed['decision'] != 'structure_choice':
                    break
                actions = [{'type': 'cancel'}] if observed['structure_choice'].get('cancel') else [{'type': 'choose', 'index': 0}]
            assert observed['hud']['wave'] == wave and observed['decision'] == 'build', observed['hud']
            transport.atomic(out / f'observation_{wave}.json', observed)
            rows.append(dict(wave=wave, served_seconds=served_seconds, replay_seconds=replay_seconds,
                             hp=observed['hud']['castle_hp'], kills=observed['last_wave']['kills'],
                             leaks=observed['last_wave']['leaks'], lock_wait_seconds=lock_wait_seconds))
            transport.atomic(out / 'timings.json', {'waves': rows})
            print(f'WAVE {wave} served={served_seconds:.3f}s replay={replay_seconds:.3f}s {line}', flush=True)
            if wave == 3 and args.crash:
                # Kill the actual engine process group, then remove its last acknowledgement:
                # this models a crash after the atomic save commit but before done publication.
                os.killpg(transport.read(served / 'server.json')['child_pid'], signal.SIGKILL)
                process.wait(timeout=15)
                assert process.returncode != 0
                done = served / 'outbox' / f'done_{request_id}'
                done.unlink()
                process = start(served)
                engine_pid = transport.read(served / 'server.json')['child_pid']
                assert equal(transport.read(served / 'observation.json'), observed)
                assert transport.read(done)['ok']
                print('CRASH_RECOVERY_OK wave=3 missing acknowledgement reconstructed', flush=True)
        stop(process, served)
        if args.benchmark:
            # Measure replay separately so the persistent engine's lifetime is spent playing,
            # rather than idling for the quadratic baseline. Both use exactly the saved inputs.
            invoke('--new', '--seed', 3, '--out', replay)
            for row in rows:
                wave = row['wave']
                started = time.monotonic()
                for action_file in turns_by_wave[wave]:
                    invoke('--load', replay / 'save.json', '--actions', action_file, '--out', replay)
                row['replay_seconds'] = time.monotonic() - started
                assert equal(transport.read(replay / 'observation.json'), transport.read(out / f'observation_{wave}.json')), f'Observation mismatch at wave {wave}'
                transport.atomic(out / 'timings.json', {'waves': rows})
                print(f'REPLAY {wave} seconds={row["replay_seconds"]:.3f}', flush=True)
            print(f'PLAYER_BENCHMARK_OK {len(rows)}/{args.waves} observations equal', flush=True)
            return
        # Resume must replay once without appending an empty turn or duplicating any purchase.
        before = transport.read(served / 'observation.json')
        process = start(served)
        assert equal(transport.read(served / 'observation.json'), before), 'Recovery observation differs'
        if args.crash:
            actions_file = out / 'protocol-actions.json'
            transport.atomic(actions_file, [{'type': 'buy_rune', 'rune': 'invalid'}, {'type': 'buy_rune', 'rune': 'stone'}])
            line = invoke('--send', served, actions_file)
            refused = transport.read(served / 'observation.json')
            assert line.endswith('refused=1') and refused['hud']['mana'] == before['hud']['mana']
            assert refused['results'][1]['not_applied']
            next_id = transport.read(served / 'server.json')['request_id'] + 1
            transport.atomic(served / 'inbox' / f'actions_{next_id}.json', {'invalid': True})
            wait_until(lambda: (served / 'outbox' / f'done_{next_id}').exists())
            assert not transport.read(served / 'outbox' / f'done_{next_id}')['ok']
            transport.atomic(actions_file, [])
            # The timeout retains the request. Releasing the Godot lock lets it finish once.
            with transport.GODOT_LOCK.open('a') as shared:
                fcntl.flock(shared, fcntl.LOCK_EX)
                expired = subprocess.run(['bash', 'tools/play_turn.sh', '--send', str(served), str(actions_file), '--timeout', '.1'],
                                         cwd=ROOT, capture_output=True, text=True, timeout=5)
                assert expired.returncode == 2 and 'timed out' in expired.stderr
                fcntl.flock(shared, fcntl.LOCK_UN)
            wait_until(lambda: (served / 'outbox' / f'done_{next_id + 1}').exists())
            assert transport.read(served / 'outbox' / f'done_{next_id + 1}')['ok']
            assert transport.read(served / 'observation.json')['hud']['mana'] == before['hud']['mana']
            print('PROTOCOL_OK refusal, malformed inbox, timeout retained and applied once', flush=True)
        stop(process, served)
        print(f'PLAYER_SERVER_OK {len(rows)}/{args.waves} waves, idle lock, clean stop, recovery', flush=True)
    finally:
        if process.poll() is None:
            (served / 'stop').touch()
            try:
                process.wait(timeout=30)
            except subprocess.TimeoutExpired:
                process.terminate()
                process.wait(timeout=15)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--waves', type=int, default=6)
    parser.add_argument('--crash', action='store_true')
    parser.add_argument('--benchmark', action='store_true')
    parser.add_argument('--out', default='tests/artifacts/player-server')
    run(parser.parse_args())

#!/usr/bin/env python3
"""File transport for one persistent, fixed-step headless player session (Linux flock)."""
import argparse
import ctypes
import fcntl
import json
import math
import os
import re
from pathlib import Path
import signal
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
GODOT_LOCK = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')
LIMIT = 1200


def bind_parent_lifetime(parent_pid):
    # Linux: timeout receives TERM if the supervisor crashes, and forwards it to Godot.
    # The inherited shared-lock fd also keeps a running turn locked until the child exits.
    if ctypes.CDLL(None).prctl(1, signal.SIGTERM, 0, 0, 0) != 0:
        os._exit(126)
    if os.getppid() != parent_pid:
        os.kill(os.getpid(), signal.SIGTERM)


def project_path(value):
    path = Path(value).resolve()
    if not path.is_relative_to(ROOT) or path == ROOT:
        raise ValueError('Output directory must be inside this project')
    return path


def atomic(path, value):
    temp = path.with_name(path.name + '.tmp')
    with temp.open('w') as stream:
        json.dump(value, stream, ensure_ascii=False, allow_nan=False)
        stream.write('\n')
        stream.flush()
        os.fsync(stream.fileno())
    temp.replace(path)


def finite_float(value):
    number = float(value)
    if not math.isfinite(number):
        raise ValueError('JSON number is outside the finite range')
    return number


def reject_constant(value):
    raise ValueError('Invalid JSON number: ' + value)


def read(path):
    return json.loads(path.read_text(), parse_float=finite_float, parse_constant=reject_constant)


def acquire(stream, deadline, child=None):
    while time.monotonic() < deadline:
        try:
            fcntl.flock(stream, fcntl.LOCK_EX | fcntl.LOCK_NB)
            return
        except BlockingIOError:
            if child is not None and child.poll() is not None:
                raise RuntimeError('Headless server exited while waiting for the Godot lock')
            time.sleep(.02)
    raise TimeoutError('Shared Godot lock timed out')


def actions_at(path):
    if path.stat().st_size > 4 * 1024 * 1024:
        raise ValueError('Action file exceeds 4 MiB')
    actions = read(path)
    if not isinstance(actions, list) or len(actions) > 1024:
        raise ValueError('actions.json must be an array of at most 1024 actions')
    return actions


def wait_reply(control, token, child, deadline):
    while time.monotonic() < deadline:
        reply_path = control / 'reply.json'
        if reply_path.exists():
            reply = read(reply_path)
            if reply.get('token') == token:
                reply_path.unlink()
                if re.search(r'SCRIPT ERROR:|Parse Error:|Failed to load script', (control.parent / 'server-console.log').read_text()):
                    raise RuntimeError('Godot script error; see server-console.log')
                if not reply.get('ok'):
                    raise RuntimeError(reply.get('error', 'Headless turn failed'))
                return reply
        if child.poll() is not None:
            raise RuntimeError(f'Headless server exited rc={child.returncode}; see server-console.log')
        time.sleep(.01)
    raise TimeoutError('Headless turn timed out')


def stop_child(child):
    if child is None:
        return
    try:
        os.killpg(child.pid, signal.SIGTERM)
    except ProcessLookupError:
        child.wait(timeout=5)
        return
    try:
        child.wait(timeout=5)
    except subprocess.TimeoutExpired:
        os.killpg(child.pid, signal.SIGKILL)
        child.wait(timeout=5)


def serve(args):
    out = project_path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for folder in ('inbox', 'outbox', '.control', 'userdata/data', 'userdata/config', 'userdata/cache'):
        (out / folder).mkdir(parents=True, exist_ok=True)
    with (out / 'server.lock').open('a') as own_lock:
        try:
            fcntl.flock(own_lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise RuntimeError('This directory already has a live server')
        if (out / 'stop').exists():
            raise ValueError('Remove DIR/stop before restarting the session')
        control = out / '.control'
        for name in ('reply.json', 'command.json'):
            (control / name).unlink(missing_ok=True)
        command = ['timeout', '--kill-after=10', str(LIMIT), 'nice', '-n', '10',
                   os.environ.get('GODOT_BIN', 'godot'), '--headless', '--path', str(ROOT),
                   '--log-file', str(out / 'server-engine.log'), '--script', 'res://tools/play_turn.gd',
                   '--', '--out', str(out), '--server', str(control), '--max-seconds', str(args.max_seconds)]
        source = Path(args.load).resolve() if args.load else out / 'save.json'
        if source.exists():
            command += ['--load', str(source)]
        elif args.load:
            raise ValueError('Requested save does not exist')
        else:
            command += ['--new', '--seed', str(args.seed), '--lang', args.lang]
        env = dict(os.environ, GODOT_SILENCE_ROOT_WARNING='1')
        for key, folder in [('XDG_DATA_HOME', 'data'), ('XDG_CONFIG_HOME', 'config'), ('XDG_CACHE_HOME', 'cache')]:
            env[key] = str(out / 'userdata' / folder)
        child = None
        status = {'status': 'starting', 'pid': os.getpid()}
        atomic(out / 'server.json', status)
        def interrupted(_sig, _frame):
            raise InterruptedError('Server interrupted')
        for sig in (signal.SIGTERM, signal.SIGINT):
            signal.signal(sig, interrupted)
        try:
            with GODOT_LOCK.open('a') as shared, (out / 'server-console.log').open('w') as console:
                acquire(shared, time.monotonic() + LIMIT)
                supervisor_pid = os.getpid()
                child = subprocess.Popen(command, cwd=ROOT, env=env, stdout=console,
                                         stderr=subprocess.STDOUT, start_new_session=True,
                                         pass_fds=(shared.fileno(),), preexec_fn=lambda: bind_parent_lifetime(supervisor_pid))
                reply = wait_reply(control, 'ready', child, time.monotonic() + LIMIT)
                fcntl.flock(shared, fcntl.LOCK_UN)
                committed = int(reply['request_id'])
                if committed > 0:
                    atomic(out / 'outbox' / f'done_{committed}', reply)
                status.update(status='ready', child_pid=child.pid, request_id=committed)
                atomic(out / 'server.json', status)
                print(f'PLAY_SERVER_READY {out}', flush=True)
                next_id = committed + 1
                while not (out / 'stop').exists():
                    if child.poll() is not None:
                        raise RuntimeError(f'Headless server exited rc={child.returncode}')
                    incoming = out / 'inbox' / f'actions_{next_id}.json'
                    if not incoming.exists():
                        time.sleep(.02)
                        continue
                    try:
                        actions = actions_at(incoming)
                    except (ValueError, OSError) as exc:
                        atomic(out / 'outbox' / f'done_{next_id}', {'ok': False, 'error': str(exc)})
                        next_id += 1
                        continue
                    started = time.monotonic()
                    acquire(shared, started + LIMIT, child)
                    locked_at = time.monotonic()
                    if (out / 'stop').exists():
                        fcntl.flock(shared, fcntl.LOCK_UN)
                        break
                    atomic(control / 'command.json', {'token': str(next_id), 'request_id': next_id, 'actions': actions})
                    reply = wait_reply(control, str(next_id), child, time.monotonic() + LIMIT)
                    fcntl.flock(shared, fcntl.LOCK_UN)
                    reply['wall_seconds'] = time.monotonic() - started
                    reply['lock_wait_seconds'] = locked_at - started
                    reply['simulation_wall_seconds'] = time.monotonic() - locked_at
                    atomic(out / 'outbox' / f'done_{next_id}', reply)
                    status['request_id'] = next_id
                    atomic(out / 'server.json', status)
                    next_id += 1
                # No simulation during shutdown; close nodes while holding the shared lock as well.
                acquire(shared, time.monotonic() + LIMIT, child)
                atomic(control / 'command.json', {'token': 'stop'})
                wait_reply(control, 'stop', child, time.monotonic() + 15)
                child.wait(timeout=15)
                if child.returncode:
                    raise RuntimeError(f'Headless shutdown failed rc={child.returncode}')
                status['status'] = 'stopped'
        except BaseException as exc:
            status.update(status='error', error=str(exc))
            raise
        finally:
            stop_child(child)
            atomic(out / 'server.json', status)


def send(args):
    out = project_path(args.send[0])
    actions = actions_at(Path(args.send[1]))
    deadline = time.monotonic() + args.timeout
    # Serialize clients until their acknowledgement: the matching done file carries its own summary.
    with (out / 'client.lock').open('a') as client:
        acquire(client, deadline)
        ids = [int(p.stem.removeprefix('actions_')) for p in (out / 'inbox').glob('actions_*.json')
               if p.stem.removeprefix('actions_').isdigit()]
        status = read(out / 'server.json')
        with (out / 'server.lock').open('a') as live:
            try:
                fcntl.flock(live, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                pass
            else:
                raise RuntimeError('Server is not running; restart --serve in this directory')
        if status['status'] != 'ready':
            raise RuntimeError('Server is not ready; see DIR/server.json')
        request_id = max(ids + [int(status['request_id'])]) + 1
        atomic(out / 'inbox' / f'actions_{request_id}.json', actions)
        done = out / 'outbox' / f'done_{request_id}'
        while time.monotonic() < deadline:
            if done.exists():
                reply = read(done)
                if not reply.get('ok'):
                    raise RuntimeError(reply.get('error', 'Request failed'))
                print(reply['summary'])
                return
            if read(out / 'server.json')['status'] in ('error', 'stopped'):
                raise RuntimeError('Server stopped before acknowledgement; request retained for recovery')
            time.sleep(.01)
        raise TimeoutError(f'Request {request_id} timed out; retained in inbox (do not resend blindly)')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--serve', action='store_true')
    mode.add_argument('--send', nargs=2, metavar=('DIR', 'ACTIONS'))
    parser.add_argument('--out')
    parser.add_argument('--seed', type=int, default=3)
    parser.add_argument('--lang', choices=('en', 'tr'), default='en')
    parser.add_argument('--load')
    parser.add_argument('--max-seconds', type=float, default=600)
    parser.add_argument('--timeout', type=float, default=LIMIT)
    args = parser.parse_args()
    if not 0 < args.timeout <= LIMIT or not 0 < args.max_seconds <= 600:
        parser.error('Timeout/cap outside supported bounds')
    if args.serve and not args.out:
        parser.error('--serve requires --out DIR')
    try:
        serve(args) if args.serve else send(args)
    except (OSError, ValueError, RuntimeError, TimeoutError) as exc:
        print(f'PLAY_TURN_ERROR: {exc}', file=sys.stderr)
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main())

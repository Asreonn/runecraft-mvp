#!/usr/bin/env python3
"""Bounded stdio checks using project-local synthetic fixtures, no archives."""
import hashlib
import importlib.util
import json
from pathlib import Path
import struct
import subprocess
import selectors
import os

ROOT = Path(__file__).resolve().parents[3]
FINAL = ROOT.parent/'project-TD'


def rebase(value):
    if isinstance(value, str):
        return value.replace(str(FINAL)+'/', str(ROOT)+'/')
    if isinstance(value, dict):
        return {k: rebase(v) for k,v in value.items()}
    if isinstance(value, list):
        return [rebase(v) for v in value]
    return value


def is_error(result):
    return bool(getattr(result, 'is_error', getattr(result, 'isError', False)))


def check():
    folder = ROOT/'production/validation/mcp'
    folder.mkdir(parents=True, exist_ok=True)
    def chunk(name, data):
        return name+struct.pack('<II', len(data), 0)+data
    content = chunk(b'SIZE', struct.pack('<III', 2,2,2))+chunk(b'XYZI', struct.pack('<I',2)+bytes([0,0,0,1,1,0,0,1]))+chunk(b'RGBA', bytes([128,64,32,255])*256)
    fixture = folder/'single-model.vox'
    fixture.write_bytes(b'VOX '+struct.pack('<I',200)+b'MAIN'+struct.pack('<II',0,len(content))+content)
    selected = ROOT/'production/vox/user/standartTower.vox'
    original = hashlib.sha256(selected.read_bytes()).hexdigest()
    # Saved config keeps final paths; in-memory rebase permits staging verification.
    configs = rebase(json.loads((ROOT/'.mcp.json').read_text())['mcpServers'])
    results = {}
    # Speak the stable JSON-RPC stdio protocol directly: the installed Python SDK
    # v2 client and preserved Node SDK v1 do not negotiate reliably together.
    # No server code, dependency version or saved client config is changed.
    for name, cfg in configs.items():
        log = ROOT/'tests/artifacts'/f'mcp-{name}.stderr.log'
        with log.open('w') as err:
            proc = subprocess.Popen([cfg['command'], *cfg['args']], stdin=subprocess.PIPE,
                                    stdout=subprocess.PIPE, stderr=err, text=True, bufsize=1,
                                    env=dict(os.environ, **cfg['env']))
            selector = selectors.DefaultSelector()
            selector.register(proc.stdout, selectors.EVENT_READ)
            counter = 0
            def send(value):
                proc.stdin.write(json.dumps(value)+'\n'); proc.stdin.flush()
            def request(method, params):
                nonlocal counter
                counter += 1
                send({'jsonrpc':'2.0','id':counter,'method':method,'params':params})
                for _ in range(40):
                    if not selector.select(timeout=10):
                        raise TimeoutError(f'{name}: {method}; see {log}')
                    line = proc.stdout.readline()
                    if not line:
                        raise RuntimeError(f'{name} closed stdout; see {log}')
                    obj = json.loads(line)
                    if obj.get('id') == counter:
                        if 'error' in obj: raise RuntimeError(obj['error'])
                        return obj['result']
                raise RuntimeError('Too many unrelated protocol messages')
            try:
                request('initialize', {'protocolVersion':'2024-11-05', 'capabilities':{},
                        'clientInfo':{'name':'runecraft-layout-check','version':'1'}})
                send({'jsonrpc':'2.0','method':'notifications/initialized'})
                listing = request('tools/list', {})
                names = [t['name'] for t in listing['tools']]
                if name == 'goxel':
                    assert not request('tools/call', {'name':'goxel_info','arguments':{}}).get('isError')
                else:
                    assert 'create_voxel_model' not in names and 'add_voxel' not in names
                    assert not request('tools/call', {'name':'get_model_info','arguments':{'filename':str(fixture)}}).get('isError')
                    assert request('tools/call', {'name':'get_model_info','arguments':{'filename':str(selected)}}).get('isError')
                results[name] = {'initialized':True, 'tools':len(names)}
            finally:
                selector.close()
                proc.stdin.close()
                try: proc.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    proc.terminate(); proc.wait(timeout=3)
    spec = importlib.util.spec_from_file_location('preserving_adapter', ROOT/'production/tools/voxel/magicavoxel_preserve.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    model = module.read_vox_file(fixture)
    model.voxels.pop(next(iter(model.voxels)))
    try:
        module.write_vox_file(module.OUTPUT, model)
    except ValueError as error:
        assert 'Geometry edits disabled' in str(error)
    else:
        raise AssertionError('Geometry guard allowed a write')
    assert hashlib.sha256(selected.read_bytes()).hexdigest() == original
    results['geometry_guard'] = 'passed without writing'
    return results


if __name__ == '__main__':
    print(json.dumps(check(), indent=2))

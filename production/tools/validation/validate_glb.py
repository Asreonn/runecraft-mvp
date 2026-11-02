#!/usr/bin/env python3
"""Independently verify triangle GLB buffers, winding, normals and bounds."""
from pathlib import Path
import argparse
import json
import math
import struct


def validate(path):
    raw = Path(path).read_bytes()
    if struct.unpack_from('<4sII',raw) != (b'glTF',2,len(raw)):
        raise ValueError('Invalid GLB header')
    size,kind = struct.unpack_from('<I4s',raw,12)
    assert kind == b'JSON' and size%4 == 0
    doc = json.loads(raw[20:20+size])
    offset = 20+size
    size,kind = struct.unpack_from('<I4s',raw,offset)
    assert kind == b'BIN\0' and size%4 == 0 and offset+8+size == len(raw)
    binary = raw[offset+8:]
    assert doc['buffers'][0]['byteLength'] <= len(binary)
    def values(index):
        accessor = doc['accessors'][index]
        view = doc['bufferViews'][accessor['bufferView']]
        width = {'SCALAR':1,'VEC3':3}[accessor['type']]
        code,unit = {5125:('I',4),5126:('f',4)}[accessor['componentType']]
        start = view.get('byteOffset',0)+accessor.get('byteOffset',0)
        length = accessor['count']*width*unit
        assert start%4 == 0 and start+length <= view.get('byteOffset',0)+view['byteLength'] <= len(binary)
        vals = list(struct.iter_unpack('<'+code*width,binary[start:start+length]))
        assert all(math.isfinite(v) for row in vals for v in row)
        if 'min' in accessor:
            assert all(abs(min(p[i] for p in vals)-accessor['min'][i])<1e-6 for i in range(width))
            assert all(abs(max(p[i] for p in vals)-accessor['max'][i])<1e-6 for i in range(width))
        return vals
    vertices = triangles = 0
    points = []
    for mesh in doc['meshes']:
        for primitive in mesh['primitives']:
            assert primitive.get('mode',4) == 4
            positions = values(primitive['attributes']['POSITION'])
            normals = values(primitive['attributes']['NORMAL'])
            indices = [i[0] for i in values(primitive['indices'])]
            assert len(positions) == len(normals) and len(indices)%3 == 0
            assert all(0 <= i < len(positions) for i in indices)
            assert all(abs(sum(v*v for v in n)-1)<1e-6 for n in normals)
            assert 0 <= primitive['material'] < len(doc['materials'])
            for i in range(0,len(indices),3):
                a,b,c = (positions[k] for k in indices[i:i+3])
                u = [b[k]-a[k] for k in range(3)];v = [c[k]-a[k] for k in range(3)]
                cross = (u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
                assert sum(x*y for x,y in zip(cross,normals[indices[i]])) > 0, 'Inverted or degenerate triangle'
            vertices += len(positions);triangles += len(indices)//3;points.extend(positions)
    for material in doc['materials']:
        pbr = material['pbrMetallicRoughness']
        assert len(pbr['baseColorFactor']) == 4 and all(0 <= v <= 1 for v in pbr['baseColorFactor'])
        assert 0 <= pbr['metallicFactor'] <= 1 and 0 <= pbr['roughnessFactor'] <= 1
    assert points
    return {'ok':True,'vertices':vertices,'triangles':triangles,'meshes':len(doc['meshes']),
            'materials':len(doc['materials']),'world_min':[min(p[i] for p in points) for i in range(3)],
            'world_max':[max(p[i] for p in points) for i in range(3)]}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__);parser.add_argument('file',type=Path)
    print(json.dumps(validate(parser.parse_args().file),indent=2))

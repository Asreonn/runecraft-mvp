"""Read-only VOX 150/200 static scenes. Explicit palette; no lossy source writes.

Model instances and empty editor layers survive export. Animated scene graphs,
IMAP and nested chunks are refused rather than silently flattened.
"""
from pathlib import Path
import struct

IDENTITY = ((1, 0, 0), (0, 1, 0), (0, 0, 1))


def apply(matrix, point):
    return tuple(sum(a*b for a, b in zip(row, point)) for row in matrix)


def multiply(a, b):
    return tuple(tuple(sum(a[i][k]*b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


class Reader:
    def __init__(self, data):
        self.data, self.pos = data, 0

    def integer(self):
        if self.pos+4 > len(self.data):
            raise ValueError('Truncated VOX integer')
        value = struct.unpack_from('<i', self.data, self.pos)[0]
        self.pos += 4
        return value

    def string(self):
        size = self.integer()
        if size < 0 or self.pos+size > len(self.data):
            raise ValueError('Invalid VOX string')
        value = self.data[self.pos:self.pos+size].decode('utf-8')
        self.pos += size
        return value

    def dictionary(self):
        count = self.integer()
        if count < 0 or count > len(self.data)//8:
            raise ValueError('Invalid VOX dictionary')
        return {self.string(): self.string() for _ in range(count)}


def rotation(code):
    a, b = code & 3, (code >> 2) & 3
    if a > 2 or b > 2 or a == b or not 0 <= code < 128:
        raise ValueError('Invalid rotation code')
    axes = (a, b, 3-a-b)
    return tuple(tuple((-1 if code & (1 << (4+i)) else 1) if j == axis else 0
                       for j in range(3)) for i, axis in enumerate(axes))


def read_scene(path):
    raw = Path(path).read_bytes()
    if len(raw) < 20 or raw[:4] != b'VOX ' or struct.unpack_from('<I', raw, 4)[0] not in (150, 200):
        raise ValueError('Expected VOX 150/200')
    if struct.unpack_from('<4sII', raw, 8) != (b'MAIN', 0, len(raw)-20):
        raise ValueError('Invalid MAIN bounds')
    models, nodes, layers, palette, dimensions = [], {}, {}, None, None
    pos = 20
    while pos < len(raw):
        if pos+12 > len(raw):
            raise ValueError('Truncated VOX chunk')
        kind, size, children = struct.unpack_from('<4sII', raw, pos)
        end = pos+12+size+children
        if end > len(raw) or children:
            raise ValueError('Nested or out-of-bounds chunk unsupported')
        data = raw[pos+12:end]
        if kind == b'IMAP':
            raise ValueError('IMAP unsupported; use a scene-aware editor')
        if kind == b'SIZE':
            if len(data) != 12 or dimensions is not None:
                raise ValueError('Invalid SIZE ordering')
            dimensions = struct.unpack('<III', data)
            if not all(1 <= n <= 256 for n in dimensions):
                raise ValueError('Invalid voxel dimensions')
        elif kind == b'XYZI':
            if dimensions is None or len(data) < 4:
                raise ValueError('Missing SIZE')
            count = struct.unpack_from('<I', data)[0]
            if len(data) != 4+count*4:
                raise ValueError('Invalid XYZI bounds')
            points = {}
            for offset in range(4, len(data), 4):
                x, y, z, color = data[offset:offset+4]
                if not color or (x, y, z) in points or any(a >= b for a, b in zip((x, y, z), dimensions)):
                    raise ValueError('Invalid voxel')
                points[x, y, z] = color
            models.append({'dimensions': dimensions, 'voxels': points})
            dimensions = None
        elif kind == b'RGBA':
            if len(data) != 1024 or palette is not None:
                raise ValueError('Invalid palette')
            palette = [(0, 0, 0, 0)] + [tuple(data[i:i+4]) for i in range(0, 1020, 4)]
        elif kind in (b'nTRN', b'nGRP', b'nSHP', b'LAYR'):
            reader = Reader(data)
            node_id, attrs = reader.integer(), reader.dictionary()
            if kind == b'LAYR':
                layers[node_id] = attrs
                reader.integer()
            else:
                if node_id in nodes:
                    raise ValueError('Duplicate scene node')
                node = {'kind': kind, 'attrs': attrs}
                if kind == b'nTRN':
                    child, reserved, layer, frames = (reader.integer() for _ in range(4))
                    if frames != 1:
                        raise ValueError('Animated transforms unsupported')
                    frame = reader.dictionary()
                    node.update(child=child, layer=layer, rotation=rotation(int(frame.get('_r', '4'))),
                                translation=tuple(map(int, frame.get('_t', '0 0 0').split())))
                    if len(node['translation']) != 3:
                        raise ValueError('Invalid translation')
                elif kind == b'nGRP':
                    count = reader.integer()
                    if count < 0 or count > len(data)//4:
                        raise ValueError('Invalid child count')
                    node['children'] = [reader.integer() for _ in range(count)]
                else:
                    if reader.integer() != 1:
                        raise ValueError('Animated shape selection unsupported')
                    node['model'] = reader.integer()
                    reader.dictionary()
                nodes[node_id] = node
            if reader.pos != len(data):
                raise ValueError('Unhandled scene node data')
        pos = end
    if not models or palette is None or dimensions is not None:
        raise ValueError('Models and explicit palette required')
    instances = []

    def walk(node_id, matrix, translation, hidden, ancestry):
        if node_id in ancestry or node_id not in nodes:
            raise ValueError('Cyclic or missing scene node')
        node = nodes[node_id]
        hidden = hidden or node['attrs'].get('_hidden') == '1'
        ancestry = ancestry | {node_id}
        if node['kind'] == b'nTRN':
            hidden = hidden or layers.get(node['layer'], {}).get('_hidden') == '1'
            delta = apply(matrix, node['translation'])
            walk(node['child'], multiply(matrix, node['rotation']), tuple(a+b for a, b in zip(translation, delta)), hidden, ancestry)
        elif node['kind'] == b'nGRP':
            for child in node['children']:
                walk(child, matrix, translation, hidden, ancestry)
        else:
            model_id = node['model']
            if not 0 <= model_id < len(models):
                raise ValueError('Invalid model reference')
            instances.append({'model': model_id, 'node': node_id, 'matrix': matrix, 'translation': translation,
                              'hidden': hidden, 'name': node['attrs'].get('_name', f'model_{model_id}')})
    if nodes:
        children = {n['child'] for n in nodes.values() if n['kind'] == b'nTRN'}
        children.update(c for n in nodes.values() if n['kind'] == b'nGRP' for c in n['children'])
        roots = set(nodes)-children
        if not roots:
            raise ValueError('Scene graph has no root')
        for root in sorted(roots):
            walk(root, IDENTITY, (0, 0, 0), False, set())
    elif len(models) == 1:
        instances.append({'model': 0, 'node': 0, 'matrix': IDENTITY, 'translation': (0, 0, 0), 'hidden': False, 'name': 'model_0'})
    else:
        raise ValueError('Multiple models without scene graph; placement is ambiguous')
    return {'models': models, 'palette': palette, 'instances': instances}


if __name__ == '__main__':
    import argparse
    import hashlib
    import json
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path)
    parser.add_argument('--report',type=Path)
    args = parser.parse_args()
    scene = read_scene(args.source)
    result = {'source':str(args.source.resolve()),'sha256':hashlib.sha256(args.source.read_bytes()).hexdigest(),
              'models':[{'id':i,'dimensions':m['dimensions'],'occupied_voxels':len(m['voxels']),
                         'used_palette_indices':sorted(set(m['voxels'].values()))} for i,m in enumerate(scene['models'])],
              'instances':scene['instances']}
    encoded = json.dumps(result,indent=2)+'\n'
    if args.report:
        root = Path(__file__).resolve().parents[3]
        target = args.report.resolve()
        if not target.is_relative_to(root):
            parser.error('Reports must stay persistently inside the project')
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_text(encoded)
    print(encoded,end='')

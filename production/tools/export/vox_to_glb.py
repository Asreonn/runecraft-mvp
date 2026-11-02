#!/usr/bin/env python3
"""Deterministic static VOX scene -> glTF 2 GLB. Never edits source files.

Separate VOX instances remain separate nodes/meshes; empty layers remain nodes.
Only exposed faces are exported. Palette is mapped to matte PBR materials;
MagicaVoxel renderer MATL/camera settings stay in VOX and are not simulated.
"""
from pathlib import Path
import argparse
import collections
import hashlib
import json
import math
import struct
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'voxel'))
from vox_scene import read_scene, apply

ROOT = Path(__file__).resolve().parents[3]


def linear(value):
    value /= 255
    return value/12.92 if value <= .04045 else ((value+.055)/1.055)**2.4


def convert(source, output, kind='tower'):
    source, output = Path(source).resolve(), Path(output).resolve()
    if not output.is_relative_to(ROOT):
        raise ValueError('Project exports must stay persistently inside the project root')
    if any(output.is_relative_to(ROOT / p) for p in ['production/vox/user', 'production/vox/final', 'production/approved_models']):
        raise ValueError('Never overwrite or generate into user sources or approved assets')
    if output.suffix.lower() != '.glb' or output == source:
        raise ValueError('Destination must be a new GLB')
    if output.exists() or output.with_suffix('.export.json').exists():
        raise FileExistsError('Refusing to overwrite an export; choose a versioned destination')
    before = hashlib.sha256(source.read_bytes()).hexdigest()
    scale = json.loads((ROOT/'production/specs/voxel_scale.json').read_text())
    unit = scale['voxel_world_units']
    scene = read_scene(source)
    # Transform model-local corners around the MagicaVoxel integer lattice center.
    def world(instance, corner):
        dims = scene['models'][instance['model']]['dimensions']
        point = apply(instance['matrix'], tuple(p-d//2 for p, d in zip(corner, dims)))
        return tuple(a+b for a, b in zip(point, instance['translation']))
    boxes = []
    for inst in scene['instances']:
        points = scene['models'][inst['model']]['voxels']
        if inst['hidden'] or not points:
            continue
        lo = [min(p[i] for p in points) for i in range(3)]
        hi = [max(p[i] for p in points)+1 for i in range(3)]
        boxes.extend(world(inst, (x,y,z)) for x in (lo[0],hi[0]) for y in (lo[1],hi[1]) for z in (lo[2],hi[2]))
    if not boxes:
        raise ValueError('Scene contains no visible geometry')
    low = [min(p[i] for p in boxes) for i in range(3)]
    high = [max(p[i] for p in boxes) for i in range(3)]
    # Tower bottom-center; terrain uses its declared SIZE center and ground plane.
    pivot = [(low[0]+high[0])/2, (low[1]+high[1])/2, low[2]]
    if kind == 'terrain':
        if len(scene['instances']) != 1 or scene['instances'][0]['matrix'] != ((1,0,0),(0,1,0),(0,0,1)):
            raise ValueError('Terrain export requires one unrotated model to define grid origin')
        inst = scene['instances'][0]
        dims = scene['models'][inst['model']]['dimensions']
        if tuple(dims[:2]) != tuple(scale['tile_footprint_voxels']):
            raise ValueError('Terrain SIZE must match the tile footprint contract')
        pivot = list(world(inst, (dims[0]/2, dims[1]/2, scale['ground_thickness_voxels'])))
    def position(inst, corner):
        x,y,z = world(inst, corner)
        return ((x-pivot[0])*unit, (z-pivot[2])*unit, -(y-pivot[1])*unit)
    def normal(inst, vector):
        x,y,z = apply(inst['matrix'], vector)
        return (x,z,-y)
    doc = {'asset': {'version':'2.0','generator':'RuneCraft read-only VOX exporter'}, 'scene':0,
           'scenes':[{'nodes':[0]}], 'nodes':[{'name':source.stem, 'children':[]}],
           'meshes':[], 'materials':[], 'buffers':[{}], 'bufferViews':[], 'accessors':[]}
    binary = bytearray()
    material_ids = {}
    for color in sorted({c for m in scene['models'] for c in m['voxels'].values()}):
        rgba = scene['palette'][color]
        material_ids[color] = len(doc['materials'])
        mat = {'name':f'palette_{color}', 'pbrMetallicRoughness':{
            'baseColorFactor':[*(linear(c) for c in rgba[:3]),rgba[3]/255], 'metallicFactor':0,'roughnessFactor':.9}}
        if rgba[3] < 255:
            mat['alphaMode'] = 'BLEND'
        doc['materials'].append(mat)
    def accessor(values, code, component, shape, target, bounds=False):
        while len(binary)%4:
            binary.append(0)
        start = len(binary)
        flat = [v for item in values for v in item] if shape == 'VEC3' else values
        binary.extend(struct.pack('<'+code*len(flat), *flat))
        view = len(doc['bufferViews'])
        doc['bufferViews'].append({'buffer':0,'byteOffset':start,'byteLength':len(binary)-start,'target':target})
        data = {'bufferView':view,'componentType':component,'count':len(values),'type':shape}
        if bounds:
            data['min'] = [min(p[i] for p in values) for i in range(3)]
            data['max'] = [max(p[i] for p in values) for i in range(3)]
        index = len(doc['accessors']);doc['accessors'].append(data)
        return index
    total_vertices = total_triangles = total_faces = 0
    bounds_points = []
    for inst in scene['instances']:
        node = {'name':inst['name'], 'extras':{'vox_model_id':inst['model'],'vox_node_id':inst['node'],'hidden_in_source':inst['hidden']}}
        doc['nodes'][0]['children'].append(len(doc['nodes']));doc['nodes'].append(node)
        if inst['hidden']:
            continue
        model = scene['models'][inst['model']]
        groups = collections.defaultdict(lambda: ([],[],[],{}))
        for point, color in sorted(model['voxels'].items()):
            for axis in range(3):
                for sign in (-1,1):
                    neighbor = list(point);neighbor[axis] += sign
                    if tuple(neighbor) in model['voxels']:
                        continue
                    other = [i for i in range(3) if i != axis]
                    corners = []
                    for a,b in ((0,0),(1,0),(1,1),(0,1)):
                        p = list(point);p[axis] += int(sign > 0);p[other[0]] += a;p[other[1]] += b
                        corners.append(position(inst,p))
                    n = normal(inst, tuple(sign if i == axis else 0 for i in range(3)))
                    u = [corners[1][i]-corners[0][i] for i in range(3)]
                    v = [corners[2][i]-corners[0][i] for i in range(3)]
                    cross = (u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
                    if sum(a*b for a,b in zip(cross,n)) < 0:
                        corners.reverse()
                    vertices,normals,indices,lookup = groups[color]
                    face = []
                    for p in corners:
                        key = (p,n)
                        if key not in lookup:
                            lookup[key] = len(vertices);vertices.append(p);normals.append(n)
                        face.append(lookup[key])
                    indices.extend(face[i] for i in (0,1,2,0,2,3));total_faces += 1
        primitives = []
        for color,(vertices,normals,indices,_) in sorted(groups.items()):
            primitives.append({'attributes':{'POSITION':accessor(vertices,'f',5126,'VEC3',34962,True),
                                              'NORMAL':accessor(normals,'f',5126,'VEC3',34962)},
                               'indices':accessor(indices,'I',5125,'SCALAR',34963),'material':material_ids[color],'mode':4})
            total_vertices += len(vertices);total_triangles += len(indices)//3;bounds_points.extend(vertices)
        if primitives:
            node['mesh'] = len(doc['meshes']);doc['meshes'].append({'name':inst['name'],'primitives':primitives})
    while len(binary)%4:
        binary.append(0)
    doc['buffers'][0]['byteLength'] = len(binary)
    encoded = json.dumps(doc,separators=(',',':')).encode();encoded += b' '*((-len(encoded))%4)
    glb = struct.pack('<4sII',b'glTF',2,12+8+len(encoded)+8+len(binary))
    glb += struct.pack('<I4s',len(encoded),b'JSON')+encoded+struct.pack('<I4s',len(binary),b'BIN\0')+binary
    assert hashlib.sha256(source.read_bytes()).hexdigest() == before
    output.parent.mkdir(parents=True,exist_ok=True)
    with output.open('xb') as file:
        file.write(glb)
    report = {'source':str(source),'source_sha256':before,'output':str(output),'sha256':hashlib.sha256(glb).hexdigest(),
              'kind':kind,'voxel_world_units':unit,'source_models':len(scene['models']),'scene_instances':len(scene['instances']),
              'mesh_count':len(doc['meshes']),'empty_or_hidden_nodes':len(scene['instances'])-len(doc['meshes']),
              'vertices':total_vertices,'triangles':total_triangles,'exposed_voxel_faces':total_faces,'materials':len(doc['materials']),
              'source_pivot':pivot,'world_min':[min(p[i] for p in bounds_points) for i in range(3)],
              'world_max':[max(p[i] for p in bounds_points) for i in range(3)],'orientation':'(X,Y,Z) -> (X,Z,-Y); Y up, right handed',
              'material_policy':'Palette colors converted sRGB to linear; matte PBR. VOX MATL/rCAM not simulated.',
              'meshing':'Exposed faces, deduplicated vertices per material and normal; no greedy face merge.'}
    output.with_suffix('.export.json').write_text(json.dumps(report,indent=2)+'\n')
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path);parser.add_argument('output',type=Path)
    parser.add_argument('--kind',choices=('tower','terrain','prop'),default='tower')
    args = parser.parse_args()
    print(json.dumps(convert(args.source,args.output,args.kind),indent=2))

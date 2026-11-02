"""Run the installed MagicaVoxel MCP with lossless, color-only VOX editing.

The upstream reader assumes SIZE is first and its writer drops scene metadata.
This adapter keeps every byte except explicitly edited XYZI colors / RGBA slots.
Unknown chunks remain opaque. Multiple models are rejected, never flattened.
"""
import asyncio
import importlib.util
import os
from pathlib import Path
import struct
import sys

UPSTREAM = Path('/home/asreonn/Projects/voxel-tools/magicavoxel-mcp')
ROOT = Path(__file__).resolve().parents[3]
OUTPUT = ROOT / 'production/vox/ai/color_edits/edited.vox'
sys.path.insert(0, str(UPSTREAM))
import vox_utils


def parse(path):
    raw = Path(path).read_bytes()
    if len(raw) < 20 or raw[:4] != b'VOX ':
        raise ValueError('Invalid VOX header')
    if struct.unpack_from('<I', raw, 4)[0] not in (150, 200):
        raise ValueError('Unsupported VOX version')
    if struct.unpack_from('<4sII', raw, 8) != (b'MAIN', 0, len(raw)-20):
        raise ValueError('Invalid MAIN bounds')
    chunks = []
    pos = 20
    while pos < len(raw):
        if pos+12 > len(raw):
            raise ValueError('Truncated chunk header')
        name, size, children = struct.unpack_from('<4sII', raw, pos)
        end = pos+12+size+children
        if end > len(raw):
            raise ValueError('Chunk exceeds file bounds')
        # Nested models need a scene-aware editor; leave such files untouched.
        if children:
            raise ValueError('Nested chunks unsupported for editing')
        chunks.append((name, pos+12, size))
        pos = end
    for name in (b'SIZE', b'XYZI', b'RGBA'):
        if sum(n == name for n, _, _ in chunks) != 1:
            raise ValueError('Exactly one SIZE/XYZI/RGBA required; refusing scene flattening')
    if any(n in (b'PACK', b'IMAP') for n, _, _ in chunks):
        raise ValueError('PACK/IMAP needs specialized editing')
    return raw, chunks


def read_vox_file(path):
    raw, chunks = parse(path)
    by_name = {n: (p, s) for n, p, s in chunks}
    p, size = by_name[b'SIZE']
    if size != 12:
        raise ValueError('Invalid SIZE')
    dims = struct.unpack_from('<III', raw, p)
    model = vox_utils.VoxelModel(*dims)
    p, size = by_name[b'XYZI']
    count = struct.unpack_from('<I', raw, p)[0]
    if size != 4+4*count:
        raise ValueError('Invalid XYZI size')
    for offset in range(p+4, p+size, 4):
        x, y, z, color = raw[offset:offset+4]
        if color == 0 or any(v >= d for v, d in zip((x,y,z), dims)):
            raise ValueError('Invalid voxel')
        model.voxels[x,y,z] = color
    if len(model.voxels) != count:
        raise ValueError('Duplicate voxel coordinates')
    p, size = by_name[b'RGBA']
    if size != 1024:
        raise ValueError('Invalid RGBA size')
    # VOX voxel index 1 uses RGBA entry 0; index 0 denotes empty space.
    model.palette = [(0,0,0,0)] + [tuple(raw[q:q+4]) for q in range(p,p+1020,4)]
    model._source_raw = raw
    model._source_chunks = chunks
    model._source_occupancy = frozenset(model.voxels)
    model._source_dims = dims
    return model


def write_vox_file(path, model):
    path = Path(path).resolve()
    if path != OUTPUT:
        raise ValueError('Read-only source: writes allowed only to production/vox/ai/color_edits/edited.vox')
    if not hasattr(model, '_source_raw'):
        raise ValueError('New model creation disabled; existing source required')
    if frozenset(model.voxels) != model._source_occupancy:
        raise ValueError('Geometry edits disabled for this polish pass')
    if (model.size_x,model.size_y,model.size_z) != model._source_dims:
        raise ValueError('Resolution changes disabled')
    raw = bytearray(model._source_raw)
    for name, p, size in model._source_chunks:
        if name == b'XYZI':
            for q in range(p+4,p+size,4):
                color = model.voxels[tuple(raw[q:q+3])]
                if not 1 <= color <= 255:
                    raise ValueError('Invalid color index')
                raw[q+3] = color
        elif name == b'RGBA':
            for index in range(1,256):
                raw[p+4*(index-1):p+4*index] = bytes(model.palette[index])
    # Original unknown chunks, headers, record order and unused final slot survive.
    tmp = path.with_suffix('.vox.tmp')
    with tmp.open('xb') as f:
        f.write(raw)
    try:
        check = read_vox_file(tmp)
        assert check.voxels == model.voxels and check.palette == model.palette
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


vox_utils.read_vox_file = read_vox_file
vox_utils.write_vox_file = write_vox_file
os.environ.setdefault('VOX_DIR', str(ROOT/'production/vox/user'))
os.environ.setdefault('EXPORT_DIR', str(ROOT/'production/exports'))
spec = importlib.util.spec_from_file_location('magicavoxel_upstream', UPSTREAM/'server.py')
upstream = importlib.util.module_from_spec(spec)
import mcp.server
from mcp import types
RealServer = mcp.server.Server


class LegacyRegistration(RealServer):
    # The installed SDK is v2; capture upstream v1 decorators without using
    # the obsolete registration interface. Real v2 handlers are bound below.
    def list_tools(self):
        return lambda fn: fn

    def call_tool(self):
        return lambda fn: fn


mcp.server.Server = LegacyRegistration
try:
    spec.loader.exec_module(upstream)
finally:
    mcp.server.Server = RealServer

SAFE_TOOLS = {'read_voxel_model','get_model_info','get_palette',
              'find_connected_components','get_surface_voxels','list_models',
              'copy_model','replace_color','set_palette_color'}
app = RealServer('magicavoxel-preserving-adapter')


async def list_tools(ctx, params):
    tools = [t for t in await upstream.list_tools() if t.name in SAFE_TOOLS]
    tools.append(types.Tool(name='recolor_existing_regions',
        description='Recolor occupied voxels in inclusive boxes; never adds/removes voxels.',
        inputSchema={'type':'object','properties':{
            'filename':{'type':'string'},
            'regions':{'type':'array','items':{'type':'object','properties':{
                **{k:{'type':'integer'} for k in ('x1','y1','z1','x2','y2','z2','color_index')}
            },'required':['x1','y1','z1','x2','y2','z2','color_index']}}
        },'required':['filename','regions']}))
    return types.ListToolsResult(tools=tools)


async def call_tool(ctx, params):
    args = params.arguments or {}
    try:
        if params.name == 'recolor_existing_regions':
            path = upstream.get_vox_path(args['filename'])
            model = read_vox_file(path)
            changed = set()
            for box in args['regions']:
                for (x,y,z), color in model.voxels.items():
                    if (box['x1'] <= x <= box['x2'] and box['y1'] <= y <= box['y2']
                            and box['z1'] <= z <= box['z2'] and color != box['color_index']):
                        model.voxels[x,y,z] = box['color_index']
                        changed.add((x,y,z))
            write_vox_file(path,model)
            content = [types.TextContent(type='text',text=f'Recolored {len(changed)} existing voxels; geometry unchanged')]
        elif params.name in SAFE_TOOLS:
            content = await upstream.call_tool(params.name,args)
        else:
            raise ValueError('Tool disabled in color-only preserving mode')
        error = any(getattr(c,'text','').startswith('Error:') for c in content)
        return types.CallToolResult(content=content,is_error=error)
    except Exception as e:
        return types.CallToolResult(content=[types.TextContent(type='text',text=str(e))],is_error=True)


app.add_request_handler('tools/list',types.PaginatedRequestParams,list_tools)
app.add_request_handler('tools/call',types.CallToolRequestParams,call_tool)


async def main():
    from mcp.server.stdio import stdio_server
    async with stdio_server() as (read,write):
        await app.run(read,write,app.create_initialization_options())


if __name__ == '__main__':
    asyncio.run(main())

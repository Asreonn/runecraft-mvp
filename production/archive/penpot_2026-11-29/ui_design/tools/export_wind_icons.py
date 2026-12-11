"""Export Penpot Wind boards and assemble review sheets from exported PNGs.

Run from the project root: python3 production/ui_design/tools/export_wind_icons.py studies|final
No artwork is rasterized locally; Pillow only composites/resizes Penpot exports.
"""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import subprocess

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / 'tests/artifacts/wind_icons'
IDS = ['wind_hit', 'confluence', 'countercurrent', 'wind_tunnel', 'vortex']
REFERENCES = ['fire_hit', 'chain', 'backflow', 'frost_nova']


def call(code):
    result = subprocess.run(
        ['python3', str(ROOT / 'tools/agents/penpot_mcp.py'), 'call',
         'execute_code', json.dumps({'code': code})],
        cwd=ROOT, capture_output=True, text=True, check=True, timeout=60)
    try:
        return json.loads(result.stdout)['result']
    except (ValueError, KeyError) as error:
        raise RuntimeError(result.stdout[:500] + result.stderr[:500]) from error


def export(name, path):
    result = call('const p=penpotUtils.getPageByName("02 Icons");'
                  f'const bs=p.root.children.filter(b=>b.name==={json.dumps(name)});'
                  'if(bs.length!==1)throw new Error("Expected exactly one board");'
                  'const b=bs[0];const d=await b.export({type:"png",scale:2});'
                  'let s="";for(let k=0;k<d.length;k++)s+=String.fromCharCode(d[k]);'
                  'return {id:b.id,name:b.name,width:b.width,height:b.height,png:btoa(s)};')
    path.write_bytes(base64.b64decode(result.pop('png')))
    with Image.open(path) as image:
        assert image.size == (48, 48), (path, image.size)
        assert image.mode == 'RGBA', (path, image.mode)
        assert image.getextrema()[3] == (0, 255), (path, 'alpha')
        # Penpot's composited antialiasing can round an opaque edge channel by 1.
        # Preserve the byte-for-byte export; verify exact source paint separately.
        pixels = list(image.get_flattened_data())
        assert (236, 230, 214, 255) in pixels, (path, 'missing ink')
        assert all(max(abs(a-b) for a,b in zip(pixel[:3], (236,230,214))) <= 1
                   for pixel in pixels if pixel[3] == 255), (path, 'opaque ink')
    result['sha256'] = hashlib.sha256(path.read_bytes()).hexdigest()
    return result


def sheet(items, path, rows):
    image = Image.new('RGB', (1000, rows * 248), '#181E24')
    draw = ImageDraw.Draw(image)
    for i, (label, source) in enumerate(items):
        x, y = (i % 5) * 200, (i // 5) * 248
        with Image.open(source) as source_image:
            glyph = source_image.convert('RGBA')
            large = glyph.resize((144, 144), Image.Resampling.NEAREST)
            image.paste(large, (x + 28, y + 8), large)
            image.paste(glyph, (x + 76, y + 164), glyph)
        draw.text((x + 12, y + 226), label, fill='#ECE6D6')
    image.save(path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('stage', choices=['studies', 'final'])
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    if args.stage == 'studies':
        items = []
        metadata = []
        for variant in ['A', 'B']:
            for ident in IDS:
                path = OUT / f'{ident}_{variant}.png'
                metadata.append(export(f'wind-study / {ident} / {variant}', path))
                items.append((f'{ident} / {variant}', path))
        sheet(items, OUT / 'variants.png', 2)
        (OUT / 'studies.json').write_text(json.dumps(metadata, indent=2) + '\n')
        print('10/10 Penpot study exports verified; variants.png created')
    else:
        metadata = []
        for ident in IDS:
            path = ROOT / f'assets/ui/icon_ab_{ident}.png'
            metadata.append(export(f'icon / ability / {ident}', path))
        receipt_path = ROOT / 'production/ui_design/receipts/icons_wind_abilities_2026-11-22.json'
        receipt = json.loads(receipt_path.read_text())
        receipt.update(author='Codex c2, round 1',
                       source="Penpot page '02 Icons', boards 'icon / ability / <id>' (24x24), y=792; redesigned glyphs",
                       export='Board.export({type:"png",scale:2}) via export_wind_icons.py; no local rasterization',
                       approval='candidate (no user approval yet)',
                       files={f'assets/ui/icon_ab_{ident}.png': meta['sha256']
                              for ident, meta in zip(IDS, metadata)},
                       boards=metadata,
                       preview='tests/artifacts/wind_icons/preview.png',
                       studies='tests/artifacts/wind_icons/variants.png')
        receipt_path.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + '\n')
        sheet([(ident, ROOT / f'assets/ui/icon_ab_{ident}.png')
               for ident in IDS + REFERENCES], OUT / 'preview.png', 2)
        print('5/5 runtime exports: 48x48 RGBA, transparent, opaque ink #ECE6D6; receipt updated; 9-icon preview created')


if __name__ == '__main__':
    main()

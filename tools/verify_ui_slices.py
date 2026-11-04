#!/usr/bin/env python3
"""Validate Penpot nine-slice export provenance and unclipped native borders."""
from pathlib import Path
import hashlib,json
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]

def main():
    receipts=json.loads((ROOT/'production/ui_design/repair9_media.receipt.json').read_text()) + json.loads((ROOT/'production/ui_design/stretch10_media.receipt.json').read_text())
    errors=[]
    for row in receipts:
        path=ROOT/row['output']
        if hashlib.sha256(path.read_bytes()).hexdigest()!=row['sha256']:
            errors.append(f'{path.name}: source receipt hash mismatch')
        with Image.open(path) as image:
            image=image.convert('RGBA')
            expected=(320,320) if path.stem=='panel9_v2' else (296,104)
            if image.size!=expected: errors.append(f'{path.name}: {image.size} != {expected}')
            alpha=image.getchannel('A')
            edges=[alpha.crop((0,0,image.width,1)),alpha.crop((0,image.height-1,image.width,image.height)),alpha.crop((0,0,1,image.height)),alpha.crop((image.width-1,0,image.width,image.height))]
            if any(edge.getbbox() for edge in edges): errors.append(f'{path.name}: painted geometry touches/crosses export edge')
            if alpha.getbbox() is None: errors.append(f'{path.name}: empty export')
    required={f'{kit}_{kind}_{state}.png' for kit in ('btn9','btn10') for kind in ('gold','stone','danger') for state in ('normal','hover','pressed','focus','disabled')}|{'panel9_v2.png'}
    actual={Path(row['output']).name for row in receipts}
    if actual!=required: errors.append(f'variant matrix mismatch: missing {required-actual}, extra {actual-required}')
    print(f'UI_SLICES {len(receipts)} exports, {len(errors)} errors')
    for error in errors:print('FAIL',error)
    return bool(errors)

if __name__=='__main__': raise SystemExit(main())

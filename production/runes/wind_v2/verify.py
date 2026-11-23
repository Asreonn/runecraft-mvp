#!/usr/bin/env python3
"""Independent source/raw/optimized exposed-face, palette, lattice and budget checks."""
from pathlib import Path
from collections import Counter, deque
import argparse
import json
import struct
import numpy as np
from build import ROOT, HERE, OUT, ART, sha, palette, model
from glb_io import load, render
from PIL import Image, ImageDraw

def read_vox(path):
    b=path.read_bytes();assert b[:8]==b'VOX '+struct.pack('<I',150)
    assert b[8:12]==b'MAIN';pos=20;v=None;pal=None
    while pos<len(b):
        kind,length,children=struct.unpack_from('<4sII',b,pos);data=b[pos+12:pos+12+length];pos+=12+length
        assert not children
        if kind==b'SIZE':v=np.zeros(struct.unpack('<III',data),np.uint8)
        if kind==b'XYZI':
            count=struct.unpack_from('<I',data)[0];assert len(data)==4+4*count
            cells=np.frombuffer(data[4:],np.uint8).reshape(-1,4)
            for x,y,z,c in cells:v[x,y,z]=c
            assert np.count_nonzero(v)==count
        if kind==b'RGBA':pal=np.frombuffer(data,np.uint8).reshape(256,4)
    assert pos==len(b) and v is not None and pal is not None
    return v,pal

def source_faces(v):
    xyz=np.argwhere(v);lo=xyz.min(0);hi=xyz.max(0)+1;out={};pal=palette()
    for p in xyz:
        for ax in range(3):
            for sign in (-1,1):
                q=p.copy();q[ax]+=sign
                if 0<=q[ax]<v.shape[ax] and v[tuple(q)]:continue
                # Source minimum corner -> Godot minimum corner relative to AABB.
                x,y,z=p-lo;at=[int(x),int(z),int(hi[1]-lo[1]-1-y)];a=(0,2,1)[ax];s=sign*(-1 if ax==1 else 1);u,w=[i for i in range(3) if i!=a]
                out[a,s,at[a]+int(s>0),at[u],at[w]]=tuple(pal[v[tuple(p)]-1][:3])
    return out

def mesh_faces(parts):
    allv=np.concatenate([p[0] for p in parts]);lo=allv.min(0);hi=allv.max(0);out={};counts=Counter()
    for v,n,idx,c in parts:
        q=(v-lo)/.04;assert np.max(abs(q-np.rint(q)))<.002;q=np.rint(q).astype(int)
        for ids in idx:
            a,b,d=v[ids];cross=np.cross(b-a,d-a);nn=n[ids[0]];assert cross@nn>1e-9
            assert abs(np.linalg.norm(nn)-1)<.001
            ax=int(np.argmax(abs(nn)));sign=1 if nn[ax]>0 else -1;uv=[a for a in range(3) if a!=ax];pts=q[ids];assert np.all(pts[:,ax]==pts[0,ax]);abc=pts[:,uv]
            low=abc.min(0);high=abc.max(0)
            for x in range(low[0],high[0]):
                for y in range(low[1],high[1]):
                    p=np.array([x+.371,y+.613]);ds=[]
                    for a,b in zip(abc,np.roll(abc,-1,axis=0)):
                        d=b-a;t=p-a;ds.append(d[0]*t[1]-d[1]*t[0])
                    if min(ds)<-1e-5 and max(ds)>1e-5:continue
                    key=(ax,sign,int(pts[0,ax]),x,y);counts[key]+=1;out[key]=tuple(np.rint(c[ids[0]]*255).astype(int))
    assert max(counts.values())==1,'duplicate faces'
    assert not any((ax,-s,p,u,w) in out for ax,s,p,u,w in out),'internal faces'
    return out,lo,hi

def components(v):
    remaining=set(map(tuple,np.argwhere(v)));sizes=[]
    while remaining:
        p=remaining.pop();queue=[p];size=0
        while queue:
            p=queue.pop();size+=1
            for ax in range(3):
                for d in (-1,1):
                    q=list(p);q[ax]+=d;q=tuple(q)
                    if q in remaining:remaining.remove(q);queue.append(q)
        sizes.append(size)
    return sorted(sizes,reverse=True)

def preview_runtime():
    """Final 45-degree and 48 px review from the exact shipped meshes."""
    sheet=Image.new('RGB',(1600,330),(28,33,40));draw=ImageDraw.Draw(sheet)
    paths=[(f'Wind G{g}',ROOT/f'assets/runes/wind_g{g}.glb') for g in range(1,6)]
    paths += [(f'Ates G{g}',ROOT/f'assets/runes/ates_g{g}.glb') for g in (1,3,5)]
    for i,(label,path) in enumerate(paths):
        parts=load(path)
        sheet.paste(render(parts,200),(i*200,0))
        sheet.paste(render(parts,48).resize((96,96),Image.Resampling.NEAREST),(i*200+52,220))
        draw.text((i*200+8,202),label,fill='white')
    sheet.save(ART/'preview.png')


def main():
    ap=argparse.ArgumentParser();ap.add_argument('--raw-only',action='store_true');args=ap.parse_args()
    receipt=json.loads((OUT/'provenance.json').read_text());rows=[];checks=0
    for row in receipt['models']:
        g=row['grade'];src=ROOT/row['source'];raw=ROOT/row['raw'];opt=OUT/f'optimized/runes/wind_g{g}.glb';asset=ROOT/f'assets/runes/wind_g{g}.glb'
        assert sha(src)==row['source_sha256'] and sha(raw)==row['raw_sha256'];checks+=1
        assert sha(ROOT/row['template'])==row['template_sha256'];checks+=1
        v,pal=read_vox(src);assert pal[:3].tolist()==[list(c) for c in palette()];checks+=1
        assert np.array_equal(v,model(g,2)), 'non-deterministic source';checks+=1
        assert len(components(v))==1,'floating source blocks';checks+=1
        expected=source_faces(v)
        for path in ((raw,) if args.raw_only else (raw,opt,asset)):
            parts=load(path);actual,lo,hi=mesh_faces(parts)
            assert actual.keys()==expected.keys(),f'{path}: face mismatch'
            assert all(max(abs(np.array(actual[k])-expected[k]))<=1 for k in actual),'palette drift';checks+=1
            assert abs(lo[1])<.0001;checks+=1
        if args.raw_only:
            print(f'G{g}: source/raw face, palette, components and determinism PASS')
            continue
        parts=load(asset);assert len(parts)==1;checks+=1
        tri=sum(len(p[2]) for p in parts);base=sum(len(p[2]) for p in load(ROOT/row['template']));assert tri<=1.5*base;checks+=1
        assert sha(opt)==sha(asset);checks+=1
        row.update(optimized=str(opt.relative_to(ROOT)),optimized_sha256=sha(opt),asset=str(asset.relative_to(ROOT)),asset_sha256=sha(asset),triangles=tri,ates_triangles=base,ratio=round(tri/base,4),surfaces=len(parts),exposed_face_cells=len(expected),source_components=components(v))
        rows.append(row);print(f'G{g}: {tri}/{base} triangles ({tri/base:.3f}x), {len(parts)} surface, source/raw/optimized/asset face and colour parity PASS')
    if args.raw_only:
        (ART/'raw_checks.json').write_text(json.dumps({'passed':checks,'total':checks,'scope':'source/raw only; optimized/runtime not measured'},indent=2)+'\n')
        print(f'{checks}/{checks} raw model checks passed');return
    preview_runtime()
    receipt['preview_geometry']='final optimized runtime GLBs'
    receipt['models']=rows;receipt['checks']=checks;receipt['preview']='tests/artifacts/wind_rune/preview.png';receipt['preview_sha256']=sha(ART/'preview.png');receipt['optimizer_sha256']=sha(ROOT/'tools/optimize_meshes.gd');receipt['glb_io_sha256']=sha(HERE/'glb_io.py');receipt['verifier_sha256']=sha(Path(__file__))
    (OUT/'provenance.json').write_text(json.dumps(receipt,indent=2)+'\n');(ART/'model_checks.json').write_text(json.dumps({'passed':checks,'total':checks,'models':rows},indent=2)+'\n');print(f'{checks}/{checks} model checks passed')
if __name__=='__main__':main()

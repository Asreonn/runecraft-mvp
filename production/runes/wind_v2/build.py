#!/usr/bin/env python3
"""Inspect historical round-1 Wind sources; generation is blocked after QA.

The recovery helpers remain solely for verifying the existing candidate. They
must not generate replacement sources: TASK.md requires the canonical template
and voxcore exporter, which are absent from this worker copy.
"""
from pathlib import Path
import argparse
import hashlib
import json
from collections import deque
import numpy as np
from glb_io import load
ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
OUT = ROOT / 'production/exports/claude_runes_wind_v2'
ART = ROOT / 'tests/artifacts/wind_rune'

def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()

def recover(path):
    """Rasterize exposed GLB triangles onto exact source-Z-up voxel corners."""
    parts=load(path); lo=np.concatenate([p[0] for p in parts]).min(0)
    hi=np.concatenate([p[0] for p in parts]).max(0)
    shape=np.rint((hi-lo)/.04).astype(int); shell=np.zeros(shape,np.uint8)
    for v,n,idx,colors in parts:
        q=np.rint((v-lo)/.04).astype(int)
        for ids in idx:
            ax=int(np.argmax(abs(n[ids[0]])));sign=1 if n[ids[0],ax]>0 else -1
            uv=[a for a in range(3) if a!=ax];pts=q[ids];abc=pts[:,uv]
            col=colors[ids[0]]; slot=1 if col[0]<.6 else 2
            # Sample away from the shared quad diagonal; every sample belongs to one triangle.
            low=abc.min(0);high=abc.max(0)
            for x in range(low[0],high[0]):
                for y in range(low[1],high[1]):
                    p=np.array([x+.371,y+.613]);ds=[]
                    for a,b in zip(abc,np.roll(abc,-1,axis=0)):
                        d=b-a;t=p-a;ds.append(d[0]*t[1]-d[1]*t[0])
                    if min(ds)<-1e-5 and max(ds)>1e-5:continue
                    at=[0,0,0];at[ax]=int(pts[0,ax])-(sign>0);at[uv[0]]=x;at[uv[1]]=y
                    if all(0<=a<s for a,s in zip(at,shape)):shell[tuple(at)]=slot
    # Flood exterior; recover sealed body volume, preserving all open relief.
    solid=np.pad(shell>0,1);air=np.zeros(solid.shape,bool);air[0,0,0]=True;queue=deque([(0,0,0)])
    while queue:
        p=queue.popleft()
        for ax in range(3):
            for d in (-1,1):
                q=list(p);q[ax]+=d;q=tuple(q)
                if 0<=q[ax]<solid.shape[ax] and not solid[q] and not air[q]:air[q]=True;queue.append(q)
    shell[(~air[1:-1,1:-1,1:-1]) & (shell==0)]=2
    return shell.transpose(0,2,1)[:,::-1,:].copy() # Godot (X,Y,Z) -> source (X,-Z,Y)

def model(g,rev):
    v=recover(ROOT/f'assets/runes/ates_g{g}.glb'); n=v.shape[0];mid=n//2
    # Padded, versioned source canvas; source Z up, runtime pivot bottom-centre.
    p=4;out=np.pad(v,p); n0=n; n+=2*p;mid=n//2
    # Cover the old generic cross with a solid 15x15 core panel on five faces.
    # Bas-relief: broad three-voxel stroke and three-voxel negative space.
    curl=np.zeros((15,15),bool)
    if rev==1:
        curl[0:13,3:6]=True;curl[10:13,3:12]=True;curl[4:13,9:12]=True;curl[4:7,6:12]=True
        curl[1:10,0:2]=True
        if g>=2:curl[0:7,0:3]=True
    else:
        curl[0:15,1:4]=True;curl[12:15,1:13]=True;curl[3:15,10:13]=True;curl[3:6,7:13]=True
        if g>=2:curl[0:3,1:7]=True
    depth=2 if g<3 else 3
    for face in ('top','front','back','left','right'):
        for u in range(15):
            for w in range(15):
                a=mid-7+u;b=mid-7+w
                # Local panel plane sits just above the original central inset.
                if face=='top':line=out[a,b,:];axis=2;at=[a,b,0];side=1
                elif face in ('front','back'):
                    axis=1;at=[a,0,p+n0//2-7+w];side=1 if face=='back' else -1;line=out[at[0],:,at[2]]
                else:
                    axis=0;at=[0,a,p+n0//2-7+w];side=1 if face=='right' else -1;line=out[:,at[1],at[2]]
                occupied=np.flatnonzero(line)
                if not len(occupied):continue
                surface=int(occupied[-1] if side>0 else occupied[0])
                # Original cross is filled flush with the highest central panel plane.
                nominal=p+n0-4 if side>0 else p+3
                if face=='top':nominal=p+n0-4
                start=min(surface,nominal) if side>0 else max(surface,nominal)
                end=nominal+side*(depth if curl[u,w] else 0)
                for k in range(min(start,end),max(start,end)+1):
                    at[axis]=k;out[tuple(at)]=3 if curl[u,w] and (k-nominal)*side>0 else 2
    # Thick diagonal corner vanes, keyed to the shared G4/G5 corner silhouette.
    if g>=4:
        for turn in range(4):
            for x,y,z,dx,dy,dz in [(p-1,p+3,p+n0-5,4,7,4),(p+2,p+7,p+n0-5,4,5,4)]:
                for i in range(x,x+dx):
                    for j in range(y,y+dy):
                        for k in range(z,z+dz):
                            xx,yy=i,j
                            for _ in range(turn):xx,yy=n-1-yy,xx
                            out[xx,yy,k]=1 if k<z+dz-2 else 2
        if g==5:
            for turn in range(4):
                for i in range(p+2,p+7):
                    for j in range(p+10,p+14):
                        for k in range(p+n0-5,p+n0-1):
                            xx,yy=i,j
                            for _ in range(turn):xx,yy=n-1-yy,xx
                            out[xx,yy,k]=2
    return out

def palette():
    d=json.loads((ROOT/'data/rune_colors_v4.json').read_text())['runes']['wind']
    return [tuple(bytes.fromhex(d[k][1:]))+(255,) for k in ('frame','core','glow')]

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--revision', type=int, choices=[1, 2], default=2)
    ap.add_argument('--check-toolchain', action='store_true',
                    help='Read-only prerequisite check; never runs the legacy generator')
    ap.parse_args()
    required = (
        'production/runes/pipeline/template_kit.py',
        'production/tools/export/voxcore',
        'production/tools/export/vox_to_glb.py',
    )
    missing = [path for path in required if not (ROOT / path).exists()]
    if missing:
        ap.error('Kanonik kaynak üretimi engelli; eksik: ' + ', '.join(missing)
                 + '. QA REVIEW_1 nedeniyle Ateş GLB kurtarma yedeği kapalıdır. '
                 'Araçlar bu kopyaya sağlanmalı; ardından build() ve voxcore '
                 'API ile kaynak üretimi uyarlanmalıdır. Hiçbir varlık yazılmadı.')
    ap.error('Kanonik araçlar mevcut; round-1 kurtarma üreticisi QA nedeniyle '
             'kapalıdır. Kaynak üretimi template_kit.build() ve voxcore API ile '
             'uyarlanmadan çalıştırılamaz. Hiçbir varlık yazılmadı.')

if __name__ == '__main__':
    main()

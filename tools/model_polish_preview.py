#!/usr/bin/env python3
"""Modest CPU-only VOX face contact sheets at the actual 45-degree game camera.

Reads the same receipt-linked sources as model_audit; exposed faces are painted
back-to-front with constant directional light (no engine/GPU). Use --root for an
untouched source tree. Images are at most 1800px wide, at 45/225 yaw; details
also include 135/315. All output is confined to docs/research/model_polish.
"""
import argparse
import sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from model_audit import ROOT,source_for,source_volume

FACES=[((1,0,0),[(1,0,0),(1,1,0),(1,1,1),(1,0,1)]),
       ((-1,0,0),[(0,0,0),(0,0,1),(0,1,1),(0,1,0)]),
       ((0,1,0),[(0,1,0),(0,1,1),(1,1,1),(1,1,0)]),
       ((0,-1,0),[(0,0,0),(1,0,0),(1,0,1),(0,0,1)]),
       ((0,0,1),[(0,0,1),(1,0,1),(1,1,1),(0,1,1)])]
BG=(36,41,49)

def render(v,pal,yaw,size=190,region=None,scale=None):
    if region is not None:v=v[tuple(slice(a,b) for a,b in region)]
    occ=v>0;y=np.radians(yaw);p=np.pi/4
    view=np.array([np.sin(y)*np.cos(p),-np.cos(y)*np.cos(p),np.sin(p)])
    right=np.array([np.cos(y),np.sin(y),0]);up=np.cross(view,right)
    polys=[];pal=np.array(pal)[:,:3];light=np.array([-.45,-.35,.82]);light/=np.linalg.norm(light)
    for normal,quad in FACES:
        n=np.array(normal);dot=n@view
        if dot<=0:continue
        near=np.zeros_like(occ);ax=int(np.argmax(abs(n)));sign=n[ax]
        dst=[slice(None)]*3;src=dst.copy();dst[ax]=slice(None,-1) if sign>0 else slice(1,None);src[ax]=slice(1,None) if sign>0 else slice(None,-1)
        near[tuple(dst)]=occ[tuple(src)]
        xyz=np.argwhere(occ&~near);corners=xyz[:,None,:]+np.array(quad)[None,:,:]
        xy=np.stack([corners@right,-corners@up],-1)
        depth=(xyz+.5+n*.5)@view
        cols=np.clip(pal[v[tuple(xyz.T)]-1]*(.65+.35*max(0,n@light)),0,255).astype(np.uint8)
        polys.extend(zip(depth,xy,cols))
    xy=np.concatenate([p[1] for p in polys]);lo=xy.min(0);hi=xy.max(0)
    px=scale or (size-16)/max(hi-lo);center=(lo+hi)/2
    im=Image.new('RGB',(size,size),BG);draw=ImageDraw.Draw(im)
    for _,pts,col in sorted(polys,key=lambda p:p[0]):draw.polygon([tuple(t) for t in (pts-center)*px+size/2],fill=tuple(col))
    return im


def font(n=11):return ImageFont.truetype(str(ROOT/'fonts/DejaVuSans.ttf'),n) if (ROOT/'fonts/DejaVuSans.ttf').exists() else ImageFont.load_default()

def sheet(entries,cols,path,cell=200):
    out=Image.new('RGB',(cols*cell,((len(entries)+cols-1)//cols)*(cell+28)),(24,28,34));d=ImageDraw.Draw(out)
    for i,(label,im) in enumerate(entries):
        x=(i%cols)*cell;y=(i//cols)*(cell+28);out.paste(im,(x+(cell-im.width)//2,y));d.text((x+4,y+cell+2),label,fill='white',font=font())
    out.save(path)


def before_after():
    base=ROOT.parent/'repo_base'
    out=ROOT/'docs/research/model_polish'
    for group,rel,region in [('units','units/castle.glb',[(0,20),(0,20),(34,50)]),
                             ('summons','summons/golem.glb',[(2,8),(0,12),(18,25)])]:
        entries=[]
        for crop in (None,region):
            for yaw in (45,225):
                for tag,root in [('before',base),('after',ROOT)]:
                    v,pal,_=source_volume(source_for(root,rel))
                    entries.append((f'{tag} {Path(rel).stem} {yaw}'+(' / detail crop' if crop else ''),render(v,pal,yaw,380,region=crop)))
        sheet(entries,4,out/f'before_after_{group}.png',cell=400)
    # Meteor exterior is deliberately unchanged. A cutaway reveals the sealed
    # pocket at cropped VOX (9..10,9..10,9..10); the last two slices expose it.
    entries=[]
    for yaw in (45,225):
        for tag,root in [('before',base),('after',ROOT)]:
            v,pal,_=source_volume(source_for(root,'summons/meteor_rock.glb'))
            entries.append((f'{tag} meteor / {yaw} exterior',render(v,pal,yaw,380)))
    for yaw in (45,225):
        for tag,root in [('before',base),('after',ROOT)]:
            v,pal,_=source_volume(source_for(root,'summons/meteor_rock.glb'))
            cut=v.copy();cut[11:,:,:]=0;cut[:,11:,:]=0;cut[:,:,11:]=0
            entries.append((f'{tag} meteor / {yaw} CUTAWAY',render(cut,pal,yaw,380,region=[(7,12),(7,12),(7,12)],scale=40)))
    sheet(entries,4,out/'before_after_meteor.png',cell=400)



def main():
    ap=argparse.ArgumentParser();ap.add_argument('--root',type=Path,default=ROOT);ap.add_argument('--tag',default='before');ap.add_argument('--details',action='store_true');ap.add_argument('--before-after',action='store_true');a=ap.parse_args()
    if a.before_after:
        before_after();return
    out=ROOT/'docs/research/model_polish';out.mkdir(parents=True,exist_ok=True)
    groups={'tiles':[],'props':[],'units':[],'summons':[],'runes':[]}
    for f in sorted((a.root/'assets').rglob('*.glb')):groups[f.parent.name].append(str(f.relative_to(a.root/'assets')))
    for group,rels in groups.items():
        entries=[]
        for rel in rels:
            v,palette,_=source_volume(source_for(a.root,rel))
            # Same scale across rune grades, and across enemy classes; auto-fit other categories.
            scale=4.0 if group=='runes' else (4.3 if rel.startswith('units/enemy') else None)
            for yaw in (45,225):entries.append((Path(rel).stem+f' / {yaw}',render(v,palette,yaw,190,scale=scale)))
        sheet(entries,8,out/f'{a.tag}_{group}.png')
        print(group,len(rels),flush=True)
    if a.details:
        picks=['units/castle.glb','units/tower.glb','summons/golem.glb','summons/meteor_rock.glb','props/deco_tree_cubes_b.glb','props/deco_crate.glb','runes/ates_g3.glb','runes/ates_g5.glb']
        for rel in picks:
            v,palette,_=source_volume(source_for(a.root,rel));entries=[]
            for yaw in (45,135,225,315):entries.append((f'{Path(rel).stem} / {yaw}',render(v,palette,yaw,380)))
            sheet(entries,4,out/f'{a.tag}_detail_{Path(rel).stem}.png',cell=400)

if __name__=='__main__':main()

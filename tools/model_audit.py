#!/usr/bin/env python3
"""CPU-only audit of every shipped GLB and its receipt-linked VOX source.

Run from any directory: python3 tools/model_audit.py [--root PATH] [--out PATH].
Outputs are project-local. No engine, GPU, network, or source mutation. Boundary
contact, cavities, asymmetry and small details are candidates, not automatic
proof of damage. Reviewed exceptions live in model_audit_review.json. Exit 1
means an unexplained finding or structural error; explained flags remain visible.
GLB faces are sampled on the 0.04-unit lattice, independently of VOX, to compare
exposed geometry, detect missing/duplicate/internal faces and palette drift.
"""
from __future__ import annotations
import argparse
from collections import Counter, deque
import hashlib
import json
from pathlib import Path
import struct
import sys
sys.dont_write_bytecode = True  # --root may point at an untouched comparison copy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'production/tileset/pipeline'))
from voxcore.vox_io import read_vox


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def glb(path):
    raw = path.read_bytes()
    if struct.unpack_from('<4sII', raw) != (b'glTF', 2, len(raw)):
        raise ValueError('invalid GLB header')
    size, kind = struct.unpack_from('<I4s', raw, 12)
    if kind != b'JSON':
        raise ValueError('missing JSON chunk')
    doc = json.loads(raw[20:20 + size])
    off = 20 + size
    length, kind = struct.unpack_from('<I4s', raw, off)
    if kind != b'BIN\0' or off + 8 + length != len(raw):
        raise ValueError('invalid BIN chunk')
    binary = raw[off + 8:]
    def accessor(i):
        a = doc['accessors'][i]; v = doc['bufferViews'][a['bufferView']]
        dtype = np.dtype({5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
        width = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        start = a.get('byteOffset',0) + v.get('byteOffset',0)
        stride = v.get('byteStride',width*dtype.itemsize)
        end = start + max(0,a['count']-1)*stride + width*dtype.itemsize
        if end > len(binary) or end > v.get('byteOffset',0)+v['byteLength']:
            raise ValueError('accessor outside buffer')
        arr = np.ndarray((a['count'],width),dtype=dtype,buffer=binary,offset=start,strides=(stride,dtype.itemsize)).copy()
        if a.get('normalized') and dtype.kind in 'iu':
            arr = arr.astype(float)/np.iinfo(dtype).max
        if not np.isfinite(arr).all(): raise ValueError('nonfinite accessor')
        return arr
    def transform(node):
        if 'matrix' in node: return np.array(node['matrix']).reshape(4,4).T
        q = node.get('rotation',[0,0,0,1]);x,y,z,w=q
        r=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],
                    [2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],
                    [2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
        m=np.eye(4);m[:3,:3]=r@np.diag(node.get('scale',[1,1,1]));m[:3,3]=node.get('translation',[0,0,0]);return m
    parts=[]
    def visit(i,parent):
        node=doc['nodes'][i];m=parent@transform(node)
        if 'mesh' in node:
            for p in doc['meshes'][node['mesh']]['primitives']:
                if p.get('mode',4)!=4: raise ValueError('nontriangle mesh')
                a=p['attributes'];v=accessor(a['POSITION']);n=accessor(a['NORMAL'])
                v=v@m[:3,:3].T+m[:3,3];n=n@np.linalg.inv(m[:3,:3])
                idx=accessor(p['indices']).ravel().astype(int) if 'indices' in p else np.arange(len(v))
                if len(idx)%3 or np.any(idx<0) or np.any(idx>=len(v)): raise ValueError('bad indices')
                mat=doc['materials'][p['material']]
                color=accessor(a['COLOR_0'])[:,:3] if 'COLOR_0' in a else np.tile(mat.get('pbrMetallicRoughness',{}).get('baseColorFactor',[1,1,1,1])[:3],(len(v),1))
                # Optimized RuneCraft vertex colours are explicitly sRGB; material factors are linear.
                if 'COLOR_0' not in a: color=np.where(color<=.0031308,color*12.92,1.055*np.maximum(color,0)**(1/2.4)-.055)
                parts.append((v,n,idx.reshape(-1,3),np.clip(np.rint(color*255),0,255).astype(int)))
        for c in node.get('children',[]):visit(c,m)
    for i in doc['scenes'][doc.get('scene',0)]['nodes']:visit(i,np.eye(4))
    if not parts:raise ValueError('empty scene')
    return parts


def components(occ):
    """6-connected components; no scipy, bounded by occupancy rather than iterations."""
    lab=np.zeros(occ.shape,np.int32); sizes=[];ground=[]
    for start in np.argwhere(occ):
        t=tuple(start)
        if lab[t]:continue
        k=len(sizes)+1;q=deque([t]);lab[t]=k;count=0;bottom=False
        while q:
            p=q.popleft();count+=1;bottom|=p[2]==0
            for ax in range(3):
                for d in (-1,1):
                    c=list(p);c[ax]+=d
                    if 0<=c[ax]<occ.shape[ax]:
                        c=tuple(c)
                        if occ[c] and not lab[c]:lab[c]=k;q.append(c)
        sizes.append(count);ground.append(bottom)
    return lab,sizes,ground


def cavity_metrics(occ):
    """Flood exterior air; measure sealed voids and open column gaps separately."""
    empty=np.pad(~occ,1,constant_values=True);seen=np.zeros_like(empty)
    seen[0]=True;seen[-1]=True;seen[:,0]=True;seen[:,-1]=True;seen[:,:,0]=True;seen[:,:,-1]=True
    while True:
        new=seen.copy()
        for ax in range(3):
            dst=[slice(None)]*3;src=dst.copy();dst[ax]=slice(1,None);src[ax]=slice(None,-1)
            new[tuple(dst)]|=seen[tuple(src)];new[tuple(src)]|=seen[tuple(dst)]
        new&=empty
        if np.array_equal(new,seen):break
        seen=new
    sealed=int(np.count_nonzero(empty&~seen));gaps=[]
    for ax in range(3):
        before=np.maximum.accumulate(occ,axis=ax);after=np.flip(np.maximum.accumulate(np.flip(occ,axis=ax),axis=ax),axis=ax)
        gaps.append(int(np.count_nonzero(before&after&~occ)))
    return sealed,gaps


def source_for(root,rel):
    # New polish receipts supersede old exports; original receipts remain untouched.
    manifest=root/'production/exports/model_polish_manifest.json'
    if manifest.exists():
        row=json.loads(manifest.read_text()).get(rel)
        if row:return root/row['source']
    if rel=='units/tower.glb':return root/'production/vox/final/standartTower.vox'
    receipts=sorted((root/'production/exports').rglob(Path(rel).stem+'.export.json'))
    if rel.startswith('runes/'):receipts=[p for p in receipts if p.parent.name=='runes']
    if rel.startswith('summons/') and Path(rel).stem in ('lava_blob','meteor_rock'):
        receipts=[p for p in receipts if p.parent.name=='vfx']
    if not receipts:raise ValueError('no source receipt')
    text=json.loads(receipts[-1].read_text())['source']
    return root/('production'+text.split('/production',1)[1])


def source_volume(src):
    """Respect static scene instances, including the tower's empty second layer.

    This is read-only analysis. It never writes a flattened VOX. Voxel centres
    are transformed so negative signed axes retain the correct corner lattice.
    """
    sys.path.insert(0,str(ROOT/'production/tools/voxel'))
    from vox_scene import read_scene
    scene=read_scene(src); cells={};overlap=0
    for inst in scene['instances']:
        if inst['hidden']:continue
        model=scene['models'][inst['model']];dims=np.array(model['dimensions'])
        m=np.array(inst['matrix']);t=np.array(inst['translation'])
        for point,col in model['voxels'].items():
            q=tuple(np.rint(m@(np.array(point)+.5-dims//2)+t-.5).astype(int))
            overlap+=q in cells;cells[q]=col
    if not cells:raise ValueError('no visible voxels')
    xyz=np.array(list(cells));lo=xyz.min(0);hi=xyz.max(0)+1
    # A single identity model retains its declared canvas, for boundary checks.
    visible=[i for i in scene['instances'] if not i['hidden'] and scene['models'][i['model']]['voxels']]
    if len(visible)==1 and np.array_equal(visible[0]['matrix'],np.eye(3)):
        dims=np.array(scene['models'][visible[0]['model']]['dimensions'])
        lo=np.array(visible[0]['translation'])-dims//2;hi=lo+dims
    v=np.zeros(tuple(hi-lo),np.uint8)
    for point,col in cells.items():v[tuple(np.array(point)-lo)]=col
    return v,scene['palette'][1:],overlap


def generator_findings(root,rel):
    findings=[]
    if rel=='units/castle.glb':
        import importlib.util
        path=root/'production/units/pipeline/mvp_kit.py'
        spec=importlib.util.spec_from_file_location('_audit_mvp',path);mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
        bad=[]
        for span in (18,):
            v=np.zeros((span,span,4),np.uint8);mod.crenel(v,0,span,0,span,0,2)
            if not np.array_equal(v,v[::-1]) or not np.array_equal(v,v[:,::-1]):bad.append(span)
        if bad:findings.append({'code':'truncated_crenellations','value':bad})
    if rel=='summons/golem.glb':
        v,_,_=source_volume(source_for(root,rel));occ=v>0
        above=np.zeros_like(occ);above[:,:,:-1]=occ[:,:,1:]
        n=int(np.count_nonzero((v==2)&~above))
        if n:findings.append({'code':'unshaded_frame_tops','value':n})
    return findings


def exposed(v,palette):
    """Unit face dictionary in min-bound local Godot integer coordinates."""
    occ=v>0;points=np.argwhere(occ);lo=points.min(0);hi=points.max(0)+1
    out={}
    for ax in range(3):
        for sign in (-1,1):
            near=np.zeros_like(occ)
            dst=[slice(None)]*3;src=dst.copy()
            dst[ax]=slice(None,-1) if sign==1 else slice(1,None)
            src[ax]=slice(1,None) if sign==1 else slice(None,-1)
            near[tuple(dst)]=occ[tuple(src)]
            for p in np.argwhere(occ&~near):
                # integer voxel minimum in Godot axes, relative to occupied AABB
                x,y,z=p-lo;gx,gy,gz=int(x),int(z),int(hi[1]-lo[1]-1-y)
                gax=(0,2,1)[ax];sgn=sign*(-1 if ax==1 else 1)
                xyz=[gx,gy,gz];plane=xyz[gax]+int(sgn>0)
                u,w=[k for k in range(3) if k!=gax]
                out[(gax,sgn,plane,xyz[u],xyz[w])]=tuple(palette[int(v[tuple(p)])-1][:3])
    return out


def mesh_faces(parts,unit=.04):
    """Rasterize triangles at off-diagonal unit face-cell samples (avoids diagonal double counts)."""
    allv=np.concatenate([p[0] for p in parts]);lo=allv.min(0);hi=allv.max(0)
    faces={};seen=Counter();bad=Counter();tris=0;wind=Counter()
    for verts,norms,indices,colors in parts:
        q=(verts-lo)/unit
        if np.max(abs(q-np.rint(q)))>.002:bad['off_voxel_grid']+=1
        q=np.rint(q).astype(int)
        for ids in indices:
            tris+=1;a,b,c=verts[ids];cr=np.cross(b-a,c-a);area=np.linalg.norm(cr)
            if area<1e-10:bad['degenerate_triangles']+=1;continue
            nn=norms[ids];n=nn.mean(0)
            if np.max(abs(np.linalg.norm(nn,axis=1)-1))>.001:bad['nonunit_normals']+=1
            dot=float(cr@n);wind[1 if dot>0 else -1]+=1
            if abs(dot)<area*.99:bad['normal_mismatch']+=1
            ax=int(np.argmax(abs(n)));sign=1 if n[ax]>0 else -1
            u,w=[i for i in range(3) if i!=ax];p=q[ids]
            if not np.all(p[:,ax]==p[0,ax]):bad['non_axis_faces']+=1;continue
            a,b,c=p[:,[u,w]].astype(float)
            x0,y0=np.min([a,b,c],0).astype(int);x1,y1=np.max([a,b,c],0).astype(int)
            xx,yy=np.meshgrid(np.arange(x0,x1)+.371,np.arange(y0,y1)+.613,indexing='ij')
            if xx.size==0:continue
            pt=np.stack([xx,yy],-1)
            def cross2(v,t):return v[...,0]*t[...,1]-v[...,1]*t[...,0]
            ds=[cross2(b-a,pt-a),cross2(c-b,pt-b),cross2(a-c,pt-c)]
            inside=(np.minimum.reduce(ds)>=-1e-6)|(np.maximum.reduce(ds)<=1e-6)
            col=tuple(colors[ids[0]])
            for x,y in np.argwhere(inside):
                k=(ax,sign,int(p[0,ax]),int(x+x0),int(y+y0));seen[k]+=1;faces[k]=col
    bad['duplicate_face_cells']=sum(v-1 for v in seen.values() if v>1)
    bad['internal_face_cells']=sum((ax,-s,pl,u,w) in faces for ax,s,pl,u,w in faces)
    # glTF uses counter-clockwise winding viewed from the outward normal.
    # Count all inverted triangles as well as inconsistent winding.
    bad['inverted_triangles']=wind[-1]
    bad['mixed_winding_triangles']=min(wind.values()) if len(wind)>1 else 0
    return faces,dict(bad),tris,lo,hi


def audit(root,rel):
    path=root/'assets'/rel;src=source_for(root,rel);d=read_vox(src)
    v,pal,overlap=source_volume(src);occ=v>0;nz=np.argwhere(occ);low=nz.min(0);high=nz.max(0)+1
    lab,sizes,ground=components(occ)
    sealed,gaps=cavity_metrics(occ)
    fs,bad,tris,lo,hi=mesh_faces(glb(path))
    expected=exposed(v,pal)
    bad['missing_face_cells']=len(expected.keys()-fs.keys());bad['unexpected_face_cells']=len(fs.keys()-expected.keys())
    bad['wrong_color_face_cells']=sum(max(abs(np.array(fs[k])-expected[k]))>1 for k in fs.keys()&expected.keys())
    flags=generator_findings(root,rel)
    def flag(code,value):
        if value:flags.append({'code':code,'value':value})
    for k,n in bad.items():flag(k,n)
    flag('overlapping_scene_voxels',overlap)
    flag('sealed_void_voxels',sealed)
    flag('parse_problems',d['problems'])
    float_sizes=[s for s,g in zip(sizes,ground) if not g]
    flag('floating_components',float_sizes)
    flag('multiple_components',sorted(sizes,reverse=True) if len(sizes)>1 else [])
    flag('single_voxel_components',sizes.count(1))
    # Exposed points with <=1 neighbour are true 1-voxel tips, unlike flat 1-voxel colour bands.
    neighbors=np.zeros(v.shape,np.uint8)
    for ax in range(3):
        dst=[slice(None)]*3;srcs=dst.copy();dst[ax]=slice(1,None);srcs[ax]=slice(None,-1)
        neighbors[tuple(dst)]+=occ[tuple(srcs)];neighbors[tuple(srcs)]+=occ[tuple(dst)]
    flag('thin_tips',int(np.count_nonzero(occ&(neighbors<=1))))
    boundary={}
    for ax in range(3):
        for side,index in [('min',0),('max',v.shape[ax]-1)]:
            n=int(np.take(occ,index,axis=ax).sum())
            if n:boundary[f'{"xyz"[ax]}_{side}']=n
    flag('canvas_contact',boundary)
    colors,counts=np.unique(v[v>0],return_counts=True)
    flag('rare_palette_slots',{str(int(c)):int(n) for c,n in zip(colors,counts) if n<=2})
    tight=occ[tuple(slice(a,b) for a,b in zip(low,high))]
    symmetry=[int(np.count_nonzero(tight!=np.flip(tight,axis=ax))) for ax in (0,1)]
    # Suspicious nearly-symmetrical silhouettes, not a demand to mirror natural props.
    flag('near_symmetry',{str(ax):n for ax,n in enumerate(symmetry) if 0<n<=max(12,int(occ.sum()*.02))})
    expected_y=-.16 if rel.startswith('tiles/') else 0
    if abs(lo[1]-expected_y)>1e-4:flag('ground_pivot',round(float(lo[1]),6))
    if rel.startswith('tiles/') and not np.allclose((hi-lo)[[0,2]],2,atol=1e-4):flag('tile_footprint',(hi-lo).tolist())
    return {'model':rel,'source':str(src.relative_to(root)),'asset_sha256':sha(path),'source_sha256':sha(src),
            'triangles':tris,'world_min':lo.tolist(),'world_max':hi.tolist(),'voxels':int(occ.sum()),
            'open_gap_voxels_xyz':gaps,'sealed_void_voxels':sealed,'dimensions':list(v.shape),'components':sorted(sizes,reverse=True),'symmetry_delta_xy':symmetry,
            'palette_voxels':{str(int(c)):int(n) for c,n in zip(colors,counts)},'flags':flags}


def generator_box_checks(root,rows):
    """Instrument the shipped terrain/prop primitive boxes without writing files."""
    import cli
    from voxcore.volume import Volume
    shipped={Path(r['model']).stem for r in rows if r['model'].startswith(('tiles/','props/'))}
    old=Volume.fill_box;current=[];clips=[];count=0
    def checked(self,x0,y0,z0,x1,y1,z1,color):
        if color and any(a<0 or b>n for a,b,n in zip((x0,y0,z0),(x1,y1,z1),self.shape)):
            clips.append({'model':current[0],'box':[x0,y0,z0,x1,y1,z1],'canvas':list(self.shape)})
        return old(self,x0,y0,z0,x1,y1,z1,color)
    Volume.fill_box=checked
    try:
        for e in cli.all_entries():
            if e['id'] in shipped:
                current[:]=[e['id']];cli.build_volume(e);count+=1
    finally:Volume.fill_box=old
    return {'terrain_prop_builders':count,'clipped_boxes':clips,
            'note':'Reads generator code; procedural carve/overlap within the volume is intentional. Rune padding and unit crenellations have separate checks.'}


def family_checks(root,rows):
    """Same-grade geometry, palette contracts, grade progression and route seams."""
    import importlib.util
    sys.path.insert(0,str(ROOT/'production/runes/pipeline'))
    import template_kit as kit
    runes={};tile_variants=[];errors=[]
    sys.path.insert(0,str(ROOT/'production/tileset/pipeline'))
    import cli
    from validators import checks
    from voxcore.volume import rotate_mask,N,E,S,W
    checks.init_classes(cli.PAL)
    entries={e['id']:e for e in cli.all_entries()}
    for row in rows:
        rel=row['model']
        if rel.startswith('runes/'):
            stem=Path(rel).stem;rid,grade=stem.rsplit('_g',1);grade=int(grade)
            v,pal,_=source_volume(source_for(root,rel));occ=v>0
            runes[rid,grade]=(hashlib.sha256(occ.tobytes()).hexdigest(),int(occ.sum()),list(occ.shape))
            expected=kit.palette(rid,grade)
            if any(pal[int(i)-1]!=expected[int(i)-1] for i in np.unique(v[v>0])):errors.append(rel+': wrong family palette')
        elif rel.startswith('tiles/'):
            name=Path(rel).stem
            if name.startswith('stairs_'):continue  # deliberate height transition; verified separately
            v,_,_=source_volume(source_for(root,rel));e=entries[name]
            for k in range(4):
                a=np.rot90(v,k,axes=(0,1));occ=a>0;h=np.where(occ.any(2),a.shape[2]-np.argmax(occ[:,:,::-1],2),0)
                top=np.take_along_axis(a,np.maximum(h-1,0)[:,:,None],2)[:,:,0];cl=checks.classed(top)
                lm=rotate_mask(e['land'],k);wm=rotate_mask(e['water'],k)
                level=24 if name.startswith('plateau_') else 0
                for side,height,color in [(N,h[:,-1],cl[:,-1]),(S,h[:,0],cl[:,0]),(E,h[-1],cl[-1]),(W,h[0],cl[0])]:
                    key=(bool(lm&side),bool(wm&side),level)
                    profile=np.stack([height,color])
                    tile_variants.append((key,name,k,side,profile))
    families=sorted({rid for rid,g in runes})
    for grade in range(1,6):
        if len({runes[rid,grade][0] for rid in families})!=1:errors.append(f'G{grade}: family geometry mismatch')
    progression={rid:[runes[rid,g][1] for g in range(1,6)] for rid in families}
    for rid,counts in progression.items():
        if any(a>=b for a,b in zip(counts,counts[1:])):errors.append(rid+': grades do not grow')
    profiles={};seam_errors=[]
    for key,name,turn,side,profile in tile_variants:
        # Channel profiles are symmetric about edge midpoint; checker tones map to material classes.
        canonical=min(profile.tobytes(),profile[:,::-1].tobytes())
        if key in profiles and profiles[key][0]!=canonical:seam_errors.append([name,turn,side,list(key),profiles[key][1]])
        else:profiles[key]=(canonical,name)
    if seam_errors:errors.append('tile seam mismatch')
    enemies={r['model']:[round(b-a,4) for a,b in zip(r['world_min'],r['world_max'])] for r in rows if r['model'].startswith('units/enemy_')}
    return {'rune_families':len(families),'rune_grade_voxels':progression,'same_grade_shared_geometry':True if not any('geometry' in e for e in errors) else False,
            'tile_rotated_edges':len(tile_variants),'tile_seam_mismatches':seam_errors,
            'stairs':'intentional 24-voxel height transition; excluded from equal-level seam equivalence',
            'enemy_world_dimensions':enemies,'errors':errors}


def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--root',type=Path,default=ROOT);ap.add_argument('--out',type=Path);ap.add_argument('--only');a=ap.parse_args()
    root=a.root.resolve();out=(a.out or root/'docs/research/model_polish/audit.json').resolve()
    if not out.is_relative_to(ROOT):raise SystemExit('output must stay inside working project')
    review_path=ROOT/'tools/model_audit_review.json';review=json.loads(review_path.read_text()) if review_path.exists() else {}
    rows=[];errors=[];unexplained=0
    files=sorted((root/'assets').rglob('*.glb'))
    if a.only:files=[p for p in files if a.only in str(p)]
    for f in files:
        rel=str(f.relative_to(root/'assets'))
        try:
            r=audit(root,rel)
            for flag in r['flags']:
                item=review.get(rel,{}).get(flag['code'])
                if item and item['value']==flag['value']:flag['review']=item['reason']
                else:unexplained+=1
            rows.append(r)
        except Exception as e:errors.append({'model':rel,'error':str(e)})
    family=family_checks(root,rows) if not a.only else {}
    boxes=generator_box_checks(root,rows) if not a.only else {}
    res={'generator_boxes':boxes,'families_and_seams':family,'files':len(files),'audited':len(rows),'triangles':sum(r['triangles'] for r in rows),'unexplained_flags':unexplained,'errors':errors,'models':rows,
         'limitations':['Semantic clipping, intended openings and readability require visual/generator review.',
                         'CPU projection is a geometry preview; no GPU lighting, motion or live mouse acceptance.']}
    out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(res,indent=2)+'\n')
    print(json.dumps({k:v for k,v in res.items() if k not in ('models','limitations','families_and_seams','generator_boxes')}))
    return int(bool(errors or unexplained or family.get('errors') or boxes.get('clipped_boxes')))

if __name__=='__main__':sys.exit(main())

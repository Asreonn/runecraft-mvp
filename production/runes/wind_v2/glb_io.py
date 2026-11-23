"""Local minimal GLB reader and CPU 45-degree preview; no GPU or import dependency."""
import json,struct
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw

def load(path):
 b=Path(path).read_bytes();n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);binary=b[28+n:]
 def acc(i):
  a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);w={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
  return np.ndarray((a['count'],w),dt,binary,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',w*dt.itemsize),dt.itemsize)).copy()
 out=[]
 for mesh in j['meshes']:
  for p in mesh['primitives']:
   a=p['attributes'];v=acc(a['POSITION']);norm=acc(a['NORMAL']);idx=acc(p['indices']).ravel().reshape(-1,3);c=acc(a['COLOR_0'])[:,:3] if 'COLOR_0' in a else np.tile(j['materials'][p['material']]['pbrMetallicRoughness']['baseColorFactor'][:3],(len(v),1))
   if 'COLOR_0' not in a:c=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,0)**(1/2.4)-.055)
   out.append((v,norm,idx,c))
 return out

def render(parts,size=200,yaw=45):
 y=np.radians(yaw);view=np.array([np.sin(y)/2**.5,1/2**.5,np.cos(y)/2**.5]);right=np.array([np.cos(y),0,-np.sin(y)]);up=np.cross(view,right);polys=[]
 for v,n,idx,c in parts:
  for ids in idx:
   norm=n[ids[0]]
   if norm@view<=0:continue
   pts=v[ids];xy=np.stack((pts@right,-pts@up),-1);col=c[ids[0]]*(.65+.35*max(0,norm@np.array([-.45,.82,.35])));polys.append(((pts.mean(0)@view),xy,tuple(np.clip(np.rint(col*255),0,255).astype(int))))
 allxy=np.concatenate([p[1] for p in polys]);center=(allxy.min(0)+allxy.max(0))/2;scale=(size-16)/max(allxy.max(0)-allxy.min(0));im=Image.new('RGB',(size,size),(28,33,40));d=ImageDraw.Draw(im)
 for _,xy,col in sorted(polys,key=lambda x:x[0]):d.polygon([tuple(p) for p in (xy-center)*scale+size/2],fill=col)
 return im

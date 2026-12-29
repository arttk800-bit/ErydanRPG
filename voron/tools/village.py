"""Run with the three extracted Quaternius Standard glTF folders as arguments."""
import sys, json, struct, io, math
from pathlib import Path
from collections import defaultdict
from functools import lru_cache
import numpy as np
from PIL import Image
files={f.stem:f for folder in sys.argv[1:] for f in Path(folder).glob('*.gltf')}
out=Path(__file__).resolve().parents[1]/'hamlet.glb'
g={k:[] for k in 'nodes meshes materials images textures bufferViews accessors'.split()}
b=bytearray()
def push(k,o):
 g[k].append(o);return len(g[k])-1
def view(data):
 i=push('bufferViews',dict(buffer=0,byteOffset=len(b),byteLength=len(data)))
 b.extend(data);b.extend(bytes(-len(b)%4));return i
def acc(arr):
 a=dict(bufferView=view(arr.tobytes()),componentType=5125 if arr.ndim==1 else 5126,count=len(arr),type='SCALAR' if arr.ndim==1 else 'VEC'+str(arr.shape[1]))
 if arr.ndim==2:a.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
 return push('accessors',a)
@lru_cache(None)
def tex(path):
 im=Image.open(path);im.thumbnail((512,512),Image.Resampling.LANCZOS)
 buf=io.BytesIO();im.save(buf,format='PNG')
 return push('textures',dict(source=push('images',dict(name='Eir_'+path.stem,bufferView=view(buf.getvalue()),mimeType='image/png'))))
@lru_cache(None)
def material(path,tint,alpha):
 p=dict(baseColorFactor=[*tint,1],metallicFactor=0,roughnessFactor=.87)
 if path:p['baseColorTexture']=dict(index=tex(path))
 return push('materials',dict(name='Surface'+str(len(g['materials'])),doubleSided=True,alphaMode='MASK' if alpha else 'OPAQUE',pbrMetallicRoughness=p))
@lru_cache(None)
def source(key):
 f=files[key];a=json.loads(f.read_text());buf=f.with_suffix('.bin').read_bytes()
 def read(i):
  t=a['accessors'][i];v=a['bufferViews'][t['bufferView']];assert 'byteStride' not in v
  n={'VEC3':3,'VEC2':2,'SCALAR':1}[t['type']]
  return np.frombuffer(buf,{5126:'f',5123:'H',5125:'I',5121:'B'}[t['componentType']],t['count']*n,v.get('byteOffset',0)+t.get('byteOffset',0)).reshape(-1,n)
 result=[]
 for node in a['nodes']:
  if 'mesh' not in node:continue
  assert 'rotation' not in node and 'matrix' not in node,key
  for part in a['meshes'][node['mesh']]['primitives']:
   attrs=part['attributes'];m=a['materials'][part['material']];p=m['pbrMetallicRoughness'];t=p.get('baseColorTexture')
   path=f.parent/a['images'][a['textures'][t['index']]['source']]['uri'] if t else None
   points=read(attrs['POSITION'])*node.get('scale',[1]*3)+node.get('translation',[0]*3)
   result.append((points,read(attrs['NORMAL']),read(attrs['TEXCOORD_0']) if 'TEXCOORD_0' in attrs else np.zeros((len(points),2)),read(part['indices']).flatten(),path,m.get('alphaMode')=='MASK'))
 return result
batch=defaultdict(list)
def put(key,x,y,z,angle=0,scale=(1,1,1),color=(1,1,1)):
 c,s=math.cos(math.radians(angle)),math.sin(math.radians(angle));rot=np.array([[c,0,-s],[0,1,0],[s,0,c]])
 for pos,n,uv,ix,path,alpha in source(key):
  normals=(n/scale)@rot;normals/=np.maximum(1e-7,np.linalg.norm(normals,axis=1,keepdims=True))
  tint=(1,.68,.28) if path is None else color
  batch[material(path,tint,alpha)].append((pos*scale@rot+[x,y,z],normals,uv,ix))
def finish(name):
 parts=[]
 for m,items in batch.items():
  v,n,uv,idx=zip(*items)
  ids=np.concatenate([i.astype('I')+int(o) for i,o in zip(idx,np.cumsum([0]+list(map(len,v))))]).astype('I')
  attrs={k:acc(np.concatenate(a).astype('f')) for k,a in zip(['POSITION','NORMAL','TEXCOORD_0'],[v,n,uv])}
  parts.append(dict(attributes=attrs,indices=acc(ids),material=m))
 push('nodes',dict(name=name,mesh=push('meshes',dict(name=name,primitives=parts))));batch.clear()
for k in range(4):
 def panel(x,y,z,ang,width,window=False,rock=False):
  size=(width/2,1,1)
  put('Wall_'+('UnevenBrick' if rock else 'Plaster')+('_Window_Wide_Round' if window else '_Straight'),x,y,z,ang,size)
  if window:
   put('Window_Wide_Round1',x,y,z,ang,size)
   if k!=1 and (j==0 or ang==180):put('WindowShutters_Wide_Round_Open',x,y,z,ang,size)
 for j in range(2 if k==2 else 1):
  y=3*j
  for x in [-3,-1,1,3]:
   panel(x,y,-2.94,180,2,j and abs(x)==1,k==1 or k==2 and not j)
   if j:panel(x,y,2.96,0,2,abs(x)==1)
  for side in [-1,1]:
   if k!=3:
    for z in [-2,0,2]:panel(3.87*side,y,z,90*side,2,z==0 and k==0 and side<0,k==1 or k==2 and not j)
    if not j:panel(2.61*side,0,2.93,0,2.56,True,k==1 or k==2)
   if j:put('Balcony_Cross_Straight',side,3.02,2.61)
 if k==0:
  put('Roof_RoundTiles_6x8',0,3.05,0,90,(.94,.57,.827),(.54,.35,.23))
  for s in [-1,1]:put('Roof_Front_Brick6',3.73*s,3,0,90*s,(.94,.57,.31))
 elif k==1:
  for x in [-1.99,1.99]:
   put('Roof_RoundTiles_4x6',x,3.05,0,0,(.72,.86,.99),(.29,.45,.62))
   for s in [-1,1]:put('Roof_Front_Brick4',x,3,2.94*s,0 if s>0 else 180,(.78,.93,1))
 elif k==2:
  put('Roof_RoundTiles_8x8',0,6.04,0,0,(.802,.66,.735),(.82,.67,.57))
  for s in [-1,1]:put('Roof_Front_Brick8',0,6,2.95*s,0 if s>0 else 180,(.87,.685,.91))
  put('Window_Roof_Wide',0,6,3.,0,(1,.74,1))
 else:
  for x in [-3,-1,1,3]:
   for row in range(4):put('Roof_Wooden_2x1_Center',x,3.74-row*.39,-3+row*1.63,0,(1,.39,1.09),(.34,.24,.17))
 finish('House'+str(k))
put('Anvil_Log',-2,0,.1,0,(.83,.783,.8))
put('Barrel',3.29,0,.23)
finish('Equipment')
put('Crate_Wooden',-2.68,-.81,3.72,11)
put('Barrel',-3.47,-.89,3.73,0,(.89,)*3)
finish('Delivery')
put('Bed_Twin1',-2.63,0,-.91)
put('Chair_1',1.54,0,-.78,171)
put('Table_Large',1.83,0,-1.78)
put('Chest_Wood',-2.64,.02,.78)
put('Barrel',3.1,0,1.64)
finish('Bedroom')
for i in [1,2]:
 put('CommonTree_'+str(i),0,0,0,color=(.39,.52,.26));finish('Grove'+str(i))
g.update(asset={'version':'2.0','copyright':'Quaternius CC0, adapted for Eirdan'},buffers=[dict(byteLength=len(b))],scene=0,scenes=[dict(nodes=list(range(len(g['nodes']))))])
j=json.dumps(g).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sIIII',b'glTF',2,len(j)+len(b)+28,len(j),0x4e4f534a)+j+struct.pack('<II',len(b),0x004e4942)+b)

"""Run with the three extracted Quaternius Standard glTF folders as arguments."""
import sys, json, struct, io, math
from pathlib import Path
from collections import defaultdict
from functools import lru_cache
import numpy as np
from PIL import Image
files={f.stem:f for folder in sys.argv[1:] for f in Path(folder).glob('*.gltf')}
out=Path(__file__).resolve().parents[1]/'understory.glb'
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
for k,name in zip(['Fern_1','Bush_Common','Flower_3_Group','Grass_Wispy_Tall','DeadTree_1'],['Fern','Brush','Flowers','Tuft','Snag']):
 pos=np.concatenate([m[0] for m in source(k)])
 print(k,pos.min(0),pos.max(0),sum(len(m[3])//3 for m in source(k)))
 size=1/(pos[:,1].max()-pos[:,1].min())
 put(k,0,-pos[:,1].min()*size,0,scale=(size,)*3,color=(.45,.49,.28) if name!='Flowers' else (.83,.74,.58))
 finish(name)
g.update(asset={'version':'2.0','copyright':'Quaternius CC0, adapted for Eirdan'},buffers=[dict(byteLength=len(b))],scene=0,scenes=[dict(nodes=list(range(len(g['nodes']))))])
j=json.dumps(g).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sIIII',b'glTF',2,len(j)+len(b)+28,len(j),0x4e4f534a)+j+struct.pack('<II',len(b),0x004e4942)+b)

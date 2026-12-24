"""Find shipping lanes with clearance for the hull, terminating on different continents."""
import numpy as np
from pathlib import Path
from scipy.ndimage import label,maximum_filter
root=Path(__file__).parent
grid=np.fromfile(root/'world.bin','uint8').reshape(1024,1536,4)
h=grid[:,:,0]/3+grid[:,:,1]/768-16
c,_=label(h>0)
mains=np.argsort(np.bincount(c.ravel())[1:])[-3:]+1
ocean=label(h<=0)[0];sea=(ocean==ocean[0,0]) & (np.fromfile(root/'fresh.bin','uint8').reshape(h.shape)==0)
safe=maximum_filter((~sea).astype(int),3)==0
paths=np.fromfile(root/'paths.bin','uint8').reshape(h.shape)
options={}
for vertical in (False,True):
 C,H,W,S=[a.T if vertical else a for a in (c,h,sea,safe)]
 for row in range(10,len(C)-10):
  changes=np.where(np.diff(np.r_[False,W[row],False]))[0]
  for a,b in changes.reshape(-1,2):
   if b-a<25 or a<18 or b+18>=C.shape[1]:continue
   pair=tuple(sorted([C[row,a-1],C[row,b]]))
   if pair[0] not in mains or pair[1] not in mains or pair[0]==pair[1]:continue
   if not (S[row,a+1:b-1].all() and (C[row,a-14:a]==C[row,a-1]).all() and (C[row,b:b+14]==C[row,b]).all()):continue
   diff=max(abs(np.diff(H[row,a-14:a+1])).max(),abs(np.diff(H[row,b-1:b+14])).max())
   if diff>1.32:continue
   p=[a-1,row];q=[b,row]
   if vertical:p.reverse();q.reverse()
   options.setdefault(pair,[]).append((float(diff)*35+b-a,p,q))
lanes=[]
for k,v in options.items():
 for _,p,q in sorted(v):
  if any(np.linalg.norm(np.subtract(p,a))<45 for a,b in lanes):continue
  lanes.append((p,q));break
print(mains,[(p,len(v)) for p,v in options.items()],lanes)
assert len(lanes)>=2
for a,b in lanes:
 d=np.sign(np.subtract(b,a))
 for i in range(14):
  for x,y in [a-i*d,b+i*d]:paths[y,x]=1
np.asarray(lanes,dtype='<u2').tofile(root/'lanes.bin')
paths.tofile(root/'paths.bin')

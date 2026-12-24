"""Fresh water and walkable winter links. Run after routes.py."""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
root=Path(__file__).parent
grid=np.fromfile(root/'world.bin','uint8').reshape(1024,1536,4)
h=grid[:,:,0]/3+grid[:,:,1]/768-16
water=h<=0
labels,num=ndi.label(water)
lakes=water & (labels!=labels[0,0])
fresh=lakes.copy()
y,x=np.indices(h.shape)
rivers=[(423,338,740,0),(996,198,675,2),(765,752,991,1),(1300,357,680,3)]
for cx,lo,hi,phase in rivers:
    path=cx+24*np.sin(y*.049+phase)+6*np.sin(y*.147)+2*np.sin(.29*y)
    fresh|=(abs(x-path)<5)&(y>lo-4)&(y<hi)&water&(h>-1.9)
mask=ndi.maximum_filter(fresh,3)
mask.astype('uint8').__mul__(255).tofile(root/'fresh.bin')
paths=np.fromfile(root/'paths.bin','uint8').reshape(h.shape)
links=[]
def crossing(cx,cy,radius):
    options=[]
    for row in range(cy-radius,cy+radius+1):
        for run in ndi.find_objects(ndi.label(fresh[row])[0]):
            a,b=run[0].start,run[0].stop
            if abs((a+b)/2-cx)>radius+5 or not 3<=b-a<=36:continue
            l,r=a-7,b+7
            if l<0 or r>=1536:continue
            if min(h[row,l:a].min(),h[row,b:r+1].min())<0.03:continue
            slope=abs(np.diff(h[row,l:r+1].clip(0))).max()
            if slope>1:continue
            options.append((np.hypot((a+b)/2-cx,row-cy)+slope*4,l,r,row))
    if options:
        _,l,r,row=min(options)
        links.append((l,r,row))
        paths[row,l:r+1]=1
crossing(416,452,6)
for cx,cy in [(1000,416),(754,784),(1302,459)]:crossing(cx,cy,30)
nr=len(links)
for j in np.argsort(np.bincount(labels[lakes]))[::-1][:8]:
    yy,xx=np.where(labels==j)
    if j:crossing(int(xx.mean()),int(yy.mean()),12)
assert nr>=1 and len(links)>nr
np.asarray(links,dtype='<u2').tofile(root/'links.bin')
paths.tofile(root/'paths.bin')
print('River and lake links',nr,links)

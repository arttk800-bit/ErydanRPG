"""Bake the same land, obstacles and inland ice used at run time, after obstacles.gd."""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
root=Path(__file__).parent
d=np.fromfile(root/'world.bin','uint8').reshape(1024,1536,4)
h=d[:,:,0].astype('f')/3+d[:,:,1]/768-16
water=np.fromfile(root/'fresh.bin','uint8').reshape(h.shape)
obs=np.fromfile(root/'obstacles.bin','<f4').reshape(-1,3)
scale=4
def enlarge(a):
    rows=np.arange(4096,dtype='f')/4
    cols=np.arange(6144,dtype='f')/4
    return ndi.map_coordinates(a,np.meshgrid(rows,cols,indexing='ij'),order=1,mode='nearest')
height=enlarge(h.astype('f'))
solid=np.zeros(height.shape,'u1')
for x,y,r in obs:
    x,y,r=x*4,y*4,r*4+.64
    a,b=max(0,int(y-r)),int(y+r)+1
    c,e=max(0,int(x-r)),int(x+r)+1
    solid[a:b,c:e]|=((np.arange(a,b)[:,None]-y)**2+(np.arange(c,e)-x)**2<=r*r)
walk=(height>.11)&(height<24)&(enlarge(np.hypot(*np.gradient(h)).astype('f'))<1.55)
field=walk.astype('u1')
field[(height<=.11)&(enlarge(water)>120)]=2
field[solid!=0]=0
field[[0,-1]]=0
field[:,[0,-1]]=0
field.tofile(root/'feet.bin')
for winter in [False,True]:
    valid=field>0 if winter else field==1
    # Cover diagonal edge midpoints as well as vertices.
    cells=ndi.minimum_filter(valid,3)[::2,::2].copy()
    cells[[0,-1]]=False
    cells[:,[0,-1]]=False
    labels,n=ndi.label(cells)
    print(winter,cells.sum(),n,sorted(np.bincount(labels.ravel()))[-6:])
    labels.astype('<u2').tofile(root/('winter.bin' if winter else 'march.bin'))
    # Clockwise neighbour bits for half-unit routing, diagonals cannot cut corners.
    edges=np.zeros(cells.shape,'u1')
    for j,(dx,dy) in enumerate([(1,0),(1,1),(0,1),(-1,1),(-1,0),(-1,-1),(0,-1),(1,-1)]):
        ok=cells & np.roll(cells,(-dy,-dx),axis=(0,1))
        if dx*dy:ok &=np.roll(cells,-dy,axis=0)&np.roll(cells,-dx,axis=1)
        edges[ok]|=1<<j
    edges.tofile(root/('frozen_edges.bin' if winter else 'edges.bin'))

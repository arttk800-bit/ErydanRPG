"""Rebuild world data before importing the project. Python 3, numpy, scipy."""
import numpy as np
from scipy.ndimage import zoom, label
from pathlib import Path
rng=np.random.default_rng(59174)
root=Path(__file__).parent
H,W=1024,1536
y,x=np.indices((H,W),dtype='f')
def n(k):
    return zoom(rng.standard_normal((H//k,W//k),dtype='f'),k,order=3)
def warp():
    return sum(k*n(k)*.275 for k in (64,32,16,8,4,2))
X=x+warp();Y=y+warp()
def land(*parts):
    return np.maximum.reduce([1-np.hypot((X-a)/w,(Y-b)/h) for a,b,w,h in parts])
west=land((290,348,208,284),(440,269,192,146),(392,501,158,150),(159,460,100,103))
east=land((1070,272,335,174),(1258,386,189,208),(954,442,168,165),(833,233,128,112))
south=land((754,810,258,128),(897,752,152,105),(601,809,116,94),(1124,831,66,79))
d=np.maximum.reduce([west,east,south,land((663,460,45,79),(603,539,26,34),(1379,763,54,78),(198,825,52,92),(281,797,30,38))])
d=np.minimum(d,np.minimum.reduce([x,y,W-x,H-y])*.01-.31)
ridge=land((221,310,105,234),(354,172,140,68),(1170,285,202,99),(1304,387,93,136),(712,824,188,77),(902,751,71,41))
peak=np.maximum(0,ridge+.19*n(32))
spines=(1-np.minimum(1,abs(n(32))*.6))**2
height=np.minimum(d*31,4+d*3)+1.55*n(32)+.84*n(12+4)+.44*n(8)+.20*n(4)+.094*n(2)+peak*(18+22*spines+5*n(8))
# River valleys with low-gradient tidal channels
for cx,ystart,yend,phase in [(423,338,740,0),(996,198,675,2),(765,752,991,1),(1300,357,680,3)]:
    path=cx+24*np.sin(y*.049+phase)+6*np.sin(y*.147)+2*np.sin(.29*y)+.27*n(2)
    dist=np.hypot(x-path,np.maximum(0,np.maximum(ystart-y,y-yend)))
    height=np.minimum(height,(dist-2.55)*.32+.14*n(4)+np.maximum(0,dist-7)*.21)
height=np.minimum(height,np.maximum(abs(y-637-27*np.cos((x-497)*.012)+6*n(16))-15,abs(x-936)-327)*.5)
wet=np.clip(.53+.22*n(128)+.09*n(32)+.04*n(8)-.46*np.clip((y-620)/105,0,1)+.32*np.clip((750-x)/125,0,1)*np.clip((y-620)/105,0,1),0,1)
import json
# Blend neighboring regional climates over irregular boundaries.
weight=np.zeros_like(x); rain=np.zeros_like(x); trees=np.zeros_like(x)
for name,cx,cy,moist,density in json.loads((root/"regions.json").read_text()):
    w=np.exp(-((X-cx)**2+(Y-cy)**2)/18200)
    weight+=w;rain+=moist*w;trees+=density*w
wet=np.clip(wet+rain/weight.clip(.000001),0,1)
forest=np.clip((.46*n(32)+.32*n(8)+.16*n(2)+wet*1.1-.27+trees/weight.clip(.000001)),0,1)
# Fold only the uplands. Preserve all drainage, beaches and lowland roads.
from scipy.ndimage import gaussian_filter
alpine=np.clip((height-17)/15,0,1)
folds=np.abs(n(8)*.62+n(4)*.26+n(2)*.12)
height+=alpine*(4.4-5.3*np.minimum(1.6,folds)+.26*(height-25))
height=height*(1-.38*alpine)+gaussian_filter(height,.94)*.38*alpine
q=np.clip((height+16)*768,0,65535).astype('uint16')
np.stack([q>>8,q&255,forest*255,wet*255],axis=2).astype('uint8').tofile(root/'world.bin')
rng.integers(0,256,(256,256),dtype='uint8').tofile(root/'grain.bin')
mask,c=label(height>0)
print('Largest land masses',sorted(np.bincount(mask.ravel())[1:],reverse=True)[:8])
sea,_=label(height<=0)
assert len([a for a in np.bincount(mask.ravel())[1:] if a>65000])==3
print('Ocean connected to outer sea',round((sea==sea[0,0]).sum()/(height<=0).sum(),4))

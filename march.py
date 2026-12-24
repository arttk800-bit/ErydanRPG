"""Conservative 3-unit land grid. Adjacent passable squares share dry edges."""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
root=Path(__file__).parent
d=np.fromfile(root/'world.bin','uint8').reshape(1024,1536,4)
h=d[:,:,0]/3+d[:,:,1]/768-16
good=(ndi.minimum_filter(h,5)>.12)&(ndi.maximum_filter(h,5)<22)&(ndi.maximum_filter(np.hypot(*np.gradient(h)),5)<1.42)
a=good[::3,::3].copy()
a[[0,-1]]=False
a[:,[0,-1]]=False
regions,n=ndi.label(a)
print(a.shape,a.sum(),n)
regions.astype('<u2').tofile(root/'march.bin')

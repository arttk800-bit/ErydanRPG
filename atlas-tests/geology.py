"""Generate elevation samples (not an image) and a seamless noise field for the terrain shaders."""
import numpy as np
from scipy.ndimage import map_coordinates,gaussian_filter
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'atlas'
rng=np.random.default_rng(12899)
z,x=np.mgrid[-256:257,-256:257].astype(float)
def field(x,z,size):
    return map_coordinates(rng.normal(size=(128,128)),[z/size,x/size],order=3,mode='grid-wrap')
def step(a,b,t):
    v=np.clip((t-a)/(b-a),0,1)
    return v*v*(3-2*v)
def hill(x,z,X,Z,rx,rz,a=0):
    c,s=np.cos(a),np.sin(a)
    return np.exp(-(((x-X)*c+(z-Z)*s)**2/rx**2+((x-X)*s-(z-Z)*c)**2/rz**2))
warp=field(x,z,36)*7+field(x,z,10)*1.6
u=x+warp
v=z+field(x,z,34)*7+field(x,z,12)*1.6
ridge=np.zeros_like(x)
for X,Z,A,B,h,theta in [
 (-105,-132,126,37,43,-.46),(28,-175,97,53,52,.16),(125,-126,124,39,42,.53),
 (110,-36,45,95,28,.53),(-130,-25,92,29,30,-.60),(-107,85,87,42,29,.46),
 (143,79,80,40,33,-.57),(-44,-95,52,30,30,.4),(-184,104,57,32,14,1.4),
 (-45,163,32,16,15,.24),(99,184,22,47,19,.7)]:
    ridge+=h*hill(u,v,X,Z,A,B,theta)
f=0
for scale,amp in [(45,.31),(23,.19),(11,.115),(5,.064),(2.5,.033),(1.2,.014)]:
    f+=amp*(.67-np.abs(field(u*.28+x*.72,v*.28+z*.72,scale)))
high=ridge*(.94+f)
low=5+field(x,z,44)*2.3+field(x,z,13)*.99+field(x,z,5)*.37+field(x,z,2)*.13
coast=np.sqrt((u/233)**2+((v+26)/213)**2)
coast+=field(x,z,27)*.036+field(x,z,8)*.015
land=low+high
land=land*step(1.115,.87,coast)-step(.894,1.1,coast)*14
# Steep glacial basin, two channels, and a drowned estuary to the south.
river=9+np.sin(z*.042)*19+np.sin(z*.102+1.6)*6+np.sin(z*.16)*1.8
w=3.0+step(45,180,z)*7+field(x,z,36)*.65
cut=np.abs(x-river)-w
cut=np.minimum(cut, (np.sqrt(((u+3)/38)**2+((v+67)/29)**2)-1)*30)
cut=np.minimum(cut,(np.sqrt(((u-13)/17)**2+((v-69)/22)**2)-1)*16)
cut=np.maximum(cut,-z-85)
delta=np.abs(x-(-7+13*np.sin(z*.064)+.33*(z-120)))-3.4
cut=np.minimum(cut,np.maximum(82-z,delta))
cut+=field(x,z,5)*.83+field(x,z,1.7)*.30
bed=-1.85+1.85*step(-3,0,cut)+np.maximum(cut,0)*.235
bank=cut+step(1,18,cut)*(field(x,z,16)*4.8+field(x,z,4)*2+field(x,z,1.3)*.51)
land=np.minimum(land,bed+step(1,32,bank)*np.maximum(land,0))
land+=step(1,11,cut)*step(1,4,land)*(.52*field(x,z,3.8)+.22*field(x,z,1.65))
land+=step(1,10,cut)*(hill(u,v,-15,-24,14,9)*8+hill(u,v,33,-11,11,15)*9)

for X,Z,rx,rz,h in [(-44,204,12,8,7),(151,157,15,21,11),(-129,174,17,14,6),(52,199,8,11,8),(-178,146,11,18,8)]:
    land=np.maximum(land,(h+5)*hill(u,v,X,Z,rx,rz)-5+field(x,z,4)*.45)
land=land*step(256,233,np.maximum(abs(x),abs(z)))-8*step(233,256,np.maximum(abs(x),abs(z)))
land=np.where(land>24,24+(land-24)*.67,land)
land=gaussian_filter(land,.48)
print(land.min(),land.max(),np.mean(land>0))
np.round(land*256).astype('<i2').tofile(out/'relief.bin')
# Sampling LUT. Four noise bands shared by water, rock and cloud shading.
def layer(n):
    a=map_coordinates(rng.standard_normal((n,n)),np.indices((256,256))*n/256,mode='grid-wrap')
    return np.clip(a*51+128,0,255).astype('u1')
np.stack([layer(n) for n in (8,32,83,256)],axis=2).tofile(out/'noise.bin')

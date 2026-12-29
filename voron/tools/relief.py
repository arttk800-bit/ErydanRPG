"""Quarter-metre grid. R16F encodes displacement in world units."""
import numpy as np
from pathlib import Path
z,x=np.mgrid[-52:76:.25,-16:368:.25]
def ease(a,b,x):
 t=np.clip((x-a)/(b-a),0,1)
 return t*t*(3-2*t)
d=z-23-ease(8,45,x)*(6*np.sin(x*.057)+3*np.sin(x*.139))
r=abs(d)
h=2.45*np.sin((x-40)*.066)+1.2*np.sin(x*.115)+1.35*np.cos(x*.033)
h+=.085*np.sin(x*.51)+.05*np.sin(.91*x)
def knoll(a,b,w,l):
 return np.exp(-((x-a)/w)**2-((z-b)/l)**2)
banks=1.1+.85*np.sin(x*.17+z*.15)+.43*np.sin(z*.61-x*.11)+.23*np.sin(z*1.41+x*.51)
for a,b,w,l,k in [(62,12,16,10,4),(92,38,19,10,6),(117,10,15,12,5),(160,40,24,14,7),(187,4,16,11,6),(210,32,14,12,5),(242,16,13,9,4),(265,44,17,13,6),(299,12,13,9,4)]:
 banks+=knoll(a,b,w,l)*k
h+=banks*ease(2,12,r)-.29*np.exp(-((r-2.27)/.57)**2)-.075*np.exp(-((r-.76)/.25)**2)
h*=ease(33,62,x)*(1-ease(305,348,x))*ease(-48,-24,z)*(1-ease(52,72,z))*ease(10,26,np.hypot(x-284,z-23))
print(h.min(),h.max())
(Path(__file__).resolve().parents[1]/'relief.bin').write_bytes((h*.01).astype('<f2').tobytes())

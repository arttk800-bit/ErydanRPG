import numpy as np,random,struct
from math import *
from random import choice,uniform
random.seed(18)
from pathlib import Path
F=open(Path(__file__).resolve().parent.parent/'smiths.bin','wb')
V=np.array;vs=[];idx=[]
oak='583523';trim='845333';dark='35231e';iron='37373b';gold='c69349';ash='746757';lime='d3b986';glass='332927'
stone='746860 877b6c 827668 665e5a 847367 908478'.split()
boards='895330 885635 72412b 87542c 71462a 85542e'.split()
def face(a,b,c,d,col):
 n=np.cross(b-a,c-a);n/=np.linalg.norm(n)
 k=len(vs);idx.extend((k,k+2,k+1,k,k+3,k+2))
 rgb=(V(list(bytes.fromhex(col[:6])))/255)**2.2
 for v in (a,b,c,d):vs.append([*v,*n,*rgb])
def box(x,y,z,w,h,d,col,ax=0,az=0,ay=0):
 a,b,c=cos(ax),cos(az),cos(ay);u,v,t=sin(ax),sin(az),sin(ay)
 M=V([[c,0,t],[0,1,0],[-t,0,c]])@V([[b,-v,0],[v,b,0],[0,0,1]])@V([[1,0,0],[0,a,-u],[0,u,a]])
 A,B,C=M.T*V([[w/2],[h/2],[d/2]])
 p=V([x,y,z])
 for i,j,k in [(A,B,C),(B,C,A),(C,A,B)]:
  for s in [-1,1]:
   q=p+i*s
   face(q-j-k*s,q+j-k*s,q+j+k*s,q-j+k*s,col)
def end():
 F.write(struct.pack('<II',len(vs),len(idx)));F.write(np.float32(vs).tobytes());F.write(np.int32(idx).tobytes());vs.clear();idx.clear()
def beam(x,y,X,Y,z,b=.14,col=dark):
 box((x+X)/2,(y+Y)/2,z,hypot(X-x,Y-y),b,b,col,az=atan2(Y-y,X-x))
def masonry(x,y,z,w,h,n,m,d=.31,colors=stone):
 box(x,y+h/2,z,w-.03,h-.03,d*.77,'52463f')
 for j in range(m):
  step=w/n
  for i in range(n+j%2):
   lo=max(-w/2,(i-.5*(j%2))*step-w/2);hi=min(w/2,lo+step*(.5 if j%2 and not i else 1))
   box(x+(lo+hi)/2,y+(j+.5)*h/m,z,hi-lo-.016,h/m-.016,d+uniform(-.024,.024),choice(colors))
def window(x,y,z,w=1.03,h=1.19):
 box(x,y,z,w,h,.08,glass)
 for i in [-1,1]:
  box(x+i*w*.53,y,z+.04,.088,h+.12,.13,trim)
  box(x,y+i*h*.53,z+.05,w+.26,.11,.18,oak)
 for i in range(4):
  for j in range(3):
   box(x+(i-1.5)*w*.236,y+(j-1)*h*.315,z+.047,w*.195,h*.27,.026,choice(['c58942','b46a32','dfab54','68432e']))
 for i in [-1,1]:
  box(x+i*w*.76,y,z+.01,w*.37,h,.08,'3f5148')
  for t in [-1,1]:box(x+i*w*.76,y+t*h*.34,z+.07,w*.4,.06,.05,iron)
def arch(x,y,r,z):
 for j in range(13):
  a=pi*(j+.5)/13
  box(x+r*cos(a),y+r*sin(a),z,.28,r*.236,.33,choice(stone) if j!=6 else 'b9a685',az=a)
def sign(x,y,z):
 box(x,y,z+.23,.11,.12,1.17,oak)
 for s in [-1,1]:box(x+s*.32,y-.21,z+.67,.031,.43,.039,iron)
 box(x,y-.56,z+.67,1.04,.65,.08,dark)
 box(x,y-.56,z+.72,.93,.54,.04,'273936')
 for i in [-1,1]:box(x,y-.56+i*.232,z+.75,.88,.024,.016,gold)
 for dy,w in [(0,.58),(-.072,.37),(-.14,.21),(-.21,.43)]:
  box(x,y-.46+dy,z+.76,w,.078,.022,'edbe6c')
 beam(x-.38,y-.43,x-.24,y-.516,z+.758,.054,'edbe6c')
def chimney(h):
 for y in range(2,int(h*3)):
  box(-1,y/3+.15,-2.25,.924 if y%2 else .94,.328,.94,choice(stone))
 for w,t in [(1.15,h+.03),(1.,h+.16),(1.22,h+.31)]:box(-1,t,-2.25,w,.14,w,ash)
 box(-1,h+.385,-2.25,.77,.023,.77,'211c1b')
# Permanently visible interior with a forge hood, benches and storage.
for k in range(4):
 masonry(0,-1.2,2.81,7.99,1.15,11,4,.32)
 box(0,-.66,0,7.985,1.15,5.77,ash)
 for i in range(10):
  for j in range(9):box(-3.6+i*.8,-.056,(j-4)*.66,.796,.103,.654,choice(stone if k==1 else ['80654c','765e49','846c53','79634f']))
 for s in [-1,1]:
  box(s*3.84,.21,0,.31,.46,6,ash)
  box(s*2.63,.19,2.85,2.65,.39,.25,oak if k!=1 else ash)
 masonry(0,0,-2.86,7.98,1.48,12,5,.24)
 for side in [-1,1]:masonry(-1+side*.55,.45,-2.26,.29,1.11,1,4,.83)
 for i in range(5):box(-1,1.58+i*.135,-2.29,1.58-i*.137,.139,1.02-i*.08,choice(stone))
 box(-1,1.54,-1.73,1.62,.1,.11,iron)
 # stock bin to left and three shelves on right
 for X in [-2.92,2.92]:
  for s in [-1,1]:
   for t in [-1,1]:box(X+s*.69,.79,-2.16+t*.31,.09,1.58,.092,oak)
  for y in [.17,.71,1.29]:box(X,y,-2.16,1.53,.075,.76,choice(boards))
  beam(X-.64,.27,X+.63,1.31,-2.51)
 for i in range(5):
  for j in range(2):box(-2.91,.82+j*.14,-2.42+i*.13,1.02,.117,.115,choice(['545454','49413d','39383a']))
 for i in range(7):box(-3.44+i*.17,.345,-2.2,.144,.27,.52,choice(boards))
 for i in range(4):
  box(2.5+i*.25,1.43,-2.13,.043,.24,.48,iron)
  box(2.5+i*.25,1.44,-1.84,.075,.074,.27,trim)
 # wall tool hooks
 for i in range(5):
  box(.62+.21*i,1.19,-2.62,.041,.54,.055,trim)
  box(.62+.21*i,1.43,-2.62,.145,.083,.097,iron)
 end()
 # Quaternius facade and roof attach to these timber frames.
 chimney([5.45,6.68,9.33,4.89][k])
 sign(-1.97,2.48 if k==3 else 2.75,3.06)
 if k==2:box(0,3.01,3.31,4.19,.16,.91,oak)
 if k!=3:
  box(0,2.94,2.9,7.89,.26,.3,oak)
  if k==1:
   arch(0,1.52,1.34,3.04)
  for side in [-1,1]:
   beam(side*1.28,2.21,side*.68,2.91,2.89)
 if k==3:
  for i in range(9):
   x=(i-4)*.976
   box(x,3.51,.24,.105,.11,6.78,oak,ax=.235)
   for z in [-2.7,2.97]:box(x,3.59-z*.239,z,.052,.021,.052,iron,ax=.235)
  for z in [-2.98,3.47]:
   box(0,3.32-z*.239,z,7.98,.245,.125,trim)
  for z in [-2.8,.05,2.86]:
   h=3.27-.236*z
   box(0,h-.11,z,7.9,.22,.2,oak)
   for side in [-1,1]:
    if abs(z)<1:box(3.8*side,h/2,z,.23,h,.23,oak)
    beam(3.8*side,h-.94,2.94*side,h-.1,z,.17,oak)
 for s in [-1,1]:
  for z in [-2.82,2.85]:
   for x in ([3.8,1.27] if k!=3 else [3.8]):
    h=3.18 if k!=3 else (3.97 if z<0 else 2.62)
    box(x*s,h/2,z,.24,h,.26,oak)
    for y in [.39,2.3]:box(x*s,y,z,.257,.097,.28,iron)
 # Wrought iron lanterns, wall ties and front corner corbels
 for side in [-1,1]:
  x=side*(1.35 if k!=3 else 3.79)
  box(x,2.08,3.11,.075,.073,.49,iron)
  box(x,1.89,3.26,.027,.33,.026,iron)
  box(x,1.65,3.26,.178,.315,.177,'ffb635')
  for h in [1.47,1.83]:box(x,h,3.26,.265,.064,.25,iron)
  for a in [-1,1]:
   for b in [-1,1]:box(x+.092*a,1.65,3.26+.093*b,.026,.33,.026,dark)
  if k==2:
   for t in [1.55,2.58,3.63]:
    box(side*t,2.88,3.18,.16,.16,.65,oak)
    box(side*t,2.66,3.18,.135,.13,.57,oak,ax=-.85)
  if k==0:
   for a in range(4):
    box(side*3.78,.6+.64*a,2.98,.375,.072,.39,iron)
    box(side*3.78,.6+.64*a,3.185,.086,.071,.035,gold)
 end()
F.close()

"""Plan closed patrol paths on the quantized game terrain before baking vegetation."""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
import heapq, math,json,random
root=Path(__file__).parent
random.seed(102)
data=np.fromfile(root/'world.bin','uint8').reshape(1024,1536,4)
h=data[:,:,0]/3+data[:,:,1]/768-16
slope=np.hypot(*np.gradient(h))
valid=(ndi.minimum_filter(h,3)>.13)&(slope<1.38)&(h<22)
cost=1+1.6*slope+data[:,:,2]/185
def closest(x,y):
    x,y=int(x),int(y)
    ys,xs=np.where(valid[max(y-36,0):y+37,max(x-36,0):x+37])
    if len(xs)==0:return None
    xs+=max(0,x-36);ys+=max(0,y-36)
    i=np.argmin((xs-x)**2+(ys-y)**2)
    return int(xs[i]),int(ys[i])
def route(a,b,seen):
    heap=[(0,0,a)]
    dist={a:0};back={}
    while heap and len(dist)<8500:
        _,score,p=heapq.heappop(heap)
        if p==b:
            line=[]
            while p!=a:
                line.append(p);p=back[p]
            return line[::-1]
        if score>dist[p]:continue
        x,y=p
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,1),(1,-1),(-1,-1)]:
            q=(x+dx,y+dy)
            if not valid[y+dy,x+dx]:continue
            rise=abs(h[y,x]-h[y+dy,x+dx])
            if rise>1.3:continue
            value=score+(1.414 if dx*dy else 1)*(cost[y+dy,x+dx]+3*rise+(6 if q in seen else 0))
            if value<dist.get(q,1e8):
                dist[q]=value;back[q]=p
                heapq.heappush(heap,(value+1.45*math.dist(q,b),value,q))
    return []
def loop(points):
    pts=[closest(*q) for q in points]
    if None in pts:return []
    out=[pts[0]]
    for a,b in zip(pts,pts[1:]+pts[:1]):
        leg=route(a,b,set(out))
        if not leg:return []
        out.extend(leg)
    return out
paths=[]
for pts in [[(419,455),(435,445),(444,458),(407,478),(406,464)],[(414,449),(432,438),(423,427),(388,449),(392,458)]]:
    line=loop(pts)
    assert line
    print(line[:5],line[-6:])
    paths.append(line)
for _,cx,cy,*_ in json.loads((root/'regions.json').read_text()):
    count=0
    for attempt in range(35):
        x=cx+random.randint(-72,72);y=cy+random.randint(-64,64)
        if not (45<x<1490 and 45<y<980):continue
        line=loop([(x,y),(x+18,y-16),(x+30,y+14),(x-7,y+24)])
        if len(line)>56:
            paths.append(line);count+=1
        if count==4:break
    print(cx,cy,count,flush=True)
mask=np.zeros(h.shape,dtype='uint8')
for line in paths:
    for x,y in line:mask[y,x]=1
mask.tofile(root/'paths.bin')
with (root/'routes.bin').open('wb') as f:
    for line in paths:
        f.write(len(line).to_bytes(4,'little'))
        f.write(np.asarray(line,dtype='<u2').tobytes())
print('Total',len(paths))

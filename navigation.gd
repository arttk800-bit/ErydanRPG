extends RefCounted
# Ground at 4 samples per unit. 0 = obstacle or sea, 1 = land, 2 = freshwater.
const W=3072
const STEP=[1,3073,3072,3071,-1,-3073,-3072,-3071]
var cells=FileAccess.get_file_as_bytes("res://feet.bin")
var terrain
var regions:PackedByteArray
var edges:PackedByteArray
var frozen=false
func _init():load_season(false)
func load_season(icy):
 frozen=icy
 regions=FileAccess.get_file_as_bytes("res://winter.bin" if icy else "res://march.bin")
 edges=FileAccess.get_file_as_bytes("res://frozen_edges.bin" if icy else "res://edges.bin")
func kind(p):
 if p.x<.2 or p.y<.2 or p.x>=1535 or p.y>=1023:return 0
 return cells[roundi(p.y*4.)*6144+roundi(p.x*4.)]
func dry(p):
 var k=kind(p)
 return k==1 or (k==2 and frozen)
func clear_segment(a,b):
 var n=maxi(1,ceili(a.distance_to(b)*9.))
 for i in range(1,n+1):
  if not dry(a.lerp(b,float(i)/n)):return false
 return true
func point(id):return Vector2(id%W,id/W)*.5
func anchor(p,required=0):
 var center=Vector2i((p*2.).round())
 var choice=-1
 var best=4.
 for r in 9:
  if best<r*.5-.36:break
  for y in range(center.y-r,center.y+r+1):
   if y<=0 or y>=2047:continue
   for x in range(center.x-r,center.x+r+1):
    if x<=0 or x>=3071 or (abs(x-center.x)!=r and abs(y-center.y)!=r):continue
    var i=y*W+x
    var reg=regions.decode_u16(2*i)
    if reg==0 or (required and required!=reg) or edges[i]==0:continue
    var dest=point(i)
    var dist=p.distance_to(dest)
    if dist<best and clear_segment(p,dest):
     best=dist
     choice=i
 return choice
# Weighted A* with integer priority buckets. Only visited cells use scratch memory.
func search(start,end,limit):
 var ex=end%W
 var ey=end/W
 var scores={start:0}
 var parent={}
 var buckets={0:[start]}
 var closed={}
 var low=0
 var high=0
 while low<=high and closed.size()<limit:
  if not buckets.has(low):
   low+=1
   continue
  var q=buckets[low]
  var at=q.pop_back()
  if q.is_empty():buckets.erase(low)
  if at==end:
   var out=PackedVector2Array()
   while at!=start:
    out.append(point(at))
    at=parent[at]
   out.append(point(start))
   out.reverse()
   return out
  if closed.has(at):continue
  closed[at]=true
  var bits=edges[at]
  var base=scores[at]
  for d in 8:
   if not (bits & (1<<d)):continue
   var nxt=at+STEP[d]
   if closed.has(nxt):continue
   var g=base+(14 if d%2 else 10)
   if g>=scores.get(nxt,2147483647):continue
   var dx=absi(nxt%W-ex)
   var dy=absi(nxt/W-ey)
   var priority=g+14*maxi(dx,dy)+6*mini(dx,dy)
   scores[nxt]=g
   parent[nxt]=at
   if not buckets.has(priority):buckets[priority]=[]
   buckets[priority].append(nxt)
   low=mini(low,priority)
   high=maxi(high,priority)
 return PackedVector2Array()
func plan(a,b,limit=220000):
 var route=PackedVector2Array()
 if not dry(a) or not dry(b) or a.distance_to(b)<.04:return route
 if clear_segment(a,b):return PackedVector2Array([a,b])
 var start=anchor(a)
 if start<0:return route
 var end=anchor(b,regions.decode_u16(2*start))
 if end<0:return route
 var points=search(start,end,limit)
 if points.is_empty():return route
 points.append(b)
 route.append(a)
 var i=0
 while i<points.size():
  if route[-1].distance_squared_to(points[i])<.000001:
   i+=1
   continue
  var j=mini(i+20,points.size()-1)
  while j>=i and not clear_segment(route[-1],points[j]):
   j-=maxi(1,(j-i)/3)
  if j<i:return PackedVector2Array()
  route.append(points[j])
  i=j+1
 return route

# Escape narrow pockets that are too small for half-unit routing nodes.
func escape(a,b):
 var start=roundi(a.y*4.)*6144+roundi(a.x*4.)
 var queue=[start]
 var prev={}
 prev[start]=-1
 var i=0
 while i<queue.size() and i<180:
  var at=queue[i]
  i+=1
  var pt=Vector2(at%6144,at/6144)*.25
  if i%7==0 and clear_segment(pt,b):
   var result=PackedVector2Array([b])
   while at!=start:
    result.append(Vector2(at%6144,at/6144)*.25)
    at=prev[at]
   result.reverse()
   return result
  for offset in [1,-1,6144,-6144]:
   var idx=at+offset
   if prev.has(idx) or not (cells[idx]==1 or (frozen and cells[idx]==2)):continue
   prev[idx]=at
   queue.append(idx)
 return PackedVector2Array()

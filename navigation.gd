extends RefCounted
const W=512
const H=342
var regions=FileAccess.get_file_as_bytes("res://march.bin")
var graph:AStarGrid2D
var terrain
func region(q):
 if q.x<0 or q.y<0 or q.x>=W or q.y>=H:return 0
 return regions.decode_u16(2*(q.y*W+q.x))
func prepare():
 if graph!=null:return
 graph=AStarGrid2D.new()
 graph.region=Rect2i(0,0,W,H)
 graph.cell_size=Vector2(3,3)
 graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 graph.jumping_enabled=true
 graph.update()
 graph.fill_solid_region(graph.region)
 for y in H:
  var left=-1
  for x in W:
   if region(Vector2i(x,y))!=0:
    if left<0:left=x
   elif left>=0:
    graph.fill_solid_region(Rect2i(left,y,x-left,1),false)
    left=-1
func dry(p):
 if p.x<0 or p.x>=1535 or p.y<0 or p.y>=1023:return false
 var h=terrain.height(p)
 return h>.125 and h<22.
func clear_segment(a,b):
 var n=maxi(1,ceili(a.distance_to(b)*3))
 var h=terrain.height(a)
 for i in range(1,n+1):
  var p=a.lerp(b,float(i)/n)
  var next=terrain.height(p)
  if next<.125 or next>=22. or absf(next-h)>.49:return false
  h=next
 return true
func anchor(p,required=0):
 var center=Vector2i((p/3.).round())
 var choice=Vector2i(-1,-1)
 var best=11.
 for y in range(-4,5):
  for x in range(-4,5):
   var q=center+Vector2i(x,y)
   var id=region(q)
   if id==0 or (required and required!=id):continue
   var dest=Vector2(q)*3
   var dist=p.distance_to(dest)
   if dist<best and clear_segment(p,dest):
    best=dist
    choice=q
 return choice
func plan(a,b):
 var route=PackedVector2Array()
 if not dry(b) or a.distance_to(b)<.08:return route
 if a.distance_to(b)<40. and clear_segment(a,b):return PackedVector2Array([a,b])
 var start=anchor(a)
 if start.x<0:return route
 var end=anchor(b,region(start))
 if end.x<0:return route
 prepare()
 var points=graph.get_point_path(start,end)
 if points.is_empty():return route
 route.append(a)
 for p in points:
  if p.distance_to(route[-1])>.001:route.append(p)
 if b.distance_to(route[-1])>.001:route.append(b)
 return route

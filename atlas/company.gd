extends "res://settlement.gd"

const GATES=[Vector2(-11,10),Vector2(34,17)]
const SPEED=[1,3,6]
var grid=AStarGrid2D.new()
var land
var point=GATES[0]
var path=PackedVector2Array()
var index=0
var paused=true
var pace=0
var visiting=-1
var facing=0.
var marker
var stride=0.
var formation=0
var slots=[]
var message=""
var timer=0.

func on_bridge(p):
 return p.x>=17 and p.x<=26 and absf(p.y-11.)<=.85

func at(p):
 var h=land.altitude(p.x,p.y)
 return Vector3(p.x,maxf(.94,h) if on_bridge(p) else h,p.y)

func setup(world):
 land=world
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=1.
 start()
 for k in 37:
  box(17.+k*.25,.85,11,.245,.18,1.82,"905e39" if k%3 else "765036")
 for side in [-1,1]:
  box(21.5,1.29,11+.85*side,9.12,.08,.08,WOOD)
  for k in 7:box(17+k*1.5,.04,11+side*.85,.14,2.62,.14,WOOD)
 finish(self)
 for i in 5:
  walker(i)
  slots.append(Vector2.ZERO)
 start()
 box(0,.84,0,.043,1.68,.043,WOOD)
 box(.33,1.47,0,.65,.41,.035,"123e58")
 box(.18,1.47,0,.064,.42,.045,"e8b365")
 box(.33,1.47,0,.66,.058,.045,"e8b365")
 marker=finish(self)
 grid.region=Rect2i(-222,-220,445,442)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 for z in range(-220,222):
  for x in range(-222,223):
   var id=Vector2i(x,z)
   var n=(z+256)*513+x+256
   var h=land.height[n]
   var slope=land.normals[n].y
   if z==11 and x>=17 and x<=26:continue
   if h<.27 or slope<.665 or h>45 or (abs(x+11)<=10 and abs(z+2)<=10) or (abs(x-34)<=6 and abs(z-24)<=6):
    grid.set_point_solid(id)
   else:grid.set_point_weight_scale(id,1.+(1.-slope)*5.+maxf(0,h-10.)*.05)
 pose(0)

func near_gate(i):
 return point.distance_to(GATES[i])<.6

func available(id):
 return grid.is_in_boundsv(id) and not grid.is_point_solid(id)

func alert(s):
 message=s
 timer=2.6

func order(dest,site=-1):
 var id=Vector2i(dest.round())
 if not available(id):
  alert("Здесь пройти нельзя")
  return false
 var start_id=Vector2i(point.round())
 var route=grid.get_point_path(start_id,id)
 if route.is_empty():
  alert("Нет пути по суше")
  return false
 path=route
 index=0
 visiting=site
 paused=false
 timer=0
 return true

func halt():
 path.clear()
 index=0
 visiting=-1
 paused=true

func march(dt):
 timer=maxf(0,timer-dt)
 if paused:return -1
 var remaining=dt*2.*SPEED[pace]
 while index<path.size() and remaining>0.:
  var target=path[index]
  var delta=target-point
  if delta.length()>.0001:
   facing=lerp_angle(facing,atan2(delta.x,delta.y),minf(1,dt*11))
   var cost=maxf(1,grid.get_point_weight_scale(Vector2i(target)))
   var moved=minf(delta.length(),remaining/cost)
   point=point.move_toward(target,moved)
   remaining-=moved*cost
   stride+=moved*8
  if point.distance_to(target)<.0001:
   point=target
   index+=1
 pose(dt)
 if index>=path.size():
  var arrival=visiting
  halt()
  pose(0)
  alert("Прибыли")
  return arrival
 return -1

func pose(dt):
 var narrow=absf(point.y-11)<2. and point.x>15 and point.x<28
 for i in people.size():
  var man=people[i]
  var target=Vector2([0,-.49,.49,-.49,.49][i],[0,-.5,-.5,-1.,-1.][i])
  if formation==1:target=Vector2([0,-1,1,-2,2][i]*.46,0)
  if formation==2:target=Vector2(0,-i*.45)
  if narrow:target=Vector2(0,-i*.37)
  slots[i]=slots[i].lerp(target,1.-exp(-dt*12.)) if dt>0 else target
  var offset=slots[i].rotated(-facing)
  if narrow:offset.y=clampf(offset.y,-.57,.57)
  var p=point+offset
  if near_gate(1) and p.y>17.4:p.y=17.4
  if near_gate(0) and p.y<9.5:p.y=9.5
  for k in 4:
   if on_bridge(p) or land.altitude(p.x,p.y)>.12:break
   p=p.lerp(point,.5)
  var body=man[0]
  body.position=at(p)+Vector3.UP*.025
  body.rotation.y=facing
  for k in 4:man[1][k].rotation.x=sin(stride+i)*.57*(1 if k in [0,3] else -1) if dt>0 else 0.
 marker.position=at(point)

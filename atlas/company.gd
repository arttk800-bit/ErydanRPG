extends "res://settlement.gd"

signal tracked(a,b)
const GATES=[Vector2(-11,10),Vector2(36,17)]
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
 surface_mat=land.craft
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
 surface_mat=null
 for i in 5:
  walker(i)
  slots.append(Vector2.ZERO)
 start()
 box(0,.84,0,.043,1.68,.043,WOOD)
 box(.24,1.47,0,.46,.31,.022,"193f4a")
 box(.24,1.47,0,.142,.142,.03,"dab05e",.785)
 box(.24,1.47,0,.079,.079,.035,"193f4a",.785)
 box(.46,1.47,0,.023,.31,.032,"dab05e")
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
   if h<.27 or slope<.665 or h>45 or land.trenches.has(id):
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
 if paused:
  if not settled:pose(dt)
  else:
   for man in people:animate(man,0.,0.,dt)
  return -1
 var remaining=dt*2.*SPEED[pace]
 while index<path.size() and remaining>0.:
  var target=path[index]
  var delta=target-point
  if delta.length()>.0001:
   facing=lerp_angle(facing,atan2(delta.x,delta.y),minf(1,dt*11))
   var cost=maxf(1,grid.get_point_weight_scale(Vector2i(target)))
   var moved=minf(delta.length(),remaining/cost)
   var last=point
   if history.is_empty() or history.back().distance_to(point)>.068:
    history.append(point)
    if history.size()>48:history.pop_front()
   point=point.move_toward(target,moved)
   if moved>0:tracked.emit(last,point)
   remaining-=moved*cost
   stride+=moved*8
  if point.distance_to(target)<.0001:
   point=target
   index+=1
 pose(dt)
 if index>=path.size():
  var arrival=visiting
  halt()
  settled=false
  alert("Прибыли")
  return arrival
 return -1

# The rear ranks follow the recent route, including the leader's corners.
var history=[]
var last_pose=[]
var phase=[]
var settled=true

func trail(back):
 var from=point
 for i in range(history.size()-1,-1,-1):
  var d=from.distance_to(history[i])
  if d>=back and d>.0001:return from.lerp(history[i],back/d)
  back-=d
  from=history[i]
 return from-Vector2(sin(facing),cos(facing))*back

func safe(p):
 return available(Vector2i(p.round())) and (on_bridge(p) or land.altitude(p.x,p.y)>.11)

func pose(dt):
 var tight=absf(point.y-11)<2. and point.x>15 and point.x<29
 var normal=Vector2(cos(facing),-sin(facing))
 for side in [-1.,1.]:
  if not safe(point+normal*side):tight=true
 var init=last_pose.is_empty() or (dt==0 and point.distance_to(last_pose[0])>1.)
 if init:
  history.clear()
  last_pose.clear()
  phase.clear()
 settled=true
 for i in people.size():
  var man=people[i]
  var rank=int((i+1)/2)
  var back=rank*.53
  var wing=[0.,-.48,.48,-.94,.94][i]
  if formation==1:back=rank*.09
  if formation==2 or tight:
   back=i*.445
   wing=0.
  var center=trail(back)
  var tangent=(center-trail(back+.24)).normalized()
  var target=center+Vector2(tangent.y,-tangent.x)*wing
  if not safe(target):target=center
  if not safe(target):target=point
  if i and not init:
   for j in i:
    var away=target-last_pose[j]
    if away.length()<.255:
     var alternate=last_pose[j]+(away.normalized() if away.length()>.01 else normal*(-1 if i%2 else 1))*.26
     if safe(alternate):target=alternate
  if init:
   last_pose.append(target)
   phase.append(i*.76)
  var prev=last_pose[i]
  var step=target if i==0 or init else prev.move_toward(target,dt*(2.45*SPEED[pace]+minf(1.7,prev.distance_to(target)*2.)))
  if i and not safe(step):
   step=prev.move_toward(center,dt*2.7*SPEED[pace])
   if not safe(step):
    step=prev
    # Search a short detour around a corner instead of freezing a rear rank.
    var a=Vector2i(prev.round())
    var b=Vector2i(point.round())
    if available(a) and available(b) and prev.distance_to(point)>1.3:
     var detour=grid.get_point_path(a,b)
     if detour.size()>1:step=prev.move_toward(detour[1],dt*2.7*SPEED[pace])
  if step.distance_to(target)>.015:settled=false
  var travel=step-prev
  var body=man[0]
  last_pose[i]=step
  var walking=travel.length()>.0001
  if walking:phase[i]+=travel.length()*11.
  var angle=atan2(travel.x,travel.y) if walking else facing
  body.rotation.y=angle if init else lerp_angle(body.rotation.y,angle,1.-exp(-dt*13.))
  body.position=at(step)+Vector3.UP*(.012+(.018*abs(sin(phase[i])) if walking else 0.))
  animate(man,phase[i],1. if walking else 0.,1. if init else dt)
 marker.position=at(point)

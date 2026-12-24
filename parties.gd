extends Node3D
const CLOTH=["c43f28","387bc2","cf902b","528057","914369"]
var flora
var night=0.
var bands=[]
var roster=[]
var nav=preload("res://navigation.gd").new()
var display_cap=200
var clock=0.
var crowd=preload("res://crowd.gd").new()
var size_factor=.6
var spacing=.576
var shadows=true
var snow=0.
var can_cross=false
var raiders=[]
var rng=RandomNumberGenerator.new()
var accumulator=0.
var outcome=""
var ice_users=false
const FIELD=Vector2(431,461)
const TICK=.15
func on_ice():return ice_users
func ice_state(allow):
 if allow==can_cross:return
 can_cross=allow
 nav.load_season(allow)
 for b in roster:
  if not b.active:continue
  if not allow and nav.kind(b.anchor)==2:b.anchor=nearest_land(b.center)
  if not b.route.is_empty():b.replan=true
func release(b):
 if b.node!=null:
  b.node.queue_free()
  b.node=null
  b.batch=null
  b.actors.clear()
func initialize(b):
 b.batch=null
 b.active=true
 b.enabled=true
 b.hold=false
 b.fighting=false
 b.result=0.
 b.blink=0.
 b.id=0
 b.direction=1.
var models=preload("res://figures.gd").new()
var formation=0
var fauna=[]
var flags=[]

var footprint=PlaneMesh.new()
var contact=ShaderMaterial.new()
var tool:SurfaceTool
var cloth=StandardMaterial3D.new()

func start_mesh():
 tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
func face(a,b,c,tint):
 var n=(b-a).cross(c-a).normalized()
 tool.set_normal(n)
 tool.set_color(tint)
 for p in [a,b,c]:tool.add_vertex(p)
func tube(x,y,z,lo,hi,h,tint,sides=8):
 var origin=Vector3(x,y,z)
 var top=origin+Vector3.UP*h
 for j in sides:
  var r=j*TAU/sides
  var q=r+TAU/sides
  var u=Vector3(cos(r),0,sin(r))
  var v=Vector3(cos(q),0,sin(q))
  var a=origin+u*lo
  var b=origin+v*lo
  var c=top+v*hi
  var d=top+u*hi
  face(a,d,c,tint)
  face(a,c,b,tint)
  face(top,c,d,tint)
func finish():
 tool.set_material(cloth)
 return tool.commit()
func kit(col):
 start_mesh()
 tube(0,0,0,.023,.021,1.91,Color("90603d"),6)
 tube(0,1.9,0,.064,.006,.155,Color("f7ce77"),6)
 var a=Vector3(0,1.89,0)
 var b=Vector3(.8,1.81,0)
 var c=Vector3(.59,1.59,0)
 var d=Vector3(.8,1.38,0)
 var e=Vector3(0,1.43,0)
 face(a,b,c,col)
 face(a,c,e,col)
 face(e,c,d,col)
 for sign in [-1,1]:
  var o=Vector3(.31,1.63,.008*sign)
  var u=Vector3(.102,0,0)
  var v=Vector3(0,.17,0)
  face(o-v,o+u,o+v,Color("ffdf98"))
  face(o-v,o+v,o-u,Color("ffdf98"))
 flags.append(finish())

func setup(ground,field):
 contact.shader=preload("res://contact.gdshader")
 contact.set_shader_parameter("field",field)
 footprint.subdivide_width=1
 footprint.subdivide_depth=6
 footprint.material=contact
 flora=ground
 nav.terrain=ground
 cloth.vertex_color_use_as_albedo=true
 cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
 for c in CLOTH:kit(Color(c))
 var file=FileAccess.open("res://routes.bin",FileAccess.READ)
 while file.get_position()<file.get_length():
  var points=PackedVector2Array()
  for i in file.get_32():
   points.append(Vector2(file.get_16(),file.get_16()))
  var road=Curve2D.new()
  road.bake_interval=.17
  for i in points.size()-1:
   var p=points[i]
   road.add_point((points[i-1 if i else points.size()-2]+p*6.+points[i+1])*.125)
  road.add_point(road.get_point_position(0))
  var id=bands.size()
  bands.append({"path":road,"distance":road.get_baked_length()-4.3 if id==0 else 0.0,"length":road.get_baked_length(),"speed":.66+.084*(id%5),"size":5+(id*3)%5,"team":id%5,"actors":[],"node":null})

 for b in bands:initialize(b)
 # Independent packs use already validated dry paths.
 for id in [0,1,6,9,20,23,29,31,42,45]:
  var source=bands[id]
  var bear=id%2==1
  var b={"path":source.path,"distance":source.length-15.,"length":source.length,"speed":.43 if bear else .76,"size":2 if bear else 4,"team":0,"node":null,"actors":[]}
  initialize(b)
  b.wild=true
  b.bear=bear
  fauna.append(b)
 bands.clear()

func piece(parent,mesh):
 var part=MeshInstance3D.new()
 part.mesh=mesh
 parent.add_child(part)
 return part
func spawn(b):
 b.node=Node3D.new()
 add_child(b.node)
 b.flag=piece(b.node,flags[1 if b.id>0 else 0])
 b.flag.visible=not b.has("wild")
 b.tag=Label3D.new()
 b.tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 b.tag.no_depth_test=true
 b.tag.font_size=36
 b.tag.outline_size=10
 b.tag.modulate=Color("ffe1a0")
 b.node.add_child(b.tag)
 b.light=OmniLight3D.new()
 b.light.light_color=Color("ff9c4a")
 b.light.omni_range=5.5
 b.light.omni_attenuation=1.5
 b.node.add_child(b.light)
func fill_actors(b):
 for j in b.size:
  var kind=models.PEOPLE[(j+b.team)%4]
  if b.has("wild"):
   kind=models.BEARS[j%2] if b.bear else models.WOLVES[j%2]
  elif b.direction<0:kind=models.GOBLINS[j%2]
  var body=models.actor(b.node,kind)
  var shade=piece(body,footprint)
  shade.top_level=true
  shade.extra_cull_margin=3.
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  b.actors.append(body)

func sample_at(b,d):
 if b.has("center"):return b.center
 return b.path.sample_baked(fposmod(d,b.length))

func ground(pt):
 return maxf(0.,flora.height(pt))+.035*snow

func reset(own,enemy,n):
 outcome=""
 clock=0.
 accumulator=0.
 ice_users=false
 rng.seed=7741
 for b in roster:release(b)
 roster.clear()
 bands.clear()
 raiders.clear()
 var used={}
 for side in 2:
  var count=enemy if side else own
  for i in count:
   var face=Vector2.DOWN if side else Vector2.UP
   var start=FIELD+Vector2((i-(count-1)*.5)*8.,0)-face*7.
   var b={"id":0 if side else i+1,"num":i,"team":side,"node":null,"actors":[],"feet":[],"center":start,"anchor":start,"home":start,"face":face,"distance":0.,"size":n,"initial":n,"style":0,"width":0,"order":"Авто" if side else "Держать","target":-1,"route":PackedVector2Array(),"replan":false,"morale":100.,"hits":0,"kills":0,"contact":-5.,"retreat":false,"next":0.,"flee":false,"goal":start}
   initialize(b)
   b.id=0 if side else i+1
   roster.append(b)
   if side:raiders.append(b)
   else:bands.append(b)
   for j in n:
    var pt=start+slot(b,j)
    for k in 120:
     if nav.kind(pt)==1 and not used.has(Vector2i((pt/.38).round())):break
     pt=start+slot(b,j)+Vector2.from_angle(k*2.4)*sqrt(k+1)*.51
    if nav.kind(pt)!=1:pt=nearest_land(start)
    used[Vector2i((pt/.38).round())]=true
    var f=crowd.Foot.new(pt,face,j)
    f.team=side
    f.ready=rng.randf()
    b.feet.append(f)
   b.anchor=nearest_land(start)
   b.center=b.anchor
   b.home=b.anchor
func nearest_land(pt):
 if nav.kind(pt)==1:return pt
 for i in 200:
  var q=pt+Vector2.from_angle(i*2.4)*sqrt(i+1)*.35
  if nav.kind(q)==1:return q
 return pt
func style(b):return b.style if b.style else (formation if formation else 4)
func slot(b,j):
 var mode=style(b)
 var cols=clampi(ceili(sqrt(b.size)*[1.,.35,.8,1.,1.4][mode]),1,b.size)
 if b.width:cols=mini(b.width,b.size)
 var row=j/cols
 var x=j%cols-(mini(cols,b.size-row*cols)-1)*.5
 var z=row-(ceili(float(b.size)/cols)-1)*.5
 if mode==3:z+=absf(x)*.92-cols*.23
 return (Vector2(-b.face.y,b.face.x)*x-b.face*z)*spacing
func route_to(b,dest):
 var start=b.anchor
 if start.distance_to(b.center)>2. and nav.dry(b.center):start=b.center
 if not nav.dry(start):start=nearest_land(b.center)
 if start.distance_to(dest)<.05:
  b.anchor=start
  b.goal=dest
  b.route=PackedVector2Array([dest])
  b.replan=false
  return true
 var road=nav.plan(start,dest,28000)
 if road.is_empty():return false
 b.anchor=start
 road.remove_at(0)
 b.route=road
 b.goal=dest
 b.replan=false
 return true
func command(b,order,point=Vector2.ZERO,idx=-1):
 if not b.active or b.flee:return false
 if order=="Марш" or order=="Отход":
  if order=="Отход" and point==Vector2.ZERO:
   point=nearest_land(b.center-b.face*9.)
  if not nav.dry(point) or not route_to(b,point):return false
 else:
  b.route.clear()
  b.anchor=b.center if nav.dry(b.center) else nearest_land(b.center)
 b.order=order
 b.target=idx
 b.next=clock
 b.retreat=order=="Отход"
 b.width=0
 for f in b.feet:f.way.clear()
 return true
func nearest(b):
 var best=-1
 var dist=INF
 for i in roster.size():
  var other=roster[i]
  if not other.active or b.team==other.team:continue
  var d=other.center.distance_squared_to(b.center)
  if d<dist:
   dist=d
   best=i
 return best
func direct(b):
 if b.order in ["Авто","Атака","Следом","Фланг"] and clock>=b.next:
  b.next=clock+1.2
  if b.order=="Авто" or b.target<0 or not roster[b.target].active:
   if b.order in ["Следом","Фланг"]:
    command(b,"Держать")
    return
   b.target=nearest(b)
  if b.target>=0:
   var other=roster[b.target]
   var dest=other.center
   if b.order=="Следом":dest-=other.face*6.
   if b.order=="Фланг":dest+=Vector2(-other.face.y,other.face.x)*7.*(1. if b.num>=other.num else -1.)
   if not nav.dry(dest):dest=nearest_land(dest)
   if b.anchor.distance_to(dest)>.55:route_to(b,dest)
   else:b.route.clear()
 if b.replan:
  b.replan=false
  if not nav.dry(b.goal) or not route_to(b,b.goal):
   b.route.clear()
   b.order="Держать"
   b.retreat=false
 if b.route.is_empty():return
 var dir=b.anchor.direction_to(b.route[0])
 if not b.retreat and not b.width and not b.fighting:b.face=b.face.rotated(clampf(b.face.angle_to(dir),-.21,.21))
 var speed=1.48 if b.retreat else (1.14 if style(b)==1 else .9)
 if b.anchor.distance_to(b.center)>4.8 and not b.retreat:
  if b.anchor.distance_to(b.route[0])>b.center.distance_to(b.route[0]):b.anchor=nearest_land(b.center)
  else:return
 var prev=b.anchor
 b.anchor=b.anchor.move_toward(b.route[0],TICK*speed)
 b.distance+=prev.distance_to(b.anchor)
 if b.anchor.is_equal_approx(b.route[0]):
  b.route.remove_at(0)
  if b.route.is_empty() and b.order in ["Марш","Отход"]:
   b.order="Держать"
   b.retreat=false
func simulate():
 if outcome!="":return
 clock+=TICK
 var grid={}
 var occupied={}
 var damage=[]
 crowd.budget=5
 ice_users=false
 for b in roster:
  if not b.active:continue
  direct(b)
  for f in b.feet:
   var key=Vector2i((f.pos/1.1).floor())
   if not grid.has(key):grid[key]=[]
   grid[key].append(f)
   var cell=Vector2i((f.pos/.37).round())
   occupied[cell]=occupied.get(cell,0)+1
   f.last=f.pos
   f.old_angle=f.angle
 for b in roster:
  if not b.active:continue
  var center=Vector2.ZERO
  var mode=style(b)
  for j in b.size:
   var f=b.feet[j]
   var goal=b.anchor+slot(b,j)
   var look=b.face
   var target=null
   var best=1.21
   var key=Vector2i((f.last/1.1).floor())
   var push=Vector2.ZERO
   for dx in range(-1,2):
    for dy in range(-1,2):
     var bucket=grid.get(key+Vector2i(dx,dy))
     if bucket==null:continue
     for g in bucket:
      if g==f:continue
      var d=f.last.distance_squared_to(g.last)
      if d<.19:push+=(f.last-g.last)*(.19-d)*8.
      if g.team!=b.team and d<best:
       best=d
       target=g
   var speed=1.9 if b.retreat else 1.38
   var engage=target!=null and not b.retreat and nav.clear_segment(f.last,target.last)
   if engage:
    look=f.last.direction_to(target.last)
    goal=target.last-look*.49
    f.way.clear()
    if best<.60:
     b.contact=clock
     if clock>=f.ready:
      f.ready=clock+2.1+rng.randf()*.95
      f.swing=clock
      var facing=Vector2(sin(target.old_angle),cos(target.old_angle))
      var flank=look.dot(facing)>-.35
      var high=clampf(ground(f.last)-ground(target.last),-.4,.4)
      var chance=.39+high*.3+(.33 if flank else 0.)+(.09 if mode==3 else 0.)+b.morale*.001
      if rng.randf()<chance:damage.append([b,target,2 if flank else 1])
   elif not nav.dry(goal):
    goal=crowd.nearby(nav,goal,b.anchor)
   if nav.kind(f.pos)==2:ice_users=true
   if not can_cross and nav.kind(f.pos)==2:
    goal=nearest_land(f.pos)
    if nav.kind(goal)!=1:goal=b.home
   crowd.move(f,goal+push,look,speed,TICK,nav,occupied,.37)
   if engage:
    f.angle=rotate_toward(f.old_angle,atan2(look.x,look.y),TICK*4.3)
   elif b.order=="Держать" and f.pos.distance_squared_to(goal)<.3:
    f.angle=rotate_toward(f.old_angle,atan2(b.face.x,b.face.y),TICK*4.3)
   center+=f.pos
  b.center=center/b.size
  b.fighting=clock-b.contact<.6
 for event in damage:
  var victim=event[1]
  if victim.hp<=0:continue
  victim.hp-=event[2]
  victim.hit=clock
  event[0].hits+=1
  if victim.hp<=0:event[0].kills+=1
 var alive=[0,0]
 for b in roster:
  if not b.active:continue
  if damage.size():b.feet=b.feet.filter(func(f):return f.hp>0)
  var losses=b.size-b.feet.size()
  b.size=b.feet.size()
  b.morale=clampf(b.morale-losses*115./b.initial+(.0 if b.fighting else .18),0.,100.)
  if b.size==0 or (b.flee and b.route.is_empty()):
   b.active=false
   release(b)
   continue
  if b.morale<18. and not b.flee:
   b.route.clear()
   command(b,"Отход",nearest_land(b.center+Vector2(0,12 if b.id else -12)))
   b.flee=true
  alive[b.team]+=b.size
 if alive[0]==0 or alive[1]==0:
  outcome="Ничья" if alive[0]==alive[1] else ("Победа" if alive[0] else "Поражение")
  for b in roster:
   for f in b.feet:
    f.last=f.pos
    f.old_angle=f.angle

func advance(delta,focus,span):
 accumulator+=delta
 while accumulator>=TICK:
  simulate()
  accumulator-=TICK
 for animal in fauna:animal.distance=fposmod(animal.distance+delta*animal.speed,animal.length)
 var height=size_factor*get_viewport().size.x/maxf(span,1.)
 for b in roster+fauna:
  if not b.enabled or not b.active:continue
  var head=sample_at(b,b.distance)
  var army=not b.has("wild")
  var radius=span*.76+12.+(minf(50.,sqrt(mini(b.size,display_cap))*1.8)*spacing if army else 0.)
  if span>380. or head.distance_to(focus)>radius:
   release(b)
   continue
  if b.node==null:spawn(b)
  var show_models=span<108. and not army
  if army:
   var cap=display_cap
   if span>220.:cap=mini(cap,64)
   elif span>120.:cap=mini(cap,180)
   crowd.render(self,b,head,span,cap)
  if show_models and b.actors.is_empty():fill_actors(b)
  if not show_models and not b.actors.is_empty():
   for a in b.actors:a.queue_free()
   b.actors.clear()
  var base=Vector3(head.x,ground(head),head.y)
  b.flag.position=base

  b.flag.scale=Vector3.ONE*size_factor*clampf(span/39.,1.,6.5)
  b.flag.rotation.y=get_viewport().get_camera_3d().rotation.y
  b.light.visible=not b.has("wild") and night>.01 and span<88.
  b.light.position=base+Vector3.UP
  b.light.light_energy=night*(3.4+.22*sin(b.distance*14.))
  b.tag.visible=span<105. and b.result>0. and not b.fighting
  if b.tag.visible:
   b.tag.pixel_size=span*.00072
   b.tag.position=base+Vector3.UP*(size_factor*2.05+span*.021)
   b.tag.text=b.message
   b.tag.modulate=Color("ffdb83")
  for j in b.actors.size():
   var actor=b.actors[j]
   actor.scale=Vector3.ONE*size_factor
   actor.visible=span<108. and j<b.size
   if not actor.visible:
    actor.get_child(2).visible=false
    continue
   models.detail(actor,height)
   var along=b.distance-j*1.12
   var pt=sample_at(b,along)
   var dir=(sample_at(b,along+.27)-sample_at(b,along-.27)).normalized()
   var phase=along*9.+j*.3
   var swing=0.
   actor.position=Vector3(pt.x,ground(pt)+(.0 if b.hold else .028*size_factor*absf(sin(phase))),pt.y)
   actor.get_child(2).position=Vector3(pt.x,actor.position.y,pt.y)
   actor.get_child(2).visible=shadows and span<80.
   actor.rotation=Vector3(swing*.72,atan2(dir.x,dir.y),b.blink*.38)
   models.walk(actor,phase,0. if b.hold and not b.fighting else (.41 if not b.has("wild") else .34))

extends Node3D
const CLOTH=["c43f28","387bc2","cf902b","528057","914369"]
var flora
var night=0.
var bands=[]
var roster=[]
var limit=-1
var nav=preload("res://navigation.gd").new()
var display_cap=200
var clock=0.
var crowd=preload("res://crowd.gd").new()
func delay_for(lane):return fmod(lane*.377,1.)*.56
var base_count=-1

func configure(own,enemy):
 limit=own+enemy
 for i in bands.size():bands[i].enabled=i<own
 for i in raiders.size():raiders[i].enabled=i<enemy
 for b in roster:
  if not b.enabled:release(b)
 for i in range(encounters.size()-1,-1,-1):
  var duel=encounters[i]
  if duel[0].enabled and duel[1].enabled:continue
  for b in [duel[0],duel[1]]:
   b.fighting=false
   b.reform=0.
   b.cooldown=2.
  encounters.remove_at(i)

var size_factor=1.
var spacing=.89
var shadows=true
var snow=0.
var can_cross=false
var crossings=[]
var raiders=[]
var encounters=[]
var wins=0
var passes=0
var rng=RandomNumberGenerator.new()
func on_ice():
 for b in crossings:
  if b.active:return true
 return false
func release(b):
 if b.node!=null:
  b.node.queue_free()
  b.node=null
  b.batch=null
  b.actors.clear()
func initialize(b):
 b.batch=null
 b.front=0
 b.enabled=true
 b.hold=false
 b.style=0
 b.direction=1.
 b.active=true
 b.rest=0.
 b.fighting=false
 b.cooldown=0.
 b.reform=0.

 b.max_size=b.size
 b.pulse=0.
 b.message=""
 b.result=0.
 b.blink=0.
 b.is_link=false
 b.home=b.distance
 b.original=b.path
 b.orig_len=b.length
 b.manual=false
 b.returning=false
 b.origin=b.distance
 b.initial=b.size
 b.id=0

func resize_one(b,n):
 n=clampi(n,1,1000)
 b.size=n
 b.max_size=n

func resize_bands(number):
 if base_count==number:return
 base_count=number
 for b in roster:resize_one(b,number if number>0 else b.initial)
func dispatch(group,dest):
 if not nav.dry(dest):return 0
 var sent=0
 var taken=[]
 for b in group:
  if b.fighting or not b.enabled or not b.active:continue
  var goal=dest
  if sent>0:
   for j in range(1,80):
    var spot=dest+Vector2.from_angle(2.4*j)*sqrt(float(j))*2.45
    if not nav.dry(spot) or not nav.clear_segment(dest,spot):continue
    if not taken.any(func(q):return q.distance_to(spot)<2.1):
     goal=spot
     break
  if march(b,goal) or (goal!=dest and march(b,dest)):
   taken.append(b.path.get_point_position(b.path.point_count-1))
   sent+=1
 return sent
func resume_route(b,d):
 b.path=b.original
 b.length=b.orig_len
 b.distance=d
 b.returning=false
 b.manual=false
 b.hold=false
func march(b,goal,back=false):
 if not b.enabled or not b.active or b.fighting or b.id<=0:return false
 var here=sample_at(b,b.distance)
 if back:
  if not b.manual:
   b.hold=false
   return true
  goal=b.original.sample_baked(b.origin)
  if goal.distance_to(here)<.08:
   resume_route(b,b.origin)
   return true
 var points=nav.plan(here,goal)
 if points.is_empty():return false
 var road=Curve2D.new()
 road.bake_interval=.4
 # Carry the previous column behind the leader into the new path.
 for j in range(60,0,-1):road.add_point(sample_at(b,b.distance-j*.5))
 road.add_point(here)
 var offset=road.get_baked_length()
 b.distances=PackedFloat32Array()
 var along=offset
 for i in range(1,points.size()):
  road.add_point(points[i])
  along+=points[i-1].distance_to(points[i])
  b.distances.append(along)
 if not b.manual:b.origin=b.distance
 b.manual=true
 b.returning=back
 b.path=road
 b.distance=offset
 b.length=road.get_baked_length()
 b.hold=false
 return true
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

 rng.seed=7741
 for i in bands.size():
  initialize(bands[i])
  bands[i].id=i+1
 # Raiders approach a patrol along the reverse direction of its land route.
 for id in [1,2,6,10,14,18,22,26,30,34,38,42,46]:
  var source=bands[id]
  var b={"path":source.path,"distance":10. if id==1 else source.length*(.16+.06*((id-2)/4)),"length":source.length,"speed":.83,"size":5+(id%4),"team":4 if source.team!=4 else 0,"node":null,"actors":[]}
  initialize(b)
  b.direction=-1.
  raiders.append(b)
 roster=bands+raiders
 configure(bands.size(),raiders.size())
 var links=FileAccess.open("res://links.bin",FileAccess.READ)
 while links.get_position()<links.get_length():
  var a=links.get_16()
  var z=links.get_16()
  var y=links.get_16()
  var route=Curve2D.new()
  route.add_point(Vector2(a,y))
  route.add_point(Vector2(z,y))
  var b={"path":route,"distance":0.,"length":float(z-a),"speed":1.1,"size":5,"team":2,"node":null,"actors":[]}
  initialize(b)
  b.is_link=true
  b.active=false
  crossings.append(b)

 # Independent packs use already validated dry paths.
 for id in [0,1,6,9,20,23,29,31,42,45]:
  var source=bands[id]
  var bear=id%2==1
  var b={"path":source.path,"distance":source.length-15.,"length":source.length,"speed":.43 if bear else .76,"size":2 if bear else 4,"team":0,"node":null,"actors":[]}
  initialize(b)
  b.wild=true
  b.bear=bear
  fauna.append(b)

func piece(parent,mesh):
 var part=MeshInstance3D.new()
 part.mesh=mesh
 parent.add_child(part)
 return part
func spawn(b):
 b.node=Node3D.new()
 add_child(b.node)
 b.flag=piece(b.node,flags[b.team])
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
  elif b.direction<0 and not b.is_link:kind=models.GOBLINS[j%2]
  var body=models.actor(b.node,kind)
  var shade=piece(body,footprint)
  shade.top_level=true
  shade.extra_cull_margin=3.
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  b.actors.append(body)

func sample_at(b,d):
 if b.is_link or b.manual:return b.path.sample_baked(clampf(d,0.,b.length))
 return b.path.sample_baked(fposmod(d,b.length))

func ground(pt):
 return maxf(0.,flora.height(pt))+.035*snow

func move_links(dt):
 for b in crossings:
  b.rest=maxf(0.,b.rest-dt)
  if not b.active and can_cross and b.rest<=0.:
   b.active=true
   b.distance=2.8 if b.direction>0 else b.length-2.8
  if not b.active:continue
  b.distance+=b.direction*b.speed*dt
  var progress=b.distance if b.direction>0 else b.length-b.distance
  if progress>=b.length-.2:
   passes+=1
   b.active=false
   b.direction*=-1.
   b.rest=4.
   release(b)

func begin(a,b):
 var first=sample_at(a,a.distance)
 var last=sample_at(b,b.distance)
 for j in 9:
  if flora.height(first.lerp(last,j/8.))<.13:return
 var axis=first.direction_to(last)
 if axis.length_squared()<.1:axis=Vector2.RIGHT
 var lanes=clampi(ceili(sqrt(mini(a.size,b.size))*1.12),1,32)
 lanes=mini(lanes,mini(a.size,b.size))
 var strikes=[]
 for lane in lanes:strikes.append(1.28+delay_for(lane))
 for side in [a,b]:
  side.fighting=true
  side.meet=(first+last)*.5
  side.axis=axis*(1. if side==a else -1.)
  side.line=axis
  side.start_time=clock
  side.front=lanes
  side.hits=[]
  side.hits.resize(lanes)
  side.hits.fill(-10.)
  side.reform=0.
 encounters.append([a,b,strikes])
func resolve(_dt):
 for idx in range(encounters.size()-1,-1,-1):
  var duel=encounters[idx]
  var a=duel[0]
  var b=duel[1]
  var elapsed=clock-a.start_time
  var loser=null
  var winner=null
  for lane in mini(duel[2].size(),mini(a.size,b.size)):
   if lane>=mini(a.size,b.size):break
   var at=duel[2][lane]
   if elapsed<at:continue
   duel[2][lane]+=.59
   var first=roundi((at-1.28-delay_for(lane))/.59)%2==0
   var attacker=a if first else b
   var victim=b if first else a
   var odds=clampf(.23+.52*attacker.size/float(a.size+b.size),.25,.72)
   if rng.randf()>odds:continue
   victim.hits[lane]=clock
   victim.blink=.24
   attacker.pulse=.4
   var loss=maxi(1,ceili(attacker.size*.058/duel[2].size()))
   victim.size=maxi(0,victim.size-loss)
   if victim.size==0:
    loser=victim
    winner=attacker
    break
  if loser==null:continue
  for side in [a,b]:
   side.fighting=false
   side.cooldown=22.
  loser.active=false
  loser.rest=65.
  loser.hold=false
  release(loser)
  winner.message="Победа  ·  %d"%winner.size
  winner.result=3.5
  wins+=1
  encounters.remove_at(idx)

func simulate(dt):
 if dt<=0.:return
 clock+=dt
 move_links(dt)
 for b in roster:
  if not b.enabled:continue
  if not b.active:
   b.rest-=dt
   if b.rest<=0.:
    b.size=b.max_size
    resume_route(b,b.home)
    b.active=true
    b.reform=0.
   continue
  b.cooldown=maxf(0.,b.cooldown-dt)
  b.blink=maxf(0.,b.blink-dt)
  b.pulse=maxf(0.,b.pulse-dt)
  b.result=maxf(0.,b.result-dt)
  b.reform=move_toward(b.reform,1. if b.fighting else 0.,dt*.83)
  if not b.fighting and not b.hold:
   if b.manual:
    b.distance=minf(b.length,b.distance+dt*b.speed)
    if b.distance>=b.length:
     if b.returning:resume_route(b,b.origin)
     else:b.hold=true
   else:b.distance=fposmod(b.distance+b.direction*dt*b.speed,b.length)
 for r in raiders:
  if not r.enabled or not r.active or r.fighting or r.cooldown>0.:continue
  var pos=sample_at(r,r.distance)
  for b in bands:
   if not b.enabled or not b.active or b.fighting or b.cooldown>0.:continue
   if pos.distance_squared_to(sample_at(b,b.distance))<2.56:
    begin(b,r)
    if r.fighting:break
 resolve(dt)

func advance(delta,focus,span):
 var remaining=delta
 while remaining>0.:
  var dt=minf(.1,remaining)
  simulate(dt)
  remaining-=dt
 crowd.material.set_shader_parameter("sim_clock",clock)
 for animal in fauna:animal.distance=fposmod(animal.distance+delta*animal.speed,animal.length)
 var height=size_factor*get_viewport().size.x/maxf(span,1.)
 for b in roster+crossings+fauna:
  if not b.enabled or not b.active:continue
  var head=sample_at(b,b.distance)
  var army=not b.is_link and not b.has("wild")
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
  if b.fighting:b.flag.position-=Vector3(b.axis.x,0,b.axis.y)*b.reform*size_factor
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
   var style=formation if formation!=0 else 1+b.team%4
   if b.style>0:style=b.style
   if b.is_link:style=1
   if b.has("wild"):style=3
   var offset=Vector2(j,0)
   if style==2:offset=Vector2(floorf(j*.5),float(j%2)-.5)
   if style==3:
    var rank=ceilf(j*.5)
    offset=Vector2(rank,rank*(1 if j%2 else -1)*.71)
   if style==4:offset=Vector2(floorf(j/4.),j%4-(mini(4,b.size-(j/4)*4)-1)*.5)
   var gap=.53 if b.is_link else (1.12 if b.has("wild") else spacing)
   var along=b.distance-b.direction*offset.x*gap
   var pt=sample_at(b,along)
   var dir=(sample_at(b,along+.27)-sample_at(b,along-.27)).normalized()*b.direction
   var perp=Vector2(-dir.y,dir.x)
   var wide=pt+perp*gap*offset.y
   if absf(offset.y)>.01:
    var ok=true
    for frac in [.25,.5,.75,1.]:
     var candidate=flora.height(pt.lerp(wide,frac))
     if candidate<.16 or absf(candidate-flora.height(pt))>.75:ok=false
    if ok:pt=wide
    else:pt=sample_at(b,b.distance-b.direction*j*gap)
   var phase=along*9.+j*.3
   var swing=0.
   actor.position=Vector3(pt.x,ground(pt)+(.0 if b.hold else .028*size_factor*absf(sin(phase))),pt.y)
   actor.get_child(2).position=Vector3(pt.x,actor.position.y,pt.y)
   actor.get_child(2).visible=shadows and span<80.
   actor.rotation=Vector3(swing*.72,atan2(dir.x,dir.y),b.blink*.38)
   models.walk(actor,phase,0. if b.hold and not b.fighting else (.41 if not b.has("wild") else .34))

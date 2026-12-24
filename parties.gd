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

const INFANTRY=0
const BOW=1
const HORSE=2
const NAMES=["Пехота","Лучники","Конница"]
const RANGE=13.
var arrows=[]
var bolts=MultiMeshInstance3D.new()
func prepare_bolts():
 if bolts.get_parent()!=null:return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 var shaft=BoxMesh.new()
 shaft.size=Vector3(.034,.034,.53)
 var paint=StandardMaterial3D.new()
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 paint.albedo_color=Color("f7d184")
 shaft.material=paint
 mm.mesh=shaft
 mm.instance_count=500
 mm.visible_instance_count=0
 bolts.multimesh=mm
 bolts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bolts)
func draw_arrows(span):
 var mm=bolts.multimesh
 var n=0
 if span<130.:
  for a in arrows:
   var u=clampf((clock+accumulator-a.start)/a.time,0.,1.)
   var pos=a.from3.lerp(a.to3,u)+Vector3.UP*4.*a.arc*u*(1.-u)
   var dir=a.to3-a.from3+Vector3.UP*4.*a.arc*(1.-2.*u)
   mm.set_instance_transform(n,Transform3D(Basis.looking_at(dir.normalized()),pos))
   n+=1
   if n>=mm.instance_count:break
 mm.visible_instance_count=n

func fire(b,f,enemy):
 if enemy==null or enemy.size==0 or not enemy.active:return false
 var g=enemy.feet[rng.randi_range(0,enemy.size-1)]
 var dist=f.last.distance_to(g.last)
 if dist>RANGE or dist<1.6:return false
 var time=dist/13.+.12
 var end=g.last+g.vel.limit_length(1.7)*time*.64+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.04,(.29+.091*dist)*(1.12-f.skill*.002))
 var a=Vector3(f.last.x,ground(f.last)+.48,f.last.y)
 var z=Vector3(end.x,ground(end)+.33,end.y)
 var arc=.13*dist+.25
 for i in range(1,ceili(dist*3.)):
  var u=i/ceilf(dist*3.)
  var pt=f.last.lerp(end,u)
  var height=lerpf(a.y,z.y,u)+4.*arc*u*(1.-u)
  if height<ground(pt)+(.95 if nav.kind(pt)==0 else .03):return false
 arrows.append({"owner":b,"shooter":f,"start":clock,"time":time,"from3":a,"to3":z,"end":end,"arc":arc})
 b.shots+=1
 b.volley=clock
 f.ready=clock+(2.9 if b.outlaw else 3.45)+rng.randf()*1.45
 f.swing=clock
 f.aim=f.last.direction_to(end)
 return true
func impacts(grid,damage):
 for i in range(arrows.size()-1,-1,-1):
  var a=arrows[i]
  if clock<a.start+a.time:continue
  arrows.remove_at(i)
  var key=Vector2i((a.end/1.1).floor())
  var victim=null
  var best=.082
  for x in range(-1,2):
   for y in range(-1,2):
    var bucket=grid.get(key+Vector2i(x,y))
    if bucket==null:continue
    for g in bucket:
     var d=g.last.distance_squared_to(a.end)
     if d<best:
      victim=g
      best=d
  if victim!=null and victim.team!=a.owner.team:
   var shield=victim.kind==INFANTRY and Vector2(sin(victim.old_angle),cos(victim.old_angle)).dot(victim.last.direction_to(Vector2(a.from3.x,a.from3.z)))>.4
   if not shield or rng.randf()>.59:damage.append([a.owner,victim,1,a.shooter])

func choose(b):
 var idx=-1
 var score=INF
 for i in roster.size():
  var t=roster[i]
  if not t.active or t.team==b.team:continue
  var d=b.center.distance_to(t.center)
  var cost=d+(.0 if not t.flee else 35.)
  if b.kind==HORSE and t.kind==BOW:cost-=10.
  if b.kind==BOW and t.kind==HORSE and d<9.:cost-=5.
  if b.kind==INFANTRY:
   for friend in roster:
    if friend.active and friend.team==b.team and friend.kind==BOW and friend.center.distance_to(t.center)<7.:cost-=9.
  if t.fighting:cost-=1.5
  if b.target==i:cost-=1.4
  if cost<score:
   idx=i
   score=cost
 return idx
func maneuver(b,other):
 var d=b.center.distance_to(other.center)
 var dir=b.center.direction_to(other.center)
 if b.kind==BOW:
  if b.order=="Авто":
   var threat=nearest(b)
   if threat>=0 and roster[threat].center.distance_to(b.center)<4.:
    return b.center+roster[threat].center.direction_to(b.center)*4.
  if d>9.6 or (clock-b.volley>6. and d>6.):return other.center-dir*(8. if d>9.6 else 4.)
  if d<5. and b.order=="Авто":return b.center-dir*3.
  return b.anchor
 if b.kind==HORSE and b.order=="Авто":
  if b.phase==0:
   if d<6. or clock-b.phase_time>7.:b.phase=1
   else:
    var flank=Vector2(1 if b.center.x>=other.center.x else -1,0)
    var goal=other.center+flank*8.-dir*2.
    if b.center.distance_to(goal)>2.:return goal
    b.phase=1
  if b.phase==1 and b.fighting and clock-b.phase_time>10.:
   b.phase=2
   b.phase_time=clock
   b.peel=b.center+Vector2(-dir.y,dir.x)*6.-dir*3.
  if b.phase==2:
   if clock-b.phase_time<3.6:return b.peel
   b.phase=1
   b.phase_time=clock
 return other.center

func resolve_morale(b,losses):
 var kills=b.kills-b.previous
 b.previous=b.kills
 b.shock=b.shock*exp(-TICK/5.)+losses
 b.success=b.success*exp(-TICK/5.)+kills
 var support=0.
 var danger=0.
 for other in roster:
  if other==b or not other.active or other.flee:continue
  var distance=b.center.distance_to(other.center)
  if other.team==b.team:
   support+=other.size*clampf(1.-distance/13.,0.,1.)
  else:danger+=other.size*clampf(1.-distance/11.,0.,1.)
 var strength=b.size+support*.8
 var odds=clampf((danger-strength)/maxf(1.,strength+danger),-1.,1.)
 var trend=clampf((b.shock-b.success)/maxf(4.,b.size*.25),-1.,1.)
 var pressure=b.fighting or b.shock>.6
 var target=clampf(63.+25.*b.size/b.initial-54.*odds-36.*trend+minf(13.,support*.4),0.,100.) if pressure else 100.
 if b.leader!=null and b.leader.pos.distance_to(b.center)<7.:target+=b.leader.leadership*.068
 target-=b.fatigue
 b.morale=clampf(b.morale+(target-b.morale)*TICK*.31+(kills-losses)*36./maxf(15.,b.initial),0.,100.)
 if b.flee:return
 if b.morale<32. and danger>strength and b.shock>b.success:
  b.panic+=TICK
 else:b.panic=maxf(0.,b.panic-TICK*2.)
 if b.panic<2.7:return
 var idx=nearest(b)
 if idx<0:return
 var away=roster[idx].center.direction_to(b.center)
 for rot in [0.,.6,-.6,1.15,-1.15]:
  if command(b,"Отход",nearest_land(b.center+away.rotated(rot)*12.)):
   b.flee=true
   return

const FIRST=["Корбин","Дорин","Торен","Альрик","Мартин","Годрик","Роланд","Эдгар","Фальк","Освин","Бран","Ренар","Артур","Яромир","Хальвар","Тибор","Курт","Эрик","Гарет","Леон"]
const LAST=["Ворон","Рыжий","Барсук","Волк","Седой","Горец","Речной","Камень","Лис","Дуб","Вепрь","Тихий","Хмурый","Шрам","Сокол","Клык","Северный","Стриж","Лесной","Бурый"]
var reports=[]
var remains=[]
const BODY_CAP=450
func personnel(b,f,j):
 f.uid=j+1
 f.owner_index=roster.size()-1
 var id=j+f.owner_index*109
 f.title=FIRST[(id*7)%20]+" "+LAST[(id/20+id*3)%20]
 f.skill=20+(id*47+21)%76
 f.leadership=10+(id*29+17)%90
 f.max_hp=f.hp
func appoint(b,f):
 if not b.active or f==null or f.hp<=0 or not b.feet.has(f):return false
 b.leader=f
 return true
func succession(b):
 var best=null
 for f in b.feet:
  if f.hp>0 and (best==null or f.merit()>best.merit()):best=f
 var old=b.leader
 b.leader=best
 if old!=null:
  var note=old.title+" погиб"
  if best!=null:note+=" → "+best.title
  reports.push_front("%d с  ·  "%int(clock)+("Свои" if b.id else "Враг")+"  ·  "+NAMES[b.kind]+"  ·  "+note)
  b.morale=maxf(0.,b.morale-6.)
  if b.id and best!=null:
   b.message="Командир  ·  "+best.title
   b.result=3.
func grave(b,f):
 if remains.is_empty():return
 var batch=remains[b.kind*2+b.team]
 var mm=batch.multimesh
 var i=batch.get_meta("next",0)
 var p=f.pos
 var dx=ground(p+Vector2(.23,0))-ground(p-Vector2(.23,0))
 var dz=ground(p+Vector2(0,.23))-ground(p-Vector2(0,.23))
 var up=Vector3(-dx,.46,-dz).normalized()
 var basis=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,f.angle+f.bias*1.6)
 var transform=Transform3D(basis.scaled(Vector3.ONE*size_factor),Vector3(p.x,ground(p)+.046,p.y))
 mm.set_instance_transform(i,transform)
 mm.visible_instance_count=mini(mm.instance_count,mm.visible_instance_count+1)
 batch.set_meta("next",(i+1)%mm.instance_count)
func prepare_remains():
 if remains.is_empty():
  for i in 6:
   var batch=MultiMeshInstance3D.new()
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=crowd.fallen(i)
   mm.instance_count=BODY_CAP
   batch.multimesh=mm
   batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   add_child(batch)
   remains.append(batch)
 for batch in remains:
  batch.multimesh.visible_instance_count=0
  batch.set_meta("next",0)
func apply_damage(event):
 var victim=event[1]
 if victim.hp<=0:return
 var squad=roster[victim.owner_index]
 victim.hp-=event[2]
 victim.hit=clock
 event[0].hits+=1
 if victim.hp<=0:
  event[0].kills+=1
  event[3].kills+=1
  squad.dead+=1
  grave(squad,victim)
 elif victim.wounds==0:
  victim.wounds=1
  squad.injuries+=1

func reset(own,enemy,n,groups=[],field=FIELD,bandits=false,surprise=false):
 reports.clear()
 prepare_remains()
 prepare_bolts()
 arrows.clear()
 bolts.multimesh.visible_instance_count=0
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
   var start=field+Vector2([0.,-2.,9.][i],0)-face*[5.,10.,7.][i]
   if groups.size():
    n=groups[side][i]
    start=field+Vector2([0.,-1.,5.][i],0)-face*[4.,7.,5.][i]*(.54 if surprise and side else 1.)
    start=nearest_land(start)
    if nav.plan(field,start,1600).is_empty():start=field
   var b={"id":0 if side else i+1,"num":i,"team":side,"node":null,"actors":[],"feet":[],"center":start,"anchor":start,"home":start,"face":face,"distance":0.,"size":n,"initial":n,"style":0,"width":0,"order":"Авто" if side else "Держать","target":-1,"route":PackedVector2Array(),"replan":false,"morale":100.,"hits":0,"kills":0,"contact":-5.,"retreat":false,"next":0.,"flee":false,"goal":start}
   initialize(b)
   b.kind=i
   b.fatigue=0.
   b.outlaw=bandits and side==1
   b.active=n>0
   b.dead=0
   b.injuries=0
   b.leader=null
   b.message=""
   b.shock=0.
   b.success=0.
   b.previous=0
   b.panic=0.
   b.shots=0
   b.charges=0
   b.volley=-10.
   b.phase=0
   b.phase_time=0.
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
    f.kind=i
    f.hp=[3,2,4][i]
    personnel(b,f,j)
    if b.outlaw:
     f.hp=[2,2,3][i]
     f.max_hp=f.hp
     f.skill=clampi(f.skill+[-12,8,-6][i],1,100)
     f.leadership=maxi(5,f.leadership-18)
    f.ready=rng.randf()*(3. if i==BOW else 1.)
    b.feet.append(f)
   b.personnel=b.feet.duplicate()
   succession(b)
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
 return (Vector2(-b.face.y,b.face.x)*x-b.face*z*(1.55 if b.kind==HORSE else 1.))*spacing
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
 b.phase=0
 b.phase_time=clock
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
  b.next=clock+1.65-b.leader.leadership*.008
  if b.order=="Авто" or b.target<0 or not roster[b.target].active:
   if b.order in ["Следом","Фланг"]:
    command(b,"Держать")
    return
   b.target=choose(b)
  if b.target>=0:
   var other=roster[b.target]
   var dest=maneuver(b,other) if b.order in ["Атака","Авто"] else other.center
   if b.order=="Следом":dest-=other.face*6.
   if b.order=="Фланг":dest+=Vector2(-other.face.y,other.face.x)*7.*(1. if b.num>=other.num else -1.)
   if not nav.dry(dest):dest=nearest_land(dest)
   if b.anchor.distance_to(dest)>.55:
    if not route_to(b,dest):route_to(b,nearest_land(other.center))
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
 if b.outlaw:speed*=1.13
 if b.kind==HORSE:speed*=2.15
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
  b.result=maxf(0.,b.result-TICK)
  direct(b)
  for f in b.feet:
   var key=Vector2i((f.pos/1.1).floor())
   if not grid.has(key):grid[key]=[]
   grid[key].append(f)
   var cell=Vector2i((f.pos/.37).round())
   occupied[cell]=occupied.get(cell,0)+1
   f.last=f.pos
   f.old_angle=f.angle
 impacts(grid,damage)
 for b in roster:
  if not b.active:continue
  var center=Vector2.ZERO
  var mode=style(b)
  var ranged=null
  if b.kind==BOW and not b.retreat:
   var idx=b.target if b.order=="Атака" and b.target>=0 and roster[b.target].active else choose(b)
   if idx>=0:ranged=roster[idx]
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
   if b.outlaw:speed*=1.13
   if b.kind==HORSE:speed*=2.1
   var engage=target!=null and not b.retreat and not (b.kind==HORSE and b.phase==2) and nav.clear_segment(f.last,target.last)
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
      var charge=b.kind==HORSE and f.run>2.6
      if charge:
       b.charges+=1
       f.run=0.
       chance+=.23
      chance+=(f.skill-55)*.0012
      if b.kind==BOW:chance*=.54
      if b.kind==HORSE and not charge:chance*=.78
      if rng.randf()<chance:damage.append([b,target,2 if flank or charge else 1,f])
   elif not nav.dry(goal):
    goal=crowd.nearby(nav,goal,b.anchor)
   if ranged!=null and not engage and clock>=f.ready:
    if not fire(b,f,ranged):f.ready=clock+.3
   if nav.kind(f.pos)==2:ice_users=true
   if not can_cross and nav.kind(f.pos)==2:
    goal=nearest_land(f.pos)
    if nav.kind(goal)!=1:goal=b.home
   crowd.move(f,goal+push,look,speed,TICK,nav,occupied,.37)
   if b.kind==HORSE:
    var travel=f.pos.distance_to(f.last)
    if travel>.19 and not engage:f.run=minf(5.,f.run+travel)
    else:f.run=maxf(0.,f.run-TICK*1.6)
   if b.kind==BOW and not engage and clock-f.swing<.45:
    f.angle=atan2(f.aim.x,f.aim.y)
   elif engage:
    f.angle=rotate_toward(f.old_angle,atan2(look.x,look.y),TICK*4.3)
   elif b.order=="Держать" and f.pos.distance_squared_to(goal)<.3:
    f.angle=rotate_toward(f.old_angle,atan2(b.face.x,b.face.y),TICK*4.3)
   center+=f.pos
  b.center=center/b.size
  b.fighting=clock-b.contact<.6
 for event in damage:apply_damage(event)
 var alive=[0,0]
 for b in roster:
  if not b.active:continue
  if b.dead+b.size>b.initial:b.feet=b.feet.filter(func(f):return f.hp>0)
  if b.leader!=null and b.leader.hp<=0:succession(b)
  var losses=b.size-b.feet.size()
  b.size=b.feet.size()

  if b.size==0 or (b.flee and b.route.is_empty()):
   b.active=false
   release(b)
   continue
  resolve_morale(b,losses)
  alive[b.team]+=b.size
 if alive[0]==0 or alive[1]==0:
  arrows.clear()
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
 draw_arrows(span)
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
  b.tag.visible=span<105. and b.result>0.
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

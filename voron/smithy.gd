extends Node3D
const CENTERS=[Vector2(-20,17),Vector2(-12,17),Vector2(-4,17),Vector2(4,17)]
const TITLES=["Деревенская кузница","Каменная кузница","Дом кузнеца","Кузница под навесом"]
const JOBS=["Pump","Forge","Quench"]
const POINTS=[Vector2(-2.9,-1.24),Vector2(-.28,-1.24),Vector2(-2,.79),Vector2(2,.79),Vector2(2.9,-1.24)]
const TIMES=[1.5,2.3,3.6,2.2,1.55]
var v
var id
var center
var shell
var base
var master
var top
var bellows
var flame
var steam
var sparks
var billet
var products=[]
var stage=0
var hold=0.
var here=POINTS[0]
var travel=[]
var loft
var store=0
var open=false
var last=0.
var smoke
var lamps=[]
func mesh(f):
 var n=f.get_32()
 var m=f.get_32()
 var data=f.get_buffer(n*36).to_float32_array()
 var vs=PackedVector3Array()
 var norms=PackedVector3Array()
 var cols=PackedColorArray()
 for i in range(0,n*9,9):
  vs.append(Vector3(data[i],data[i+1],data[i+2]))
  norms.append(Vector3(data[i+3],data[i+4],data[i+5]))
  cols.append(Color(data[i+6],data[i+7],data[i+8]))
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=vs;a[Mesh.ARRAY_NORMAL]=norms;a[Mesh.ARRAY_COLOR]=cols
 a[Mesh.ARRAY_INDEX]=f.get_buffer(m*4).to_int32_array()
 var obj=MeshInstance3D.new()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=1.
 obj.mesh=ArrayMesh.new()
 obj.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 obj.material_override=mat
 add_child(obj)
 return obj
func prop(key,p,sz=Vector3.ONE):
 var obj=load("res://gear/"+key+".glb").instantiate()
 base.add_child(obj)
 obj.position=p;obj.scale=sz
 return obj
func place_model(parent,key):
 var obj=MeshInstance3D.new()
 obj.mesh=v.village_meshes[key]
 parent.add_child(obj)
func setup(valley,i,f):
 v=valley;id=i;center=CENTERS[i]
 position=v.ground(v.spot(center))
 position.y+=.0055
 scale=Vector3.ONE*.01
 mesh(f)
 shell=mesh(f)
 place_model(shell,"House"+str(i))
 smoke=CPUParticles3D.new()
 shell.add_child(smoke)
 smoke.position=Vector3(-1,[5.73,6.85,9.72,4.93][id],-2.25)
 smoke.direction=Vector3(.42,1.,0)
 smoke.spread=10.
 smoke.initial_velocity_min=.007;smoke.initial_velocity_max=.011
 smoke.gravity=Vector3(.002,.003,0.)
 smoke.amount=13;smoke.lifetime=2.2
 smoke.mesh=SphereMesh.new()
 smoke.mesh.radial_segments=6;smoke.mesh.rings=3
 smoke.mesh.radius=.0029;smoke.mesh.height=.005
 smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var vapor=StandardMaterial3D.new()
 vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 vapor.vertex_color_use_as_albedo=true
 smoke.mesh.material=vapor
 smoke.color_ramp=Gradient.new()
 smoke.color_ramp.colors=PackedColorArray([Color("b8b1a553"),Color("bbb9af00")])
 for side in [-1,1]:
  var glow=OmniLight3D.new()
  shell.add_child(glow)
  glow.position=Vector3(side*(3.79 if id==3 else 1.35),1.68,3.53)
  glow.light_color=Color("ffab4b")
  glow.omni_range=.023
  lamps.append(glow)
 base=Node3D.new()
 add_child(base)
 v.st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var drop=(position.y-v.ground(v.spot(center+Vector2(0,5))).y)*100.
 for j in 6:
  for a in 3:
   v.box(Vector3((a-1)*.82,-.64-drop*(j+.5)/6.,3.17+j*.334),Vector3(.81,1.28,.327),["8b7863","796957","7e6e59"][(j+a)%3])
 for side in [-1,1]:
  for j in 5:
   v.box(Vector3(side*(1.57+j*.5),-.54,3.08),Vector3(.47,.95,.21),"564c42")
 v.finish(self)
 for s in [-1,1]:
  v.block(center+Vector2(4*s,0),Vector2(.55,6.4))
  v.block(center+Vector2(2.59*s,3),Vector2(2.87,.58))
  v.block(center+Vector2(2*s,0),Vector2(1.,.76))
 v.block(center+Vector2(0,-2.55),Vector2(8.,1.76))
 prop("brazier",Vector3(-.28,0,-2))
 bellows=prop("pleats",Vector3(-.28,.8,-2))
 top=prop("lever",Vector3(-.28,1.09,-2))
 place_model(base,"Equipment")
 prop("quenchvat",Vector3(2,0,.10))
 prop("sack_open",Vector3(-3.24,0,-.16),Vector3.ONE*1.55)
 prop("oreheap",Vector3(-3.14,0,.43),Vector3.ONE*.9)
 if id in [0,3]:
  prop("plank_pile",Vector3(2.87,-.69,3.57),Vector3(.7,.84,.71))
  v.block(center+Vector2(2.92,3.62),Vector2(1.6,1.12))
 if id==1:
  place_model(base,"Delivery")
  v.block(center+Vector2(-3.,3.74),Vector2(1.61,1.11))
 flame=OmniLight3D.new()
 base.add_child(flame)
 flame.position=Vector3(-1,1.04,-1.74)
 flame.light_color=Color("ff7828");flame.omni_range=.019
 steam=v.trades.particles(base,Vector3(2,.78,.1),"dfedf18b",true)
 sparks=v.trades.particles(base,Vector3(-2,.86,.1),"ffad3e")
 billet=v.trades.board(base,Vector3(-2,.843,.1),Vector3(.43,.035,.06),"ff8933")
 for k in 6:
  v.st.begin(Mesh.PRIMITIVE_TRIANGLES)
  v.box(Vector3(0,0,0),Vector3(.052,.023,.51),"b4c4cc")
  v.box(Vector3(0,0,.253),Vector3(.18,.045,.032),"b99149")
  v.box(Vector3(0,0,.36),Vector3(.037,.035,.16),"623617")
  var blade=v.finish(base)
  blade.position=Vector3(2.37+k*.211,.773,-2.2)
  products.append(blade)
  blade.visible=k==0
 store=1
 master=preload("res://person.gd").new()
 base.add_child(master);master.human(12+id)
 master.profession="Кузнец"
 master.position=Vector3(here.x,0,here.y)
 hold=.7+i*.17
 if i==2:make_loft()
func make_loft():
 loft=Node3D.new()
 add_child(loft)
 loft.position.y=3.22
 v.st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 20:v.box(Vector3(0,-.063,-2.85+j*.3),Vector3(7.85,.122,.295),"845135" if j%2 else "936441")
 for s in [-1,1]:
  v.box(Vector3(3.82*s,.27,0),Vector3(.16,.54,6),"e1bd87")
  v.box(Vector3(0,.27,s*2.93),Vector3(7.81,.54,.12),"dfb784")
 v.box(Vector3(0,.013,.35),Vector3(2.2,.024,3.75),"8f3a29")
 for s in [-1,1]:v.box(Vector3(s*.96,.029,.35),Vector3(.058,.01,3.65),"e2b660")
 v.finish(loft)
 place_model(loft,"Bedroom")
 for key in ["jug","sack_open"]:
  var obj=load("res://gear/"+key+".glb").instantiate()
  loft.add_child(obj)
  obj.position=Vector3(1.62,.815,-1.62) if key=="jug" else Vector3(2.45,0,1.76)
 loft.hide()
func local(p):return (p-v.spot(center))*100.
func station(p):
 var q=local(p)
 for i in 3:
  if q.distance_to(POINTS[i+1]-Vector2(0,.73))<.72:return i
 return -1
func stock():
 store=mini(store+1,6)
 for i in products.size():products[i].visible=i<store
func next():
 if stage==4:stock()
 var prev=stage
 stage=(stage+1)%5
 if prev==1:travel.append(Vector2(0,-.94));travel.append(Vector2(0,.79))
 if prev==3:travel.append(Vector2(.42,.79));travel.append(Vector2(.42,-1.24))
 travel.append(POINTS[stage])
func step(dt,hero):
 var q=local(hero)
 var near=absf(q.x)<4. and q.y>=-3. and q.y<4.
 open=near
 var back=Vector2(sin(v.world.view_yaw),cos(v.world.view_yaw))
 var dist=q.dot(-back)
 var occluded=dist>0 and dist<10.5 and absf(q.dot(back.orthogonal()))<4.45
 visible=q.length()<(minf(v.world.reach*100.,130.)+10. if v.world.follow.active else v.world.span*88+11)
 shell.visible=not near and not occluded
 smoke.emitting=visible and shell.visible
 if shell.visible and visible:
  for lamp in lamps:
   lamp.light_energy=.115+.019*sin(v.link.clock*6.+id)
   lamp.visible=q.length()<18.
 var upper=loft and loft.visible
 base.visible=not upper and visible and (not shell.visible or id==3 or q.length()<28.)
 var nav=not travel.is_empty()
 var act="Idle"
 var user=v.people[v.link.mine]
 var use_id=JOBS.find(user.motion) if near else -1
 if use_id>=0 and q.distance_to(POINTS[use_id+1])>.45:use_id=-1
 var reservation=v.link.pending[v.link.mine]-50-id*3
 var busy=use_id+1 if use_id>=0 else (reservation+1 if reservation>=0 and reservation<3 else -1)
 var yielding=stage in [1,2,3] and (busy==stage or (near and q.distance_to(POINTS[stage])<.67))
 if yielding and not nav:
  var away=Vector2(.75 if stage==1 else (-.97 if stage==2 else .97),POINTS[stage].y)
  if here!=away:
   here=here.move_toward(away,dt*1.38)
   act="Walk"
   master.rotation.y=PI/2 if stage==3 else -PI/2
 elif not nav and here!=POINTS[stage]:
  travel.append(POINTS[stage])
 elif nav:
  var dest=travel[0]
  var d=dest-here
  master.rotation.y=lerp_angle(master.rotation.y,atan2(-d.x,-d.y),minf(1.,dt*11))
  if not near or q.distance_to(here.move_toward(dest,.46))>.46:
   here=here.move_toward(dest,dt*1.28)
   act="Walk"
  if here==dest:
   travel.pop_front()
   if not travel:hold=TIMES[stage]
 else:
  master.rotation.y=lerp_angle(master.rotation.y,0.,minf(1.,dt*13))
  act=["Reach","Pump","Forge","Quench","Reach"][stage]
  hold-=dt
  if hold<=0:next()
 master.player.active=base.visible
 if not base.visible:return
 master.position=Vector3(here.x,0,here.y)
 if master.motion!=act:
  master.play(act)
  if act=="Walk" and stage in [2,3]:master.equip("steel")
 elif act=="Reach" and not master.player.is_playing():master.play("Idle")
 var op=user if use_id>=0 else master
 var ratio=op.player.current_animation_position/maxf(.01,op.player.current_animation_length) if op.player.current_animation!="" else 0.
 var power=(.5-.5*cos(TAU*ratio)) if op.motion=="Pump" else .4
 top.position.y=1.23-.35*power
 bellows.scale.y=(top.position.y-.78)/.29
 flame.light_energy=(.35+.33*power+.05*sin(v.link.clock*14.))
 billet.visible=op.motion=="Forge"
 if last<.55 and ratio>=.55:
  if op.motion=="Forge":sparks.restart()
  if op.motion=="Quench":steam.restart()
 last=ratio

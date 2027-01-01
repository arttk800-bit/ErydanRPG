extends Node3D
const HOME=Vector2(443.,456.)
const COLORS=["58b7e5","e47c46"]
var world
var people=[]
var st=SurfaceTool.new()
var blockers=[]
var markers=[]
func ground(p):
 return Vector3(p.x,world.flora.height(p),p.y)
func box(p,size,c,angle=0.):
 var axes=Basis(Vector3.FORWARD,angle)
 for n in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
  var a=Vector3.UP if n.y==0 else Vector3.RIGHT
  var b=n.cross(a)
  st.set_normal(axes*n)
  st.set_color(Color(c))
  for d in [-a-b,-a+b,a+b,-a-b,a+b,a-b]:
   st.add_vertex(p+axes*((n+d)*size*.5))
func finish(parent):
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=1.
 st.set_material(mat)
 var obj=MeshInstance3D.new()
 obj.mesh=st.commit()
 parent.add_child(obj)
 return obj
const Figure=preload("res://figure.gd")
const HOUSES=[Vector2(0,-10),Vector2(-14,-8),Vector2(15,-11),Vector2(29,-9)]
const PLACES=["Дом охотника","Изба ткачихи","Постоялый двор","Дом лесника"]
const GROVE=[Vector2(10,6),Vector2(14,9),Vector2(20,6),Vector2(24,11),Vector2(31,5),Vector2(-11,7),Vector2(-32,2)]
var huts=[]
var horses=[]
var npcs=[]
var trees=[]
var village_meshes={}
var logs=[]
var link
var inside=-1
var shops=[]
var shop_id=-1
const Smithy=preload("res://smithy.gd")
func shop_at(p):
 for j in shops.size():
  var q=shops[j].local(p)
  if absf(q.x)<4 and absf(q.y)<3.95:return j
 return -1
const InnTable=preload("res://inn_table.gd")
var card_desk
func card_seat():
 return spot(HOUSES[2]+InnTable.OFFSET+InnTable.SEAT)
func spot(v):return HOME+v*.01
func room(p):
 for i in huts.size():
  if huts[i].area.has_point(p):return i
 return -1
func foot(p):
 var v=ground(p)
 for shop in shops:
  var q=shop.local(p)
  if absf(q.x)<4 and absf(q.y)<=3.:v.y=shop.position.y;return v
  if absf(q.x)<1.32 and q.y>3. and q.y<5.:
   v.y=lerpf(shop.position.y,v.y,(q.y-3.)*.5)
   return v
 var i=room(p)
 if i>=0:v.y=huts[i].y
 else:
  for h in huts:
   var delta=(p-h.p)*100.
   if abs(delta.x)<1.25 and delta.y>=4. and delta.y<6.:
    v.y=lerpf(h.y,v.y,(delta.y-4.)*.5)
 return v
func block(c,s):
 blockers.append(Rect2(spot(c-s*.5),s*.01))
func house(i):
 var center=HOUSES[i]
 var p=spot(center)
 var base=ground(p)
 var w=[4,3,5,4][i]
 var y=base.y
 for x in [-w,w]:
  for z in [-4,4]:y=maxf(y,ground(p+Vector2(x,z)*.01).y)
 y+=.0014
 var root=Node3D.new()
 add_child(root)
 root.position=Vector3(p.x,y,p.y)
 root.scale=Vector3.ONE*.01
 var oak="50321f"
 var plaster=["c6a579","976541","d1b998","876143"][i]
 var top=["674433","967449","583831","62513d"][i]
 var rng=RandomNumberGenerator.new()
 rng.seed=i+165
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 box(Vector3(0,-.8,0),Vector3(w*2+.32,1.52,8.35),"635a4d")
 for j in 24:
  box(Vector3(0,-.058,-3.84+j*.333),Vector3(w*2,.115,.326),Color("8f6440").darkened(rng.randf()*.18))
 for j in 5:
  var h=(y-ground(p+Vector2(0,.06)).y)*100.
  box(Vector3(0,-h*(j+.5)/5.-.5,4.2+j*.4),Vector3(2.35,1.,.43),"776a54")
 for side in [-1,1]:
  box(Vector3(side*w,.28,0),Vector3(.32,.56,8.18),oak)
  box(Vector3(side*(w+1)*.5,.28,4),Vector3(w-1,.56,.31),oak)
  block(center+Vector2(side*w,0),Vector2(.6,8.))
  block(center+Vector2(side*(w+1)*.5,4),Vector2(w-1,.6))
 block(center+Vector2(0,-4),Vector2(w*2,.6))
 box(Vector3(0,.28,-4),Vector3(w*2,.56,.31),oak)
 finish(root)
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1,1]:
  box(Vector3(side*w,1.83,0),Vector3(.24,2.7,8.),plaster)
  box(Vector3(side*(w+1)*.5,1.83,4),Vector3(w-1,2.7,.24),plaster)
  for z in [-4.,-1.3,1.3,4.]:
   box(Vector3(side*w,1.62,z),Vector3(.34,3.24,.32),oak)
  for yy in [.63,2.82,3.15]:
   box(Vector3(side*w,yy,0),Vector3(.34,.16,8.35),oak)
  var x=side*(w+1)*.5
  box(Vector3(x,1.77,4.135),Vector3(1.33,1.38,.13),oak)
  for j in [-1,1]:
   box(Vector3(x+j*.21,1.78,4.262),Vector3(.069,1.25,.04),"8a623c")
   box(Vector3(x+j*.93,1.78,4.21),Vector3(.43,1.28,.1),"526049")
  box(Vector3(x,1.77,4.27),Vector3(1.23,.085,.054),oak)
  box(Vector3(x,1.04,4.24),Vector3(1.56,.14,.42),oak)
  box(Vector3(side*.96,1.32,4),Vector3(.2,2.64,.42),oak)
 box(Vector3(0,1.82,-4),Vector3(w*2,2.73,.27),plaster)
 box(Vector3(0,2.79,4),Vector3(2.,.84,.32),oak)
 for j in range(10):
  box(Vector3(-.84+j*.188,1.19,4.05),Vector3(.18,2.38,.21),"795033" if j%2 else "70452c")
 for yy in [.42,1.92]:
  box(Vector3(0,yy,4.18),Vector3(1.77,.13,.06),"342b24")
 box(Vector3(.46,1.12,4.22),Vector3(.14,.14,.1),"c89a44")
 for j in 14:
  var lenx=2.*w*(1.-j/14.)
  box(Vector3(0,3.18+j*.175,0),Vector3(lenx,.19,8.02),oak)
 for side in [-1,1]:
  var angle=atan(2.5/w)
  var lenx=sqrt(w*w+6.25)
  for row in 11:
   var t=(row+.5)/10.
   for j in 12:
    var z=-4.3+j*.78
    box(Vector3(side*w*t,5.79-2.5*t,z),Vector3(.109*lenx,.158,.792),Color(top).lightened(rng.randf()*.075),side*angle)
  for z in [-4.7,4.7]:
   box(Vector3(side*w*.55,4.36,z),Vector3(lenx*1.12,.19,.16),oak,side*angle)
 box(Vector3(0,5.85,0),Vector3(.28,.29,9.58),oak)
 box(Vector3(w-1,4.,-2.6),Vector3(.85,3.65,.83),"696359")
 box(Vector3(w-1,5.79,-2.6),Vector3(1.05,.26,1.),"484238")
 var roof=finish(root)
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1,1]:
  box(Vector3(side*(w+1)*.5,1.78,4.22),Vector3(1.13,1.18,.06),"354046")
 var glass=finish(root)
 glass.set_meta("hearth_glass",true)
 glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var pane=glass.mesh.surface_get_material(0)
 pane.emission=Color("ffb252")
 pane.emission_energy_multiplier=2.15
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Bed, woven rug, workbench, hearth, cupboard and stools.
 var x=1.-w
 box(Vector3(x,.26,-2.15),Vector3(1.54,.48,2.72),oak)
 box(Vector3(x,.57,-2.15),Vector3(1.46,.24,2.62),"cdb792")
 box(Vector3(x,.73,-1.73),Vector3(1.49,.18,1.84),["456064","8e4632","5e6339","76553a"][i])
 box(Vector3(x,.78,-3.03),Vector3(1.1,.24,.55),"ede0bb")
 block(center+Vector2(x,-2.),Vector2(1.5,2.9))
 box(Vector3(0,.018,.8),Vector3(2.5,.035,3.36),"823d2d")
 for z in [-.7,-.5,2.12,2.31]:box(Vector3(0,.04,z),Vector3(2.5,.014,.06),"d6ac64")
 if i==2:
  card_desk=InnTable.new()
  root.add_child(card_desk)
  card_desk.position=Vector3(InnTable.OFFSET.x,0,InnTable.OFFSET.y)
  card_desk.setup()
  block(center+InnTable.OFFSET,Vector2(3.3,1.94))
  for side in [-1,1]:
   for col in [-1,0,1]:
    if side==1 and col==0:continue
    block(center+InnTable.OFFSET+Vector2(.93*col,1.17*side),Vector2(.68,.64))
 else:
  for j in range(6):
   box(Vector3(-.75+j*.3,.85,-1.5),Vector3(.291,.13,1.),"a57c4d")
  for side in [-1,1]:
   for z in [-1.84,-1.16]:box(Vector3(.69*side,.44,z),Vector3(.12,.84,.12),oak)
   box(Vector3(side*1.22,.28,-1.5),Vector3(.43,.57,.45),oak)
  box(Vector3(.34,1.,-1.5),Vector3(.42,.175,.26),"ddb165")
  box(Vector3(-.43,1.07,-1.5),Vector3(.21,.32,.21),"875037")
  block(center+Vector2(0,-1.5),Vector2(2.8,1.))
 box(Vector3(w-1,.15,-2.6),Vector3(1.65,.32,1.9),"625b50")
 for j in [-1,1]:box(Vector3(w-1+j*.63,.68,-2.6),Vector3(.31,1.19,1.65),"75695b")
 box(Vector3(w-1,.76,-3.25),Vector3(1.54,1.52,.38),"514539")
 block(center+Vector2(w-1,-2.6),Vector2(1.65,1.8))
 box(Vector3(x,.42,2.6),Vector3(1.38,.84,.89),"70482c")
 for j in [-1,1]:box(Vector3(x+j*.43,.46,2.6),Vector3(.081,.92,.93),"38332d")
 block(center+Vector2(x,2.6),Vector2(1.48,1.))
 # Working corner on the east wall
 var bx=w-1.
 if i==0:
  for j in 5:box(Vector3(bx+.07*j,.75,1.3+j*.13),Vector3(.048,1.54,.046),"b48d54",.12)
  box(Vector3(bx,.34,1.55),Vector3(.44,.69,.78),"55311f")
 elif i==1:
  for j in [-1,1]:box(Vector3(bx,.87,1.7+j*.68),Vector3(.16,1.8,.14),oak)
  for yy in [.43,1.64]:box(Vector3(bx,yy,1.7),Vector3(.16,.18,1.6),"986234")
  for j in 12:box(Vector3(bx,.98,1.12+j*.104),Vector3(.06,1.2,.093),"b9844e" if j%3 else "923f2d")
 elif i==2:
  box(Vector3(bx-.47,.86,1.6),Vector3(1.38,.26,2.95),"92603b")
  for j in 4:
   box(Vector3(bx-.45,.47,.45+j*.76),Vector3(.34,.95,.28),oak)
   box(Vector3(bx-.4,1.17,.54+j*.68),Vector3(.26,.39,.27),"ae7751")
 else:
  for j in 4:
   for row in 3:box(Vector3(bx,.15+row*.31,1.04+j*.34),Vector3(1.12,.29,.32),"7d5236" if j%2 else "9e693c")
 block(center+Vector2(bx,1.6),Vector2(1.3,2.8))
 var furniture=finish(root)
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 5:box(Vector3(w-1+(j-2)*.15,.64,-2.34),Vector3(.14,.77-.1*abs(j-2),.24),"ff942a" if j%2 else "ffcf52",.18*(j-2))
 var flame=finish(root)
 var light=OmniLight3D.new()
 add_child(light)
 light.position=Vector3(p.x+(w-1)*.01,y+.012,p.y-.022)
 light.omni_range=.039
 light.light_color=Color("ff993a")
 light.shadow_enabled=false
 huts.append({"p":p,"y":y,"area":Rect2(p-Vector2(w,4)*.01,Vector2(w*2,8)*.01),"roof":roof,"glass":glass,"pane":pane,"stuff":furniture,"fire":flame,"light":light,"stove":spot(center+Vector2(w-1,-2.6))})
var trades=preload("res://trades.gd").new()
var lod=preload("res://distance.gd").new()
func setup(w):
 add_child(lod)
 world=w
 link=world.link
 for i in HOUSES.size():house(i)
 for i in 2:
  var actor=preload("res://person.gd").new()
  add_child(actor)
  actor.human(i,link.looks[i])
  actor.scale=Vector3.ONE*.01
  actor.rotation.y=1.19 if i==0 else -2.6
  people.append(actor)
  var horse=preload("res://steed.gd").new()
  add_child(horse)
  horse.scale=Vector3.ONE*.01
  horse.horse(i)
  horse.rotation.y=-1.24 if i==0 else 1.9
  horses.append(horse)
  var mark=Node3D.new()
  add_child(mark)
  markers.append(mark)
 yard()
 add_child(trades)
 trades.setup(self)
 var kit=preload("res://hamlet.glb").instantiate()
 for part in kit.get_children():village_meshes[str(part.name)]=part.mesh
 kit.free()
 var geo=FileAccess.open("res://smiths.bin",FileAccess.READ)
 for j in 4:
  var shop=Smithy.new()
  add_child(shop)
  shop.setup(self,j,geo)
  shops.append(shop)
 for i in 7:
  var npc=preload("res://person.gd").new()
  add_child(npc)
  npc.human(i+2)
  npc.profession=["Кузнец","Лесоруб","Разнорабочий","Лекарь","Маг","Плотник","Шахтёр"][i]
  npc.scale=Vector3.ONE*.01
  npcs.append(npc)
 for i in GROVE.size():
  var t=preload("res://wood/trees/GroveSpawner.gd").plant(self,i,ground(spot(GROVE[i])))
  trees.append(t)
  var logset=Node3D.new()
  add_child(logset)
  var stump=preload("res://gear/stump.glb").instantiate()
  logset.add_child(stump)
  stump.scale=Vector3.ONE*.71
  for j in 3:
   var log=preload("res://gear/timber.glb").instantiate()
   logset.add_child(log)
   log.position=Vector3(.78+.23*j,0,.11*j)
   log.rotation.y=1.55+j*.045
  logset.position=t.position
  logset.scale=Vector3.ONE*.01
  logset.hide()
  logs.append(logset)

# Register after static terrain, buildings, water and forest have populated both grids.
var tree_cells=[]
func register_grove():
 for i in trees.size():
  var c=link.cell(spot(GROVE[i]))
  tree_cells.append([c,link.walking.is_point_solid(c),link.mounted_grid.is_point_solid(c)])
  set_trunk(i,(link.cut & (1<<i))==0)

func set_trunk(i,standing):
 trees[i].set_standing(standing)
 var saved=tree_cells[i]
 link.walking.set_point_solid(saved[0],standing or saved[1])
 link.mounted_grid.set_point_solid(saved[0],standing or saved[2])

var falls={}
func scene_step(dt):
 inside=room(link.shown[link.mine])
 var hero=link.shown[link.mine]
 shop_id=shop_at(hero)
 if shop_id!=2:shops[2].loft.hide()
 for shop in shops:shop.step(dt,hero)
 people[link.mine].visible=not shops[2].loft.visible
 card_desk.visible=inside==2
 var close=lod.pixels>=30
 for i in huts.size():
  var h=huts[i]
  var open=i==inside
  h.roof.visible=not open
  h.glass.visible=not open
  if h.pane.emission_enabled!=link.lit[i]:h.pane.emission_enabled=link.lit[i]
  h.stuff.visible=open
  h.fire.visible=open and link.lit[i]
  h.light.visible=h.fire.visible
  if h.light.visible:h.light.light_energy=.037+.004*sin(link.clock*8.)
 jobs(dt,close)
 for i in trees.size():
  var down=(link.cut & (1<<i))!=0
  if down and not falls.has(i):
   falls[i]=0.
   set_trunk(i,false)
  if not down and falls.has(i):
   falls.erase(i)
   set_trunk(i,true)
   trees[i].rotation.z=0.
  if down and falls[i]<1.:
   var t=minf(1.,falls[i]+dt*.73)
   falls[i]=t
   var impact=minf(t/.83,1.)
   trees[i].rotation.z=-1.52*impact*impact+.095*sin(maxf(0.,t-.83)*PI/.17)
  trees[i].visible=not down or falls[i]<1.
  logs[i].visible=down and falls[i]>=.83
func pose(i,p,goal,dt,metres=0.):
 var actor=people[i]
 var horse=horses[i]
 var mounted=link.rider[i]
 var dir=goal-p
 var moving=(metres>.0001 or not link.paths[i].is_empty() if link.role!=2 else dir.length()>.0004) and actor.motion not in ["Sit","Lie","Seated","Lying","Rise","Stand","Lift","Lower"]
 if moving and link.role==2:actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-dir.x,-dir.y),1.-exp(-dt*16.))
 actor.position=foot(p)+Vector3.UP*(.0081 if mounted else 0.)
 if link.work[i]>0.:actor.rotation.y=PI
 var depth=world.shore.depth(p)
 var swimming=smoothstep(.86,1.43,depth) if not mounted else 0.
 actor.swim.mix_in=swimming
 actor.swim.phase+=dt*(4.8 if moving else 2.25)
 actor.animate(dt,moving and not mounted and swimming<.45,mounted,lod.pixels>=10,link.work[i]>0.)
 if lod.pixels<10:lod.emit_person(actor.position,actor.rotation.y,i,link.clock,moving,actor.motion)
 horse.position=ground(p if mounted else link.stable[i])
 if mounted:horse.rotation.y=actor.rotation.y
 var heading=Vector2(-sin(horse.rotation.y),-cos(horse.rotation.y))*.006
 var here=Vector2(horse.position.x,horse.position.z)
 var slope=atan2(world.flora.height(here+heading)-world.flora.height(here-heading),.012)
 horse.rotation.x=lerpf(horse.rotation.x,clampf(slope,-.39,.39),1.-exp(-dt*12.))
 if mounted:
  horse.stride(dt,metres)
  var lean=horse.effort*(.045+.105*smoothstep(3.,9.,horse.speed)+.039*sin(horse.gait-.5))
  actor.rotation.x=horse.rotation.x*.35-lean
  actor.position=horse.position+horse.seat+Vector3(0,.00024*horse.effort*(1.-cos(horse.gait*2.)),lean*.008).rotated(Vector3.UP,actor.rotation.y)
 else:
  var pitch=0.
  if world.options.values.art==1 and moving and link.work[i]<=0.:
   var axis=Vector2(-sin(actor.rotation.y),-cos(actor.rotation.y))*.005
   var grade=clampf((world.flora.height(p+axis)-world.flora.height(p-axis))*100.,-.5,.5)
   pitch=-smoothstep(.2,4.2,metres/maxf(dt,.001))*(.105+.14*grade)
  actor.rotation.x=lerpf(lerpf(actor.rotation.x,pitch,1.-exp(-dt*12.)),-.92 if moving else -.32,swimming)
  if swimming>0.:
   var theta=actor.rotation.x
   var afloat=world.shore.LEVEL-.014*cos(theta)+.00045*sin(actor.swim.phase*2.)
   actor.position.y=lerpf(actor.position.y,afloat,swimming)
   actor.position+=Vector3(0.,0.,-.011*sin(theta)*swimming).rotated(Vector3.UP,actor.rotation.y)
  horse.stride(dt,0.)
 markers[i].visible=moving
 markers[i].position=foot(goal)+Vector3.UP*.002

const ANVIL=Vector2(-2.6,1.7)
const STACK=Vector2(2.7,-1.2)
const YARD=Vector2(6.7,-1.2)
var stock=[]
var forge
var billet
var sparks
var delivery
var freight=[]
var woodtree
func prop(key,at,sz):
 var obj=load("res://gear/"+key+".glb").instantiate()
 add_child(obj)
 obj.position=ground(spot(at))
 obj.scale=sz*.01
 return obj
func yard():
 for loc in [ANVIL,ANVIL+Vector2(-1.9,0)]:
  var base=prop("stump",loc,Vector3(.79,.92,.79))
  var body=Node3D.new()
  add_child(body)
  body.position=base.position
  body.scale=Vector3.ONE*.01
  var iron=preload("res://gear/anvil.glb").instantiate()
  body.add_child(iron)
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  box(Vector3(0,.838,0),Vector3(.36,.035,.055),"ff7625")
  finish(body)
  if loc==ANVIL:forge=body
  block(loc,Vector2(.9,.42))
  var fire=OmniLight3D.new()
  body.add_child(fire)
  fire.position=Vector3(0,.91,0)
  fire.light_color=Color("ff793b")
  fire.omni_range=.005
  fire.light_energy=.043
  var fx=CPUParticles3D.new()
  body.add_child(fx)
  fx.position=Vector3(0,.87,0)
  fx.amount=9
  fx.lifetime=.29
  fx.one_shot=true
  fx.explosiveness=.97
  fx.direction=Vector3.UP
  fx.spread=71.
  fx.gravity=Vector3(0,-.08,0)
  fx.initial_velocity_min=.009
  fx.initial_velocity_max=.022
  fx.mesh=SphereMesh.new()
  fx.mesh.radius=.00013
  fx.mesh.height=.00029
  var glow=StandardMaterial3D.new()
  glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  glow.albedo_color=Color("ffaf45")
  fx.mesh.material=glow
  fx.emitting=false
  if loc==ANVIL:sparks=fx
  else:billet=fx
 for loc in [STACK,YARD]:
  for k in 4:
   var log=prop("timber",loc+Vector2(0,(k%3-1)*.23 if k<3 else 0.),Vector3.ONE)
   if k==3:log.position.y+=.002
   stock.append(log)
  block(loc,Vector2(1.9,.55))
 delivery=prop("timber",STACK,Vector3.ONE)
 delivery.position.y+=.004
 freight.append(delivery)
 for key in ["Crate","Sack"]:
  var package=prop(trades.CARGO[key],STACK,trades.SIZES[key])
  package.hide()
  freight.append(package)
 woodtree=MeshInstance3D.new()
 add_child(woodtree)
 woodtree.mesh=world.flora.types[3]
 woodtree.position=ground(spot(Vector2(-7,1.7)))
 woodtree.scale=Vector3.ONE*.021
func jobs(dt,close):
 var t=link.clock
 var phase=fposmod(t,12.)
 var pct=clampf((phase-1.)/4.,0.,1.) if phase<6. else clampf((11.-phase)/4.,0.,1.)
 var carrying=(phase>=1. and phase<5.) or (phase>=7. and phase<11.)
 var trip=int(t/12.)%3
 for j in 3:
  var package=freight[j]
  package.visible=not carrying if trip==j else true
  var end=phase>=5. and phase<11. if trip==j else false
  var place=(YARD if end else STACK)+Vector2([0.,-1.44,1.44][j],-.73 if j==0 else 0.)
  package.position=ground(spot(place))

 var worksite={"Кузнец":"Forge","Лесоруб":"Chop","Разнорабочий":"Load","Плотник":"Saw","Шахтёр":"Mine"}
 var phase_work=fposmod(t,34.)
 if phase_work>=15. and phase_work<25.:worksite["Кузнец"]="Quench"
 if phase_work>=25.:worksite["Кузнец"]="Pump"
 if fposmod(t,22.)>=11.:worksite["Лесоруб"]="Split"

 for i in npcs.size():
  var npc=npcs[i]
  npc.visible=close
  npc.player.active=close
  var n=worksite.get(npc.profession,"Idle")
  var point=Vector2.ZERO
  var direction=0.
  match npc.profession:
   "Лекарь":
    point=spot(Vector2(-.9,-2.3))
    direction=2.26
    n=["Dress","Drink","Eat","Idle"][int(t/4.)%4]
   "Маг":
    point=spot(Vector2(2,1.6))
    direction=-.9
    n=["Sign","CastL","CastR","CastBoth"][int(t/3.)%4]
   "Разнорабочий":
    point=spot(STACK.lerp(YARD,pct)+Vector2([0.,-1.44,1.44][trip],.91))
    direction=(-PI/2 if phase<6. else PI/2) if carrying else 0.
    npc.cargo=trades.LOADS[trip]
    n=["Carry","Crate","Sack"][trip] if carrying else "Reach"
   _:
    if not n in trades.JOBS[npc.profession]:continue
    if n=="Forge":point=spot(ANVIL+Vector2(-1.9,.69))
    elif n=="Chop":point=spot(Vector2(-7,2.53))
    else:point=trades.target(n)
    for k in 2:
     if link.goal[k].distance_to(point)<.005 or link.shown[k].distance_to(point)<.006:
      point-=Vector2(.013,-.005)
      n="Idle"
      break
  var goal=ground(point)
  if npc.position==Vector3.ZERO:npc.position=goal
  var walking=npc.position.distance_to(goal)>.0005 and i!=2
  if walking:
   var here=Vector2(npc.position.x,npc.position.z)
   if npc.get_meta("work_goal",Vector2.ZERO)!=point:
    npc.set_meta("work_goal",point)
    var route=link.path_between(here,point,link.walking)
    if route.is_empty():route.append(point)
    npc.set_meta("route",route)
   var path=npc.get_meta("route",[])
   var dest=path[0] if path.size() else point
   var next=here.move_toward(dest,dt*.014)
   if next==dest and path.size():
    path.pop_front()
    npc.set_meta("route",path)
   direction=atan2(here.x-dest.x,here.y-dest.y)
   npc.position=ground(next)
   n="Walk"
  else:
   npc.position=goal
   npc.set_meta("work_goal",point)
  npc.rotation.y=lerp_angle(npc.rotation.y,direction,minf(1.,dt*12.))
  if not close:
   lod.emit_person(npc.position,npc.rotation.y,i+2,t,walking or (i==2 and carrying),n)
   continue
  if npc.get_meta("job","")!=n:
   npc.set_meta("job",n)
   npc.play(n)
  elif not npc.player.is_playing() and n!="Idle":npc.play("Idle")
 if close:
  trades.effects(people+npcs)
  for pair in [[npcs[0],billet],[people[0],sparks],[people[1],sparks]]:
   var a=pair[0]
   if a.motion=="Forge" and absf(a.player.current_animation_position-.639)<dt*.55 and not pair[1].emitting:pair[1].restart()

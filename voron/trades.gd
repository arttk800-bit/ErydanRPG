extends Node3D
# Stations share the same contact point for the player and the village worker.
const JOBS={"Кузнец":["Forge","Pump","Quench"],"Лесоруб":["Chop","Split"],"Разнорабочий":["Load","Crate","Sack"],"Плотник":["Saw"],"Шахтёр":["Mine"]}
const NAMES=["Forge","Load","Saw","Mine","Split","Pump","Quench","Crate","Sack"]
const LOADS=["Load","Crate","Sack"]
const CARGO={"Load":"timber","Crate":"crate_a","Sack":"sack_open"}
const SIZES={"Load":Vector3.ONE,"Crate":Vector3(.64,.94,.98),"Sack":Vector3(1.65,2.28,1.33)}
const LOCS={"Forge":Vector2(-2.6,1.7),"Load":Vector2(2.7,-1.2),"Saw":Vector2(3.1,5.7),"Mine":Vector2(-9.35,6.15),"Split":Vector2(-6.6,4.35),"Pump":Vector2(-2.55,-1.15),"Quench":Vector2(-4.4,-1.15),"Crate":Vector2(.05,3.4),"Sack":Vector2(1.43,3.4)}
const REACH={"Load":.78,"Forge":.69,"Saw":.65,"Mine":1.03,"Split":.91,"Pump":.68,"Quench":.7}
var valley
var loads={}
var top
var intact
var halves
var piston
var steam
var dust
var chips
var offcut
var drop_at
var dropped_angle=0.
var pending_drop=""
var last_hit={}
func position_for(n):
 return loads[n].position if n in loads else valley.ground(valley.spot(LOCS[n]))
func target(n):
 var p=position_for(n)
 return Vector2(p.x,p.z+REACH.get(n,.68)*.01)
func scene(at):
 var r=Node3D.new()
 add_child(r)
 r.position=valley.ground(valley.spot(at))
 r.scale=Vector3.ONE*.01
 return r
func board(r,p,size,color,angle=0.):
 valley.st.begin(Mesh.PRIMITIVE_TRIANGLES)
 valley.box(Vector3.ZERO,size,color,angle)
 var piece=valley.finish(r)
 piece.position=p
 return piece
func particles(r,at,col,up=false):
 var fx=CPUParticles3D.new()
 r.add_child(fx)
 fx.position=at
 fx.amount=14
 fx.one_shot=true
 fx.lifetime=.58 if up else .37
 fx.emitting=false
 fx.explosiveness=.75
 fx.direction=Vector3.UP
 fx.spread=23 if up else 62
 fx.gravity=Vector3.UP*(.015 if up else -.09)
 fx.initial_velocity_min=.009
 fx.initial_velocity_max=.018 if up else .029
 fx.mesh=SphereMesh.new()
 fx.mesh.radius=.00045 if up else .00019
 fx.mesh.height=fx.mesh.radius*1.6
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 if up:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 fx.mesh.material=m
 return fx
func setup(v):
 valley=v
 loads.Load=v.stock[3]
 for n in ["Crate","Sack"]:
  var l=LOCS[n]

  loads[n]=v.prop(CARGO[n],l,SIZES[n])
  loads[n].position.y+=.00327 if n=="Crate" else .00375
  v.block(l,Vector2(.8,.41))
 begin_stock()
 v.prop("sacks_stack",Vector2(-1.1,3.4),Vector3.ONE*1.22)
 var saw=LOCS.Saw
 v.prop("sawhorse",saw,Vector3.ONE)
 v.block(saw,Vector2(2.13,.53))
 var r=scene(saw)
 board(r,Vector3(.608,.857,.075),Vector3(.98,.08,.245),"bb8750")
 offcut=board(r,Vector3(-.495,.857,.075),Vector3(1.19,.08,.245),"b7824e")
 chips=particles(r,Vector3(.11,.89,.075),"d6a565")
 v.prop("plank_pile",saw+Vector2(1.98,0),Vector3(.75,.87,.81))
 var split=LOCS.Split
 v.prop("stump",split,Vector3(.79,.83,.79))
 r=scene(split)
 intact=Node3D.new()
 r.add_child(intact)
 halves=Node3D.new()
 r.add_child(halves)
 for i in 2:
  for par in [intact,halves]:
   var o=load("res://gear/half"+str(i)+".glb").instantiate()
   par.add_child(o)
   o.position.y=.46
   o.rotation.y=PI/2
   if par==halves:o.position.x=(2*i-1)*.106
 halves.hide()
 v.block(split,Vector2(.68,.45))
 var mine=LOCS.Mine
 r=scene(mine)
 for j in 3:
  var b=v.prop("rock_set_1",mine+Vector2([0.,-.83,.69][j],[-.26,-.56,-.67][j]),Vector3.ONE*[.69,.49,.56][j])
  b.rotation.y=[.5,1.57,-.52][j]
 var vein=preload("res://gear/vein.glb").instantiate()
 r.add_child(vein)
 vein.position=Vector3(0,.61,.24)
 dust=particles(r,Vector3(0,.59,.27),"a99b85")
 v.block(mine+Vector2(0,-.32),Vector2(2.2,1.13))
 var pump=LOCS.Pump
 r=scene(pump)
 v.block(pump+Vector2(-.39,0),Vector2(1.56,.78))
 r.add_child(preload("res://gear/brazier.glb").instantiate())
 piston=preload("res://gear/pleats.glb").instantiate()
 r.add_child(piston)
 piston.position.y=.8
 top=preload("res://gear/lever.glb").instantiate()
 r.add_child(top)
 top.position.y=1.09
 var cool=LOCS.Quench
 v.prop("quenchvat",cool,Vector3.ONE)
 r=scene(cool)
 steam=particles(r,Vector3(0,.82,0),"cee3ef72",true)
 v.block(cool,Vector2(.69,.47))
func effects(actors):
 for a in actors:
  var n=a.motion
  if n not in NAMES:continue
  var ratio=a.player.current_animation_position/maxf(.01,a.player.current_animation_length)
  var before=last_hit.get(a,0.)
  last_hit[a]=ratio
  if n=="Pump":
   top.position.y=1.23-.35*(.5-.5*cos(TAU*ratio))
   piston.scale.y=(top.position.y-.78)/.29
  if n=="Split":
   intact.visible=ratio<.57
   halves.visible=not intact.visible
  if n=="Saw":offcut.rotation.z=-.026*sin(TAU*ratio)
  if before<.56 and ratio>=.56:
   if n=="Mine":dust.restart()
   if n=="Quench":steam.restart()
   if n=="Saw" :chips.restart()

var heat=0
var goods={}
var stacks={}
var carrying_node
var drop_stack=[]
var selected={}
func begin_stock():
 for n in LOADS:
  var obj=loads[n]
  stacks[n]=[]
  if n=="Load":
   for i in 3:stacks[n].append(valley.stock[i])
  else:
   var below=valley.prop(CARGO[n],LOCS[n],SIZES[n])
   stacks[n].append(below)
  stacks[n].append(obj)
  selected[n]=obj
  if n=="Load":arrange(stacks[n],valley.foot(valley.spot(LOCS.Load)),0.)
func arrange(group,base,angle):
 for i in group.size():
  var dz=[[0.],[-.108,.108],[-.216,0.,.216],[-.216,0.,.216,-.108],[-.216,0.,.216,-.108,.108],[-.216,0.,.216,-.108,.108,0.]][group.size()-1][i]
  var dy=[0.,0.,0.,.19,.19,.38][i]
  group[i].position=base+Vector3(0,dy,dz).rotated(Vector3.UP,angle)*.01
  group[i].rotation.y=angle
func restore(n):
 var obj=loads[n]
 obj.show()
 if not stacks[n].has(obj):stacks[n].append(obj)
 carrying_node=null
func choose_at(n,node):
 loads[n]=node
func take(n):
 carrying_node=loads[n]
 carrying_node.hide()
 stacks[n].erase(carrying_node)
func nearby_pile(n,p):
 var group=[]
 var best=.010 if n=="Load" else .007
 var center=p
 for obj in stacks[n]:
  var q=Vector2(obj.position.x,obj.position.z)
  if q.distance_to(p)<best:
   center=q
   best=q.distance_to(p)
 for obj in stacks[n]:
  if Vector2(obj.position.x,obj.position.z).distance_to(center)<.0049:group.append(obj)
 return group
func prepare_drop(n,p,angle):
 drop_stack=nearby_pile(n,p)
 if drop_stack.size()>=6:return false
 drop_at=valley.foot(p)
 dropped_angle=angle
 if drop_stack:
  var bottom=drop_stack[0]
  for o in drop_stack:
   if o.position.y<bottom.position.y:bottom=o
  drop_at=bottom.position
  dropped_angle=bottom.rotation.y
  var k=drop_stack.size()
  if n=="Load":
   drop_at=Vector3.ZERO
   var count=0
   for o in drop_stack:
    if o.position.y<=bottom.position.y+.0005:
     drop_at+=o.position
     count+=1
   drop_at/=count
  else:
   drop_at.y=drop_stack.map(func(o):return o.position.y).max()+(.00327 if n=="Crate" else .00375)
 return true
func put(n):
 var obj=loads[n]
 obj.position=drop_at
 obj.rotation.y=dropped_angle
 if n=="Load":arrange(drop_stack+[obj],drop_at,dropped_angle)
 obj.show()
 stacks[n].append(obj)
 carrying_node=null
 # Keep the most recently placed object selectable by tapping it.
 if stacks[n].size()>1:loads[n]=stacks[n][0]
 pending_drop=""
func highest(n,obj):
 var best=obj
 for o in stacks[n]:
  var d=Vector2(o.position.x-obj.position.x,o.position.z-obj.position.z)
  if d.length()<.005 and o.position.y>best.position.y:best=o
 return best
func produce(n,count):
 if not goods.has(n):goods[n]=0
 for j in count:
  var k=goods[n]
  goods[n]+=1
  if n=="Pump":continue
  if n=="Chop":
   var place=LOCS.Load
   var node=valley.prop("timber",place,Vector3.ONE)
   if not prepare_drop("Load",valley.spot(place),0.):
    node.position=valley.ground(valley.spot(place+Vector2(0,-1.-.24*(k%4))))+Vector3.UP*.002*int(k/4)
   else:arrange(drop_stack+[node],drop_at,dropped_angle)
   stacks.Load.append(node)
  elif n=="Mine":
   if k%3==0 and k<24:
    var o=valley.prop("oreheap",LOCS.Mine+Vector2(1.52,.57),Vector3.ONE*(.65+.035*k))
    o.position.y+=k*.00038
    o.rotation.y=k*.47
  elif k<18:
   var loc=LOCS[n]+Vector2(-1.27,.11)
   if n=="Forge":loc=LOCS[n]+Vector2(.79,.08)
   if n=="Split":loc=LOCS[n]+Vector2(.84,.15)
   if n=="Saw":loc=LOCS[n]+Vector2(1.92,-.32)
   var root=scene(loc)
   var dim=Vector3(1.22,.07,.16) if n=="Saw" else Vector3(.38,.057,.094)
   var tint="af7844" if n in ["Saw","Split"] else "838888"
   var shift=Vector3(0,.04+int(k/3)*dim.y,(k%3-1)*dim.z*1.1)
   board(root,shift,dim,tint)

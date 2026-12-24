extends RefCounted
var material=ShaderMaterial.new()
var shapes=[]
var tool
var shift=Vector3.ZERO
func _init():
 material.shader=preload("res://crowd.gdshader")
 for index in 6:
  var enemy=index%2==1
  var kind=index/2
  tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  var cloth="da4124" if enemy else "368ad6"
  var metal="cf7037" if enemy else "ced9ea"
  var face="869951" if enemy else "cc9e79"
  shift=Vector3.ZERO
  if kind==2:
   horse(cloth,enemy)
   shift=Vector3.UP*.61
  if kind==1:metal="684331" if enemy else "305165"
  for side in [-1,1]:
   tube(Vector3(side*(.244 if kind==2 else .081),0,0),.061,.074,.39,"392d29",5,Vector2(-1,side) if kind!=2 else Vector2.ZERO)
  tube(Vector3(0,.29,0),.171,.119,.27,cloth,7)
  tube(Vector3(0,.5,0),.145,.195,.235,"713734" if enemy else "526c91",7)
  tube(Vector3(0,.705,0),.189,.116,.067,cloth,7)
  tube(Vector3(0,.758,.02),.12,.116,.146,face,7)
  tube(Vector3(0,.861,.003),.153,.076,.114,metal,7)
  tube(Vector3(0,.975,.003),.075,.012,.038,metal,7)
  tube(Vector3(0,.856,.11),.069,.069,.025,"201c20",4)
  if kind==1:bow()
  elif kind==2:
   rod(Vector3(-.21,.52,.02),Vector3(-.21,.67,1.37),.029,.018,"c99052")
   rod(Vector3(-.21,.67,1.37),Vector3(-.21,.69,1.61),.065,0.,"e8e4da")
   rod(Vector3(.18,.55,.01),Vector3(.1,.4,.34),.066,.042,cloth)
  else:
   tube(Vector3(.19,.494,.127),.075,.077,.208,cloth,5)
   for j in 9:
    var a=TAU*j/9
    var z=TAU*(j+1)/9
    var ctr=Vector3(.188,.561,.247)
    var v=Vector3(cos(a),sin(a),0)
    var u=Vector3(cos(z),sin(z),0)
    tri(ctr+Vector3(0,0,.066),ctr+v*.193,ctr+u*.193,cloth,Vector2.ZERO)
    tri(ctr+v*.193,ctr+u*.193,ctr+u*.216,"c99c59",Vector2.ZERO)
    tri(ctr+v*.193,ctr+v*.216,ctr+u*.216,"c99c59",Vector2.ZERO)
   tube(Vector3(-.193,.523,.1),.072,.061,.16,cloth,5,Vector2.RIGHT)
   tube(Vector3(-.211,.566,.158),.03,.026,.186,"845634",5,Vector2.RIGHT)
   tube(Vector3(-.211,.72,.158),.087,.076,.034,"deb671",5,Vector2.RIGHT)
   tube(Vector3(-.211,.75,.158),.037,.012,.51,"ebead6",4,Vector2.RIGHT)
  tool.set_material(material)
  tool.index()
  shapes.append(tool.commit())
func tri(a,b,c,tint,uv):
 tool.set_color(Color(tint))
 var tint_rgb=Color(tint)
 tool.set_uv2(Vector2(tint_rgb.r,tint_rgb.g))
 tool.set_uv(Vector2(uv.x,uv.y if uv.x<-.5 else tint_rgb.b))
 tool.set_normal((b-a).cross(c-a).normalized())
 for p in [c,b,a]:tool.add_vertex(p+shift)
func tube(p,r,r2,h,tint,sides,uv=Vector2.ZERO):
 for j in sides:
  var a=TAU*j/sides
  var z=TAU*(j+1)/sides
  var v=Vector3(sin(a),0,cos(a))
  var u=Vector3(sin(z),0,cos(z))
  var q=p+Vector3.UP*h
  tri(p+v*r,p+u*r,q+u*r2,tint,uv)
  tri(p+v*r,q+u*r2,q+v*r2,tint,uv)
  tri(q,q+v*r2,q+u*r2,tint,uv)
func attach(b,cap):
 var node=MultiMeshInstance3D.new()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=shapes[b.kind*2+int(b.id==0)]
 mm.instance_count=cap
 mm.visible_instance_count=0
 node.multimesh=mm
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 b.node.add_child(node)
 b.batch=node
class Foot:
 var uid=0
 var title=""
 var leadership=0
 var skill=0
 var kills=0
 var wounds=0
 var max_hp=3
 var owner_index=0
 func merit():return leadership*2+skill+mini(kills,12)*4
 var kind=0
 var run=0.
 var aim=Vector2.UP
 var hp=3
 var last:Vector2
 var old_angle=0.
 var ready=0.
 var hit=-10.
 var swing=-10.
 var team=0
 var pos:Vector2
 var angle:float
 var phase:float
 var bias:float
 var vel=Vector2.ZERO
 var gait=0.
 var way=PackedVector2Array()
 var retry=0.
 var side=1.
 func _init(pt,axis,j):
  last=pt
  pos=pt
  angle=atan2(axis.x,axis.y)
  old_angle=angle
  phase=j*2.39
  bias=sin(j*27.42)
  side=signf(bias) if j else 1.

var budget=0
func nearby(nav,goal,base):
 if nav.dry(goal):return goal
 for k in 12:
  var pt=goal+Vector2.from_angle(k*2.4)*(.31+k*.105)
  if nav.dry(pt):return pt
 return base

func allowed(nav,pt,crossing):
 return nav.dry(pt) or (crossing and nav.kind(pt)==2)
func move(f,goal,axis,rate,dt,nav,occupied,cell):
 if dt<=0.:return
 var from=f.pos
 var crossing=not nav.frozen and nav.kind(from)==2
 f.retry-=dt
 if not f.way.is_empty():
  if f.pos.distance_squared_to(f.way[0])<.01:f.way.remove_at(0)
  if f.retry< -4.:f.way.clear()
 if budget>0 and f.retry<=0. and f.way.is_empty() and f.pos.distance_squared_to(goal)>5. and not nav.clear_segment(f.pos,goal):
  budget-=1
  f.retry=.95+absf(f.bias)*.7
  f.way=nav.plan(f.pos,goal,500)
  if not f.way.is_empty():f.way.remove_at(0)
  else:f.way=nav.escape(f.pos,goal)
 var dest=goal if f.way.is_empty() else f.way[0]
 var delta=dest-f.pos
 var wish=delta.limit_length(rate*.36)/.36
 f.vel=f.vel.lerp(wish,minf(1.,dt*10.))
 var length=minf(delta.length(),dt*f.vel.length())
 var dir=f.vel.normalized()
 var key=Vector2i((from/cell).round())
 occupied[key]-=1
 while length>.0005:
  var step=minf(.105,length)
  length-=step
  var next=f.pos+dir*step
  if not allowed(nav,next,crossing) or occupied.get(Vector2i((next/cell).round()),0)>0:
   if f.way.is_empty() and f.retry<=0. and budget>0 and not allowed(nav,next,crossing):
    budget-=1
    f.retry=.64+absf(f.bias)*.4
    f.way=nav.plan(f.pos,goal,130)
    if not f.way.is_empty():f.way.remove_at(0)
    else:f.way=nav.escape(f.pos,goal)
   var found=false
   for a in [.55,-.55,1.08,-1.08,1.52,-1.52,1.94,-1.94]:
    var steer=dir.rotated(a*f.side)
    next=f.pos+steer*step
    if not allowed(nav,next,crossing) or occupied.get(Vector2i((next/cell).round()),0)>0:continue
    if a<0.:f.side*=-1.
    found=true
    break
   if not found:break
  f.pos=next
 key=Vector2i((f.pos/cell).round())
 occupied[key]=occupied.get(key,0)+1
 var moved=f.pos-from
 var speed=moved.length()/dt
 var look=moved.normalized() if speed>.14 else axis
 f.angle=rotate_toward(f.angle,atan2(look.x,look.y),dt*4.3)
 f.phase+=moved.length()*(12.+f.bias)
 f.gait=move_toward(f.gait,minf(1.,speed*1.6),dt*6.)

func render(units,b,head,span,cap):
 var count=mini(cap,b.size)
 if not is_instance_valid(b.batch) or b.batch.multimesh.instance_count!=cap:
  if is_instance_valid(b.batch):b.batch.queue_free()
  attach(b,cap)
 var mm=b.batch.multimesh
 mm.visible_instance_count=count
 var scale=units.size_factor*clampf(span/62.,1.,2.85)
 var t=units.accumulator/units.TICK
 var leader_idx=b.feet.find(b.leader)
 var slot_idx=clampi(ceili(leader_idx*count/float(b.size)),0,count-1)
 for i in count:
  var f=b.leader if i==slot_idx else b.feet[i*b.size/count]
  var pt=f.last.lerp(f.pos,t)
  var turn=Basis(Vector3.UP,lerp_angle(f.old_angle,f.angle,t)).scaled(Vector3.ONE*scale*(1.+.055*f.bias))
  mm.set_instance_transform(i,Transform3D(turn,Vector3(pt.x,units.ground(pt),pt.y)))
  var clock=units.clock+units.accumulator
  mm.set_instance_custom_data(i,Color(fmod(f.phase,TAU),f.gait,maxf(0.,1.-absf(clock-f.swing-.16)*4.),maxf(0.,1.-(clock-f.hit)*3.)))
func rod(a,b,r,s,tint,uv=Vector2.ZERO,wide=1.):
 var axis=a.direction_to(b)
 var tangent=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
 var side=axis.cross(tangent)
 for i in 6:
  var u=i*TAU/6.
  var v=(i+1)*TAU/6.
  var p=tangent*cos(u)*wide+side*sin(u)
  var q=tangent*cos(v)*wide+side*sin(v)
  tri(a+p*r,a+q*r,b+p*s,tint,uv)
  tri(b+p*s,a+q*r,b+q*s,tint,uv)
  tri(a,a+p*r,a+q*r,tint,uv)
  tri(b,b+p*s,b+q*s,tint,uv)
func horse(cloth,enemy):
 var hide="79442e" if enemy else "544037"
 rod(Vector3(0,.66,-.52),Vector3(0,.7,.39),.225,.25,hide,Vector2.ZERO,1.14)
 rod(Vector3(0,.73,.27),Vector3(0,1.15,.52),.209,.123,hide)
 rod(Vector3(0,1.16,.5),Vector3(0,.985,.79),.14,.083,hide)
 rod(Vector3(0,.89,.16),Vector3(0,1.24,.46),.08,.04,"281e1b")
 rod(Vector3(0,.79,-.49),Vector3(0,.28,-.77),.08,.032,"291e1a")
 rod(Vector3(0,.7,-.29),Vector3(0,.7,.16),.251,.26,cloth)
 for side in [-1,1]:
  rod(Vector3(.065*side,1.23,.51),Vector3(.086*side,1.36,.49),.04,.005,hide)
  for z in [-1,1]:
   var knee=Vector3(.134*side,.31,.34*z)
   var hoof=Vector3(.129*side,.035,.39*z)
   rod(Vector3(.144*side,.63,.345*z),knee,.096,.051,hide)
   rod(knee,hoof,.053,.043,hide,Vector2(-1,side*z))
   tube(hoof,.065,.044,.082,"211b19",5,Vector2(-1,side*z))
func bow():
 for sign_y in [-1,1]:
  var middle=Vector3(.166,.59,.395)
  var elbow=middle+Vector3(0,sign_y*.29,-.06)
  var tip=middle+Vector3(0,sign_y*.48,-.205)
  rod(middle,elbow,.03,.024,"d8a659")
  rod(elbow,tip,.024,.01,"b18143")
  rod(tip,Vector3(.12,.59,.12),.007,.007,"e0cc9e")
 rod(Vector3(.18,.62,.08),Vector3(.166,.59,.39),.06,.04,"875c37")
 rod(Vector3(-.16,.63,0),Vector3(.12,.59,.12),.05,.04,"78432c",Vector2(2,0))
 rod(Vector3(-.12,.33,-.18),Vector3(.16,.84,-.19),.084,.093,"6c4223")
 for i in 3:rod(Vector3(.12+i*.045,.75,-.18),Vector3(.24+i*.045,.97,-.19),.016,.02,"efe5b8")
func fallen(index):
 shift=Vector3.ZERO
 tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var tint="962d22" if index%2 else "255386"
 var blood="641d19"
 for i in 11:
  var a=i*TAU/11.
  var z=(i+1)*TAU/11.
  tri(Vector3.ZERO,Vector3(cos(a)*.37,0,sin(a)*.45)*(.9+.16*sin(i*7.)),Vector3(cos(z)*.37,0,sin(z)*.45)*(.9+.16*sin((i+1)*7.)),blood,Vector2.ZERO)
 for side in [-1,1]:
  rod(Vector3(side*.07,.069,.11),Vector3(.17*side,.044,.54),.076,.048,"3c3028")
  rod(Vector3(.13*side,.09,-.17),Vector3(.38*side,.053,side*.12),.061,.044,tint)
 rod(Vector3(0,.11,.14),Vector3(0,.114,-.24),.135,.19,tint,Vector2.ZERO,.66)
 rod(Vector3(0,.107,-.25),Vector3(.025,.109,-.45),.107,.11,"655f51")
 if index/2==1:
  for side in [-1,1]:rod(Vector3(-.57,.04,.18),Vector3(-.35,.037,.18+side*.46),.029,.013,"c09157")
 else:
  rod(Vector3(.5,.041,.19),Vector3(.75,.041,-.47 if index<4 else -.96),.037,.018,"c4c0ac" if index<4 else "ac763c")
  rod(Vector3(.5,.041,.19),Vector3(.45,.041,.36),.033,.034,"845837")
  if index<2:
   tube(Vector3(-.53,.022,.1),.213,.21,.045,"966532",7)
   tube(Vector3(-.53,.067,.1),.184,.18,.018,tint,7)
 tool.set_material(material)
 tool.index()
 return tool.commit()

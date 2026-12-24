extends RefCounted
var material=ShaderMaterial.new()
var shapes=[]
var tool
func _init():
 material.shader=preload("res://crowd.gdshader")
 for enemy in [false,true]:
  tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  var cloth="da4124" if enemy else "368ad6"
  var metal="cf7037" if enemy else "ced9ea"
  var face="869951" if enemy else "cc9e79"
  for side in [-1,1]:
   tube(Vector3(side*.081,0,0),.061,.074,.39,"392d29",5,Vector2(-1,side))
  tube(Vector3(0,.29,0),.171,.119,.27,cloth,7)
  tube(Vector3(0,.5,0),.145,.195,.235,"713734" if enemy else "526c91",7)
  tube(Vector3(0,.705,0),.189,.116,.067,cloth,7)
  tube(Vector3(0,.758,.02),.12,.116,.146,face,7)
  tube(Vector3(0,.861,.003),.153,.076,.114,metal,7)
  tube(Vector3(0,.975,.003),.075,.012,.038,metal,7)
  tube(Vector3(0,.856,.11),.069,.069,.025,"201c20",4)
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
 for p in [c,b,a]:tool.add_vertex(p)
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
 mm.mesh=shapes[int(b.id==0)]
 mm.instance_count=cap
 mm.visible_instance_count=0
 node.multimesh=mm
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 b.node.add_child(node)
 b.batch=node
class Foot:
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
  pos=pt
  angle=atan2(axis.x,axis.y)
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
 var gap=units.spacing
 var style=b.style if b.style else units.formation
 if not style:style=4 if count>24 else 1+b.team%4
 var width=clampi(ceili(sqrt(count)*1.12),1,38)
 if style<3:width=mini(width,maxi(style,ceili(count/42.)))
 var clock=units.clock
 var dt=clampf(clock-b.get("tick",clock),0.,.5)
 b.tick=clock
 if not b.has("feet"):b.feet=[]
 var feet=b.feet
 if feet.size()>count:feet.resize(count)
 var cell=gap*.63
 var occupied={}
 for f in feet:
  var key=Vector2i((f.pos/cell).round())
  occupied[key]=occupied.get(key,0)+1
 var nav=units.nav
 b.tail_ice=false
 var axis=Vector2.RIGHT
 var side=Vector2.DOWN
 var pos=head
 var left=0.
 var right=0.
 var front=b.front if b.reform>0. else 0
 var files=maxi(front,ceili(sqrt(count)*.84))
 var lateral=Vector2.ZERO
 if front:lateral=Vector2(-b.line.y,b.line.x)
 for j in count:
  var rank=j/width
  if j%width==0:
   var d=b.distance-b.direction*rank*gap
   pos=units.sample_at(b,d)
   var tangent=units.sample_at(b,d+1.4)-units.sample_at(b,d-1.4)
   if tangent.length_squared()>.001:axis=tangent.normalized()*b.direction
   side=Vector2(-axis.y,axis.x)
   left=0.
   right=0.
   for n in ceili(width*gap*2.5):
    if not nav.dry(pos-side*(left+.2)):break
    left+=.2
   for n in ceili(width*gap*2.5):
    if not nav.dry(pos+side*(right+.2)):break
    right+=.2
  var across=j%width-(mini(width,count-rank*width)-1)*.5
  var space=left if across<0. else right
  var ratio=minf(1.,space/maxf(.01,gap*(width-1)*.5))
  var goal=pos+side*gap*(across*ratio+.13*sin(j*13.47))-axis*gap*(.2*cos(j*32.1)+(1.-ratio)*absf(across)*.63)
  if style==3:goal-=axis*absf(across)*gap*.76
  var swing=0.
  var hit=0.
  var look=axis
  if front:
   var row=0 if j<front else 1+(j-front)/files
   var lane=j if row==0 else (j-front)%files
   var cols=mini(front,b.size) if row==0 else files
   var pair=lane if b.id>0 else cols-1-lane
   var point=b.meet-b.axis*(.46+row*.88)*units.size_factor+lateral*(pair-(cols-1)*.5)*.88*units.size_factor
   if row==0 and b.fighting:
    var phase=fposmod(clock-b.start_time-1.28-units.delay_for(pair)+(.59 if b.id==0 else 0.),1.18)
    swing=maxf(0.,1.-minf(phase,1.18-phase)*4.8)
    var elapsed=clock-b.hits[pair]
    if elapsed<.27:hit=1.+elapsed/.27
    elif elapsed<.55:point-=b.axis*(.55-elapsed)*units.size_factor*2.7
    point+=b.axis*swing*.07
   goal=goal.lerp(point,b.reform)
   look=b.axis
  if not nav.dry(pos):pos=head
  if not nav.frozen and pos!=head and nav.kind(pos.lerp(goal,.5))==2:goal=pos
  if not nav.dry(goal):
   goal=nearby(nav,goal,pos)
   if goal==pos:goal=units.sample_at(b,b.distance-b.direction*(rank+float(j%width)/width)*gap)
  if not nav.dry(goal):goal=pos
  if j>=feet.size():
   var foot=Foot.new(goal,look,j)
   feet.append(foot)
   var key=Vector2i((goal/cell).round())
   occupied[key]=occupied.get(key,0)+1
  var f=feet[j]
  if nav.kind(f.pos)==0:
   f.pos=goal
   f.way.clear()
   var key=Vector2i((goal/cell).round())
   occupied[key]=occupied.get(key,0)+1
  var rate=(3.5 if front else b.speed*1.54+minf(1.6,f.pos.distance_to(goal)*.34))*(1.+.085*f.bias)
  move(f,goal,look,rate,dt,nav,occupied,cell)
  if nav.kind(f.pos)==2:b.tail_ice=true
  var turn=Basis(Vector3.UP,f.angle).scaled(Vector3.ONE*scale*(1.+.055*f.bias))
  mm.set_instance_transform(j,Transform3D(turn,Vector3(f.pos.x,units.ground(f.pos),f.pos.y)))
  mm.set_instance_custom_data(j,Color(fmod(f.phase,TAU),f.gait,swing,hit))

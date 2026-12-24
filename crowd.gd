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
# Follow connected dry ground from the centre of each rank.
func extent(terrain,origin,delta,length):
 var stop=length
 for i in range(1,length+1):
  if terrain.height(origin+delta*i)<.14:
   stop=i-1
   break
 return stop
func render(units,b,head,span,cap):
 var count=mini(cap,b.size)
 if not is_instance_valid(b.batch) or b.batch.multimesh.instance_count!=cap:
  if is_instance_valid(b.batch):b.batch.queue_free()
  attach(b,cap)
 var mm=b.batch.multimesh
 mm.visible_instance_count=count
 var scale=units.size_factor*clampf(span/62.,1.,2.85)
 var gap=maxf(units.spacing,scale*.86)
 var style=b.style if b.style else units.formation
 if not style:style=4 if count>24 else 1+b.team%4
 var width=clampi(ceili(sqrt(count)*1.12),1,38)
 if style<3:width=mini(width,maxi(style,ceili(count/42.)))
 if style==3:width=maxi(2,width)
 var dir=(units.sample_at(b,b.distance+.35)-units.sample_at(b,b.distance-.35)).normalized()*b.direction
 if dir.length_squared()<.1:dir=Vector2.RIGHT
 var side=Vector2(-dir.y,dir.x)
 var clock=units.clock
 var axis=dir
 var pos=head
 var rot=Basis(Vector3.UP,atan2(dir.x,dir.y)).scaled(Vector3.ONE*scale)
 var front=b.front if b.reform>0. else 0
 var advance=0 if b.hold else 1
 var flank=Vector2.ZERO
 var max_depth=extent(units.flora,head,-dir*gap,ceili(float(count)/width)) if count>24 else 0
 var rear=Vector2.ZERO
 var limits=Vector2.ZERO
 var lateral=Vector2.ZERO
 var depth=0
 var file_width=front
 var mirror=1.
 if front>0:
  lateral=Vector2(-b.line.y,b.line.x)
  mirror=-1. if side.dot(lateral)<0. else 1.
  file_width=maxi(front,ceili(sqrt(count)*.84))
  if front==file_width and style==4:width=front
  depth=extent(units.flora,b.meet,-b.axis*scale*.84,ceili(float(count)/file_width)+1)
 for j in count:
  var rank=j/width
  var across=j%width-(mini(width,count-rank*width)-1)*.5
  if j%width==0:
   var back=rank*gap
   var d=b.distance-b.direction*back
   pos=units.sample_at(b,d) if count<=24 or rank>max_depth else head-dir*back
   axis=(units.sample_at(b,d+.35)-units.sample_at(b,d-.35)).normalized()*b.direction
   if count>24 or axis.length_squared()<.1:axis=dir
   side=Vector2(-axis.y,axis.x)
   rot=Basis(Vector3.UP,atan2(axis.x,axis.y)).scaled(Vector3.ONE*scale)
   var dist=ceili(width*.5)
   flank=Vector2(extent(units.flora,pos,-side*gap,dist),extent(units.flora,pos,side*gap,dist))
  var safe=clampf(across,-flank.x,flank.y)
  if safe!=across:safe*=.5+.49*absf(across)/(width*.5)
  var pt=pos+side*safe*gap
  if style==3:pt-=axis*absf(across)*gap*.76
  if units.flora.height(pt)<.13:
   pt=pos+side*across*gap*.44
   if units.flora.height(pt)<.13:pt=units.sample_at(b,b.distance-b.direction*(rank+float(j%width)/width)*gap)
  var turn=rot
  var swing=0.
  var hit=0.
  var moving=float(advance)
  if front>0:
   var row=0 if j<front else 1+(j-front)/file_width
   var lane=j if row==0 else (j-front)%file_width
   var cols=front if row==0 else file_width
   var offset=lane-(cols-1)*.5
   var active_cols=mini(front,b.size) if row==0 else cols
   offset=(lane-(active_cols-1)*.5)*mirror
   var pair=lane if mirror>0 else active_cols-1-lane
   if lane==0:
    rear=b.meet-b.axis*(.46+minf(row,depth)*.84)*scale
    var extent_n=ceili(cols*.5)
    limits=Vector2(extent(units.flora,rear,-lateral*.88*scale,extent_n),extent(units.flora,rear,lateral*.88*scale,extent_n))
   var space=clampf(offset,-limits.x,limits.y)
   if space!=offset:space*=.5+.48*absf(offset)/(cols*.5)
   var goal=rear+lateral*space*.88*scale
   if row>depth:goal=pt
   if row>0:
    goal+=lateral*sin(j*27.42)*.07*scale
    goal+=b.axis*cos(j*13.47)*.066*scale
   if row==0 and b.fighting:
    var phase=fposmod(clock-b.start_time-1.28-units.delay_for(pair),1.18)
    var strike=fposmod(phase+(.59 if b.id==0 else 0.),1.18)
    swing=maxf(0.,1.-minf(strike,1.18-strike)*4.8)
    var elapsed=clock-b.hits[pair]
    hit=maxf(0.,1.-elapsed*3.6)
    if elapsed<.55:
     if elapsed<.27:
      hit=1.+elapsed/.27
     else:
      moving=1.
      goal-=b.axis*(.55-elapsed)*scale*2.7
    goal+=b.axis*(swing*.073-hit*.05)*scale
    goal+=lateral*sin(clock*4.+lane)*.031*scale
   # Rotate the rank around its centre, keeping soldiers in lateral order.
   var dest=pt.lerp(goal,b.reform)
   if mirror>0. and row==0 and front==width and absf(offset)>1. and b.reform<1.:
    var pivot=head.lerp(b.meet-b.axis*.46*scale,b.reform)
    var arc=side.rotated(side.angle_to(lateral)*b.reform)
    dest=pivot+arc*lerpf(safe*gap,space*.88*scale,b.reform)

   if units.flora.height(dest)>.12:pt=dest
   var heading=axis.lerp(b.axis,b.reform)
   turn=Basis(Vector3.UP,atan2(heading.x,heading.y)).scaled(Vector3.ONE*scale)
   if row>0 or not b.fighting or clock-b.hits[pair]>=.55:moving=1.-b.reform
  var height=units.ground(pt)
  mm.set_instance_transform(j,Transform3D(turn,Vector3(pt.x,height,pt.y)))
  mm.set_instance_custom_data(j,Color(fmod(j*2.39,TAU),moving,swing,hit))

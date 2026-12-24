extends Node3D
const CLOTH=["c43f28","387bc2","cf902b","528057","914369"]
var flora
var night=0.
var bands=[]
var size_factor=1.
var spacing=.89
var shadows=true
var snow=0.
func resize_bands(number):
 for id in bands.size():
  var b=bands[id]
  var n=number if number>0 else 5+(id*3)%5
  if b.size==n:continue
  b.size=n
  if b.node!=null:
   b.node.queue_free()
   b.node=null
   b.actors.clear()
var costumes=[]
var flags=[]
var boot:Mesh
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
 tube(0,.27,0,.205,.157,.29,col)
 tube(0,.49,0,.181,.207,.19,Color("584133"))
 tube(0,.62,0,.224,.128,.116,col)
 tube(0,.72,0,.114,.135,.134,Color("bd9064"))
 tube(0,.818,0,.17,.138,.07,Color("525b60"))
 tube(0,.88,0,.137,.055,.104,Color("b8b8ac"))
 tube(.188,.32,0,.058,.068,.3,Color("543726"))
 tube(.224,.083,.045,.02,.018,1.05,Color("93643b"),5)
 tube(.224,1.127,.045,.05,.003,.164,Color("d5d9d4"),5)
 tube(-.21,.34,0,.076,.068,.28,Color("868b86"))
 for j in 10:
  var a=j*TAU/10
  var b=a+TAU/10
  var o=Vector3(-.237,.473,.01)
  face(o-Vector3(.055,0,0),o+.203*Vector3(0,cos(a),sin(a)),o+.203*Vector3(0,cos(b),sin(b)),col if j%2 else Color("b49561"))
 costumes.append(finish())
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
 cloth.vertex_color_use_as_albedo=true
 cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
 for c in CLOTH:kit(Color(c))
 start_mesh()
 tube(0,-.31,0,.062,.073,.32,Color("32251e"),5)
 tube(0,-.31,.04,.079,.065,.09,Color("231c19"),5)
 boot=finish()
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

func piece(parent,mesh):
 var part=MeshInstance3D.new()
 part.mesh=mesh
 parent.add_child(part)
 return part
func spawn(b):
 b.node=Node3D.new()
 add_child(b.node)
 b.flag=piece(b.node,flags[b.team])
 b.light=OmniLight3D.new()
 b.light.light_color=Color("ff9c4a")
 b.light.omni_range=5.5
 b.light.omni_attenuation=1.5
 b.node.add_child(b.light)
 for j in b.size:
  var body=piece(b.node,costumes[b.team])
  for side in [-1,1]:
   var leg=piece(body,boot)
   leg.position=Vector3(.082*side,.31,0)
  var shade=piece(body,footprint)
  shade.top_level=true
  shade.extra_cull_margin=3.
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  b.actors.append(body)

func sample_at(b,d):
 return b.path.sample_baked(fposmod(d,b.length))

func advance(delta,focus,span):
 for b in bands:
  b.distance=fposmod(b.distance+delta*b.speed,b.length)
  var head=sample_at(b,b.distance)
  if span>380. or head.distance_to(focus)>span*.95+b.size*spacing+2.:
   if b.node!=null:
    b.node.queue_free()
    b.node=null
    b.actors.clear()
   continue
  if b.node==null:spawn(b)
  var base=Vector3(head.x,flora.height(head)+.035*snow,head.y)
  b.flag.position=base
  b.flag.scale=Vector3.ONE*size_factor*clampf(span/39.,1.,6.5)
  b.flag.rotation.y=get_viewport().get_camera_3d().rotation.y
  b.light.visible=night>.01 and span<88.
  b.light.position=base+Vector3.UP
  b.light.light_energy=night*(3.4+.22*sin(b.distance*14.))
  for j in b.size:
   var actor=b.actors[j]
   actor.scale=Vector3.ONE*size_factor
   actor.visible=span<108.
   if not actor.visible:
    actor.get_child(2).visible=false
    continue
   var along=b.distance-j*spacing
   var pt=sample_at(b,along)
   var dir=sample_at(b,along+.27)-sample_at(b,along-.27)
   var phase=along*9.+j*.3
   actor.position=Vector3(pt.x,flora.height(pt)+.035*snow+.028*size_factor*absf(sin(phase)),pt.y)
   actor.get_child(2).position=Vector3(pt.x,actor.position.y,pt.y)
   actor.get_child(2).visible=shadows and span<80.
   actor.rotation.y=atan2(dir.x,dir.y)
   actor.get_child(0).rotation.x=.55*sin(phase)
   actor.get_child(1).rotation.x=-.55*sin(phase)

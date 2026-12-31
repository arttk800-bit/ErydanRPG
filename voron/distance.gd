extends Node3D
# Shared instanced walk poses for humanoids, independent of their near rig.
var groups=[]
var counts=PackedInt32Array()
var pixels=0.
var detail=1
var eye:Transform3D
var half_size:Vector2
var perspective=false
var slope=Vector2.ZERO
var colors=[Color("d1a783"),Color("8bb6ce"),Color("659875"),Color("c07a59"),Color("e2cba2")]
const WORK=["Forge","Mine","Chop","Saw","Pump","Quench","Carry","Split","Crate","Sack","Sign","Dress","Drink","Eat"]
func _ready():
 var f=FileAccess.open("res://walkers.bin",FileAccess.READ)
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=1.
 for k in 18+6*WORK.size():
  if k==18:f=FileAccess.open("res://workposes.bin",FileAccess.READ)
  var nv=f.get_32()
  var ni=f.get_32()
  var data=f.get_buffer(nv*36).to_float32_array()
  var v=PackedVector3Array()
  var normals=PackedVector3Array()
  var cols=PackedColorArray()
  for i in range(0,data.size(),9):
   v.append(Vector3(data[i],data[i+1],data[i+2]))
   normals.append(Vector3(data[i+3],data[i+4],data[i+5]))
   cols.append(Color(data[i+6],data[i+7],data[i+8]))
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=v
  arrays[Mesh.ARRAY_NORMAL]=normals
  arrays[Mesh.ARRAY_COLOR]=cols
  arrays[Mesh.ARRAY_INDEX]=f.get_buffer(ni*4).to_int32_array()
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  mesh.surface_set_material(0,mat)
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.use_colors=true
  m.mesh=mesh
  m.instance_count=224 if k<18 else 12
  m.visible_instance_count=0
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=m
  inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(inst)
  groups.append(m)
 counts.resize(groups.size())
func begin(world):
 counts.fill(0)
 var cam=world.camera
 eye=cam.global_transform.affine_inverse()
 perspective=cam.projection==Camera3D.PROJECTION_PERSPECTIVE
 slope=Vector2(1.,1./world.vp.size.aspect())*tan(deg_to_rad(cam.fov*.5))
 half_size=Vector2(cam.size*.5,cam.size*.5/world.vp.size.aspect())+Vector2(.014,.017)
 pixels=.0176*world.get_viewport().get_visible_rect().size.x/maxf(.001,cam.size)
 if pixels>70:detail=0
 elif pixels<1.45:detail=3
 elif pixels<8:detail=2
 elif pixels>10 and pixels<62:detail=1
 elif detail==3 and pixels>1.9:detail=2
func onscreen(p):
 var v=eye*(p+Vector3.UP*.009)
 if perspective:return v.z<.02 and absf(v.x)<-v.z*slope.x+.022 and absf(v.y)<-v.z*slope.y+.026
 return absf(v.x)<half_size.x and absf(v.y)<half_size.y
func emit_person(p,angle,id,phase,moving,job=""):
 if detail==3 or not onscreen(p):return
 var low=detail==2
 var n=4 if low else 12
 var k=(13 if low else 0)+(1+int(fposmod(phase,1.)*n) if moving else 0)
 var job_id=WORK.find(job)
 if job_id>=0:k=18+job_id*6+int(fposmod(phase*.76,1.)*6.)
 var i=counts[k]
 var m=groups[k]
 if i>=m.instance_count:return
 var t=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*(.00965 if id%2 else .01)),p)
 m.set_instance_transform(i,t)
 m.set_instance_color(i,colors[id%colors.size()])
 counts[k]+=1
func finish():
 for k in groups.size():
  if groups[k].visible_instance_count!=counts[k]:groups[k].visible_instance_count=counts[k]

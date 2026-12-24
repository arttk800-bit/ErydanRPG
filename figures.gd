extends RefCounted
const PEOPLE=["Warden","Ranger","Shieldmaiden","Huntress"]
const GOBLINS=["GoblinGuard","GoblinScout"]
const WOLVES=["Wolf","SnowWolf"]
const BEARS=["BrownBear","BlackBear"]
var shapes={}
var offsets={}
func vec(bytes,k):
 return Vector3(bytes.decode_float(k),bytes.decode_float(k+4),bytes.decode_float(k+8))
func _init():
 load_parts("res://figures.bin")
 load_parts("res://armor.bin")
func load_parts(path):
 var f=FileAccess.open(path,FileAccess.READ)
 var material=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.roughness=.86
 while f.get_position()<f.get_length():
  var name=f.get_buffer(24).get_string_from_ascii()
  var scale=.54 if name!="Wayfarer" else 1.
  if path=="res://figures.bin" and name.get_slice("_",0) in PEOPLE:
   f.seek(f.get_position()+12)
   var skip=f.get_32()
   f.seek(f.get_position()+39*skip)
   continue
  offsets[name]=vec(f.get_buffer(12),0)*scale
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for t in f.get_32():
   var color=Color8(f.get_8(),f.get_8(),f.get_8())
   var raw=f.get_buffer(36)
   var v=[vec(raw,0),vec(raw,12),vec(raw,24)]
   var normal=(v[2]-v[0]).cross(v[1]-v[0]).normalized()
   if normal.length_squared()<.5:continue
   st.set_color(color)
   st.set_normal(normal)
   for p in v:st.add_vertex(p*scale)
  st.index()
  st.set_material(material)
  shapes[name]=st.commit()
func mesh(parent,key):
 var part=MeshInstance3D.new()
 part.mesh=shapes[key]
 parent.add_child(part)
 part.position=offsets[key]
 return part
func actor(parent,key):
 var suffix="2" if key in PEOPLE else ""
 var root=mesh(parent,key+suffix)
 mesh(root,key+"_L"+suffix)
 mesh(root,key+"_R"+suffix)
 if suffix!="":
  root.set_meta("type",key)
  root.set_meta("lod",2)
 return root
func walk(root,phase,amount):
 root.get_child(0).rotation.x=amount*sin(phase)
 root.get_child(1).rotation.x=-amount*sin(phase)

# Orthographic projection. Change detail by on-screen height, with hysteresis.
func detail(root,height):
 if not root.has_meta("lod"):return
 var prev=int(root.get_meta("lod"))
 var level=0 if height>(58 if prev==0 else 68) else (1 if height>(17 if prev<2 else 22) else 2)
 if prev==level:return
 var key=root.get_meta("type")
 var suffix=str(level)
 root.mesh=shapes[key+suffix]
 root.get_child(0).mesh=shapes[key+"_L"+suffix]
 root.get_child(1).mesh=shapes[key+"_R"+suffix]
 root.set_meta("lod",level)

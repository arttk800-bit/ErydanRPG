@tool
extends Node3D
## Each limb pivots at its joint. Front is +Z, soles are at y=0.
enum BodyType { MALE, FEMALE }
enum HairStyle { BALD, SHORT_CROP, LONG_FLOW, BRAIDS, TOP_KNOT }
enum BeardStyle { NONE, STUBBLE, SHORT_BEARD, LONG_VIKING, BRAIDED_BEARD }

@export var body_type:BodyType=BodyType.MALE:
 set(value):
  body_type=value
  _schedule()

@export_range(0,3) var face_style:int=0:
 set(value):
  face_style=clampi(value,0,3)
  _schedule()

@export var hair_style:HairStyle=HairStyle.LONG_FLOW:
 set(value):
  hair_style=value
  _schedule()

@export var beard_style:BeardStyle=BeardStyle.LONG_VIKING:
 set(value):
  beard_style=value
  _schedule()

@export var skin_color:Color=Color("deb38f"):
 set(value):
  skin_color=value
  _schedule()

@export var hair_color:Color=Color("6b3d1f"):
 set(value):
  hair_color=value
  _schedule()

@export var eye_color:Color=Color("3873ad"):
 set(value):
  eye_color=value
  _schedule()

@export var tunic_color:Color=Color("425c3d"):
 set(value):
  tunic_color=value
  _schedule()

@export var pants_color:Color=Color("3d3026"):
 set(value):
  pants_color=value
  _schedule()
@export var randomize_now:bool:
 get:return false
 set(value):
  if value:
   body_type=randi_range(0,1)
   face_style=randi_range(0,3)
   hair_style=randi_range(0,4)
   beard_style=0 if body_type==1 else randi_range(0,4)
   notify_property_list_changed()

var model:Node3D
var queued=false
var st:SurfaceTool
var tile=0
var material:StandardMaterial3D

func _ready():rebuild()

func _schedule():
 if is_node_ready() and not queued:
  queued=true
  _flush.call_deferred()

func _flush():
 if queued and is_inside_tree():rebuild()

# Single atlas avoids changing the material halfway through a SurfaceTool surface.
func _atlas():
 var rng=RandomNumberGenerator.new()
 rng.seed=777
 var img=Image.create(64,32,false,Image.FORMAT_RGB8)
 var colors=[skin_color,hair_color,tunic_color,pants_color,Color("38251e"),Color("c69b50"),skin_color,tunic_color.darkened(.32)]
 for i in 8:
  for y in 16:
   for x in 16:
    var d=rng.randf_range(-.055,.055)
    img.set_pixel((i%4)*16+x,(i>>2)*16+y,(colors[i]+Color(d,d,d,0)).clamp())
 var brow=hair_color.darkened(.34)
 for x in [3,10]:
  img.fill_rect(Rect2i(32+x,22,3,2),Color("ebdebd"))
  img.fill_rect(Rect2i(33+x,22,2,2),eye_color)
  img.set_pixel(33+x,22,Color("1a1718"))
  img.fill_rect(Rect2i(31+x,20,5,1),brow)
  if face_style==1:img.fill_rect(Rect2i(32+(5 if x==3 else 9),21,2,1),brow)
 if face_style==2:
  for y in range(2,11):
   if y!=6:img.set_pixel(46-(y>>1),16+y,Color("a15a44"))
 if face_style==3:
  for y in range(3,12):img.fill_rect(Rect2i(34+(y>>2),16+y,2,1),Color("215165"))
 img.fill_rect(Rect2i(38,28,4,1),skin_color.darkened(.43))
 material=StandardMaterial3D.new()
 material.albedo_texture=ImageTexture.create_from_image(img)
 material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 material.roughness=.85

func _joint(parent,label,p):
 var node=Node3D.new()
 node.name=label
 node.position=p
 parent.add_child(node)
 return node

func _begin():
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 st.set_material(material)

func _finish(parent):
 st.generate_normals()
 var part=MeshInstance3D.new()
 part.mesh=st.commit()
 parent.add_child(part)

func _quad(a,b,c,d):
 var pts=[a,b,c,d]
 var uv=[Vector2.RIGHT+Vector2.DOWN,Vector2.DOWN,Vector2.ZERO,Vector2.RIGHT]
 for i in [0,1,2,0,2,3]:
  st.set_uv((Vector2(tile%4,tile>>2)*16.+Vector2.ONE*.5+uv[i]*15.)/Vector2(64,32))
  st.add_vertex(pts[i])

# Bevel the corners; the front of the head has its own face tile.
func _box(p,w,h,d,color,taper=1.,face=false):
 var ring=[]
 var top=[]
 for v in [Vector2(1,.68),Vector2(.75,1),Vector2(-.75,1),Vector2(-1,.68),Vector2(-1,-.68),Vector2(-.75,-1),Vector2(.75,-1),Vector2(1,-.68)]:
  var r=Vector3(v.x*w*.5,0,v.y*d*.5)
  ring.append(p+r)
  top.append(p+r*taper+Vector3.UP*h)
 for i in 8:
  tile=6 if face and i==1 else color
  var j=(i+1)%8
  _quad(ring[i],ring[j],top[j],top[i])
 tile=color
 for i in [1,3,5]:
  _quad(top[0],top[i],top[i+1],top[i+2])
  _quad(ring[0],ring[i+2],ring[i+1],ring[i])

func rebuild():
 queued=false
 if is_instance_valid(model):
  remove_child(model)
  model.queue_free()
 model=_joint(self,"Body",Vector3.ZERO)
 _atlas()
 var male=body_type==BodyType.MALE
 var hip=.81 if male else .78
 var width=.48 if male else .39
 var waist=.35 if male else .28
 var chest=.61 if male else .57
 for side in [-1,1]:
  var suffix="_L" if side<0 else "_R"
  var leg=_joint(model,"Leg"+suffix,Vector3(side*.099,hip,0))
  _begin()
  _box(Vector3(0,-hip*.53,0),.143,hip*.56,.16,3,1.25)
  _finish(leg)
  var knee=_joint(leg,"Knee"+suffix,Vector3.DOWN*hip*.5)
  _begin()
  _box(Vector3(0,-hip*.5+.055,0),.136,hip*.53,.145,4,1.13)
  _box(Vector3(0,-.078,0),.166,.06,.18,3)
  _box(Vector3(0,-hip*.5,.048),.16,.135,.268,4,.9)
  _finish(knee)
 var trunk=_joint(model,"Torso",Vector3.UP*hip)
 _begin()
 _box(Vector3(0,-.095,0),.46,.28,.287,2,waist/.46)
 _box(Vector3(0,-.095,0),.466,.035,.29,7,.98)
 _box(Vector3(0,.17,0),waist,chest-.17,.225,2,width/waist)
 _box(Vector3(0,.134,0),waist+.054,.076,.26,4)
 _box(Vector3(0,.146,.136),.081,.052,.025,5)
 _box(Vector3(.139,.067,.117),.106,.108,.073,4,.86)
 _box(Vector3(0,chest-.066,0),width+.012,.088,.32,7,.69)
 _box(Vector3(0,chest-.05,.159),.05,.05,.024,5)
 _finish(trunk)
 for side in [-1,1]:
  var suffix="_L" if side<0 else "_R"
  var arm=_joint(trunk,"Arm"+suffix,Vector3(side*(width*.5+.045),chest-.065,0))
  var size=.145 if male else .117
  _begin()
  _box(Vector3(0,-.272,0),size,.331,.164,2,1.15)
  _box(Vector3(0,-.268,0),size+.011,.04,.176,7)
  _finish(arm)
  var elbow=_joint(arm,"Elbow"+suffix,Vector3.DOWN*.25)
  _begin()
  _box(Vector3(0,-.246,0),size*.69,.267,.119,0,1.23)
  _box(Vector3(0,-.247,0),size*.86,.129,.135,4,1.05)
  _box(Vector3(0,-.16,0),size*.93,.022,.15,5)
  _box(Vector3(0,-.35,.012),.101,.113,.123,0)
  _finish(elbow)
 var head=_joint(trunk,"Head",Vector3.UP*chest)
 _begin()
 _box(Vector3.ZERO,.14,.12,.14,0)
 _box(Vector3(0,.062,0),.245,.284,.243,0,1.045,true)
 _box(Vector3(0,.164,.125),.042,.065,.044,0,.68)
 for side in [-1,1]:_box(Vector3(.126*side,.167,0),.036,.075,.05,0)
 _hair()
 _beard()
 _finish(head)

func _braid(x,y,z,n):
 for i in n:
  _box(Vector3(x+(.009 if i%2 else -.009),y-.041*i,z),.059,.054,.064,1,.86)
 _box(Vector3(x,y-.041*n,z),.052,.044,.058,5)

func _hair():
 if hair_style==HairStyle.BALD:return
 _box(Vector3(0,.283,-.006),.296,.096,.292,1,.83)
 _box(Vector3(0,.146,-.119),.269,.165,.062,1)
 for side in [-1,1]:_box(Vector3(side*.124,.215,0),.043,.114,.206,1)
 match hair_style:
  HairStyle.LONG_FLOW:
   for i in range(-2,3):
    var y=-.096+abs(i)*.036
    _box(Vector3(i*.058,y,-.149),.064,.35-y,.084,1,1.15)
  HairStyle.BRAIDS:
   for side in [-1,1]:_braid(.126*side,.203,.074,6)
  HairStyle.TOP_KNOT:
   _box(Vector3(0,.372,-.041),.1,.035,.103,5)
   _box(Vector3(0,.396,-.042),.153,.086,.165,1,.72)

func _beard():
 if beard_style==BeardStyle.NONE:return
 _box(Vector3(0,.053,.077),.219,.048,.118,1)
 if beard_style==BeardStyle.STUBBLE:return
 for side in [-1,1]:
  _box(Vector3(side*.083,.084,.118),.055,.072,.052,1,.91)
  _box(Vector3(side*.045,.115,.143),.094,.029,.041,1)
 match beard_style:
  BeardStyle.SHORT_BEARD:_box(Vector3(0,.004,.115),.137,.079,.102,1,1.53)
  BeardStyle.LONG_VIKING:_box(Vector3(0,-.149,.152),.079,.226,.103,1,2.52)
  BeardStyle.BRAIDED_BEARD:
   for side in [-1,1]:_braid(.038*side,.053,.164,5)

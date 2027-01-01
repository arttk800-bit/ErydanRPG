@tool
extends MeshInstance3D

enum FoliageType { RASPBERRY_BUSH, BLUEBERRY_BUSH, FOREST_BUSH, FERN, TALL_GRASS, REEDS, MUSHROOMS }
const PICK_LAYER=1<<18
@export var foliage_type:FoliageType=FoliageType.RASPBERRY_BUSH:
 set(value):
  foliage_type=value
  if is_node_ready():generate()
@export var foliage_seed:int=101:
 set(value):
  foliage_seed=value
  if is_node_ready():generate()
@export_range(.3,3.,.05) var plant_scale:float=1.:
 set(value):
  plant_scale=clampf(value,.3,3.)
  if is_node_ready():generate()
@export var regenerate_now:bool:
 get:return false
 set(value):
  if value:
   foliage_seed=randi()
   notify_property_list_changed()

var rng=RandomNumberGenerator.new()
var ripe=true
var trigger:Area3D
var fruit:Material
var bare:Material

func _validate_property(prop:Dictionary):
 if prop.name=="mesh":prop.usage=PROPERTY_USAGE_EDITOR

func _ready():generate()

func generate():
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if foliage_type in [FoliageType.TALL_GRASS,FoliageType.FERN,FoliageType.MUSHROOMS] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 rng.seed=foliage_seed
 var a=SurfaceTool.new()
 var b=SurfaceTool.new()
 a.begin(Mesh.PRIMITIVE_TRIANGLES)
 b.begin(Mesh.PRIMITIVE_TRIANGLES)
 match foliage_type:
  FoliageType.RASPBERRY_BUSH:_build_bush(a,Color(.22,.46,.16),Color(.88,.12,.22))
  FoliageType.BLUEBERRY_BUSH:_build_bush(a,Color(.16,.36,.22),Color(.18,.35,.88))
  FoliageType.FOREST_BUSH:_build_bush(a,Color(.20,.42,.15),Color.TRANSPARENT)
  FoliageType.FERN:_build_fern(a)
  FoliageType.TALL_GRASS:_build_grass(a)
  FoliageType.REEDS:_build_reeds(a,b)
  FoliageType.MUSHROOMS:_build_mushrooms(a,b)
 var out=ArrayMesh.new()
 a.generate_normals()
 a.commit(out)
 if foliage_type>=FoliageType.REEDS:
  b.generate_normals()
  b.commit(out)
 mesh=out
 if foliage_type in [0,1,6]:
  if not trigger:
   trigger=Area3D.new()
   trigger.name="Harvest"
   trigger.collision_layer=PICK_LAYER
   trigger.collision_mask=0
   trigger.monitoring=false
   add_child(trigger)
   var shape=CollisionShape3D.new()
   shape.shape=SphereShape3D.new()
   trigger.add_child(shape)
  trigger.get_child(0).shape.radius=1.55+.25*plant_scale
  trigger.position.y=.24*plant_scale
 elif trigger:
  remove_child(trigger)
  trigger.queue_free()
  trigger=null
 set_ripe(ripe)

func set_ripe(value:bool):
 ripe=value
 visible=ripe or foliage_type!=FoliageType.MUSHROOMS
 if foliage_type<2:mesh.surface_set_material(0,fruit if ripe else bare)
 if trigger:trigger.collision_layer=PICK_LAYER if ripe else 0

func _material(img:Image,alpha=true):
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=ImageTexture.create_from_image(img)
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 mat.texture_repeat=false
 mat.roughness=.88
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 if alpha:
  mat.backlight_enabled=true
  mat.backlight=Color(.28,.34,.15)
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  mat.alpha_scissor_threshold=.5
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 return mat

func _shade(c):
 var d=rng.randf_range(-.08,.09)
 return Color(c.r+d,c.g+d,c.b+d).clamp()

func _solid(c,dots=false):
 var img=Image.create(8,8,false,Image.FORMAT_RGB8)
 for y in 8:
  for x in 8:img.set_pixel(x,y,Color(.95,.93,.88) if dots and rng.randf()<.15 else _shade(c))
 return _material(img,false)

func _build_bush(st,col,berry):
 var img=Image.create(20,20,false,Image.FORMAT_RGBA8)
 var berries=[]
 for y in 20:
  for x in 20:
   var d=Vector2(x-10,y-11).length()/9.6
   if d>.96 or rng.randf()>(1.-pow(d,1.8))*.9:continue
   img.set_pixel(x,y,_shade(col))
   if d<.72 and rng.randf()<.09:berries.append(Vector2i(x,y))
 bare=_material(img)
 if berry.a>0:
  berries.append(Vector2i(10,11))
  for p in berries:img.set_pixelv(p,berry)
  fruit=_material(img)
 st.set_material(bare if berry.a==0 else fruit)
 var s=plant_scale
 for i in 10:
  var ang=TAU*i/10.+rng.randf_range(-.3,.3)
  var f=Vector3(cos(ang),0,sin(ang))
  var side=Vector3(-f.z,0,f.x)*rng.randf_range(.45,.65)*s
  var root=f*.05*s
  var tip=(Vector3.UP*rng.randf_range(.85,1.25)+f*rng.randf_range(.25,.75))*s
  var mid=(root+tip)*.5+f*.15*s
  _quad(st,root-side*.5,root+side*.5,mid+side,mid-side,0.,.5)
  _quad(st,mid-side,mid+side,tip+side,tip-side,.5,1.)

func _build_fern(st):
 var img=Image.create(16,16,false,Image.FORMAT_RGBA8)
 for y in 16:
  var half=int(sin(y*PI/16.)*7.)+1
  for x in range(8-half,mini(16,9+half)):
   if x==8 or y%2==0:img.set_pixel(x,y,_shade(Color(.24,.52,.17)))
 st.set_material(_material(img))
 var n=rng.randi_range(6,9)
 for i in n:
  var a=TAU*i/n+rng.randf_range(-.2,.2)
  var dir=Vector3(cos(a),0,sin(a))*rng.randf_range(.8,1.25)*plant_scale
  var side=Vector3(-sin(a),0,cos(a))*rng.randf_range(.175,.25)*plant_scale
  var arch=Vector3.UP*rng.randf_range(.35,.6)*plant_scale
  var mid=dir*.5+arch
  var tip=dir+arch*.25
  _quad(st,-side*.4,side*.4,mid+side,mid-side,0.,.5)
  _quad(st,mid-side,mid+side,tip+side*.15,tip-side*.15,.5,1.)

func _grass_mat(reed):
 var img=Image.create(32,32,false,Image.FORMAT_RGBA8)
 for i in 9:
  var x=rng.randi_range(7,24)
  var drift=rng.randi_range(-6,6)
  var h=rng.randi_range(16,32)
  var shade=rng.randf_range(.72,1.)
  for y in h:
   var t=float(y)/h
   var px=x+roundi(drift*t*t)
   var color=Color(.075,.118,.036).lerp(Color(.245,.342,.105),t)*shade
   color.a=1.
   img.set_pixel(px,31-y,color)
   if t<.36:img.set_pixel(px+1,31-y,color)
 if reed:
  for y in 32:img.set_pixel(16,y,Color(.2,.32,.11))
 return _material(img)

func _offset(r):
 return Vector3(rng.randf_range(-r,r),0,rng.randf_range(-r,r))*plant_scale

func _build_grass(st):
 st.set_material(_grass_mat(false))
 for i in 4:
  var ang=PI*i/4.+rng.randf_range(-.2,.2)
  var base=_offset(.15)
  var side=Vector3(cos(ang),0,sin(ang))*rng.randf_range(.35,.5)*plant_scale
  var top=base+Vector3.UP*rng.randf_range(.42,.79)*plant_scale+_offset(.15)
  _quad(st,base-side,base+side,top+side,top-side)

func _build_reeds(st,heads):
 st.set_material(_grass_mat(true))
 heads.set_material(_solid(Color(.32,.18,.1)))
 for i in rng.randi_range(5,8):
  var base=_offset(.35)
  var top=base+Vector3.UP*rng.randf_range(1.1,1.8)*plant_scale+_offset(.25)
  var side=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*.08*plant_scale
  _quad(st,base-side,base+side,top+side*.3,top-side*.3)
  if i==0 or rng.randf()>.35:_box(heads,base.lerp(top,.82),Vector3(.055,.24,.055)*plant_scale)

func _build_mushrooms(st,caps):
 st.set_material(_solid(Color(.86,.83,.76)))
 var red=rng.randf()>.45
 caps.set_material(_solid(Color(.78,.14,.12) if red else Color(.86,.64,.14),red))
 for i in rng.randi_range(3,5):
  var p=_offset(.3)
  var s=rng.randf_range(.65,1.2)*plant_scale
  _box(st,p+Vector3.UP*.11*s,Vector3(.05,.22,.05)*s)
  var base=p+Vector3.UP*.22*s
  for j in 6:
   var a=base+Vector3.RIGHT.rotated(Vector3.DOWN,TAU*j/6.)*.16*s
   var b=base+Vector3.RIGHT.rotated(Vector3.DOWN,TAU*(j+1)/6.)*.16*s
   _tri(caps,a,b,base+Vector3.UP*.11*s,Vector2.DOWN,Vector2.ONE,Vector2(.5,0))
   _tri(caps,b,a,base,Vector2.ONE,Vector2.DOWN,Vector2(.5,.5))

func _box(st,p,size):
 for n in [Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
  var u=Vector3.RIGHT if n.y else Vector3.UP
  var v=u.cross(n)
  var c=p+n*size*.5
  u=u*size*.5
  v=v*size*.5
  _quad(st,c-u-v,c+u-v,c+u+v,c-u+v)

# Texture row 15 is the base of a blade.
func _quad(st,a,b,c,d,lo=0.,hi=1.):
 _tri(st,a,b,c,Vector2(0,1.-lo),Vector2(1,1.-lo),Vector2(1,1.-hi))
 _tri(st,a,c,d,Vector2(0,1.-lo),Vector2(1,1.-hi),Vector2(0,1.-hi))

func _root_tint(p):
 var shade=lerpf(.56,1.,smoothstep(.0,.39,p.y/plant_scale))
 return Color(shade,shade,shade)

func _tri(st,a,b,c,u,v,w):
 st.set_color(_root_tint(a))
 st.set_uv(u)
 st.add_vertex(a)
 st.set_color(_root_tint(b))
 st.set_uv(v)
 st.add_vertex(b)
 st.set_color(_root_tint(c))
 st.set_uv(w)
 st.add_vertex(c)

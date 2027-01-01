@tool
extends MeshInstance3D
## Metres in the editor. The village spawner applies the world conversion once.
enum TreeType { FIR, PINE, BIRCH, OAK, SWAMP_WILLOW, AUTUMN_BEECH, DEAD_TREE }

@export var tree_type: TreeType = TreeType.DEAD_TREE:
 set(val):
  tree_type=val
  _schedule()
@export var tree_seed: int = 42:
 set(val):
  tree_seed=val
  _schedule()
@export_range(2.0,15.0,0.1) var height: float = 6.0:
 set(val):
  height=clampf(val,2.,15.)
  _schedule()
@export var regenerate_now: bool:
 get:return false
 set(val):
  if val:
   var fresh=RandomNumberGenerator.new()
   fresh.randomize()
   tree_seed=fresh.randi()
   notify_property_list_changed()

var rng=RandomNumberGenerator.new()
var _queued=false
var _body:StaticBody3D
var _axis:Array[Vector3]=[]
var _radii:Array[float]=[]
var _standing=true

func _validate_property(prop:Dictionary):
 if prop.name=="mesh":prop.usage=PROPERTY_USAGE_EDITOR

func _ready():
 generate()

func _schedule():
 if not is_node_ready() or _queued:return
 _queued=true
 _refresh.call_deferred()

func _refresh():
 if _queued and is_inside_tree():generate()

func set_standing(value:bool):
 if _standing==value:return
 _standing=value
 if _body:
  for shape in _body.get_children():shape.set_deferred("disabled",not value)

func _sync_trunk():
 if not is_instance_valid(_body):
  _body=StaticBody3D.new()
  _body.name="Trunk"
  add_child(_body)
 while _body.get_child_count()>_axis.size()-1:
  var old=_body.get_child(-1)
  _body.remove_child(old)
  old.queue_free()
 for i in _axis.size()-1:
  var part:CollisionShape3D
  if i<_body.get_child_count():
   part=_body.get_child(i)
  else:
   part=CollisionShape3D.new()
   part.name="Segment"+str(i)
   part.shape=CylinderShape3D.new()
   _body.add_child(part)
  var delta=_axis[i+1]-_axis[i]
  var radius=(_radii[i]+_radii[i+1])*.5
  part.shape.radius=radius
  part.shape.height=delta.length()+radius*.09
  part.transform=Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),_axis[i]+delta*.5)
  part.disabled=not _standing

func generate():
 _queued=false
 rng.seed=tree_seed
 _axis.clear()
 _radii.clear()
 var wood=SurfaceTool.new()
 var leaves=SurfaceTool.new()
 for st in [wood,leaves]:
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_smooth_group(-1)
 var bark=[Color(.28,.19,.12),Color(.45,.27,.16),Color(.88,.87,.84),Color(.24,.17,.11),Color(.18,.16,.14),Color(.35,.28,.22),Color(.32,.30,.28)]
 var radii=[.28,.25,.20,.48,.38,.26,.34]
 var tips=[.05,.08,.06,.22,.12,.09,.06]
 var bends=[.05,.15,.12,.10,.35,.09,.28]
 var crown=[.90,1.,1.,.65,.75,.70,.85]
 var k=int(tree_type)
 var width=clampf(height/6.,.52,1.42)
 var end=Vector3.UP*height*crown[k]
 if k==TreeType.DEAD_TREE:end+=Vector3(rng.randf_range(-.8,.8),0,rng.randf_range(-.8,.8))*width
 var top=_add_trunk(wood,Vector3.ZERO,end,radii[k]*width,tips[k]*width,7 if k==TreeType.OAK else 6,5,bends[k]*width,true)
 match tree_type:
  TreeType.FIR:
   for i in 5:
    var t=i/5.
    _cone(leaves,Vector3.UP*height*lerpf(.25,.92,t),lerpf(height*.35,.4,t),height*.28,7,Color(.11,.26,.14))
  TreeType.PINE,TreeType.BIRCH,TreeType.AUTUMN_BEECH:
   var colors=[Color(.75,.45,.12),Color(.65,.28,.1),Color(.82,.6,.15)]
   var spread=[0.,.6,.8,0.,0.,.9][k]
   for i in (4 if k==TreeType.PINE else 5):
    var col=Color(.14,.31,.16) if k==TreeType.PINE else (Color(.38,.62,.22) if k==TreeType.BIRCH else colors[i%3])
    var center=top+Vector3(rng.randf_range(-spread,spread),rng.randf_range(-.5,.4),rng.randf_range(-spread,spread))*width
    if k==TreeType.BIRCH:center.y=top.y+rng.randf_range(-height*.35,.2)
    # Anchor outlying crowns even at the high end of the height slider.
    var branch_base=_axis[clampi(floori(center.y/top.y*5.)-1,1,4)]
    if center.distance_squared_to(branch_base)>.001:
     _add_trunk(wood,branch_base,center,.085*width,.02*width,4,1,0.)
    _blob(leaves,center,(rng.randf_range(1.1,1.6)-(.2 if k==TreeType.BIRCH else 0.))*width,col)
  TreeType.OAK,TreeType.SWAMP_WILLOW:
   var oak=k==TreeType.OAK
   var count=7 if oak else 6
   for i in count:
    var ang=TAU*i/count+rng.randf_range(-.22,.22)
    var center=top+Vector3(cos(ang),0,sin(ang))*(rng.randf_range(.8,1.8) if oak else 1.1)*width
    center.y+=rng.randf_range(-.2,.7)*width
    _add_trunk(wood,_axis[4],center,.14*width,.045*width,5,2,.07*width)
    if oak:_blob(leaves,center,rng.randf_range(1.3,1.9)*width,Color(.2,.42,.16))
    else:_cone(leaves,center-Vector3.UP*1.2*width,.9*width,1.6*width,5,Color(.18,.25,.14))
  TreeType.DEAD_TREE:
   var count=rng.randi_range(4,7)
   for i in count:
    var t=rng.randf_range(.35,.95)
    var j=floori(t*5.)
    var start=_axis[j].lerp(_axis[j+1],t*5.-j)
    var ang=TAU*i/count+rng.randf_range(-.4,.4)
    var length=rng.randf_range(.9,2.2)*(1.2-t*.5)
    var dest=start+Vector3(cos(ang)*length,rng.randf_range(.2,1.1),sin(ang)*length)*width
    var radius=lerpf(.14,.05,t)*width
    var tip=_add_trunk(wood,start,dest,radius,.02*width,5,2,.12*width)
    if rng.randf()>.45:
     var fork=start.lerp(tip,.55)
     _add_trunk(wood,fork,fork+Vector3(rng.randf_range(-.7,.7),rng.randf_range(.2,.8),rng.randf_range(-.7,.7))*width,radius*.5,.015*width,4,1,.05*width)
 var result=ArrayMesh.new()
 wood.set_material(_material(bark[k],k==TreeType.BIRCH,false))
 wood.generate_normals()
 wood.commit(result)
 if k!=TreeType.DEAD_TREE:
  leaves.set_material(_material(Color.WHITE,false,true))
  leaves.generate_normals()
  leaves.commit(result)
 mesh=result
 _sync_trunk()

func _add_trunk(st:SurfaceTool,a:Vector3,b:Vector3,r0:float,r1:float,sides:int,rings:int,bend:float,main=false)->Vector3:
 var axis=(b-a).normalized()
 var right=axis.cross(Vector3.FORWARD if absf(axis.y)>.9 else Vector3.UP).normalized()
 var forward=right.cross(axis).normalized()
 var prev:Array[Vector3]=[]
 var center=a
 for i in rings+1:
  var t=float(i)/rings
  center=a.lerp(b,t)
  if i>0 and i<rings:center+=(right*rng.randf_range(-bend,bend)+forward*rng.randf_range(-bend,bend))*sin(PI*t)
  var radius=lerpf(r0,r1,t)
  if main:
   _axis.append(center)
   _radii.append(radius)
  var ring:Array[Vector3]=[]
  for j in sides:
   var phi=TAU*j/sides
   ring.append(center+(right*cos(phi)+forward*sin(phi))*radius*rng.randf_range(.88,1.12))
  if i>0:
   for j in sides:
    var n=(j+1)%sides
    _tri(st,prev[j],prev[n],ring[n],Vector2(0,i-1),Vector2(1,i-1),Vector2(1,i))
    _tri(st,prev[j],ring[n],ring[j],Vector2(0,i-1),Vector2(1,i),Vector2(0,i))
  prev=ring
 for j in sides:
  _tri(st,prev[j],prev[(j+1)%sides],center+axis*.05,Vector2.ZERO,Vector2.RIGHT,Vector2(.5,.5))
 return center

func _cone(st:SurfaceTool,pos:Vector3,r:float,h:float,sides:int,col:Color):
 _crown(st,pos,r,h,0.,sides,col)

func _blob(st:SurfaceTool,pos:Vector3,r:float,col:Color):
 _crown(st,pos,r,r*.85,r*.75,6,col)

func _crown(st:SurfaceTool,pos:Vector3,r:float,h:float,drop:float,sides:int,col:Color):
 var ring:Array[Vector3]=[]
 st.set_color(col)
 for j in sides:
  var phi=TAU*j/sides
  ring.append(pos+Vector3(cos(phi),rng.randf_range(-.16,.11),sin(phi))*r*rng.randf_range(.8,1.2))
 for j in sides:
  var n=(j+1)%sides
  _tri(st,ring[j],ring[n],pos+Vector3.UP*h,Vector2.DOWN,Vector2.ONE,Vector2(.5,0))
  _tri(st,ring[n],ring[j],pos-Vector3.UP*drop,Vector2.ONE,Vector2.DOWN,Vector2(.5,0))

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,u:Vector2,v:Vector2,w:Vector2):
 st.set_uv(u)
 st.add_vertex(a)
 st.set_uv(v)
 st.add_vertex(b)
 st.set_uv(w)
 st.add_vertex(c)

func _material(base:Color,birch:bool,leaf:bool)->StandardMaterial3D:
 var img=Image.create(16,16,false,Image.FORMAT_RGB8)
 for y in 16:
  for x in 16:
   var s=rng.randf_range(-.08,.08)
   var c=Color(base.r+s,base.g+s,base.b+s)
   if birch and rng.randf()<.14:c=Color(.12,.12,.12)
   img.set_pixel(x,y,c)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=ImageTexture.create_from_image(img)
 mat.vertex_color_use_as_albedo=leaf
 mat.vertex_color_is_srgb=true
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 mat.roughness=.9
 return mat

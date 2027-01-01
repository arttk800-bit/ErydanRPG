@tool
extends MeshInstance3D
## Metres in the editor. The village spawner applies the world conversion once.
enum TreeType { FIR, PINE, BIRCH, OAK, SWAMP_WILLOW, AUTUMN_BEECH, DEAD_TREE }

@export var tree_type: TreeType = TreeType.OAK:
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
 if not is_node_ready():return
 if Engine.is_editor_hint():
  generate()
  return
 if _queued:return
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
 if not is_instance_valid(_body):_body=get_node_or_null("Trunk") as StaticBody3D
 if not _body:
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

 var k=int(tree_type)
 var colors=[Color(.12,.27,.14),Color(.15,.32,.16),Color(.42,.68,.22),Color(.22,.44,.16),Color(.20,.28,.15),Color(.76,.44,.12)]
 var scale_m=clampf(height/6.,.46,1.36)
 match k:
  TreeType.FIR:_build_fir(wood,leaves,scale_m)
  TreeType.PINE:_build_pine(wood,leaves,scale_m)
  TreeType.BIRCH:_build_birch(wood,leaves,scale_m)
  TreeType.OAK:_build_oak(wood,leaves,scale_m)
  TreeType.SWAMP_WILLOW:_build_swamp(wood,leaves,scale_m)
  TreeType.AUTUMN_BEECH:_build_beech(wood,leaves,scale_m)
  TreeType.DEAD_TREE:_build_dead_tree(wood,scale_m)
 var result=ArrayMesh.new()
 wood.set_material(_make_bark_mat(bark[k],k==TreeType.BIRCH))
 wood.generate_normals()
 wood.commit(result)
 if k!=TreeType.DEAD_TREE:
  leaves.set_material(_make_foliage_mat(colors[k],k in [TreeType.FIR,TreeType.PINE]))
  leaves.generate_normals()
  leaves.commit(result)
 mesh=result
 _sync_trunk()

# Branch junctions follow the same bent centreline as the trunk colliders.
func _joint(t:float)->Vector3:
 var f=clampf(t,0.,1.)*(_axis.size()-1)
 var index=mini(floori(f),_axis.size()-2)
 return _axis[index].lerp(_axis[index+1],f-index)

func _build_fir(wood:SurfaceTool,leaves:SurfaceTool,s:float):
 var top=_add_trunk(wood,Vector3.ZERO,Vector3.UP*height*.95,.25*s,.04*s,6,5,.04*s,true)
 for layer in 7:
  var t=layer/6.
  var joint=_joint((lerpf(.22,.94,t)+rng.randf_range(-.012,.012))/.95)
  var radius=lerpf(height*.32,.47*s,t)
  var tier_sag=height*t*.064
  var count=int(lerpf(10.,4.,t))
  for j in count:
   var angle=TAU*j/count+layer*.7+rng.randf_range(-.09,.09)
   var radial=Vector3(cos(angle),0,sin(angle))
   var direction=(radial-Vector3.UP*rng.randf_range(.21,.41)).normalized()
   var length=radius*rng.randf_range(.90,1.12)
   var center=joint+direction*length*.47-Vector3.UP*tier_sag*.36
   _add_trunk(wood,joint,joint+direction*length*.71,.024*s,.007*s,4,1,0.)
   # Two sprays per twig, sloping outwards, with a different roll on each side.
   for sign_value in [-1.,1.]:
    _card_axes(leaves,center,radial.cross(Vector3.UP).rotated(direction,sign_value*.61),direction,length*.88+tier_sag,length*1.1+tier_sag)
 _add_leaf_cluster(leaves,top,.96*s,4)

func _build_pine(wood:SurfaceTool,leaves:SurfaceTool,s:float):
 var end=Vector3(rng.randf_range(-.4,.4)*s,height,rng.randf_range(-.4,.4)*s)
 var top=_add_trunk(wood,Vector3.ZERO,end,.26*s,.07*s,6,5,.14*s,true)
 for i in 5:
  var start=_joint(rng.randf_range(.68,.96))
  var angle=TAU*i/5.+rng.randf_range(-.3,.3)
  var dest=start+Vector3(cos(angle)*1.3,rng.randf_range(.1,.6),sin(angle)*1.3)*s
  var tip=_add_trunk(wood,start,dest,.08*s,.03*s,4,2,.05*s)
  _add_leaf_cluster(leaves,tip,1.5*s,7)
 _add_leaf_cluster(leaves,top+Vector3.UP*.2*s,1.7*s,8)

func _build_birch(wood:SurfaceTool,leaves:SurfaceTool,s:float):
 var top=_add_trunk(wood,Vector3.ZERO,Vector3.UP*height,.20*s,.05*s,6,5,.12*s,true)
 for i in 7:
  var start=_joint(rng.randf_range(.45,.92))
  var angle=TAU*i/7.+rng.randf_range(-.3,.3)
  var length=rng.randf_range(.7,1.3)
  var dest=start+Vector3(cos(angle)*length,rng.randf_range(.3,.9),sin(angle)*length)*s
  var tip=_add_trunk(wood,start,dest,.05*s,.02*s,4,1,0.)
  _add_leaf_cluster(leaves,tip,1.3*s,6)
 _add_leaf_cluster(leaves,top,1.4*s,7)

func _build_oak(wood:SurfaceTool,leaves:SurfaceTool,s:float):
 var top=_add_trunk(wood,Vector3.ZERO,Vector3.UP*height*.55,.48*s,.24*s,7,5,.08*s,true)
 for i in 6:
  var angle=TAU*i/6.+rng.randf_range(-.25,.25)
  var length=rng.randf_range(1.4,2.2)
  var dest=top+Vector3(cos(angle)*length,rng.randf_range(.5,1.4),sin(angle)*length)*s
  var tip=_add_trunk(wood,_joint(.91),dest,.18*s,.06*s,5,2,.1*s)
  _add_leaf_cluster(leaves,tip,2.1*s,9)
 _add_leaf_cluster(leaves,top+Vector3.UP*1.68*s,2.3*s,10)

func _build_swamp(wood:SurfaceTool,leaves:SurfaceTool,s:float):
 var end=Vector3(rng.randf_range(-.9,.9)*s,height*.72,rng.randf_range(-.9,.9)*s)
 var top=_add_trunk(wood,Vector3.ZERO,end,.38*s,.12*s,6,5,.32*s,true)
 for i in 6:
  var angle=TAU*i/6.+rng.randf_range(-.3,.3)
  var dest=top+Vector3(cos(angle)*1.5,rng.randf_range(.1,.6),sin(angle)*1.5)*s
  var tip=_add_trunk(wood,top,dest,.11*s,.04*s,4,2,.12*s)
  for j in 5:
   # Down is the long axis, not the normal. Keep each spray attached at the tip.
   var a=angle+j*TAU/5.+rng.randf_range(-.18,.18)
   var down=Vector3(.34*cos(a),-1.,.34*sin(a)).normalized()
   var drop=rng.randf_range(1.45,2.6)*s
   _card_axes(leaves,tip+down*drop*.38,Vector3(-sin(a),0,cos(a)),down,1.1*s,drop)
  _add_leaf_cluster(leaves,tip,1.28*s,4)
 _add_leaf_cluster(leaves,top+Vector3.UP*.43*s,1.8*s,6)

func _build_beech(wood:SurfaceTool,leaves:SurfaceTool,s:float):
 var top=_add_trunk(wood,Vector3.ZERO,Vector3.UP*height*.68,.26*s,.09*s,6,5,.1*s,true)
 for i in 5:
  var start=_joint(rng.randf_range(.55,.95))
  var angle=TAU*i/5.
  var dest=start+Vector3(cos(angle)*1.2,rng.randf_range(.4,1.),sin(angle)*1.2)*s
  var tip=_add_trunk(wood,start,dest,.08*s,.03*s,4,2,.06*s)
  _add_leaf_cluster(leaves,tip,1.6*s,8)
 _add_leaf_cluster(leaves,top+Vector3.UP*.4*s,1.8*s,8)

func _build_dead_tree(wood:SurfaceTool,width:float):
 var end=Vector3(rng.randf_range(-.8,.8)*width,height*.85,rng.randf_range(-.8,.8)*width)
 _add_trunk(wood,Vector3.ZERO,end,.34*width,.06*width,6,5,.28*width,true)
 var count=rng.randi_range(4,7)
 for i in count:
  var t=rng.randf_range(.35,.95)
  var start=_joint(t)
  var ang=TAU*i/count+rng.randf_range(-.4,.4)
  var length=rng.randf_range(.9,2.2)*(1.2-t*.5)
  var dest=start+Vector3(cos(ang)*length,rng.randf_range(.2,1.1),sin(ang)*length)*width
  var radius=lerpf(.14,.05,t)*width
  var tip=_add_trunk(wood,start,dest,radius,.02*width,5,2,.12*width)
  if rng.randf()>.45:
   var fork=start.lerp(tip,.55)
   _add_trunk(wood,fork,fork+Vector3(rng.randf_range(-.7,.7),rng.randf_range(.2,.8),rng.randf_range(-.7,.7))*width,radius*.5,.015*width,4,1,.05*width)

func _add_leaf_cluster(st:SurfaceTool,center:Vector3,radius:float,count:int):
 for i in count:
  var normal=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.6,1.),rng.randf_range(-1.,1.)).normalized()
  if normal.is_zero_approx():normal=Vector3.FORWARD
  var pos=center+normal*rng.randf_range(0.,radius*.35)
  _add_leaf_card(st,pos,normal,radius*rng.randf_range(.85,1.25),radius*rng.randf_range(.85,1.25))

func _add_leaf_card(st:SurfaceTool,center:Vector3,normal:Vector3,w:float,h:float):
 var ref=Vector3.FORWARD if absf(normal.y)>.9 else Vector3.UP
 var right=normal.cross(ref).normalized().rotated(normal,rng.randf_range(-1.1,1.1))
 _card_axes(st,center,right,right.cross(normal).normalized(),w,h)

func _card_axes(st:SurfaceTool,center:Vector3,right:Vector3,along:Vector3,w:float,h:float):
 var across=right*w*.5
 var length=along*h*.5+right.cross(along)*w*.09
 var shade=rng.randf_range(.74,1.)
 var tint=Color(shade,shade,shade)
 if tree_type==TreeType.AUTUMN_BEECH:tint.g*=rng.randf_range(.59,1.)
 st.set_color(tint)
 var a=center-across-length
 var b=center+across-length
 var c=center+across+length
 var d=center-across+length
 _tri(st,a,b,c,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT)
 _tri(st,a,c,d,Vector2.DOWN,Vector2.RIGHT,Vector2.ZERO)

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
    _wood_tri(st,prev[j],prev[n],ring[n],Vector2(0,i-1),Vector2(1,i-1),Vector2(1,i))
    _wood_tri(st,prev[j],ring[n],ring[j],Vector2(0,i-1),Vector2(1,i),Vector2(0,i))
  prev=ring
 for j in sides:
  _wood_tri(st,prev[j],prev[(j+1)%sides],center+axis*.05,Vector2.ZERO,Vector2.RIGHT,Vector2(.5,.5))
 return center

func _wood_tri(st,a,b,c,u,v,w):
 _wood_vertex(st,a,u)
 _wood_vertex(st,b,v)
 _wood_vertex(st,c,w)

func _wood_vertex(st,p,uv):
 var shade=lerpf(.53,1.,smoothstep(.0,minf(height*.21,1.65),p.y))
 st.set_color(Color(shade,shade,shade))
 st.set_uv(uv)
 st.add_vertex(p)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,u:Vector2,v:Vector2,w:Vector2):
 st.set_uv(u)
 st.add_vertex(a)
 st.set_uv(v)
 st.add_vertex(b)
 st.set_uv(w)
 st.add_vertex(c)

func _make_bark_mat(base:Color,birch:bool)->StandardMaterial3D:
 var img=Image.create(16,16,false,Image.FORMAT_RGB8)
 var grain=Image.create(16,16,false,Image.FORMAT_L8)
 for y in 16:
  for x in 16:
   var s=rng.randf_range(-.08,.08)
   var c=Color(base.r+s,base.g+s,base.b+s)
   if birch and rng.randf()<.14:c=Color(.12,.12,.12)
   img.set_pixel(x,y,c)
   var rough=clampf(.73-2.25*s+(.08 if c.r<.15 else 0.),.53,.97)
   grain.set_pixel(x,y,Color(rough,rough,rough))
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=ImageTexture.create_from_image(img)
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=1.
 mat.roughness_texture=ImageTexture.create_from_image(grain)
 mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 return mat

# UV.y=1 is the base of a spray. Keep its silhouette transparent between leaflets.
func _make_foliage_mat(base:Color,needles:bool)->StandardMaterial3D:
 var img=Image.create(32,32,false,Image.FORMAT_RGBA8)
 img.fill(Color.TRANSPARENT)
 var willow=tree_type==TreeType.SWAMP_WILLOW
 for y in range(1,32):
  var t=y/31.
  var x=16+roundi(sin(t*4.)*1.3)
  img.set_pixel(x,y,base.darkened(.28))
  if y>28 or y%(3 if needles else 4)!=1:continue
  for side in [-1,1]:
   var span=(3.+11.*sin(pow(t,1.36 if needles else .94)*PI))*rng.randf_range(.74,1.04)
   var tip=Vector2(x+side*span,y-minf(y-1.,span*(.57 if needles else .36)))
   var count=ceili(span)
   for j in range(count+1):
    var at=Vector2(x,y).lerp(tip,float(j)/count).round()
    img.set_pixelv(Vector2i(at),base.darkened(.16))
    if j%3!=1:continue
    var radius=1
    var col=base.lightened(rng.randf_range(.0,.13)) if rng.randf()>.4 else base.darkened(rng.randf_range(.05,.26))
    for dy in range(-radius,radius+1):
     for dx in range(-radius,radius+1):
      if dx*dx+dy*dy>radius*radius and rng.randf()<.65:continue
      if needles and dx!=0 and dy>=0:continue
      if willow and dx!=0 and dy==0:continue
      var point=Vector2i(at)+Vector2i(dx,dy)
      if point.x>0 and point.x<31 and point.y>0 and point.y<31:
       img.set_pixelv(point,col)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=ImageTexture.create_from_image(img)
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
 mat.alpha_scissor_threshold=.5
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 mat.texture_repeat=false
 mat.backlight_enabled=true
 mat.backlight=Color(.19,.26,.12) if needles else Color(.3,.35,.15)
 mat.roughness=.94
 return mat

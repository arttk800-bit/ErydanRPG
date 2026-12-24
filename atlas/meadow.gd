extends Node3D
# Small deterministic patches. Only terrain near the player camera is sampled.
var patches={}
var material=ShaderMaterial.new()
var tuft
var revision=[]
var last_key=[]
var pending=[]
var random=RandomNumberGenerator.new()

func setup(world):
 material.shader=preload("res://grass.gdshader")
 material.set_shader_parameter("wear",world.texture)
 random.seed=243
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 8:
  var dir=Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
  var right=dir.cross(Vector3.UP)*random.randf_range(.006,.015)
  var base=dir*random.randf_range(.005,.102)-Vector3.UP*.024
  var top=base+Vector3.UP*random.randf_range(.08,.18)+dir*.061
  var bend=base.lerp(top,.51)-dir*.017
  for p in [base-right,base+right,bend-right*.64,bend-right*.64,base+right,bend+right*.64,bend-right*.64,bend+right*.64,top]:
   st.set_normal(Vector3.UP)
   st.set_uv(Vector2(float(i),maxf(0,p.y)))
   st.add_vertex(p)
 tuft=st.commit()
 tuft.surface_set_material(0,material)

func tend(world,focus,distance,q,motion,instant):
 visible=distance<24
 if not visible:return
 var land=world.land
 var key=[land.revision,world.lots.size(),q]
 if key!=revision:
  revision=key
  for node in patches.values():node.queue_free()
  patches.clear()
  last_key=[]
 var center=Vector2i((focus/4.).floor())
 var span=2 if q<2 else 3
 material.set_shader_parameter("wind",float(motion))
 material.set_shader_parameter("eye",focus)
 material.set_shader_parameter("radius",span*4.)
 material.set_shader_parameter("amount",1.-smoothstep(13.,24.,distance))
 if last_key!=[center,q]:
  last_key=[center,q]
  pending.clear()
  for k in patches.keys():
   if (absi(k.x-center.x)>span or absi(k.y-center.y)>span):
    patches[k].queue_free()
    patches.erase(k)
  for y in range(-span,span+1):
   for x in range(-span,span+1):
    var k=center+Vector2i(x,y)
    if not patches.has(k):pending.append(k)
  pending.sort_custom(func(a,b):return a.distance_squared_to(center)>b.distance_squared_to(center))
 for j in mini(pending.size(),99 if instant else 2):
  var k=pending.pop_back()
  var node=MultiMeshInstance3D.new()
  patches[k]=node
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(node)
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=tuft
  mm.instance_count=[75,180,254][q]
  random.seed=hash(k)
  var obstacles=[]
  for lot in world.lots:
   if lot[1].distance_squared_to(Vector2(k)*4.+Vector2(2,2))<81.:
    var half=world.footprint(lot[0],lot[2])*.5+Vector2(.16,.16)
    obstacles.append(Rect2(lot[1]-half,half*2.))
  var count=0
  for i in mm.instance_count:
   var p=(Vector2(k)+Vector2(random.randf(),random.randf()))*4.
   if absf(p.x)>255. or absf(p.y)>255.:continue
   var h=land.altitude(p.x,p.y)
   if h<.53 or h>27. or land.normals[roundi(p.y+256)*513+roundi(p.x+256)].y<.83 or land.trenches.has(Vector2i(p.round())):continue
   var blocked=false
   for rect in obstacles:
    if rect.has_point(p):
     blocked=true
     break
   if blocked:continue
   var mix_value=land.patches.get_noise_2d(p.x*5.,p.y*5.)
   var size=random.randf_range(.36,1.26)+mix_value*.52
   if size<.32:continue
   var col=Color("51632e").lerp(Color("ac903d"),clampf(.42-mix_value+random.randf_range(-.26,.26),0,1))
   mm.set_instance_color(count,col)
   mm.set_instance_transform(count,Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3.ONE*size),Vector3(p.x,h,p.y)))
   count+=1
  mm.visible_instance_count=count
  node.multimesh=mm

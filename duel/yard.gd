extends Node3D
var walls=[]
var limit=Vector2(7,4.6)
var mats={}
var rng=RandomNumberGenerator.new()
var camera=Camera3D.new()

func shape(m,p,c):
 var o=MeshInstance3D.new()
 o.mesh=m
 o.position=p
 if not mats.has(c):
  var material=StandardMaterial3D.new()
  material.albedo_color=Color(c)
  material.roughness=.91
  mats[c]=material
 o.material_override=mats[c]
 add_child(o)
 return o

func box(p,s,c):
 var m=BoxMesh.new()
 m.size=s
 return shape(m,p,c)

func rod(p,r,h,c,ratio=1.0):
 var m=CylinderMesh.new()
 m.radial_segments=9
 m.height=h
 m.top_radius=r*ratio
 m.bottom_radius=r
 return shape(m,p,c)

func setup(woods):
 rng.seed=8764
 if woods:limit=Vector2(9,5.6)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 add_child(camera)
 camera.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("202429")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c4d2ec")
 env.ambient_light_energy=.61
 camera.environment=env
 var sun=DirectionalLight3D.new()
 sun.light_color=Color("ffe1b1")
 sun.light_energy=1.33
 sun.rotation_degrees=Vector3(-49,-38,0)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=36
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 add_child(sun)
 var ground=box(Vector3(0,-.12,0),Vector3(48,.24,42),"55493b")
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://earth.gdshader")
 mat.set_shader_parameter("woods",woods)
 ground.material_override=mat
 if woods:
  walls=[Vector3(-2,-1.7,.62),Vector3(2,1.7,.64),Vector3(-4.5,2.4,.51),Vector3(4.5,-2.4,.56)]
 else:
  walls=[Vector3(-1.6,1.55,.59),Vector3(1.6,-1.55,.59)]
 for p in walls:
  var foot=Vector3(p.x,0,p.y)
  if woods:
   rod(foot+Vector3.UP*.87,p.z,1.8,"58402e",.68)
   rod(foot+Vector3.UP*1.78,p.z*.63,.065,"c79960")
   for i in 6:
    var angle=TAU*i/6
    var branch=rod(foot+Vector3(cos(angle),.19,sin(angle))*p.z,.165,.9,"493224",.48)
    branch.rotation.z=.92
    branch.rotation.y=-angle
  else:
   for i in 5:
    rod(foot+Vector3.UP*(.21+i*.42),p.z*(1 if i in [0,4] else .8),.407,["625c54","726956","81796b"][i%3])
 for i in 2:
  var side=2*i-1
  for j in range(-13,14):
   var p=Vector3(j*1.25,0,side*(limit.y+.55))
   if woods:
    rod(p+Vector3.UP*.3,.113,.72,"422f21")
    if side<0:
     tree(p+Vector3(rng.randf_range(-.5,.5),0,-rng.randf_range(1,5)))
   else:
    for row in (4 if side<0 else 1):
     box(p+Vector3(.34*(row%2),row*.48+.225,0),Vector3(1.23,.46,.78),["554d46","675e55","6f665b"][rng.randi()%3])
  if woods:box(Vector3(0,.35,side*(limit.y+.55)),Vector3(33,.09,.1),"543d27")
  for j in range(-7,8):
   var p=Vector3(side*(limit.x+.55),0,j*1.23)
   if woods:tree(p)
   else:box(p+Vector3.UP*.45,Vector3(.74,.91,1.2),"6a635c")
  var post=Vector3(side*3.8,1.8,-limit.y-.28)
  rod(post,.062,3.8,"382c22")
  box(post+Vector3(.39,.8,0),Vector3(.76,1.35,.04),"773120" if side==1 else "22505a")
  box(post+Vector3(.39,.23,-.002),Vector3(.77,.07,.07),"d2ac61")
 for i in 90:
  var x=rng.randf_range(-limit.x,limit.x)
  var z=rng.randf_range(-limit.y,limit.y)
  if absf(z)<1:continue
  var s=rng.randf_range(.04,.16)
  rod(Vector3(x,.015,z),s,.055,"777044" if woods else "797365",.6)

func tree(p):
 rod(p+Vector3.UP*1.6,.24,3.2,"38291d",.6)
 for i in 3:
  rod(p+Vector3.UP*(2+i*.84),1.45-.32*i,2.65,["25332a","324032","46513a"][i],.01)

func clamp_pos(p,r):
 var margin=Vector2.ONE*r
 p=p.clamp(-limit+margin,limit-margin)
 for w in walls:
  var center=Vector2(w.x,w.y)
  if p.distance_to(center)<w.z+r:p=center+(p-center).normalized()*(w.z+r)
 return p

func obstruction(a,b,r):
 for w in walls:
  var c=Vector2(w.x,w.y)
  if a.distance_to(b)>.0001 and Geometry2D.get_closest_point_to_segment(c,a,b).distance_to(c)<w.z+r:return w
 return Vector3.ZERO

func follow(a,b,dt):
 var center=(a+b)*.5
 var span=b-a
 var ratio=get_viewport().size.aspect()
 var goal=maxf(5.8,maxf(absf(span.x)/ratio*1.43+2.9,absf(span.y)*.95+4.4))
 camera.size=lerpf(camera.size,goal,minf(1,dt*6))
 var target=Vector3(center.x,.77,center.y)
 camera.position=camera.position.lerp(target+Vector3(0,12,14),minf(1,dt*8))
 camera.rotation.x=-atan2(12,14)

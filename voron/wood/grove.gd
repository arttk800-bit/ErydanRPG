extends RefCounted
var rng=RandomNumberGenerator.new()
var beds
var hunt
var shade
func place(kind,x,z,height,sink=.08,width=1.):
 var p=hunt.v.ground(hunt.v.spot(Vector2(x,z)))
 var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,1.,width)*height*.01)
 beds[kind].append(Transform3D(basis,p-Vector3.UP*.01*height*sink))
 if height>1.:hunt.ground_shade(shade,p,clampi(roundi(height*1.3),4,12))
func grow(h,plants,b,trees,img):
 hunt=h
 shade=img
 beds=b
 rng.seed=284091
 var kit=preload("res://wood/grove.glb").instantiate()
 for child in kit.get_children():
  var k=str(child.name)
  if k in ["Spire","Fir","Young"]:continue
  var mesh=child.mesh
  var source=mesh.surface_get_material(0)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://wood/needles.gdshader")
  mat.set_shader_parameter("bark",source.albedo_texture)
  mat.set_shader_parameter("range_m",{"Leaf":29.,"Young":39.,"Cap":12.,"Stone":37.,"Moss":37.}.get(k,60.))
  mat.set_shader_parameter("foliage",k in ["Spire","Fir","Young","Leaf","Dry"])
  h.canopies.append(mat)
  mesh.surface_set_material(0,mat)
  plants[k]=mesh
  beds[k]=[]
 kit.free()
 var pines=preload("res://wood/pines.glb").instantiate()
 for child in pines.get_children():
  var k={"Cedar":"Spire","Silver":"Fir","Sapling":"Young"}[str(child.name)]
  for i in child.mesh.get_surface_count():
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://wood/needles.gdshader")
   mat.set_shader_parameter("bark",child.mesh.surface_get_material(i).albedo_texture)
   mat.set_shader_parameter("range_m",39. if k=="Young" else 60.)
   mat.set_shader_parameter("foliage",i>0)
   h.canopies.append(mat)
   child.mesh.surface_set_material(i,mat)
  plants[k]=child.mesh
  beds[k]=[]
 pines.free()
 # Reuse occupied trunk cells. The old paths and collision map stay valid.
 for i in 4:
  for j in range(trees[i].size()-1,-1,-1):
   var t=trees[i][j]
   var x=(t.origin.x-443.)*100.
   var z=(t.origin.z-456.)*100.
   var strength=smoothstep(93.,135.,x)*(1.-smoothstep(214.,250.,x))
   if strength<=0. or rng.randf()>.95*strength:continue
   trees[i].remove_at(j)
   var edge=absf(z-h.trail(x))
   var k="Spire" if rng.randf()<.54 or edge<6. else "Fir"
   if edge>7. and rng.randf()<.058:k="Dry"
   var height=rng.randf_range(12.,19.) if k=="Spire" else rng.randf_range(6.5,13.)
   place(k,x,z,height,.042,rng.randf_range(.79,1.04))
 # Groves break at the sunlit bend. Keep the wheel tracks unobstructed.
 for side in [-1.,1.]:
  for j in 84:
   var x=108.+j*1.52+rng.randf_range(-.6,.6)
   var d=rng.randf_range(2.8,7.6)
   var z=h.trail(x)+side*d
   var opening=(absf(x-174.)<7. and side<0.) or (absf(x-207.)<5. and side>0.)
   if not opening and rng.randf()<.42:place("Young",x,z,rng.randf_range(.7,4.1),.08,rng.randf_range(.7,1.12))
   if j%4==1:
    place("Stone" if j%8==1 else "Moss",x,z,rng.randf_range(.65,1.65),.36,1.55)
    place("Stone",x+.62,z-side*.42,rng.randf_range(.3,.76),.31,1.4)
   var start=rng.randf_range(2.05,3.85)
   for a in (1 if opening else rng.randi_range(2,8)):
    var xx=x+rng.randf_range(-1.,1.)
    var spread=start+rng.randf_range(-.18,2.6)
    var zz=h.trail(xx)+side*spread
    place("Leaf",xx,zz,rng.randf_range(.21,.57)*minf(1.6,spread*.35),.14,rng.randf_range(.8,1.45))
   if j%3==0:
    for a in 4:place("Cap",x+rng.randf_range(-.29,.29),h.trail(x)+side*rng.randf_range(2.,2.47),rng.randf_range(.095,.235),.09)
 # Low fronds follow the ragged inside edge, independent from tree placement.
 for i in 155:
  var x=rng.randf_range(113.,229.)
  var side=1. if i%2 else -1.
  var band=rng.randf_range(1.95,3.2)
  for n in 3:
   var xx=x+rng.randf_range(-.57,.57)
   place("Fern",xx,h.trail(xx)+side*(band+rng.randf_range(-.12,.46)),rng.randf_range(.36,.71),.095,1.16)
 # Independent pockets of ground cover further into the wood.
 for i in 94:
  var x=rng.randf_range(96.,253.)
  var side=1. if i%2 else -1.
  var band=rng.randf_range(5.5,13.)
  if absf(x-174.)<8. and side<0.:continue
  for n in rng.randi_range(3,7):
   var xx=x+rng.randf_range(-1.5,1.5)
   var zz=h.trail(xx)+side*(band+rng.randf_range(-1.,1.))
   var kind=["Leaf","Fern","Tuft","Fern"][rng.randi_range(0,3)]
   place(kind,xx,zz,rng.randf_range(.22,.71),.14,rng.randf_range(.83,1.45))

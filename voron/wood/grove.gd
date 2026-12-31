extends RefCounted
var rng=RandomNumberGenerator.new()
var beds
var hunt
var shade
func place(kind,x,z,height,sink=.08,width=1.):
 var p=hunt.v.ground(hunt.v.spot(Vector2(x,z)))
 var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,1.,width)*height*.01)
 beds[kind].append(Transform3D(basis,p-Vector3.UP*.01*height*sink))
 if height>1. and not kind.begins_with("Bed"):hunt.ground_shade(shade,p,clampi(roundi(height*1.3),4,12))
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
  mat.set_shader_parameter("stone",k in ["Stone","Moss"])
  mat.set_shader_parameter("leafy",k in ["Leaf","Cap"])
  mat.set_shader_parameter("foliage",k in ["Spire","Fir","Young","Leaf","Dry"])
  h.canopies.append(mat)
  mesh.surface_set_material(0,mat)
  plants[k]=mesh
  beds[k]=[]
 kit.free()
 beds["Young"]=[]
 beds["Spire"]=[]
 beds["Fir"]=[]
 # Poly Haven models are normalized to unit height and share the same root.
 var detail=preload("res://wood/taiga.glb").instantiate()
 for node in detail.get_children():
  var fern=node.name=="Bracken"
  var key={"HighFirFar":"Spire","LowFirFar":"Fir","HighFir":"SpireNear","LowFir":"FirNear","Bracken":"Fern"}[str(node.name)]
  var mesh=node.mesh
  for surface in mesh.get_surface_count():
   var twig=mesh.surface_get_material(surface).resource_name.ends_with("_twig")
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://wood/scan.gdshader")
   mat.set_shader_parameter("fern",fern)
   mat.set_shader_parameter("cutout",fern or twig)
   mat.set_shader_parameter("range_m",24. if fern else 55.)
   if fern:
    mat.set_shader_parameter("albedo",preload("res://wood/ph/fern_02_diff_1k.jpg"))
    mat.set_shader_parameter("mask",preload("res://wood/ph/fern_02_alpha_1k.jpg"))
   elif twig:
    mat.set_shader_parameter("albedo",preload("res://wood/ph/fir_tree_01_twig_diff_1k.jpg"))
    mat.set_shader_parameter("mask",preload("res://wood/ph/twig.png"))
   else:
    mat.set_shader_parameter("albedo",preload("res://wood/ph/fir_tree_01_bark_diff_1k.jpg"))
    mat.set_shader_parameter("relief",preload("res://wood/ph/fir_tree_01_bark_nor_gl_1k.jpg"))
   h.canopies.append(mat)
   mesh.surface_set_material(surface,mat)
  plants[key]=mesh
 plants["Young"]=plants["Fir"]
 detail.free()
 # Reuse occupied trunk cells. The old paths and collision map stay valid.
 for i in 4:
  for j in range(trees[i].size()-1,-1,-1):
   var t=trees[i][j]
   var x=(t.origin.x-443.)*100.
   var z=(t.origin.z-456.)*100.
   var strength=smoothstep(32.,63.,x)*(1.-smoothstep(244.,274.,x))
   if strength<=0. or rng.randf()>strength:continue
   trees[i].remove_at(j)
   var edge=absf(z-h.trail(x))
   var k="Spire" if rng.randf()<.58 else "Fir"
   if edge>7. and rng.randf()<.058:k="Dry"
   var height=rng.randf_range(12.,19.) if k=="Spire" else rng.randf_range(6.5,13.)
   place(k,x,z,height,.023,rng.randf_range(1.24,1.64))
 # Groves break at the sunlit bend. Keep the wheel tracks unobstructed.
 for side in [-1.,1.]:
  for j in 141:
   var x=49.+j*1.52+rng.randf_range(-.6,.6)
   var d=rng.randf_range(2.8,7.6)
   var z=h.trail(x)+side*d
   var opening=(absf(x-174.)<7. and side<0.) or (absf(x-207.)<5. and side>0.)
   if not opening and rng.randf()<.58:place("Young",x,z,rng.randf_range(.95,5.9),.064,rng.randf_range(1.02,1.54))
   if j%4==1:
    place("Stone" if j%8==1 else "Moss",x,z,rng.randf_range(.53,1.3),.52,1.32)
    place("Stone",x+.62,z-side*.42,rng.randf_range(.3,.76),.31,1.4)
   var start=rng.randf_range(2.05,3.85)
   for a in (1 if opening else rng.randi_range(2,8)):
    var xx=x+rng.randf_range(-1.,1.)
    var spread=start+rng.randf_range(-.18,2.6)
    var zz=h.trail(xx)+side*spread
    place("Fern" if a%3 else "Leaf",xx,zz,rng.randf_range(.13,.41),.055,rng.randf_range(.76,1.1))
   if j%3==0:
    for a in 4:place("Cap",x+rng.randf_range(-.29,.29),h.trail(x)+side*rng.randf_range(2.,2.47),rng.randf_range(.095,.235),.09)
 # Low fronds follow the ragged inside edge, independent from tree placement.
 for i in 214:
  var x=rng.randf_range(50.,260.)
  var side=1. if i%2 else -1.
  var band=rng.randf_range(1.95,3.2)
  for n in 5:
   var xx=x+rng.randf_range(-.57,.57)
   place("Fern",xx,h.trail(xx)+side*(band+rng.randf_range(-.12,.46)),rng.randf_range(.31,.65),.035,.95)
 # Independent pockets of ground cover further into the wood.
 for i in 203:
  var x=rng.randf_range(50.,258.)
  var side=1. if i%2 else -1.
  var band=rng.randf_range(4.4,11.)
  if absf(x-174.)<8. and side<0.:continue
  for n in rng.randi_range(3,7):
   var xx=x+rng.randf_range(-1.5,1.5)
   var zz=h.trail(xx)+side*(band+rng.randf_range(-1.,1.))
   var kind=["Leaf","Fern","Fern","Fern"][rng.randi_range(0,3)]
   place(kind,xx,zz,rng.randf_range(.22,.71),.14,rng.randf_range(.83,1.45))
 # Small colonies around tree bases. Keep the two open bends and bare trail.
 rng.seed=576091
 for side in [-1.,1.]:
  for j in 460:
   var x=rng.randf_range(42.,267.)
   var d=rng.randf_range(2.35,14.)
   if (side<0. and absf(x-174.)<7.) or (side>0. and absf(x-207.)<5.):continue
   var z=h.trail(x)+side*d
   var at=Vector2i((Vector2(x,z)*4.+Vector2(64,208)).round())
   var roots=shade.get_pixelv(at).r
   if roots>.82:continue
   var pocket=.5+.5*sin(.42*x+side)*cos(.78*z)
   if pocket+roots*.7<.37:continue
   if roots>.26 and j%4==0:place("Moss",x,z,rng.randf_range(.15,.43),.48,1.56)
   var radius=rng.randf_range(.39,1.23)
   for n in rng.randi_range(5,11):
    var phi=n*2.39996
    var offset=radius*sqrt(n*.1)
    var xx=x+offset*cos(phi)
    var zz=z+offset*sin(phi)
    if absf(zz-h.trail(xx))<1.92:continue
    var size=rng.randf_range(.11,.33)*(1.-.41*offset)
    var fern=n%4==0
    place("Fern" if fern else "Leaf",xx,zz,size*(1.55 if fern else 1.),.09,1.28)

 # An independent shade-loving layer. No new blocking trunks or navigation cells.
 for k in ["Fern","Leaf","Young","Moss"]:
  plants["Bed"+k]=plants[k]
  beds["Bed"+k]=[]
 h.w.flora.root_field=shade
 rng.seed=470991
 for j in 1210:
  var x=rng.randf_range(38.,269.)
  var side=1. if j%2 else -1.
  var d=rng.randf_range(2.2,17.)
  if (side<0. and absf(x-174.)<7.) or (side>0. and absf(x-207.)<5.):continue
  var z=h.trail(x)+side*d
  var cover=h.w.flora.mask_density(Vector2(x,z),false,.035)
  var shade_patch=h.w.flora.meadow.get_noise_2d(x*14.,z*14.)
  if shade_patch+cover*.74<.04:continue
  if d>4. and cover<.4 and j%4==0:
   place("BedYoung",x,z,rng.randf_range(.62,2.25),.071,rng.randf_range(1.38,1.95))
  for n in rng.randi_range(7,15):
   var offset=Vector2.from_angle(n*2.39996)*sqrt(n*.14)
   var xx=x+offset.x
   var zz=z+offset.y
   if absf(zz-h.trail(xx))<1.88:continue
   var fern=n%4==0
   var size=rng.randf_range(.18,.36)*(.96-.22*offset.length())
   place("BedFern" if fern else "BedLeaf",xx,zz,size*(1.85 if fern else 1.),.095,1.43)
 ravine(plants)

# A sequence of sheltered banks, interrupted by two clearings. The lowered
# branches use the low fir's twig surface at existing mature trunk positions.
func ravine(plants):
 rng.seed=481712
 var crown=plants["Fir"].duplicate()
 crown.surface_remove(1)
 plants["Bough"]=crown
 beds["Bough"]=[]
 for type in ["Spire","Fir"]:
  for t in beds[type]:
   var q=(Vector2(t.origin.x,t.origin.z)-Vector2(443.,456.))*100.
   var d=q.y-hunt.trail(q.x)
   if q.x<118. or q.x>238. or absf(d)>10.:continue
   if (d>0. and absf(q.x-162.)<3.6) or (d<0. and absf(q.x-193.)<4.):continue
   if (d<0. and absf(q.x-174.)<8.) or (d>0. and absf(q.x-207.)<6.):continue
   var span=minf(absf(d)+.86,rng.randf_range(3.9,6.1))
   var b=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(span*.05,.01*rng.randf_range(5.2,8.1),span*.05))
   var base=hunt.v.ground(hunt.v.spot(q))
   var road=hunt.v.ground(hunt.v.spot(Vector2(q.x,hunt.trail(q.x))))
   base.y=maxf(base.y+.004,road.y+.022)
   var lean=Basis(Vector3.BACK,.056*sin(q.x*14.+q.y))
   base=t.origin+lean*(base-t.origin)
   b=lean*b
   beds["Bough"].append(Transform3D(b,base))
 for side in [-1.,1.]:
  for j in 160:
   var x=118.+j*.75+rng.randf_range(-.3,.3)
   var gap=(side<0. and absf(x-174.)<7.) or (side>0. and absf(x-207.)<5.)
   var band=2.28+1.23*(.5+.5*sin(.47*x+side))
   var z=hunt.trail(x)+side*band
   if not gap and j%5==1 and band>2.65:
    place("BedYoung",x,z,rng.randf_range(2.4,6.3),.065,1.44)
   if j%11==3:
    for n in 4:
     place("BedMoss",x+.39*n,z+side*.36*sin(n),rng.randf_range(.43,1.4),.45,1.64)
   # Low mats break the verge without filling either wheel track.
   for n in 18:
    var xx=x+rng.randf_range(-.68,.68)
    var edge=1.64+.23*sin(xx*1.35+side)+rng.randf_range(.04,1.93)
    var zz=hunt.trail(xx)+side*edge
    var size=rng.randf_range(.085,.245)*smoothstep(1.2,2.38,edge)
    place("BedFern" if n%6==0 else "BedLeaf",xx,zz,size,.075,1.86)

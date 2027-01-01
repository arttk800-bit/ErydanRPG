extends RefCounted
const BASE=Vector2(443.,456.)
const LEVEL=8.719
const SIZE=Vector2i(289,209)
const START=Vector2(-144.,-136.)
var data:Image
var surface=ShaderMaterial.new()
var water=MeshInstance3D.new()
var last=Vector2.INF
var wake=0.
# Red is the correction to the original relief in world units. Green stores
# signed water depth in metres. Both are bilinear on the same one-metre grid.
func bake(sampler):
 var result=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGH)
 for j in SIZE.y:
  var y=START.y+j
  for i in SIZE.x:
   var x=START.x+i
   var q=Vector2(x,y)
   var edge=smoothstep(0.,13.,minf(minf(i,SIZE.x-1-i),minf(j,SIZE.y-1-j)))
   var coast=(Vector2(x+83.,y+23.)/Vector2(49.,72.)).length()
   var bay=(1.-coast)*44.+2.8*sin(y*.14)+1.4*sin(y*.32+x*.15)
   var lake=(1.-(Vector2(x-43.,y+40.)/Vector2(27.,18.)).length())*18.+1.47*sin(x*.31+y*.12)+.79*sin(y*.41)
   var stream=3.45+.84*sin(x*.42)-absf(y+31.+3.1*sin(.115*x)+1.3*sin(.27*x))
   stream=minf(stream,minf(x+63.,44.-x))
   var shore=maxf(stream,maxf(lake,bay))
   var margin=minf(x+18.,-y-18.)
   var village=1.-smoothstep(0.,7.,-margin)
   village=maxf(village,maxf(smoothstep(19.,29.,-x),smoothstep(18.,24.,-y)))
   var blend=smoothstep(-10.,-1.,shore)*edge*village
   var offset=0.
   var depth=-20.
   if blend>0.:
    var height=sampler.height(BASE+q*.01)
    var bed=LEVEL-.01*clampf(shore*.245,-2.4,3.8)
    offset=(bed-height)*blend
    depth=minf(100.*(LEVEL-height-offset),minf(shore*.245,16.*(blend-.72)))
   # Low knolls frame the open water without changing the village foundations.
   var wild=maxf(smoothstep(21.,42.,-x),smoothstep(19.,37.,-y))
   offset+=.01*edge*wild*(1.-smoothstep(-14.,-5.,shore))*(1.9+1.6*sin(.143*x+.05*y)+1.35*cos(.117*y-.09*x)+.38*sin(.47*x-.25*y))
   if x< -111. and shore< -1.:
    var ridge=smoothstep(-144.,-131.,x)*(1.-smoothstep(-133.,-107.,x))
    offset+=ridge*(1.-smoothstep(-8.,-1.,shore))*(.089+.034*sin(.09*y)+.018*cos(.23*y+x*.28))
   result.set_pixel(i,j,Color(offset,depth,0.))
 data=result
 sampler.inlet=self

func sample(p):
 var q=(p-BASE)*100.-START
 if q.x<0 or q.y<0 or q.x>=SIZE.x-1 or q.y>=SIZE.y-1:return Color(0.,-20.,0.)
 var i=int(q.x)
 var j=int(q.y)
 return data.get_pixel(i,j).lerp(data.get_pixel(i+1,j),q.x-i).lerp(data.get_pixel(i,j+1).lerp(data.get_pixel(i+1,j+1),q.x-i),q.y-j)
func depth(p):return sample(p).g

func install(w):
 var tex=ImageTexture.create_from_image(data)
 # Share the existing relief sampler on mobile. Two blank rows separate tiles.
 var base=w.flora.sampler.relief.duplicate()
 base.convert(Image.FORMAT_RGH)
 var atlas=Image.create(1536,723,false,Image.FORMAT_RGH)
 atlas.blit_rect(base,Rect2i(0,0,1536,512),Vector2i.ZERO)
 atlas.blit_rect(data,Rect2i(Vector2i.ZERO,SIZE),Vector2i(0,514))
 w.mat.set_shader_parameter("relief",ImageTexture.create_from_image(atlas))
 surface.shader=preload("res://wood/inlet.gdshader")
 surface.set_shader_parameter("inlet",tex)
 surface.set_shader_parameter("grain",w.mat.get_shader_parameter("grain"))
 var plane=PlaneMesh.new()
 plane.size=Vector2(2.88,2.08)
 plane.subdivide_width=143
 plane.subdivide_depth=103
 water.mesh=plane
 water.material_override=surface
 water.position=Vector3(443.,LEVEL,455.68)
 water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 w.vp.add_child(water)
func step(w,dt):
 var p=w.link.shown[w.link.mine]
 var d=depth(p)
 var dist=p.distance_to(last)
 wake=move_toward(wake,1. if d>0. and dist>.00002 and dist<.04 else 0.,dt*3.)
 last=p
 surface.set_shader_parameter("clock",w.sim_clock)
 surface.set_shader_parameter("actor",(p-BASE)*100.)
 surface.set_shader_parameter("wake",wake)
 surface.set_shader_parameter("gust",w.air.gust)
 surface.set_shader_parameter("sun_dir",w.sky.global_basis.z)
 surface.set_shader_parameter("frost",w.weather.ice)

# Cluster existing vegetation in distinct ribbons, keeping the landing clear.
func dress(h,trees,beds,woods):
 var rng=RandomNumberGenerator.new()
 rng.seed=590812
 for k in beds:
  var dry=[]
  for t in beds[k]:
   if depth(Vector2(t.origin.x,t.origin.z))<-.04:dry.append(t)
  beds[k]=dry
 var centers=[Vector2(-29.,-8.),Vector2(-24.,10.),Vector2(-35.,17.),Vector2(-25.,-23.),Vector2(7.,-23.),Vector2(34.,-19.),Vector2(55.,-19.),Vector2(68.,-29.),Vector2(17.,-43.),Vector2(4.,-38.),Vector2(-16.,-41.)]
 centers.append_array([Vector2(-28.,5.),Vector2(-32.,-4.),Vector2(-23.,-2.)])
 for patch in centers:
  for i in 114:
   var point=patch+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*rng.randf_range(3.,7.5)
   var p=BASE+point*.01
   var d=depth(p)
   if d>-.055 or (point.x> -20. and point.y> -17.):continue
   if p.distance_to(h.l.LANDING)<.023:continue
   var kind="Flowers" if i%5!=0 else "Tuft"
   var size=rng.randf_range(.0031,.0062)
   if i<7 and patch.distance_to(Vector2(-22.6,1.2))>7.:
    kind="Brush"
    size=rng.randf_range(.008,.021)
   if i<2:
    kind="Moss"
    size=rng.randf_range(.006,.019)
   var origin=h.v.ground(p)-Vector3.UP*size*(.32 if kind=="Moss" else .09)
   beds[kind].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*1.17,size,size*1.17)),origin))
 # A broken skyline on the opposite bank, with occasional gaps.
 for j in 128:
  var y=-110.+j*1.21+rng.randf_range(-.7,.7)
  if sin(.18*y)>.78 and j%4!=0:continue
  var q=Vector2(rng.randf_range(-139.,-127.),y)
  var p=BASE+q*.01
  if depth(p)>-.8:continue
  var k=rng.randi_range(0,1)
  var size=rng.randf_range(.085,.225)
  var origin=h.v.ground(p)-Vector3.UP*size*(woods[k].get_aabb().position.y+.084)
  trees[k].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*.84,size,size*.84)),origin))
 for i in 430:
  var q=Vector2(rng.randf_range(-118.,104.),rng.randf_range(-103.,57.))
  if q.x> -21. and q.y> -22.:continue
  if q.x< -20. and q.y> -9. and q.y<11.:continue
  var p=BASE+q*.01
  if depth(p)>-.65:continue
  var k=rng.randi_range(2,3) if q.y> -63. else rng.randi_range(0,3)
  var size=rng.randf_range(.047,.132)
  var origin=h.v.ground(p)-Vector3.UP*size*(woods[k].get_aabb().position.y+.035)
  # Keep the original trunk cells, yaw sequence and clear lane to the water.
  var yaw=rng.randf()*TAU
  var edge=sin(q.x*.26+q.y*.11)+.54*cos(q.y*.39)
  if q.distance_to(Vector2(-22.6,1.2))<59. and edge>-.52:
   var kind="Dry" if i%13==0 else ("Fir" if edge<.46 else "Spire")
   var height=size*(1.34 if kind=="Spire" else 1.)
   var root=h.v.ground(p)-Vector3.UP*height*.068
   beds[kind].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*height),root))
  else:
   trees[k].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),origin))
  var cell=h.l.cell(p)
  if h.l.walking.is_in_boundsv(cell):
   h.l.walking.set_point_solid(cell)
   h.l.mounted_grid.set_point_solid(cell)
 # Frame the water without closing the path between the stable and the bay.
 for entry in [["Spire",-28.,5.7,12.],["Fir",-31.,6.8,6.4],["Young",-26.,5.2,2.1],["Fir",-27.,-8.3,8.1],["Spire",-30.,-10.4,14.4],["Dry",-32.,-8.6,6.3],["Young",-28.,-7.4,1.8]]:
  var p=BASE+Vector2(entry[1],entry[2])*.01
  var cell=h.l.cell(p)
  if depth(p)>-.32 or not h.l.walking.is_in_boundsv(cell) or h.l.walking.is_point_solid(cell):continue
  var height=entry[3]*.01
  var basis=Basis(Vector3.UP,entry[1]*2.31).scaled(Vector3.ONE*height)
  beds[entry[0]].append(Transform3D(basis,h.v.ground(p)-Vector3.UP*height*.070))
  h.l.walking.set_point_solid(cell)
  h.l.mounted_grid.set_point_solid(cell)

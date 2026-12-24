extends "res://settlement.gd"
# All coordinates are local to the threshold. Roof, infill and yard form one batch.
var eave=0.
var ridge=0.
var half=0.
var broad=0.
var hearth=Vector3.ZERO
var straw="928061"

func foot(x,z):
 var v=position+basis*Vector3(x,0,z)
 return land_ref.altitude(v.x,v.z)-position.y

func beam(a,b,r,col):
 var axis=(b-a).normalized()
 var across=axis.cross(Vector3.BACK if absf(axis.z)<.87 else Vector3.RIGHT).normalized()
 rot=Basis(across,axis,across.cross(axis))
 origin=(a+b)*.5
 box(0,0,0,r,a.distance_to(b)+.01,r,col,0.,2 if absf(axis.y)>.56 else 1)
 origin=Vector3.ZERO
 rot=Basis.IDENTITY

func thatch(size):
 # Reeds run downslope. Each course laps over the next and curls at the eave.
 var width=broad+.206
 var span=half+.23
 var cap=width*.76
 var count=24
 for side in [-1,1]:
  var previous=[]
  for row in 9:
   var t=row/8.
   var line=[]
   for j in count+1:
    var u=2.*j/count-1.
    var x=u*lerpf(cap,width,smoothstep(.0,.44,t))
    var sag=.042*(1.-u*u)+.014*sin(u*6.+size.x)
    var y=lerpf(ridge,eave-.145,t)-sag-.061*sin(t*PI)+.009*sin(j*4.3+t)
    var z=side*(span*t+.021*sin(j*3.1)*t)
    var v=Vector3(x,y,z)
    line.append(v)
    if row==0 or j==0:continue
    material_id=10
    face(previous[j-1],previous[j],v,straw,line[j-1])
    if row==8:
     var drop=Vector3.DOWN*(.087+rng.randf()*.044)
     material_id=11
     face(line[j-1],v,v+drop,"796044",line[j-1]+drop)
     for k in 3:
      var p=line[j-1].lerp(v,k/3.)
      beam(p,p+drop*1.16+Vector3.BACK*.024*side,.011,"735839")
   for end in [0,count]:
    if row==0:continue
    var a=previous[end]
    var b=line[end]
    material_id=11
    face(a,b,b-Vector3.UP*.135,"746043",a-Vector3.UP*.135)
   previous=line
  var x=side*broad
  material_id=8
  face(Vector3(x,eave,-half),Vector3(x,eave,half),Vector3(x,ridge-.135,0),"967558")
  for k in [-1,1]:
   beam(Vector3(x,eave-.03,k*half),Vector3(x,ridge-.138,0),.059,WOOD)
  box(x,eave+.136,0,.052,.21,.152,DARK)
  for k in [-1,0,1]:box(x*1.043,eave+.13,k*.054,.027,.237,.015,WOOD)
 for j in 12:
  var x=(j-5.5)*cap/6.
  box(x,ridge-.03-.042*(1.-pow(x/cap,2)),0,cap/6.+.016,.134,.238,"796044",.025*sin(j),10)
 for j in 6:
  var x=(j-2.5)*cap/3.
  for signum in [-1,1]:
   beam(Vector3(x-.042,ridge+.059,0),Vector3(x+.018,ridge-.18,signum*.214),.021,"543e28")

func shutter(x,z,s):
 var y=.455
 box(x,y,z,.306,.339,.052,"30231b")
 box(x,y,z+s*.026,.221,.245,.023,"332515",0.,7)
 for j in [-1,0,1]:
  box(x+j*.117,y,z+s*.055,.019,.282,.043,"402d20")
  box(x,y+j*.13,z+s*.055,.254,.019,.043,"402d20")
 box(x,y-.166,z+s*.051,.369,.046,.138,"5e4836")
 for j in [-1,1]:
  box(x+j*.206,y,z+s*.023,.118,.275,.032,"6b523a",j*.034)
  for k in [-1,1]:box(x+j*.206,y+k*.083,z+s*.043,.128,.029,.023,"493525")

func barrel(x,z):
 var y=foot(x,z)
 material_id=2
 section(x,y,z,[[0,.106,.106,0],[.151,.131,.131,0],[.31,.102,.102,0]],"78573a",12)
 box(x,y+.311,z,.161,.012,.16,"624932")
 for k in [.052,.236]:
  material_id=9
  section(x,y+k,z,[[0,.122,.122,0],[.021,.124,.124,0]],"393632",12)

func garden():
 var z=-half-.61
 var a=-broad
 var b=broad
 for i in 3:
  var x=lerpf(a,b,(i+.5)/3.)
  for j in 7:
   var p=x+.045*sin(j*4.)
   var q=z+(j-3)*.131
   var y=foot(p,q)
   box(x,y-.047,q,.47,.136,.177,"473423",0.,8)
   for k in 5:
    var angle=k*TAU/5.+i
    var v=Vector3(cos(angle),0,sin(angle))
    var o=Vector3(p,y+.04,q)
    material_id=0
    var edge=v.cross(Vector3.UP)*.05
    face(o,o+v*.063+edge+Vector3.UP*.06,o+v*.119+Vector3.UP*.112,["68713f","899354","47552e"][k%3],o+v*.063-edge+Vector3.UP*.052)
 for edge in [[Vector2(a-.08,z+.45),Vector2(a-.08,z-.6)],[Vector2(a-.08,z-.6),Vector2(b+.06,z-.6)],[Vector2(b+.06,z-.6),Vector2(b+.06,z+.45)]]:
  var prev
  var n=ceili(edge[0].distance_to(edge[1])/.36)
  for i in n+1:
   var p=edge[0].lerp(edge[1],float(i)/n)
   var pt=Vector3(p.x,foot(p.x,p.y),p.y)
   beam(pt-Vector3.UP*.05,pt+Vector3.UP*(.33+.047*rng.randf()),.044,"57402a")
   if i:
    for k in 5:
     var off=Vector3.UP*(.077+k*.049)
     var wave=Vector3.RIGHT.cross(Vector3.UP)*(.019 if k%2 else -.018)
     beam(prev+off+wave,pt+off-wave,.029,"886b46")
   prev=pt

func cottage(size,kind):
 rng.seed=hash(position)
 half=size.y*.5
 broad=size.x*.5
 eave=.917 if kind==0 else 1.06
 ridge=eave+half*rng.randf_range(1.11,1.34)
 straw=["897049","948060","806746","a28a62"][rng.randi()%4]
 var plaster=["c1a982","ba976e","aa9278","c3ae8a"][rng.randi()%4]
 box(0,eave*.5,0,size.x,eave,size.y,plaster,0.,8)
 box(0,.068,0,size.x+.04,.139,size.y+.041,"786e5c",0.,5)
 for s in [-1,1]:
  var z=s*(half+.024)
  for y in [.151,eave-.104]:box(0,y,z,size.x+.085,.065,.057,"4f3727")
  for j in [-1,1]:
   var x=j*(broad-.032)
   box(x,eave*.5,z,.083,eave,.076,"483022",.015*sin(x))
   box(j*broad,eave*.5,0,.076,eave,.065,WOOD)
   beam(Vector3(j*broad,.158,s*(half-.04)),Vector3(j*broad,eave-.08,s*.051),.059,"61432b")
   box(j*.205,.414,z,.061,.783,.079,WOOD)
   if s>0 or j<0:shutter(j*broad*.607,z,s)
   else:beam(Vector3(.24,.17,z),Vector3(broad-.064,eave-.11,z),.066,WOOD)
 box(0,.332,half+.046,.395,.643,.057,DARK)
 for i in 5:box((i-2)*.064,.334,half+.082,.061,.622,.031,["644630","715038","5e3d26"][i%3])
 for y in [.159,.528]:box(0,y,half+.103,.336,.034,.02,"362b22")
 box(.102,.31,half+.119,.037,.053,.025,"201f19")
 box(0,.69,half+.062,.54,.088,.138,"463020")
 thatch(size)
 if kind==1 or int(position.z)%3==0:
  var cx=.33
  var top=eave+.29
  var front=half*.91
  box(cx,top,front,.39,.336,.31,"9d835f",0.,8)
  material_id=8
  face(Vector3(cx-.196,top+.16,front+.16),Vector3(cx+.196,top+.16,front+.16),Vector3(cx,top+.371,front+.16),"a48862")
  box(cx,top,front+.162,.196,.231,.029,"302921")
  for k in [-1,0,1]:box(cx+k*.064,top,front+.18,.026,.228,.042,WOOD)
  for side in [-1,1]:
   box(cx+side*.139,top+.241,front-.069,.414,.082,.681,"795735",-side*.78,10)
   box(cx+side*.178,top,front+.163,.033,.356,.049,WOOD)
  box(cx,top-.153,front+.162,.46,.046,.123,"503628")
 hearth=Vector3(-broad*.54,ridge+.248,-.17)
 box(hearth.x,ridge-.115,hearth.z,.194,.726,.187,"806c56",0.,5)
 box(hearth.x,hearth.y-.047,hearth.z,.233,.084,.229,"554636",0.,5)
 box(hearth.x,hearth.y,hearth.z,.123,.012,.139,"2c2420")

func shed():
 var x=broad+.436
 for s in [-1,1]:
  var z=s*half*.86
  beam(Vector3(x,foot(x,z)-.06,z),Vector3(x,.544,z),.052,"60472e")
  beam(Vector3(broad,.734,z),Vector3(x+.06,.54,z),.058,"614931")
 for j in 9:
  box(x-.192,.667,(j-4)*half*.237,.602,.043,half*.232,"675137",-.345)
 for k in 10:
  var px=broad+.099+(k%3)*.123
  var y=foot(px,0)+.078+.109*int(k/3)
  box(px,y,.026*sin(k),.115,.11,.73+.048*sin(k),"69462d",0.,1)
  box(px,y,.39+.045*sin(k),.105,.096,.033,"b08a5e")
 barrel(-broad+.102,half+.32)
 barrel(-broad-.161,half+.203)

var projection=ShaderMaterial.new()
var smoke=ShaderMaterial.new()
var plume
func ambience():
 projection.shader=preload("res://spill.gdshader")
 var patch=SurfaceTool.new()
 patch.begin(Mesh.PRIMITIVE_TRIANGLES)
 patch.set_material(projection)
 for s in [-1,1]:
  for i in 12:
   for j in 8:
    for dp in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
     var uv=(Vector2(j,i)+dp)/Vector2(8,12)
     var x=s*broad*.607+(uv.x-.5)*.84
     var z=half+.082+uv.y*1.36
     patch.set_uv(uv)
     patch.add_vertex(Vector3(x,foot(x,z)+.021,z))
 var light=MeshInstance3D.new()
 light.mesh=patch.commit()
 light.visibility_range_end=28.
 light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(light)
 plume=MeshInstance3D.new()
 plume.mesh=QuadMesh.new()
 plume.mesh.size=Vector2(1.42,1.93)
 plume.mesh.center_offset=Vector3.UP*.965
 plume.position=hearth-Vector3.UP*.03
 smoke.shader=preload("res://hearth.gdshader")
 smoke.set_shader_parameter("lut",land_ref.lut)
 plume.material_override=smoke
 plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 plume.extra_cull_margin=1.6
 plume.visibility_range_end=32.
 add_child(plume)

extends Node3D
var field: Image
var path_mask=FileAccess.get_file_as_bytes("res://paths.bin")

func in_corridor(p,radius):
 var base=Vector2i(p.round())
 var reach=ceili(radius)
 for y in range(base.y-reach,base.y+reach+1):
  for x in range(base.x-reach,base.x+reach+1):
   if x>=0 and x<1536 and y>=0 and y<1024 and path_mask[1536*y+x] and p.distance_squared_to(Vector2(x,y))<radius*radius:return true
 return false
var rng=RandomNumberGenerator.new()
var types=[]
var grass=2
func set_grass(level):
 if grass==level:return
 grass=level
 for child in chunks.values():child.queue_free()
 chunks.clear()
 completed=[]
var levels=[]
var lod=0
var completed=[]
var undergrowth:ShaderMaterial
var chunks={}
var felled={}
var st:SurfaceTool
var material=ShaderMaterial.new()
func height(p:Vector2):
 var a=clampi(floori(p.x),0,1534)
 var b=clampi(floori(p.y),0,1022)
 var s=p.x-a
 return lerpf(lerpf(read(a,b),read(a+1,b),s),lerpf(read(a,b+1),read(a+1,b+1),s),p.y-b)
func read(x,y):
 var c=field.get_pixel(x,y)
 return c.r*85.+c.g*.33203125-16.
func tri(a,b,c,tint):
 var n=(c-a).cross(b-a).normalized()
 if n.y<0:n=-n
 st.set_normal(n)
 st.set_color(tint)
 for v in [a,b,c]:st.add_vertex(v)
func crown(pos,r,h,col,count=7,cone=false):
 var ring=[]
 for i in count:
  var a=i*TAU/count
  ring.append(pos+Vector3(cos(a)*r,rng.randf_range(-.21,.19)*h,sin(a)*r)*rng.randf_range(.69,1.22))
 for j in count:
  var p=ring[j]
  var q=ring[(j+1)%count]
  var k=rng.randf_range(.78,1.11)
  tri(p,q,pos+Vector3(0,h,0),col*Color(k,k,k))
  tri(p,q,pos-Vector3(0,h*(.18 if cone else .67),0),col.darkened(.33))
func setup(image,grain):
 field=image
 rng.seed=177
 material.shader=preload("res://foliage.gdshader")
 material.set_shader_parameter("grain",grain)
 undergrowth=material.duplicate()
 undergrowth.set_shader_parameter("small_detail",true)
 for i in 12:
  st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  if i<7:
   crown(Vector3.ZERO,.106,2.1,Color("513829"),5,true)
   if i<3:
    for l in 10:
     var tint=Color("193a32").lerp(Color("526634"),i*.24+l*.045)
     crown(Vector3.UP*(.45+l*.25),(.86-l*.066)*(1.-i*.11),1.04-l*.055,tint,11,true)
   else:
    var tone=Color(["ab6428","797033","9c4426","465632"][i-3])
    for l in 19:
     var a=l*2.4
     var r=.66-.023*l
     crown(Vector3(r*cos(a),.99+.09*l,r*sin(a)),.51,.50,tone.lightened(l*.009),7)
  elif i<10:
   for l in 4:
    crown(Vector3(.46*cos(l*2.4),l*.13,.43*sin(l*2.4)),.83,rng.randf_range(.56,.94),Color(["656461","716c60","45484a"][i-7]),7)
  elif i==10:
   for j in 3:crown(Vector3(j*.18,.12,0),.32,.37,Color("69622a"),6)
  else:
   for j in 13:
    var angle=j*2.39
    var ray=Vector3(cos(angle),0,sin(angle))
    var p=ray*rng.randf_range(.03,.24)
    var tangent=Vector3(-ray.z,0,ray.x)
    var v=p+ray*.086+Vector3.UP*rng.randf_range(.19,.42)
    var tint=Color("657730").lerp(Color("b4a250"),rng.randf())
    tri(p-tangent*.038,p+tangent*.038,v,tint)
  st.set_material(undergrowth if i>=10 else material)
  types.append(st.commit())
 levels.append(types)
 for level in [1,2]:
  var models=[]
  for i in 10:
   st=SurfaceTool.new()
   st.begin(Mesh.PRIMITIVE_TRIANGLES)
   if i<3:
    var tone=Color("193a32").lerp(Color("526634"),i*.24+.18)
    var layers=3 if level==1 else 1
    for j in layers:
     crown(Vector3.UP*(.46+j*.78),(.88-j*.19)*(1.-i*.11),1.37 if level==1 else 2.85,tone,7 if level==1 else 5,true)
   elif i<7:
    var tone=Color(["ab6428","797033","9c4426","465632"][i-3])
    crown(Vector3.UP*1.52,1.04,1.58,tone,8 if level==1 else 5)
    if level==1:
     crown(Vector3(.24,2.1,.18),.74,1.,tone,6)
   else:
    crown(Vector3.UP*.15,1.15,.98,Color(["656461","716c60","45484a"][i-7]),6 if level==1 else 4)
   st.set_material(material)
   models.append(st.commit())
  levels.append(models)
func scatter(key,amount=420):
 var groups=[]
 for i in 12:groups.append([])
 rng.seed=key.x*875739+key.y*2771+441
 for i in amount:
  var p=Vector2(key)*16.+Vector2(rng.randf(),rng.randf())*16.
  if p.x<1 or p.y<1 or p.x>=1534 or p.y>=1022:continue
  var h=height(p)
  if h<-.19 or h>24:continue
  var v=field.get_pixel(int(p.x),int(p.y))
  var size=rng.randf_range(.55,1.32)
  var k=11
  if i<95:
   if v.b<rng.randf_range(.1,1.0) or h<.37 or v.a<.15 or h>17 or p.y<95:continue
   k=rng.randi_range(0,2) if p.y<260 or v.a>.68 or rng.randf()<.45 else rng.randi_range(3,6)
  elif i<162:
   k=rng.randi_range(7,9)
   size*=.34 if h<.5 else .25
   if h>.55 and rng.randf()<.16:size*=4.5
   if h<.41 and rng.randf()<.32:size*=2.6
  else:
   if h<.08 or p.y<125 or v.a<.21:continue
   if i<194:k=10
   elif i>=420:size*=rng.randf_range(.60,1.17)
  var dims=Vector3.ONE*size
  if k<7:dims*=Vector3(1.08,1.56 if k<3 else 1.48,1.08)
  var tr=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(dims),Vector3(p.x,h-.04,p.y))
  var clearance=.48+size*(.40 if k<7 else .96)
  if k<7 or (k<10 and size>=.42):clearance=1.18+size*(.32 if k<7 else 1.26)
  if k<11 and in_corridor(p,clearance):continue
  if k<7 and felled.has(p):continue
  groups[k].append(tr)
 return groups
func build(key,detail):
 var root=Node3D.new()
 var groups=scatter(key,[194,420,810,1250][grass] if detail==0 else 162)
 for j in types.size():
  if groups[j].is_empty():continue
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=levels[detail][j]
  batch.instance_count=groups[j].size()
  for i in batch.instance_count:batch.set_instance_transform(i,groups[j][i])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=batch
  obj.set_meta("kind",j)
  if j>=10 or detail==2:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(obj)
 add_child(root)
 chunks[key]=root
 root.set_meta("full",detail==0)
 root.set_meta("quality",detail)
func refresh(p,span,aspect=2.,pitch=.8):
 material.set_shader_parameter("span",span)
 undergrowth.set_shader_parameter("span",span)
 # Hysteresis keeps a pinch near a boundary from swapping meshes every frame.
 if span>110.:lod=2
 elif span<50.:lod=0
 elif span>58. and span<99.:lod=1
 elif lod==0 and span>58.:lod=1
 elif lod==2 and span<99.:lod=1
 var center=Vector2i((p/16.).floor())
 var halfdiag=span*.5*sqrt(1.+pow(1./(aspect*sin(pitch)),2.))
 var limit=clampi(ceili((halfdiag+7.)/16.),2,11) if span<220. else -1
 var state=[center,limit,lod]
 if state==completed:return
 completed=[]
 for key in chunks.keys():
  var root=chunks[key]
  if (key-center).length()>limit+1.6 or limit<0:
   root.queue_free()
   chunks.erase(key)
  elif root.get_meta("quality")!=lod:
   for item in root.get_children():
    var kind=item.get_meta("kind")
    if kind<10:item.multimesh.mesh=levels[lod][kind]
    item.visible=kind<10 or lod==0
    item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod<2 and kind<10 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   root.set_meta("quality",lod)
 if limit<0:
  completed=state
  return
 var budget=[3,6,9][lod]
 for ring in range(limit+1):
  for x in range(-ring,ring+1):
   for y in range(-ring,ring+1):
    if maxi(abs(x),abs(y))!=ring or Vector2(x,y).length()>limit+.7:continue
    var key=center+Vector2i(x,y)
    if key.x<0 or key.y<0 or key.x>=96 or key.y>=64:continue
    if chunks.has(key):
     if lod!=0 or chunks[key].get_meta("full"):continue
     chunks[key].queue_free()
    build(key,lod)
    budget-=1
    if budget==0:return
 completed=state

func trees_at(key):
 var trees=[]
 var groups=scatter(key,95)
 for k in 7:
  for t in groups[k]:
   var p=Vector2(t.origin.x,t.origin.z)
   trees.append({"pos":p,"kind":k,"transform":t,"height":t.basis.y.length()*3.2})
 return trees
func remove_tree(p):
 felled[p]=true
 var key=Vector2i((p/16.).floor())
 if chunks.has(key):
  var old=chunks[key]
  old.hide()
  old.queue_free()
  chunks.erase(key)
  build(key,lod)

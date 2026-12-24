extends Node3D
var field: Image
var rng=RandomNumberGenerator.new()
var types=[]
var chunks={}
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
   for j in 9:
    var p=Vector3(rng.randf_range(-.18,.18),0,rng.randf_range(-.18,.18))
    tri(p,p+Vector3(.059,0,.03),p+Vector3(.083,rng.randf_range(.14,.37),0),Color("8f9044"))
  st.set_material(material)
  types.append(st.commit())
func build(key):
 var root=Node3D.new()
 var groups=[]
 for i in types.size():groups.append([])
 rng.seed=key.x*875739+key.y*2771+441
 for i in 420:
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
  var tr=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),Vector3(p.x,h-.04,p.y))
  groups[k].append(tr)
 for j in types.size():
  if groups[j].is_empty():continue
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=types[j]
  batch.instance_count=groups[j].size()
  for i in batch.instance_count:batch.set_instance_transform(i,groups[j][i])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=batch
  if j>=10:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(obj)
 add_child(root)
 chunks[key]=root
func refresh(p,span):
 var center=Vector2i((p/16.).floor())
 var limit=clampi(ceili(span*.72/16.),2,6) if span<112 else -1
 for key in chunks.keys():
  if (key-center).length()>limit+1.1 or limit<0:
   chunks[key].queue_free()
   chunks.erase(key)
 if limit<0:return
 var budget=3
 for ring in range(limit+1):
  for x in range(-ring,ring+1):
   for y in range(-ring,ring+1):
    if maxi(abs(x),abs(y))!=ring or Vector2(x,y).length()>limit+.7:continue
    var key=center+Vector2i(x,y)
    if not chunks.has(key):
     build(key)
     budget-=1
     if budget==0:return

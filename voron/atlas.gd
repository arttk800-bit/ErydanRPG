extends RefCounted
# Each 64-unit sector contains the same sixteen deterministic patches used close up.
# Pack the instance buffers at build time, regenerate only edited sectors at runtime.
var mask=Image.create(1536,1024,false,Image.FORMAT_L8)
var blocks={}
var layers=[]
var mats=[]
var mask_texture
var loaded=Image.create(96,64,false,Image.FORMAT_L8)
var coverage
var dirty={}
var cache=PackedByteArray()
func instance(buf,p,k,s,count):
 buf.append_array(PackedFloat32Array([1.,0.,0.,p.x,0.,1.,0.,p.y,0.,0.,1.,p.z,float(k),s,float(count),0.]))
func sector(f,key):
 var fine=PackedFloat32Array()
 var coarse=PackedFloat32Array()
 var groups={}
 mask.fill_rect(Rect2i(key*64,Vector2i(64,64)),Color.BLACK)
 for y in 32:
  for x in 32:
   var corner=key*64+Vector2i(2*x,2*y)
   var sum=0
   var center=Vector2.ZERO
   for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
    var cell=corner+offset
    var count=f.population(cell)
    if count==0:continue
    mask.set_pixel(cell.x,cell.y,Color(float(count)/196.,0,0))
    center+=(Vector2(cell)+Vector2(.5,.5))*count
    sum+=count
   if sum<1:continue
   center/=sum
   center+=Vector2(sin(center.x*45.1+center.y*6.3),cos(center.y*12.51-center.x*3.6))*.43
   var p=Vector3(center.x,f.height(center),center.y)
   var prob=f.sampler.pine_probability(f.sampler.moisture(Vector2i(center)),center-center.floor(),center.y)
   var k=1 if fposmod(sin(p.x*5.+p.z)*43758.54,1.)<prob else 4
   var size=sqrt(sum/784.)
   instance(fine,p,k,size,sum)
   var id=Vector2i(x/4,y/4)
   if not groups.has(id):groups[id]=[p,k,size,0]
   var group=groups[id]
   group[3]+=sum
   if group[2]<size:
    group[0]=p
    group[1]=k
    group[2]=size
 for a in groups.values():
  instance(coarse,a[0],a[1],a[2],a[3])
 return [fine,coarse]
func bake(f):
 var file=FileAccess.open("res://objects.bin",FileAccess.WRITE)
 var totals=[0,0]
 for y in 16:
  for x in 24:
   var arrays=sector(f,Vector2i(x,y))
   for j in 2:
    var buf=arrays[j]
    totals[j]+=buf.size()/16
    file.store_32(buf.size()*4)
    file.store_buffer(buf.to_byte_array())
 file.store_buffer(mask.get_data())
 print("Objects / clusters: ",totals)
func setup(f,land):
 coverage=ImageTexture.create_from_image(loaded)
 for j in 2:
  var root=Node3D.new()
  f.add_child(root)
  layers.append(root)
  var m=ShaderMaterial.new()
  m.shader=preload("res://distant.gdshader")
  m.set_shader_parameter("coarse",j==1)
  
  mats.append(m)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 4:
  var a=Vector3(cos(i*PI*.5),0,sin(i*PI*.5))
  var b=Vector3(cos((i+1)*PI*.5),0,sin((i+1)*PI*.5))
  st.set_normal((a+b+Vector3.UP*.75).normalized())
  for v in [a,b,Vector3.UP]:st.add_vertex(v)
 var mesh=st.commit()
 var file=FileAccess.open("res://objects.bin",FileAccess.READ)
 for y in 16:
  for x in 24:
   var key=Vector2i(x,y)
   blocks[key]=[]
   for j in 2:
    var length=file.get_32()
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=mesh
    mm.custom_aabb=AABB(Vector3(x*64-14,-12,y*64-14),Vector3(92,110,92))
    blocks[key].append(mm)
    if not length:continue
    fill(mm,file.get_buffer(length).to_float32_array())
    var obj=MultiMeshInstance3D.new()
    obj.multimesh=mm
    obj.material_override=mats[j]
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    layers[j].add_child(obj)
 mask=Image.create_from_data(1536,1024,false,Image.FORMAT_L8,file.get_buffer(1536*1024))
 mask_texture=ImageTexture.create_from_image(mask)
 land.set_shader_parameter("canopy_map",mask_texture)
func fill(mm,buf):
 mm.instance_count=buf.size()/16
 if not buf.is_empty():mm.buffer=buf
func update(f,span):
 if not dirty.is_empty():
  for key in dirty:
   var arrays=sector(f,key)
   for j in 2:fill(blocks[key][j],arrays[j])
  mask_texture.update(mask)
  dirty.clear()
 layers[0].visible=span>38. and span<960.
 layers[1].visible=span>520.
 for m in mats:
  m.set_shader_parameter("grass",float(f.grass))
  m.set_shader_parameter("span",span)
func sync_chunks(chunks):
 loaded.fill(Color.BLACK)
 for c in chunks:loaded.set_pixel(c.x,c.y,Color.WHITE)
 coverage.update(loaded)

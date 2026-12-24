extends Node3D
const SITES=[Vector2(-11,-2),Vector2(36,18)]
const N=513
const SIDE=64
var height=PackedFloat32Array()
var normals=PackedVector3Array()
var lut:ImageTexture
var craft=ShaderMaterial.new()
var leaves=ShaderMaterial.new()
var ground=ShaderMaterial.new()
var water=ShaderMaterial.new()
var sky_mat=ShaderMaterial.new()
var sea
var tiles=[]
var bands=[]
var rng=RandomNumberGenerator.new()
var fir
var deciduous
var stone
var distant=[]
var forest=[]
var last_eye=Vector3(999,999,999)
var patches=FastNoiseLite.new()
var scatter=FastNoiseLite.new()
var level=1
var total=0

func sample(x:int,z:int)->float:
 return height[clampi(z,0,512)*N+clampi(x,0,512)]

func altitude(x:float,z:float)->float:
 x=clampf(x+256,0,511.9999)
 z=clampf(z+256,0,511.9999)
 var i=int(x)
 var j=int(z)
 var u=x-i
 var v=z-j
 var a=sample(i,j)
 var b=sample(i+1,j)
 var c=sample(i,j+1)
 var d=sample(i+1,j+1)
 if u+v<=1:return a+(b-a)*u+(c-a)*v
 return d+(b-d)*(1-v)+(c-d)*(1-u)

func prepare():
 rng.seed=7747
 var data=FileAccess.get_file_as_bytes("res://relief.bin")
 assert(data.size()==N*N*2)
 var bytes=PackedByteArray()
 bytes.resize(N*N)
 height.resize(N*N)
 normals.resize(N*N)
 for i in N*N:
  var h=data.decode_s16(i*2)/256.
  height[i]=h
  bytes[i]=clampi(roundi((2.-h)*255./12),0,255)
 for j in N:
  for i in N:
   normals[j*N+i]=Vector3(sample(i-1,j)-sample(i+1,j),2,sample(i,j-1)-sample(i,j+1)).normalized()
 var img=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://noise.bin"))
 img.generate_mipmaps()
 lut=ImageTexture.create_from_image(img)
 craft.shader=preload("res://craft.gdshader")
 craft.set_shader_parameter("lut",lut)
 leaves.shader=preload("res://leaf.gdshader")
 leaves.set_shader_parameter("lut",lut)
 ground.shader=preload("res://ground.gdshader")
 water.shader=preload("res://water.gdshader")
 sky_mat.shader=preload("res://sky.gdshader")
 for m in [ground,water,sky_mat]:m.set_shader_parameter("lut",lut)
 water.set_shader_parameter("depth_lut",ImageTexture.create_from_image(Image.create_from_data(N,N,false,Image.FORMAT_L8,bytes)))
 sea=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(1850,1850)
 plane.subdivide_width=150
 plane.subdivide_depth=150
 sea.mesh=plane
 sea.material_override=water
 sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sea)
 for k in [1,2,4,8]:bands.append(indices(k))
 var layout=rng.state
 fir=plant(0)
 deciduous=plant(1)
 stone=plant(2)
 for k in 3:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_uv2(Vector2(5 if k==2 else 0,0))
  if k==0:
   for j in 4:ring(st,Vector3(0,.19+j*.218,0),.267-j*.054,.37,8,Color("28432e"),true,false)
  elif k==1:
   ring(st,Vector3(0,.72,0),.44,.36,9,Color("607132"),false,true)
  else:ring(st,Vector3(0,.13,0),.72,.5,6,Color("847f71"),false,true)
  if k<2:
   st.set_uv2(Vector2(1,0))
   ring(st,Vector3(0,-.17,0),.055,.94,4,Color("422f23"),false,false)
  var m=st.commit()
  m.surface_set_material(0,craft if k==2 else leaves)
  distant.append(m)
 # Preserve the vegetation layout of 0.6 saves.
 rng.state=layout
 for i in 444:rng.randf()
 patches.seed=2870
 patches.frequency=.049
 scatter.seed=308
 scatter.frequency=.014

func indices(step):
 var idx=PackedInt32Array()
 var width=SIDE+1
 for j in range(0,SIDE,step):
  for i in range(0,SIDE,step):
   var a=j*width+i
   var b=a+step
   var c=a+step*width
   var d=c+step
   idx.append_array(PackedInt32Array([a,b,c,c,b,d]))
 for edge in 4:
  var offset=width*width+edge*width
  for i in range(0,SIDE,step):
   var a=edge_index(edge,i)
   var b=edge_index(edge,i+step)
   var c=offset+i
   var d=c+step
   idx.append_array(PackedInt32Array([a,b,c,b,d,c]))
 return idx

func edge_index(edge,i):
 return [i,SIDE*(SIDE+1)+i,i*(SIDE+1),i*(SIDE+1)+SIDE][edge]

func chunk(cx,cz,existing=null):
 var v=PackedVector3Array()
 var n=PackedVector3Array()
 var high=-10.
 var cl=PackedColorArray()
 var modified=false
 for j in range(cz,cz+65):
  for i in range(cx,cx+65):
   var h=height[j*N+i]
   high=maxf(high,h)
   v.append(Vector3(i-256,h,j-256))
   n.append(normals[j*N+i])
   var density=patches.get_noise_2d(i-256,j-256)*.73+scatter.get_noise_2d(i-256,j-256)*.36
   var dug=edits.has(Vector2i(i-256,j-256))
   if dug:modified=true
   cl.append(Color(smoothstep(-.06,.25,density)*smoothstep(.3,1.4,h)*(1-smoothstep(16,26,h)),1. if dug else 0.,0))
 if high<-.08:return
 for edge in 4:
  for i in 65:
   var idx=edge_index(edge,i)
   v.append(v[idx]-Vector3.UP*minf(13.,maxf(.6,v[idx].y*.58+1.6)))
   n.append(n[idx])
   cl.append(cl[idx])
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_NORMAL]=n
 arr[Mesh.ARRAY_COLOR]=cl
 arr[Mesh.ARRAY_INDEX]=bands[0]
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{} if modified else {1.15:bands[1],2.65:bands[2],5.7:bands[3]})
 if existing:
  existing.mesh=mesh
  return
 var tile=MeshInstance3D.new()
 tiles_by_origin[Vector2i(cx,cz)]=tile
 tile.mesh=mesh
 tile.material_override=ground
 add_child(tile)
 var foliage=[]
 for j in 2:
  for i in 2:
   vegetation(cx+i*32-256,cz+j*32-256,foliage)
 tiles.append([tile,foliage])

func tri(st,a,b,c,color):
 var norm=(c-a).cross(b-a).normalized()
 if norm.y<0:norm=-norm
 for pt in [a,b,c]:
  st.set_color(color)
  st.set_normal(norm)
  st.add_vertex(pt)

func ring(st,p,r,h,count,color,ragged,cap):
 var rim=[]
 var offset=rng.randf()*TAU
 for j in count:
  var angle=offset+TAU*j/count
  var rad=r*rng.randf_range(.74,1.24)
  if ragged and j%2:rad*=.63
  rim.append(p+Vector3(cos(angle)*rad,rng.randf_range(-.26,.28)*h,sin(angle)*rad))
 for j in count:
  var a=rim[j-1]
  var b=rim[j]
  tri(st,a,b,p+Vector3(0,h,0),color*rng.randf_range(.79,1.08))
  if cap:tri(st,b,a,p-Vector3.UP*h*.73,color*.78)

func limb(st,a,b,r):
 var up=(b-a).normalized()
 var x=up.cross(Vector3.FORWARD).normalized()*r
 var y=up.cross(x)
 for i in 6:
  var u=x*cos(i*TAU/6)+y*sin(i*TAU/6)
  var v=x*cos((i+1)*TAU/6)+y*sin((i+1)*TAU/6)
  var c=Color("4a3123")*rng.randf_range(.74,1.14)
  tri(st,a+u,a+v,b+u*.44,c)
  tri(st,a+v,b+v*.44,b+u*.44,c)

func crown(st,p,r,color):
 var lower=[]
 var upper=[]
 var phi=rng.randf()*TAU
 for i in 7:
  var dir=Vector3.RIGHT.rotated(Vector3.UP,phi+i*TAU/7)*r
  lower.append(p+dir*rng.randf_range(.79,1.18)+Vector3.UP*r*rng.randf_range(-.39,.12))
  upper.append(p+dir.rotated(Vector3.UP,.27)*rng.randf_range(.48,.98)+Vector3.UP*r*rng.randf_range(.24,.67))
 for i in 7:
  var tone=color*rng.randf_range(.85,1.1)
  tri(st,lower[i-1],lower[i],p-Vector3.UP*r*.76,tone*.63)
  tri(st,lower[i-1],upper[i-1],lower[i],tone*.85)
  tri(st,lower[i],upper[i-1],upper[i],tone)
  tri(st,upper[i],upper[i-1],p+Vector3.UP*r*.81,tone*1.14)

func plant(kind):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 if kind!=2:
  st.set_uv2(Vector2(1,0))
  limb(st,Vector3(0,-.14,0),Vector3(.012,.77,0),.052)
  st.set_uv2(Vector2.ZERO)
 if kind==0:
  for j in 8:
   var y=.18+j*.108
   var r=.288-j*.029
   var col=Color("152f26").lerp(Color("486345"),j*.12)
   ring(st,Vector3(.012*sin(j),y,0),r,.32-j*.016,16,col,true,false)
   for k in 3:
    var v=Vector3.RIGHT.rotated(Vector3.UP,k*2.094+j*2.41)*r*.69
    ring(st,v+Vector3.UP*(y-.016),r*.41,.16-j*.009,6,col*.93,true,false)
 elif kind==1:
  for j in 7:
   var pt=Vector3(cos(j*2.4)*.205,.46+j*.058,sin(j*2.4)*.205)
   if j<5:
    st.set_uv2(Vector2(1,0))
    limb(st,Vector3(0,.19+j*.065,0),pt,.025)
    st.set_uv2(Vector2.ZERO)
   var c=Color("657730").darkened((6-j)*.058)
   crown(st,pt,.235,c)
   if j%2==0:crown(st,pt*Vector3(1.61,1.,1.61)+Vector3.UP*.044,.14,c*1.07)
  crown(st,Vector3(0,.87,0),.236,Color("748344"))
 else:
  st.set_uv2(Vector2(5,0))
  for j in 4:
   var p=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*(.46 if j else 0.)
   var size=.68 if j==0 else rng.randf_range(.21,.39)
   var base=[]
   var top=[]
   for i in 8:
    var v=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)*size*rng.randf_range(.79,1.17)
    base.append(p+v-Vector3.UP*.16)
    top.append(p+v*.73+Vector3(.07,size*rng.randf_range(.47,.91),.02))
   for i in 8:
    var c=Color("867c6f")*rng.randf_range(.73,1.03)
    tri(st,base[i-1],base[i],top[i],c)
    tri(st,base[i-1],top[i],top[i-1],c)
    tri(st,top[i-1],top[i],p+Vector3.UP*size*.86,c.lerp(Color("616337"),.32))
 var m=st.commit()
 m.surface_set_material(0,craft if kind==2 else leaves)
 return m

func vegetation(x,z,out):
 var groups=[[],[],[]]
 var base=patches.get_noise_2d(x+16,z+16)
 for i in 575:
  var a=x+32*rng.randf()
  var b=z+32*rng.randf()
  var h=altitude(a,b)
  if h<.18 or h>42:continue
  var norm=normals[roundi(b+256)*N+roundi(a+256)]
  var patch=patches.get_noise_2d(a,b)
  var region=scatter.get_noise_2d(a,b)
  var kind=0
  var scale_factor=rng.randf_range(1.35,3.23)
  var col=Color.WHITE
  if norm.y<.76 or i%23==0:
   if rng.randf()>.11 or norm.y<.51:continue
   kind=2
   scale_factor*=rng.randf_range(.1,.55)
   col=Color("b8b9b1")
  else:
   if h<.68 or h>25+region*12 or patch*.73+region*.36+base*.1<rng.randf_range(.017,.316):continue
   if h<11 and region<.12 and rng.randf()<.69:
    kind=1
    col=Color("d69247") if patch>.32 else Color("abbc95")
   else:col=Color("c5dcdb") if rng.randf()<.5 else Color("fcf6c3")
  var tr=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor),Vector3(a,h-.035,b))
  col*=rng.randf_range(.76,1.07)
  if absf(b-11)<1.9 and a>15 and a<28:continue
  groups[kind].append([tr,col])
 for k in 3:
  var group=groups[k]
  if group.is_empty():continue
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=[fir,deciduous,stone][k]
  mm.instance_count=group.size()
  for i in group.size():
   mm.set_instance_transform(i,group[i][0])
   mm.set_instance_color(i,group[i][1])
  total+=group.size()
  var node=MultiMeshInstance3D.new()
  forest.append([mm,Vector3(x+16,altitude(x+16,z+16),z+16),mm.mesh,distant[k]])
  mm.mesh=distant[k]
  node.multimesh=mm
  add_child(node)
  out.append(node)

func forest_detail(eye):
 if eye.distance_squared_to(last_eye)<4.:return
 last_eye=eye
 for group in forest:
  var near=group[0].mesh==group[2]
  var radius=[38.,50.,67.][level]+(6. if near else 0.)
  if (eye.distance_squared_to(group[1])<radius*radius)!=near:
   group[0].mesh=group[3] if near else group[2]

func quality(q):
 last_eye=Vector3(999,999,999)
 level=q
 for tile in tiles:
  tile[0].lod_bias=[.48,1.,1.62][q]
  for item in tile[1]:
   item.cast_shadow=0 if q==0 else 1
   item.visibility_range_end=[114,211,395][q]
   item.visibility_range_end_margin=7
   item.multimesh.visible_instance_count=ceili(item.multimesh.instance_count*[.41,.79,1.][q])

# Only the affected chunks are rebuilt. Each patch keeps the original foliage batch.
var revision=0
var edits={}
var trenches={}
var tiles_by_origin={}

func revise(changes,ditch=false,refresh=true):
 revision+=1
 var affected={}
 for key in changes:
  var id=Vector2i(key)
  var x=id.x+256
  var z=id.y+256
  edits[id]=changes[key]
  height[z*N+x]=changes[key]
  if ditch:trenches[id]=true
  for a in range(x-1,x+2):
   for b in range(z-1,z+2):affected[Vector2i(a,b)]=true
 var redo={}
 for pos in affected:
  var i=pos.x
  var j=pos.y
  normals[j*N+i]=Vector3(sample(i-1,j)-sample(i+1,j),2,sample(i,j-1)-sample(i,j+1)).normalized()
  if refresh:
   for x in [i,i-1]:
    for z in [j,j-1]:
     var key=Vector2i(x/64,z/64)*64
     if tiles_by_origin.has(key):redo[key]=true
 for key in redo:chunk(key.x,key.y,tiles_by_origin[key])
 if refresh:clear_area(changes)

func clear_area(changes):
 if changes.is_empty():return
 for tile in tiles:
  for item in tile[1]:
   var mm=item.multimesh
   for k in mm.instance_count:
    var tr=mm.get_instance_transform(k)
    if tr.origin.y< -50:continue
    if changes.has(Vector2i(roundi(tr.origin.x),roundi(tr.origin.z))):
     tr.origin.y=-100.
     mm.set_instance_transform(k,tr)

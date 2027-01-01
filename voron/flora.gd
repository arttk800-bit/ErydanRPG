extends Node3D
var atlas=preload("res://atlas.gd").new()
var field: Image
# 42 ha per side, divisible by every close LOD tile size. Only the centre
# 9 units are sampled. Texture addressing wraps in world coordinates.
var shadows=Image.create(588,588,false,Image.FORMAT_RGBA8)
var shadow_map=ImageTexture.create_from_image(shadows)
var dirty_shadow=false
const Scatter=preload("res://scatter.gd")
var sampler=Scatter.new()
func _init():sampler.stands=FileAccess.get_file_as_bytes("res://stands.bin")
var losses=sampler.losses
var rng=RandomNumberGenerator.new()
var types=[]
var grass=2
var blade_height=1.
var growing=true
var reach_grass=.25
var variety=2
var density=1.
var size_tree=Vector3.ONE
var size_rock=1.
var north=false
func configure_ranges(ui):
 var values=ui.values
 if north!=(values.art==1):
  north=values.art==1
  prepare_meadow(meadow_mat.get_shader_parameter("grain"))
  for key in blades.keys():clear_tile(blades,key)
 var next=ui.factor("meadow")
 var shape=Vector3(ui.factor("tree_width"),ui.factor("tree_height"),ui.factor("tree_width"))
 if shape!=size_tree or size_rock!=ui.factor("rock_size"):
  size_tree=shape
  size_rock=ui.factor("rock_size")
  for node in chunks.values():scale_group(node)
  if skyline:scale_group(skyline)
 if density!=ui.factor("density"):
  density=ui.factor("density")
  for k in blades.keys():clear_tile(blades,k)
 if next!=reach_grass or variety!=values.grass_mix:
  variety=values.grass_mix
  reach_grass=next
  for k in blades.keys():clear_tile(blades,k)
 meadow_mat.set_shader_parameter("grass_limit",reach_grass)
 undergrowth.set_shader_parameter("grass_limit",reach_grass)

func set_grass_height(value):
 if is_equal_approx(blade_height,value):return
 blade_height=value
 for k in blades.keys():clear_tile(blades,k)
var realism=false
var budget=2
func set_budget(level):
 if level==budget:return
 budget=level
 var pixels=meadow_mat.get_shader_parameter("pixel_cell")
 prepare_meadow(meadow_mat.get_shader_parameter("grain"))
 if pixels!=null:meadow_mat.set_shader_parameter("pixel_cell",pixels)
 for k in blades.keys():clear_tile(blades,k)
var meadow_mesh:ArrayMesh
var meadow_mat=ShaderMaterial.new()
func set_realism(enabled):
 if realism==enabled:return
 realism=enabled
 for k in blades.keys():clear_tile(blades,k)

func update_meadow(actor,clock,gust,weather):
 meadow_mat.set_shader_parameter("actor",actor)
 meadow_mat.set_shader_parameter("clock",clock)
 meadow_mat.set_shader_parameter("wind",gust)
 meadow_mat.set_shader_parameter("autumn",weather.autumn)
 meadow_mat.set_shader_parameter("coat",weather.cover if weather.accumulation else 0.)

# Each ribbon has a private pivot in UV2. COLOR stores direction and tint.
func prepare_meadow(grain):
 meadow_mat.shader=preload("res://wood/meadow.gdshader")
 meadow_mat.set_shader_parameter("grain",grain)
 var rand=RandomNumberGenerator.new()
 rand.seed=47003
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var strands=16 if north else 26
 for j in strands:
  var angle=j*2.39996
  var root=Vector2(cos(angle),sin(angle))*.24*sqrt((j+.5)/strands)
  var tint=Color(rand.randf(),rand.randf(),rand.randf(),1.)
  var h=rand.randf_range(.19,.42)
  var w=rand.randf_range(.004,.009)*(1.85 if north else 1.)
  var segments=[2,3,4][budget]
  for step in segments:
   for idx in ([0,1,2] if step==segments-1 else [0,1,2,2,1,3]):
    var t=(step+floori(idx*.5))/float(segments)
    var u=.5 if t==1. else float(idx%2)
    mesh.set_color(tint)
    mesh.set_normal(Vector3.BACK)
    mesh.set_uv(Vector2(u,1.-t))
    mesh.set_uv2(root)
    mesh.add_vertex(Vector3((u*2.-1.)*w*(1.-t*t),h*t,0.))
 mesh.index()
 mesh.set_material(meadow_mat)
 meadow_mesh=mesh.commit()
 meadow_mesh.custom_aabb=AABB(Vector3(-.72,-.1,-.72),Vector3(1.44,.78,1.44))

# Adapted from GamesNotDeveloped Biomes.gd (CC BY 4.0).
# The root image uses four cells per metre, with white marking trunk centres.
func mask_density(q:Vector2,inverse:bool,threshold:float)->float:
 if root_field==null:return 1.
 var uv=(q*4.+Vector2(64.5,208.5))/Vector2(root_field.get_size())
 if uv.x<0. or uv.x>=1. or uv.y<0. or uv.y>=1.:return 1.
 var pixel=Vector2i((uv*Vector2(root_field.get_size())).floor())
 var sample_value=root_field.get_pixelv(pixel).r
 var adjusted=clampf(1.-sample_value if inverse else sample_value,0.,1.)
 if adjusted<=threshold:return 0.
 return inverse_lerp(threshold,1.,adjusted)
func set_grass(level):
 if grass==level:return
 grass=level
 for k in blades.keys():clear_tile(blades,k)
 revision+=1
 for k in chunks.keys():clear_tile(chunks,k)
 completed=[]
var levels=[]
var lod=0
var completed=[]
var undergrowth:ShaderMaterial
var chunks={}
var felled=sampler.felled
var rebuild={}
var st:SurfaceTool
var material=ShaderMaterial.new()
func height(p):return sampler.height(p)
func population(cell):return sampler.population(cell)
func trees_at(cell):return sampler.trees_at(cell)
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
 prepare_meadow(grain)
 field=image
 sampler.field=image
 rng.seed=177
 material.shader=preload("res://foliage.gdshader")
 material.set_shader_parameter("grain",grain)
 undergrowth=material.duplicate()
 undergrowth.set_shader_parameter("small_detail",true)
 for i in 12:
  st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  if i<7:
   for j in 6:
    var a=Vector3(cos(j*TAU/6),0,sin(j*TAU/6))*.052
    var b=Vector3(cos((j+1)*TAU/6),0,sin((j+1)*TAU/6))*.052
    var c=a*.5+Vector3.UP*1.77
    var d=b*.5+Vector3.UP*1.77
    tri(a,b,c,Color("503e30"))
    tri(c,b,d,Color("654e39"))
   if i<3:
    for l in 10:
     var tint=Color("193a32").lerp(Color("526634"),i*.24+l*.045)
     crown(Vector3.UP*(1.02+l*.197),(.86-l*.066)*(1.-i*.11),.94-l*.054,tint,11,true)
   else:
    var tone=Color(["ab6428","797033","9c4426","465632"][i-3])
    for l in 19:
     var a=l*2.4
     var r=.66-.023*l
     crown(Vector3(r*cos(a),1.25+.075*l,r*sin(a)),.51,.50,tone.lightened(l*.009),7)
  elif i<10:
   for l in 4:
    crown(Vector3(.46*cos(l*2.4),l*.13,.43*sin(l*2.4)),.83,rng.randf_range(.56,.94),Color(["656461","716c60","45484a"][i-7]),7)
  elif i==10:
   for j in 3:crown(Vector3(j*.18,.12,0),.32,.37,Color("69622a"),6)
  else:
   # Reuse the tuft mesh slot. Three triangles per blade, with an
   # anchored root and bent tip. UV.y is height along each individual blade.
   for j in 13:
    var angle=j*2.39996+rng.randf_range(-.26,.26)
    var ray=Vector3(cos(angle),0,sin(angle))
    var root=ray*rng.randf_range(.025,.205)
    var across=Vector3(-ray.z,0,ray.x)*rng.randf_range(.008,.015)
    var rise=Vector3.UP*rng.randf_range(.16,.39)
    var bend=ray*rng.randf_range(.045,.19)
    var mid=root+rise*.61+bend*.23
    var tip=root+rise+bend
    var tint=Color("466133").lerp(Color("879854"),rng.randf())
    var points=[root-across,root+across,mid-across*.71,mid+across*.71,tip]
    for v in [0,1,2,2,1,3,2,3,4]:
     st.set_color(tint)
     st.set_uv(Vector2(.5 if v==4 else float(v%2),[0.,0.,.61,.61,1.][v]))
     st.set_normal((Vector3.UP+ray*.45+across*(28. if v%2 else -28.)).normalized())
     st.add_vertex(points[v])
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
     crown(Vector3.UP*(.83+j*.66),(.88-j*.19)*(1.-i*.11),1.16 if level==1 else 2.48,tone,7 if level==1 else 5,true)
   elif i<7:
    var tone=Color(["ab6428","797033","9c4426","465632"][i-3])
    crown(Vector3.UP*1.39,1.04,1.35,tone,8 if level==1 else 5)
    if level==1:
     crown(Vector3(.24,2.1,.18),.74,1.,tone,6)
   else:
    crown(Vector3.UP*.15,1.15,.98,Color(["656461","716c60","45484a"][i-7]),6 if level==1 else 4)
   st.set_material(material)
   models.append(st.commit())
  levels.append(models)
func batch(parent,mesh,arr,shadow):
 var m=MultiMesh.new()
 m.transform_format=MultiMesh.TRANSFORM_3D
 m.mesh=mesh
 m.instance_count=arr.size()
 for i in arr.size():m.set_instance_transform(i,arr[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=m
 if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
func scale_group(group):
 for child in group.get_children():
  if not child.has_meta("species"):continue
  var scale_v=size_tree if child.get_meta("species")<7 else Vector3.ONE*size_rock
  var originals=child.get_meta("source")
  for i in originals.size():
   var t:Transform3D=originals[i]
   t.basis=t.basis.scaled(scale_v)
   child.multimesh.set_instance_transform(i,t)
func register_batch(group,k,source):
 if k>=10:return
 var child=group.get_child(-1)
 child.set_meta("species",k)
 child.set_meta("source",source)
func build(key,detail,groups):
 var node=Node3D.new()
 for k in groups.size():
  if groups[k].is_empty():continue
  batch(node,levels[mini(2,detail)][k] if k<10 else types[k],groups[k],detail<=2 and k<10)
  register_batch(node,k,groups[k])
 if size_tree!=Vector3.ONE or size_rock!=1.:scale_group(node)
 node.visible=active==detail
 add_child(node)
 chunks[key]=node
 node.set_meta("level",detail)
var blades={}
func clear_tile(dict,key):
 dict[key].hide()
 dict[key].queue_free()
 dict.erase(key)
var root_field:Image
var meadow=FastNoiseLite.new()
func grass_patch(key,far_tile=false):
 var base=Vector2(key)*.125
 var arr=[]
 rng.seed=key.x*46801+key.y*52361
 var local=(base-Vector2(443.,456.))*100.
 var woodland=Rect2(-11.,-23.,311.,82.).has_point(local)
 var count=([0,440,1410,2240] if woodland else [0,85,220,330])[grass]
 if realism and woodland:count=[0,800,2300,4200][grass]
 if north:
  if woodland:count=roundi(count*.78)
  else:count=roundi(count*2.35)
 count=roundi(count*density)
 if far_tile:count=ceili(count*.15)
 for i in count:
  var p=base+Vector2(rng.randf(),rng.randf())*.125
  if Rect2(442.69,456.09,.47,.26).has_point(p):continue
  if p.x<0. or p.y<125. or p.x>=1535. or p.y>=1023.:continue
  if sampler.inlet and sampler.inlet.depth(p)>-.08:continue
  var q=(p-Vector2(443.,456.))*100.
  var scale=rng.randf_range(.005,.011)
  var width=scale
  if woodland and q.x>2. and q.x<298.:
   var edge=absf(q.y-23.-smoothstep(8.,45.,q.x)*(6.*sin(q.x*.057)+3.*sin(q.x*.139)))
   var patch=meadow.get_noise_2dv(q*19.)
   var verge=smoothstep(1.59,2.4,edge+.28*patch)
   if verge<=0. or q.distance_to(Vector2(284,23))<6.:continue
   var cell=Vector2i((q*4.+Vector2(64,208)).round())
   var shade=root_field.get_pixelv(cell).r if root_field and Rect2i(0,0,1536,512).has_point(cell) else 0.
   var light=smoothstep(-.49,.38,patch+.36*meadow.get_noise_2dv(q*6.)-.93*shade)
   var density=verge*(.12+.87*light)*(1.-shade)
   if realism:
    var clearing=maxf(1.-smoothstep(3.,9.,absf(q.x-174.)),1.-smoothstep(2.,6.,absf(q.x-207.)))
    var canopy=mask_density(q,true,.17)
    light=clampf(light+.37*clearing,0.,1.)
    density=verge*canopy*lerpf(.34,1.,light)
   if rng.randf()>density:continue
   scale*=lerpf(.62,1.14,light)*(.45+.55*verge)
   width*=.87+.28*light
  elif woodland and i>=[0,85,220,330][grass]:continue
  var y=height(p)
  if y<.007 or y>12. or (not woodland and field.get_pixel(int(p.x),int(p.y)).a<.21):continue
  if woodland:
   var slope=absf(height(p+Vector2(.002,0))-y)+absf(height(p+Vector2(0,.002))-y)
   if slope>.0024:continue
   width*=1.-.49*smoothstep(.0005,.0024,slope)
  var variation=clampf(1.+.39*meadow.get_noise_2dv(q*8.)+.16*sin(q.x*2.+q.y),.56,1.42)
  var multiple=blade_height*variation
  if variety>0:
   var field_mix=smoothstep(-.4,.74,meadow.get_noise_2dv(q*1.73)+.16*sin(q.x*4.+q.y*2.7))
   var giant=smoothstep(.72,1.,field_mix)
   multiple=lerpf(lerpf(1.,blade_height*1.24,field_mix),[1.,3.,5.][variety],giant)
  if north:
   # Broad banks of tall straw interspersed with wind-scoured patches.
   var bank=smoothstep(-.46,.51,meadow.get_noise_2dv(q*4.6))
   scale*=lerpf(.86,1.56,bank)
   width*=1.24 if woodland else 1.53
  var frame=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,scale*multiple,width))
  arr.append(Transform3D(frame,Vector3(p.x,y-.00024,p.y)))
 var node=Node3D.new()
 if not arr.is_empty():batch(node,meadow_mesh if realism else types[11],arr,realism and budget==2)
 add_child(node)
 node.set_meta("sparse",far_tile)
 blades[key]=node
func refresh(p,span,aspect=2.,pitch=.8,_yaw=0.,_elevation=0.):
 material.set_shader_parameter("span",span)
 undergrowth.set_shader_parameter("span",span)
 if not atlas.layers.is_empty():atlas.update(self,span)
 undergrowth.set_shader_parameter("observer",p)
 if realism:meadow_mat.set_shader_parameter("observer",p)
 var grass_center=Vector2i((p*8.).floor())
 var radius=ceili(reach_grass*8.+.72) if span<1.55 and grass>0 else -1
 for k in blades.keys():
  if (k-grass_center).length()>radius+1.25:clear_tile(blades,k)
 # Deterministic random order lets distant tiles draw a smaller prefix.
 for key in blades:
  var tile=blades[key]
  tile.visible=growing and grass>0
  if not tile.visible or tile.get_child_count()==0:continue
  var dist=(Vector2(key)*.125+Vector2.ONE*.0625).distance_to(p)
  var obj=tile.get_child(0)
  # Keep nearby blades. Use the existing lighter tuft beyond the foreground.
  var split=minf(.32,reach_grass)
  var amount=lerpf(1.,.12,smoothstep(split*.5,split+.08,dist))
  if north:amount*=1.-.52*smoothstep(.115,.32,dist)
  if realism and reach_grass>.36:
   if dist>(.30 if north else .39) and obj.multimesh.mesh==meadow_mesh:obj.multimesh.mesh=types[11]
   elif dist<(.25 if north else .34) and obj.multimesh.mesh==types[11]:obj.multimesh.mesh=meadow_mesh
   amount*=1.-.72*smoothstep(.42,reach_grass+.08,dist)
  if tile.get_meta("sparse",false):amount=minf(1.,amount/.15)
  obj.multimesh.visible_instance_count=ceili(obj.multimesh.instance_count*amount)
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if realism and budget==2 and dist<.14 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var left=4 if growing else 0
 for r in range(radius+1):
  for x in range(-r,r+1):
   for y in range(-r,r+1):
    if maxi(abs(x),abs(y))!=r or Vector2(x,y).length()>radius+.8:continue
    var key=grass_center+Vector2i(x,y)
    var far_tile=reach_grass>.36 and Vector2(x,y).length()>4.2
    if left>0 and not far_tile and blades.has(key) and blades[key].get_meta("sparse",false):
     clear_tile(blades,key)
    if left>0 and not blades.has(key):
     grass_patch(key,far_tile)
     left-=1
 stream(p,span,aspect,pitch,_yaw)
 if dirty_shadow and not atlas.layers.is_empty():
  shadow_map.update(shadows)
  dirty_shadow=false

const EDGE=[1,2,3,6]
var revision=0
var active=0
var previous={}
var jobs=[]
var wanted={}
var core={}
var waiting=0
func _exit_tree():
 for job in jobs:WorkerThreadPool.wait_for_task_completion(job.id)
 jobs.clear()

func stream(p,span,aspect,pitch,yaw):
 # Overlap adjacent zoom bands so finger jitter cannot repeatedly flush the cache.
 var next=maxi(0,lod)
 while next<3 and span>[1.95,5.6,21.5][next]:next+=1
 while next>0 and span<[1.65,4.6,18.5][next-1]:next-=1
 if span>=65.:next=-1
 if next!=lod:
  if active==lod:
   previous=chunks
  else:
   for k in chunks.keys():clear_tile(chunks,k)
  chunks={}
  if next==active:
   chunks=previous
   previous={}
  if active==-1 or previous.is_empty():active=next
  lod=next
  completed=[]
 var edge=EDGE[lod]
 var center=Vector2i((p/float(edge)).floor())
 var half=Vector2(span,span/(aspect*sin(pitch)))*.5/edge
 var radius=half.length()
 var state=[center,ceili(half.x*4.),ceili(half.y*4.),roundi(yaw*16.),lod]
 if state==completed and waiting==0 and jobs.is_empty():return
 if state!=completed:
  completed=state
  wanted.clear()
  core.clear()
  var limit=ceili(radius+1.6) if lod>=0 else -1
  for ring in range(limit+1):
   for x in range(-ring,ring+1):
    for y in range(-ring,ring+1):
     if maxi(abs(x),abs(y))!=ring:continue
     var delta=Vector2(x,y).rotated(yaw).abs()-half
     if maxf(delta.x,delta.y)>1.65+radius*.05:continue
     var key=center+Vector2i(x,y)
     wanted[key]=true
     if maxf(delta.x,delta.y)<=1.05:core[key]=true
  for k in chunks.keys():
   if not wanted.has(k) and (k-center).length()>radius+2.25:clear_tile(chunks,k)
 # Worker results contain only transforms. Never wait for an unfinished job on a frame.
 var pending={}
 for job in jobs.duplicate():
  if WorkerThreadPool.is_task_completed(job.id):
   WorkerThreadPool.wait_for_task_completion(job.id)
   jobs.erase(job)
   if job.level!=lod or job.rev!=revision:continue
   for k in job.data.result:
    if not wanted.has(k) or chunks.has(k):continue
    if not atlas.layers.is_empty() and job.data.crowns.has(k):
     var img=job.data.crowns[k]
     var origin=Vector2i(posmod(k.x*edge,42),posmod(k.y*edge,42))*14
     shadows.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),origin)
     dirty_shadow=true
    build(k,lod,job.data.result[k])
  elif job.level==lod and job.rev==revision:
   for k in job.keys_list:pending[k]=true
 if active!=lod and chunks.has_all(core.keys()):
  for k in previous.keys():clear_tile(previous,k)
  active=lod
  for child in chunks.values():child.show()
 var queue=[]
 waiting=0
 for k in wanted:
  if chunks.has(k):continue
  waiting+=1
  if not pending.has(k):queue.append(k)
 while jobs.size()<1 and not queue.is_empty():
  var keys=queue.slice(0,[4,3,3,5][lod])
  queue=queue.slice(keys.size())
  var worker=Scatter.new()
  worker.field=field
  worker.relief=sampler.relief
  worker.inlet=sampler.inlet
  worker.stands=sampler.stands
  worker.losses=losses.duplicate()
  worker.felled=felled.duplicate()
  worker.grass=grass
  worker.make_stamps=not atlas.layers.is_empty()
  var id=WorkerThreadPool.add_task(worker.generate.bind(keys,lod))
  jobs.append({"id":id,"data":worker,"level":lod,"keys_list":keys,"rev":revision})
func remove_tree(p):
 if felled.has(p):return
 var cell=Vector2i(p.floor())
 revision+=1
 felled[p]=true
 losses[cell]=losses.get(cell,0)+1
 atlas.dirty[Vector2i((p/64.).floor())]=true
 var key=Vector2i((p/float([1,2,3,6][lod])).floor())
 if chunks.has(key):clear_tile(chunks,key)
 completed=[]

# Batch the existing low-detail crowns from the world stand map once.
# This map is sparse outside the handcrafted forest, so no additional
# grass, stones or shadows are requested from the chunk workers.
var sectors=[]
var skyline:Node3D
var skyline_mat:ShaderMaterial
func view_horizon(p,distance):
 if distance<=1.2:
  if skyline:skyline.hide()
  return
 if not skyline:
  skyline=Node3D.new()
  add_child(skyline)
  skyline_mat=material.duplicate()
  skyline_mat.set_shader_parameter("skyline_pass",true)
  # Split the backdrop into 2 km sectors so frustum culling can reject
  # whole stands. Thin only the outer ring beyond the original forest.
  var meshes=[]
  for k in 7:
   var mesh=levels[2][k].duplicate()
   mesh.surface_set_material(0,skyline_mat)
   meshes.append(mesh)
  for sy in range(406,506,20):
   for sx in range(393,493,20):
    add_sector(sx,sy,meshes)
  if size_tree!=Vector3.ONE:scale_group(skyline)
 skyline.show()
 for sector in sectors:
  var offset=(sector[0]-p).abs()-Vector2(10.,10.)
  var show_sector=offset.max(Vector2.ZERO).length_squared()<pow(distance+1.,2.)
  if show_sector!=sector[2]:
   sector[2]=show_sector
   for node in sector[1]:node.visible=show_sector
 skyline_mat.set_shader_parameter("observer",p)
 skyline_mat.set_shader_parameter("far_limit",distance)
 for key in ["coat","autumn","green","span","pixel_cell","bias","actor_pos"]:
  skyline_mat.set_shader_parameter(key,material.get_shader_parameter(key))
func add_sector(sx,sy,meshes):
  var groups=[[],[],[],[],[],[],[]]
  for y in range(sy,sy+20):
   for x in range(sx,sx+20):
    var cell=Vector2i(x,y)
    if sampler.population(cell)>0:sampler.populate(cell,groups,2 if Rect2i(422,435,45,42).has_point(cell) else 3)
  var nodes=[]
  for k in groups.size():
   if groups[k].is_empty():continue
   batch(skyline,meshes[k],groups[k],false)
   register_batch(skyline,k,groups[k])
   nodes.append(skyline.get_child(-1))
  if not nodes.is_empty():sectors.append([Vector2(sx+10,sy+10),nodes,true])

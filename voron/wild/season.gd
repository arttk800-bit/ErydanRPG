extends RefCounted
# In quarter-metre cells, R = solid cover, G = canopy, B = deciduous
# crowns. Heights are metres above the terrain, encoded in 0..32 m.
const SIZE=Vector2i(1800,512)
const OFFSET=Vector2(200,256)
var mask=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
var cover_map:ImageTexture
var baseline:Image
var cut=-1
var w
var rain_mat=ShaderMaterial.new()
var leaf_mat=ShaderMaterial.new()
var drops:MultiMeshInstance3D
var leaves:MultiMeshInstance3D
var roof_mat=ShaderMaterial.new()
var roofs=[]
var growth=1.
var wetness=0.
var gear=[]
var damp=[0.,0.]
var last_damp=[-1.,-1.]
var style=-1
var previous=-1
var at_winter=false

func cell(p):return Vector2i(((p-Vector2(443.,456.))*400.+OFFSET).floor())
func shelter(p):
 var c=cell(p)
 return mask.get_pixelv(c) if Rect2i(Vector2i.ZERO,SIZE).has_point(c) else Color.BLACK

func building(p,half,height):
 var mid=cell(p)
 var r=Vector2i((half*4.).ceil())
 for x in range(-r.x,r.x+1):
  var top=height-minf(2.4,height*.35)*absf(float(x)/r.x)
  mask.fill_rect(Rect2i(mid+Vector2i(x,-r.y),Vector2i(1,r.y*2+1)),Color(top/32.,0,0))

func obstacle(p,radius,height,tree,broad):
 var mid=cell(p)
 var r=clampi(ceili(radius*4.),1,17)
 for y in range(-r,r+1):
  var span=floori(sqrt(float(r*r-y*y)))
  for x in range(-span,span+1):
   var at=mid+Vector2i(x,y)
   if not Rect2i(Vector2i.ZERO,SIZE).has_point(at):continue
   var c=mask.get_pixelv(at)
   var h=height/32.
   if tree:
    c.g=maxf(c.g,h)
    if broad:c.b=maxf(c.b,h)
   else:c.r=maxf(c.r,h)
   mask.set_pixelv(at,c)

func sync_trees():
 var v=w.link.valley
 cut=w.link.cut
 mask.copy_from(baseline)
 for i in v.trees.size():
  if cut & (1<<i):continue
  var t=v.trees[i]
  var size=t.get_aabb().size*t.scale*100.
  obstacle(Vector2(t.position.x,t.position.z),maxf(.75,size.x*.35),maxf(3.,size.y),true,true)
 cover_map.update(mask)

func batch(mat,n):
 var mesh=QuadMesh.new()
 mesh.size=Vector2.ONE
 mat.shader=preload("res://wild/fall.gdshader")
 for key in ["field","relief"]:mat.set_shader_parameter(key,w.mat.get_shader_parameter(key))
 mat.set_shader_parameter("shelter",cover_map)
 mesh.material=mat
 var node=MultiMeshInstance3D.new()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh
 mm.instance_count=n
 for i in n:mm.set_instance_transform(i,Transform3D.IDENTITY)
 mm.custom_aabb=AABB(Vector3(-.25,-.6,-.25),Vector3(.5,1.2,.5))
 node.multimesh=mm
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.hide()
 w.vp.add_child(node)
 return node

func clothing(v):
 # Isolate clothing before the pixel renderer caches its per-surface copies.
 for actor in v.people:
  var parts=[]
  for obj in actor.rig.find_children("*","MeshInstance3D",true,false):
   if not (str(obj.name).begins_with("Ranger") or str(obj.name).begins_with("Peasant")):continue
   for i in obj.mesh.get_surface_count():
    var source=obj.get_active_material(i)
    if not source is StandardMaterial3D:continue
    var fabric=source.duplicate()
    if obj.material_override:obj.material_override=fabric
    else:obj.set_surface_override_material(i,fabric)
    parts.append([obj,i,fabric.albedo_color,fabric.roughness])
  gear.append(parts)

func update_clothes(v,dt):
 for i in gear.size():
  var at=w.link.shown[i]
  var cover=shelter(at)
  var blocked=cover.r*32.>1.5 or v.room(at)>=0 or v.shop_at(at)>=0
  var goal=0. if blocked else w.weather.rain*(.34 if cover.g>.05 else 1.)
  if w.shore.depth(at)>.2:goal=1.
  damp[i]=move_toward(damp[i],goal,dt*.12)
  if absf(last_damp[i]-damp[i])<.01 and style==w.style_id:continue
  last_damp[i]=damp[i]
  for part in gear[i]:
   var mat=part[0].get_active_material(part[1])
   if mat is StandardMaterial3D:
    mat.albedo_color=part[2].darkened(.24*damp[i])
    mat.roughness=lerpf(part[3],.38,damp[i])
   elif mat is ShaderMaterial:
    mat.set_shader_parameter("dye",part[2])
    mat.set_shader_parameter("wetness",damp[i])
 wetness=damp[w.link.mine]
 style=w.style_id

func setup(world):
 w=world
 var v=w.link.valley
 clothing(v)
 for group in w.link.hunt.woods_view.sets:
  var k=group[0]
  if k not in [0,1,2,3,4,5,"Spire","Fir","Young","Stone","Moss","BedMoss","Log"]:continue
  var tree=k in [0,1,2,3,"Spire","Fir","Young"]
  var bounds=group[2].mesh.get_aabb()
  for items in group[1].values():
   for t in items:
    var p=Vector2(t.origin.x,t.origin.z)
    var scale=t.basis.get_scale()*100.
    var high=bounds.size.y*scale.y
    if high<.38:continue
    obstacle(p,bounds.size.x*scale.x*(.31 if tree else .42),high,tree,k in [2,3])
 for h in v.huts:
  building(h.p,Vector2(h.area.size.x*55.,4.75),6.)
  roofs.append(h.roof)
 for shop in v.shops:
  building(v.spot(shop.center),Vector2(4.35,4.1),[5.73,6.85,9.72,4.93][shop.id])
  roofs.append(shop.shell)
  for part in shop.shell.get_children():
   if part is MeshInstance3D:roofs.append(part)
 baseline=mask.duplicate()
 cover_map=ImageTexture.create_from_image(mask)
 sync_trees()
 roof_mat.shader=preload("res://wild/snowcap.gdshader")
 w.mat.set_shader_parameter("shelter_map",cover_map)
 w.mat.set_shader_parameter("has_shelter",true)
 drops=batch(rain_mat,6400)
 leaves=batch(leaf_mat,1800)
 leaf_mat.set_shader_parameter("leaf",true)

func step(dt):
 var weather=w.weather
 var opts=w.options.values
 if cut!=w.link.cut:sync_trees()
 var coat=weather.cover if weather.accumulation else 0.
 var winter=weather.active==4
 var goal=0. if winter else (1.-weather.autumn*.23)
 growth=move_toward(growth,goal,dt*(.045 if weather.active==1 else .078))
 var rise=growth*(1.-smoothstep(.05,.69,coat))
 w.flora.growing=rise>.001
 w.flora.meadow_mat.set_shader_parameter("growth",rise)
 w.flora.undergrowth.set_shader_parameter("growth",rise)
 var config=w.options.number("stones")*1000+w.options.number("shrubs")
 for m in w.link.hunt.canopies:
  m.set_shader_parameter("growth",rise)
  if previous!=config:
   m.set_shader_parameter("stones",w.options.factor("stones"))
   m.set_shader_parameter("shrubs",w.options.factor("shrubs"))
 previous=config
 var v=w.link.valley
 update_clothes(v,dt)
 var snowy=coat>.015
 if snowy!=at_winter:
  at_winter=snowy
  for mesh in roofs:mesh.material_overlay=roof_mat if snowy else null
 roof_mat.set_shader_parameter("coat",coat)
 w.mat.set_shader_parameter("drifts",w.options.factor("drifts"))
 var precip=maxf(weather.rain,weather.snow)
 var allowed=not w.world_map.sheet.visible and not w.link.tavern
 drops.visible=allowed and opts.effects>0 and precip>.01
 leaves.visible=allowed and opts.leaves>0 and weather.autumn>.07 and rise>.05
 for obj in [drops,leaves]:
  if not obj.visible:continue
  var falling=obj==leaves
  obj.position=w.camera.position
  var mat=leaf_mat if falling else rain_mat
  mat.set_shader_parameter("indoors",v.inside>=0 or v.shop_id>=0)
  mat.set_shader_parameter("anchor",Vector2(w.camera.position.x,w.camera.position.z))
  mat.set_shader_parameter("clock",w.sim_clock)
  mat.set_shader_parameter("blizzard",weather.gale)
  mat.set_shader_parameter("rain",weather.rain/maxf(.001,weather.rain+weather.snow))
  mat.set_shader_parameter("growth",growth)
  var amount=weather.autumn*rise if falling else precip
  obj.multimesh.visible_instance_count=roundi(amount*(1800*w.options.factor("leaf_amount") if falling else 6400*w.options.factor("fall")))

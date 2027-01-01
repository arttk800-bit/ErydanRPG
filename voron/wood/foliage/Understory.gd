extends Node3D
# Lipki uses .01 world units per metre. Only harvestable plants need physics.
const Plant=preload("res://wood/foliage/ValheimFoliageGenerator.gd")
const Scenes=[
 preload("res://wood/foliage/scenes/Raspberry.tscn"),
 preload("res://wood/foliage/scenes/Blueberry.tscn"),
 preload("res://wood/foliage/scenes/ForestBush.tscn"),
 preload("res://wood/foliage/scenes/Fern.tscn"),
 preload("res://wood/foliage/scenes/TallGrass.tscn"),
 preload("res://wood/foliage/scenes/Reeds.tscn"),
 preload("res://wood/foliage/scenes/Mushrooms.tscn")]
const NAMES={0:"Малина",1:"Черника",6:"Грибы"}
const REGROW=180.
var link
var plants=[]
var batches=[]
var totals={0:0,1:0,6:0}
var due={}
var probes=[]
var button
var rng=RandomNumberGenerator.new()
var target=-1
var snowed=false
var last_settings=[]

func setup(h):
 link=h.l
 rng.seed=63017
 var patches={}
 # Both sides of the trail, with a clear path through the centre.
 for x in range(38,269,6):
  var forest=x>85 and x<240
  for side in [-1,1]:
   var q=Vector2(x,h.trail(x)+side*rng.randf_range(3.,6.))
   if x%18==2:resource(q,[0,1,6][rng.randi_range(0,2)])
   for j in 34:
    var p=q+Vector2(rng.randf_range(-3.,3.),side*rng.randf_range(0.,6.))
    if absf(p.y-h.trail(p.x))<2.6:continue
    scatter(patches,p,2 if j==0 else (3 if rng.randf()<(.34 if forest else .09) else 4))
 # Accessible berry patch beside the landing and a second one by the grove.
 for site in [[-21,2,0],[-18,4,1],[-15,6,6],[9,9,0],[17,8,1],[23,12,6]]:
  resource(Vector2(site[0],site[1]),site[2])
 for center in [Vector2(-24,7),Vector2(-16,9),Vector2(17,12),Vector2(28,9)]:
  for i in 100:
   var p=center+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*4.
   scatter(patches,p,2 if i%45==0 else (3 if i%6==0 else 4))
 # Sample the actual water depth, including the river, lake and bay.
 for x in range(-48,77):
  for y in range(-50,49):
   var q=Vector2(x,y)+Vector2(rng.randf(),rng.randf())
   var depth=h.w.shore.depth(h.v.spot(q))
   if depth>=-.045 and depth<=.22 and rng.randf()<.45:scatter(patches,q,5)
 # The dummy headless renderer does not retain MultiMesh transforms.
 if OS.is_debug_build():
  for cell in patches:
   for transform in patches[cell]:
    var at=transform.origin
    var d=h.w.shore.depth(Vector2(at.x,at.z))
    assert((d>=-.046 and d<=.221) if cell.z==5 else d<=-.049)
 var meshes={}
 for kind in range(2,6):
  var sample=Scenes[kind].instantiate()
  sample.generate()
  meshes[kind]=sample.mesh
  sample.free()
 for key in patches:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=meshes[key.z]
  mm.instance_count=patches[key].size()
  for i in mm.instance_count:mm.set_instance_transform(i,patches[key][i])
  var batch=MultiMeshInstance3D.new()
  batch.multimesh=mm
  batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(batch)
  batches.append([batch,key.z])
 # Actors move on AStar paths and have no CharacterBody3D.
 for i in 2:
  var probe=Area3D.new()
  probe.collision_layer=0
  probe.collision_mask=Plant.PICK_LAYER
  probe.monitorable=false
  var shape=CollisionShape3D.new()
  shape.shape=SphereShape3D.new()
  shape.shape.radius=.001
  probe.add_child(shape)
  add_child(probe)
  probes.append(probe)
 button=link.world.options.button(Button.new(),"Собрать",request)
 link.add_child(button)
 button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
 button.offset_left=-314
 button.offset_right=-24
 button.offset_top=-158
 button.offset_bottom=-96
 button.hide()

func dry(p):
 if link.world.shore.depth(p)>-.05:return false
 for rect in link.valley.blockers:
  if rect.grow(.004).has_point(p):return false
 return true

func resource(q,kind):
 var p=link.valley.spot(q)
 if not dry(p):return
 var node=Scenes[kind].instantiate()
 node.foliage_seed=rng.randi()
 node.plant_scale=rng.randf_range(.9,1.22)
 node.rotation.y=rng.randf()*TAU
 node.scale=Vector3.ONE*.01
 node.position=link.valley.ground(p)
 add_child(node)
 node.trigger.set_meta("patch",plants.size())
 plants.append(node)

func scatter(patches,q,kind):
 var p=link.valley.spot(q)
 if kind!=5 and not dry(p):return
 var key=Vector3i(floori(q.x/24.),floori(q.y/24.),kind)
 if not patches.has(key):patches[key]=[]
 var s=rng.randf_range(.006,.0115)
 var t=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),link.valley.ground(p)-Vector3.UP*.0003)
 patches[key].append(t)

func _physics_process(_dt):
 for i in probes.size():
  probes[i].position=link.valley.ground(link.pos[i])+Vector3.UP*.003

func available(i,id):
 if id<0 or id>=plants.size() or due.has(id) or snowed or link.rider[i]:return false
 var node=plants[id]
 var p=link.pos[i]
 return p.distance_to(Vector2(node.position.x,node.position.z))<=.018 and probes[i].overlaps_area(node.trigger)

func request():
 if target>=0:link.interact(1000+target)

func collect(i,id):
 if not available(i,id):return
 var node=plants[id]
 var kind=node.foliage_type
 totals[kind]+=1
 due[id]=link.clock+REGROW
 node.set_ripe(false)
 link.tell(NAMES[kind]+" +1 • В запасе "+str(totals[kind]))

func inventory():
 return "Малина %d   Черника %d   Грибы %d"%[totals[0],totals[1],totals[6]]

func sync(counts,times):
 totals=counts
 if due==times:return
 due=times
 for i in plants.size():
  plants[i].set_ripe(not due.has(i))
  if snowed:plants[i].hide()

func step():
 var f=link.world.flora
 snowed=link.world.weather.cover>.65 and link.world.weather.accumulation
 var settings=[snowed,f.grass,f.reach_grass,f.growing]
 if settings!=last_settings:
  last_settings=settings
  for item in batches:
   var herb=item[1] in [3,4]
   item[0].visible=not snowed and (not herb or (f.grass>0 and f.growing))
   item[0].visibility_range_end=maxf(.2,f.reach_grass+.14) if herb else .85
  for node in plants:node.visible=not snowed and (node.ripe or node.foliage_type!=6)
 if link.role!=2:
  for id in due.keys():
   if due[id]<=link.clock:
    due.erase(id)
    plants[id].set_ripe(true)
    plants[id].visible=not snowed
 target=-1
 var i=link.mine
 if link.action.visible and not link.world.world_map.sheet.visible and not link.hunt.strike.visible and not link.hunt.route.visible and not link.actions.visible and not link.lab.visible and not link.hunt.modal.visible and not link.tavern and link.valley.inside<0 and link.valley.shop_id<0:
  var best=INF
  for area in probes[i].get_overlapping_areas():
   var id=area.get_meta("patch",-1)
   if not available(i,id):continue
   var dist=probes[i].position.distance_squared_to(plants[id].position)
   if dist<best:
    best=dist
    target=id
 button.visible=target>=0
 if target>=0:button.text="Собрать • "+NAMES[plants[target].foliage_type]

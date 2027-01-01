extends SceneTree
func _initialize():call_deferred("run")
func settle():
 for n in 5:await physics_frame
 for n in 2:await process_frame
func run():
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 var l=w.link
 var u=l.hunt.understory
 var counts={}
 for pair in u.batches:
  var mm=pair[0].multimesh
  var k=pair[1]
  counts[k]=counts.get(k,0)+mm.instance_count
  assert(mm.mesh.surface_get_material(0).transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
  if DisplayServer.get_name()=="headless":continue
  for j in mm.instance_count:
   var p=mm.get_instance_transform(j).origin
   var d=w.shore.depth(Vector2(p.x,p.z))
   assert((d>=-.046 and d<=.221) if k==5 else d<=-.049)
 assert(counts.size()==4)
 print("BATCHES ",counts," harvestable ",u.plants.size())
 var test=u.Scenes[0].instantiate()
 l.valley.add_child(test)
 for k in 7:
  test.foliage_type=k
  test.regenerate_now=true
  test.plant_scale=1.2
  if k in [3,4,6]:assert(test.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
  var mat=test.mesh.surface_get_material(0)
  assert(mat.vertex_color_use_as_albedo)
  if k!=6:assert(mat.backlight_enabled)
  assert(test.mesh.get_surface_count()==(2 if k>=5 else 1))
  assert((test.trigger!=null)==(k in [0,1,6]))
 test.free()
 w.options.values.lens=3
 w.options.apply()
 await settle()
 for k in [0,1,6]:
  var id=u.plants.size()-1
  while id>=0 and u.plants[id].foliage_type!=k:id-=1
  assert(id>=0)
  var node=u.plants[id]
  var p=Vector2(node.position.x,node.position.z)
  l.pos[0]=p
  l.shown[0]=p
  l.goal[0]=p
  w.focus=p
  w.target=p
  await settle()
  print("PICK ",k," target ",u.target," overlaps ",u.probes[0].get_overlapping_areas().size()," visible ",u.button.visible)
  assert(u.target==id and u.button.visible)
  l.rider[0]=true
  u.request()
  assert(u.totals[k]==0)
  l.rider[0]=false
  u.button.pressed.emit()
  l.interact(1000+id)
  assert(u.totals[k]==1 and not node.ripe)
  assert(not node.visible if k==6 else node.mesh.surface_get_material(0)==node.bare)
  l.clock+=u.REGROW+1
  await settle()
  assert(node.ripe and node.visible and u.available(0,id))
  l.pos[0]+=Vector2(.05,0)
  l.interact(1000+id)
  assert(u.totals[k]==1)
 l.command("Supplies")
 assert(l.notice.text==u.inventory())
 print("FOLIAGE OK ",u.inventory())
 quit()

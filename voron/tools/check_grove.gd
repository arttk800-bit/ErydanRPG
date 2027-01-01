extends SceneTree
# Run with a fresh XDG_DATA_HOME. Requires the main scene and 3D physics.
func _initialize():call_deferred("run")

func hit(tree):
 var body=tree.get_node("Trunk")
 var center=body.get_child(0).global_position
 var offset=Vector3.RIGHT*.012
 var ray=PhysicsRayQueryParameters3D.create(center-offset,center+offset)
 var result=tree.get_world_3d().direct_space_state.intersect_ray(ray)
 return result.get("collider")==body

func run():
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 for j in 4:await process_frame
 await physics_frame
 var l=w.link
 var v=l.valley
 var species={}
 assert(v.trees.size()==7)
 for i in v.trees.size():
  var tree=v.trees[i]
  species[tree.tree_type]=true
  var cell=l.cell(v.spot(v.GROVE[i]))
  assert(l.walking.is_point_solid(cell) and l.mounted_grid.is_point_solid(cell))
  assert(not l.path_between(l.LANDING,v.spot(v.GROVE[i]+Vector2(0,-1)),l.walking).is_empty())
  assert(hit(tree))
  assert(tree.mesh.get_surface_count()==(1 if tree.tree_type==6 else 2))
  for j in tree.mesh.get_surface_count():
   var mat=tree.mesh.surface_get_material(j)
   assert(mat.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST)
   assert(mat.vertex_color_use_as_albedo)
   if j==0:assert(mat.roughness_texture.get_width()==16)
   else:assert(mat.backlight_enabled)
   assert(mat.albedo_texture.get_width()==(16 if j==0 else 32))
   if j==1:
    assert(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
    assert(mat.cull_mode==BaseMaterial3D.CULL_DISABLED)
    var image=mat.albedo_texture.get_image()
    var opaque=0
    for y in 32:
     for x in 32:
      if image.get_pixel(x,y).a>=mat.alpha_scissor_threshold:opaque+=1
    assert(opaque>100 and opaque<900)
    var vertices=tree.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
    assert(vertices.size()%6==0 and vertices.size()>=30*6)
    for n in range(0,vertices.size(),6):
     assert(vertices[n]==vertices[n+3] and vertices[n+2]==vertices[n+4])
  var points=tree.mesh.surface_get_arrays(0)[0]
  tree.generate()
  assert(points==tree.mesh.surface_get_arrays(0)[0])
  assert(tree.get_child_count()==1 and tree.get_node("Trunk").get_child_count()==5)
  print("TREE ",tree.name," seed ",tree.tree_seed," prior obstacles ",v.tree_cells[i])
 assert(species.size()==7)
 var initial_style=w.options.values.style
 for mode in [1,2,0,initial_style]:
  w.options.values.style=mode
  w.options.apply()
  for tree in v.trees:
   if tree.mesh.get_surface_count()==2:assert(tree.get_active_material(1)==tree.mesh.surface_get_material(1))
 var test=preload("res://wood/trees/scenes/Fir.tscn").instantiate()
 root.add_child(test)
 test.tree_type=6
 test.height=2.
 test.tree_seed=334
 await process_frame
 assert(test.mesh.get_surface_count()==1 and test.get_child_count()==1)
 test.tree_type=5
 test.height=15.
 await process_frame
 assert(test.mesh.get_surface_count()==2 and test.get_child_count()==1)
 assert(test.mesh.surface_get_arrays(1)[Mesh.ARRAY_COLOR][0]!=test.mesh.surface_get_arrays(1)[Mesh.ARRAY_COLOR][36])
 var old_seed=test.tree_seed
 var old_mesh=test.mesh
 test.regenerate_now=true
 await process_frame
 assert(test.tree_seed!=old_seed and test.mesh!=old_mesh and not test.regenerate_now)
 assert(test.get_child_count()==1 and test.get_node("Trunk").get_child_count()==5)
 test.queue_free()
 # Walk the final metre and complete a real chopping action at each slot.
 l.set_process(false)
 var initial=l.wood
 for i in v.trees.size():
  var cell=v.tree_cells[i][0]
  l.pos[0]=v.spot(v.GROVE[i]+Vector2(0,-2))
  l.shown[0]=l.pos[0]
  l.interact(9+i)
  assert(l.pending[0]==9+i)
  for n in 110:
   l._process(.1)
   if v.logs[i].visible and not v.trees[i].visible:break
  await physics_frame
  await physics_frame
  print("chop ",i," wood ",l.wood," mask ",l.cut," motion ",v.people[0].motion," pending ",l.pending[0])
  assert(l.cut & (1<<i))
  assert(v.logs[i].visible and not v.trees[i].visible)
  assert(not hit(v.trees[i]))
  assert(l.walking.is_point_solid(cell)==v.tree_cells[i][1])
  assert(l.mounted_grid.is_point_solid(cell)==v.tree_cells[i][2])
  l.interact(9+i)
  assert(l.pending[0]==-1 and l.wood==initial+3*(i+1))
 l.cut=0
 v.scene_step(.1)
 await physics_frame
 await physics_frame
 for tree in v.trees:assert(tree.visible and hit(tree))
 print("GROVE OK 7 species, 7 cuts, +21 wood, navigation and physics restored")
 quit()

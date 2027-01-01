extends SceneTree
# Use a clean temporary profile, never write over a player's choices.
func _initialize():call_deferred("run")
func run():
 if FileAccess.file_exists("user://landscape19.cfg"):
  quit(1)
  return
 root.size=Vector2i(1536,709)
 root.content_scale_size=Vector2i(1536,709)
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 await process_frame
 var o=w.options
 o.toggle()
 o.select_profile(4)
 o.apply()
 for i in o.PAGES.size():
  o.show_page(i)
  await process_frame
  await process_frame
  print("page ",i," min ",o.rows.get_combined_minimum_size()," panel ",o.panel.size," available ",o.scroll.size)
  assert(o.rows.get_combined_minimum_size().x<=o.scroll.size.x-12.)
  assert(o.panel.size.x<=685.)
 o.tree_base(0)
 assert(o.enabled("light") and o.enabled("ground") and w.flora.realism and o.enabled("cascade"))
 assert(not o.enabled("bark") and not o.enabled("leaf_light") and o.number("boughs")==0)
 o.sliders.tree_height.value=179
 o.sliders.tree_width.value=81
 o.finish_slide()
 assert(w.flora.size_tree.is_equal_approx(Vector3(.81,1.79,.81)))
 o.show_page(8)
 o.sliders.distance.value=27770
 o.sliders.stones.value=317
 o.sliders.meadow.value=83
 o.sliders.shrubs.value=142
 o.finish_slide()
 assert(not o.enabled("automatic"))
 assert(is_equal_approx(w.outlook.update(w,.1),277.7))
 assert(is_equal_approx(w.flora.reach_grass,.83))
 o.show_page(0)
 o.sliders.cap.value=73
 o.sliders.resolution.value=880
 o.finish_slide()
 assert(w.vp.size.y==880 and Engine.max_fps==73)
 o.slot("A",true)
 o.tree_base(1)
 o.adjust("automatic",1)
 assert(o.enabled("automatic") and o.enabled("bark"))
 o.slot("A",false)
 assert(not o.enabled("automatic") and not o.enabled("bark") and o.number("tree_height")==179)
 var cfg=ConfigFile.new()
 assert(cfg.load(o.SAVE)==OK and cfg.get_value("custom","fine")==o.fine)
 o.show_page(8)
 o.sliders.distance.value=30000
 o.finish_slide()
 assert(is_equal_approx(w.outlook.update(w,.1),300.))
 o.show_page(3)
 var before=o.values.art
 o.adjust("art",1)
 assert(o.values.art!=before and w.flora.north==(o.values.art==1))
 assert(w.mat.get_shader_parameter("north")==w.flora.north)
 check_outfits(w,false)
 assert(o.number("tree_height")==179 and o.number("distance")==30000)
 o.adjust("art",1)
 assert(o.values.art==before and w.flora.north)
 check_outfits(w,true)
 o.sliders.beam_steps.value=19
 o.sliders.segments.value=4
 o.sliders.pixel_tex.value=225
 o.sliders.blocks.value=194
 o.finish_slide()
 o.adjust("style",1)
 assert(w.follow.sample_count==19 and w.flora.budget==2)
 assert(w.vp.size.y==194 and w.style_id==225)
 o.adjust("style",1)
 assert(o.values.style==2 and w.style_id==225)
 assert(w.vp.size.y==o.number("resolution") and w.vp.size.y>194)
 assert(w.grade.get_shader_parameter("pixel_cell")==0.)
 assert(is_equal_approx(w.mat.get_shader_parameter("pixel_cell"),2.25))
 var found=0
 for g in w.link.hunt.woods_view.sets:
  if g[0] not in ["Spire","Fir","Dry"]:continue
  var mesh=g[2].mesh
  assert(is_equal_approx(mesh.get_aabb().size.y,1.))
  var mat=mesh.surface_get_material(0)
  var tex=mat.get_shader_parameter("bark" if g[0]=="Dry" else "albedo")
  assert(tex.get_width()==128 and tex.get_height()==128)
  found+=1
 assert(found==3)
 o.adjust("style",-1)
 assert(w.vp.size.y==194 and is_equal_approx(w.grade.get_shader_parameter("pixel_cell"),2.25))
 o.slot("A",false)
 o.toggle()
 for j in 5:await process_frame
 print("SETTINGS OK ",w.panorama," ",w.vp.size)
 quit()

func check_outfits(w,north):
 var sets=w.link.hunt.woods_view.variants
 assert(sets.size()>=5)
 for pair in sets:
  assert(pair[0].mesh==pair[2 if north else 1])
 for actor in w.link.valley.people:
  assert(actor.rig.find_child("Ranger_Hood",true,false).visible==north)
  assert(actor.mantle.visible==north and actor.pack.visible==north)
  assert(actor.mantle.mesh.surface_get_arrays(0)[0].size()==480)

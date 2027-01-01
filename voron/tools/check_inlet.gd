extends SceneTree
func _initialize():call_deferred("run")
func run():
 if FileAccess.file_exists("user://travellers.cfg"):
  quit(1)
  return
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 for i in 4:await process_frame
 var l=w.link
 var a=l.valley.people[0]
 var pool=l.BASE+Vector2(.43,-.4)
 print("Landing ",l.pos[0]," hero height ",a.position.y," room ",l.valley.room(l.pos[0])," shop ",l.valley.shop_at(l.pos[0]))
 for dest in [l.BASE,l.stable[0],pool,l.BASE+Vector2(-.49,-.14),l.BASE+Vector2(0.,-.323)]:
  var cell=l.cell(dest)
  print("point ",dest," depth ",w.shore.depth(dest)," nav ",l.walking.is_point_solid(cell)," horse ",l.mounted_grid.is_point_solid(cell)," path ",l.path_between(l.LANDING,dest,l.walking).size())
 assert(l.valley.room(l.pos[0])<0 and l.valley.shop_at(l.pos[0])<0)
 assert(not l.walking.is_point_solid(l.cell(l.LANDING)))
 assert(not l.path_between(l.LANDING,l.BASE,l.walking).is_empty())
 assert(not l.path_between(l.LANDING,l.stable[0],l.walking).is_empty())
 assert(w.shore.depth(pool)>1.5 and l.mounted_grid.is_point_solid(l.cell(pool)))
 assert(not l.path_between(l.LANDING,pool,l.walking).is_empty())
 l.toggle_lab()
 l.show_look(true)
 var prev=l.looks[0].hair
 l.change_look("hair")
 assert(not a.rig.find_child("Ranger_Hood",true,false).visible)
 assert(a.rig.find_child("Hair_"+a.CUTS[0][(prev+1)%3],true,false).visible)
 l.change_look("tone")
 l.change_look("pack")
 assert(not a.pack.visible)
 l.read_looks()
 assert(l.looks[0].tone==1 and not l.looks[0].pack)
 l.toggle_lab()
 var maximum=0.
 for y in range(-48,0):
  for x in range(-49,74):
   var p=l.BASE+Vector2(x,y)*.01
   var d=w.shore.depth(p)
   if d>.1:maximum=maxf(maximum,absf((w.shore.LEVEL-w.flora.height(p))*100.-d))
 print("max wet surface mismatch (m) ",maximum)
 assert(maximum<.03)
 l.pos[0]=pool
 l.shown[0]=pool
 l.goal[0]=pool+Vector2(.05,0.)
 l.paths[0]=[l.goal[0]]
 w.focus=pool
 for lens in [2,3]:
  w.options.values.lens=lens
  for i in 7:await process_frame
  print("Swimming ",a.swim.mix_in," eye ",w.camera.position.y," head ",a.skeleton.global_transform*a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head")).origin)
  assert(a.swim.mix_in>.98 and w.camera.position.y>w.shore.LEVEL)
  assert(a.swim.bones.size()>=9)
  for bone in a.swim.bones.values():assert(bone>=0)
 l.cut=1
 l.valley.scene_step(.5)
 assert(l.valley.trees[0].visible and l.valley.trees[0].rotation.z<-.1)
 l.valley.scene_step(1.1)
 assert(not l.valley.trees[0].visible and l.valley.logs[0].visible)
 print("INLET OK")
 quit()

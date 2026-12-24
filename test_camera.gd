extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var scene=load("res://main.tscn").instantiate()
 scene.play_campaign=false
 root.add_child(scene)
 var e=InputEventScreenTouch.new()
 e.double_tap=true
 e.pressed=true
 e.position=root.get_visible_rect().size*.5
 scene._input(e)
 for i in 12:scene.update_camera(.1)
 print(scene.span, " ",scene.width," ",scene.vp.size, " ",root.get_visible_rect().size," ",e.double_tap)
 assert(scene.span>1600)
 assert(scene.flora.chunks.size()==0)
 scene._input(e)
 assert(scene.width==84.)
 assert(scene.target.distance_to(Vector2(768,512))<1)
 scene.pan(Vector2(50000,50000))
 assert(scene.target==Vector2.ZERO)
 scene.zoom(.001)
 assert(scene.width==scene.MIN_SPAN)
 scene.target=Vector2(418,454)
 scene.focus=scene.target
 scene.width=54.
 scene.span=54.
 scene.tilt=.8
 var center=Vector2(500,350)
 var arm=Vector2(190,0)
 scene.fingers={2:center-arm,8:center+arm}
 scene.reset_pair()
 for j in range(1,73):
  var axis=arm.rotated(j*PI/36.)
  for id in [8,2]:
   var drag=InputEventScreenDrag.new()
   drag.index=id
   drag.position=center+axis*(1 if id==8 else -1)
   drag.relative=drag.position-scene.fingers[id]
   scene._input(drag)
  scene.apply_pair()
  assert(absf(angle_difference(scene.yaw,j*PI/36.))<.001)
  assert(absf(scene.width-54.)<.003 and is_equal_approx(scene.tilt,.80))
 scene.reset_pair()
 for id in [2,8]:scene.fingers[id]+=Vector2(0,40)
 scene.apply_pair()
 assert(scene.tilt>.84 and absf(scene.yaw)<.001)
 scene.reset_pair()
 scene.fingers[2].x-=50
 scene.fingers[8].x+=50
 scene.apply_pair()
 assert(scene.width>=scene.MIN_SPAN and scene.width<46. and absf(scene.yaw)<.001)
 scene.fingers.clear()
 scene.reset_pair()
 var tile=Vector2i(26,28)
 var forest=scene.flora
 for w in [34,80,113,166,224,84,29]:
  forest.refresh(scene.focus,w)
  if w>220:
   assert(forest.chunks.is_empty())
  else:
   assert(forest.chunks.has(tile))
   assert(forest.lod==(0 if w<50 else (1 if w<100 else 2)))
   assert(forest.chunks[tile].get_child_count()>0)
 print("WORLD INPUT AND LOD OK")
 quit()

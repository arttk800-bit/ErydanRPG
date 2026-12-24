extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var scene=load("res://main.tscn").instantiate()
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
 assert(scene.width==16.)
 print("WORLD INPUT OK")
 quit()

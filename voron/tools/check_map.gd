extends SceneTree
func _initialize():call_deferred("test")
func test():
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 await process_frame
 var m=w.world_map
 var lens=w.options.values.lens
 var yaw=w.yaw
 w.zoom(500.)
 assert(not m.sheet.visible)
 m.launch.pressed.emit()
 assert(m.sheet.visible and m.span>=1536.)
 m.locate()
 assert(m.pixel(m.hero).distance_to(m.sheet.size*.5)<.2)
 var start=m.center
 var pt=m.sheet.size*.5
 var e=InputEventScreenTouch.new()
 e.pressed=true
 e.position=pt
 m.gesture(e)
 e.pressed=false
 m.gesture(e)
 assert(m.pin.distance_to(start)<.001)
 m.transform_view(pt,pt+Vector2(50,0),.5)
 assert(m.center!=start and m.span==3.)
 m.fit()
 assert(m.atlas.layers[1].visible)
 m.close()
 assert(w.yaw==yaw and w.options.values.lens==lens and w.vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
 print("MAP OK ",m.sheet.size," ",m.span)
 quit()

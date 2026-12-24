extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var p=s.parties
 var o=s.options
 o.pick(1)
 var e=InputEventScreenTouch.new()
 e.pressed=true
 e.position=o.markers.project(Vector2(433,460))
 s._input(e)
 s.press_time-=600
 e.pressed=false
 s._input(e)
 print("context ",o.context.visible)
 assert(o.context.visible)
 o.context_order("Марш")
 assert(p.bands[1].order=="Марш")
 o.issue("Линия")
 e.pressed=true
 e.position=o.markers.project(Vector2(427,464))
 s._input(e)
 var drag=InputEventScreenDrag.new()
 drag.position=o.markers.project(Vector2(435,464))
 s._input(drag)
 e.pressed=false
 e.position=drag.position
 s._input(e)
 print("line ",p.bands[1].width)
 assert(p.bands[1].width>2)
 o.issue("Атака")
 o.select_at(o.markers.project(p.raiders[2].center))
 assert(p.bands[1].target==5)
 print("GESTURES OK")
 quit()

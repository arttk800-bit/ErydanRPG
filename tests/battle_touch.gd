extends SceneTree
var v
func _initialize():
 call_deferred("run")
func tap(x,y,expect):
 for flag in [true,false]:
  var t=InputEventScreenTouch.new()
  t.position=Vector2(x,y)
  t.pressed=flag
  root.push_input(t,true)
  await process_frame
 await process_frame
 print(v.Probe())
 if not v.Probe().begins_with(expect):
  print("FAIL ",expect)
  quit(1)
func run():
 root.size=Vector2i(1560,720)
 await process_frame
 v=load("res://Battle.tscn").instantiate()
 root.add_child(v)
 for i in 4: await process_frame
 print("display ",v.size)
 var w=v.size.x
 var h=v.size.y
 await tap(w/2+264,104,"100/True")
 await tap(w/2-318,h-61,"100/False/True/True")
 await tap(659,h-52,"100/False/True/True/Follow")
 await tap(480,h-52,"100/False/True/True/Follow")
 await tap(w/2,h/2,"100/False/True/True/March")
 await tap(w/2+135,h/2,"100/False/True/True/March/False/True")
 await tap(w-269,h-52,"100/False/True/True/March/True/True")
 await tap(w-152,44,"100/False/False/True")
 for i in 20: await process_frame
 await tap(112,44,"100/True")
 await tap(w/2,h-61,"100/False/True/False")
 await tap(w/2,h/2,"100/False/True/False/March")
 await tap(301,h-52,"100/False/True/False/Hold")
 await tap(122,h-52,"100/False/True/False/Charge")
 print("TOUCH_PASS")
 quit()

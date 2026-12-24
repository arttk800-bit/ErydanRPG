extends SceneTree
var v
var failures=[]
func _initialize():
 call_deferred("run")
func check(b,desc):
 if not b:
  failures.append(desc)
  print("FAIL ",desc," ",v.mode)
func tap(id):
 for i in v.boxes:
  if i[1]!=id:continue
  for on in [true,false]:
   var e=InputEventScreenTouch.new()
   e.position=i[0].get_center()
   e.pressed=on
   root.push_input(e,true)
  await process_frame
  await process_frame
  return
 check(false,id)
func run():
 root.size=Vector2i(1560,720)
 await process_frame
 v=load("res://main.tscn").instantiate()
 root.add_child(v)
 for i in 4:await process_frame
 print(v.size," ",v.mode)
 check(v.boxes.size()==4,"menu")
 await tap("settings")
 for i in 7:await tap("option"+str(i))
 for i in 7:await tap("option"+str(i))
 await tap("back")
 await tap("new")
 await tap("begin")
 print("new ",v.mode," ",v.slots.auto.size())
 await tap("army1")
 await tap("ambush")
 check(v.S.armies[1].task==3,"ambush")
 await tap("site3")
 await tap("build")
 await tap("market")
 await tap("goods1")
 await tap("more")
 await tap("sell")
 check(v.S.cars.size()==1,"trade")
 await tap("play")
 await tap("council")
 await tap("tax2")
 await tap("cars")
 await tap("back")
 await tap("news")
 await tap("back")
 await tap("site9")
 await tap("steal")
 await tap("raid")
 await tap("issue")
 check(v.army.task==2,"raid")
 await tap("pause")
 await tap("save")
 if v.mode=="overwrite":await tap("write")
 var state=v.S.duplicate(true)
 await tap("home")
 await tap("leave")
 await tap("load")
 await tap("manual")
 check(v.S==state,"save readback")
 await tap("army0")
 await tap("recruit")
 await tap("back")
 await tap("site7")
 await tap("conquer")
 await tap("issue")
 check(v.army.task==1,"capture")
 for i in 240:v.world.tick(.035)
 await process_frame
 print("news ",v.S.news.slice(0,7))
 print("TOUCH ",failures)
 quit(0 if failures.is_empty() else 1)

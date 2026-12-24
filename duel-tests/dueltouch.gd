extends SceneTree
var v
func _initialize():
 root.size=Vector2i(1560,720)
 call_deferred("run")
func press(x,y,on=true,i=1):
 var t=InputEventScreenTouch.new()
 t.position=Vector2(x,y)
 t.index=i
 t.pressed=on
 root.push_input(t,true)
 await process_frame
func check(ok,msg):
 print("CHECK ",msg," ",ok)
 if not ok:quit(1)
func run():
 root.size=Vector2i(1560,720)
 await process_frame
 v=load("res://main.tscn").instantiate()
 root.add_child(v)
 for i in 4:await process_frame
 print(v.size)
 await press(366,609)
 check(v.ranged,"choose archer")
 await press(1203,360)
 check(v.where==1,"choose forest")
 await press(1315,609)
 check(v.mode=="trip","travel")
 v.travel=1
 for i in 6:await process_frame
 check(v.mode=="pause","enter")
 await press(990,503)
 check(v.mode=="fight","start")
 await press(150,530,true,2)
 v.drag(2,Vector2(220,530))
 await press(1384,544)
 for i in 38:await physics_frame
 check(v.hero.state=="wind" and v.hero.pos.x>-4.7,"move and draw")
 await press(1384,544,false)
 for i in 5:await physics_frame
 check(v.shot_count>0,"shoot")
 await press(150,530,false,2)
 await press(780,57)
 check(v.mode=="pause","pause")
 await press(570,503)
 check(v.mode=="map","back")
 await press(154,609)
 await press(1315,609)
 await process_frame
 await press(990,503)
 await press(1188,613)
 for i in 12:await physics_frame
 check(v.hero.state=="guard" and not v.hero.bow,"shield")
 await press(1188,613,false)
 await press(1191,450)
 await physics_frame
 check(v.hero.ability>0,"bash")
 v.hero.hp=0
 v.hero.enter("dead")
 for i in 77:await physics_frame
 check(v.mode=="end","result")
 await press(960,437)
 check(v.mode=="pause" and v.hero.hp==100,"restart")
 print("DUEL_TOUCH_PASS")
 quit()

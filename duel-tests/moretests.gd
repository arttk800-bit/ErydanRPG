extends SceneTree
var v
func _initialize():
 call_deferred("run")
func check(ok,msg):
 print("CHECK ",msg," ",ok)
 if not ok:quit(1)
func run():
 v=load("res://main.tscn").instantiate()
 root.add_child(v)
 await process_frame
 v.start()
 var x=v.hero
 var y=v.foe
 x.dir=Vector2.RIGHT
 x.enter("guard")
 check(v.damage(x,y.pos,30,1,"arrow")==2 and x.hp==100,"perfect")
 x.clock=.45
 check(v.damage(x,y.pos,30,1,"arrow")==1 and x.hp==100,"block")
 x.dir=Vector2.LEFT
 v.damage(x,y.pos,30,1,"blade")
 check(x.hp==70,"rear")
 check(v.yard.obstruction(Vector2(-3,1.55),Vector2(1,1.55),.04)!=Vector3.ZERO,"cover")
 v.ranged=true
 v.start()
 x=v.hero
 y=v.foe
 x.skill()
 check(x.state=="evade" and x.vel.x<0,"backstep")
 x.enter("free")
 x.begin()
 v.damage(x,y.pos,15,2,"blade")
 check(x.state=="hurt","interrupt")
 x.pos=Vector2(-3,1.55)
 y.pos=Vector2(1,1.55)
 x.enter("strike")
 v.contact(x,y,.016)
 for i in 50:v.fly(.016)
 check(v.arrows.is_empty() and y.hp==100,"arrow cover")
 print("MECHANICS_PASS")
 quit()

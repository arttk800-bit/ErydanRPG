extends SceneTree
var ui
var world
var failed=false
func _initialize():call_deferred("go")
func verify(ok,reason):
 if not ok:
  failed=true
  push_error(reason)
func tap(p):
 for v in [true,false]:
  var event=InputEventScreenTouch.new()
  event.position=p
  event.pressed=v
  ui.handle(event)
func sample(job):
 var sim=preload("res://battle.gd").new(world.parties.nav,world.flora)
 sim.start(job)
 return sim
func go():
 world=load("res://hero.tscn").instantiate()
 root.add_child(world)
 world.set_process(false)
 ui=world.hero_ui
 await process_frame
 await process_frame
 tap(ui.size*.5+Vector2(105,-8))
 var sim=ui.sim
 verify(sim.hero!=null and sim.hero.job==2,"Class selection")
 if sim.hero==null:
  quit(1)
  return
 await process_frame
 ui.movement=0
 ui.aiming=0
 sim.targeting=0
 var p=sim.hero.pos+Vector2(2,0)
 tap(ui.screen(p))
 verify(sim.hero.going,"Tap to walk")
 for i in 5:
  ui.tick(.2)
 verify(sim.hero.pos.distance_to(p)<.2,"Arrival")
 var t=sim.time
 ui.action("Пауза")
 ui.tick(.25)
 verify(sim.time==t,"Pause")
 ui.action("Играть")
 verify(sim.hero.id==0 and sim.squads.size()==2,"Solo start")
 for j in 4:
  for key in sim.KITS[j]:
   var test=sample(j)
   var h=test.hero
   verify(test.request(key,h.pos+Vector2.LEFT*2.,0),key+" request")
   test.advance(1.3)
   verify(test.cooldown.has(key),key+" cooldown")
 var idle=sample(2)
 idle.advance(90.)
 for a in idle.people:verify(a.hp==a.maxhp,"No forced combat")
 verify(not idle.front and not idle.ended,"Idle world")
 for index in [1,2]:
  var run=sample(0)
  run.target_hero(run.people[index])
  run.advance(22.)
  var active=run.bands[index-1]
  verify(active.alert and active.ids.size()==(1 if index==1 else 3),"Isolated roadside encounter")
  verify(not run.bands[2-index].alert and not run.front,"No cross-activation")
  for id in range(5,11):verify(run.people[id].hp==run.people[id].maxhp,"Allies stayed at camp")
  verify(run.hero.state==1,"Hero can lose")
  run.correct(0,"Рядом")
  run.correct(1,"Рядом")
  run.advance(24.)
  verify(run.hero.hp>0.,"Rescue after defeat")
 var roam=sample(1)
 roam.hurt(roam.hero,roam.people[1],200.)
 roam.advance(32.)
 verify(roam.people[1].state==1 and not roam.ended,"No bleed timer or victory freeze")
 roam.hurt(roam.hero,roam.people[1],1.)
 verify(roam.people[1].state==2,"Second hit kills")
 verify(roam.move_hero(Vector2(417,456)),"Travel beyond encounters")
 roam.advance(15.)
 verify(roam.hero.pos.distance_to(Vector2(417,456))<.2,"Free travel")
 var mage=sample(2)
 verify(mage.request("Огнешар",mage.hero.pos+Vector2.LEFT),"Blast")
 mage.advance(1.2)
 verify(mage.hero.hp<mage.hero.maxhp,"Self damage")
 var lethal=sample(0)
 lethal.hurt(lethal.people[1],lethal.hero,200.)
 lethal.hurt(lethal.people[1],lethal.hero,1.)
 verify(lethal.ended and lethal.hero.state==2,"Hero death")
 ui.movement=1
 ui.aiming=1
 await process_frame
 ui.queue_redraw()
 await process_frame
 var button_pos=Vector2(ui.size.x-638,ui.size.y-87)
 var base=ui.stick_center()
 touch(0,base+Vector2.LEFT*60,true)
 touch(1,button_pos,true)
 verify(ui.aimer==1 and ui.mover==0 and sim.stick.x<0,"Two fingers")
 touch(1,button_pos,false)
 verify(sim.cast.is_empty() and ui.aimer==null,"Aim cancellation")
 touch(1,button_pos,true)
 touch(1,button_pos+Vector2.LEFT*50,false)
 verify(not sim.cast.is_empty() and ui.mover==0,"Stick cast")
 touch(0,base,false)
 verify(sim.stick==Vector2.ZERO,"Release")
 verify(ui.icons.size()>=sim.SKILLS.size(),"All icons")
 if not failed:print("HERO TESTS OK")
 quit(1 if failed else 0)
func touch(id,p,v):
 var event=InputEventScreenTouch.new()
 event.position=p
 event.pressed=v
 event.index=id
 ui.handle(event)

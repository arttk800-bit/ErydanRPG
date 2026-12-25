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
 var sim=preload("res://encounter.gd").new(world.parties.nav,world.flora)
 sim.start(job)
 return sim
func go():
 world=load("res://hero.tscn").instantiate()
 root.add_child(world)
 world.set_process(false)
 ui=world.hero_ui
 ui.sim.large=false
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
 tap(ui.screen(sim.people[1].pos,.54))
 verify(sim.hero.id==0 and sim.hero.foe==-1,"No companion possession")
 ui.tactics("Стоять")
 verify(sim.order=="Стоять","Hold order")
 for j in 4:
  for key in sim.KITS[j]:
   var test=sample(j)
   var h=test.hero
   verify(test.request(key,h.pos+Vector2.LEFT*2.,0),key+" request")
   test.advance(1.3)
   verify(test.cooldown.has(key),key+" cooldown")
 var mage=sample(2)
 var friend=mage.people[1]
 mage.command("Стоять")
 verify(mage.request("Огнешар",friend.pos),"Fireball")
 mage.advance(1.1)
 verify(friend.hp<friend.maxhp and mage.hero.hp<mage.hero.maxhp,"Blast ally + self")
 var bow=sample(1)
 bow.command("Стоять")
 bow.launch(bow.hero,"Стрела",bow.hero.pos+Vector2(3,-3),18.)
 bow.advance(.25)
 verify(bow.people[1].hp==105.,"Arrow clears intermediate ally")
 var battle=sample(2)
 battle.advance(12.)
 verify(battle.patrol_entered and not battle.patron_angry,"Reinforcements")
 var guard=battle.people[8]
 battle.hurt(battle.people[3],guard,100.)
 verify(guard.state==1,"Down")
 verify(battle.request("Лечение",guard.pos,guard.id),"Heal request")
 battle.advance(.7)
 verify(battle.aided==1 and guard.state==0 and guard.hp>0,"Revive patrol")
 battle.hurt(battle.hero,guard,10.)
 verify(battle.patron_angry,"Retaliation")
 var fatal=sample(0)
 fatal.hurt(fatal.people[3],fatal.hero,200.)
 for a in fatal.people:
  if a!=fatal.hero:a.stun=50.
 fatal.advance(30.)
 verify(not fatal.ended and fatal.hero.state==1,"No timed death")
 fatal.hurt(fatal.people[3],fatal.hero,1.)
 verify(fatal.ended and fatal.hero.state==2,"Death on second hit")
 var loyal=sample(2)
 loyal.hurt(loyal.hero,loyal.people[1],200.)
 loyal.hurt(loyal.hero,loyal.people[1],1.)
 verify(loyal.mutiny and loyal.stance=="Не атаковать","Refusal after ally execution")
 verify(sim.people.size()==40,"40 participants")
 var auto=sample(2)
 auto.targeting=1
 auto.think(auto.hero)
 verify(auto.hero.foe==auto.closest(auto.hero,8.5),"Nearest")
 auto.targeting=2
 auto.target_hero(auto.people[4])
 auto.think(auto.hero)
 verify(auto.hero.foe==4,"Manual target priority")
 ui.action("Приказы")
 ui.tactics("Огонь")
 sim.think(sim.people[1])
 verify(sim.people[1].foe==-1,"No attack")
 ui.tactics("Герой")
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
 var full=sample(2)
 full.advance(120.)
 verify(full.ended and full.patrol_entered and not full.patron_angry,"Full encounter, no unintended patrol fight")
 verify(ui.icons.size()>=sim.SKILLS.size(),"All icons")
 if not failed:print("HERO TESTS OK")
 quit(1 if failed else 0)
func touch(id,p,v):
 var event=InputEventScreenTouch.new()
 event.position=p
 event.pressed=v
 event.index=id
 ui.handle(event)

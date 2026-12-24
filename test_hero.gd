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
 await process_frame
 await process_frame
 tap(ui.size*.5+Vector2(105,-8))
 var sim=ui.sim
 verify(sim.hero!=null and sim.hero.job==2,"Class selection")
 if sim.hero==null:
  quit(1)
  return
 await process_frame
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
 ui.action("Стоять")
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
 verify(bow.people[1].hp==87.,"First contact")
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
 fatal.people[1].state=2
 fatal.people[2].state=2
 fatal.advance(17.)
 verify(fatal.ended and fatal.hero.state==2,"Death")
 if not failed:print("HERO TESTS OK")
 quit(1 if failed else 0)

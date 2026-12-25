extends SceneTree
var failed=false
var s
func check(v,msg):
 if not v:
  failed=true
  push_error(msg)
func _initialize():call_deferred("go")
func solo(job):
 var b=preload("res://battle.gd").new(s.parties.nav,s.flora)
 b.start(job)
 return b
func go():
 s=load("res://hero.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 var idle=solo(0)
 idle.advance(30.)
 check(idle.hero.hp==idle.hero.maxhp and not idle.alert(),"Safe spawn")
 for j in 4:
  for key in idle.KITS[j]:
   var b=solo(j)
   check(b.request(key,b.hero.pos+Vector2.LEFT*2.,0),key+" request")
   b.advance(1.3)
   check(b.cooldown.has(key),key+" cooldown")
 var battle=solo(0)
 battle.target_hero(battle.people[1])
 battle.advance(5.)
 check(battle.hero.hp<battle.hero.maxhp and battle.people[1].hp<104.,"Duel")
 check(not battle.save_game("user://fight-test.dat"),"No saving during fight")
 battle.advance(30.)
 check(battle.ended and battle.hero.state==1,"Defeat")
 var roam=solo(2)
 roam.hurt(roam.hero,roam.people[1],200.)
 roam.advance(.6)
 check(roam.duel_won and not roam.ended,"Victory")
 check(roam.move_hero(Vector2(417,456)),"Travel")
 roam.advance(12.)
 check(roam.hero.pos.distance_to(Vector2(417,456))<.2,"Arrival")
 var arc=solo(2)
 arc.launch(arc.hero,"Огнешар",arc.hero.pos+Vector2.LEFT,35.)
 arc.advance(1.)
 check(arc.hero.hp<arc.hero.maxhp,"Explosion")
 if not failed:print("DUEL TESTS OK")
 quit(1 if failed else 0)

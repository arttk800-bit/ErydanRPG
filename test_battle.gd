extends SceneTree
var failed=false
var ui
func verify(ok,label):
 if not ok:
  failed=true
  push_error(label)
func _initialize():call_deferred("go")
func finger(p,pressed):
 var e=InputEventScreenTouch.new()
 e.index=0
 e.position=p
 e.pressed=pressed
 ui.handle(e)
func go():
 var s=load("res://hero.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 ui=s.hero_ui
 ui.begin_rts=true
 ui.start(2)
 var b=ui.sim
 verify(ui.orders and b.commanding and b.squads.size()==2,"Command start")
 for i in 12:ui.tick(.08)
 verify(b.time>0. and not b.front,"RTS runs while awaiting orders")
 ui.tactics("Время")
 var t=b.time
 ui.tick(.2)
 verify(b.time==t,"Pause")
 await process_frame
 await process_frame
 ui.tactics("Все")
 var p=ui.screen(Vector2(441,466))
 var q=ui.screen(Vector2(441,470))
 finger(p,true)
 ui.update_drag(q)
 verify(ui.preview.size()==6,"Both groups / preview")
 finger(q,false)
 verify(b.squads[0].cmd=="Позиция" and b.squads[1].cmd=="Позиция","Drag order")
 ui.tactics("Время")
 ui.tick(.2)
 verify(is_equal_approx(b.time-t,.05),"Quarter speed")
 ui.tactics("Время")
 ui.tactics("В атаку")
 b.advance(5.)
 verify(b.front and b.hero.foe==-1 and b.hero.swing<0.,"No personal attacks")
 verify(not b.request("Огнешар",b.hero.pos),"Commands only")
 var old=b.people.map(func(a):return [a.pos,a.hp])
 var elapsed=b.time
 var id=b.hero
 ui.tactics("Герой")
 verify(not ui.orders and not b.commanding and s.follow==7,"Hero view")
 verify(id==b.hero and b.time==elapsed and old==b.people.map(func(a):return [a.pos,a.hp]),"No scene transition or reset")
 b.advance(.9)
 verify(b.reports.size()>2 and b.squads[0].auto and b.squads[1].auto,"Delegated AI")
 ui.action("Сводка")
 ui.action("Штаб1")
 ui.action("fix_Стоять")
 b.advance(3.)
 verify(not b.squads[1].auto and b.squads[1].cmd=="Стоять" and b.squads[0].auto,"Override for one commander")
 ui.action("fix_Доверить")
 verify(b.squads[1].auto,"Return authority")
 ui.action("Приказы")
 ui.tactics("Герой")
 verify(id==ui.sim.hero and b.front,"Repeated toggles")
 var r=preload("res://battle.gd").new(s.parties.nav,s.flora)
 r.start(0)
 r.switch_mode(true)
 r.issue([0,1],"В атаку",r.CAMP,Vector2.LEFT)
 r.advance(100.)
 verify(r.hero.swing<0. and not r.ended and r.bands[2].done,"RTS can finish without hero")
 var walk=preload("res://battle.gd").new(s.parties.nav,s.flora)
 walk.start(0)
 verify(walk.move_hero(walk.CAMP),"Route to camp")
 walk.advance(9.)
 verify(walk.front and walk.hero.pos.distance_to(walk.CAMP)<1.,"Arrive at camp on foot")
 var arc=preload("res://encounter.gd").new(s.parties.nav,s.flora)
 arc.hero=arc.spawn("A",0,2,Vector2(434,455),90)
 var friend=arc.spawn("B",0,0,Vector2(432,455),80)
 var victim=arc.spawn("C",1,0,Vector2(427,455),80)
 var ally=arc.spawn("D",0,0,Vector2(427,456),80)
 arc.launch(arc.hero,"Огнешар",victim.pos,35.)
 for i in 17:arc.fly()
 verify(friend.hp==80. and victim.hp==45. and ally.hp==45.,"Arc clears ally, blast hits everyone")
 arc.areas.clear()
 arc.launch(arc.hero,"Стрела",victim.pos,10.)
 for i in 11:arc.fly()
 verify(friend.hp==80. and victim.hp==35.,"Arrow lands near target")
 arc.launch(arc.hero,"Кинжал",victim.pos,12.)
 for i in 11:arc.fly()
 verify(friend.hp==68.,"Dagger hits first unit")
 if not failed:print("BATTLE TESTS OK")
 quit(1 if failed else 0)

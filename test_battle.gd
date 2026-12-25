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
 ui.start(2)
 var b=ui.sim
 verify(ui.orders and b.people.size()==100 and b.squads.size()==6,"Initial deployment")
 for i in 12:ui.tick(.08)
 verify(b.time==0.,"Tactical pause")
 await process_frame
 await process_frame
 ui.tactics("Несколько")
 ui.tactics("unit1")
 var p=ui.screen(Vector2(439,459))
 var q=ui.screen(Vector2(439,464))
 finger(p,true)
 ui.update_drag(q)
 verify(ui.preview.size()==24,"Two groups / preview")
 finger(q,false)
 verify(b.squads[0].cmd=="Позиция" and b.squads[1].cmd=="Позиция" and b.squads[2].cmd=="Стоять","Drag to position")
 verify(b.squads[0].width>4.8 and b.hero.path.is_empty(),"Width and player autonomy")
 for form in b.FORMS:
  verify(b.layout(14,form,Vector2.ZERO,Vector2.LEFT,0.).size()==14,"Shape "+form)
 ui.tactics("Строй")
 ui.tactics("Тактика")
 verify(b.squads[0].form=="Колонна" and b.squads[1].mode=="Агрессия","Change formation / stance")
 ui.tactics("Защита")
 p=ui.screen(b.hero.pos,.54)
 finger(p,true)
 finger(p,false)
 verify(b.squads[0].cmd=="Защита" and b.squads[0].mark==0,"Escort")
 p=ui.screen(b.people[50].pos,.54)
 finger(p,true)
 finger(p,false)
 verify(b.squads[1].mark>=50,"Attack enemy")
 ui.tactics("Время")
 ui.tick(.2)
 verify(is_equal_approx(b.time,.05),"Quarter speed")
 ui.tactics("Герой")
 verify(not ui.orders and s.follow==7,"Back to hero")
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
 b.issue(range(6),"В атаку",b.hero.pos,Vector2.LEFT)
 b.advance(150.)
 verify(b.ended,"100-unit encounter finishes")
 print("Battle: ",b.result," ",b.time)
 if not failed:print("BATTLE TESTS OK")
 quit(1 if failed else 0)

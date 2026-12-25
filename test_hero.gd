extends SceneTree
const FILE="user://camp-test.dat"
var failed=false
var ui
var s
func _initialize():call_deferred("go")
func check(v,msg):
 if not v:
  failed=true
  push_error(msg)
func tap(p):
 for v in [true,false]:
  var e=InputEventScreenTouch.new()
  e.position=p
  e.pressed=v
  ui.handle(e)
func run(t):
 for j in roundi(t*5.):ui.tick(.2)
func make_world():
 s=load("res://hero.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 ui=s.hero_ui
func go():
 make_world()
 await process_frame
 await process_frame
 var base=ui.size*.5-Vector2(531,313)
 tap(base+Vector2(188,310))
 tap(base+Vector2(950,142))
 tap(base+Vector2(962,312))
 tap(base+Vector2(962,312))
 tap(base+Vector2(962,312))
 tap(base+Vector2(962,312))
 check(ui.gender==1 and ui.selected_job==3 and ui.points()==0,"Creator")
 ui.name_field.text="Мира"
 tap(base+Vector2(140,480))
 var b=ui.sim
 check(b.hero.title=="Мира" and b.stats[0]==6 and b.sex==1 and b.people.size()==2,"Character")
 run(1.)
 ui.action("Топор")
 var tree=ui.chosen_tree
 ui.deselect()
 ui.select(ui.screen(tree.pos,1.3))
 check(not ui.chosen_tree.is_empty(),"Tap actual tree")
 ui.action("Рубить")
 run(1.6)
 ui.action("Отмена")
 check(b.work.is_empty() and b.pack["Брёвна"]==0,"Cancel chopping")
 ui.action("Топор")
 ui.action("Рубить")
 run(8.)
 check(b.pack["Брёвна"]==4 and b.nav.dry(tree.pos),"Logs and collision")
 check(b.blocked(0,b.hero.pos)!="" and b.blocked(3,b.buildings[0])!="","Invalid plots")
 var plot=Vector2(432,457)
 check(b.place(3,plot),"Lay foundation")
 run(9.)
 check(b.sites[0].built==4 and not b.nav.dry(plot) and b.pack["Брёвна"]==0,"Partial cabin")
 check(b.save_game(FILE),"Save")
 s.free()
 make_world()
 b=ui.sim
 check(b.restore(FILE),"Restore")
 check(b.hero.title=="Мира" and b.sex==1 and b.land.felled.has(tree.pos) and b.sites[0].built==4,"Restored state")
 check(b.nav.dry(tree.pos) and not b.nav.dry(plot),"Restored collision")
 for j in 2:
  var target=ui.nearest()
  check(b.begin("Рубить",target),"More trees")
  b.advance(10.)
 check(b.pack["Брёвна"]==8,"More logs")
 check(b.begin("Строить",b.sites[0]),"Resume cabin")
 b.advance(18.)
 check(b.complete(b.sites[0]) and b.pack["Брёвна"]==2,"Complete after restore")
 b.hero.hp=20.
 check(b.begin("Отдых",b.sites[0]),"Rest")
 b.advance(5.)
 check(b.hero.hp==b.hero.maxhp,"Full recovery")
 check(b.place(0,Vector2(435,455)),"Campfire")
 b.advance(10.)
 check(b.complete(b.sites[1]),"Campfire complete")
 check(b.begin("Рубить",ui.nearest()),"Cut again")
 b.advance(11.)
 check(b.place(2,Vector2(437,453)),"Chest")
 b.advance(12.)
 check(b.sites.size()==3 and b.complete(b.sites[2]),"Chest complete")
 if b.sites.size()==3:
  b.store_wood(b.sites[2],true)
  check(b.sites[2].wood==1 and b.pack["Брёвна"]==0,"Deposit")
  b.store_wood(b.sites[2],false)
  check(b.pack["Брёвна"]==1 and b.sites[2].wood==0,"Take")
 check(b.save_game(FILE),"Overwrite same slot")
 s.free()
 make_world()
 b=ui.sim
 check(b.restore(FILE) and b.sites.size()==3 and b.complete(b.sites[0]),"Second load")
 b.pack["Брёвна"]=4
 check(b.place(1,Vector2(442,455)),"Place tent")
 b.advance(12.)
 check(b.sites.size()==4 and b.complete(b.sites[-1]),"Finish tent")
 b.hero.hp=10.
 check(b.begin("Отдых",b.sites[-1]),"Sleep")
 b.advance(4.)
 check(b.hero.hp==55.,"Rest in tent")
 check(b.eat() and b.pack["Провизия"]==2,"Consume food")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
 if not failed:print("SOLO TESTS OK")
 quit(1 if failed else 0)

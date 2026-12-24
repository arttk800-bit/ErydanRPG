extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var p=s.parties
 var o=s.options
 o.show_page(2)
 o.values.count=1000
 o.values.limit=50
 o.values.enemies=13
 o.apply()
 var total=0
 for b in p.roster:total+=b.size
 assert(total==63000)
 p.advance(.01,s.focus,29.)
 for b in p.roster:assert(b.actors.is_empty())
 assert(p.bands[0].batch.multimesh.visible_instance_count==200)
 o.values.cap=7
 o.values.enemies=0
 o.apply()
 p.advance(.01,s.focus,29.)
 for b in p.roster:assert(b.actors.is_empty())
 o.cycle(0)
 o.toggle_group()
 o.cycle(1)
 o.toggle_group()
 assert(o.chosen.size()==2)
 o.edit_size()
 o.size_slider.value=997
 o.commit_size()
 o.apply()
 assert(p.bands[0].size==997 and p.bands[1].size==997 and p.bands[2].size==1000)
 p.ice_state(true)
 var dest=Vector2(424,449)
 var uv=o.markers.project(dest)
 var real=o.ground_point(uv)
 print("tap ",uv," to ",real)
 assert(real.distance_to(dest)<.1)
 o.aim()
 o.select_at(uv)
 for b in o.chosen:
  assert(b.manual and not b.hold)
  assert(not p.march(b,Vector2.ZERO))
 o.stop_order()
 var stored=p.bands[0].distance
 p.simulate(.2)
 assert(p.bands[0].distance==stored)
 o.stop_order()
 for j in 2600:p.simulate(.2)
 for b in o.chosen:
  print("after ",b.id," ",b.distance," ",b.length," ",b.manual," ",b.hold," ",p.sample_at(b,b.distance))
  assert(b.hold and p.sample_at(b,b.distance).distance_to(b.path.get_point_position(b.path.point_count-1))<.11)
 assert(p.sample_at(p.bands[0],p.bands[0].distance).distance_to(p.sample_at(p.bands[1],p.bands[1].distance))>2.)
 o.patrol()
 for j in 2600:p.simulate(.2)
 for b in o.chosen:assert(not b.manual and not b.hold)
 p.ice_state(false)
 dest=Vector2(218,147)
 var successes=0
 var now=Time.get_ticks_msec()
 for b in p.bands:
  var start=p.sample_at(b,b.distance)
  if b.id>10:dest=p.sample_at(b,b.distance+b.length*.46)
  var path=p.nav.plan(start,dest)
  if path.is_empty():continue
  for i in range(1,path.size()):
   assert(p.nav.clear_segment(path[i-1],path[i]))
  successes+=1
 print("Long land paths ",successes," / 50, incl. verification ",Time.get_ticks_msec()-now,"ms")
 assert(successes>=5)
 p.configure(50,13)
 for j in 700:p.simulate(.2)
 assert(p.wins>0)
 for b in p.roster:assert(b.size>=0 and b.size<=1000)
 print("ARMIES OK ",total," soldiers, wins ",p.wins)
 quit()

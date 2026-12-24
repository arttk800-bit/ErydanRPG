extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 var o=s.options
 var p=s.parties
 o.values.count=1000
 o.values.cap=7
 o.values.enemies=13
 o.values.limit=50
 o.values.clock=0
 o.apply()
 for i in 6:
  s.visit(i)
  assert(s.span>=38. and s.width>=38.)
 s.visit(3)
 for i in 5:
  o.speed(i)
  var rate=[0.,.5,1.,2.,4.][i]
  var before=p.clock
  var day=s.hour
  var season=s.weather.clock
  var boat=s.voyages.fleet[0].time
  var dist=p.bands[0].distance
  s._process(.1)
  assert(absf(p.clock-before-rate*.1)<.0001)
  assert(absf(s.weather.clock-season-rate*.1)<.0001)
  assert(absf(s.hour-day-rate*.1*24./360.)<.0001)
  assert(absf(s.voyages.fleet[0].time-boat-rate*.1)<.0001)
  assert(absf(p.bands[0].distance-dist-rate*.1*p.bands[0].speed)<.0001)
  assert(s.vp.size.y==356)
 assert(p.bands[0].batch.multimesh.visible_instance_count==1000)
 for j in 23:s._process(.1)
 assert(p.encounters.size()>0)
 var duel=p.encounters[0]
 var a=duel[0]
 var b=duel[1]
 s.target=a.meet
 s.focus=s.target
 o.speed(0)
 s._process(.1)
 var sizes=[a.size,b.size]
 var t=p.clock
 for k in 10:s._process(.2)
 assert(sizes==[a.size,b.size] and p.clock==t)
 assert(a.batch.multimesh.visible_instance_count==a.size)
 assert(b.batch.multimesh.visible_instance_count==b.size)
 var active=0
 for lane in a.front:
  if a.hits[lane]>0. or b.hits[lane]>0.:active+=1
 assert(active>1)
 print("PAUSE AND RATES OK, front ",a.front," active lanes ",active," survivors ",sizes)
 quit()

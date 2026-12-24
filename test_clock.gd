extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 s.set_process(false)
 var o=s.options
 var p=s.parties
 o.values.count=100
 o.values.cap=7
 o.values.enemies=3
 o.values.limit=3
 o.values.clock=0
 o.apply()
 for i in 6:
  s.visit(i)
  assert(s.span>=38. and s.width>=38.)
 s.visit(3)
 for i in 5:
  o.speed(i)
  var rate=[0.,.5,1.,2.,4.][i]
  var before=p.clock+p.accumulator
  var day=s.hour
  var season=s.weather.clock
  var boat=s.voyages.fleet[0].time

  s._process(.1)
  assert(absf(p.clock+p.accumulator-before-rate*.1)<.0001)
  assert(absf(s.weather.clock-season-rate*.1)<.0001)
  assert(absf(s.hour-day-rate*.1*24./360.)<.0001)
  assert(absf(s.voyages.fleet[0].time-boat-rate*.1)<.0001)

  assert(s.vp.size.y==356)
 o.speed(0)
 var before=p.clock
 for i in 12:s._process(.1)
 assert(p.clock==before)
 print("CLOCK OK")
 quit()

extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 var p=s.parties
 p.configure(1,0)
 p.resize_bands(64)
 var b=p.bands[0]
 var focus=Vector2(414,452)
 p.ice_state(true)
 p.advance(.01,focus,38.)
 var end=Vector2(406,452)
 assert(p.march(b,end))
 var crossed={}
 for t in 260:
  var prev=[]
  for f in b.feet:prev.append(f.pos)
  var dt=.0 if t==35 else .15
  p.advance(dt,focus,38.)
  for i in b.feet.size():
   var foot=b.feet[i]
   assert(p.nav.dry(foot.pos))
   assert(foot.pos.distance_to(prev[i])<=dt*3.+.0001)
   if p.nav.kind(foot.pos)==2:crossed[i]=true
 var far=0
 for f in b.feet:
  if f.pos.distance_to(end)>8.:far+=1
 print("crossed ",crossed.size()," far ",far)
 assert(crossed.size()>=60 and far<4 and b.hold)
 p.configure(0,0)
 p.advance(.1,focus,38.)
 for party in p.roster:assert(party.node==null)
 print("MOTION OK")
 quit()

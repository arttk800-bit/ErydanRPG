extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 s.set_process(false)
 var p=s.parties
 p.reset(1,1,32)
 var b=p.bands[0]
 var r=p.raiders[0]
 p.command(r,"Держать")
 p.ice_state(true)
 b.center=Vector2(406,452)
 b.anchor=b.center
 for j in b.size:
  var f=b.feet[j]
  f.pos=b.center+p.slot(b,j)
  f.last=f.pos
 assert(p.command(b,"Марш",Vector2(425,452)))
 var crossed={}
 for t in 230:
  p.simulate()
  for f in b.feet:
   assert(p.nav.dry(f.pos))
   assert(f.pos.distance_to(f.last)<.31)
   if p.nav.kind(f.pos)==2:crossed[f]=true
 print("crossed ",crossed.size())
 assert(crossed.size()>=30)
 print("MOTION OK")
 quit()

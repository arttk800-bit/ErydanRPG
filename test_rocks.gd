extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var p=s.parties
 p.configure(1,0)
 p.resize_bands(96)
 var b=p.bands[0]
 var focus=Vector2(420,455)
 p.advance(.01,focus,38.)
 for end in [Vector2(430,453),Vector2(425,459),Vector2(424,449)]:
  var origin=p.sample_at(b,b.distance)
  print("road ",origin, " -> ",end, " ",p.nav.plan(origin,end).slice(0,8))
  assert(p.march(b,end))
  var far=0
  for t in 290:
   p.advance(.15,focus,38.)
   for f in b.feet:assert(p.nav.dry(f.pos))
  for f in b.feet:
   if f.pos.distance_to(end)>8.:far+=1
  assert(far==0)
 print("ROCKS OK")
 quit()

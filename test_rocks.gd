extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var p=s.parties
 p.reset(1,1,96)
 p.command(p.raiders[0],"Держать")
 var enemy=p.raiders[0]
 enemy.anchor=Vector2(439,468)
 for j in enemy.size:enemy.feet[j].pos=enemy.anchor+p.slot(enemy,j)
 var b=p.bands[0]
 for dest in [Vector2(430,453),Vector2(425,459),Vector2(424,449)]:
  assert(p.command(b,"Марш",dest))
  for j in 260:
   p.simulate()
   for f in b.feet:assert(p.nav.dry(f.pos))
  print("target ",dest," distance ",b.center.distance_to(dest))
  assert(b.center.distance_to(dest)<3.)
 print("ROCKS OK")
 quit()

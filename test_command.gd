extends SceneTree
func _initialize():call_deferred("go")
func go():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var p=s.parties
 var o=s.options
 var b=p.bands[0]
 var enemy=p.raiders[0]
 o.speed(2)
 o.staff_open()
 assert(s.rate==0.)
 o.staff_show(0,1)
 var victim=b.feet[0]
 o.staff_promote(b,victim)
 assert(b.leader==victim)
 o.staff_close()
 assert(s.rate==1.)
 var killer=enemy.feet[0]
 p.apply_damage([enemy,victim,1,killer])
 assert(victim.hp==2 and b.dead==0)
 p.apply_damage([enemy,victim,2,killer])
 p.simulate()
 assert(b.dead==1 and b.size==99 and enemy.kills==1 and killer.kills==1)
 assert(p.reports.size()==1 and b.leader!=victim and b.leader.hp>0)
 for f in b.feet:assert(f.merit()<=b.leader.merit())
 assert(p.remains[0].multimesh.visible_instance_count==1)
 print("succession ",victim.title," -> ",b.leader.title)
 p.reset(1,1,100)
 b=p.bands[0]
 enemy=p.raiders[0]
 b.size=23
 b.fighting=true
 b.morale=23.
 enemy.center=b.center+Vector2.RIGHT
 enemy.size=11
 for i in 40:
  if i%6==0:b.kills+=1
  p.resolve_morale(b,0)
 print("23 winning morale ",b.morale)
 assert(not b.flee and b.morale>50.)
 enemy.size=100
 b.morale=20.
 b.shock=15.
 b.success=0.
 for i in 12:p.resolve_morale(b,0)
 assert(not b.flee and b.panic>0.)
 var ally=p.bands[0].duplicate(false)
 ally.size=150
 ally.flee=false
 p.roster.append(ally)
 for i in 25:p.resolve_morale(b,0)
 assert(not b.flee and b.panic==0.)
 p.roster.pop_back()
 b.shock=22.
 for i in 80:p.resolve_morale(b,0)
 assert(b.flee)
 print("COMMAND OK")
 quit()

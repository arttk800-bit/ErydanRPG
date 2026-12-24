extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var p=s.parties
 var o=s.options
 assert(p.roster.size()==6 and s.rate==0.)
 o.pick(1)
 o.toggle_group()
 o.pick(2)
 o.dismiss()
 o.open_army()
 assert(o.chosen.size()==2)
 o.issue("Следом")
 o.pick(0)
 assert(p.bands[1].target==0 and p.bands[2].order=="Следом")
 o.all_units()
 o.line_start=Vector2(420,464)
 o.line_end=Vector2(442,464)
 o.finish_line()
 assert(p.bands[2].width>0)
 var totals=[]
 for visible in [false,true]:
  p.reset(2,1,42)
  var a=p.bands[0]
  var b=p.bands[1]
  assert(p.command(a,"Атака",Vector2.ZERO,2))
  assert(p.command(b,"Атака",Vector2.ZERO,2))
  var both=false
  for i in 200:
   p.advance(.15,s.focus,61. if visible else 700.)
   if a.fighting and p.clock-b.volley<1.5 and a.hits>0 and b.hits>0:
    both=true
    break
  print("joint ",p.clock," hits ",a.hits," ",b.hits," vs ",p.raiders[0].size)
  assert(both)
  var pos=b.center
  var dest=b.home
  assert(p.command(b,"Отход",dest))
  var shots=b.shots
  for i in 23:
   p.advance(.15,s.focus,61. if visible else 700.)
   if not b.retreat:break
   assert(b.shots==shots)
  print("retreat ",pos," -> ",b.center," goal ",dest)
  assert(b.center.distance_to(dest)<pos.distance_to(dest))
  totals.append(p.roster.map(func(group):return [group.size,group.hits,group.center]))
 assert(totals[0]==totals[1])
 print("TACTICS OK")
 quit()

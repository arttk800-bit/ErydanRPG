extends SceneTree
func _initialize():call_deferred("go")
func go():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var p=s.parties
 var results={}
 for style in [1,2,3,4]:
  p.reset(1,1,96)
  p.bands[0].style=style
  for i in 200:
   p.simulate()
   if p.outcome!="":break
  var record=p.roster.map(func(b):return b.size)
  print(style," survivors at 30s ",record)
  results[str(record)]=true
 assert(results.size()>1)
 p.reset(3,3,100)
 for i in 1200:
  p.simulate()
  if p.outcome!="":break
 print(p.outcome," ",p.clock," ",p.roster.map(func(b):return [b.size,b.hits,b.active]))
 assert(p.outcome!="")
 print("ARMIES OK")
 quit()

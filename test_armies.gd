extends SceneTree
func _initialize():call_deferred("go")
func go():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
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
 assert(p.bands[1].shots>0 and p.raiders[1].shots>0 and p.raiders[2].charges>0)
 for team in [p.bands,p.raiders]:
  var slain=0
  var losses=0
  for b in team:
   assert(b.dead+b.size==b.initial)
   var individual=0
   for f in b.personnel:individual+=f.kills
   assert(individual==b.kills)
   slain+=individual
  for enemy in (p.raiders if team[0].id else p.bands):losses+=enemy.dead
  assert(slain==losses)
 print("arrows ",p.bands[1].shots," charges ",p.raiders[2].charges," successions ",p.reports.size())
 print("ARMIES OK")
 quit()

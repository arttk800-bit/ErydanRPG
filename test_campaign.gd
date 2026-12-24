extends SceneTree
func _initialize():call_deferred("go")
func go():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 var c=s.campaign
 var p=s.parties
 var o=s.options
 assert(not c.at_war and c.agents.size()==11 and c.hostile(0,1) and not c.hostile(0,2))
 assert(c.seen(c.hero,c.agents[4]) and not c.seen(c.hero,c.agents[8]))
 o.staff_open()
 assert(c.pop.visible)
 c.council(-2)
 c.purchase(0)
 assert(c.rations==120 and c.coins==168)
 c.council(4)
 c.track(4,true)
 o.speed(2)
 for j in 290:
  c.advance(.1)
  if c.at_war:break
 assert(c.at_war and c.ambushed and not c.hud.visible and s.rate==0.)
 print("ambush ",c.timer," ",p.roster.map(func(b):return [b.kind,b.size,b.morale]))
 assert(p.raiders[0].feet[0].hp==2 and p.raiders[2].feet[0].hp==3)
 for b in p.bands:p.command(b,"Авто")
 for i in 1500:
  p.simulate()
  if p.outcome!="":break
 print(p.outcome," ",p.clock," ",p.roster.map(func(b):return [b.size,b.center]))
 assert(p.outcome!="")
 var n=p.bands[0].size
 c.leave()
 assert(not c.at_war and c.hero.units[0]==n and c.hud.visible)
 if c.escort>=0:
  o.speed(2)
  for i in 300:
   c.advance(.1)
   if c.escort<0 or c.at_war:break
  print("escort ",c.escort," ",c.news.slice(0,4))
  assert(c.escort<0 and c.stock[3]>=135)
 assert(not c.at_war)
 c.council()
 c.diplomacy(1)
 assert(not c.hostile(0,1))
 c.diplomacy(2)
 assert(c.hostile(0,2))
 c.close()
 c.hero.pos=c.POS[4]
 for u in c.agents:
  if u!=c.hero:u.rest=100.
 for i in 150:c.occupation()
 assert(c.owners[4]==0)
 var speed=c.pace(c.hero)
 c.coins=0
 c.rations=0
 for i in 620:c.step()
 assert(c.debt>0 and c.hunger>1 and c.pace(c.hero)<speed)
 c.coins=200
 c.council(-2)
 c.repay()
 c.restore(true)
 c.restore(false)
 c.close()
 assert(c.debt==0)
 c.begin(c.agents[2])
 assert(p.bands[0].size==c.hero.units[0])
 print("CAMPAIGN OK")
 quit()

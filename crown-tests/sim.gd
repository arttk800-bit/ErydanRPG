extends SceneTree
const World=preload("res://realm.gd")
var bad=[]
var g=World.new()
func check(ok,msg):
 if not ok:bad.append(msg)
func new_game():
 g.fresh()
 g.rng.seed=820
func run_days(n):
 for i in range(roundi(n*30)):g.tick(1.0/30)
func _initialize():
 new_game()
 check(g.order(0,5,1)==false,"bypassed front")
 check(g.order(0,7,1),"legal order")
 check(g.order(2,2,1),"counter")
 run_days(1.6)
 check(g.s.armies[0].n<58 and g.s.armies[2].n<43,"field battle")
 new_game()
 g.s.armies[0].n=110
 g.order(0,7,1)
 run_days(3.2)
 check(g.s.towns[7].side==0 and g.s.towns[7].guard==8,"capture")
 new_game()
 g.s.armies[1].n=100
 g.order(1,9,2)
 run_days(3.4)
 check(g.s.towns[9].burn>0 and g.s.towns[9].side==1 and g.s.towns[9].cache<10,"raid")
 new_game()
 for i in 12:
  g.s.towns[7].spy=0
  g.steal(7)
  if g.s.stocks[0][2]>37:break
 check(g.s.stocks[0][2]>37 and not g.steal(7),"steal")
 new_game()
 check(g.caravan(0,3,1,10,true),"purchase")
 check(g.s.stocks[0][1]==60,"no instant delivery")
 g.commerce(25)
 check(g.s.stocks[0][1]==70,"arrival")
 g.s.armies[1].task=3
 g.caravan(1,8,2,10,false)
 for i in 120:g.commerce(.1)
 check(g.s.stocks[0][2]==47,"interception")
 new_game()
 g.caravan(0,0,1,10,false)
 g.commerce(25)
 check(g.s.money[0]>430,"sale")
 new_game()
 g.order(1,9,1)
 run_days(.6)
 g.recall(1)
 run_days(.9)
 check(g.s.armies[1].loc==4 and g.s.armies[1].road.is_empty(),"return")
 for seed_id in 25:
  new_game()
  g.rng.seed=seed_id
  run_days(130)
  for u in g.s.armies:
   check(u.n>=0 and u.n<=120,"size")
  for i in 2:
   check(g.s.stocks[i].min()>=0 and g.s.money[i]>=0,"resources")
 print("SIM ",bad)
 quit(0 if bad.is_empty() else 1)

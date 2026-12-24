extends RefCounted

const DIM=Vector2(1942,809)
const NAMES=["Велиград","Липки","Дозор","Каменка","Мельник","Арден","Рудник","Кряж","Вереск","Сосны"]
const POS=[Vector2(260,392),Vector2(453,171),Vector2(746,260),Vector2(439,574),Vector2(723,565),Vector2(1605,375),Vector2(1431,209),Vector2(1179,215),Vector2(1450,555),Vector2(1171,574)]
const GOODS=["Зерно","Лес","Железо"]
const KIND=["Столица","Деревня","Крепость","Город","Деревня"]
const LANDS=["Велия","Норд"]
const EDGES=[[0,1],[0,3],[1,2],[3,4],[2,4],[2,7],[4,9],[7,6],[9,8],[6,5],[8,5],[7,9],[6,8]]
const TROOPS=["Соколы","Волки","Вороны","Копья"]
const YIELD=[0,1,2,2,0,1,2,2,0,1]
const RATE=[6,6,3,6,9,5,7,3,9,7]
const TYPES=["Марш","Захват","Набег","Засада","Охрана"]
var s={}
var important=false
var paths={}
var rng=RandomNumberGenerator.new()

func _init():
 for i in 10:
  for j in 10:
   paths[i*10+j]=route(i,j)

func fresh():
 rng.randomize()
 s={"day":1,"time":0.0,"tax":1,"money":[430,420],"stocks":[[136,60,37],[128,56,35]],"towns":[],"armies":[],"cars":[],"news":[],"end":-1,"seed":rng.state}
 for i in 10:
  var pop=[820,205,172,510,260][i%5]
  s.towns.append({"side":int(i>=5),"people":pop,"guard":[39,11,26,20,12][i%5],"loyal":80,"burn":0,"spy":0,"cache":24,"level":0})
 for i in 4:
  var loc=[2,4,7,9][i]
  s.armies.append({"id":i,"side":int(i>=2),"n":[58,38,43,29][i],"loc":loc,"goal":loc,"task":3 if i==2 else 4,"road":[],"distance":0.0,"busy":0.0})
 news("Выбери отряд, затем поселение для приказа.")
 important=false

func news(msg,urgent=false):
 s.news.push_front("День %d   ·   "%s.day+msg)
 if s.news.size()>45:s.news.pop_back()
 if urgent:important=true

func route(a,b,side=-1):
 if a==b:return [a]
 var dist=[]
 var prev={}
 var left=[]
 for i in 10:
  left.append(i)
  dist.append(1e8)
 dist[a]=0
 while left.size():
  var k=left[0]
  for i in left:
   if dist[i]<dist[k]:k=i
  left.erase(k)
  if k==b:break
  for e in EDGES:
   if not e.has(k):continue
   var j=e[1] if e[0]==k else e[0]
   if side!=-1 and j!=b and s.towns[j].side!=side:continue
   var length=dist[k]+POS[k].distance_to(POS[j])
   if length<dist[j]:
    dist[j]=length
    prev[j]=k
 if not prev.has(b):return []
 var steps=[b]
 while steps[0]!=a:steps.push_front(prev[steps[0]])
 return steps

func road(a,b,side=-1):
 var pts=[]
 var path=paths[a*10+b] if side<0 else route(a,b,side)
 for n in path.size():
  var k=path[n]
  if n>0:
   var p=path[n-1]
   var link=mini(p,k)*10+maxi(p,k)
   var extra={27:[Vector2(903,225),Vector2(1032,220)],49:[Vector2(841,577),Vector2(1027,573)],1:[Vector2(166,272),Vector2(324,168)],3:[Vector2(179,431),Vector2(307,519)],56:[Vector2(1475,282)],58:[Vector2(1525,464)],24:[Vector2(634,381)],79:[Vector2(1328,342)]}.get(link,[]).duplicate()
   if p>k:extra.reverse()
   pts.append_array(extra)
  pts.append(POS[k])
 return pts

func length(pts):
 var total=0.0
 for i in range(1,pts.size()):total+=pts[i-1].distance_to(pts[i])
 return total

func point(u):
 if u.road.is_empty():return POS[u.loc]
 var left=u.distance
 for i in range(1,u.road.size()):
  var span=u.road[i-1].distance_to(u.road[i])
  if left<=span:return u.road[i-1].lerp(u.road[i],left/span)
  left-=span
 return u.road.back()

func order(id,dest,task):
 var u=s.armies[id]
 if u.n<=0 or u.busy>0 or not u.road.is_empty():return false
 if (task==0)!=(s.towns[dest].side==u.side) or dest==u.loc:return false
 var path=road(u.loc,dest,u.side)
 if path.is_empty():return false
 u.task=task
 u.goal=dest
 u.road=path
 u.distance=0.0
 news(TROOPS[id]+"  •  "+TYPES[task]+" → "+NAMES[dest])
 return true

func recall(id):
 var u=s.armies[id]
 if u.road.is_empty() or u.goal==u.loc:return
 var p=point(u)
 var traveled=[u.road[0]]
 var left=u.distance
 for i in range(1,u.road.size()):
  left-=u.road[i-1].distance_to(u.road[i])
  if left<0:break
  traveled.append(u.road[i])
 traveled.append(p)
 traveled.reverse()
 u.road=traveled
 u.distance=0.0
 u.goal=u.loc
 u.task=0
 news(TROOPS[id]+" возвращаются в "+NAMES[u.loc])

func home(side):
 for i in 10:
  if s.towns[i].side==side and i%5==0:return i
 for i in 10:
  if s.towns[i].side==side:return i
 return -1

func upkeep(side):
 var people=0
 var soldiers=0
 for t in s.towns:
  if t.side==side:
   people+=t.people
   soldiers+=t.guard
 for u in s.armies:
  if u.side==side:soldiers+=u.n
 var tax=s.tax if side==0 else 1
 return [int(people*(.008+.004*tax)),ceili(soldiers*.073),ceili(soldiers*.037)]

func daily():
 s.day+=1
 for side in 2:
  var due=upkeep(side)
  var tax=s.tax if side==0 else 1
  var balance=s.money[side]+due[0]-due[1]
  var stock=s.stocks[side]
  for i in 10:
   var t=s.towns[i]
   if t.side!=side:continue
   t.spy=maxi(0,t.spy-1)
   t.burn=maxi(0,t.burn-1)
   if t.burn>0:continue
   var amount=RATE[i]+t.level*2
   stock[YIELD[i]]+=int(amount*(.5 if t.loyal<35 else 1))
   t.cache=mini(36,t.cache+2)
   t.loyal=clampi(t.loyal+[3,1,-2][tax],0,100)
   if t.loyal<30:balance-=3
   if t.loyal==0 and t.guard>0:t.guard-=1
  s.money[side]=maxi(0,balance)
  stock[0]-=due[2]
  if stock[0]<0 or balance<0:
   stock[0]=maxi(0,stock[0])
   for u in s.armies:
    if u.side==side:u.n=maxi(0,u.n-2)
   if side==0:news("Не хватает припасов или жалованья. Идёт дезертирство.",true)
 if s.day%5==0 and home(1)>=0:
  var origin=home(1)
  for i in 10:
   if s.towns[i].side==1 and i%5==3:origin=i
  if s.stocks[1][1]>=12:
   caravan(1,origin,1,12,false)
 if s.day%4==0:enemy()

func enemy():
 for id in [2,3]:
  var u=s.armies[id]
  if u.busy>0 or u.road.size():continue
  if u.n<43:recruit(id)
  if id==2 and s.day<15:continue
  if u.n<20 or s.day<8:continue
  var target=-1
  var score=1e6
  for i in 10:
   if s.towns[i].side!=0:continue
   var path=road(u.loc,i,1)
   if path.is_empty():continue
   var cost=length(path)*.07+defense(i)*.45
   if cost<score:
    score=cost
    target=i
  if target!=-1:
   order(id,target,1 if u.n>=defense(target)*.92 else 2)
   important=true
   break

func recruit(id):
 var u=s.armies[id]
 var side=u.side
 var i=home(side) if u.n<=0 else u.loc
 if i<0 or u.road.size() or u.busy>0 or u.n>110:return false
 var t=s.towns[i]
 if t.side!=side or t.people<60 or s.money[side]<56 or s.stocks[side][2]<6:return false
 s.money[side]-=56
 s.stocks[side][2]-=6
 t.people-=10
 u.loc=i
 u.goal=i
 u.n+=10
 if side==0:news(TROOPS[id]+" получили 10 новобранцев.")
 return true

func improve(i):
 var t=s.towns[i]
 if t.side!=0 or t.level>=3 or s.money[0]<75 or s.stocks[0][1]<18:return false
 s.money[0]-=75
 s.stocks[0][1]-=18
 t.level+=1
 t.guard+=6
 news(NAMES[i]+" укреплён. Гарнизон +6, производство +2.")
 return true

func defense(i):
 var n=s.towns[i].guard
 for u in s.armies:
  if u.loc==i and u.side==s.towns[i].side and u.road.is_empty():n+=u.n
 return n

func plunder(i,side,amount):
 var t=s.towns[i]
 var qty=mini(t.cache,amount)
 t.cache-=qty
 s.stocks[side][YIELD[i]]+=qty
 return "%s +%d"%[GOODS[YIELD[i]],qty]

func steal(i):
 var t=s.towns[i]
 if t.side==0 or t.cache==0 or t.spy>0 or s.money[0]<18:return false
 s.money[0]-=18
 t.spy=6
 if rng.randi_range(1,100)<=odds(i):
  news("Лазутчики • "+NAMES[i]+" • "+plunder(i,0,18))
 else:
  t.guard+=3
  news("Кража сорвалась. "+NAMES[i]+" усиливает охрану.")
 return true

func odds(i):return clampi(91-int(defense(i)*.61),22,90)

func price(i,g):
 var local=YIELD[i]
 return [3,5,8][g]+(0 if local==g else 2)+(s.day/4+i+g)%3

func caravan(side,i,g,n,buy):
 if s.towns[i].side!=side or s.towns[i].burn>0 or n<=0:return false
 if home(1-side)==-1:return false
 var cost=n*(price(i,g)+(2 if buy else 0))
 if buy:
  if s.money[side]<cost:return false
  s.money[side]-=cost
 else:
  if s.stocks[side][g]<n:return false
  s.stocks[side][g]-=n
 var gate=5 if side==0 else 0
 if s.towns[gate].side==side:gate=home(1-side)
 if gate==-1:return false
 var path=road(i,gate)
 if buy:path.reverse()
 s.cars.append({"road":path,"distance":0.0,"side":side,"loc":i,"g":g,"n":n,"cash":cost,"buy":buy})
 if side==0:news("Караван в пути • "+GOODS[g]+" × "+str(n))
 return true

func commerce(dt):
 for i in range(s.cars.size()-1,-1,-1):
  var c=s.cars[i]
  c.distance+=dt*127
  var lost=false
  for u in s.armies:
   if u.side==c.side or u.n<8 or point(u).distance_to(point(c))>84:continue
   # Neutral merchants have safe conduct at their destination market.
   if point(u).distance_to(c.road[0])>90 and point(u).distance_to(c.road[-1])>90:
    if not u.road.is_empty() or u.task!=3:continue
    s.stocks[u.side][c.g]+=c.n
    news(TROOPS[u.id]+" перехватили обоз • "+GOODS[c.g]+" × "+str(c.n),true)
    lost=true
    break
  if not lost and c.distance<length(c.road):continue
  if not lost:
   if c.buy:
    var owner=s.towns[c.loc].side
    s.stocks[owner][c.g]+=c.n
    if c.side==0:news(("Доставлено • " if owner==0 else "Склад захвачен. Груз потерян • ")+GOODS[c.g]+" × "+str(c.n),true)
   else:
    s.money[c.side]+=c.cash
    if c.side==0:news("Караван продал товар • +%d монет"%c.cash,true)
  s.cars.remove_at(i)

func arrive(u):
 var dest=u.goal
 var t=s.towns[dest]
 var side=u.side
 u.road=[]
 u.distance=0.0
 if t.side==side:
  u.loc=dest
  u.task=4
  news(TROOPS[u.id]+" на страже • "+NAMES[dest],side==0)
  return
 var defenders=[]
 for d in s.armies:
  if d.side!=side and d.loc==dest and d.road.is_empty() and d.n>0:defenders.append(d)
 if u.task==0:
  var safe=home(side)
  if safe>=0:
   u.loc=safe
   u.goal=safe
   u.road=road(dest,safe)
   news(TROOPS[u.id]+" меняют маршрут после потери "+NAMES[dest],true)
  return
 var strength=defense(dest)
 var raid=u.task==2
 var win=u.n*rng.randf_range(.89,1.14)>strength*(.59 if raid else 1.0)
 var loss=mini(u.n,ceili(strength*((.15 if win else .34) if raid else (.37 if win else .64))))
 u.n-=loss
 var line=TROOPS[u.id]+" • "+NAMES[dest]+" • "
 if win and not raid and u.task==1:
  t.side=side
  t.loyal=29
  t.guard=mini(8,maxi(0,u.n-1))
  u.n-=t.guard
  u.loc=dest
  for d in defenders:
   d.n=int(d.n*.39)
   d.loc=maxi(0,home(d.side))
   d.goal=d.loc
  line+="захват • "+plunder(dest,side,10)
 elif win and raid:
  t.burn=5
  t.loyal=maxi(0,t.loyal-12)
  line+="набег • "+plunder(dest,side,32)
  var money=mini(42,s.money[1-side])
  s.money[side]+=money
  s.money[1-side]-=money
  line+=" • +%d монет"%money
 else:
  t.guard=int(t.guard*.73)
  for d in defenders:d.n=int(d.n*.84)
  line+="отступление"
 u.task=4
 u.busy=1.5
 if u.loc!=dest:
  if s.towns[u.loc].side!=side:u.loc=maxi(0,home(side))
  u.road=road(dest,u.loc)
  u.goal=u.loc
  u.task=0
  u.busy=0
 news(line+" • потери %d"%loss,true)
 for player in 2:
  if home(player)<0:s.end=1-player

func tick(dt):
 if s.end>=0:return
 s.time+=dt
 if s.time>=1:
  s.time-=1
  daily()
 for u in s.armies:
  u.busy=maxf(0,u.busy-dt)
  if u.n<=0:
   u.road=[]
   u.busy=0
   continue
  if u.road.is_empty() or u.busy>0:continue
  if u.loc!=u.goal and s.towns[u.loc].side==u.side:
   for j in 10:
    if j==u.goal or s.towns[j].side==u.side or not POS[j] in u.road:continue
    if point(u).distance_to(POS[j])<=65:
     recall(u.id)
     news(TROOPS[u.id]+" • дорогу перекрыли у "+NAMES[j],true)
     break
  u.distance+=dt*155
  if u.distance>=length(u.road):arrive(u)
  if s.end>=0:return
 encounters()
 commerce(dt)


func encounters():
 # Retreating columns have already taken their losses and cannot fight again on the way home.
 for i in [0,1]:
  var a=s.armies[i]
  for j in [2,3]:
   var b=s.armies[j]
   if a.n<=0 or b.n<=0 or a.busy>0 or b.busy>0:continue
   if a.road.is_empty() or b.road.is_empty() or a.loc==a.goal or b.loc==b.goal:continue
   if point(a).distance_to(point(b))>49:continue
   var winner=a if a.n*rng.randf_range(.85,1.15)>=b.n else b
   var loser=b if winner==a else a
   var cost=mini(winner.n-1,ceili(loser.n*.32))
   winner.n-=cost
   loser.n=int(loser.n*.43)
   recall(loser.id)
   winner.busy=.45
   if loser.n==0:loser.road=[]
   news("Бой на тракте • "+TROOPS[winner.id]+" отбили атаку • потери "+str(cost),true)

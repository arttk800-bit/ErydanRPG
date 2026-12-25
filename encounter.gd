extends RefCounted
const JOBS=["Воин","Лучник","Маг","Плут"]
const KITS=[["Сечение","Таран","Защита","Перевязка"],["Выстрел","Веер","Капкан","Перевязка"],["Огнешар","Лёд","Лечение","Барьер"],["Кинжал","Рывок","Яд","Перевязка"]]
# Range, radius, cost, recovery, windup, magic, targeting, hint
const SKILLS={
 "Сечение":[2.,1.9,24,2.4,.42,false,"area","Круговой удар вокруг героя"],
 "Таран":[5.,1.,26,4.,.23,false,"dash","Рывок со щитом и оглушение"],
 "Защита":[0.,0.,18,7.,.1,false,"self","Снижает урон на 70% на 4 с"],
 "Перевязка":[2.4,0.,28,7.,1.15,false,"heal","Восстанавливает 35 здоровья, поднимает раненого"],
 "Выстрел":[14.,0.,16,1.8,.56,false,"shot","Тяжёлая стрела по прямой"],
 "Веер":[10.,0.,28,4.,.55,false,"shot","Три стрелы с разлётом"],
 "Капкан":[6.,1.25,22,6.,.38,false,"zone","Сработает под ногами первого вошедшего"],
 "Огнешар":[12.,2.55,26,3.8,.77,true,"shot","Взрыв и горящая земля на 4 с"],
 "Лёд":[10.,2.,19,3.,.46,true,"zone","Урон и замедление на 4 с"],
 "Лечение":[11.,0.,17,2.3,.52,true,"heal","Любая живая цель, включая себя и упавших"],
 "Барьер":[0.,0.,20,8.,.14,true,"self","Поглощает 45 урона на 6 с"],
 "Кинжал":[8.,0.,13,1.5,.18,false,"shot","Бросок в выбранном направлении"],
 "Рывок":[5.3,0.,18,2.7,.1,false,"dash","Быстрое перемещение до препятствия"],
 "Яд":[6.,1.7,25,5.,.4,false,"zone","Ядовитая область на 5 с"]}
const START=Vector2(434,455)
const DT=.05
var nav
var land
var people=[]
var hero
var shots=[]
var areas=[]
var fx=[]
var notes=[]
var time=0.
var reserve=0.
var mana=100.
var stam=100.
var cooldown={}
var cast={}
var order="Рядом"
var stance="Оборона"
var stick=Vector2.ZERO
var targeting=2
var manual=-1
var chase=true
var stopped=false
var executions=0
var mutiny=false
var result=""
var resolve_at=0.
const SLOTS=[Vector2(1,-1),Vector2(1,1),Vector2(.1,-1.7),Vector2(.1,1.7),Vector2(1.9,-1.15),Vector2(1.9,1.15)]
var post=START
var patron_angry=false

var aided=0
var patrol_entered=false
var weather_wet=0.
var buildings=[Vector2(438,451),Vector2(441,452),Vector2(444,451),Vector2(442,458),Vector2(438,459)]

var ended=false
func _init(pathfinder,terrain):
 nav=pathfinder
 land=terrain
func note(msg):
 notes.push_front([msg,time])
 if notes.size()>12:notes.pop_back()
func free_spot(pt):
 if nav.dry(pt):return pt
 for i in range(1,151):
  var q=pt+Vector2.from_angle(i*2.4)*sqrt(i)*.27
  if nav.dry(q):return q
 return pt
func spawn(title,side,job,pt,hp):
 var a={"id":people.size(),"title":title,"side":side,"job":job,"pos":free_spot(pt),"face":Vector2.LEFT,"hp":float(hp),"maxhp":float(hp),"state":0,"ready":.25,"hit":-2.,"swing":-2.,"walk":0.,"moving":false,"path":PackedVector2Array(),"foe":-1,"guard":0.,"ward":0.,"shield":0.,"stun":0.,"slow":0.,"think":0.,"dash":Vector2.ZERO,"rushing":false,"ram":false,"until":0.,"repath":0.,"going":false,"hold":pt,"kills":0}
 people.append(a)
 return a
func start(job):
 hero=spawn("Герой",0,job,START,[134,100,92,104][job])
 spawn("Бран",0,0,START+Vector2(1,-1),105)
 spawn("Ида",0,1,START+Vector2(1,1),78)
 for i in 5:
  spawn(["Клык","Рыжий","Крот","Шрам","Ворон"][i],1,1 if i==3 else 3,Vector2(427-i*.85,454.5+(i%2)*1.25),[65,71,68,54,76][i])
 for i in 8:
  var a=spawn("Дозор %d"%(i+1),2,1 if i%4==3 else 0,Vector2(447+i*.76,455.+(i%2)*.7),74)
  a.face=Vector2.LEFT
  a.going=true
 for i in range(2,6):
  spawn(["Ян","Мира","Рик","Веста"][i-2],0,1 if i>=4 else 0,START+SLOTS[i],82)
 for i in 12:
  spawn("Налётчик %d"%(i+1),1,1 if i%5==4 else 3,Vector2(426.9-(i%6)*.8,453.6+floori(i/6.)*3.1),62)
 for i in 8:
  var scout=spawn("Дозор %d"%(i+9),2,1 if i%3==2 else 0,Vector2(447.+(i%4)*.79,454.+floori(i/4.)*2.6),74)
  scout.going=true
 var slot=0
 for a in people:
  if a.side==0 and a!=hero:
   a.slot=SLOTS[slot]
   slot+=1
 note("У переправы разбойники. С востока идёт дозор.")
func path(a,q):
 var dest=free_spot(q)
 var road=nav.plan(a.pos,dest,2400)
 if road.is_empty():return false
 road.remove_at(0)
 a.path=road
 return true
func move_hero(pt):
 if not available() or not path(hero,pt):
  note("Нет пути")
  return false
 cast.clear()
 hero.foe=-1
 manual=-1
 stopped=false
 hero.going=true
 return true
func available():return hero!=null and hero.state==0 and not hero.rushing and not ended
func target_hero(a):
 if not available() or a==hero or a.state!=0:return
 cancel()
 manual=a.id
 stopped=false
 hero.foe=a.id
 hero.going=false
 hero.path.clear()
 hero.think=0.
func cancel():
 cast.clear()
 if hero!=null:hero.path.clear()
func stop():
 stopped=true
 manual=-1
 stick=Vector2.ZERO
 cancel()
 hero.going=false
 hero.foe=-1
func command(value):
 if not available():return
 order=value
 post=hero.pos
 for a in people:
  if a.side==0 and a!=hero:
   a.foe=-1
   a.path.clear()
   a.think=0.
   a.hold=a.pos
 note("Спутники  ·  "+value)
func enemy(a,b):
 if a.side==b.side:return false
 return a.side==1 or b.side==1 or patron_angry
func hurt(src,b,amt,auto_arrow=false):
 if b.state==2:return
 if auto_arrow and src.side==0 and b.side==2 and not patron_angry:
  note("Своя стрела задела дозорного")
 elif src.side==0 and b.side==2 and not patron_angry:
  patron_angry=true
  note("Дозор атакован и теперь враждебен")
 if b.guard>time:amt*=.30
 if b.ward>time and b.shield>0.:
  var absorbed=minf(b.shield,amt)
  b.shield-=absorbed
  amt-=absorbed
 if amt<=0.:return
 b.hit=time
 if b.state==1:
  b.state=2
  src.kills+=1
  note(src.title+" добивает бойца «"+b.title+"»")
  if src==hero:
   executions+=1
   if b.side==0:
    mutiny=true
    stance="Не атаковать"
    command("Отход")
    note("Свои отказываются сражаться после добивания союзника")
  if b==hero:
   ended=true
   result="Герой погиб"
  return
 b.hp=maxf(0.,b.hp-amt)
 if b.hp<=0.:
  b.state=1
  b.shield=0.
  b.guard=0.
  b.ward=0.
  b.path.clear()
  b.rushing=false
  b.foe=-1
  if b==hero:cancel()
  note(b.title+" без сознания")
func heal(a,amount):
 if a.state==2:return
 var gain=minf(amount,a.maxhp-a.hp)
 a.hp+=gain
 a.state=0
 a.think=0.
 if a.side==2 and gain>0.:aided+=1
 effect(a.pos,.69,"76ffae",.55)
 note(a.title+"  +%d ОЗ"%ceili(gain))
func effect(pt,r,c,t):
 fx.append({"pos":pt,"r":r,"color":c,"end":time+t,"life":t})
func check(key,pt,id):
 if not available():return "Герой недоступен"
 if not cast.is_empty() or time<hero.stun:return "Действие уже выполняется"
 var spec=SKILLS[key]
 if cooldown.get(key,0.)>time:return "Приём восстанавливается"
 if (mana if spec[5] else stam)<spec[2]:return "Не хватает сил"
 if spec[6]=="heal":
  if id<0 or id>=people.size() or people[id].state==2:return "Выбери живого персонажа"
  pt=people[id].pos
 if spec[6] not in ["self","area"] and hero.pos.distance_to(pt)>spec[0]+.02:return "Вне дальности"
 if spec[6]=="dash" and not nav.clear_segment(hero.pos,pt):return "Путь перекрыт"
 return ""
func request(key,pt,id=-1):
 if hero==null or key not in KITS[hero.job]:return false
 var msg=check(key,pt,id)
 if msg!="":
  note(msg)
  return false
 var spec=SKILLS[key]
 if spec[6]=="heal":
  pt=people[id].pos
  hero.foe=-1
  manual=-1
 if spec[6] in ["area","self"]:pt=hero.pos
 hero.path.clear()
 hero.going=false
 if pt!=hero.pos:hero.face=hero.pos.direction_to(pt)
 cast={"key":key,"end":time+spec[4],"pos":pt,"id":id}
 return true
func apply_cast():
 var k=cast.key
 var spec=SKILLS[k]
 var pt=cast.pos
 var id=cast.id
 cast.clear()
 var msg=check(k,pt,id)
 if msg!="":
  note(msg)
  return
 if spec[5]:mana-=spec[2]
 else:stam-=spec[2]
 cooldown[k]=time+spec[3]
 hero.ready=time+.47
 hero.swing=time
 match k:
  "Барьер":
   hero.shield=45.
   hero.ward=time+6.
  "Защита":hero.guard=time+4.
  "Лечение","Перевязка":heal(people[id],44. if k=="Лечение" else 35.)
  "Сечение","Лёд":
   blast(hero,pt,spec[1],31. if k=="Сечение" else 16.,k)
  "Капкан","Яд":zone(hero,k,pt,spec[1],12. if k=="Капкан" else 5.)
  "Рывок","Таран":
   hero.rushing=true
   hero.dash=pt
   hero.ram=k=="Таран"
   hero.foe=-1
  "Веер":
   for i in [-1,0,1]:launch(hero,k,hero.pos+hero.face.rotated(i*.22)*10.,21.)
  _:launch(hero,k,pt,{"Огнешар":35.,"Выстрел":39.,"Кинжал":26.}[k])
func blast(src,pt,r,amount,k):
 for b in people:
  if b.state==2 or pt.distance_to(b.pos)>r:continue
  if b==src and k in ["Сечение","Таран"]:continue
  hurt(src,b,amount)
  if k=="Лёд":b.slow=time+4.
  if k=="Таран" or k=="Капкан":b.stun=time+1.6
 effect(pt,r,"f78333" if k=="Огнешар" else ("87daff" if k=="Лёд" else "ffc980"),.53)
 if k=="Огнешар":zone(src,k,pt,r*.77,4.-weather_wet*2.)
func zone(src,k,pt,r,duration):
 areas.append({"src":src,"key":k,"pos":pt,"r":r,"end":time+duration,"tick":time+.35})
func missile(src,k,pt,amount):
 var dist=src.pos.distance_to(pt)
 var hot=k=="Огнешар"
 return {"src":src,"key":k,"pos":src.pos,"from":src.pos,"to":pt,"dir":src.pos.direction_to(pt),"remain":dist,"dist":maxf(.001,dist),"damage":amount,"speed":9. if hot else 14.,"lift":0. if k=="Кинжал" else minf(dist*(.42 if hot else .31),4.),"base":maxf(0.,land.height(src.pos))+.84,"finish":maxf(0.,land.height(pt))+(.14 if hot else .58)}
func launch(src,k,pt,amount):
 shots.append(missile(src,k,pt,amount))
func altitude(s,pt):
 var t=clampf(s.from.distance_to(pt)/s.dist,0.,1.)
 return lerpf(s.base,s.finish,t)+s.lift*4.*t*(1.-t)
func collision(s,pt):
 var above=altitude(s,pt)-maxf(0.,land.height(pt))
 if above<=.01:return -2
 for house in buildings:
  if absf(pt.x-house.x)<1.22 and absf(pt.y-house.y)<1. and above<2.5:return -2
 if nav.kind(pt)==0 and above<1.15:return -2
 if s.key=="Огнешар" or (s.key!="Кинжал" and pt.distance_squared_to(s.to)>.25):return -1
 for b in people:
  if b!=s.src and (not b.state or (b.state==1 and s.key!="Стрела")) and b.pos.distance_squared_to(pt)<.13:return b.id
 return -1
func forecast(pt,key="Огнешар"):
 var ray=missile(hero,key,pt,0.)
 for i in range(1,ceili(ray.dist/.075)+1):
  var q=hero.pos.move_toward(pt,i*.075)
  if collision(ray,q)!=-1:return q
 return pt
func fly():
 for i in range(shots.size()-1,-1,-1):
  var s=shots[i]
  var travel=minf(s.remain,DT*s.speed)
  var hit=-1
  while travel>.0001:
   var step=minf(.075,travel)
   s.pos+=s.dir*step
   s.remain-=step
   travel-=step
   hit=collision(s,s.pos)
   if hit!=-1:break
  if hit==-1 and s.remain>.0001:continue
  if s.key=="Огнешар":blast(s.src,s.pos,2.55,s.damage,s.key)
  elif hit>=0:hurt(s.src,people[hit],s.damage,s.key=="Стрела")
  else:effect(s.pos,.21,"eab977",.19)
  shots.remove_at(i)
 for z in areas:
  if time<z.tick:continue
  z.tick=time+.55
  for b in people:
   if b.state==2 or b.pos.distance_to(z.pos)>z.r:continue
   if z.key=="Капкан":
    blast(z.src,z.pos,z.r,24.,z.key)
    z.end=0.
    break
   hurt(z.src,b,4. if z.key=="Огнешар" else 5.)
 areas=areas.filter(func(a):return a.end>time)
 fx=fx.filter(func(a):return a.end>time)
func ranged(a):return a.job in [1,2]
func closest(a,r):
 var choice=-1
 for b in people:
  if b.state or not enemy(a,b):continue
  var dist=a.pos.distance_to(b.pos)
  if dist<r:
   r=dist
   choice=b.id
 return choice
func think(a):
 a.think=time+.32+.02*(a.id%4)
 if a==hero:
  if a.going or stopped:return
  if manual>=0 and people[manual].state:manual=-1
  if targeting==1:manual=-1
  a.foe=manual
  if a.foe<0:
   a.path.clear()
   if targeting!=0:a.foe=closest(a,8.5 if ranged(a) else 1.28)
   return
 else:
  var aggro=10.
  if a.side==0:
   aggro=14. if stance=="Агрессия" or order=="В атаку" else 5.
   if stance=="Не атаковать" or order=="Отход" or mutiny:aggro=0.
  var previous=a.foe
  a.foe=closest(a,aggro)
  if previous!=-1 and a.foe<0:a.path.clear()
  if a.side==0 and aggro>0. and order=="В атаку" and hero.foe>=0 and people[hero.foe].state==0:a.foe=hero.foe
 if a.foe>=0 and people[a.foe].state!=0:
  a.foe=-1
  a.path.clear()
 if a==hero and a.going:return
 if a.foe>=0:
  var b=people[a.foe]
  var dist=a.pos.distance_to(b.pos)
  var reach=8.5 if ranged(a) else 1.22
  var hold=(a.side==0 and a!=hero and order=="Стоять") or (a==hero and not chase)
  if a.side==2 and not patrol_entered:
   patrol_entered=true
   note("Дозор вступил в бой")
  if dist>reach or not nav.clear_segment(a.pos,b.pos):
   if not hold:path(a,b.pos)
   else:a.path.clear()
  else:a.path.clear()
 elif a.side==2:
  var dest=Vector2(418 if a.going else 448,455.+(a.id%2)*.6)
  if a.pos.distance_to(dest)<1.2:a.going=!a.going
  if a.path.is_empty():path(a,dest)
 elif a!=hero and a.side==0:
  if hero.state==1 and a.pos.distance_to(hero.pos)<2. and a.ready<time:
   heal(hero,25.)
   a.ready=time+10.
  var dest=hero.pos+a.slot
  if order=="Отход":dest=post+Vector2(6.,0.)+a.slot
  if order=="Стоять":dest=a.hold
  if a.pos.distance_to(dest)>1.1:path(a,dest)
  else:a.path.clear()
 elif a==hero:a.path.clear()
func act(a):
 a.moving=false
 if a.state:return
 if time<a.stun:return
 if a==hero and not cast.is_empty():
  if time>=cast.end:apply_cast()
  return
 if a.rushing:
  a.pos=a.pos.move_toward(a.dash,.5)
  a.moving=true
  if a.pos.is_equal_approx(a.dash):
   a.rushing=false
   if a.ram:blast(a,a.pos,1.35,23.,"Таран")
  return
 if a==hero and stick.length_squared()>.01:
  a.path.clear()
  a.going=false
  var delta=stick*2.7*DT*(.74 if a.hp<a.maxhp*.3 else 1.)*(.34 if time<a.slow else 1.)
  for step in [delta,Vector2(delta.x,0.),Vector2(0.,delta.y)]:
   if step.is_zero_approx() or not nav.dry(a.pos+step):continue
   var blocked=false
   for other in people:
    if other!=a and not other.state and other.pos.distance_squared_to(a.pos+step)<minf(.30,other.pos.distance_squared_to(a.pos)):
     blocked=true
     break
   if not blocked:
    a.face=step.normalized()
    a.pos+=step
    a.walk+=step.length()*8.
    a.moving=true
    break
  if time>=a.think:
   think(a)
   a.path.clear()
 elif time>=a.think:think(a)
 if not a.path.is_empty():
  var speed=2.7 if a==hero else (1.3 if a.side==2 else 1.65)
  if a.side==0 and a!=hero:speed=2.9
  if a.get("mounted",false):speed=4.2
  if a.hp<a.maxhp*.3:speed*=.74
  if time<a.slow:speed*=.34
  var q=a.pos.move_toward(a.path[0],DT*speed)
  for b in nearby(q):
   if b==a or b.state:continue
   var d=q.distance_to(b.pos)
   if d<.61:
    var alt=q+b.pos.direction_to(q)*(.61-d)
    if nav.dry(alt):q=alt
  if nav.dry(q):
   a.face=a.pos.direction_to(q) if a.pos!=q else a.face
   a.pos=q
   a.walk+=speed*DT*8.
   a.moving=true
  if a.pos.distance_to(a.path[0])<.15:
   a.path.remove_at(0)
   if a.path.is_empty() and a==hero:a.going=false
 if a.foe<0 or a.ready>time:return
 var b=people[a.foe]
 if b.state:return
 var dist=a.pos.distance_to(b.pos)
 if dist>(8.5 if ranged(a) else 1.29) or (dist<=1.5 and not nav.clear_segment(a.pos,b.pos)):return
 a.face=a.pos.direction_to(b.pos)
 if (a!=hero or manual<0) and (not ranged(a) or dist<=1.5):
  for ally in people:
   if ally==a or ally.state or enemy(a,ally):continue
   var offset=ally.pos-a.pos
   var along=offset.dot(a.face)
   if along<=0. or along>=dist:continue
   if absf(offset.cross(a.face))<.43 or (dist<=1.5 and offset.normalized().dot(a.face)>.84):
    a.ready=time+.28
    if a!=hero and ranged(a) and not (a.side==0 and order=="Стоять"):
     var side=a.face.orthogonal()*(1. if offset.cross(a.face)<0. else -1.)
     path(a,a.pos+side*.84)
    return
 a.swing=time
 a.ready=time+(1.95 if ranged(a) else 1.42)
 var amount=14. if a==hero else (9. if a.side==1 else 7.)
 if a.get("mounted",false):amount=12.
 if b.get("wall",false) and b.face.dot(b.pos.direction_to(a.pos))>.4:amount*=.65
 if ranged(a) and dist>1.5:
  if a.side==0 and not patron_angry:
   for c in nearby(b.pos):
    if c.side==2 and c.state==0 and c.pos.distance_to(b.pos)<1.:
     a.ready=time+.3
     return
  launch(a,"Стрела",b.pos,amount)
 else:
  var victim=b
  for c in people:
   if c==a or c.state:continue
   var d=a.pos.distance_to(c.pos)
   if d<dist and a.face.dot(a.pos.direction_to(c.pos))>.84:
    victim=c
    dist=d
  hurt(a,victim,amount)
var bins={}
func nearby(pt):
 var key=floori(pt.x/2.)+floori(pt.y/2.)*1024
 return bins.get(key,people)
func partition():
 bins.clear()
 for a in people:
  if a.state:continue
  var x=floori(a.pos.x/2.)
  var y=floori(a.pos.y/2.)
  for dy in [-1,0,1]:
   for dx in [-1,0,1]:
    var k=x+dx+(y+dy)*1024
    if not bins.has(k):bins[k]=[]
    bins[k].append(a)
func advance(dt):
 if hero==null or ended:return
 reserve+=dt
 while reserve>=DT and not ended:
  reserve-=DT
  time+=DT
  mana=minf(100.,mana+DT*3.1)
  stam=minf(100.,stam+DT*6.)
  partition()
  for a in people:act(a)
  fly()
  if not ended and time>=resolve_at:
   resolve_at=time+.5
   var threats=false
   var active=false
   for a in people:
    if a.state:continue
    if enemy(hero,a):threats=true
    else:active=true
   if (not threats or not active) and areas.is_empty() and shots.is_empty():
    ended=true
    result="Поле за вами" if active else "Отряд разбит"

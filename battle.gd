extends "res://encounter.gd"
const NAMES=["Щитоносцы","Пехота","Лучники","Конница","Маги","Лекари"]
const FORMS=["Линия","Колонна","Стена","Клин","Россыпь","Каре"]
const BEHAVIOR=["Оборона","Агрессия","Осторожно","Свобода","Строго"]
const CAMP=Vector2(443,468)
const RIDGE=Vector2(431,468)
const DUEL=Vector2(424,455)
const TRIO=Vector2(445,455)
var squads=[]
func _init(pathfinder,terrain):
 super(pathfinder,terrain)
 buildings.append_array([Vector2(446,467),Vector2(446,469.5)])
var reports=[]
var bands=[]
var front=false
var next_plan=0.
var battles_won=0
var hp_table=[104,86,76,88]
func start(job):
 hero=spawn("Герой",0,job,START,hp_table[job])
 spawn_band(DUEL,[0],["Скиталец"])
 spawn_band(TRIO,[3,0,1],["Тень","Клык","Вереск"])
 var busy=[]
 for i in 2:
  var ids=[]
  for j in (4 if i==0 else 2):
   var q=CAMP+Vector2(i*1.6,(j-(1.5 if i==0 else .5))*.96)
   var a=spawn(["Бран","Радек","Крис","Герд","Ида","Сивый"][4*i+j],0,i,vacant(q,busy),hp_table[i])
   ids.append(a.id)
  group(i+1,ids)
 spawn_band(RIDGE,[0,3,0,3,1,1],["Север","Сыч","Горн","Дрозд","Ветер","Рыжий"])
 for g in squads:
  g.auto=true
  g.home=people[g.leader].pos
  g.intent=""
  g.changed=0.
  g.reason=""
  report(g,"держим лагерь")
 note("На западе одиночка, на востоке трое")
func spawn_band(origin,jobs,names):
 var ids=[]
 var busy=[]
 for i in jobs.size():
  var pt=origin+Vector2(-floori(i/4.)*1.15,(i%4-(mini(4,jobs.size()-4*floori(i/4.))-1)*.5)*.98)
  var a=spawn(names[i],1,jobs[i],vacant(pt,busy),hp_table[jobs[i]])
  a.band=bands.size()
  a.home=a.pos
  a.face=Vector2.RIGHT
  ids.append(a.id)
 bands.append({"ids":ids,"center":origin,"alert":false,"done":false})
func report(g,text):
 var line=people[g.leader].title+"  ·  "+text
 if g.reason==line:return
 g.reason=line
 reports.push_front({"line":line,"time":time,"index":squads.find(g)})
 if reports.size()>24:reports.pop_back()
func switch_mode(on):
 if commanding==on:return
 commanding=on
 stop()
 hero.rushing=false
 hero.think=0.
 stopped=on
 for g in squads:
  g.auto=not on
  g.intent=""
  g.changed=0.
  if on:report(g,"жду приказа")
  else:report(g,"принимаю командование")
 next_plan=0.
func rally():
 if front or bands[2].done:return
 front=true
 bands[2].alert=true
 note("У южного лагеря начался бой")
 next_plan=0.
func correct(index,cmd):
 if ended or mutiny:return
 var g=squads[index]
 if cmd=="Доверить":
  g.auto=true
  g.intent=""
  g.changed=0.
  next_plan=0.
  report(g,"командую сам")
  return
 var pt=g.home if cmd=="Отход" else hero.pos
 var mark=-1
 if cmd=="В атаку":
  if hero.foe>=0 and not people[hero.foe].state:mark=hero.foe
  else:mark=closest(hero,8.)
 issue([index],cmd,pt,Vector2.LEFT,0.,mark)
func decide(index):
 var g=squads[index]
 var ids=alive(g)
 if ids.is_empty() or not g.auto or mutiny:return
 var leader=people[g.leader]
 var contact=closest(leader,7.)
 var foe=contact
 if foe<0 and front and not bands[2].done:
  for id in bands[2].ids:
   if not people[id].state:
    foe=id
    break
 var cmd="Стоять"
 var target=leader.pos
 var why="удерживаем рубеж"
 if foe>=0:
  var b=people[foe]
  var dist=leader.pos.distance_to(b.pos)
  if (ids.size()==1 and g.ids.size()>1 and leader.hp<leader.maxhp*.45):
   cmd="Отход"
   target=g.home+Vector2.RIGHT*1.8
   why="отступаем к лагерю"
  elif g.kind==2 and dist<3.:
   cmd="Отход"
   target=leader.pos+b.pos.direction_to(leader.pos)*3.8
   why="разрываем дистанцию"
  elif g.kind==2 and dist<=7.8:
   why="стреляем с места"
  else:
   cmd="В атаку"
   why="сближаемся для выстрела" if g.kind==2 else "цель — "+b.title
 if g.intent==cmd and (cmd!="В атаку" or g.mark==foe):return
 if time<g.changed:return
 issue([index],cmd,target,Vector2.LEFT,0.,foe if cmd=="В атаку" else -1,true)
 g.intent=cmd
 g.changed=time+2.
 report(g,why)
func world_step():
 for i in bands.size():
  var band=bands[i]
  if band.done:continue
  var living=false
  var nearby_enemy=false
  for id in band.ids:
   var a=people[id]
   if a.state:continue
   living=true
   if closest(a,6.8)>=0 or time-a.hit<1.:nearby_enemy=true
  if not living:
   band.done=true
   battles_won+=1
   note(["Одиночка повержен","Путь на восток свободен","Южный лагерь в безопасности"][i])
  elif nearby_enemy:
   band.alert=true
   if i==2:rally()
 if hero.pos.distance_to(CAMP)<5.2:rally()
 for g in squads:
  var old=g.leader
  var ids=alive(g)
  if not ids.is_empty() and g.leader!=old:report(g,"принимаю командование")
 if not commanding and time>=next_plan:
  for i in squads.size():decide(i)
  next_plan=time+.85
func withdraw(a):
 a.foe=-1
 var id=closest(a,6.5)
 if id<0:
  a.path.clear()
  return
 var away=people[id].pos.direction_to(a.pos)
 var best=-INF
 var dest=a.pos
 for angle in [0.,.75,-.75,1.4,-1.4,2.,-2.]:
  var q=a.pos+away.rotated(angle)*3.
  if nav.dry(q) and nav.clear_segment(a.pos,q):
   var score=4.*cos(angle)
   for b in people:
    if b.side==1 and not b.state:
     score-=3.*maxf(0.,8.-q.distance_to(b.pos))
   if score>best:
    best=score
    dest=q
 if dest!=a.pos:path(a,dest)
 else:a.path.clear()
func hostile(a):
 var band=bands[a.band]
 var id=closest(a,6.8)
 if band.alert:
  if a.band==2:id=closest(a,22.)
  elif not hero.state and hero.pos.distance_to(a.pos)<16. and (id<0 or hero.pos.distance_to(a.pos)<people[id].pos.distance_to(a.pos)):
   id=hero.id
 if id<0 or a.pos.distance_to(a.home)>23.:
  a.foe=-1
  if a.pos.distance_to(a.home)>.5:path(a,a.home)
  else:a.path.clear()
  return
 band.alert=true
 if a.band==2:rally()
 a.foe=id
 var b=people[id]
 var d=a.pos.distance_to(b.pos)
 if a.job==0 and d<2. and time>a.get("brace",0.):
  a.guard=time+1.6
  a.brace=time+9.
 if ranged(a) and d<2.7:
  var q=a.pos+b.pos.direction_to(a.pos)*2.6
  if nav.clear_segment(a.pos,q):
   path(a,q)
   return
 if d<=(8.5 if ranged(a) else 1.22) and (ranged(a) or nav.clear_segment(a.pos,b.pos)):
  a.path.clear()
 elif a.path.is_empty() or a.path[-1].distance_to(b.pos)>.45:
  if not path(a,b.pos):a.path.clear()
func vacant(q,busy):
 for i in 240:
  var p=q+Vector2.from_angle(2.4*i)*sqrt(i)*.27
  if not nav.dry(p):continue
  var ok=true
  for b in busy:
   if b.distance_squared_to(p)<.44:
    ok=false
    break
  if ok:
   busy.append(p)
   return p
 return free_spot(q)
func group(kind,ids):
 var g={"kind":kind,"name":NAMES[kind],"ids":ids,"mode":"Оборона","cmd":"Стоять","form":"Линия","face":Vector2.LEFT,"mark":-1,"anchor":people[ids[0]].pos,"width":0.,"silent":false,"leader":ids[0]}
 for id in ids:
  var a=people[id]
  a.unit=squads.size()
  a.role=kind
  a.hold=a.pos
  a.rel=a.pos-hero.pos
 squads.append(g)
func alive(g):
 var ids=[]
 for id in g.ids:
  if people[id].state==0:ids.append(id)
 if not ids.is_empty() and not g.leader in ids:g.leader=ids[0]
 return ids
func layout(n,form,at,face,width,mounted=false):
 var out=[]
 var step=1.28 if form=="Россыпь" or mounted else (.68 if form=="Стена" else .85)
 var cols=clampi(roundi(width/step)+1 if width>0. else ceili(n/2.),1,maxi(n,1))
 if form=="Колонна":cols=mini(n,2)
 if form=="Стена" and not width:cols=n
 var tangent=Vector2(-face.y,face.x)
 for i in n:
  var row=floori(float(i)/cols)
  var p=Vector2(i%cols-(mini(cols,n-row*cols)-1)*.5,row-(ceili(float(n)/cols)-1)*.5)
  if form=="Клин":p=Vector2((1 if i%2 else -1)*ceili(i*.5),ceili(i*.5)-floori(n*.25))
  if form=="Каре":
   var u=float(i)*4./n
   var corners=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]
   p=corners[int(u)].lerp(corners[int(u)+1],fmod(u,1.))*maxf(.6,n/8.)
  out.append(at+(tangent*p.x-face*p.y)*step)
 return out
func plan_groups(selection,at,face,width=0.):
 var result_map={}
 var busy=[]
 var depth=0.
 for index in selection:
  var g=squads[index]
  var ids=alive(g)
  if ids.is_empty():continue
  var pts=layout(ids.size(),g.form,at-face*depth,face,width,g.kind==3)
  for j in ids.size():result_map[ids[j]]=vacant(pts[j],busy)
  depth+=2.35
 return result_map
func issue(selection,cmd,at,face,width=0.,mark=-1,automatic=false):
 if mutiny or ended:return
 if not automatic and cmd=="В атаку" and (mark<0 or people[mark].get("band",-1)==2):rally()
 var slots=plan_groups(selection,at,face,width) if cmd in ["Позиция","Отход"] else {}
 for index in selection:
  var g=squads[index]
  if not automatic:
   g.auto=false
   report(g,"приказ принят · "+cmd)
  g.cmd=cmd
  g.anchor=at
  g.face=face
  g.width=width
  g.mark=mark
  for id in g.ids:
   var a=people[id]
   a.path.clear()
   a.foe=-1
   a.think=time
   a.hold=slots.get(id,a.pos)
   if cmd in ["Рядом","Защита"]:
    a.rel=layout(g.ids.size(),g.form,Vector2.ZERO,face,width,g.kind==3)[g.ids.find(id)]-face*(1.6+selection.find(index)*2.1)
 order=cmd
 if not automatic:note(cmd+"   ·   "+str(selection.size())+" подр.")
func think(a):
 if a==hero and not commanding:
  super.think(a)
  return
 a.think=time+.28+.018*(a.id%6)
 if a==hero:
  withdraw(a)
  return
 if a.side==1:
  hostile(a)
  return
 var g=squads[a.unit]
 var cmd=g.cmd
 var mode=g.mode
 var fixed=cmd in ["Позиция","Стоять","Отход"]
 var goal=a.hold
 var face=g.face
 var lock=-1
 if mutiny:
  a.foe=-1
  a.path.clear()
  return
 a.wall=g.form=="Стена" and a.pos.distance_to(goal)<1.1
 if cmd in ["Защита","Рядом"]:
  var escort=people[g.mark] if cmd=="Защита" and g.mark>=0 else hero
  goal=free_spot(escort.pos+a.rel)
 if cmd=="В атаку":
  var band=people[g.mark].band if g.mark>=0 else 2
  var d=INF
  for id in bands[band].ids:
   var b=people[id]
   if b.state:continue
   var cost=b.pos.distance_to(a.pos)+.22*abs((b.id%3)-(a.id%3))
   if cost<d:
    d=cost
    lock=id
 if hero.state==1 and a.pos.distance_to(hero.pos)<2.1 and time>=a.get("mend",0.) and not g.silent:
  heal(hero,24.)
  a.mend=time+12.
  a.ready=time+.8
 if hero.state==1 and cmd in ["Рядом","Защита"] and a.id==g.leader and not g.silent:
  a.foe=-1
  if a.pos.distance_to(hero.pos)>1.4:path(a,hero.pos)
  else:a.path.clear()
  return
 var reach=8.5 if ranged(a) else 1.24
 var r=reach if cmd=="В атаку" else {"Агрессия":13.,"Свобода":10.,"Оборона":5.,"Осторожно":3.,"Строго":reach}[mode]
 if fixed and mode not in ["Свобода","Агрессия"]:r=reach
 if cmd=="Отход" or g.silent or (fixed and goal.distance_to(a.pos)>1. and mode!="Свобода"):
  r=0.
  lock=-1
 a.foe=lock if lock>=0 else closest(a,r)
 if a.foe>=0:
  var b=people[a.foe]
  var d=a.pos.distance_to(b.pos)
  if mode=="Осторожно" and d<2. and not fixed:
   goal=free_spot(a.pos+b.pos.direction_to(a.pos)*2.)
  elif d<=reach and (ranged(a) or nav.clear_segment(a.pos,b.pos)):
   a.path.clear()
   return
  else:goal=b.pos
 elif cmd=="В атаку":
  a.path.clear()
  return
 if goal.distance_to(a.pos)<.26:
  a.path.clear()
  a.face=face
 elif a.path.is_empty() or goal.distance_to(a.path[-1])>.55:
  if not path(a,goal):a.path.clear()

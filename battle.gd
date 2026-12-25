extends "res://encounter.gd"
const NAMES=["Щитоносцы","Пехота","Лучники","Конница","Маги","Лекари"]
const FORMS=["Линия","Колонна","Стена","Клин","Россыпь","Каре"]
const BEHAVIOR=["Оборона","Агрессия","Осторожно","Свобода","Строго"]
const CENTER=Vector2(444,461)
var squads=[]
var large=true
func start(job):
 if not large:
  super.start(job)
  var foot=[]
  var bows=[]
  for a in people:
   if a.side==0 and a!=hero:
    if ranged(a):bows.append(a.id)
    else:foot.append(a.id)
  group(1,foot)
  group(2,bows)
  return
 hero=spawn("Герой",0,job,CENTER,[134,100,92,104][job])
 var offsets=[Vector2(-3,0),Vector2(-1.6,0),Vector2(1.7,0),Vector2(0,5),Vector2(3.2,-2),Vector2(3.2,2)]
 var busy=[hero.pos]
 for side in 2:
  for i in 6:
   var ids=[]
   var count=[14+side,10,12,8,3,2][i]
   var origin=CENTER+offsets[i] if not side else Vector2(428,461)+Vector2(-offsets[i].x,offsets[i].y)
   var positions=layout(count,"Линия",origin,Vector2.RIGHT if side else Vector2.LEFT,0.,i==3)
   for j in count:
    var pt=vacant(positions[j],busy)
    var a=spawn(NAMES[i]+" "+str(j+1),side,[0,3,1,0,2,2][i],pt,[105,83,60,101,58,56][i])
    a.role=i
    a.mounted=i==3
    a.face=Vector2.RIGHT if side else Vector2.LEFT
    a.hold=pt
    a.think=.014*(a.id%21)
    a.mend=2.+j
    ids.append(a.id)
   if not side:group(i,ids)
 note("50 на 50   ·   Отдай приказы на поле")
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
func issue(selection,cmd,at,face,width=0.,mark=-1):
 if mutiny or not available():return
 var slots=plan_groups(selection,at,face,width) if cmd in ["Позиция","Отход"] else {}
 for index in selection:
  var g=squads[index]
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
 note(cmd+"   ·   "+str(selection.size())+" подр.")
func command(value):
 if mutiny:
  for g in squads:g.mode="Строго"
  return
 issue(range(squads.size()),value,hero.pos+Vector2(6,0),Vector2.LEFT)
func think(a):
 if a==hero or (not large and a.side!=0):
  super.think(a)
  return
 a.think=time+.32+.018*(a.id%8)
 var friendly=a.side==0
 var g=squads[a.unit] if friendly else null
 var cmd=g.cmd if friendly else "В атаку"
 var mode=g.mode if friendly else "Агрессия"
 var fixed=cmd in ["Позиция","Стоять","Отход"]
 var goal=a.hold
 var face=g.face if friendly else Vector2.RIGHT
 var lock=-1
 if friendly:
  if mutiny:
   a.foe=-1
   a.path.clear()
   return
  a.wall=g.form=="Стена" and a.pos.distance_to(goal)<1.1
  if cmd in ["Защита","Рядом"]:
   var escort=people[g.mark] if cmd=="Защита" and g.mark>=0 else hero
   goal=free_spot(escort.pos+a.rel)
  if cmd=="В атаку" and g.mark>=0:
   var target=people[g.mark]
   if not large and not target.state:lock=target.id
   elif large:
    var d=INF
    for b in people:
     if b.side!=1 or b.state or b.role!=target.role:continue
     var cost=b.pos.distance_to(a.pos)+.32*abs((b.id%5)-(a.id%5))
     if cost<d:
      d=cost
      lock=b.id
 if (a.role==5 or (not large and hero.state==1 and a.pos.distance_to(hero.pos)<2.)) and time>=a.get("mend",0.) and cmd!="Отход" and not (friendly and g.silent):
  var patient=null
  var worst=.68
  for b in people:
   if (not large and b!=hero) or b.side!=a.side or b.state==2 or b.pos.distance_to(a.pos)>9.:continue
   if b.hp/b.maxhp<worst:
    worst=b.hp/b.maxhp
    patient=b
  if patient!=null:
   heal(patient,23.)
   a.mend=time+6.
   a.ready=time+.8
 var reach=8.5 if ranged(a) else 1.24
 var r=1000. if cmd=="В атаку" else {"Агрессия":13.,"Свобода":10.,"Оборона":5.,"Осторожно":3.,"Строго":reach}[mode]
 if fixed and mode not in ["Свобода","Агрессия"]:r=reach
 if cmd=="Отход" or (friendly and g.silent) or (fixed and goal.distance_to(a.pos)>1. and mode!="Свобода"):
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
 elif not friendly:
  a.path.clear()
  return
 if goal.distance_to(a.pos)<.26:
  a.path.clear()
  a.face=face
 elif a.path.is_empty() or goal.distance_to(a.path[-1])>.55:
  if not path(a,goal):a.path.clear()

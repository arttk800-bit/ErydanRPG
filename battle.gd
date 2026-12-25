extends "res://encounter.gd"
const SAVE="user://wanderer17.dat"
const DUEL=Vector2(423,455)
const ATTR=["Сила","Ловкость","Стойкость","Разум"]
const BASE=[[4,2,4,1],[2,5,2,2],[1,2,3,5],[3,4,2,2]]
const PLANS=["Костёр","Палатка","Сундук","Изба"]
const COST=[2,4,3,10]
const RAD=[.46,.92,.54,1.35]
const PURPOSE=["Отдых у огня · +20 здоровья","Сон · +45 здоровья","Запас брёвен вне рюкзака","Полный отдых и восстановление"]
const WEAPONS=["Меч","Лук","Посох","Кинжал"]
var sex=0
var stats=[]
var pack={"Брёвна":0,"Провизия":3}
var sites=[]
var work={}
var last_cut={}
var revision=0
var hits={}
var enemy_awake=false
var wood_limit=12
var duel_won=false
func start(job,title="Странник",gender=0,bonus=[0,0,0,0]):
 sex=gender
 stats=BASE[job].duplicate()
 for i in 4:stats[i]+=bonus[i]
 hero=spawn(title,0,job,START,72+8*stats[2])
 hero.speed=2.33+.095*stats[1]
 hero.damage=9.+stats[[0,1,3,1][job]]
 hero.regen=4.+stats[2]*.7
 hero.focus=2.+stats[3]*.5
 wood_limit=8+stats[0]*2
 spawn("Скиталец",1,0,DUEL,104)
 note("Топор — рубка   ·   На западе ждёт дуэль")
func alert():
 return hero!=null and not people[1].state and (hero.pos.distance_to(people[1].pos)<7. or enemy_awake)
func think(a):
 if a==hero:
  if work.is_empty():super.think(a)
  return
 a.think=time+.26
 var d=hero.pos.distance_to(a.pos)
 enemy_awake=not hero.state and (d<6.4 or (d<16. and (enemy_awake or time-a.hit<2.)))
 if not enemy_awake:
  a.foe=-1
  if a.pos.distance_to(DUEL)>.5:path(a,DUEL)
  else:a.path.clear()
  return
 a.foe=hero.id
 if d<2. and time>=a.get("brace",0.):
  a.guard=time+1.6
  a.brace=time+9.
 if d<1.23 and nav.clear_segment(a.pos,hero.pos):a.path.clear()
 elif not path(a,hero.pos):a.path.clear()
func world_step():
 if people[1].state and not duel_won:
  duel_won=true
  note("Скиталец повержен")
 if hero.state:
  interrupt()
  ended=true
  result="Поражение"
func interrupt():
 if not work.is_empty():
  work.clear()
  stop()
func eat():
 if pack["Провизия"]<=0 or hero.hp>=hero.maxhp or hero.state:return false
 pack["Провизия"]-=1
 heal(hero,24.)
 return true
func refresh_edges(p,r):
 var center=Vector2i((p*2.).round())
 var extent=ceili(r*2.)+3
 for y in range(maxi(1,center.y-extent),mini(2047,center.y+extent+1)):
  for x in range(maxi(1,center.x-extent),mini(3071,center.x+extent+1)):
   var at=y*3072+x
   var bits=0
   var q=nav.point(at)
   if nav.dry(q):
    for d in 8:
     if nav.clear_segment(q,nav.point(at+nav.STEP[d])):bits|=1<<d
   nav.edges[at]=bits
func refresh_map():
 for p in land.felled:refresh_edges(p,1.)
 for p in buildings:refresh_edges(p,1.6)
 for site in sites:
  if site.built:refresh_edges(site.pos,RAD[site.type])
 if hero and nav.kind(hero.pos)==2 and not nav.frozen:
  for radius in 80:
   for direction_index in 24:
    var q=hero.pos+Vector2.from_angle(direction_index*TAU/24.)*radius*.5
    if nav.dry(q):
     hero.pos=q
     stop()
     note("Лёд растаял. Герой выбрался на берег.")
     return
func clear_trunk(tree):
 var p=tree.pos
 land.remove_tree(p)
 var other=[]
 var center=Vector2i((p/16.).floor())
 for dy in [-1,0,1]:
  for dx in [-1,0,1]:
   var groups=land.scatter(center+Vector2i(dx,dy),162)
   for k in 10:
    for t in groups[k]:
     var scale=t.basis.x.length()
     var q=Vector2(t.origin.x,t.origin.z)
     if p.distance_to(q)>4. or (k>=7 and scale<.42):continue
     other.append([q,.35+.24*scale if k<7 else .33+scale*1.25])
 var radius=.35+.24*tree.transform.basis.x.length()
 for i in range(-4,5):
  for j in range(-4,5):
   var cell=Vector2i((p*4.).round())+Vector2i(i,j)
   var q=Vector2(cell)*.25
   if q.distance_to(p)>radius or land.height(q)<.15:continue
   if absf(land.height(q+Vector2.RIGHT*.5)-land.height(q-Vector2.RIGHT*.5))>1.3:continue
   if absf(land.height(q+Vector2.DOWN*.5)-land.height(q-Vector2.DOWN*.5))>1.3:continue
   var clear=true
   for obj in other:
    if obj[0].distance_to(q)<obj[1]:clear=false
   for site in sites:
    if site.pos.distance_to(q)<RAD[site.type]+.2:clear=false
   for b in buildings:
    if absf(q.x-b.x)<=1.3 and absf(q.y-b.y)<=1.1:clear=false
   if clear:nav.cells[cell.y*6144+cell.x]=1
 refresh_edges(p,radius)
func blocked(kind,p):
 var r=RAD[kind]
 if p.distance_to(hero.pos)>10.:return "Выбери место ближе к герою"
 for a in people:
  if p.distance_to(a.pos)<r+.45:return "Слишком близко к персонажу"
 for site in sites:
  if p.distance_to(site.pos)<r+RAD[site.type]+.42:return "Место занято"
 var h=land.height(p)
 var n=ceili(r*4.)
 for i in range(-n,n+1):
  for j in range(-n,n+1):
   var q=p+Vector2(i,j)*.25
   if nav.kind(q)!=1:return "Место занято или в воде"
   if absf(land.height(q)-h)>.34:return "Слишком крутой склон"
 return ""
func occupy(site):
 var r=RAD[site.type]
 var n=ceili(r*4.)
 var c=Vector2i((site.pos*4.).round())
 for i in range(-n,n+1):
  for j in range(-n,n+1):nav.cells[(c.y+i)*6144+c.x+j]=0
 refresh_edges(site.pos,r)
 if site.type==3:buildings.append(site.pos)
func approach(p,reach,preview=false):
 if hero.pos.distance_to(p)<=reach:return true
 var dir=p.direction_to(hero.pos)
 for turn in [0.,.45,-.45,.95,-.95,1.6,-1.6,2.4,-2.4,PI]:
  var q=p+dir.rotated(turn)*(reach-.16)
  if not people[1].state and q.distance_to(people[1].pos)<7.:continue
  if preview:
   if nav.dry(q) and not nav.plan(hero.pos,q,3600).is_empty():return true
   continue
  if nav.dry(q) and path(hero,q):
   hero.going=true
   return true
 if not preview:note("Нет безопасного подхода")
 return false
func begin(verb,obj):
 if not available() or alert():
  note("Сначала выйди из боя")
  return false
 if verb=="Рубить":
  if land.felled.has(obj.pos):return false
  if pack["Брёвна"]>=wood_limit:
   note("Рюкзак полон")
   return false
 if verb=="Строить" and pack["Брёвна"]<=0:
  note("Нужно хотя бы одно бревно")
  return false
 stop()
 var reach=1.38 if verb=="Рубить" else RAD[obj.type]+1.05
 if not approach(obj.pos,reach):return false
 work={"verb":verb,"obj":obj,"reach":reach,"progress":0.,"wait":time+20.}
 return true
func place(kind,p):
 var reason=blocked(kind,p)
 if reason!="":
  note(reason)
  return false
 var site={"type":kind,"pos":p,"built":0,"wood":0}
 if not begin("Строить",site):return false
 sites.append(site)
 revision+=1
 return true
func complete(s):return s.built>=COST[s.type]
func work_step():
 var obj=work.obj
 if hero.state or alert():
  interrupt()
  note("Работа прервана")
  return
 if hero.pos.distance_to(obj.pos)>work.reach:
  if time>work.wait or hero.path.is_empty():
   interrupt()
   note("Не удалось подойти")
  return
 hero.path.clear()
 hero.going=false
 hero.face=hero.pos.direction_to(obj.pos)
 var action=work.verb
 if action=="Открыть":
  interrupt()
  return
 var duration=.93-stats[0]*.06 if action=="Рубить" else (.65 if action=="Строить" else 3.)
 if action!="Отдых" and stam<7.:return
 work.progress+=DT/duration
 if work.progress<1.:return
 work.progress=0.
 if action=="Отдых":
  heal(hero,[20.,45.,0.,hero.maxhp][obj.type])
  stam=100.
  mana=100.
  interrupt()
  return
 hero.swing=time
 stam=maxf(0.,stam-7.)
 effect(obj.pos,.42,"f7cc82",.28)
 if action=="Рубить":
  hits[obj.pos]=hits.get(obj.pos,0)+1
  if hits[obj.pos]>=4:
   clear_trunk(obj)
   last_cut=obj
   var count=mini(4,wood_limit-pack["Брёвна"])
   pack["Брёвна"]+=count
   revision+=1
   interrupt()
   note("Заготовлено брёвен · +%d"%count)
 elif action=="Строить":
  if pack["Брёвна"]<=0:
   interrupt()
   return
  obj.built+=1
  pack["Брёвна"]-=1
  if obj.built==1:occupy(obj)
  revision+=1
  if complete(obj) or pack["Брёвна"]==0:
   interrupt()
   note(PLANS[obj.type]+" · "+("готово" if complete(obj) else "нужны брёвна"))
func act(a):
 super.act(a)
 if a==hero and not work.is_empty():work_step()
func store_wood(s,deposit):
 if not complete(s) or s.type!=2 or hero.pos.distance_to(s.pos)>2.:return
 var amount=pack["Брёвна"] if deposit else -mini(wood_limit-pack["Брёвна"],s.wood)
 pack["Брёвна"]-=amount
 s.wood+=amount
 note("Брёвен в сундуке · %d"%s.wood)

func save_game(file=SAVE):
 if not available() or nav.kind(hero.pos)!=1 or alert() or not work.is_empty() or not cast.is_empty() or not shots.is_empty() or not areas.is_empty():return false
 var f=FileAccess.open(file+".new",FileAccess.WRITE)
 if f==null:return false
 f.store_var({"v":17,"people":people,"stats":stats,"sex":sex,"pack":pack,"sites":sites,"trees":land.felled.keys(),"hits":hits,"time":time,"cooldown":cooldown,"mana":mana,"stam":stam})
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(file+".new"),ProjectSettings.globalize_path(file))==OK
func restore(file=SAVE):
 var f=FileAccess.open(file,FileAccess.READ)
 if not f:return false
 var data=f.get_var()
 if not data is Dictionary or data.get("v",0)!=17:return false
 people=data.people
 hero=people[0]
 stats=data.stats
 sex=data.sex
 pack=data.pack
 sites=data.sites
 hits=data.hits
 time=data.time
 cooldown=data.cooldown
 mana=data.mana
 stam=data.stam
 wood_limit=8+stats[0]*2
 duel_won=people[1].state!=0
 for p in data.trees:
  for t in land.trees_at(Vector2i((p/16.).floor())):
   if p==t.pos:
    clear_trunk(t)
    break
 for site in sites:
  if site.built:occupy(site)
 stop()
 stopped=false
 revision+=1
 note("Игра загружена")
 return true

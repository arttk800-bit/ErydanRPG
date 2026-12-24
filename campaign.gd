extends Control
const KINGDOM=["Эрдан","Варгард","Лиора","Вольные волки"]
const COLORS=["70c4ff","ff886c","9adb94","e5a5ef"]
const TOWNS=["Эрдхольм","Краг","Элвин","Дальний Брод","Вереск","Каменка"]
const POS=[Vector2(1212,463),Vector2(1271,445),Vector2(1239,431),Vector2(1235,453),Vector2(1223,435),Vector2(1255,438)]
const DAY=60.
var owners=[0,1,2,0,2,1]
var ties=[[100,-75,25,-100],[-75,100,5,-100],[25,5,100,-100],[-100,-100,-100,100]]
var stock=[180,180,180,90,90,90]
var w
var o
var p
var agents=[]
var hero
var enemy=null
var at_war=false
var timer=0.
var tick=0.
var ai=0.
var day=1
var coins=180
var rations=90.
var debt=0
var hunger=0.
var escort=-1
var pursuit=-1
var siege=[0.,0.,0.,0.,0.,0.]
var siege_by=[-1,-1,-1,-1,-1,-1]
var next_uid=1000
var treasury=[0,125,155,0]
var news=[]
var saved=[]
var leaders=[]
var last_ice=false
var ambushed=false
var events=0
var hud=HBoxContainer.new()
var info
var camp_button=Button.new()
var pop=PanelContainer.new()
var body=VBoxContainer.new()
var veil=ColorRect.new()
var pause_rate=0
var hits=[]
var models=Node3D.new()
var attacking_hidden=false
var campaign_end=false
var watch=false
var exit_button=Button.new()
func log_event(note):
 news.push_front("День %d  ·  "%day+note)
 if news.size()>36:news.pop_back()
func relation(a,b,delta):
 if a==b or 3 in [a,b]:return
 var old=hostile(a,b)
 ties[a][b]=clampi(ties[a][b]+delta,-100,100)
 ties[b][a]=ties[a][b]
 if old!=hostile(a,b):
  log_event(KINGDOM[a]+" и "+KINGDOM[b]+(" вступили в войну" if not old else " заключили мир"))
  for u in agents:
   if u.kind=="армия":u.path.clear()
func hostile(a,b):return ties[a][b]<=-50
func total(u):return u.units[0]+u.units[1]+u.units[2]
func wages():return ceili((hero.units[0]+1.25*hero.units[1]+2.*hero.units[2])*.23)
func needs():return ceili((total(hero)+hero.units[2])*.24)
func radius(u):
 var night=1.-.4*p.night
 var sky=1.-.28*w.weather.gale-.15*w.weather.rain-.08*w.weather.snow
 var wood=w.terrain.get_pixelv(Vector2i(u.pos)).b
 return (17.+minf(4.,u.units[2]*.16))*night*sky*(1.-.32*wood)*(1. if u!=hero or hunger<1. else .82)
func seen(u,v):
 if u==v:return true
 var dist=u.pos.distance_to(v.pos)
 if dist<2.6:return true
 if dist>radius(u)*(.3 if v.hidden else 1.):return false
 var h=p.ground(u.pos)+1.4
 var end=p.ground(v.pos)+.85
 var cover=0.
 for j in range(1,ceili(dist)):
  var k=j/dist
  var q=u.pos.lerp(v.pos,k)
  if p.ground(q)>lerpf(h,end,k)+.6:return false
  cover+=w.terrain.get_pixelv(Vector2i(q)).b
 return dist+cover*.44<radius(u)*(.3 if v.hidden else 1.)
func pace(u):
 var speed=1.35 if u.kind=="караван" else 2.45+1.6*u.units[2]/maxf(total(u),1.)-minf(.85,total(u)*.004)
 if u.side==3:speed*=1.14
 if u.kind=="армия" and (u.supplies<=0. or u.arrears>0):speed*=.73
 var woods=w.terrain.get_pixelv(Vector2i(u.pos)).b
 speed*=1.-woods*.25-w.weather.cover*.17-w.weather.rain*.08
 if u==hero:speed*=maxf(.46,1.-hunger*.13-minf(.24,debt*.002))
 return speed
func agent(kind,side,pos,units,title,dest):
 var u={"previous":pos,"supplies":2.5,"arrears":0,"kind":kind,"side":side,"pos":pos,"home":pos,"units":units,"base":units.duplicate(),"title":title,"path":PackedVector2Array(),"goal":pos,"dest":dest,"origin":dest,"hidden":side==3,"cool":0.,"rest":0.,"loot":0,"dir":Vector2.RIGHT,"idx":agents.size(),"trail":[],"delay":0.}
 agents.append(u)
 return u
func free_point(q):
 if p.nav.dry(q):return q
 return p.nearest_land(q)
func move_to(u,q):
 var dest=free_point(q)
 if u.pos.distance_to(dest)<.2:
  u.hidden=false
  u.path.clear()
  return true
 var road=p.nav.plan(u.pos,dest,35000)
 if road.is_empty():return false
 road.remove_at(0)
 u.path=road
 u.goal=dest
 u.hidden=false
 return true
func route_cart(a,b,side):
 var c=agent("караван",side,POS[a],[6,0,0],"Караван",a)
 c.dest=b
 c.original_dest=b
 c.original_origin=a
 move_to(c,POS[b])
func setup(scene):
 w=scene
 p=w.parties
 o=w.options
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 w.vp.add_child(models)
 hero=agent("игрок",0,Vector2(1216,462),[48,28,16],"Ваше войско",0)
 hero.pos=free_point(hero.pos)
 agent("армия",0,POS[3],[34,21,10],"Дозор",3)
 agent("армия",1,POS[1],[51,24,17],"Полк Крага",1)
 agent("армия",2,POS[2],[42,26,12],"Стража",2)
 route_cart(0,3,0)
 route_cart(4,2,2)
 route_cart(1,5,1)
 route_cart(2,0,2)
 for data in [[4,1],[5,0],[6,0]]:
  var cart=agents[data[0]]
  var pt=cart.path[mini(data[1],cart.path.size()-1)]
  if pt.distance_to(POS[cart.dest])<1.:pt=cart.pos.lerp(pt,.52)
  agent("банда",3,free_point(pt),[24,15,8],"Волки",0)
 build_models()
 setup_ui()
 log_event("Варгард объявил войну. Караван идёт к Дальнему Броду.")
 map_mode()
 o.hint("Коснись земли для марша или выбери караван")
func map_mode():
 at_war=false
 p.visible=false
 models.visible=true
 visible=true
 o.dismiss()
 o.markers.hide()
 o.chosen.clear()
 o.selected=null
 o.result=""
 o.army.text=" Найти "
 o.hq.text=" Совет "
 o.speed(0)
 exit_button.hide()
 hud.show()
 w.follow=-1
 w.target=hero.pos+Vector2(10,-6)
 w.focus=w.target
 w.width=90.
 w.span=w.width
 w.yaw=0.
 w.tilt=1.04
 w.elevation=p.ground(w.focus)
 w.update_camera(1.)
 refresh()
func plant(u):
 if u.path.is_empty() or u.rest>0. or u.delay>0.:return
 var step=pace(u)*.1
 while step>.0001 and not u.path.is_empty():
  var prev=u.pos
  u.pos=u.pos.move_toward(u.path[0],step)
  var d=prev.distance_to(u.pos)
  if d>.001:u.dir=prev.direction_to(u.pos)
  step-=d
  if u.pos.is_equal_approx(u.path[0]):u.path.remove_at(0)
  if u.trail.is_empty() or u.pos.distance_to(u.trail[0])>.28:
   u.trail.push_front(u.pos)
   if u.trail.size()>65:u.trail.pop_back()
 if u.path.is_empty() and u==hero and pursuit<0 and escort<0:
  o.speed(0)
  o.hint("Прибыли  ·  Пауза")
func remove_unit(u,delay):
 u.rest=delay
 u.path.clear()
 u.hidden=false
 u.trail.clear()
 if u.idx==escort or u.idx==pursuit:
  cancel()
  o.hint("Цель больше недоступна")
func cancel():
 escort=-1
 pursuit=-1
 hero.path.clear()
func arrive(u):
 var town=u.dest
 stock[town]=mini(500,stock[town]+45)
 if owners[town]==0:coins+=12
 else:treasury[owners[town]]+=12
 if u.idx==escort and hero.pos.distance_to(u.pos)<6.:
  coins+=36
  relation(0,u.side,8)
  log_event("Караван доставлен. Награда 36 монет.")
  o.hint("Сопровождение завершено  ·  +36")
  cancel()
  o.speed(0)
 elif u.idx==escort:cancel()
 relation(u.side,owners[town],3)
 log_event("Доставка — "+TOWNS[town]+". Запас +45.")
 u.dest=u.origin
 u.origin=town
 u.delay=4.
func raid(u,c):
 log_event("Волки ограбили караван. Цель рейса — "+TOWNS[c.dest]+".")
 u.loot+=35
 u.cool=7.
 u.hidden=false
 u.delay=2.
 remove_unit(c,30.)
func daily():
 day+=1
 var cost=wages()+debt
 var income=6+6*owners.slice(3).count(0)
 coins+=income
 debt=maxi(0,cost-coins)
 coins=maxi(0,coins-cost)
 for i in stock.size():stock[i]=clampi(stock[i]+(16 if i<3 else 4)-8,0,500)
 for side in [1,2]:treasury[side]+=6+6*owners.slice(3).count(side)
 for u in agents:
  if u.kind!="армия" or u.rest>0:continue
  var salary=ceili(total(u)*.27)+u.arrears
  if u.side:
   u.arrears=maxi(0,salary-treasury[u.side])
   treasury[u.side]=maxi(0,treasury[u.side]-salary)
  u.supplies=maxf(0.,u.supplies-1.)
  for i in POS.size():
   if owners[i]!=u.side or stock[i]<20 or u.pos.distance_to(POS[i])>6.:continue
   u.supplies+=1.5
   stock[i]-=20
   break
 log_event("Налог +%d. Жалованье %d. Долг %d."%[income,wages(),debt])
 if debt>0 or hunger>0.:
  o.hint("Армия голодает или ждёт жалованье. Открой совет.")
  o.speed(0)
 if day%3==0:
  relation(1,2,-23 if not hostile(1,2) else 30)
func closest(u):
 var best=null
 var dist=INF
 for v in agents:
  if v==u or v.rest>0 or v.cool>0 or not hostile(u.side,v.side):continue
  if v.kind=="караван" and u.side!=3:continue
  if not seen(u,v):continue
  var d=u.pos.distance_to(v.pos)
  if d<dist:
   dist=d
   best=v
 return best
func strategy():
 for u in agents:
  if u.rest>0 or u.delay>0 or u.cool>0:continue
  if u==hero:
   var idx=maxi(escort,pursuit)
   if idx<0:continue
   var v=agents[idx]
   if not seen(u,v) or (pursuit>=0 and not hostile(0,v.side)):
    cancel()
    o.hint("Цель потеряна или заключён мир")
   elif u.pos.distance_to(v.pos)>1.3:move_to(u,v.pos)
   continue
  if u.kind=="караван":
   if u.pos.distance_to(POS[u.dest])<.4:arrive(u)
   elif u.path.is_empty():move_to(u,POS[u.dest])
   continue
  var foe=closest(u)
  if u.side==3:
   if u.hidden:continue
   if foe!=null and (foe.kind=="караван" or total(foe)<total(u)*1.25):move_to(u,foe.pos)
   elif u.pos.distance_to(u.home)>1.:move_to(u,u.home)
   else:u.hidden=true
  elif u.supplies<1. and (foe==null or u.pos.distance_to(foe.pos)>5.):
   var base=u.side
   for town in POS.size():
    if owners[town]==u.side and stock[town]>=20 and u.pos.distance_to(POS[town])<u.pos.distance_to(POS[base]):base=town
   if u.pos.distance_to(POS[base])<3. and stock[base]>=20:
    stock[base]-=20
    u.supplies=2.5
   elif u.path.is_empty():move_to(u,POS[base])
  elif foe!=null:move_to(u,foe.pos)
  elif u.path.is_empty():
   var goal=[3,5,4][u.side]
   var dist=INF
   for i in range(3,6):
    if hostile(u.side,owners[i]) and u.pos.distance_to(POS[i])<dist:
     goal=i
     dist=u.pos.distance_to(POS[i])
   if dist<3.:continue
   if u.pos.distance_to(POS[goal])<1.:goal=u.dest
   if goal==u.dest and u.pos.distance_to(POS[goal])<1.:goal=[0,1,2][u.side]
   move_to(u,POS[goal])
func power(u):
 var factor=1.3 if u.hidden else 1.
 if u.arrears>0 or u.supplies<=0.:factor*=.78
 return (u.units[0]+u.units[1]*1.12+u.units[2]*1.38)*factor
func contact():
 for u in agents:
  if u.rest>0 or u.kind=="караван" or u.cool>0:continue
  for v in agents:
   if v==u or v.rest>0 or v.cool>0 or not hostile(u.side,v.side) or u.pos.distance_to(v.pos)>2.35:continue
   if not p.nav.clear_segment(u.pos,v.pos):continue
   if v.kind=="караван":
    if u.side!=3:continue
    if hero.pos.distance_to(v.pos)<5. and hero.cool<=0:
     begin(u)
     return
    raid(u,v)
    break
   if u==hero or v==hero:
    begin(v if u==hero else u)
    return
   var winner=u if power(u)>power(v) else v
   var loser=v if winner==u else u
   log_event("Победа отряда «"+winner.title+"» над отрядом «"+loser.title+"».")
   remove_unit(loser,55.)
   winner.cool=6.
   for i in 3:winner.units[i]=maxi(1,int(winner.units[i]*.79))
   break
func occupation():
 for i in range(3,6):
  var force=-1
  var defended=false
  for u in agents:
   if u.rest>0. or u.kind not in ["армия","игрок"] or u.pos.distance_to(POS[i])>3.:continue
   if u.side==owners[i]:defended=true
   elif hostile(u.side,owners[i]) and not u.hidden and total(u)>=12:force=u.side
  if force<0 or defended:
   siege[i]=0.
   siege_by[i]=-1
   continue
  if siege_by[i]!=force:
   siege[i]=0.
   siege_by[i]=force
   log_event("Осада — "+TOWNS[i]+"  ·  "+KINGDOM[force])
  siege[i]+=.1
  if siege[i]>=14.:
   owners[i]=force
   var town=models.get_child(i)
   if town.has_meta("roof"):town.get_meta("roof").material_override.albedo_color=Color(COLORS[force])
   siege[i]=0.
   siege_by[i]=-1
   stock[i]=int(stock[i]*.75)
   var msg=TOWNS[i]+" теперь под контролем "+KINGDOM[force]
   log_event(msg)
   o.hint(msg)
   if force==0:o.speed(0)
func step():
 timer+=.1
 var old=rations
 rations=maxf(0.,rations-needs()*.1/DAY)
 if rations<=0.:
  hunger=minf(4.,hunger+.1/25.)
  if old>0.:
   o.speed(0)
   o.hint("Еда кончилась. Пополни запасы в поселении.")
 else:hunger=maxf(0.,hunger-.006)
 if timer>=day*DAY:daily()
 for u in agents:
  u.previous=u.pos
  u.cool=maxf(0.,u.cool-.1)
  u.delay=maxf(0.,u.delay-.1)
  if u.rest>0.:
   u.rest-=.1
   if u.rest<=0.:
    u.pos=u.home
    u.previous=u.pos
    u.units=u.base.duplicate()
    u.hidden=u.side==3
    u.loot=0
    if u.kind=="караван":
     u.origin=u.original_origin
     u.dest=u.original_dest
   continue
  plant(u)
 ai-=.1
 if ai<=0.:
  ai=.85
  strategy()
 contact()
 if not at_war:occupation()
func advance(dt):
 if at_war:return
 if last_ice!=p.can_cross:
  last_ice=p.can_cross
  for u in agents:
   if not p.can_cross and p.nav.kind(u.pos)==2:
    u.pos=free_point(u.pos)
    if not p.nav.dry(u.pos):u.pos=u.home
    u.trail.clear()
   if not u.path.is_empty():
    var end=u.goal
    u.path.clear()
    move_to(u,end)
 if not campaign_end:tick+=dt
 while tick>=.1 and not at_war:
  tick-=.1
  step()
  if w.rate==0.:
   tick=0.
   break
 if not at_war:refresh()
func begin(u):
 enemy=u
 attacking_hidden=hero.hidden and not u.hidden
 hero.hidden=false
 ambushed=u.hidden
 u.hidden=false
 events+=1
 at_war=true
 tick=0.
 pursuit=-1
 hero.path.clear()
 visible=false
 models.visible=false
 hud.hide()
 exit_button.show()
 o.speed(0)
 o.dismiss()
 o.chosen.clear()
 o.selected=null
 o.army.text=" Войска "
 o.hq.text=" Штаб "
 o.result=""
 o.markers.show()
 p.visible=true
 var field=free_point(hero.pos.lerp(u.pos,.5))
 var loss=minf(42.,hunger*8.+debt*.25)
 p.reset(3,3,1,[hero.units,u.units],field,u.side==3,ambushed)
 for b in p.bands:
  if saved.size():
   var captain=null
   for j in mini(b.feet.size(),saved[b.kind].size()):
    var f=b.feet[j]
    var before=saved[b.kind][j]
    f.title=before.title
    f.leadership=before.leadership
    f.skill=before.skill
    f.hp=before.hp
    f.wounds=before.wounds
    if before==leaders[b.kind]:captain=f
   b.leader=null
   if captain!=null:b.leader=captain
   else:p.succession(b)
  b.fatigue=loss
  b.morale=maxf(20.,100.-loss-(19. if ambushed else 0.))
  if ambushed:
   for f in b.feet:f.ready+=1.75
 for b in p.raiders:
  if enemy.arrears>0 or enemy.supplies<=0.:
   b.fatigue=20.
   b.morale-=20.
 if attacking_hidden:
  for b in p.raiders:
   b.morale-=21.
   b.next=2.2
   for f in b.feet:f.ready+=1.75
 w.follow=-1
 w.target=field
 w.focus=field
 w.width=61.
 w.span=w.width
 w.yaw=0.
 w.tilt=1.04
 w.elevation=p.ground(field)
 w.update_camera(1.)
 o.all_units()
 o.hint(("Засада!  ·  " if ambushed else ("Твоя засада  ·  " if attacking_hidden else "Бой  ·  "))+u.title+"  ·  Пауза")
 exit_button.text=" Покинуть бой "
func finish(win):
 saved.clear()
 leaders.clear()
 for b in p.bands:
  saved.append(b.feet.duplicate())
  leaders.append(b.leader)
  hero.units[b.kind]=b.size
  for f in b.feet:f.skill=mini(99,f.skill+mini(4,f.kills))
 for b in p.raiders:enemy.units[b.kind]=b.size
 if win:
  var reward=34+enemy.loot
  coins+=reward
  rations+=11
  remove_unit(enemy,65.)
  if enemy.side==3:
   relation(0,2,6)
   if escort>=0:agents[escort].cool=6.
  log_event("Победа. Добыча — %d монет и 11 еды."%reward)
 else:
  cancel()
  coins=int(coins*.75)
  rations*=.68
  hero.pos=POS[0]
  hero.previous=hero.pos
  hero.trail.clear()
  hero.cool=12.
  log_event("Отход к столице. Часть припасов потеряна.")
  if total(enemy)==0:remove_unit(enemy,60.)
  else:enemy.cool=10.
  if total(hero)==0:campaign_end=true
 for b in p.roster:p.release(b)
 map_mode()
 o.hint("Войско уничтожено  ·  Открой совет" if campaign_end else news[0])
func leave():
 if p.outcome!="":
  finish(p.outcome=="Победа")
 elif not o.opened and not o.staff.visible:
  if not watch:
   watch=true
   w.get_tree().create_timer(3.).timeout.connect(func():watch=false)
   o.hint("Повторное нажатие — отход и потеря части запасов")
  else:
   watch=false
   finish(false)

func piece(parent,mesh,pos,color):
 var obj=MeshInstance3D.new()
 obj.mesh=mesh
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(color)
 mat.roughness=1.
 obj.material_override=mat
 obj.position=pos
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)
 return obj
func box_piece(parent,pos,dims,color):
 var mesh=BoxMesh.new()
 mesh.size=dims
 return piece(parent,mesh,pos,color)
func build_models():
 for i in POS.size():
  var town=Node3D.new()
  models.add_child(town)
  for j in (11 if i<3 else 5):
   var q=POS[i]+Vector2.from_angle(j*2.4)*sqrt(j)*1.03
   if p.nav.kind(q)!=1:continue
   var h=2. if j==0 else .54+.19*(j%3)
   var pt=Vector3(q.x,p.ground(q),q.y)
   var size=1.25 if j==0 else .8
   box_piece(town,pt+Vector3.UP*(h*.5-.24),Vector3(size,h+.48,size),"beab83" if j%2 else "8c806f")
   var roof=CylinderMesh.new()
   roof.top_radius=0.
   roof.bottom_radius=size*.89
   roof.height=size*.9
   roof.radial_segments=4
   var top=piece(town,roof,pt+Vector3.UP*(h+size*.45),COLORS[owners[i]] if j==0 else "713e2e")
   top.rotation.y=.785
   if j==0:town.set_meta("roof",top)
 for u in agents:
  var node=Node3D.new()
  models.add_child(node)
  u.node=node
  if u.kind=="караван":
   box_piece(node,Vector3(0,.37,0),Vector3(.89,.38,1.3),"845835")
   box_piece(node,Vector3(0,.8,0),Vector3(.91,.53,1.13),"ead9ac")
   for x in [-1,1]:
    for z in [-1,1]:
     var wheel=CylinderMesh.new()
     wheel.top_radius=.26
     wheel.bottom_radius=.26
     wheel.height=.12
     piece(node,wheel,Vector3(.47*x,.27,.39*z),"372419").rotation.z=PI*.5
  else:
   var mesh=MultiMesh.new()
   mesh.transform_format=MultiMesh.TRANSFORM_3D
   mesh.use_custom_data=true
   mesh.mesh=p.crowd.shapes[0 if u.side==0 else 1]
   mesh.instance_count=30
   var figures=MultiMeshInstance3D.new()
   figures.multimesh=mesh
   var cloth=p.crowd.material.duplicate()
   cloth.set_shader_parameter("tint",Color(COLORS[u.side]))
   figures.material_override=cloth
   node.add_child(figures)
   u.mesh=mesh
   box_piece(node,Vector3(0,1.07,0),Vector3(.055,2.14,.055),"d9b677")
   box_piece(node,Vector3(.42,1.87,0),Vector3(.82,.48,.06),COLORS[u.side])
func refresh():
 var show=not o.opened and not pop.visible and not at_war
 hud.visible=show
 info.text="  День %d   ·   %d бойцов   ·   %d мон.   ·   Еда %d   ·   %.1f ед/с  "%[day,total(hero),coins,ceili(rations),pace(hero)]
 camp_button.text=" Отмена " if escort>=0 or pursuit>=0 or not hero.path.is_empty() or hero.hidden else " Засада "
 for u in agents:
  u.node.visible=u.rest<=0 and seen(hero,u)
  if not u.node.visible:continue
  var q=u.previous.lerp(u.pos,clampf(tick*10.,0.,1.)) if w.rate>0 and u.previous.distance_to(u.pos)<1. else u.pos
  u.node.position=Vector3(q.x,p.ground(q),q.y)
  if u.kind=="караван":
   u.node.rotation.y=atan2(u.dir.x,u.dir.y)
   continue
  var count=mini(30,total(u))
  var stride=timer*pace(u)*7.
  u.mesh.visible_instance_count=count
  for j in count:
   var back=j/3
   var point=q-u.dir*back*.56
   if back>0 and u.trail.size()>back*2:point=u.trail[back*2].lerp(u.trail[back*2-1],clampf(tick*10.,0.,1.))
   point+=Vector2(-u.dir.y,u.dir.x)*(j%3-1)*.54
   if not p.nav.dry(point):point=q
   var basis=Basis(Vector3.UP,atan2(u.dir.x,u.dir.y)).scaled(Vector3.ONE*.76)
   u.mesh.set_instance_custom_data(j,Color(fmod(stride+j*2.7,TAU),1. if u.path.size() else 0.,0.,0.))
   u.mesh.set_instance_transform(j,Transform3D(basis,Vector3(point.x,p.ground(point),point.y)-u.node.position))
 queue_redraw()
func project(pt):return o.markers.project(pt)
func ribbon(pt,caption,color,idx):
 var font=ThemeDB.fallback_font
 var extent=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,20)+Vector2(18,9)
 var rect=Rect2(pt-extent*.5,extent)
 if not Rect2(Vector2.ZERO,size).intersects(rect):return
 for j in 6:
  if not hits.any(func(hit):return hit[0].intersects(rect)):break
  rect.position.y-=extent.y+3
 if rect.get_center().distance_to(pt)>10.:draw_line(pt,rect.get_center(),color,1.5)
 draw_rect(rect,Color("101c1eef"))
 draw_rect(rect,color,false,1.4)
 draw_string(font,rect.position+Vector2(9,24),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,20,color)
 hits.append([rect.grow(3),idx])
func _draw():
 if not is_instance_valid(hero.node) or o.opened:return
 hits.clear()
 var circle=PackedVector2Array()
 var r=radius(hero)
 if w.span<200.:
  for i in 65:circle.append(project(hero.pos+Vector2.from_angle(i*TAU/64.)*r))
  draw_polyline(circle,Color("a7e6ea80"),1.7,true)
 if hero.path.size():
  var path=PackedVector2Array([project(hero.pos)])
  for pt in hero.path:path.append(project(pt))
  draw_polyline(path,o.gold,2.4,true)
  draw_arc(path[-1],11,0,TAU,24,o.gold,2.)
 if w.span>420.:
  for i in 3:ribbon(project(POS[i]),KINGDOM[i],Color(COLORS[i]),-i-1)
  return
 for u in agents:
  if not u.node.visible:continue
  var caption=u.title+" · "+str(total(u))
  if u==hero and u.hidden:caption="В засаде"
  if u.kind=="караван":caption="Караван" if escort!=u.idx else "Охрана"
  ribbon(project(u.pos)-Vector2(0,36),caption,Color(COLORS[u.side]) if u.kind!="караван" else o.gold,u.idx)
 for i in POS.size():
  var capture=" · %d%%"%int(siege[i]*100./14.) if siege[i]>0. else ""
  ribbon(project(POS[i])+Vector2(0,23),TOWNS[i]+capture,Color(COLORS[owners[i]]),-i-1)
func setup_ui():
 o.add_child(hud)
 hud.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
 hud.offset_left=-650
 hud.offset_right=650
 hud.offset_top=-84
 hud.offset_bottom=-19
 hud.alignment=BoxContainer.ALIGNMENT_CENTER
 info=o.label("",o.ink,21)
 info.add_theme_stylebox_override("normal",o.box("101c1ef5","52615c"))
 hud.add_child(info)
 hud.add_child(o.button(camp_button," Засада ",ambush))
 hud.add_child(o.button(Button.new()," Снабжение ",council.bind(-2)))
 o.add_child(exit_button)
 exit_button.position=Vector2(18,97)
 o.button(exit_button," Отход ",leave)
 o.add_child(veil)
 veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 veil.color=Color("090e1577")
 veil.hide()
 o.add_child(pop)
 pop.set_anchors_preset(Control.PRESET_CENTER)
 pop.offset_left=-495
 pop.offset_right=495
 pop.offset_top=-288
 pop.offset_bottom=288
 pop.add_theme_stylebox_override("panel",o.box("101b1dfc","aa8c5c"))
 var wrap=VBoxContainer.new()
 pop.add_child(wrap)
 var bar=HBoxContainer.new()
 wrap.add_child(bar)
 bar.alignment=BoxContainer.ALIGNMENT_CENTER
 for item in [["Королевства",-1],["Снабжение",-2],["Хроника",-3]]:
  bar.add_child(o.button(Button.new()," "+item[0]+" ",council.bind(item[1])))
 bar.add_child(o.button(Button.new()," Закрыть ",close))
 var sc=ScrollContainer.new()
 sc.size_flags_vertical=Control.SIZE_EXPAND_FILL
 wrap.add_child(sc)
 sc.add_child(body)
 body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 pop.hide()
func blocks(pt):
 if at_war:return exit_button.visible and exit_button.get_global_rect().has_point(pt)
 return pop.visible or hud.get_global_rect().has_point(pt)
func close():
 pop.hide()
 veil.hide()
 o.speed(pause_rate if not campaign_end else 0)
 refresh()
func row(caption,action="",callback=Callable()):
 var line=HBoxContainer.new()
 body.add_child(line)
 var title=o.label("   "+caption,o.ink,22)
 title.custom_minimum_size.y=50
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 line.add_child(title)
 if action!="":line.add_child(o.button(Button.new()," "+action+" ",callback))
func council(idx=-1):
 if not pop.visible:pause_rate=maxi(0,o.RATES.find(w.rate))
 o.speed(0)
 pop.show()
 veil.show()
 hud.hide()
 for c in body.get_children():
  body.remove_child(c)
  c.queue_free()
 body.get_parent().scroll_vertical=0
 if campaign_end:
  row("Армия уничтожена. Кампания завершена.","Заново",func():w.get_tree().reload_current_scene())
  return
 if idx==-1:
  row("Эрдан   ·   столица Эрдхольм   ·   день %d"%day)
  for side in [1,2]:
   var war=hostile(0,side)
   row("%s   ·   %+d   ·   %s"%[KINGDOM[side],ties[0][side],"война" if war else "мир"],"Мир за 55 мон." if war else "Объявить войну",diplomacy.bind(side))
  row("Варгард и Лиора   ·   "+("война" if hostile(1,2) else "мир"))
  row("Вольные волки   ·   враждебны всем")
  row("Война начинается при −50. Сопровождение улучшает отношения.")
  row("Коснись земли для марша. Метки открывают действия.")
 elif idx==-2:
  row("Запасы %d   ·   расход %d в день   ·   голод %d%%"%[ceili(rations),needs(),int(hunger*25)])
  row("Казна %d   ·   налог +%d   ·   жалованье %d   ·   долг %d"%[coins,6+6*owners.slice(3).count(0),wages(),debt])
  row("Скорость %.1f   ·   обзор до %.1f   ·   сутки 60 с при 1×"%[pace(hero),radius(hero)])
  row("Пехота %d   ·   лучники %d   ·   конница %d"%hero.units)
  var town=-1
  for i in POS.size():
   if hero.pos.distance_to(POS[i])<5. and not hostile(0,owners[i]):town=i
  if town>=0:market(town)
  else:row("Подойди к мирному поселению на расстояние до 5.")
  if debt:row("Невыплата снижает скорость и мораль.","Погасить",repay)
  row("За доставку каравана платят 36 монет.")
 elif idx==-3:
  for n in news:row(n)
 elif idx>=100:
  var town=idx-100
  row(TOWNS[town]+"   ·   "+KINGDOM[owners[town]]+"   ·   "+("столица" if town<3 else "деревня"))
  if town>=3 and hostile(0,owners[town]):row("Захват — удерживай деревню 14 с силами от 12 бойцов.")
  row("Расстояние %.1f"%hero.pos.distance_to(POS[town]),"Марш",march.bind(POS[town]))
  if hero.pos.distance_to(POS[town])<5. and not hostile(0,owners[town]):market(town)
 else:
  var v=agents[idx]
  row(v.title+"   ·   "+KINGDOM[v.side])
  if v.kind=="армия":row("Еда на %.1f дн.   ·   задолженность %d"%[v.supplies,v.arrears])
  if v.kind=="караван":
   row("45 еды   →   "+TOWNS[v.dest])
   if not hostile(0,v.side):row("Держись в пределах 6 до прибытия.","Сопровождать",track.bind(idx,true))
  else:
   row("Пехота %d   ·   лучники %d   ·   конница %d"%v.units)
   if hostile(0,v.side):row("Вражеский отряд","Перехватить",track.bind(idx,false))
   else:row("Мирные отношения")
func market(i):
 row(TOWNS[i]+"   ·   запас "+str(stock[i]),"30 еды за 12",purchase.bind(i))
 if saved.size():
  row("Лечение раненых за 15 монет","Лечить",restore.bind(false))
  row("До 12 пехотинцев, 7 лучников и 4 всадников","Нанять за 28",restore.bind(true))
func restore(recruit):
 var cost=28 if recruit else 15
 if coins<cost:
  row("Недостаточно денег.")
  return
 var changed=false
 for i in 3:
  if recruit:
   var amount=mini(hero.base[i]-hero.units[i],[12,7,4][i])
   for j in amount:
    var f=p.crowd.Foot.new(hero.pos,Vector2.UP,next_uid)
    f.title=p.FIRST[next_uid%20]+" "+p.LAST[(next_uid/20)%20]
    f.skill=30+(next_uid*7)%29
    f.leadership=18+(next_uid*11)%40
    f.hp=[3,2,4][i]
    f.max_hp=f.hp
    saved[i].append(f)
    hero.units[i]+=1
    next_uid+=1
    changed=true
  else:
   for f in saved[i]:
    if f.hp<f.max_hp:
     f.hp=f.max_hp
     f.wounds=0
     changed=true
 if changed:
  coins-=cost
  council(-2)
 else:row("Состав полный." if recruit else "Нет раненых.")

func purchase(i):
 if coins<12 or stock[i]<30:
  row("Недостаточно денег или припасов.")
  return
 coins-=12
 stock[i]-=30
 rations+=30
 council(-2)
func repay():
 var n=mini(debt,coins)
 debt-=n
 coins-=n
 council(-2)
func diplomacy(i):
 if hostile(0,i):
  if coins<55:
   row("Недостаточно монет для перемирия.")
   return
  coins-=55
  relation(0,i,-10-ties[0][i])
 else:relation(0,i,-75-ties[0][i])
 council()
func track(idx,guard):
 cancel()
 if guard:escort=idx
 else:pursuit=idx
 hero.hidden=false
 ai=0.
 close()
 o.hint("Сопровождение" if guard else "Перехват")
func march(dest):
 if pop.visible:close()
 if move_to(hero,dest):
  escort=-1
  pursuit=-1
  o.hint("Марш  ·  Выбери скорость" if not w.rate else "Марш")
 else:o.hint("Нет пути. Укажи свободную землю.")
func ambush():
 if hero.path.size() or hero.hidden or escort>=0 or pursuit>=0:
  cancel()
  hero.hidden=false
  return
 hero.hidden=true
 o.hint("Засада  ·  Враг обнаружит тебя вблизи")
func select_at(pt):
 for h in hits:
  if h[0].has_point(pt):
   var idx=h[1]
   if idx==0:council(-2)
   elif idx<0:council(99-idx)
   else:council(idx)
   return
 for u in agents:
  if u.node.visible and project(u.pos).distance_to(pt)<24.:
   council(u.idx if u!=hero else -2)
   return
 march(o.ground_point(pt))
func center():
 w.follow=-1
 w.target=hero.pos
 w.width=69.

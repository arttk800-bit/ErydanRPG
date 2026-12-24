extends Control
const Realm=preload("res://realm.gd")
const LAND=preload("res://land.webp")
const EMBLEM=preload("res://crest.svg")
const TITLE=preload("res://Serif.ttf")
const INK=Color("111919f9")
const GOLD=Color("efc48b")
const LINE=Color("976f42")
const PALE=Color("f9ebce")
const MUTED=Color("c4bca7")
const SEA=Color("66d9c6")
const RED=Color("ff9070")
const FLAGS=[Color("15534e"),Color("7d3026")]
const OWN=[SEA,RED]
const CONFIG="user://preferences.cfg"
const TAX=["Мягкие","Обычные","Высокие"]
var world=Realm.new()
var prefs={"auto_pause":true,"save":true,"detail":true,"borders":true,"fps":60,"debug":false,"speed":1}
var mode="main"
var previous="main"
var load_from="main"
var boxes=[]
var unit=0
var site=0
var playing=false
var speed=1
var grain=0
var amount=10
var page=0
var info=""
var notice=""
var notice_t=0.0
var cells=[]
var slots={}
var last_save=0
var pointer=-9
var origin=Vector2.ZERO
var W:float
var H:float
var mid:Vector2
var field:Rect2
var S:
 get:return world.s
var army:
 get:return S.armies[unit]

func _ready():
 get_tree().quit_on_go_back=false
 var cfg=ConfigFile.new()
 if cfg.load(CONFIG)==OK:
  for k in prefs:prefs[k]=cfg.get_value("options",k,prefs[k])
 Engine.max_fps=prefs.fps
 speed=prefs.speed
 for i in 10:cells.append(territory(i))
 read_slots()
 layout()
 resized.connect(layout)

func layout():
 W=size.x
 H=size.y
 mid=size/2
 field=Rect2(0,93,W,H-211)
 queue_redraw()

func _notification(what):
 if what==NOTIFICATION_WM_GO_BACK_REQUEST:back()
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  pointer=-9
  if in_game():
   playing=false
   if prefs.save:save_slot("auto")

func in_game():
 return not S.is_empty() and mode not in ["main","new"] and not (mode=="settings" and previous=="main") and not (mode=="load" and load_from=="main")

func file(slot):return "user://"+slot+".realm"

func read_slot(slot):
 var f=FileAccess.open(file(slot),FileAccess.READ)
 if not f:return {}
 var data=f.get_var(false)
 if typeof(data)!=TYPE_DICTIONARY or data.get("schema",0)!=1:return {}
 var a=data.get("state",{})
 if typeof(a)!=TYPE_DICTIONARY or not a.has_all(["towns","armies","news","cars","day","money","stocks","seed","tax","time","end"]):return {}
 if a.towns.size()!=10 or a.armies.size()!=4:return {}
 return a

func read_slots():
 for slot in ["auto","manual"]:
  slots[slot]=read_slot(slot)

func save_slot(slot):
 if S.is_empty():return false
 S.seed=world.rng.state
 var path=file(slot)
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if not f:return false
 f.store_var({"schema":1,"state":S})
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 if not ok or DirAccess.rename_absolute(path+".tmp",path)!=OK:return false
 slots[slot]=S.duplicate(true)
 last_save=S.day
 return true

func open_slot(slot):
 var data=read_slot(slot)
 if data.is_empty():
  toast("Нет доступного сохранения")
  return
 world.s=data
 world.rng.state=data.seed
 enter_map()

func enter_map():
 playing=false
 speed=prefs.speed
 unit=0
 site=0
 last_save=S.day
 world.important=false
 show_mode("game" if S.end<0 else "end")

func show_mode(to):
 mode=to
 boxes.clear()
 pointer=-9
 queue_redraw()

func back():
 match mode:
  "game":show_mode("pause")
  "main":get_tree().quit()
  "settings":show_mode(previous)
  "load":show_mode(load_from)
  "market","confirm":show_mode("site")
  "new":show_mode("main")
  "end":show_mode("main")
  "overwrite","home":show_mode("pause")
  _:show_mode("game")

func toast(msg):
 notice=msg
 notice_t=2.8
 queue_redraw()

func _process(dt):
 if notice_t>0:
  notice_t-=dt
  queue_redraw()
 if mode=="game" and playing:
  var left=minf(dt,.15)*speed/4.0
  while left>.00001:
   var step=minf(left,.04)
   world.tick(step)
   left-=step
   if world.important and prefs.auto_pause:
    playing=false
    world.important=false
    break
  world.important=false
  if prefs.save and S.day-last_save>=3:
   if not save_slot("auto"):toast("Автосохранение не удалось")
  if S.end>=0:
   if prefs.save:save_slot("auto")
   playing=false
   show_mode("end")
  queue_redraw()
 elif prefs.debug and mode=="game":queue_redraw()

func territory(index):
 var poly=[Vector2.ZERO,Vector2(1942,0),Realm.DIM,Vector2(0,809)]
 var a=Realm.POS[index]
 for j in 10:
  if j==index:continue
  var b=Realm.POS[j]
  var normal=b-a
  var center=(a+b)*.5
  var next=[]
  for k in poly.size():
   var p=poly[k-1]
   var q=poly[k]
   var u=(p-center).dot(normal)
   var v=(q-center).dot(normal)
   if (u<=0)!=(v<=0):next.append(p.lerp(q,u/(u-v)))
   if v<=0:next.append(q)
  poly=next
 return poly

func screen(p):return field.position+p/Realm.DIM*field.size
func pos(i):return screen(Realm.POS[i])

func label(txt,p,sz=24,c=PALE,align=0,serif=false,maxwidth=0):
 var font=TITLE if serif else ThemeDB.fallback_font
 var width=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 if maxwidth>0 and width>maxwidth:
  sz=maxi(13,int(sz*maxwidth/width))
  width=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var base=(p+Vector2(-width*.5*(1-align),sz*.33)).round()
 draw_string_outline(font,base,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,3,Color("00000088"))
 draw_string(font,base,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func panel(rect,c=INK,border=LINE):
 draw_rect(rect,c)
 draw_rect(rect,border,false,1.6)

func btn(txt,p,w,id,active=false,h=66,disabled=false):
 var rect=Rect2(p-Vector2(w,h)*.5,Vector2(w,h))
 var bg=Color("1a2425") if not active else Color("23504b")
 panel(rect,Color("1b2020") if disabled else bg,Color("3e4340") if disabled else GOLD if active else LINE)
 if active:draw_rect(rect.grow(-5),Color("c4a26a73"),false,1)
 label(txt,p,25,Color("808379") if disabled else GOLD if active else PALE,0,false,w-22)
 if not disabled:boxes.append([rect,id])

func tile(p,dim):
 var rect=Rect2(p-dim/2,dim)
 panel(rect,Color("11191afe"),GOLD)
 draw_rect(rect.grow(-7),Color("715437"),false,1.2)
 for a in [-1,1]:
  for b in [-1,1]:diamond(p+(dim*.5-Vector2(8,8))*Vector2(a,b),5,GOLD)

func diamond(p,r,c):
 draw_colored_polygon([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)],c)

func main():
 draw_texture_rect(LAND,Rect2(Vector2.ZERO,size),false,Color("bfb4a6"))
 draw_rect(Rect2(Vector2.ZERO,size),Color("0b141650"))
 var w=clampf(W*.365,510,640)
 draw_rect(Rect2(0,0,w,H),Color("101819f2"))
 draw_line(Vector2(w,0),Vector2(w,H),LINE,2)
 draw_line(Vector2(w-9,0),Vector2(w-9,H),LINE)
 var x=w*.5
 var y=mid.y
 draw_texture_rect(EMBLEM,Rect2(x-43,y-315,86,86),false)
 label("Э Й Р Д А Н",Vector2(x,y-179),54,PALE,0,true)
 label("К  О  Р  О  Н  А",Vector2(x,y-120),24,GOLD)
 for k in [-1,1]:draw_line(Vector2(x+k*126,y-120),Vector2(x+k*184,y-120),LINE,2)
 for i in 4:
  btn(["Новая игра","Загрузить игру","Настройки","Выход из игры"][i],Vector2(x,y-35+i*84),376,["new","load","settings","quit"][i],i==0,70)
 label("0.1.0     •     Долина Ирмы",Vector2(x,y+293),20,MUTED)
 label("В Е Л И Я",Vector2(w+(W-w)*.14,H*.34),28,PALE,0,true)
 label("Н О Р Д",Vector2(w+(W-w)*.72,H*.64),28,PALE,0,true)

func town_art(i):
 var p=pos(i)
 var t=S.towns[i]
 var col=OWN[t.side]
 var stone=Color("d4bd91")
 var shadow=Color("594536")
 var roof=Color("94462b") if t.side else Color("395862")
 var tall=i%5 in [0,2,3]
 draw_set_transform(p,0,Vector2(1,.4))
 draw_circle(Vector2.ZERO,42 if tall else 31,Color("191912a1"))
 draw_set_transform(Vector2.ZERO)
 if prefs.detail:
  for j in range(-1,2):
   var q=p+Vector2(j*(21 if tall else 16),-3+absi(j)*6)
   var h=38 if tall and j==0 else 24 if tall else 16 if j==0 else 12
   var w=12 if tall else 10
   draw_rect(Rect2(q.x-w-1,q.y-h-1,w*2+2,h+2),Color("231e17"))
   draw_rect(Rect2(q.x-w,q.y-h,w*2,h),stone)
   draw_rect(Rect2(q.x+2,q.y-h,w-2,h),shadow)
   for k in [-1,1]:
    draw_rect(Rect2(q.x+k*5-1,q.y-h+5,3,5),Color("271d19"))
   if i%5==2:
    for k in range(-1,2):draw_rect(Rect2(q.x+k*9-3,q.y-h-5,6,6),stone)
   else:
    draw_colored_polygon([q+Vector2(-w-4,-h),q+Vector2(0,-h-14),q+Vector2(w+4,-h)],roof)
    draw_line(q+Vector2(-w-4,-h),q+Vector2(0,-h-14),GOLD,1.5)
   if j==0:draw_rect(Rect2(q.x-4,q.y-10,8,11),Color("372b22"))
 else:diamond(p-Vector2(0,14),22,col)
 var flag=p+Vector2(0,-54 if tall else -32)
 draw_line(flag,flag-Vector2(0,18),INK,3)
 draw_colored_polygon([flag-Vector2(0,19),flag+Vector2(26,-11),flag-Vector2(0,3)],col)
 var nameplate=Rect2(p.x-75,p.y+9,150,35)
 panel(nameplate,FLAGS[t.side],col)
 label(Realm.NAMES[i],p+Vector2(0,26),21,PALE,0,false,143)
 if t.burn>0:label("Огонь %d"%t.burn,p+Vector2(0,60),20,RED)
 boxes.append([Rect2(p.x-79,p.y-62,158,112),"site"+str(i)])

func army_point(u):
 if u.road.size():return screen(world.point(u))
 var delta=Vector2(-74 if u.side==0 else 74,-30)
 for v in S.armies:
  if v.id<u.id and v.n>0 and v.loc==u.loc and v.road.is_empty():delta.x*=-1
 return pos(u.loc)+delta

func draw_map():
 draw_texture_rect(LAND,field,false,Color("d8d1c5"))
 if prefs.borders:
  for i in 10:
   var shape=PackedVector2Array()
   for p in cells[i]:shape.append(screen(p))
   var c=OWN[S.towns[i].side]
   draw_colored_polygon(shape,Color(c,.13))
   shape.append(shape[0])
   draw_polyline(shape,Color(c,.62),2,true)
 for e in Realm.EDGES:
  var pts=PackedVector2Array()
  for p in world.road(e[0],e[1]):pts.append(screen(p))
  draw_polyline(pts,Color("372817a0"),5,true)
  draw_polyline(pts,Color("f3d9a577"),2,true)
 for u in S.armies:
  if u.road.size()>0 and u.n>0:
   var line=PackedVector2Array()
   for p in u.road:line.append(screen(p))
   draw_polyline(line,INK,6)
   draw_polyline(line,OWN[u.side],3)
 for i in 10:town_art(i)
 for car in S.cars:
  var p=screen(world.point(car))
  draw_circle(p,19,INK)
  draw_rect(Rect2(p.x-12,p.y-8,24,13),GOLD)
  for k in [-1,1]:draw_circle(p+Vector2(7*k,7),4,OWN[car.side])
 for u in S.armies:
  if u.n==0:continue
  var p=army_point(u)
  var color=GOLD if u.id==unit else OWN[u.side]
  var shape=[p+Vector2(-29,-25),p+Vector2(29,-25),p+Vector2(25,11),p+Vector2(0,30),p+Vector2(-25,11)]
  draw_colored_polygon(shape,FLAGS[u.side])
  shape.append(shape[0])
  draw_polyline(shape,color,3,true)
  label(str(u.n),p-Vector2(0,1),24,PALE)
  if u.task==3:label("Засада",p+Vector2(0,-42),17,GOLD)
  boxes.append([Rect2(p-Vector2(32,32),Vector2(64,64)),("army"+str(u.id)) if u.side==0 else "enemy"+str(u.id)])

func status(u):
 if u.n==0:return "Разбит • собрать"
 if u.road.size():return Realm.TYPES[u.task]+" → "+Realm.NAMES[u.goal]
 if u.busy>0:return "Отдых • %d дн."%ceili(u.busy)
 return Realm.TYPES[u.task]+" • "+Realm.NAMES[u.loc]

func top():
 draw_rect(Rect2(0,0,W,93),INK)
 draw_line(Vector2(0,91),Vector2(W,91),LINE,2)
 btn("Меню",Vector2(101,46),141,"pause")
 btn("День %d"%S.day,Vector2(279,46),176,"council")
 for i in 4:
  var x=454+i*(W-850)/4
  label(["Казна","Зерно","Лес","Железо"][i],Vector2(x,26),19,MUTED)
  label(str(S.money[0] if not i else S.stocks[0][i-1]),Vector2(x,61),27,GOLD)
 btn("Пауза" if playing else "Пуск",Vector2(W-336,46),138,"play",not playing)
 for i in 3:
  var n=[1,3,6][i]
  btn("×"+str(n),Vector2(W-219+81*i,46),74,"speed"+str(n),speed==n)
 draw_rect(Rect2(0,H-118,W,118),INK)
 draw_line(Vector2(0,H-118),Vector2(W,H-118),LINE,2)
 for i in 2:
  var u=S.armies[i]
  var p=Vector2(160+287*i,H-58)
  var rect=Rect2(p-Vector2(138,44),Vector2(276,88))
  panel(rect,Color("214443") if unit==i else INK,GOLD if unit==i else LINE)
  label(Realm.TROOPS[i]+"   ·   "+str(u.n),p-Vector2(0,17),25,PALE)
  label(status(u),p+Vector2(0,17),20,MUTED,0,false,258)
  boxes.append([rect,"army"+str(i)])
 var x=(590+W-226)*.5
 label("ВЕСТИ     •     "+("Время идёт" if playing else "Время остановлено"),Vector2(x,H-82),19,SEA if playing else GOLD)
 label(S.news[0],Vector2(x,H-42),22,PALE,0,false,W-847)
 boxes.append([Rect2(594,H-113,W-836,108),"news"])
 btn("Королевство",Vector2(W-128,H-59),218,"council",false,78)
 if prefs.debug:
  panel(Rect2(4,96,358,37))
  label("%d FPS    ·    Обозы %d    ·    %02d ч"%[Engine.get_frames_per_second(),S.cars.size(),int(S.time*24)],Vector2(183,114),20)

func head(text):
 tile(mid,Vector2(1030,580))
 label(text,mid-Vector2(0,222),34,GOLD,0,true,810)
 btn("Назад",mid+Vector2(416,-223),137,"back",false,60)
 draw_line(mid+Vector2(-463,-174),mid+Vector2(463,-174),LINE)

func row(y,left,right,color=PALE):
 label(left,mid+Vector2(-450,y),24,MUTED,1,false,420)
 label(right,mid+Vector2(450,y),24,color,-1,false,461)

func site_view():
 var t=S.towns[site]
 var own=t.side==0
 var free=army.n>0 and army.busy<=0 and army.road.is_empty()
 var same=army.loc==site
 var blocked=not same and world.route(army.loc,site,0).is_empty()
 head(Realm.KIND[site%5]+"  •  "+Realm.NAMES[site])
 row(-133,"Владение   ·   "+Realm.LANDS[t.side],"%d жителей    •    Верность %d"%[t.people,t.loyal],OWN[t.side])
 row(-82,"Гарнизон %d    •    Всего защитников %d"%[t.guard,world.defense(site)],"Склад   ·   "+Realm.GOODS[Realm.YIELD[site]]+" × "+str(t.cache))
 row(-31,"Укрепления   "+str(t.level)+" / 3","Простой %d дн."%t.burn if t.burn else "Добыча %s   +%d / день"%[Realm.GOODS[Realm.YIELD[site]],int((Realm.RATE[site]+t.level*2)*(.5 if t.loyal<35 else 1))])
 draw_line(mid+Vector2(-455,8),mid+Vector2(455,8),LINE)
 var u=army
 row(46,Realm.TROOPS[unit]+"   •   "+str(u.n),"Путь закрыт. Захвати соседнюю землю." if blocked else status(u),RED if blocked else SEA)
 if own:
  label("Укрепление стоит 75 монет и 18 леса. Даёт 6 защитников и +2 к добыче.",mid+Vector2(0,109),23,MUTED)
  btn("Идти сюда",mid+Vector2(-313,200),284,"move",false,76,not free or same or blocked)
  btn("Укрепить",mid+Vector2(0,200),284,"build",false,76,t.level==3)
  btn("Торговать",mid+Vector2(313,200),284,"market",true,76,t.burn>0)
 else:
  label("Лазутчики вернутся через %d дн."%t.spy if t.spy else "Кража стоит 18 монет. Шанс %d%%. При провале гарнизон усилится."%world.odds(site),mid+Vector2(0,103),22,MUTED)
  btn("Украсть",mid+Vector2(-313,200),284,"steal",false,76,t.spy>0 or t.cache<=0)
  btn("Набег",mid+Vector2(0,200),284,"raid",false,76,not free or blocked)
  btn("Захватить",mid+Vector2(313,200),284,"conquer",true,76,not free or blocked)

func market_view():
 head("Рынок  •  "+Realm.NAMES[site])
 for i in 3:btn(Realm.GOODS[i],mid+Vector2((i-1)*303,-118),280,"goods"+str(i),grain==i)
 var price=world.price(site,grain)
 row(-42,"В запасе   %d"%S.stocks[0][grain],"Казна   %d"%S.money[0],GOLD)
 row(5,"Цена за единицу","Покупка %d   /   Продажа %d"%[price+2,price])
 var dest=5 if S.towns[5].side==1 else world.home(1)
 var path=world.paths[site*10+dest]
 var danger=false
 for u in S.armies:
  if u.side==1 and u.task==3 and u.n>=8 and u.loc in path and u.loc!=dest:danger=true
 label(("Засада на пути" if danger else "Путь до рынка")+"  •  "+Realm.NAMES[dest]+"  •  %d дн. в одну сторону"%ceili(world.length(world.road(site,dest))/127),mid+Vector2(0,55),23,RED if danger else MUTED)
 btn("−",mid+Vector2(-156,117),104,"less",false,56,amount<=5)
 label(str(amount)+" шт.",mid+Vector2(0,117),28)
 btn("+",mid+Vector2(156,117),104,"more",false,56,amount>=50)
 btn("Купить   −%d"%((price+2)*amount),mid+Vector2(-221,210),411,"buy",false,72)
 btn("Продать   +%d"%(price*amount),mid+Vector2(221,210),411,"sell",true,72)

func army_view():
 var u=army
 head(Realm.TROOPS[unit]+"   •   %d бойцов"%u.n)
 row(-121,"Приказ",status(u),SEA)
 row(-61,"Пополнение   +10 человек","56 монет и 6 железа")
 var on_route=u.road.size()>0
 if on_route:row(-1,"До прибытия","%d дн."%ceili((world.length(u.road)-u.distance)/155))
 else:row(-1,"Место набора",Realm.NAMES[u.loc if u.n>0 else world.home(0)])
 label("Засада перехватывает вражеские обозы. Нужно 8 бойцов.",mid+Vector2(0,67),23,MUTED)
 label("Для похода нужен путь через свои земли до границы с целью.",mid+Vector2(0,111),23,GOLD)
 btn("Пополнить",mid+Vector2(-316,206),280,"recruit",false,72,on_route or u.busy>0 or u.n>110)
 if on_route:btn("Отозвать",mid+Vector2(0,206),280,"recall",false,72,u.loc==u.goal)
 else:btn("Снять засаду" if u.task==3 else "В засаду",mid+Vector2(0,206),280,"ambush",false,72,u.n<8 or u.busy>0)
 btn("К карте" if on_route or u.busy>0 or u.n==0 else "Выбрать цель",mid+Vector2(316,206),280,"back",true,72)

func council():
 head("Совет Велии")
 var n=0
 var total=0
 for t in S.towns:
  if t.side==0:
   n+=1
   total+=t.people
 var cost=world.upkeep(0)
 row(-125,"Под властью Велии","%d из 10 земель   •   %d жителей"%[n,total],SEA)
 row(-74,"Налоги   +%d в день"%cost[0],"Жалованье   −%d    •    Зерно   −%d"%[cost[1],cost[2]])
 var income=0
 for t in S.towns:
  if t.side==0 and t.loyal<30 and t.burn<=0:income-=3
 row(-22,"Неповиновение   %d монет"%income,"Баланс казны   %+d в день"%(cost[0]-cost[1]+income),GOLD)
 for i in 3:btn(TAX[i],mid+Vector2((i-1)*303,61),284,"tax"+str(i),i==S.tax)
 label(["Верность +3 в день. Доход ниже.","Верность +1 в день.","Верность −2 в день. Ниже 35 добыча падает вдвое."][S.tax],mid+Vector2(0,133),23,MUTED)
 btn("Караваны",mid+Vector2(-226,213),414,"cars")
 btn("Летопись",mid+Vector2(226,213),414,"news")

func options():
 head("Настройки")
 var values=["Вкл." if prefs.auto_pause else "Выкл.","Вкл." if prefs.save else "Выкл.","×"+str(prefs.speed),"Подробно" if prefs.detail else "Просто","Вкл." if prefs.borders else "Выкл.",str(prefs.fps),"Вкл." if prefs.debug else "Выкл."]
 for j in 7:
  var y=-130+j*59
  label(["Игра   /   Пауза при событиях","Игра   /   Автосохранение","Игра   /   Начальная скорость","Графика   /   Поселения","Графика   /   Границы земель","Графика   /   Лимит кадров","Отладка   /   FPS и счётчики"][j],mid+Vector2(-435,y),24,PALE,1)
  btn(values[j],mid+Vector2(294,y),280,"option"+str(j),false,51)

func overlay():
 draw_rect(Rect2(Vector2.ZERO,size),Color("030909a7"))
 boxes.clear()
 match mode:
  "settings":options()
  "site":site_view()
  "market":market_view()
  "army":army_view()
  "council":council()
  "new":
   tile(mid,Vector2(900,392))
   label("Долина Ирмы",mid-Vector2(0,137),38,GOLD,0,true)
   label("Ты правишь Велией. Удержи западный берег и подчини все 10 земель.",mid-Vector2(0,58),23,PALE,0,false,839)
   label("Начни с выбора отряда и цели. Время запускается кнопкой «Пуск».",mid-Vector2(0,10),23,MUTED,0,false,839)
   label("Новая кампания заменит автосохранение." if not slots.auto.is_empty() and prefs.save else "Ручное сохранение останется доступно.",mid+Vector2(0,40),22,RED)
   btn("Назад",mid+Vector2(-196,122),353,"back")
   btn("Начать правление",mid+Vector2(196,122),353,"begin",true)
  "load":
   head("Загрузить игру")
   for k in 2:
    var key=["auto","manual"][k]
    var save=slots[key]
    var title=["Автосохранение","Ручное сохранение"][k]
    if save.is_empty():title+="    •    Пусто"
    else:title+="    •    День %d    •    Казна %d"%[save.day,save.money[0]]
    btn(title,mid+Vector2(0,-65+k*127),850,key,false,93,save.is_empty())
   label("Загрузка заменит текущий ход кампании.",mid+Vector2(0,191),21,MUTED)
  "pause":
   tile(mid,Vector2(607,562))
   label("Игра приостановлена",mid-Vector2(0,217),31,GOLD,0,true)
   for i in 5:btn(["Продолжить","Сохранить игру","Загрузить игру","Настройки","Главное меню"][i],mid+Vector2(0,-133+i*88),454,["back","save","load","settings","home"][i],i==0)
  "home","overwrite":
   tile(mid,Vector2(820,300))
   label("Заменить ручное сохранение?" if mode=="overwrite" else "Выйти в главное меню?",mid-Vector2(0,87),33,GOLD,0,true)
   label("Предыдущий ручной слот будет заменён." if mode=="overwrite" else ("Прогресс сохранится автоматически." if prefs.save else "Несохранённый прогресс будет потерян."),mid-Vector2(0,16),23)
   btn("Отмена",mid+Vector2(-170,76),301,"pause")
   btn("Сохранить" if mode=="overwrite" else "Выйти",mid+Vector2(170,76),301,"write" if mode=="overwrite" else "leave",true)
  "confirm":
   var raid=info=="raid"
   head("Набег" if raid else "Захват земли")
   row(-115,Realm.TROOPS[unit]+"   •   "+str(army.n),Realm.NAMES[site]+"   •   "+str(world.defense(site))+" защитников")
   row(-52,"Время в пути","%d дн."%ceili(world.length(world.road(army.loc,site,0))/155))
   label("Забрать запасы и до 42 монет, затем вернуться." if raid else "Разбить защитников и оставить до 8 бойцов в гарнизоне.",mid+Vector2(0,21),25)
   label("Производство остановится на пять дней." if raid else "Новая земля начнёт платить налоги. Верность будет низкой.",mid+Vector2(0,72),23,MUTED)
   label("Подкрепление может изменить исход боя.",mid+Vector2(0,117),21,RED)
   btn("Отдать приказ",mid+Vector2(0,210),465,"issue",true)
  "cars","news":
   var history=mode=="news"
   head("Летопись" if history else "Караваны")
   var items=S.news if history else S.cars
   if items.is_empty():label("Сейчас на дорогах нет караванов.",mid)
   for j in 6:
    var idx=j+page*6
    if idx>=items.size():break
    var e=items[idx]
    var line=e if history else "%s   •   %s   •   %s × %d   •   %d дн."%[Realm.LANDS[e.side],"Закупка" if e.buy else "Продажа",Realm.GOODS[e.g],e.n,ceili((world.length(e.road)-e.distance)/127)]
    label(line,mid+Vector2(-446,-126+j*52),23,PALE if j%2==0 else MUTED,1,false,893)
   btn("Раньше",mid+Vector2(164,210),275,"older",false,58,(page+1)*6>=items.size())
   btn("Позже",mid+Vector2(-164,210),275,"newer",false,58,page==0)
  "end":
   tile(mid,Vector2(810,342))
   label("Долина объединена" if S.end==0 else "Последняя земля потеряна",mid-Vector2(0,96),37,GOLD,0,true)
   label("Правление длилось %d дн."%S.day,mid-Vector2(0,13),26)
   btn("Главное меню",mid+Vector2(0,87),380,"finish",true)

func _draw():
 boxes.clear()
 if in_game():
  draw_map()
  top()
 else:main()
 if mode not in ["game","main"]:overlay()
 if notice_t>0:
  var y=H-41
  panel(Rect2(mid.x-453,y-31,906,62))
  label(notice,Vector2(mid.x,y),23,GOLD,0,false,880)

func dispatch(task):
 if world.order(unit,site,task):
  playing=true
  world.important=false
  show_mode("game")
 else:toast("Приказ недоступен. Проверь отряд.")

func action(id):
 notice_t=0
 var n=int(id.right(1)) if id.right(1).is_valid_int() else -1
 if id.begins_with("site"):
  site=n
  show_mode("site")
 elif id.begins_with("army"):
  unit=n
  show_mode("army")
 elif id.begins_with("enemy"):
  var u=S.armies[n]
  toast(Realm.TROOPS[n]+"   •   "+status(u))
 elif id.begins_with("tax"):
  S.tax=n
  world.news("Налоги • "+TAX[n])
 elif id.begins_with("option"):
  var k=["auto_pause","save","speed","detail","borders","fps","debug"][n]
  if k=="fps":
   prefs.fps=30 if prefs.fps==60 else 60
   Engine.max_fps=prefs.fps
  elif k=="speed":prefs.speed={1:3,3:6,6:1}[prefs.speed]
  else:prefs[k]=not prefs[k]
  var cfg=ConfigFile.new()
  for key in prefs:cfg.set_value("options",key,prefs[key])
  if cfg.save(CONFIG)!=OK:toast("Не удалось записать настройки")
 elif id.begins_with("speed"):
  speed=n
  playing=true
 elif id.begins_with("goods"):grain=n
 else:
  match id:
   "quit":get_tree().quit()
   "new","home","pause","council","market":show_mode(id)
   "back":back()
   "load":
    read_slots()
    load_from=mode
    show_mode("load")
   "auto","manual":open_slot(id)
   "settings":
    previous=mode
    show_mode(id)
   "begin":
    world.fresh()
    enter_map()
    if prefs.save and not save_slot("auto"):toast("Не удалось записать игру")
   "play":playing=not playing
   "save":
    if slots.manual.is_empty():action("write")
    else:show_mode("overwrite")
   "write":
    if save_slot("manual"):
     show_mode("pause")
     toast("Игра сохранена")
    else:toast("Не удалось записать игру")
   "leave":
    if prefs.save and not save_slot("auto"):
     toast("Не удалось сохранить. Запиши игру вручную.")
     return
    show_mode("main")
   "finish":
    if prefs.save:save_slot("auto")
    show_mode("main")
   "news","cars":
    page=0
    show_mode(id)
   "older":page+=1
   "newer":page=maxi(0,page-1)
   "recruit":
    if not world.recruit(unit):toast("Нужны деньги, железо и хотя бы 60 жителей")
    else:toast(S.news[0])
   "ambush":
    army.task=4 if army.task==3 else 3
    world.news(Realm.TROOPS[unit]+" • "+status(army))
    show_mode("game")
   "recall":
    world.recall(unit)
    show_mode("game")
    playing=true
   "move":dispatch(0)
   "raid","conquer":
    info=id
    show_mode("confirm")
   "issue":dispatch(2 if info=="raid" else 1)
   "build":
    if world.improve(site):toast(S.news[0])
    else:toast("Не хватает монет или леса")
   "steal":
    if world.steal(site):toast(S.news[0])
    else:toast("Нужно 18 монет и доступный склад")
   "more":amount=mini(50,amount+5)
   "less":amount=maxi(5,amount-5)
   "buy","sell":
    if world.caravan(0,site,grain,amount,id=="buy"):
     show_mode("game")
     playing=true
    else:toast("Проверь казну и запасы")
 queue_redraw()

func pointer_event(idx,p,down,cancel=false):
 if down and pointer==-9:
  pointer=idx
  origin=p
 elif not down and pointer==idx:
  pointer=-9
  if cancel or origin.distance_to(p)>31:return
  for i in range(boxes.size()-1,-1,-1):
   if boxes[i][0].has_point(p):
    action(boxes[i][1])
    return

func _input(e):
 if e is InputEventScreenTouch:pointer_event(e.index,e.position,e.pressed,e.canceled)
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:pointer_event(-2,e.position,e.pressed)
 elif e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:back()

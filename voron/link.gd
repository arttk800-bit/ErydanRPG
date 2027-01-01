extends CanvasLayer
const Valley=preload("res://valley.gd")
const PORT=27427
const BASE=Vector2(443.,456.)
const START=Vector2(442.5,455.5)
const LANDING=BASE+Vector2(-.226,.012)
var looks=[{"body":0,"hair":0,"axe":true},{"body":1,"hair":0,"axe":false}]
var pos=[LANDING,BASE+Vector2(.046,.02)]
var goal=pos.duplicate()
var shown=pos.duplicate()
var paths=[[],[]]
var names=["Мирон","Рада"]
var world
var hunt
var valley=Valley.new()
var grid=AStarGrid2D.new()
var role=0
var mine=0
var guest=0
var peer
var countdown=0.
var tick=0.
var panel=PanelContainer.new()
var status
var notice
var ttl=0.
var nick=Button.new()
var ip=LineEdit.new()
var head=[]
var tap=Vector2.ZERO
var single=false
var last_order=0
var rider=[false,false]
var stable=[LANDING+Vector2(.012,.053),BASE+Vector2(.055,.042)]
var clock=0.
var lit=[false,false,false,false]
var cut=0
var wood=0
var work=[0.,0.]
var pending=[-1,-1]
var action=Button.new()
var locals=["Савва","Ася","Данила","Вера"]
var walking
var mounted_grid
func say(msg):
 notice.text=msg
 ttl=3.
@rpc("authority","call_remote","reliable")
func announce(msg:String):say(msg)
func tell(msg):
 say(msg)
 if guest:announce.rpc_id(guest,msg)
func interact(k):
 if role==2:
  if countdown<=0:use.rpc_id(1,k)
 else:perform(mine,k)
@rpc("any_peer","call_remote","reliable")
func use(k:int):
 if role!=1 or guest==0 or multiplayer.get_remote_sender_id()!=guest:return
 if Time.get_ticks_msec()-last_order<140:return
 last_order=Time.get_ticks_msec()
 perform(1,k)
func perform(i,k):
 if k>=1000:
  hunt.understory.collect(i,k-1000)
  return
 if k<0 or k>22:return
 if valley.people[i].loaded or valley.people[i].motion in ["Lift","Lower"]:
  say("Сначала положи груз")
  return
 if k==0 and rider[i]:
  paths[i]=[]
  pending[i]=-1
  work[i]=0.
  goal[i]=pos[i]
  stable[i]=pos[i]
  rider[i]=false
  return
 if k>=17 and k<=20:
  tell(locals[k-17]+" • "+valley.npcs[k-17].profession+" • "+["Лошади ждут на площади. У каждого своя.","Дрова для печи можно нарубить у рощи.","У нас четыре дома. Коснись крыши, чтобы войти.","На лошади до опушки быстрее."][k-17])
  return
 if k==21:return
 if rider[i]:
  tell("Сначала спешься")
  return
 var dest
 if k==0:dest=stable[i]
 elif k<=4:dest=valley.huts[k-1].p+Vector2(0,.015)
 elif k<=8:
  var h=valley.huts[k-5]
  if valley.room(pos[i])!=k-5:return
  dest=h.p+Vector2(0,.065)
 elif k<9+Valley.GROVE.size():
  if cut & (1<<(k-9)):return
  dest=valley.spot(Valley.GROVE[k-9]+Vector2(0,-1.))
 elif k==22:
  var room=valley.room(pos[i])
  if room<0:return
  if not lit[room]:
   if wood<=0:
    tell("Для очага нужны дрова. Сруби дерево у площади.")
    return
   wood-=1
  lit[room]=not lit[room]
  tell(("Очаг горит" if lit[room] else "Огонь потушен")+" • Дрова "+str(wood))
  return
 else:return
 route(i,dest)
 if goal[i].distance_to(dest)<.001:pending[i]=k
func complete(i,dt):
 var k=pending[i]
 if k<0 or not paths[i].is_empty():return
 if k>=50 and k<62:
  var j=(k-50)/3
  var slot=(k-50)%3
  pending[i]=-1
  if valley.shops[j].local(pos[i]).distance_to(Valley.Smithy.POINTS[slot+1])<.08:
   valley.people[i].rotation.y=0.
   play_job(valley.people[i],Valley.Smithy.JOBS[slot],-2-j)
  return
 if k==40:
  pending[i]=-1
  if pos[i].distance_to(valley.card_seat())<.001:
   valley.people[i].rotation.y=0.
   open_table()
  return
 if k>=23:
  var a=valley.people[i]
  var job=valley.trades.NAMES[k-23]
  a.rotation.y=0.
  if job in valley.trades.LOADS:
   a.cargo=job
   a.act("Lower")
   a.timer=.67
   a.player.speed_scale=1.72
   a.equip("")
   picking=true
  else:
   play_job(a,job)
  pending[i]=-1
  return
 if k==0:
  valley.people[i].cancel()
  rider[i]=true
  stable[i]=pos[i]
 elif k>=9:
  var bit=1<<(k-9)
  if (cut & bit)==0:
   if role==0:
    pending[i]=-1
    valley.people[i].rotation.y=PI
    play_job(valley.people[i],"Chop",k-9)
    return
   work[i]+=dt
   if work[i]<2.33:return
   cut|=bit
   wood+=3
   tell(names[i]+" • Дерево срублено. Дрова "+str(wood))
  work[i]=0.
 pending[i]=-1

var job_name=""
var job_tree=-1
var job_time=0.
func play_job(a,n,idx=-1):
 a.act(n)
 job_name=n
 job_tree=idx
 job_time=maxf(1.4,a.player.current_animation_length*(2 if n in ["Saw","Forge","Pump","Mine","Chop"] else 1))
 a.timer=job_time+.2
func step_job(dt):
 if job_name=="":return
 var a=valley.people[mine]
 if a.motion!=job_name or not paths[mine].is_empty() or role!=0 or pending[mine]!=-1:
  if a.motion==job_name:a.cancel()
  job_name=""
  return
 job_time-=dt
 if job_time>0:return
 var n=job_name
 job_name=""
 a.cancel()
 if n=="Chop":cut|=1<<job_tree
 if n in ["Chop","Split"]:wood+=3
 if n=="Pump":valley.trades.heat=3
 if n=="Forge":valley.trades.heat=0
 if job_tree<=-2:
  var shop=valley.shops[-job_tree-2]
  if n=="Quench":shop.stock()
  say({"Pump":"Угли разгорелись","Forge":"Заготовка откована","Quench":"Закалённый клинок на полке"}[n])
  return
 valley.trades.produce(n,3)
 say({"Chop":"Брёвна","Split":"Дрова","Saw":"Доски","Mine":"Руда","Forge":"Сталь","Pump":"Жар","Quench":"Клинки"}[n]+"  +3")
func go_table():
 if role!=0 or rider[mine] or valley.people[mine].loaded or picking or valley.trades.pending_drop!="":
  say("К столу можно подойти пешком без груза в одиночной игре")
  return
 actions.hide()
 lab.hide()
 var p=valley.card_seat()
 if valley.room(pos[mine])!=2:
  var gate=valley.huts[2].p+Vector2(0,.065)
  route(mine,gate)
  if goal[mine].distance_to(gate)<.001:
   var entry=path_between(gate,p,walking)
   if not entry.is_empty():
    paths[mine].append_array(entry)
    goal[mine]=p
 else:route(mine,p)
 if goal[mine].distance_to(p)>.001:
  say("Нет прохода к столу")
  return
 pending[mine]=40
 focus_actor()
 say("Идём к столу в постоялом дворе")
var tavern
var table_btn
func open_table():
 if role!=0 or tavern or pos[mine].distance_to(valley.card_seat())>.001 or picking or valley.trades.pending_drop!="":
  say("Стол доступен в одиночной игре после завершения действия")
  return
 lab.hide()
 actions.hide()
 tavern=preload("res://tavern.gd").new()
 world.add_child(tavern)
 tavern.setup(self)
var way=Control.new()
func draw_way():
 if world.stick:
  way.draw_circle(world.tap,67,Color("0b191b72"),true,-1,true)
  way.draw_arc(world.tap,67,0,TAU,48,Color("fff1bbc0"),2,true)
  way.draw_circle(world.tap+world.aim*57,23,Color("ebd298dd"),true,-1,true)
 for i in valley.markers.size():
  var m=valley.markers[i]
  if (world.stick and i==mine) or not m.visible or world.span>1.8:continue
  if world.camera.is_position_behind(m.position):continue
  var c=screen_at(m.position)
  var radius=clampf(.0045*way.size.x/world.camera.size,9.,44.)
  var pts=PackedVector2Array()
  for j in 57:
   var a=j*TAU/56.
   pts.append(c+Vector2(cos(a),sin(a)*sin(world.view_tilt))*radius)
  way.draw_polyline(pts,Color(Valley.COLORS[i]),2.6,true)
func setup(w):
 add_child(way)
 way.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 way.mouse_filter=Control.MOUSE_FILTER_IGNORE
 way.draw.connect(draw_way)
 world=w
 layer=3
 read_looks()
 world.vp.add_child(valley)
 valley.setup(w)
 grid.region=Rect2i(0,0,401,101)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for rect in valley.blockers:
  var origin=cell(rect.position)
  for x in range(-1,ceili(rect.size.x*100)+2):
   for y in range(-1,ceili(rect.size.y*100)+2):
    var at=origin+Vector2i(x,y)
    if rect.has_point(START+Vector2(at)*.01):grid.set_point_solid(at)
 walking=grid
 grid=AStarGrid2D.new()
 grid.region=walking.region
 grid.diagonal_mode=walking.diagonal_mode
 grid.update()
 for h in valley.huts:
  var r=h.area.grow(.006)
  grid.fill_solid_region(Rect2i(cell(r.position),Vector2i((r.size*100.).ceil())+Vector2i.ONE))
 for shop in valley.shops:
  grid.fill_solid_region(Rect2i(cell(valley.spot(shop.center))-Vector2i(4,3),Vector2i(9,7)))
 var riding=grid
 grid=walking
 mounted_grid=riding
 for x in range(0,200):
  for y in 101:
   var c=Vector2i(x,y)
   if world.shore.depth(START+Vector2(c)*.01)>.74:mounted_grid.set_point_solid(c)

 var ui=w.options
 notice=ui.label("",ui.gold,21)
 notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
 notice.add_theme_constant_override("outline_size",6)
 notice.add_theme_color_override("font_outline_color",Color("10191a"))
 add_child(notice)
 notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
 notice.offset_left=-340
 notice.offset_right=340
 notice.offset_top=96
 notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 var bar=HBoxContainer.new()
 add_child(bar)
 bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
 bar.offset_left=-222
 bar.offset_right=222
 bar.offset_top=-83
 bar.offset_bottom=-24
 bar.alignment=BoxContainer.ALIGNMENT_CENTER
 bar.add_theme_constant_override("separation",8)
 bar.add_child(ui.button(nick,"  Мирон  ",swap))
 bar.add_child(ui.button(Button.new(),"  Кузницы  ",shops_page))
 bar.add_child(ui.button(Button.new(),"  По сети  ",toggle))
 add_child(action)
 ui.button(action,"В седло",context)
 action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
 action.offset_left=-222
 action.offset_right=-24
 action.offset_top=-84
 action.offset_bottom=-24
 for i in 3:
  var label=ui.label(names[i] if i<2 else "Липки",Color(Valley.COLORS[i]) if i<2 else Color("f6dc9c"),19)
  label.mouse_filter=Control.MOUSE_FILTER_IGNORE
  label.add_theme_constant_override("outline_size",6)
  label.add_theme_color_override("font_outline_color",Color("10191a"))
  add_child(label)
  head.append(label)
 add_child(panel)
 panel.set_anchors_preset(Control.PRESET_CENTER)
 panel.offset_left=-308
 panel.offset_right=308
 panel.offset_top=-183
 panel.offset_bottom=183
 var bg=ui.box("101a1afa","a68b5c")
 for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:bg.set_content_margin(side,18)
 panel.add_theme_stylebox_override("panel",bg)
 var list=VBoxContainer.new()
 list.custom_minimum_size.x=580
 list.add_theme_constant_override("separation",12)
 panel.add_child(list)
 list.add_child(ui.label("Вдвоём по Wi-Fi",ui.gold,28))
 status=ui.label("Оба устройства должны быть в одной сети.",ui.ink,20)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 status.custom_minimum_size=Vector2(560,60)
 list.add_child(status)
 list.add_child(ui.button(Button.new(),"Создать игру",host))
 var row=HBoxContainer.new()
 list.add_child(row)
 ip.placeholder_text="IPv4 ведущего"
 ip.add_theme_font_size_override("font_size",23)
 ip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 ip.max_length=15
 row.add_child(ip)
 row.add_child(ui.button(Button.new(),"  Войти  ",join_game))
 var footer=HBoxContainer.new()
 list.add_child(footer)
 for b in [ui.button(Button.new(),"Отключиться",offline),ui.button(Button.new(),"Закрыть",toggle)]:
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  footer.add_child(b)
 panel.hide()
 init_lab()
 ui.button(upstairs,"Жильё",floor_change)
 add_child(upstairs)
 upstairs.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 upstairs.offset_left=-497;upstairs.offset_right=-315
 upstairs.offset_top=19;upstairs.offset_bottom=91
 upstairs.hide()
 table_btn=ui.button(Button.new()," За стол ",go_table)
 add_child(table_btn)
 table_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 table_btn.offset_left=-455
 table_btn.offset_right=-315
 table_btn.offset_top=19
 table_btn.offset_bottom=91
 hunt=preload("res://hunt.gd").new()
 add_child(hunt)
 hunt.setup(self,bar)
 valley.register_grove()
 multiplayer.peer_connected.connect(connected)
 multiplayer.peer_disconnected.connect(departed)
 multiplayer.connection_failed.connect(failed,CONNECT_DEFERRED)
 multiplayer.server_disconnected.connect(failed,CONNECT_DEFERRED)
func toggle():
 panel.visible=!panel.visible
 single=false
 world.fingers.clear()
 world.reset_pair()
 ip.release_focus()
func swap():
 if role!=0:return
 if job_name!="" or valley.people[mine].loaded or picking or pending[mine]>=23 or valley.trades.pending_drop!="":
  say("Сначала заверши действие")
  return
 mine=1-mine
 if look_menu.visible:show_look(true)
 update_name()
 focus_actor()
func update_name():
 nick.text="  "+names[mine]+"  "
 nick.disabled=role!=0
func focus_actor():
 world.target=shown[mine]
func addresses():
 var found=[]
 for a in IP.get_local_addresses():
  if a.contains(":") or a.begins_with("127.") or not a.is_valid_ip_address():continue
  if a.begins_with("192.168."):found.push_front(a)
  else:found.append(a)
 return ", ".join(found.slice(0,3))
func offline():
 picking=false
 for key in valley.trades.loads:valley.trades.restore(key)
 valley.trades.pending_drop=""
 for a in valley.people:
  a.player.speed_scale=1.
  a.cancel()
 role=0
 guest=0
 countdown=0.
 if peer!=null:
  multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
  peer.close()
  peer=null
  world.options.apply()
 for i in 2:
  paths[i]=[]
  pending[i]=-1
  work[i]=0.
  goal[i]=pos[i]
 status.text="Одиночная игра. Имя внизу переключает героя."
 update_name()
func host():
 offline()
 peer=ENetMultiplayerPeer.new()
 if peer.create_server(PORT,1)!=OK:
  status.text="Не удалось открыть порт. Попробуй ещё раз."
  return
 role=1
 mine=0
 multiplayer.multiplayer_peer=peer
 status.text="Ожидаю второго игрока. Введи на его устройстве IP "+addresses()
 update_name()
 focus_actor()
func join_game():
 var addr=ip.text.strip_edges()
 if not addr.is_valid_ip_address() or addr.contains(":"):
  status.text="Введи IPv4, например 192.168.1.15"
  return
 offline()
 peer=ENetMultiplayerPeer.new()
 if peer.create_client(addr,PORT)!=OK:
  status.text="Не удалось подключиться."
  return
 role=2
 mine=1
 countdown=9.
 multiplayer.multiplayer_peer=peer
 status.text="Подключение…"
 update_name()
func failed():
 if role==0:return
 offline()
 status.text="Нет соединения. Проверь IP и общую сеть Wi-Fi."
 panel.show()
func connected(id):
 if role==1:
  guest=id
  status.text="Рада в игре"
  notice.text="Рада присоединилась"
  ttl=2.
  panel.hide()
 elif role==2 and id==1:
  status.text="Соединение установлено"
  notice.text="Вы играете за Раду"
  ttl=2.
func departed(id):
 if role==1 and id==guest:
  guest=0
  paths[1]=[]
  goal[1]=pos[1]
  status.text="Гость вышел. Для входа используй IP "+addresses()
 elif role==2 and id==1:failed.call_deferred()
func cell(p):
 return Vector2i(((p-START)*100.).round())
func clear_segment(a,b,nav):
 var steps=maxi(1,ceili(a.distance_to(b)/.0018))
 for k in range(1,steps):
  var p=a.lerp(b,float(k)/steps)
  for d in [Vector2(.0014,0),Vector2(-.0014,0),Vector2(0,.0014),Vector2(0,-.0014)]:
   var c=cell(p+d)
   if not nav.is_in_boundsv(c) or nav.is_point_solid(c):return false
 return true
func path_between(a,b,nav):
 if clear_segment(a,b,nav):return [b]
 var nodes=nav.get_id_path(cell(a),cell(b))
 if nodes.is_empty():return []
 var candidates=[]
 for j in range(1,nodes.size()-1):
  if nodes[j]-nodes[j-1]!=nodes[j+1]-nodes[j]:candidates.append(START+Vector2(nodes[j])*.01)
 candidates.append(b)
 var points=[a]
 var i=0
 while i<candidates.size():
  var next=candidates.size()-1
  while next>i and not clear_segment(points.back(),candidates[next],nav):next-=1
  points.append(candidates[next])
  i=next+1
 var path=[]
 for j in range(1,points.size()-1):
  var m=points[j]
  var radius=minf(.005,minf(m.distance_to(points[j-1]),m.distance_to(points[j+1]))*.39)
  var x=m.move_toward(points[j-1],radius)
  var y=m.move_toward(points[j+1],radius)
  if clear_segment(x,y,nav):
   for k in 5:path.append(x.bezier_interpolate(m,m,y,k*.25))
  else:path.append(m)
 path.append(b)
 return path
func route(i,p):
 if not p.is_finite() or not Rect2(START,Vector2(4.,1.)).has_point(p):return
 var a=cell(pos[i])
 var b=cell(p)
 var nav=mounted_grid if rider[i] else grid
 if nav.is_point_solid(b):return
 var nodes=path_between(pos[i],p,nav)
 if nodes.is_empty():return
 pending[i]=-1
 work[i]=0.
 paths[i]=nodes
 goal[i]=p
@rpc("any_peer","call_remote","reliable")
func request(p:Vector2):
 if role!=1 or multiplayer.get_remote_sender_id()!=guest or guest==0:return
 if Time.get_ticks_msec()-last_order<80:return
 last_order=Time.get_ticks_msec()
 route(1,p)
@rpc("authority","call_remote","unreliable_ordered")
func snapshot(a:Vector2,b:Vector2,c:Vector2,d:Vector2,h:float,weather:PackedFloat32Array,state:Array):
 if role!=2:return
 pos=[a,b]
 rider=state[0]
 stable=state[1]
 clock=state[2]
 lit=state[3]
 cut=state[4]
 wood=state[5]
 work=state[6]
 if state.size()>9:hunt.understory.sync(state[8],state[9])
 goal=[c,d]
 if countdown>0:
  countdown=0.
  shown=pos.duplicate()
  panel.hide()
  focus_actor()
 world.hour=h
 var w=world.weather
 w.clock=weather[0]
 w.local_time=weather[1]
 w.rain=weather[2]
 w.snow=weather[3]
 w.gale=weather[4]
 w.cover=weather[5]
 w.wet=weather[6]
 w.ice=weather[7]
 w.green=weather[8]
 w.autumn=weather[9]
 w.accumulation=weather[10]>.5
func order(p):
 if not Rect2(START,Vector2(4.,1.)).has_point(p):
  notice.text="Липки • Тестовый участок • 400 × 100 м"
  ttl=2.3
  return
 if (mounted_grid if rider[mine] else grid).is_point_solid(cell(p)):
  notice.text="Глубокая вода • спешься на берегу" if world.shore.depth(p)>.74 else "Выбери свободное место"
  ttl=1.6
  return
 ttl=0.
 if role==2:
  if countdown<=0:request.rpc_id(1,p)
 else:route(mine,p)
var upstairs=Button.new()
func floor_change():
 if valley.shop_id!=2:return
 var loft=valley.shops[2].loft
 loft.visible=not loft.visible
 upstairs.text="Мастерская" if loft.visible else "Жильё"
func visit(j,enter):
 if rider[mine]:say("Сначала спешься");return
 actions.hide();lab.hide()
 var shop=valley.shops[j]
 if valley.shops[2].loft.visible:floor_change()
 var gate=valley.spot(shop.center+Vector2(0,5.8))
 var front=valley.spot(shop.center+Vector2(0,5.65))
 if not enter:
  order(front)
  say(Valley.Smithy.TITLES[j]+" • Коснись фасада для входа")
  return
 if valley.shop_id==j:
  order(gate)
  return
 order(gate)
 if role==0 and goal[mine].distance_to(gate)<.001:
  goal[mine]=valley.spot(shop.center+Vector2(0,1.56))
  paths[mine].append(goal[mine])
func context():
 if hunt.active():
  hunt.mount()
  return
 if valley.shop_id>=0:
  visit(valley.shop_id,true)
  return
 if valley.inside>=0:interact(valley.inside+5)
 else:interact(0)
func screen_at(point):
 if world.follow.active and world.camera.is_position_behind(point):return Vector2(-10000,-10000)
 return world.camera.unproject_position(point)/Vector2(world.vp.size)*get_viewport().get_visible_rect().size
func pick(screen):
 if hunt.active():
  hunt.pick(screen)
  return
 if valley.shops[2].loft.visible:floor_change();return
 for j in valley.shops.size():
  var shop=valley.shops[j]
  if not shop.visible:continue
  if j==valley.shop_id and role==0 and not valley.people[mine].loaded:
   for k in 3:
    var target=shop.POINTS[k+1]
    var on=shop.position+Vector3(target.x,.8,target.y-.74)*.01
    if screen.distance_to(screen_at(on))<clampf(7./world.span,26.,76.):
     var dest=valley.spot(shop.center+target)
     order(dest)
     if goal[mine].distance_to(dest)<.001:pending[mine]=50+j*3+k
     return
  elif shop.shell.visible:
   var corners=PackedVector2Array()
   for x in [-.039,.039]:
    for z in [-.029,.029]:
     for y in [0.,[.042,.047,.066,.036][j]]:
      var corner=shop.position+Vector3(x,y,z)
      if not world.follow.active or not world.camera.is_position_behind(corner):corners.append(screen_at(corner))
   if corners.size()>=3 and Geometry2D.is_point_in_polygon(screen,Geometry2D.convex_hull(corners)):
    visit(j,true)
    return
 if world.span<1.6:
  if valley.inside>=0:
   if valley.inside==2:
    var center=valley.card_desk.global_position+Vector3.UP*.008
    var quad=PackedVector2Array()
    for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
     quad.append(screen_at(center+Vector3(.015*v.x,0,.009*v.y)))
    if Geometry2D.is_point_in_polygon(screen,quad):
     go_table()
     return
   var stove=valley.huts[valley.inside].stove
   if screen.distance_to(screen_at(valley.foot(stove)+Vector3.UP*.009))<maxf(44.,14./world.span):
    interact(22)
    return
  else:
   if role==0 and not valley.people[mine].loaded:
    var closest=clampf(6./world.span,21.,62.)
    var job=""
    for n in valley.trades.NAMES:
     if n in valley.trades.LOADS:
      for obj in valley.trades.stacks[n]:
       var d=screen.distance_to(screen_at(obj.position+Vector3.UP*.0014))
       if d<closest:
        closest=d
        job=n
        valley.trades.choose_at(n,obj)
      continue
     var at=valley.trades.position_for(n)
     var dist=screen.distance_to(screen_at(at+Vector3.UP*(.002 if n in valley.trades.LOADS else .007)))
     if dist<closest:
      closest=dist
      job=n
    if job!="" and not valley.people[mine].loaded:
     command(job)
     return
   var best=36.
   var key=-1
   for i in valley.npcs.size():
    var d=screen.distance_to(screen_at(valley.npcs[i].position+Vector3.UP*.009))
    if d<best:
     best=d
     key=17+i if i<4 else 40+i
   if key>=40:
    say(valley.npcs[key-40].profession+" • Персонажи → Действия и предметы → Работа")
    return
   if key>=0:
    interact(key)
    return
   for i in 2:
    if not rider[i] and screen.distance_to(screen_at(valley.horses[i].position+Vector3.UP*.01))<maxf(38.,13./world.span):
     if i==mine:interact(0)
     else:say("Это лошадь другого игрока")
     return
   for i in valley.trees.size():
    var tree=valley.trees[i]
    if (cut & (1<<i))!=0:continue
    var trunk=tree.position+Vector3.UP*minf(.032,tree.height*tree.scale.y*.38)
    if tree.visible and screen.distance_to(screen_at(trunk))<maxf(36.,43./world.span):
     interact(9+i)
     return
   for i in valley.huts.size():
    var h=valley.huts[i]
    var delta=(screen-screen_at(Vector3(h.p.x,h.y+.028,h.p.y))).abs()*world.span/get_viewport().get_visible_rect().size.x
    if delta.x<h.area.size.x*.53 and delta.y<.048:
     interact(i+1)
     return
 var cam=world.camera
 var q=screen/get_viewport().get_visible_rect().size*Vector2(world.vp.size)
 var origin=cam.project_ray_origin(q)
 var dir=cam.project_ray_normal(q)
 var p=terrain_hit(origin,dir)
 if p!=null:order(p)
func terrain_hit(origin,dir):
 # Intersect the first visible slope, even if another hillside is behind it.
 var lo=0.
 var far=world.camera.far
 for i in range(1,145):
  var hi=lerpf(0.,far,i/144.)
  var ray=origin+dir*hi
  if ray.y<=valley.foot(Vector2(ray.x,ray.z)).y:
   for j in 11:
    var mid=(lo+hi)*.5
    ray=origin+dir*mid
    if ray.y>valley.foot(Vector2(ray.x,ray.z)).y:lo=mid
    else:hi=mid
   return Vector2(ray.x,ray.z)
  lo=hi
 return null
func _process(dt):
 if hunt.modal.visible or tavern:hunt.understory.button.hide()
 if hunt.modal.visible:return
 if tavern:return
 table_btn.visible=valley.inside==2 and role==0 and not panel.visible and not world.options.opened
 way.queue_redraw()
 valley.lod.begin(world)
 lab_step(dt)
 step_job(dt)
 ttl=maxf(0.,ttl-dt)
 notice.visible=ttl>0. and not panel.visible and not world.options.opened
 if world.options.opened:panel.hide()
 if countdown>0:
  countdown-=dt
  if countdown<=0:failed()
 if role!=2:
  for i in 2:
   var left=minf(dt,.15)*(.099 if rider[i] else [.0135,.009,.061][valley.people[i].mode] if not valley.people[i].loaded else .010)
   var actor=valley.people[i]
   var water_depth=world.shore.depth(pos[i])
   if water_depth>0.:
    left*=lerpf(1.,.51,smoothstep(.0,.8,water_depth))
    if water_depth>.88:left=minf(left,dt*.016)
   if i==0 and hunt.active():left=hunt.travel(dt,left)
   if actor.motion in ["Lift","Lower"]:left=0.
   if not paths[i].is_empty() and (actor.lying or actor.seated or actor.motion in ["Rise","Stand"]):
    if actor.timer<=0. and (actor.lying or actor.seated):actor.sit()
    left=0.
   while left>0. and not paths[i].is_empty():
    var point=paths[i][0]
    var length=pos[i].distance_to(point)
    pos[i]=pos[i].move_toward(point,left)
    left-=length
    if left>=0.:paths[i].pop_front()
   # The final stride would cancel the new axe animation in pose().
   var chopping=role==0 and pending[i]>=9 and pending[i]<9+Valley.GROVE.size()
   if not chopping or shown[i].distance_to(pos[i])<=.0001:complete(i,dt)
  clock+=dt
  tick+=dt
  if guest and tick>=.05:
   tick=0.
   var w=world.weather
   snapshot.rpc_id(guest,pos[0],pos[1],goal[0],goal[1],world.hour,PackedFloat32Array([w.clock,w.local_time,w.rain,w.snow,w.gale,w.cover,w.wet,w.ice,w.green,w.autumn,float(w.accumulation)]),[rider,stable,clock,lit,cut,wood,work,[0.,0.],hunt.understory.totals,hunt.understory.due])
 for i in 2:
  var previous=shown[i]
  shown[i]=shown[i].lerp(pos[i],1.-exp(-22.*dt)) if role==2 else pos[i]
  var displacement=shown[i]-previous
  if displacement.length()>.025:displacement=Vector2.ZERO
  valley.pose(i,shown[i],goal[i],dt,displacement.length()*100.)
  if role!=2 and (displacement.length_squared()>0. or not paths[i].is_empty()) and valley.people[i].motion not in ["Sit","Lie","Lying","Seated","Stand","Rise"]:
   var heading=displacement if displacement.length_squared()>0. else paths[i][0]-shown[i]
   if heading.length_squared()>.000000001:valley.people[i].rotation.y=lerp_angle(valley.people[i].rotation.y,atan2(-heading.x,-heading.y),1.-exp(-dt*(8. if rider[i] else 16.)))
  if rider[i]:valley.horses[i].rotation.y=valley.people[i].rotation.y
 world.sync_view(dt)
 var prev=valley.inside
 var oldshop=valley.shop_id
 valley.scene_step(dt)
 upstairs.visible=valley.shop_id==2 and not world.options.opened and not panel.visible
 if oldshop!=valley.shop_id and valley.shop_id>=0:
  say(Valley.Smithy.TITLES[valley.shop_id])
  upstairs.text="Жильё"
 valley.lod.finish()
 if prev!=valley.inside:
  if valley.inside==2:say("Коснись стола для игры в карты")
  elif valley.inside>=0:say(Valley.PLACES[valley.inside]+" • Коснись очага, чтобы разжечь огонь")
 action.visible=not panel.visible and not world.options.opened and world.span<2.
 hunt.understory.step()
 action.text="Выйти" if valley.inside>=0 or valley.shop_id>=0 else ("Спешиться" if rider[mine] else "В седло")
 for i in 3:
  var at=valley.people[i].position if i<2 else valley.ground(BASE+Vector2(3.*(i-2),-.21))
  var label=head[i]
  label.visible=world.span<(1.85 if i<2 else 16.) and not panel.visible and not world.options.opened
  if world.follow.active and (i==mine or world.camera.is_position_behind(at) or at.distance_to(world.camera.position)>.31):label.visible=false
  if valley.shops[2].loft.visible:label.visible=false
  if i<2 and valley.room(shown[i])!=valley.inside:label.visible=false
  if i==2 and world.span<.85:label.visible=false
  if label.visible:
   var xy=world.camera.unproject_position(at+Vector3.UP*(.023 if i<2 else .07))/Vector2(world.vp.size)*get_viewport().get_visible_rect().size
   label.position=xy-Vector2(label.size.x*.5,32.+(27 if i==1 and world.span>.65 else 0))

 hunt.step(dt)
var lab
var lab_toggle
var crowd=[]
var wanted=0
var count_label
var mode_btn
var fall_btn
var fall_idx=0
var sample_time=0.
var samples=0
var worst=0.
var crowd_center=BASE+Vector2(.06,.245)
const LOOK_FILE="user://travellers.cfg"
var look_menu=VBoxContainer.new()
var normal_menu
var look_buttons={}
func read_looks():
 var cfg=ConfigFile.new()
 cfg.load(LOOK_FILE)
 for i in 2:
  var look=looks[i]
  for k in ["hood","cloak","pack"]:look[k]=bool(cfg.get_value(str(i),k,true))
  look.hair=clampi(int(cfg.get_value(str(i),"hair",0)),0,2)
  look.tone=clampi(int(cfg.get_value(str(i),"tone",0 if i==0 else 3)),0,5)
func show_look(open):
 normal_menu.visible=not open
 look_menu.visible=open
 if not open:return
 var look=looks[mine]
 for k in ["hood","cloak","pack"]:
  look_buttons[k].text={"hood":"Капюшон","cloak":"Плащ","pack":"За спиной"}[k]+("   •   да" if look[k] else "   •   нет")
 look_buttons.hair.text="Причёска   •   "+str(look.hair+1)+" / 3"
 look_buttons.tone.text="Цвет плаща   •   "+["Мёд","Кирпич","Мох","Сталь","Слива","Лён"][look.tone]
func change_look(key):
 var look=looks[mine]
 if key=="hair":
  look.hair=(look.hair+1)%3
  look.hood=false
 elif key=="tone":
  look.tone=(look.tone+1)%6
  look.cloak=true
 else:look[key]=not look[key]
 var actor=valley.people[mine]
 actor.appearance=look.duplicate()
 actor.apply_look()
 var cfg=ConfigFile.new()
 for i in 2:
  for k in look_buttons:cfg.set_value(str(i),k,looks[i][k])
 if cfg.save(LOOK_FILE)!=OK:say("Не удалось сохранить внешний вид")
 show_look(true)
func init_lab():
 var ui=world.options
 lab_toggle=ui.button(Button.new(),"  Персонажи  ",toggle_lab)
 add_child(lab_toggle)
 lab_toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 lab_toggle.offset_left=-302
 lab_toggle.offset_right=-116
 lab_toggle.offset_top=19
 lab_toggle.offset_bottom=91
 lab=PanelContainer.new()
 add_child(lab)
 lab.position=Vector2(18,96)
 var style=ui.box("101a1afa","a68b5c")
 for side in [0,1,2,3]:style.set_content_margin(side,11)
 lab.add_theme_stylebox_override("panel",style)
 var list=VBoxContainer.new()
 lab.add_child(list)
 normal_menu=list
 lab.add_child(look_menu)
 look_menu.add_child(ui.label("Одежда • стиль «Север»",ui.gold,22))
 for k in ["hood","hair","cloak","tone","pack"]:
  look_buttons[k]=ui.button(Button.new(),"",change_look.bind(k))
  look_menu.add_child(look_buttons[k])
 look_menu.add_child(ui.button(Button.new(),"‹   Назад",show_look.bind(false)))
 look_menu.hide()
 list.add_child(ui.button(Button.new(),"Внешность   ›",show_look.bind(true)))
 list.add_theme_constant_override("separation",6)
 list.add_child(ui.button(Button.new(),"Действия и предметы   ›",show_actions))
 list.add_child(ui.label("Нагрузка в Липках",ui.gold,22))
 var row=HBoxContainer.new()
 list.add_child(row)
 for n in [0,25,50,100,200]:
  row.add_child(ui.button(Button.new(),str(n),set_crowd.bind(n)))
 count_label=ui.label("Без дополнительных NPC",ui.ink,19)
 list.add_child(count_label)
 mode_btn=ui.button(Button.new(),"Шаг",cycle_mode)
 list.add_child(mode_btn)
 list.add_child(ui.button(Button.new(),"Сесть / встать",seat_test))
 fall_btn=ui.button(Button.new(),"Регдолл · в реальном времени",fall_test)
 list.add_child(fall_btn)
 list.add_child(ui.button(Button.new(),"Вернуться к герою",focus_actor))
 lab.hide()
 actions=PanelContainer.new()
 actions.position=lab.position
 actions.add_theme_stylebox_override("panel",style)
 add_child(actions)
 var pages=VBoxContainer.new()
 actions.add_child(pages)
 var tabs=HBoxContainer.new()
 pages.add_child(tabs)
 for i in titles.size():
  tabs.add_child(ui.button(Button.new()," "+titles[i]+" ",page.bind(i)))
 pages.add_child(ui.label("Выбери действие",ui.gold,20))
 choices=GridContainer.new()
 choices.columns=2
 pages.add_child(choices)
 pages.add_child(ui.button(Button.new(),"‹   Персонажи",toggle_lab))
 actions.hide()
func toggle_lab():
 show_look(false)
 actions.hide()
 lab.visible=not lab.visible
 single=false
 world.fingers.clear()
 world.reset_pair()
func set_crowd(n):
 wanted=n
 while crowd.size()>n:
  var c=crowd.pop_back()
  if c:c.queue_free()
 reset_sample()
 if n>0:crowd_center=shown[mine]+Vector2(0,-.04)
func reset_sample():
 sample_time=0.
 samples=0
 worst=0.
func test_actor():
 if valley.people[mine].loaded or picking or valley.people[mine].motion in ["Lift","Lower"]:return null
 if role!=0 or rider[mine] or not paths[mine].is_empty() or work[mine]>0:
  say("Для пробы остановись пешком в одиночной игре")
  return null
 focus_actor()
 return valley.people[mine]
func cycle_mode():
 var a=test_actor()
 if a:
  a.cancel()
  a.mode=(a.mode+1)%3
func seat_test():
 var a=test_actor()
 if a:a.sit()
func fall_test():
 var a=test_actor()
 if a:
  a.fall([4,0,1,2,3][fall_idx])
  fall_idx=(fall_idx+1)%5
func lab_step(dt):
 lab_toggle.visible=not panel.visible and not world.options.opened
 if not lab_toggle.visible:lab.hide();actions.hide()
 var a=valley.people[mine]
 if picking and a.motion=="Lower" and a.timer<=dt+.0001:
  a.player.speed_scale=1.
  valley.trades.take(a.cargo)
  a.act("Lift")
 if picking and a.motion not in ["Lift","Lower"]:
  picking=false
  a.player.speed_scale=1.
  if a.motion in ["Idle","Crouch",""]:
   a.loaded=true
   say("Груз в руках • Работа → Положить груз")
  else:valley.trades.restore(a.cargo)
 if valley.trades.pending_drop!="" and a.motion!="Lower":
  valley.trades.put(valley.trades.pending_drop)
  if a.motion in ["Idle","Crouch",""]:
   a.act("Lift")
   a.equip("")
 if lab.visible:
  mode_btn.text="Походка · "+["Шаг","Скрытность","Спринт"][valley.people[mine].mode]
  fall_btn.text="Регдолл · "+["Физика Godot","Вперёд","Назад","Набок","С высоты"][fall_idx]
 if crowd.size()<wanted:
  crowd.resize(wanted)
  reset_sample()
 var lod=valley.lod
 var cols=mini(20,ceili(sqrt(wanted*2.)))
 var budget=3
 for i in crowd.size():
  var c=crowd[i]
  if lod.detail==3:
   if c:
    c.queue_free()
    crowd[i]=null
   continue
  var row=int(i/cols)
  var side=1. if row%2==0 else -1.
  var phase=clock*1.16+i*.018+row*1.7
  var delta=Vector2((i%cols-(cols-1)*.5)*1.24+1.62*sin(phase)*side,(row-(ceilf(float(wanted)/cols)-1)*.5)*1.32)
  var pos3=valley.ground(crowd_center+delta*.01)
  var angle=-PI*.5 if cos(phase)*side>0 else PI*.5
  var visible_near=lod.detail==0 and lod.onscreen(pos3)
  var moving=abs(cos(phase))>.12
  if visible_near and not c and budget>0:
   budget-=1
   c=preload("res://person.gd").new()
   valley.add_child(c)
   c.human(6+i)
   c.scale=Vector3.ONE*.01
   crowd[i]=c
  if not visible_near or not c:
   if c:
    c.visible=false
    c.player.active=false
    if lod.detail!=0:
     c.queue_free()
     crowd[i]=null
   lod.emit_person(pos3,angle,i+6,clock+i*.38197,moving)
   continue
  c.position=pos3
  c.rotation.y=angle
  c.animate(dt,moving,false,true)
 sample_time+=dt
 samples+=1
 worst=maxf(worst,dt)
 if crowd.size()<wanted:count_label.text="NPC   %d / %d"%[crowd.size(),wanted]
 elif sample_time>=1.:
  count_label.text="+%d NPC    %.0f FPS    пик %.0f мс"%[crowd.size(),samples/sample_time,worst*1000.]
  reset_sample()

var picking=false
var actions
var choices
const titles=["Оружие","Магия","Быт","Работа","Кузницы"]
const sets=[
 {"Меч · удар":"Slash","Меч · взмах":"Sweep","Топор":"Axe","Копьё":"Spear","Двуручный меч":"GreatSword","Секира":"GreatAxe","Блок оружием":"Parry","Блок щитом":"Shield","Удар щитом":"Bash","Прямой":"Jab","Кросс":"Cross","Защита руками":"Guard"},
 {"Левой рукой":"CastL","Правой рукой":"CastR","Двумя руками":"CastBoth","Плетение знаков":"Sign"},
 {"Запасы":"Supplies","К карточному столу":"Table","Протянуть руку":"Reach","Сесть / встать":"Sit","Лечь / встать":"Lie","Перевязка":"Dress","Выпить":"Drink","Съесть яблоко":"Eat","Остановиться":"Stop"},
 {"Рубить дерево":"Tree","Колоть дрова":"Split","Взять бревно":"Load","Взять ящик":"Crate","Взять мешок":"Sack","Положить груз":"Drop","Пилить доску":"Saw","Добывать руду":"Mine","Ковать":"Forge","Раздуть горн":"Pump","Закалить сталь":"Quench","К мастерам":"View","Остановиться":"Stop"},
 {"Деревенская":"Shop0","Каменная":"Shop1","Дом кузнеца":"Shop2","Под навесом":"Shop3"}]
func shops_page():
 if panel.visible or world.options.opened:return
 if actions.visible:
  actions.hide()
  return
 lab.hide()
 actions.show()
 page(4)
func show_actions():
 lab.hide()
 actions.show()
 page(0)
func page(i):
 for c in choices.get_children():
  choices.remove_child(c)
  if c:c.queue_free()
 for key in sets[i]:
  var b=world.options.button(Button.new(),key,command.bind(sets[i][key]))
  b.custom_minimum_size=Vector2(211,49)
  b.add_theme_font_size_override("font_size",21)
  choices.add_child(b)
func command(n):
 if n=="Supplies":
  actions.hide()
  say(hunt.understory.inventory())
  return
 if role!=0:
  say("Действия доступны в одиночной игре")
  return
 if n.begins_with("Shop"):visit(int(n.right(1)),false);return
 if n=="Table":go_table();return
 if n=="View":
  actions.hide()
  order(BASE+Vector2(0,.025))
  return
 if rider[mine]:
  say("Сначала спешься")
  return
 var a=valley.people[mine]
 if picking or valley.trades.pending_drop!="" or a.motion in ["Lower","Lift"]:return
 if n=="Stop":
  paths[mine]=[]
  goal[mine]=pos[mine]
  pending[mine]=-1
  work[mine]=0.
  picking=false
  if not a.loaded:a.cancel()
  return
 if a.loaded:
  if n!="Drop":
   say("Сначала положи груз")
   return
  var obj=valley.trades.loads[a.cargo]
  var p=pos[mine]+Vector2(-sin(a.rotation.y),-cos(a.rotation.y))*.006
  var back=pos[mine].distance_to(valley.trades.target(a.cargo))<.002
  if not back and (grid.is_point_solid(cell(p)) or grid.is_point_solid(cell(p+Vector2(0,.0078 if a.cargo=="Load" else .0068)))):
   say("Нужно свободное место для груза")
   return
  if not valley.trades.prepare_drop(a.cargo,Vector2(obj.position.x,obj.position.z) if back else p,obj.rotation.y if back else a.rotation.y):
   say("Здесь уже шесть предметов")
   return
  valley.trades.pending_drop=a.cargo
  a.act("Lower")
  return
 if n=="Drop":
  say("Сначала возьми груз")
  return
 if valley.shop_id>=0 and n in Valley.Smithy.JOBS:
  var shop=valley.shops[valley.shop_id]
  var k=Valley.Smithy.JOBS.find(n)
  actions.hide()
  var dest=valley.spot(shop.center+shop.POINTS[k+1])
  order(dest)
  if goal[mine].distance_to(dest)<.001:pending[mine]=50+3*valley.shop_id+k
  return
 if n=="Tree" or n in valley.trades.NAMES:
  actions.hide()
  focus_actor()
  if n=="Tree":
   var best=INF
   var key=-1
   for i in Valley.GROVE.size():
    var d=pos[mine].distance_to(valley.spot(Valley.GROVE[i]))
    if (cut & (1<<i))==0 and d<best:best=d;key=i
   if key>=0:interact(9+key)
   else:say("В роще больше нет деревьев")
   return
  if n in valley.trades.LOADS:valley.trades.loads[n]=valley.trades.highest(n,valley.trades.loads[n])
  var dest=valley.trades.target(n)
  route(mine,dest)
  if goal[mine].distance_to(dest)<.001:pending[mine]=23+valley.trades.NAMES.find(n)
  else:say("Нет свободного подхода")
  return
 if not paths[mine].is_empty() or work[mine]>0:return
 focus_actor()
 if n in ["Sit","Lie"]:a.sit(n=="Lie")
 elif a.seated or a.lying:a.sit()
 else:a.act(n)

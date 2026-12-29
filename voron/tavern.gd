extends CanvasLayer
const RULES=preload("res://rules.gd")
const SAVE="user://tavern.cfg"
var game=RULES.new()
var ui
var link
var cam=Camera3D.new()
var vp=SubViewport.new()
var table=Node3D.new()
var pieces=Node3D.new()
var hud=Control.new()
var bet=10
var raise_to=0
var kind=0
var wait=0.
var help=false
var cfg=ConfigFile.new()
var seen={}
var dealing=0
var highlights=[]
const DECK=Vector2(127,322)
func setup(l):
 link=l
 ui=l.world.options
 layer=12
 var surround=ColorRect.new()
 add_child(surround)
 surround.color=Color("100f10")
 surround.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 surround.add_child(hud)
 hud.size=Vector2(1440,720)
 hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
 hud.mouse_filter=Control.MOUSE_FILTER_STOP
 var backdrop=TextureRect.new()
 hud.add_child(backdrop)
 backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 vp.own_world_3d=true
 vp.size=Vector2i(1440,720)
 vp.msaa_3d=Viewport.MSAA_2X
 vp.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(vp)
 vp.add_child(table)
 table.add_child(cam)
 table.add_child(pieces)
 backdrop.texture=vp.get_texture()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("100f10")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffebdb")
 env.ambient_light_energy=.67
 cam.environment=env
 var sun=DirectionalLight3D.new()
 table.add_child(sun)
 sun.rotation_degrees=Vector3(-57,32,0)
 sun.light_color=Color("fff0ce")
 sun.light_energy=.96
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=4.
 cfg.load(SAVE)
 game.coins=maxi(0,int(cfg.get_value("table","coins",500)))
 game.dealer=int(cfg.get_value("table","dealer",1))
 link.world.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 link.world.fingers.clear()
 link.world.reset_pair()
 game.seats=clampi(int(cfg.get_value("table","seats",4)),2,6)
 bet=mini(10,maxi(2,game.coins-game.coins%2))
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.keep_aspect=Camera3D.KEEP_WIDTH
 cam.size=1.44
 cam.position=Vector3(0,2,1.5)
 cam.look_at(Vector3.ZERO)
 sun.light_energy=.66
 var desk=preload("res://inn_table.gd").wood()
 table.add_child(desk)
 desk.scale*=.56
 desk.position.y=-.56*preload("res://inn_table.gd").TOP-.005
 sun.light_color=Color("fff2d8")
 sun.light_energy=.46
 env.ambient_light_energy=.74
 refresh()
func save():
 cfg.set_value("table","coins",game.coins)
 cfg.set_value("table","seats",game.seats)
 cfg.set_value("table","dealer",game.dealer)
 cfg.save(SAVE)
func leave():
 save()
 link.world.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 link.tavern=null;link.single=false
 queue_free()
func cylinder(parent,p,r,h,c,n=24):
 var obj=MeshInstance3D.new()
 var m=CylinderMesh.new()
 m.radial_segments=n
 m.rings=1
 m.top_radius=r
 m.bottom_radius=r
 m.height=h
 obj.mesh=m
 obj.position=p
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(c)
 mat.roughness=.65
 obj.material_override=mat
 parent.add_child(obj)
 return obj
func box(x,y,w,h,color):
 var node=Panel.new()
 hud.add_child(node)
 node.position=Vector2(x,y)
 node.size=Vector2(w,h)
 node.add_theme_stylebox_override("panel",ui.box(color,"876c42"))
 return node
func label(msg,x,y,w,sz=23,col="ffe7b4"):
 var l=ui.label(msg,Color(col),sz)
 hud.add_child(l)
 l.position=Vector2(x,y)
 l.size=Vector2(w,42)
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.add_theme_constant_override("outline_size",4)
 l.add_theme_color_override("font_outline_color",Color("110e0d"))
 return l
func button(msg,x,y,w,fn,accent=false):
 var b=ui.button(Button.new(),msg,fn)
 b.add_theme_font_size_override("font_size",21)
 hud.add_child(b)
 b.position=Vector2(x,y)
 b.size=Vector2(w,58)
 if accent:b.add_theme_stylebox_override("normal",ui.box("714421","ffc665"))
 return b
func pile(x,y,count):
 if count<=0:return
 var columns=mini(4,ceili(count/12.))
 for col in columns:
  var h=mini(12,count-col*12)
  var p=Vector3((x-720.+(col-(columns-1)*.5)*42.)*.001,0,(y-360.)*.00125)
  for i in h:
   cylinder(pieces,p+Vector3.UP*(i*.006),.021,.0058,"b8732c" if i%2 else "a65516",20)
  var top=p+Vector3.UP*(h*.006-.002)
  cylinder(pieces,top,.021,.001,"e4a749")
  cylinder(pieces,top+Vector3.UP*.001,.017,.001,"865124")
  cylinder(pieces,top+Vector3.UP*.002,.011,.001,"cda65a",6)
func spread(cards,x,y,w,hide=99,step=0.):
 if not step:step=w+9.
 for i in cards.size():
  var id=cards[i]
  var p=Vector2(x+(i-(cards.size()-1)*.5)*step,y)
  var show_id=52 if i>=hide else id
  var size=Vector2(w,w*1.4)
  var frame=Panel.new()
  hud.add_child(frame)
  frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var lit=show_id in highlights
  var style=ui.box("202024","ffcf5a" if lit else "261e19")
  style.set_border_width_all(4 if lit else 1)
  style.shadow_size=9 if lit else 5
  style.shadow_color=Color("e7ad426b" if lit else "00000084")
  style.shadow_offset=Vector2(1,4)
  frame.add_theme_stylebox_override("panel",style)
  frame.size=size+Vector2(8,8)
  frame.pivot_offset=frame.size*.5
  frame.position=p-frame.pivot_offset
  var card=TextureRect.new()
  frame.add_child(card)
  card.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  card.size=size;card.position=Vector2(4,4);card.mouse_filter=Control.MOUSE_FILTER_IGNORE
  card.texture=load("res://faces/"+str(show_id)+".svg")
  if id<52 and (not seen.has(id) or seen[id]!=show_id):
   var t=frame.create_tween()
   var dest=frame.position
   if not seen.has(id):
    frame.position=DECK-frame.pivot_offset;frame.rotation=-.38;frame.scale=Vector2.ONE*.56
    t.tween_interval(.054*dealing)
    t.tween_property(frame,"position",dest,.245).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    t.parallel().tween_property(frame,"rotation",0.,.245)
    t.parallel().tween_property(frame,"scale",Vector2.ONE,.245)
   else:
    frame.scale.x=.025
    t.tween_property(frame,"scale:x",1.,.24)
   dealing+=1
  seen[id]=show_id
func choose(k):
 kind=k;game.note="";game.pockets=[];game.pot=0;seen.clear();refresh()
func change(n):
 game.seats=clampi(game.seats+n,2,6);choose(kind)
func wager(n):
 bet=clampi(bet+n,2,maxi(2,game.coins-game.coins%2));refresh()
func deal():
 if game.coins<bet:return
 seen.clear();game.new_round(kind,bet);advance()
func advance():
 if game.done:bet=mini(bet,maxi(2,game.coins-game.coins%2))
 save()
 raise_to=game.minimum() if kind==0 else 0
 wait=.66 if not game.done and game.turn!=0 else 0.
 refresh()
 if wait>0:wait+=dealing*.06
func poker(a):
 game.poker(a,raise_to);advance()
func black(a):
 game.blackjack(a);advance()
func increase(n):
 raise_to=clampi(raise_to+n,game.minimum(),game.ceiling());refresh()
func info():
 help=not help;refresh()
func replenish():
 game.coins=500;bet=10;save();refresh()
func refresh():
 vp.render_target_update_mode=SubViewport.UPDATE_ONCE
 for child in hud.get_children().slice(1):
  hud.remove_child(child);child.queue_free()
 for child in pieces.get_children():
  pieces.remove_child(child);child.queue_free()
 dealing=0;highlights=[]
 box(0,0,1440,76,"0b191bfa")
 button("Холдем",18,9,184,choose.bind(0),kind==0).disabled=not game.done
 button("Блэкджек",212,9,178,choose.bind(1),kind==1).disabled=not game.done
 label("Кошель   "+str(game.coins),409,16,237)
 label(("Банк   "+str(game.pot)) if kind==0 else ("Ставка   "+str(game.bets.reduce(func(a,b):return a+b) if game.pockets else bet)),661,16,196)
 button("Правила",1055,9,174,info)
 button("Выйти",1240,9,178,leave)
 for i in 4:
  var deck=TextureRect.new()
  hud.add_child(deck);deck.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  deck.texture=preload("res://faces/52.svg")
  deck.position=DECK-Vector2(38,49)-Vector2(i,3*i);deck.size=Vector2(76,106)
 var live=not game.pockets.is_empty()
 var ranks=""
 if live and kind==0 and game.board.size()>=3:
  var who=game.winners[0] if game.done and game.reveal and game.winners else 0
  var all_cards=game.pockets[who]+game.board
  highlights=game.best_five(all_cards)
  ranks=game.title(game.rank7(all_cards))
 for i in range(1,game.seats):
  var x=720.+(i-game.seats*.5)*minf(307.,1140./maxi(1,game.seats-2))
  var now=live and not game.done and kind==0 and game.turn==i
  var name="Дилер" if kind==1 and i==1 else game.names[i]
  var status=""
  if live:
   if kind==0:
    name+=("  • D" if game.dealer==i else "")+"   "+str(game.stacks[i])
    status=game.actions[i]+("  "+str(game.paid[i]) if game.paid[i] else "")
    if game.done and i in game.winners:status="Выигрыш"
   elif i!=1 or game.done:
    status=str(game.total(game.pockets[i]))+" очк."
    if i>1 and game.done:status+="  "+("%+d"%game.guest_net[i])
  box(x-113,79,226,36,"11201eef" if not now else "603815ff")
  label(name,x-129,75,258,21,"ffba41" if now else "fff0c7")
  if live:
   var hide=99 if game.reveal else (0 if kind==0 else (1 if i==1 else 99))
   if kind==1 or not game.folded[i]:
    spread(game.pockets[i],x,160,62.,hide,minf(68.,157./maxi(1,game.pockets[i].size()-1)))
   if kind==0 and game.paid[i]:pile(x+102,191,mini(12,game.paid[i]))
   if status:box(x-93,209,186,31,"101b1bcc")
   label(status,x-120,203,240,19)
  else:spread([100+i*2,101+i*2],x,171,61.,0)
 if not live:
  label("Постоялый двор",325,282,790,40)
  label("Техасский холдем   •   Без лимита" if kind==0 else "Блэкджек   •   До 21 очка",300,338,840,24)
  spread([91,92],720,478,93.,0)
  pile(930,494,bet)
 elif kind==0:
  spread(game.board,720,318,94.)
  pile(1100,355,game.pot)
  label("Банк "+str(game.pot),1002,371,217,21)
  if not ranks and game.hand[0]%13==game.hand[1]%13:ranks="Карманная пара";highlights=game.hand
  spread(game.hand,720,487,104.)
  label(ranks,858,456,362,25,"ffcf67")
  label("Вы"+("  • D" if not game.dealer else "")+"   /   "+str(game.paid[0]),296,466,279,21)
 else:
  for j in game.hands.size():
   var x=720+(j-(game.hands.size()-1)*.5)*562
   var cards=game.hands[j]
   spread(cards,x,391,111.,99,minf(117.,399./maxi(1,cards.size()-1)))
   pile(x,526,game.bets[j])
   label(("Ход  •  " if j==game.slot and not game.done else "")+str(game.total(cards))+" очк.",x-163,255,326)
 box(0,578,1440,142,"0f191bfe")
 if game.done:
  label(game.note if game.note else "Выберите число мест за столом и размер "+("большого блайнда" if not kind else "ставки"),5,581,1430,22)
  button("−",62,638,72,change.bind(-1)).disabled=game.seats<=2
  label("Мест   "+str(game.seats),134,643,142)
  button("+",278,638,72,change.bind(1)).disabled=game.seats>=6
  button("−",429,638,72,wager.bind(-2))
  label(str(bet),501,643,117)
  button("+",626,638,72,wager.bind(2))
  button("+10",713,638,108,wager.bind(10))
  if game.coins<2:button("Новый кошель",977,638,333,replenish,true)
  else:button("Раздать",977,638,333,deal,true).disabled=game.coins<bet
 else:
  label("Выход • потеря ставки",1140,534,286,18)
  if kind==0:
   var tip="Ходит "+game.names[game.turn] if wait else ("Уравняйте ставку или сбросьте карты" if game.due() else "Чек • продолжить бесплатно")
   label(RULES.STREETS[game.street]+"   /   "+game.logline+"   /   "+tip,0,582,1440,21)
   if not wait:
    button("Пас",75,636,145,poker.bind("fold"))
    button("Колл  "+str(game.due()) if game.due()>0 else "Чек",234,636,194,poker.bind("call"),true)
    if game.can_raise():
     button("−",492,636,70,increase.bind(-bet))
     button("До  "+str(raise_to),574,636,190,poker.bind("raise"),true)
     button("+",776,636,70,increase.bind(bet))
     button("½ банка",862,636,168,increase.bind(maxi(1,game.pot/2)))
     button("Ва-банк",1060,636,261,func():raise_to=game.ceiling();poker("raise"))
  elif kind==1:
   label("Рука %d   •   %d очк.   •   Ставка %d"%[game.slot+1,game.total(game.hand),game.bets[game.slot]],0,580,1440)
   button("Ещё карту",260,636,210,black.bind("hit"),true)
   button("Хватит",487,636,210,black.bind("stand"))
   button("Удвоить",714,636,210,black.bind("double")).disabled=not game.can_double()
   button("Разделить",941,636,210,black.bind("split")).disabled=not game.can_split()
 if help:
  box(0,76,1440,644,"060a0cce").mouse_filter=Control.MOUSE_FILTER_STOP
  box(150,119,1140,445,"101e20ff")
  var tips=["У каждого две карты. Составьте лучшую пятёрку с общими картами.","D — раздающий. МБ и ББ — обязательные малый и большой блайнды.","Пас — сбросить карты. Колл — уравнять. Чек — пропустить ход без доплаты.","«До» задаёт итоговую ставку за улицу. При ва-банке возможны побочные банки.","Золотом выделена ваша комбинация, после вскрытия — комбинация победителя.","По силе • старшая, пара, две пары, тройка, стрит, флеш, фулл-хаус, каре, стрит-флеш."] if not kind else ["Наберите больше дилера и не превысьте 21. Остальные гости играют против него.","Туз даёт 1 или 11. Валет, дама и король дают 10. Блэкджек платит 3 к 2.","Дилер добирает до 17. При равенстве ставка возвращается.","Удвоить — внести вторую ставку и взять ровно одну карту.","Две карты одного ранга можно разделить один раз за вторую ставку.","Разделённые тузы получают по одной карте."]
  for i in tips.size():label(tips[i],165,145+48*i,1110,21)
  button("Понятно",565,473,310,info,true)
func _process(dt):
 if wait>0 and not help:
  wait-=dt
  if wait<=0:
   game.bot_poker()
   advance()

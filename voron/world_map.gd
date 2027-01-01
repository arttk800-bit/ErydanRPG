extends CanvasLayer
# The atlas owns its camera. Gameplay, including network updates, stays live.
var w
var launch=Button.new()
var sheet=Control.new()
var view=TextureRect.new()
var viewport:SubViewport
var cam:Camera3D
var atlas=preload("res://atlas.gd").new()
var terrain=ShaderMaterial.new()
var center=Vector2(768,512)
var span=0.
var touches={}
var start=Vector2.ZERO
var dragged=false
var pin=Vector2.INF
var info=Label.new()
var hero=Vector2.INF
var last_size=Vector2.ZERO
var marker=Control.new()

func setup(world):
 w=world
 layer=8
 add_child(launch)
 w.options.button(launch,"Карта",open)
 launch.set_anchors_preset(Control.PRESET_CENTER_TOP)
 launch.offset_left=-64
 launch.offset_right=64
 launch.offset_top=19
 launch.offset_bottom=83
 add_child(sheet)
 sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 sheet.hide()
 sheet.add_child(view)
 view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 view.gui_input.connect(gesture)
 sheet.add_child(marker)
 marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
 marker.draw.connect(paint)
 var row=HBoxContainer.new()
 sheet.add_child(row)
 row.position=Vector2(22,18)
 row.add_theme_constant_override("separation",10)
 for pair in [["  Вернуться  ",close],["  Герой  ",locate],["  Весь мир  ",fit],["−",scale_map.bind(1.7)],["+",scale_map.bind(.59)],["  Снять метку  ",clear_pin]]:
  row.add_child(w.options.button(Button.new(),pair[0],pair[1]))
 sheet.add_child(info)
 info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 info.offset_left=24
 info.offset_top=-56
 info.mouse_filter=Control.MOUSE_FILTER_IGNORE
 info.add_theme_font_size_override("font_size",24)
 info.add_theme_constant_override("outline_size",7)

func build():
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(viewport)
 view.texture=viewport.get_texture()
 cam=Camera3D.new()
 viewport.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.keep_aspect=Camera3D.KEEP_WIDTH
 cam.rotation.x=-PI*.5
 cam.far=400.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("213344")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d9e8ee")
 env.ambient_light_energy=.62
 cam.environment=env
 var sun=DirectionalLight3D.new()
 viewport.add_child(sun)
 sun.rotation=Vector3(-.84,-.8,0.)
 var land=MeshInstance3D.new()
 viewport.add_child(land)
 land.mesh=w.map_grid
 land.custom_aabb=w.land.custom_aabb
 terrain=w.mat.duplicate()
 terrain.set_shader_parameter("local_grid",false)
 terrain.set_shader_parameter("pixel_cell",0.)
 terrain.set_shader_parameter("realism",false)
 terrain.set_shader_parameter("daylight",1.)
 terrain.set_shader_parameter("sun",sun.basis.z)
 terrain.set_shader_parameter("forest",0.)
 terrain.set_shader_parameter("morph",0.)
 terrain.set_shader_parameter("shade_mode",1)
 var alpine=Image.create_from_data(3072,2048,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://alpine.bin"))
 alpine.generate_mipmaps()
 terrain.set_shader_parameter("alpine",ImageTexture.create_from_image(alpine))
 land.material_override=terrain
 land.name="MapGround"
 var forest=Node3D.new()
 viewport.add_child(forest)
 atlas.setup(forest,terrain)

func open():
 w.cancel_touch()
 if not viewport:build()
 sheet.show()
 launch.hide()
 hero=w.link.shown[w.link.mine]
 w.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if span==0.:fit()
 else:refresh()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:touches.clear()

func close():
 touches.clear()
 sheet.hide()
 w.cancel_touch()
 w.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func _process(_dt):
 var l=w.link
 var blocked=l.tavern or l.hunt.modal.visible or w.options.opened or l.panel.visible or l.lab.visible or l.actions.visible or l.valley.inside>=0 or l.valley.shop_id>=0
 if sheet.visible and blocked:close()
 launch.visible=not sheet.visible and not blocked
 if not sheet.visible:return
 if last_size!=sheet.size:refresh()
 if hero!=l.shown[l.mine]:
  hero=l.shown[l.mine]
  annotate()

func fit():
 center=Vector2(768,512)
 span=full_width()
 refresh()
func full_width():return maxf(1536.,1024.*sheet.size.aspect())*1.04
func locate():
 center=hero
 span=6.
 refresh()
func scale_map(k):
 span*=k
 refresh()
func clear_pin():
 pin=Vector2.INF
 annotate()

func refresh():
 last_size=sheet.size
 span=clampf(span,1.5,full_width())
 var half=sheet.size*(.5*span/sheet.size.x)
 var inset=half.min(Vector2(768,512))
 # At detail scales allow edge points to sit under the centre crosshair.
 inset*=smoothstep(80.,260.,span)
 center=center.clamp(inset,Vector2(1536,1024)-inset)
 viewport.size=Vector2i(roundi(800.*sheet.size.aspect()),800)
 cam.size=span
 cam.position=Vector3(center.x,180.,center.y)
 var side=span*maxf(1.,1./sheet.size.aspect())
 var step=pow(2.,ceil(log(side/184.)/log(2.)))
 viewport.get_node("MapGround").position=Vector3(snappedf(center.x,step),0.,snappedf(center.y,step))
 terrain.set_shader_parameter("side",step*192.)
 terrain.set_shader_parameter("span",span)
 for k in ["coat","green","autumn","freeze","wet"]:
  terrain.set_shader_parameter(k,w.mat.get_shader_parameter(k))
  if k in ["coat","green","autumn"]:
   for m in atlas.mats:m.set_shader_parameter(k,w.flora.material.get_shader_parameter(k))
 atlas.update(w.flora,span)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 annotate()

func annotate():
 info.text="Ширина карты %.2f км   •   " % (span*.1)
 info.text+=("До метки %.2f км" % (hero.distance_to(pin)*.1)) if pin.is_finite() else "Коснитесь карты, чтобы поставить метку"
 marker.queue_redraw()
func pixel(p):return sheet.size*.5+(p-center)*sheet.size.x/span
func paint():
 var points=[[hero,"Вы",Color("ffdb83")]]
 if span<20.:
  if span<6.:
   points.append([w.link.BASE+Vector2(-.43,-.14),"Залив",Color("66d7e1")])
   points.append([w.link.BASE+Vector2(.43,-.4),"Озеро",Color("66d7e1")])
  points.append([w.link.BASE,"Липки",Color("b3ebd7")])
  points.append([w.link.hunt.CAMP,"Лагерь",Color("f1bc94")])
 if pin.is_finite():points.append([pin,"Метка",Color("ed8965")])
 var occupied=[]
 for item in points:
  var xy=pixel(item[0])
  if not Rect2(Vector2.ZERO,sheet.size).has_point(xy):continue
  marker.draw_circle(xy,10.,Color("13252b"))
  marker.draw_circle(xy,7.,item[2])
  var pos=xy+Vector2(14,7)
  for other in occupied:
   if absf(pos.x-other.x)<110 and absf(pos.y-other.y)<26:pos.y=other.y+28
  occupied.append(pos)
  marker.draw_string_outline(ThemeDB.fallback_font,pos,item[1],0,-1,22,6,Color("102028"))
  marker.draw_string(ThemeDB.fallback_font,pos,item[1],0,-1,22,item[2])

func gesture(e):
 if e is InputEventMouse and e.device==-1:return
 if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
  transform_view(e.position,e.position,.8 if e.button_index==4 else 1.25)
 elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==1):
  var id=e.index if e is InputEventScreenTouch else -1
  if e.pressed:
   if touches.is_empty():start=e.position
   touches[id]=e.position
   dragged=touches.size()>1
  elif touches.has(id):
   touches.erase(id)
   if not dragged and not e.canceled and start.distance_to(e.position)<12.:
    var p=center+(e.position-sheet.size*.5)*span/sheet.size.x
    if Rect2(0,0,1536,1024).has_point(p):
     pin=p
     annotate()
 elif e is InputEventScreenDrag or e is InputEventMouseMotion:
  var id=e.index if e is InputEventScreenDrag else -1
  if not touches.has(id):return
  var old=touches.values()
  touches[id]=e.position
  if touches.size()==1:
   if e.position.distance_to(start)>9.:dragged=true
   transform_view(old[0],e.position,1.)
  elif touches.size()==2:
   var now=touches.values()
   var ratio=maxf(20.,old[0].distance_to(old[1]))/maxf(20.,now[0].distance_to(now[1]))
   transform_view((old[0]+old[1])*.5,(now[0]+now[1])*.5,ratio)
func transform_view(before,after,ratio):
 var next=clampf(span*ratio,1.5,full_width())
 center+=((before-sheet.size*.5)*span-(after-sheet.size*.5)*next)/sheet.size.x
 span=next
 refresh()

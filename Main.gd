extends Node3D
const TYPES=[preload("res://generators/ValheimCharacterGenerator.gd"),preload("res://generators/ValheimTreeGenerator.gd"),preload("res://generators/ValheimFoliageGenerator.gd")]
const LABELS=[["Мужчина","Женщина"],["Ель","Сосна","Берёза","Дуб","Ива","Осенний бук","Сухостой"],["Малина","Черника","Куст","Папоротник","Высокая трава","Камыш","Грибы"]]
var category=0
var variants=[0,0,0]
var samples=[]
var tabs=[]
var label=Label.new()
var camera=Camera3D.new()

func button(row,title,callback):
 var b=Button.new()
 b.text=title
 b.custom_minimum_size=Vector2(70,62)
 b.add_theme_font_size_override("font_size",24)
 b.focus_mode=Control.FOCUS_NONE
 for state in ["normal","hover","pressed","disabled"]:
  var bg=StyleBoxFlat.new()
  bg.set_corner_radius_all(10)
  bg.content_margin_left=22
  bg.content_margin_right=22
  bg.bg_color=Color("dfbc80") if state=="disabled" else Color("35494a" if state!="normal" else "233536")
  b.add_theme_stylebox_override(state,bg)
 b.add_theme_color_override("font_disabled_color",Color("172222"))
 b.pressed.connect(callback)
 row.add_child(b)
 return b

func _ready():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("122124")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b1c9de")
 env.ambient_light_energy=.79
 camera.environment=env
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 add_child(camera)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-39,-28,0)
 sun.light_color=Color("ffebce")
 sun.light_energy=1.28
 add_child(sun)
 for t in TYPES:
  var sample=t.new()
  sample.hide()
  add_child(sample)
  samples.append(sample)
 var hud=CanvasLayer.new()
 add_child(hud)
 var top=HBoxContainer.new()
 var bottom=HBoxContainer.new()
 for row in [top,bottom]:
  hud.add_child(row)
  row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if row==top else Control.PRESET_BOTTOM_WIDE)
  row.offset_top=19 if row==top else -81
  row.offset_bottom=81 if row==top else -19
  row.alignment=BoxContainer.ALIGNMENT_CENTER
  row.add_theme_constant_override("separation",10)
  row.mouse_filter=Control.MOUSE_FILTER_IGNORE
 for name in ["Персонаж","Деревья","Растения"]:
  tabs.append(button(top,name,select.bind(tabs.size())))
 button(bottom,"‹",cycle.bind(-1))
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 label.custom_minimum_size.x=238
 label.add_theme_font_size_override("font_size",25)
 bottom.add_child(label)
 button(bottom,"›",cycle.bind(1))
 button(bottom,"Новый вариант",vary)
 select(0)

func select(i):
 category=i
 for j in samples.size():
  samples[j].visible=i==j
  tabs[j].disabled=i==j
 refresh()

func cycle(step):
 variants[category]=posmod(variants[category]+step,LABELS[category].size())
 refresh()

func vary():
 if category==0:
  samples[0].randomize_now=true
  variants[0]=samples[0].body_type
 else:samples[category].regenerate_now=true
 refresh()

func refresh():
 var obj=samples[category]
 var k=variants[category]
 label.text=LABELS[category][k]
 if category==0:
  obj.body_type=k
  if k==1:obj.beard_style=0
  obj.rebuild()
 else:
  if category==1:obj.tree_type=k
  else:obj.foliage_type=k
  obj.generate()
 var bounds=AABB()
 for part in [obj] if obj is MeshInstance3D else obj.find_children("*","MeshInstance3D",true,false):
  var box=obj.global_transform.affine_inverse()*part.global_transform*part.get_aabb()
  bounds=bounds.merge(box)
 var center=Vector3.UP*bounds.get_center().y
 camera.size=maxf(bounds.size.y,maxf(bounds.size.x,bounds.size.z)*.84)*1.61
 camera.position=center+Vector3(0,.37 if category==2 else .09,1.)*18.
 camera.look_at(center)

func _unhandled_input(event):
 if event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT):
  samples[category].rotate_y(event.relative.x*.009)

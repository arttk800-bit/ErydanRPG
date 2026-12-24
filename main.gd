extends Node
const Flora=preload("res://flora.gd")
var vp=SubViewport.new()
var camera=Camera3D.new()
var land=MeshInstance3D.new()
var mat=ShaderMaterial.new()
var flora=Flora.new()
var target=Vector2(418,454)
var focus=target
var width=29.0
var span=width
var yaw=0.0
var tilt=0.80
var fingers={}
var elevation=1.5
var terrain:Image

var sky=DirectionalLight3D.new()

func _ready():
 var display=TextureRect.new()
 display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 var grade=ShaderMaterial.new()
 grade.shader=preload("res://dusk.gdshader")
 display.material=grade
 add_child(display)
 add_child(vp)
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 display.texture=vp.get_texture()
 get_viewport().size_changed.connect(resize)
 resize()
 vp.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.keep_aspect=Camera3D.KEEP_WIDTH
 camera.far=9000
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("102331")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(.61,.74,.87)
 env.ambient_light_energy= .51
 camera.environment=env
 vp.add_child(sky)
 sky.rotation_degrees=Vector3(-42,-53,0)
 sky.light_color=Color(1,.883,.71)
 sky.light_energy=1.06
 sky.shadow_enabled=true
 sky.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sky.shadow_bias=.095
 sky.shadow_normal_bias=.55
 terrain=Image.create_from_data(1536,1024,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://world.bin"))
 var g=Image.create_from_data(256,256,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://grain.bin"))
 mat.shader=preload("res://land.gdshader")
 mat.set_shader_parameter("field",ImageTexture.create_from_image(terrain))
 mat.set_shader_parameter("grain",ImageTexture.create_from_image(g))
 var mesh=PlaneMesh.new()
 mesh.size=Vector2.ONE
 mesh.subdivide_depth=299
 mesh.subdivide_width=299
 land.mesh=mesh
 land.material_override=mat
 land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 land.extra_cull_margin=110
 vp.add_child(land)
 vp.add_child(flora)
 flora.setup(terrain,mat.get_shader_parameter("grain"))
 update_camera(1.0)

func resize():
 var a=get_viewport().get_visible_rect().size.aspect()
 vp.size=Vector2i(round(356*a),356)

func update_camera(delta):
 var f=1.-exp(-delta*13.)
 focus=focus.lerp(target,f)
 span=lerpf(span,width,f)
 var aspect=vp.size.aspect()
 var max_width=maxf(1690.,1150.*aspect)
 span=minf(span,max_width)
 var t=smoothstep(220.,1200.,span)
 var a=lerpf(tilt,1.535,t)
 var lift=maxf(0.,flora.height(focus))*(1.-t)
 elevation=lerpf(elevation,lift,1.-exp(-delta*5.))
 var atlas=smoothstep(max_width*.6,max_width,span)
 var center=Vector3(focus.x,elevation,focus.y).lerp(Vector3(768,0,512),atlas)
 var view_yaw=lerp_angle(yaw,0,atlas)
 camera.size=span
 var dist=50.+span*.95
 camera.position=center+Vector3(sin(view_yaw)*cos(a),sin(a),cos(view_yaw)*cos(a))*dist
 camera.look_at(center)
 sky.directional_shadow_max_distance=dist+span
 sky.shadow_enabled=span<155.
 var side=span*sqrt(1.+pow(1./(aspect*sin(a)),2.))+minf(72.,span*.6)
 var step=side/300.
 land.scale=Vector3(side,1,side)
 land.position=Vector3(snappedf(center.x,step),0,snappedf(center.z,step))
 mat.set_shader_parameter("span",span)
 flora.refresh(focus,span)
func _process(delta):
 update_camera(minf(delta,.08))

func pan(d):
 var a=lerpf(tilt,1.535,smoothstep(220.,1200.,span))
 target-=(Vector2(d.x,d.y/sin(a))).rotated(-yaw)*span/get_viewport().get_visible_rect().size.x
 target=target.clamp(Vector2.ZERO,Vector2(1535,1023))

func zoom(k):
 width=clampf(width*k,16.,maxf(1690.,1150.*vp.size.aspect()))

func _input(e):
 if e is InputEventScreenTouch and e.double_tap and e.pressed:
  if span>750.:
   var offset=(e.position/get_viewport().get_visible_rect().size-Vector2(.5,.5))*Vector2(span,span/vp.size.aspect())
   var point=camera.position-camera.global_basis.z*(50.+span*.95)+camera.global_basis.x*offset.x-camera.global_basis.y*offset.y
   target=Vector2(point.x,point.z).clamp(Vector2.ZERO,Vector2(1535,1023))
   width=84.
  else:
   zoom(1000.)
  fingers.clear()
  return
 if e is InputEventScreenTouch:
  if e.pressed: fingers[e.index]=e.position
  else: fingers.erase(e.index)
 elif e is InputEventScreenDrag and fingers.has(e.index):
  if fingers.size()==1: pan(e.relative)
  elif fingers.size()==2:
   var other=fingers.values()[1 if fingers.keys()[0]==e.index else 0]
   var u=fingers[e.index]-other
   var v=e.position-other
   if minf(u.length(),v.length())>18:
    zoom(u.length()/v.length())
    yaw-=u.angle_to(v)
    tilt=clampf(tilt+e.relative.y*.0009,.62,1.39)
  fingers[e.index]=e.position
 elif e.device!=-1 and e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom(.77)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom(1.3)
 elif e.device!=-1 and e is InputEventMouseMotion:
  if e.button_mask&MOUSE_BUTTON_MASK_LEFT: pan(e.relative)
  if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
   yaw-=e.relative.x*.006
   tilt=clampf(tilt+e.relative.y*.005,.62,1.39)

extends Node
const Flora=preload("res://flora.gd")
var vp=SubViewport.new()
var camera=Camera3D.new()
var land=MeshInstance3D.new()
var mat=ShaderMaterial.new()
var flora=Flora.new()
var target=Vector2(431,461)
var focus=target
var MIN_SPAN=38.0
var width=MIN_SPAN
var span=width
var yaw=0.0
var tilt=0.80
var fingers={}
var pose=[]
var start_pose=[]
var gesture=""
var view_yaw=0.
var view_tilt=.8
var elevation=1.5
var terrain:Image

var sky=DirectionalLight3D.new()
var voyages=preload("res://voyages.gd").new()
var follow=-1
var press_time=0
var press=Vector2.ZERO
var tap=false
var parties=preload("res://parties.gd").new()
var hour=8.25
var grade=ShaderMaterial.new()
var weather=preload("res://weather.gd").new()
var campaign=null
var play_campaign=true
var options
@export var personal=false
var hero_ui
const PIXELS=356
var rate=1.
var sim_clock=0.
var display=TextureRect.new()
var running_clock=true
const DAY_SECONDS=360.0

func light_at(time):
 hour=fposmod(time,24.)
 var phase=(hour-6.)*TAU/24.
 var altitude=sin(phase)
 var daylight=smoothstep(-.18,.15,altitude)
 var high=smoothstep(.04,.79,altitude)
 var azimuth=phase-PI*.5
 var angle=deg_to_rad(13.+50.*maxf(0.,altitude))
 var dir=Vector3(sin(azimuth)*cos(angle),sin(angle),-cos(azimuth)*cos(angle))
 sky.look_at(sky.global_position-dir)
 sky.light_color=Color("88a8ef").lerp(Color("ffa057").lerp(Color("fff2d6"),high),daylight)
 var cloud=clampf(weather.rain*.73+weather.snow*.53+weather.gale*.35,0.,1.)
 sky.light_energy=lerpf(.24,1.61,daylight)*(1.-.59*cloud)
 grade.set_shader_parameter("daylight",daylight)
 mat.set_shader_parameter("cloud",cloud)
 var env=camera.environment
 env.ambient_light_color=Color("607faf").lerp(Color("98aec8").lerp(Color("b1c8da"),high),daylight)
 env.ambient_light_energy=lerpf(.43,.54,daylight)+.19*cloud*daylight
 mat.set_shader_parameter("sun",dir)
 mat.set_shader_parameter("daylight",daylight)
 parties.contact.set_shader_parameter("sun",dir)
 parties.contact.set_shader_parameter("daylight",daylight)
 parties.night=1.-daylight

func _ready():
 display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

 grade.shader=preload("res://dusk.gdshader")
 display.material=grade
 display.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(display)
 add_child(vp)
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 display.texture=vp.get_texture()
 get_viewport().size_changed.connect(resize)
 resize()
 vp.positional_shadow_atlas_size=1024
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
 sky.shadow_enabled=false
 sky.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sky.shadow_bias=.012
 sky.shadow_normal_bias=.075
 terrain=Image.create_from_data(1536,1024,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://world.bin"))
 var g=Image.create_from_data(256,256,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://grain.bin"))
 mat.shader=preload("res://land.gdshader")
 mat.set_shader_parameter("field",ImageTexture.create_from_image(terrain))
 g.generate_mipmaps()
 mat.set_shader_parameter("grain",ImageTexture.create_from_image(g))
 var canopy=Image.create_from_data(3072,2048,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://canopy.bin"))
 canopy.generate_mipmaps()
 mat.set_shader_parameter("canopy_map",ImageTexture.create_from_image(canopy))
 var mesh=PlaneMesh.new()
 mesh.size=Vector2.ONE
 mesh.subdivide_depth=299
 mesh.subdivide_width=299
 land.mesh=mesh
 land.material_override=mat
 land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 land.custom_aabb=AABB(Vector3(-5000,-12,-5000),Vector3(10000,110,10000))
 vp.add_child(land)
 vp.add_child(flora)
 flora.setup(terrain,mat.get_shader_parameter("grain"))
 vp.add_child(parties)
 parties.setup(flora,mat.get_shader_parameter("field"))
 vp.add_child(voyages)
 voyages.setup(parties)
 add_child(weather)
 weather.setup(self)
 if personal:
  hero_ui=preload("res://hero_ui.gd").new()
  add_child(hero_ui)
  hero_ui.setup(self)
  weather.step(0.)
  light_at(10.)
  update_camera(1.)
  return
 options=preload("res://options.gd").new()
 add_child(options)
 options.setup(self)
 if play_campaign:
  campaign=preload("res://campaign.gd").new()
  options.add_child(campaign)
  options.move_child(campaign,0)
  campaign.setup(self)
 weather.step(0.)
 light_at(hour)
 update_camera(1.0)

func resize():
 var a=get_viewport().get_visible_rect().size.aspect()
 vp.size=Vector2i(round(PIXELS*a),PIXELS)
 grade.set_shader_parameter("grid",Vector2(vp.size))

func update_camera(delta):
 var f=1.-exp(-delta*13.)
 focus=focus.lerp(target,f)
 width=maxf(MIN_SPAN,width)
 span=maxf(MIN_SPAN,lerpf(span,width,f))
 var aspect=vp.size.aspect()
 var max_width=maxf(1690.,1150.*aspect)
 span=minf(span,max_width)
 var t=smoothstep(220.,1200.,span)
 view_yaw=lerp_angle(view_yaw,yaw,1.-exp(-22.*delta))
 view_tilt=lerpf(view_tilt,tilt,f)
 var a=lerpf(view_tilt,1.34,t)
 var lift=maxf(0.,flora.height(focus))*(1.-t)
 elevation=lerpf(elevation,lift,1.-exp(-delta*5.))
 var atlas=smoothstep(max_width*.6,max_width,span)
 var center=Vector3(focus.x,elevation,focus.y).lerp(Vector3(768,0,512),atlas)
 # Preserve heading across the world view, fitting its rotated bounds.
 var c=absf(cos(view_yaw))
 var b=absf(sin(view_yaw))
 var fit=1.07*maxf(1536*c+1024*b,(1536*b+1024*c)*aspect)
 camera.size=lerpf(span,maxf(span,fit),atlas)
 var dist=124.+span*.95
 camera.position=center+Vector3(sin(view_yaw)*cos(a),sin(a),cos(view_yaw)*cos(a))*dist
 camera.look_at(center)

 var side=camera.size*sqrt(1.+pow(1./(aspect*sin(a)),2.))+minf(72.,span*.6)
 # Cover the distant valley floor when looking downhill from high ground.
 side+=maxf(0.,2.*elevation/tan(a)-span*.26)
 var step=side/300.
 mat.set_shader_parameter("side",side)
 land.position=Vector3(snappedf(center.x,step),0,snappedf(center.z,step))
 mat.set_shader_parameter("span",span)
 flora.refresh(focus,span,aspect,a)
func visit(place):
 follow=-1
 yaw=0.
 tilt=.8
 if place==0:
  target=Vector2(333,205)
  width=104.
  tilt=.735
 elif place==1:
  follow=0
  target=voyages.fleet[0].pos
  width=MIN_SPAN
  yaw=-.84
 elif place==2:
  follow=1
  target=parties.sample_at(parties.fauna[0],parties.fauna[0].distance-1.6)
  tilt=1.2
  width=MIN_SPAN
 elif place==3:
  target=Vector2(431,461)
  width=61.
  tilt=1.04
 elif place==5:
  follow=3
  target=parties.sample_at(parties.bands[0],parties.bands[0].distance-.78)
  width=MIN_SPAN
  tilt=.70
  yaw=-2.2
 elif place==4:
  follow=2
  target=parties.sample_at(parties.fauna[1],parties.fauna[1].distance-.6)
  tilt=1.12
  width=MIN_SPAN
 focus=target
 span=width
 view_yaw=yaw
 view_tilt=tilt
 elevation=maxf(0.,flora.height(focus))
 update_camera(1.)
func _process(delta):
 if personal:
  hero_ui.tick(delta)
  return
 var dt=minf(delta,.25)*rate
 sim_clock+=dt
 for shader in [mat,grade,flora.material,flora.undergrowth]:
  shader.set_shader_parameter("sim_clock",sim_clock)
 voyages.tick(dt,focus,span)
 if follow==0:target=voyages.fleet[0].pos
 elif follow==3:
  var patrol=parties.bands[0]
  if patrol.enabled and patrol.active:target=parties.sample_at(patrol,patrol.distance-.78)
  else:follow=-1
 elif follow==1 or follow==2:
  var group=parties.fauna[follow-1]
  target=parties.sample_at(group,group.distance-(1.6 if follow==1 else .6))
 apply_pair()
 update_camera(minf(delta,.08))
 var elapsed=0. if campaign!=null and campaign.at_war else dt
 weather.step(elapsed)
 light_at(hour+elapsed*24./(campaign.DAY if campaign!=null else DAY_SECONDS) if running_clock else hour)
 if campaign!=null and not campaign.at_war:campaign.advance(dt)
 else:parties.advance(dt,focus,span)

func pan(d):
 follow=-1
 var a=lerpf(view_tilt,1.34,smoothstep(220.,1200.,span))
 target-=(Vector2(d.x,d.y/sin(a))).rotated(-view_yaw)*camera.size/get_viewport().get_visible_rect().size.x
 target=target.clamp(Vector2.ZERO,Vector2(1535,1023))

func zoom(k):
 width=clampf(width*k,MIN_SPAN,maxf(1690.,1150.*vp.size.aspect()))

func reset_pair():
 pose=fingers.values() if fingers.size()==2 else []
 start_pose=pose.duplicate()
 gesture=""

# Sample the pair once per frame, even when Android interleaves fingers.
func apply_pair():
 if pose.size()!=2 or fingers.size()!=2:return
 var now=fingers.values()
 var u=pose[1]-pose[0]
 var v=now[1]-now[0]
 if minf(u.length(),v.length())<30.:
  reset_pair()
  return
 var d0=now[0]-start_pose[0]
 var d1=now[1]-start_pose[1]
 var dy=(d0.y+d1.y)*.5
 var initial=start_pose[1]-start_pose[0]
 if gesture=="":
  if absf(initial.angle_to(v))>.031 or absf(initial.length()-v.length())>6.:
   gesture="orbit"
  elif d0.y*d1.y>0. and absf(dy)>10. and absf(dy)>absf(d0.x+d1.x):
   gesture="pitch"
  else:return
 if gesture=="pitch":
  tilt=clampf(tilt+(now[0].y+now[1].y-pose[0].y-pose[1].y)*.0014,.62,1.39)
 else:
  yaw=wrapf(yaw+u.angle_to(v),-PI,PI)
  zoom(u.length()/v.length())
 pose=now

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if personal and hero_ui!=null and hero_ui.sim!=null:
   hero_ui.reset_controls()
   if hero_ui.sim.hero!=null:hero_ui.paused=true
  fingers.clear()
  reset_pair()

func _input(e):
 if personal:
  if hero_ui!=null:hero_ui.handle(e)
  return
 if options.opened or options.staff.visible or (campaign!=null and campaign.pop.visible):return
 if e is InputEventScreenTouch or (e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT):
  if e.pressed:
   tap=false
   if campaign!=null and campaign.blocks(e.position):return
   if options.context.visible:
    if options.context.get_global_rect().has_point(e.position):return
    options.context.hide()
    return
   press_time=Time.get_ticks_msec()
   if options.hq.get_global_rect().has_point(e.position) or options.speeds.get_global_rect().has_point(e.position) or options.army.get_global_rect().has_point(e.position) or options.launch.get_global_rect().has_point(e.position) or (options.orders.visible and options.orders.get_global_rect().has_point(e.position)):return
   if options.mode=="Линия":
    options.drawing=true
    options.line_start=options.ground_point(e.position)
    options.line_end=options.line_start
    return
   press=e.position
   tap=fingers.is_empty() and not (e is InputEventScreenTouch and e.double_tap)
  else:
   if options.drawing:
    options.finish_line()
    return
   if tap and press.distance_to(e.position)<14.:
    if campaign!=null and not campaign.at_war:campaign.select_at(e.position)
    elif Time.get_ticks_msec()-press_time>460 and options.mode=="":options.long_press(e.position)
    else:options.select_at(e.position)
   tap=false
 elif e is InputEventScreenDrag or e is InputEventMouseMotion:
  if options.drawing:
   options.line_end=options.ground_point(e.position)
   return
  if press.distance_to(e.position)>14.:tap=false
 if e is InputEventScreenTouch and e.double_tap and e.pressed and fingers.is_empty():
  follow=-1
  if span>750.:
   var offset=(e.position/get_viewport().get_visible_rect().size-Vector2(.5,.5))*Vector2(camera.size,camera.size/vp.size.aspect())
   var point=camera.position-camera.global_basis.z*(124.+span*.95)+camera.global_basis.x*offset.x-camera.global_basis.y*offset.y/pow(sin(lerpf(view_tilt,1.34,smoothstep(220.,1200.,span))),2.)
   target=Vector2(point.x,point.z).clamp(Vector2.ZERO,Vector2(1535,1023))
   width=84.
  else:
   zoom(1000.)
  fingers.clear()
  return
 if e is InputEventScreenTouch:
  apply_pair()
  if e.pressed:fingers[e.index]=e.position
  else:fingers.erase(e.index)
  reset_pair()
 elif e is InputEventScreenDrag and fingers.has(e.index):
  if fingers.size()==1:pan(e.relative)
  fingers[e.index]=e.position
 elif e.device!=-1 and e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom(.77)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom(1.3)
 elif e.device!=-1 and e is InputEventMouseMotion:
  if e.button_mask&MOUSE_BUTTON_MASK_LEFT: pan(e.relative)
  if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
   yaw+=e.relative.x*.006
   tilt=clampf(tilt+e.relative.y*.005,.62,1.39)

extends Node
const Flora=preload("res://flora.gd")
var vp=SubViewport.new()
var camera=Camera3D.new()
var land=MeshInstance3D.new()
var mat=ShaderMaterial.new()
var flora=Flora.new()
var target=Vector2(443.,456.)
var focus=target
var MIN_SPAN=.085
var ruler=preload("res://ruler.gd").new()
var width=.32
var span=width
var yaw=0.0
const MAX_SPAN=.36
const ANGLE=.84
var fingers={}
var pose=[]
var start_pose=[]
var gesture=""
var view_yaw=0.
var view_tilt=ANGLE
var elevation=1.5
var shore=preload("res://wood/inlet.gd").new()
var terrain:Image
var climate=preload("res://wild/season.gd").new()
var trails=preload("res://trails.gd").new()
var link=preload("res://link.gd").new()

var sky=DirectionalLight3D.new()
var hour=8.25
var grade=ShaderMaterial.new()
var weather=preload("res://weather.gd").new()
var options
var air=preload("res://wild/atmosphere.gd").new()
var reach=.55
var outlook=preload("res://wood/outlook.gd").new()
var panorama=.55
var close_grid=PlaneMesh.new()
var map_grid
var chase=0.
var world_map=preload("res://world_map.gd").new()
var follow=preload("res://follow.gd").new()
var safety_pitch=0.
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
 var angle=deg_to_rad(5.+26.*smoothstep(.0,.89,altitude))
 var dir=Vector3(sin(azimuth)*cos(angle),sin(angle),cos(azimuth)*cos(angle))
 sky.look_at(sky.global_position-dir)
 sky.light_color=Color("88a8ef").lerp(Color("ffa057").lerp(Color("ffdeb0"),high),daylight)
 var cloud=clampf(weather.rain*.73+weather.snow*.53+weather.gale*.35,0.,1.)
 sky.light_energy=lerpf(.23,1.28,daylight)*(1.-.54*cloud)*(1.-air.shade)*(1.-.38*air.deep)
 sky.light_color=sky.light_color.lerp(Color("dfe9ff"),daylight*(.39*air.deep+.42*cloud))
 grade.set_shader_parameter("daylight",daylight)
 mat.set_shader_parameter("cloud",cloud)
 var env=camera.environment
 env.ambient_light_color=Color("607faf").lerp(Color("89a6d7").lerp(Color("a0bde5"),high),daylight)
 env.ambient_light_color=env.ambient_light_color.lerp(Color("b4c3ca"),air.deep*daylight)
 env.ambient_light_energy=lerpf(.39,.68,daylight)+.16*cloud*daylight+.085*air.deep*daylight
 env.background_color=Color("202e43").lerp(Color("f3d9b8").lerp(Color("b4ccda"),high).lerp(Color("92aeb7"),minf(1.,cloud+.59*air.deep)),daylight)
 if follow.active:
  var clear=daylight*(1.-cloud)
  sky.light_energy*=1.+.29*air.deep*clear
  sky.light_color=sky.light_color.lerp(Color("ffdfac"),.49*clear)
  env.ambient_light_energy+=.065*air.deep*daylight
  env.background_color=env.background_color.lerp(Color("f4e6cf"),.32*clear)
  follow.horizon.set_shader_parameter("horizon",env.background_color)
  follow.horizon.set_shader_parameter("sun",dir)
  follow.horizon.set_shader_parameter("halo",options.factor("glare"))
  follow.horizon.set_shader_parameter("daylight",daylight)
  follow.horizon.set_shader_parameter("overcast",cloud)
 # Project the same light used by the sky and shadows. Reset on camera changes.
 var beam=Vector3.ZERO
 var mist_amount=0.
 var zone=0.
 if follow.active:
  var q=(focus-Vector2(443.,456.))*100.
  zone=smoothstep(30.,54.,q.x)*(1.-smoothstep(249.,274.,q.x))
  zone*=1.-smoothstep(10.,23.,absf(q.y-link.hunt.trail(q.x)))
  var clear_sun=daylight*(1.-cloud)
  mist_amount=clear_sun*smoothstep(.0,.16,altitude)
  var forest_light=zone*clear_sun if options.enabled("light") else 0.
  env.ambient_light_energy*=1.-.19*forest_light
  env.ambient_light_color=env.ambient_light_color.lerp(Color("a4b9be"),.48*forest_light)
  env.fog_sun_scatter=lerpf(.12,.035,clear_sun)
  sky.light_energy*=1.+.16*forest_light
  env.fog_light_color=env.fog_light_color.lerp(Color("afc4ce"),.38*forest_light)
  env.fog_depth_curve=follow.fog_curve(self)-.17*forest_light
  var local=camera.global_basis.inverse()*dir
  if local.z<-.15 and clear_sun>.001:
   var uv=Vector2(.5,.5)+Vector2(local.x,-local.y*vp.size.aspect())/(-2.*local.z*tan(deg_to_rad(camera.fov*.5)))
   var border=maxf(absf(uv.x-.5),absf(uv.y-.5))
   beam=Vector3(uv.x,uv.y,clear_sun*(1.-smoothstep(.55,2.4,border))*smoothstep(.0,.16,altitude))
 sky.light_energy*=options.factor("direct")
 env.ambient_light_energy*=options.factor("ambient_power")
 if follow.layers.is_inside_tree():follow.illuminate(self,mist_amount*options.factor("rays") if not options.values.safe else 0.)
 var beams=beam.z*.82*options.factor("rays")
 var flare=beam.z*options.factor("glare")
 follow.optics.visible=not options.values.safe and maxf(beams,flare)>.001
 if follow.optics.visible:
  follow.lens_light.set_shader_parameter("disk",Vector2(beam.x,beam.y))
  follow.lens_light.set_shader_parameter("beams",beams)
  follow.lens_light.set_shader_parameter("flare",flare)
  follow.lens_light.set_shader_parameter("aspect",vp.size.aspect())
  follow.lens_light.set_shader_parameter("disk_radius",.011*vp.size.aspect()/tan(deg_to_rad(camera.fov*.5)))
 grade.set_shader_parameter("under_trees",mist_amount*zone if options.enabled("light") else 0.)
 grade.set_shader_parameter("forest",air.deep)
 mat.set_shader_parameter("forest",air.deep)
 mat.set_shader_parameter("sun",dir)
 mat.set_shader_parameter("daylight",daylight)

# Shape the shared height field once, before materials, placement and workers.
# Compact slopes vanish with zero derivative at the edge and spare the trail.
func contour_banks(field:Image):
 for hill in [Vector4(48.,-11.,8.,.65),Vector4(74.,15.,12.,1.02),Vector4(93.,-12.,10.,.79),Vector4(131.,12.,9.,.63),Vector4(157.,-14.,11.,.94),Vector4(174.,-10.,8.,.51),Vector4(206.,13.,10.,.72),Vector4(229.,-13.,11.,.96),Vector4(251.,11.,9.,.76)]:
  var cx=int(hill.x*4.)+64
  var r=int(hill.z*4.)
  for x in range(cx-r,cx+r+1):
   var east=(x-64)*.25
   var road=23.+smoothstep(8.,45.,east)*(6.*sin(east*.057)+3.*sin(east*.139))
   var cy=roundi((road+hill.y)*4.)+208
   for y in range(cy-r,cy+r+1):
    var side=(y-208)*.25-road
    var u=1.-Vector2(east-hill.x,side-hill.y).length_squared()/(hill.z*hill.z)
    if u<=0. or absf(side)<3.:continue
    var sample=field.get_pixel(x,y)
    sample.r+=.01*hill.w*u*u*smoothstep(3.,7.,absf(side))
    field.set_pixel(x,y,sample)

func _ready():
 display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

 grade.shader=preload("res://dusk.gdshader")
 # Run all scene effects at the selected render size, leaving the HUD native.
 var pass_rect=ColorRect.new()
 pass_rect.name="SceneGrade"
 pass_rect.material=grade
 pass_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
 vp.add_child(pass_rect)
 pass_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
 var lighting=WorldEnvironment.new()
 lighting.name="WorldEnvironment"
 lighting.environment=env
 vp.add_child(lighting)
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=1.05
 env.tonemap_white=5.
 env.ssao_enabled=false
 env.volumetric_fog_enabled=false
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.glow_enabled=true
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 env.glow_intensity=.32
 env.glow_bloom=0.
 env.glow_hdr_threshold=1.08
 env.glow_hdr_scale=.85
 for level in 7:env.set_glow_level(level,.62 if level==1 else (.32 if level==2 else 0.))
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("102331")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(.61,.74,.87)
 env.ambient_light_energy= .51
 camera.environment=env
 vp.add_child(sky)
 sky.rotation_degrees=Vector3(-31,-53,0)
 sky.light_color=Color(1,.883,.71)
 sky.light_energy=1.06
 sky.shadow_enabled=false
 sky.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sky.shadow_bias=.035
 sky.shadow_normal_bias=.075
 terrain=Image.create_from_data(1536,1024,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://world.bin"))
 var g=Image.create_from_data(256,256,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://grain.bin"))
 flora.sampler.relief=Image.create_from_data(1536,512,false,Image.FORMAT_RH,FileAccess.get_file_as_bytes("res://relief.bin"))
 contour_banks(flora.sampler.relief)
 flora.sampler.field=terrain
 shore.bake(flora.sampler)
 mat.shader=preload("res://land.gdshader")
 mat.set_shader_parameter("forest_floor",preload("res://wood/ph/forest_ground_04_diff_1k.jpg"))
 mat.set_shader_parameter("duff_normal",preload("res://wood/ph/forest_ground_04_nor_gl_1k.jpg"))
 mat.set_shader_parameter("patches",preload("res://wood/ph/leafy_grass_diff_1k.jpg"))
 mat.set_shader_parameter("roadbed",preload("res://wood/ph/stony_dirt_path_diff_1k.jpg"))
 mat.set_shader_parameter("road_normal",preload("res://wood/ph/stony_dirt_path_nor_gl_1k.jpg"))
 mat.set_shader_parameter("field",ImageTexture.create_from_image(terrain))
 g.generate_mipmaps()
 mat.set_shader_parameter("grain",ImageTexture.create_from_image(g))
 var mesh=PlaneMesh.new()
 mesh.size=Vector2.ONE
 mesh.subdivide_depth=191
 mesh.subdivide_width=191
 map_grid=mesh
 close_grid.size=Vector2.ONE
 close_grid.subdivide_width=639
 close_grid.subdivide_depth=255
 land.mesh=mesh
 land.material_override=mat
 land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 land.custom_aabb=AABB(Vector3(-5000,-12,-5000),Vector3(10000,110,10000))
 vp.add_child(land)
 shore.install(self)
 vp.add_child(flora)
 flora.setup(terrain,mat.get_shader_parameter("grain"))
 add_child(weather)
 weather.setup(self)
 add_child(ruler)
 options=preload("res://options.gd").new()
 add_child(options)
 options.setup(self)
 add_child(link)
 link.setup(self)
 for m in link.hunt.canopies:
  if m.shader==preload("res://wood/scan.gdshader"):
   m.set_shader_parameter("north",options.values.art==1)
   m.set_shader_parameter("realism",options.enabled("bark"))
   m.set_shader_parameter("leaf_light",options.enabled("leaf_light"))
 follow.setup(self)
 add_child(world_map)
 world_map.setup(self)
 climate.setup(self)
 apply_style()
 add_child(air)
 air.setup(self)
 trails.setup(self)
 trails.step(0.)
 weather.step(0.)
 light_at(hour)
 update_camera(1.0)

func resize():
 var a=get_viewport().get_visible_rect().size.aspect()
 var pixels=360 if options==null else options.number("resolution")
 if options!=null and options.values.safe:pixels=mini(pixels,540)
 display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST if options!=null and options.values.style==1 else CanvasItem.TEXTURE_FILTER_LINEAR
 # Pixel mode renders at its native lattice. Keep the HUD at native resolution.
 if options!=null and options.values.style==1:
  pixels=mini(pixels,options.number("blocks"))
 vp.size=Vector2i(round(pixels*a),pixels)
 grade.set_shader_parameter("grid",Vector2(vp.size))

func update_camera(delta):
 var f=1.-exp(-delta*13.)
 focus=focus.lerp(target,f)
 width=clampf(width,MIN_SPAN,MAX_SPAN)
 span=maxf(MIN_SPAN,lerpf(span,width,f))
 var aspect=vp.size.aspect()
 var max_width=maxf(1690.,1150.*aspect)
 span=minf(span,max_width)
 var t=smoothstep(220.,1200.,span)
 follow.begin(self,delta)
 if not follow.active:view_yaw=lerp_angle(view_yaw,yaw,1.-exp(-lerpf(22.,6.,chase)*delta))
 var cinema=options.values.lens!=1 and link.valley.shop_id<0 and link.valley.inside<0
 var ride=link.rider[link.mine] and (cinema or link.hunt.active())
 chase=lerpf(chase,1. if ride else 0.,1.-exp(-delta*3.6))
 var a=ANGLE-.29*chase
 if cinema:
  var grove=(focus-link.BASE)*100.
  var woodland=smoothstep(98.,143.,grove.x)*(1.-smoothstep(214.,249.,grove.x))*(1.-smoothstep(8.,21.,absf(grove.y-link.hunt.trail(grove.x))))
  a=lerpf(.71,.385-.118*woodland,chase)
 view_tilt=a
 var high_pitch=0.
 var lift=maxf(0.,flora.height(focus))*(1.-t)
 elevation=lerpf(lerpf(lift,elevation,chase*exp(-delta*10.)),lerpf(elevation,lift,1.-exp(-delta*5.)),smoothstep(1.,26.,span))
 var atlas=smoothstep(max_width*.6,max_width,span)
 var center=Vector3(focus.x,elevation,focus.y).lerp(Vector3(768,0,512),atlas)
 # Offset the framing above the hero at a shopfront without allowing independent panning.
 var district=(focus-link.BASE)*100.
 var weight=(1.-smoothstep(16.,23.,absf(district.x+8.)))*smoothstep(19.,22.,district.y)*(1.-smoothstep(26.,32.,district.y))
 center.y+=chase*.010
 center.y+=weight*span*.179*maxf(0.,cos(view_yaw))
 if link.valley.shop_id>=0:
  var shop=link.valley.shops[link.valley.shop_id]
  center.y=shop.position.y+.012
  if shop.loft and shop.loft.visible:center=shop.position+Vector3.UP*.034
 # Preserve heading across the world view, fitting its rotated bounds.
 var c=absf(cos(view_yaw))
 var b=absf(sin(view_yaw))
 var fit=1.07*maxf(1536*c+1024*b,(1536*b+1024*c)*aspect)
 camera.size=lerpf(span,maxf(span,fit),atlas)
 var high_view=smoothstep(11.,16.,elevation)
 var dist=lerpf(span*2.5+1.,124.+span*.95,maxf(high_view,smoothstep(5.,24.,span)))
 var clip=lerpf(clampf(span*2.+.95,1.5,130.),125.,high_view)
 # Tighten the directional shadow frustum at ground level. Keep full mountain clearance.
 clip=lerpf(.17+span*1.7,clip,maxf(high_view,smoothstep(.55,1.6,span)))
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE if cinema else Camera3D.PROJECTION_ORTHOGONAL
 if cinema and not follow.active:
  camera.fov=lerpf(41.,51.,chase)
  dist=span*.5/tan(deg_to_rad(camera.fov*.5))
  clip=dist-.006
  var back=Vector2(sin(view_yaw),cos(view_yaw))
  var margin=0.
  for i in range(2,9):
   var radius=dist*cos(a)*i/8.
   var rise=flora.height(focus+back*radius)-center.y+.014*i/8.
   margin=maxf(margin,atan2(rise,radius)-a)
  safety_pitch=maxf(margin,safety_pitch*exp(-delta*3.))
  a=minf(1.16,a+safety_pitch)
  view_tilt=a
 elif not follow.active and link.valley.inside<0 and link.valley.shop_id<0:
  var back=Vector2(sin(view_yaw),cos(view_yaw))
  var foot=link.shown[link.mine]
  var base=flora.height(foot)
  var margin=0.
  for i in range(1,21):
   var radius=i*.014
   var rise=flora.height(foot+back*radius)-base+.002
   margin=maxf(margin,atan2(rise,radius)-a)
  safety_pitch=maxf(margin,safety_pitch*exp(-delta*3.))
  a=minf(1.24,a+safety_pitch)
  view_tilt=a
 var env=camera.environment
 if follow.active:
  panorama=outlook.update(self,delta)
  reach=minf(4.,panorama)
 else:
  outlook.previous=-1
  reach=maxf(.54,span*1.98)
  panorama=reach
 env.fog_enabled=cinema and options.factor("mist")>0.
 if env.fog_enabled:
  env.fog_mode=Environment.FOG_MODE_DEPTH
  env.fog_depth_begin=dist+span*lerpf(.085,-.034,air.deep)
  env.fog_depth_end=dist+reach*.89
  env.fog_depth_curve=lerpf(1.86,1.04,air.deep)
  env.fog_density=.99 if options.number("grade")>0 else .92
  env.fog_light_color=env.background_color
  env.fog_light_energy=.76+.12*air.damp
  env.fog_sun_scatter=.12
 camera.near=.006 if cinema else maxf(.02,dist-clip)
 camera.far=dist+reach if cinema else dist+clip+camera.size*1.5
 sky.shadow_opacity=(1.-smoothstep(.65,1.65,span))*(.91-.09*air.deep)
 sky.shadow_enabled=span<1.65 and options.values.shadow>0
 sky.directional_shadow_max_distance=minf(camera.far,dist+minf(.235,span*1.15))
 sky.shadow_bias=.035
 sky.shadow_normal_bias=.32
 sky.shadow_blur=1.85
 if absf(ruler.metres-camera.size*100.)>.005:
  ruler.metres=camera.size*100.
  ruler.queue_redraw()
 camera.position=center+Vector3(sin(view_yaw)*cos(a),sin(a),cos(view_yaw)*cos(a))*dist
 camera.look_at(center)
 if follow.active:follow.place(self,delta)
 if options.enabled("cascade"):
  sky.shadow_blur=.5
  sky.shadow_bias=.05
  sky.shadow_normal_bias=.58
  if follow.active:
   sky.shadow_opacity=.99
   sky.directional_shadow_max_distance=minf(.46,camera.far)
 if follow.active:sky.directional_shadow_max_distance=minf(options.factor("shadow_end"),camera.far)
 sky.shadow_opacity*=options.factor("shade_depth")
 link.hunt.woods_view.refresh(self)

 if not follow.active:
  # Fixed world lattice. Tilt never rescales the terrain. A pair of
  # neighbouring levels shares every second sample, including the origin.
  var extent=camera.size*sqrt(1.+pow(1./(aspect*sin(.62)),2.))+.38*span
  var extra=maxf(0.,2.*elevation/tan(lerpf(.62,1.18,high_pitch))-.26*span)
  extent+=extra*smoothstep(1.8,14.,span)
  extent=maxf(extent,span*3.6*(1.-smoothstep(9.,19.,span)))

  var ratio=maxf(extent/188.,1./256.)
  var step=pow(2.,ceil(log(ratio)/log(2.)))
  mat.set_shader_parameter("side",step*192.)
  mat.set_shader_parameter("morph",smoothstep(.72,1.,ratio/step))
  land.position=Vector3(snappedf(center.x,step*2.),0,snappedf(center.z,step*2.))
 # Fixed grid covering the complete walkable rectangle plus a coarse apron.
 var mesh=close_grid if follow.active else map_grid
 if land.mesh!=mesh:land.mesh=mesh
 mat.set_shader_parameter("local_grid",follow.active)
 if follow.active:land.position=Vector3(444.5,0.,456.)
 mat.set_shader_parameter("span",span)
 flora.refresh(focus,span,aspect,a,view_yaw,elevation)
 flora.material.set_shader_parameter("observer",focus)
 flora.material.set_shader_parameter("far_limit",minf(reach,1.2) if follow.active else 0.)
 flora.view_horizon(focus,panorama if follow.active else 0.)
func _process(delta):
 if options.bench.touring:return
 if link.tavern or link.hunt.modal.visible:
  follow.button.hide()
  return
 var dt=minf(delta,.25)
 sim_clock+=dt
 air.step(dt)
 for shader in [mat,grade,flora.material,flora.undergrowth]:
  shader.set_shader_parameter("sim_clock",sim_clock)
 if options.opened or link.panel.visible or link.actions.visible or link.lab.visible:cancel_touch()
 apply_pair()
 drive(dt)

# Link calls this after stepping both actors and before projecting labels.
func sync_view(delta):
 var dt=minf(delta,.25)
 var mount=link.valley.horses[link.mine]
 var actor=link.valley.people[link.mine].position
 flora.material.set_shader_parameter("actor_pos",actor+Vector3.UP*.009)
 flora.undergrowth.set_shader_parameter("actor_pos",actor)
 if flora.realism:flora.update_meadow(actor,sim_clock,air.gust,weather)
 mat.set_shader_parameter("mount_at",Vector4(mount.position.x,mount.position.z,sin(mount.rotation.y),cos(mount.rotation.y)))
 target=link.shown[link.mine]+(Vector2.ZERO if options.values.lens>=2 else link.hunt.lead)
 update_camera(minf(delta,.15))
 weather.step(0. if link.role==2 else dt)
 climate.step(dt)
 shore.step(self,dt)
 trails.step(dt)
 light_at(hour+dt*24./(1800. if link.hunt.active() else DAY_SECONDS) if running_clock and link.role!=2 else hour)

var tap=Vector2.ZERO
var aim=Vector2.ZERO
var stick=false
var multi=false
var moved=false
var last_touch=-1000
var send_timer=0.
func zoom(k):
 if follow.active:
  follow.zoom=clampf(follow.zoom*k,.77,1.48)
  return
 width=clampf(width*k,MIN_SPAN,MAX_SPAN)
func reset_pair():
 pose=fingers.values() if fingers.size()==2 else []
 start_pose=pose.duplicate()
 gesture=""
 if fingers.is_empty():
  multi=false
  stop_drive()
func apply_pair():
 if pose.size()!=2 or fingers.size()!=2:return
 var now=fingers.values()
 var u=pose[1]-pose[0]
 var v=now[1]-now[0]
 if minf(u.length(),v.length())<25.:
  reset_pair()
  return
 if gesture=="":
  if absf(u.angle_to(v))<.035 and absf(u.length()-v.length())<6.:return
  gesture="orbit"
 yaw=wrapf(yaw+u.angle_to(v),-PI,PI)
 zoom(u.length()/v.length())
 pose=now
func stop_drive():
 if not stick:return
 stick=false;aim=Vector2.ZERO
 var i=link.mine
 if link.role==2:link.order(link.shown[i])
 else:
  link.paths[i]=[]
  link.goal[i]=link.pos[i]
func cancel_touch():
 follow.look_id=-99
 fingers.clear()
 reset_pair()
 moved=true
func drive(dt):
 if not stick:return
 var i=link.mine
 var p=link.shown[i]
 var dir=aim.rotated(-view_yaw)
 if link.role==2:
  send_timer-=dt
  if send_timer<=0:
   link.order(p+dir*.0045)
   send_timer=.1
  return
 var nav=link.mounted_grid if link.rider[i] else link.walking
 var step=dir*minf(.011,maxf(.0007,dt*.13))
 link.pending[i]=-1
 link.work[i]=0.
 link.paths[i]=[]
 link.goal[i]=p
 if aim.length()<.12:return
 for vec in [step,Vector2(step.x,0),Vector2(0,step.y)]:
  var q=p+vec
  if vec.length()<.00003 or not Rect2(link.START,Vector2(4,1)).has_point(q):continue
  if nav.is_point_solid(link.cell(q)) or not link.clear_segment(p,q,nav):continue
  link.paths[i]=[q];link.goal[i]=q
  break
func press(id,p):
 if follow.active and follow.look_id!=-99 and fingers.is_empty() and p.x>=get_viewport().get_visible_rect().size.x*.44:
  fingers[follow.look_id]=follow.prev
  follow.look_id=-99
  follow.hold=2.1
  fingers[id]=p
  multi=true
  moved=true
  reset_pair()
  return
 if follow.active and not multi and p.x>=get_viewport().get_visible_rect().size.x*.44 and follow.look_id==-99:
  follow.look_id=id
  follow.prev=p
  follow.start=p
  follow.looking=false
  return
 apply_pair()
 fingers[id]=p
 if fingers.size()==1:
  tap=p;moved=false;multi=false
 else:
  multi=true
  stop_drive()
 reset_pair()
func drag(id,p):
 if id==follow.look_id:
  follow.drag(self,p)
  return
 if not fingers.has(id):return
 fingers[id]=p
 if multi:return
 if tap.distance_to(p)>15.:moved=true
 if moved and tap.x<get_viewport().get_visible_rect().size.x*.44 and not link.picking and link.valley.trades.pending_drop=="":
  if link.valley.shops[2].loft.visible:link.floor_change()
  stick=true;aim=(p-tap).limit_length(60.)/60.
func release(id,p,canceled=false):
 if id==follow.look_id:
  follow.look_id=-99
  if not canceled and not follow.looking and not stick and follow.start.distance_to(p)<12.:link.pick(p)
  return
 if not fingers.has(id):return
 apply_pair()
 var pick=not canceled and not multi and not moved and tap.distance_to(p)<=15.
 fingers.erase(id)
 reset_pair()
 if pick:link.pick(p)
func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:cancel_touch()
func _input(e):
 if options and options.bench.touring:
  if e.is_action_pressed("ui_cancel") or (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
   options.bench.cancel()
  get_viewport().set_input_as_handled()
  return
 if world_map.sheet.visible:
  if e.is_action_pressed("ui_cancel"):
   world_map.close()
   get_viewport().set_input_as_handled()
  return
 if e is InputEventScreenTouch or e is InputEventScreenDrag:last_touch=Time.get_ticks_msec()
 if link.tavern or link.hunt.modal.visible or options.opened or link.panel.visible or link.actions.visible or link.lab.visible:
  cancel_touch()
  return
 if e is InputEventScreenTouch and not e.pressed:release(e.index,e.position,e.canceled)
 elif e is InputEventScreenDrag:drag(e.index,e.position)
 elif e is InputEventMouseButton and e.button_index==1 and not e.pressed:release(-1,e.position)
 elif e is InputEventMouseMotion and e.device!=-1 and Time.get_ticks_msec()-last_touch>350:drag(-1,e.position)
func _unhandled_input(e):
 if world_map.sheet.visible:return
 if link.tavern or link.hunt.modal.visible or options.opened or link.panel.visible or link.lab.visible or link.actions.visible:return
 if e is InputEventScreenTouch and e.pressed:press(e.index,e.position)
 elif e.device!=-1 and Time.get_ticks_msec()-last_touch>350:
  if e is InputEventMouseButton and e.pressed:
   if e.button_index==1:press(-1,e.position)
   if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom(.77)
   if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom(1.3)
  elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
   if follow.active:follow.rotate(self,e.relative)
   else:yaw+=e.relative.x*.006

# Restore original per-instance materials on return to the normal renderer.
var saved_surfaces=[]
var style_id=-1
var style_art=-1
var style_mode=-1
func apply_style():
 if link.hunt==null or not follow.dome.is_inside_tree():return
 var value=options.values
 var index=0 if value.style==0 else options.number("pixel_tex")
 if style_id==index and style_art==value.art and style_mode==value.style:return
 style_mode=value.style
 style_art=value.art
 style_id=index
 var cell=index*.01
 for shader in [mat,grade,flora.material,flora.undergrowth,flora.meadow_mat]+link.hunt.canopies:
  shader.set_shader_parameter("pixel_cell",0. if shader==grade and value.style==2 else cell)
 for entry in saved_surfaces:
  var part=entry[0].get_ref()
  if not part:continue
  if entry[1]<0:part.material_override=entry[2]
  else:part.set_surface_override_material(entry[1],entry[2])
 saved_surfaces.clear()
 for actor in link.valley.people:actor.outfit(value.art==1)
 link.hunt.woods_view.outfit(value.art==1)
 if index==0 and value.art==0:return
 var cache={}
 for part in vp.find_children("*","MeshInstance3D",true,false):
  if part.mesh==null or not part.is_inside_tree():continue
  # The grove owns its nearest textures and two-sided alpha scissor in every mode.
  if part.has_meta("hearth_glass") or part in link.valley.trees or part.get_parent()==link.hunt.understory:continue
  var hero=value.art==1 and (link.valley.people[0].rig.is_ancestor_of(part) or link.valley.people[1].rig.is_ancestor_of(part))
  if not hero and index==0:continue
  var whole=part.material_override!=null
  for i in (1 if whole else part.mesh.get_surface_count()):
   var source=part.material_override if whole else part.get_active_material(i)
   if not source is StandardMaterial3D:continue
   if source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA or source.emission_enabled or source.billboard_mode!=0:continue
   var group=0
   if hero:
    group=2 if str(part.name).begins_with("Ranger") else 1
   var key=source.get_instance_id()*4+group
   if not cache.has(key):
    var pixel=ShaderMaterial.new()
    pixel.shader=preload("res://wood/pixel.gdshader")
    if source.albedo_texture:pixel.set_shader_parameter("skin_map",source.albedo_texture)
    pixel.set_shader_parameter("cell",maxf(1.,cell))
    pixel.set_shader_parameter("carved",group)
    pixel.set_shader_parameter("dye",source.albedo_color)
    pixel.set_shader_parameter("uv_scale",Vector2(source.uv1_scale.x,source.uv1_scale.y))
    pixel.set_shader_parameter("vertex_tint",source.vertex_color_use_as_albedo)
    pixel.set_shader_parameter("cut",source.alpha_scissor_threshold if source.transparency!=0 else 0.)
    cache[key]=pixel
   saved_surfaces.append([weakref(part),-1 if whole else i,source if whole else part.get_surface_override_material(i)])
   if whole:part.material_override=cache[key]
   else:part.set_surface_override_material(i,cache[key])

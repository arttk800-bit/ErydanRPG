extends RefCounted
# The scene scale is 0.01 per metre. Keep camera motion separate from locomotion.
var active=false
var mode=-1
var mine=-1
var last=Vector2.INF
var pitch=0.
var tilt=.15
var hold=0.
var arm=.052
var ground_y=0.
var zoom=1.
var look_id=-99
var start=Vector2.ZERO
var prev=Vector2.ZERO
var looking=false
var horizon=ShaderMaterial.new()
var dome=MeshInstance3D.new()
var optics=MeshInstance3D.new()
var lens_light=ShaderMaterial.new()
var bodies=[]
var button
func setup(w):
 horizon.shader=preload("res://horizon.gdshader")
 horizon.set_shader_parameter("grain",w.mat.get_shader_parameter("grain"))
 dome.mesh=QuadMesh.new()
 dome.mesh.size=Vector2(2,2)
 dome.material_override=horizon
 dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 dome.extra_cull_margin=2.
 dome.position.z=-.1
 w.camera.add_child(dome)
 lens_light.shader=preload("res://wood/sun_optics.gdshader")
 lens_light.render_priority=90
 optics.mesh=dome.mesh
 optics.material_override=lens_light
 optics.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 optics.position.z=-.1
 optics.extra_cull_margin=2.
 optics.hide()
 w.camera.add_child(optics)
 setup_mist(w)
 set_samples(w.options.number("beam_steps"))
 for actor in w.link.valley.people:
  var pieces=[]
  for obj in actor.rig.find_children("*","MeshInstance3D",true,false):
   if obj is MeshInstance3D and (obj.skin!=null or obj==actor.mantle or actor.pack.is_ancestor_of(obj)):pieces.append([obj,obj.cast_shadow])
  bodies.append(pieces)
 button=w.options.button(Button.new(),"",toggle.bind(w))
 w.options.add_child(button)
 button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 button.offset_left=24
 button.offset_top=-81
 button.offset_right=141
 button.offset_bottom=-23
 button.hide()
func toggle(w):
 w.options.adjust("lens",1 if w.options.values.lens==2 else -1)
func rotate(w,d):
 var size=w.get_viewport().get_visible_rect().size
 w.yaw=wrapf(w.yaw-d.x*3.65/size.x,-PI,PI)
 pitch=clampf(pitch+d.y*1.54/size.y,-1.10,.72)
 hold=2.1
func drag(w,p):
 if looking:
  rotate(w,p-prev)
 elif start.distance_to(p)>11.:
  looking=true
  var delta=p-start
  rotate(w,delta.normalized()*(delta.length()-11.))
 prev=p
func begin(w,dt):
 var l=w.link
 var v=l.valley
 var i=l.mine
 var lens=w.options.values.lens
 active=lens>=2 and v.inside<0 and v.shop_id<0
 dome.visible=active
 w.ruler.visible=not active
 button.visible=active and not (w.options.opened or l.panel.visible or l.lab.visible or l.actions.visible or l.tavern or l.hunt.modal.visible)
 button.text="1-е лицо" if lens==2 else "3-е лицо"
 var next=lens if active else -1
 if next!=mode or mine!=i:
  if mode<0 or next<0 or mine!=i:w.cancel_touch()
  for j in 2:
   for part in bodies[j]:
    part[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if next==3 and j==i else part[1]
  if mode<0 or mine!=i:
   last=Vector2.INF
   w.yaw=v.people[i].rotation.y
  mode=next
  mine=i
  pitch=0.
  hold=0.
 if not active:return
 var p=l.shown[i]
 var jump=last.distance_squared_to(p)>.0225
 var mounted=l.rider[i]
 last=p
 hold=maxf(0.,hold-dt)
 if jump:
  ground_y=v.foot(p).y
  w.view_yaw=w.yaw
  arm=.065 if mounted else .05
 # Preserve the last user heading, even when walking sideways or reversing.
 var rotation_step=angle_difference(w.view_yaw,w.yaw)*(1.-exp(-dt*12.))
 var max_turn=minf(.26,dt*4.2)
 w.view_yaw=wrapf(w.view_yaw+clampf(rotation_step,-max_turn,max_turn),-PI,PI)
 var y=v.foot(p).y
 if w.shore.depth(p)>.85:y=maxf(y,w.shore.LEVEL-.012)
 ground_y=clampf(lerpf(ground_y,y,1.-exp(-dt*9.)),y-.004,y+.004)
func place(w,dt):
 var l=w.link
 var cam=w.camera
 var actual_tilt=tilt
 var first=mode==3
 var p=l.shown[mine]
 var back=Vector2(sin(w.view_yaw),cos(w.view_yaw))
 var right=Vector2(back.y,-back.x)
 var seat=w.chase
 var y=ground_y
 var ahead=(w.flora.height(p-back*.034)+w.flora.height(p-back*.066))*.5
 var slope=clampf(atan2(y-ahead,.05),-.31,.31)
 var angle=(.075 if first else .125)+pitch+slope*(.045 if first else .12)
 tilt+=clampf((angle-tilt)*(1.-exp(-dt*(11. if hold>0. else 5.))),-.16,.16)
 var fov=(84. if first else 71.)
 cam.fov=clampf(clampf(rad_to_deg(2.*atan(tan(deg_to_rad(fov*.5))*w.vp.size.aspect()/1.95)),62.,101.)*w.options.factor("fov"),31.,130.)
 cam.near=.0008 if first else .0016
 var origin=p
 var height=y
 if first:
  origin-=back*.0015
  height+=.0164+.0089*seat
 else:
  var length=(.053+.021*seat)*zoom*w.options.factor("arm")
  var side=.0056*(1.-seat*.65)
  var anchor=.013+.0044*seat
  var safe=length
  # Pull in continuously as the player looks up, keeping headroom below the pivot.
  var upward=smoothstep(.04,.44,-tilt)
  safe=minf(safe,(anchor-.003)/maxf(.001,-sin(tilt)))
  var lift=0.
  # The navigation grid also marks open space near trunks. Use canopy
  # cutouts in the forest and retain wall collisions around buildings.
  for n in range(1,25):
   var r=length*n/24.
   var sample=p+back*r*cos(tilt)+right*side*(n/24.)
   var cell=l.cell(sample)
   if (p.x<443.34 or p.x>445.72) and l.mounted_grid.is_in_boundsv(cell) and l.mounted_grid.is_point_solid(cell) and cell!=l.cell(p):
    safe=maxf(.012,r-.007)
    break
   lift=maxf(lift,(w.flora.height(sample)+.003-y-anchor-r*sin(tilt))*24./n)
  arm=minf(safe,lerpf(arm,safe,1.-exp(-dt*3.4)))
  origin+=back*arm*cos(tilt)+right*side*minf(1.,arm/.035)
  height+=anchor+arm*sin(tilt)
  height=maxf(height+lift*arm/length,w.flora.height(origin)+.003)
  if w.shore.depth(origin)>0.:height=maxf(height,w.shore.LEVEL+.004)
  actual_tilt=lerpf(atan2(height-y-anchor,arm*cos(tilt)),tilt,upward)
 cam.position=Vector3(origin.x,height,origin.y)
 cam.rotation=Vector3(-actual_tilt,w.view_yaw,0.)
 w.view_tilt=actual_tilt
 cam.far=w.panorama+(0. if first else arm)
 var fog=w.options.factor("mist")
 var offset=0. if first else arm
 cam.environment.fog_enabled=fog>0
 cam.environment.fog_density=minf(.99,fog*2.83)
 cam.environment.fog_depth_begin=offset+maxf(.013,.18-.14286*fog)
 cam.environment.fog_depth_end=offset+w.panorama*clampf(1.38667-.66667*fog,.38,.98)
 cam.environment.fog_depth_curve=fog_curve(w)
 w.sky.directional_shadow_max_distance=.245

# Reuse the sky quad as view-aligned light samples. Real positions are
# needed for Godot's directional shadow cascades and ordinary depth testing.
const SAMPLES=24
var sample_count=16
var haze=ShaderMaterial.new()
var layers=Node3D.new()
func setup_mist(w):
 haze.shader=preload("res://wood/sunmist.gdshader")
 haze.render_priority=-10
 layers.hide()
 w.camera.add_child(layers)
 for i in SAMPLES:
  var slice=MeshInstance3D.new()
  slice.mesh=dome.mesh
  slice.material_override=haze
  slice.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var depth=.009+.29*(i+.5)/SAMPLES
  slice.position.z=-depth
  slice.scale=Vector3(depth,depth,1.)
  layers.add_child(slice)

func illuminate(w,amount):
 layers.visible=active and amount>.001 and w.sky.shadow_enabled
 if not layers.visible:return
 var extent=tan(deg_to_rad(w.camera.fov)*.5)*1.01
 layers.scale=Vector3(extent,extent/w.vp.size.aspect(),1.)
 haze.set_shader_parameter("scattering",amount*.38/sample_count)

func fog_curve(w):
 return maxf(.67,1.92-w.options.factor("mist")-.28*w.air.damp)

func set_samples(count):
 sample_count=count
 for i in layers.get_child_count():
  var slice=layers.get_child(i)
  slice.visible=i<sample_count
  if not slice.visible:continue
  var depth=.009+.29*(i+.5)/sample_count
  slice.position.z=-depth
  slice.scale=Vector3(depth,depth,1.)

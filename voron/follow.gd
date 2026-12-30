extends RefCounted
# The scene scale is 0.01 per metre. Keep camera motion separate from locomotion.
var active=false
var mode=-1
var mine=-1
var last=Vector2.INF
var speed=0.
var pitch=0.
var tilt=.15
var hold=0.
var arm=.052
var ground_y=0.
var phase=0.
var zoom=1.
var look_id=-99
var start=Vector2.ZERO
var prev=Vector2.ZERO
var looking=false
var horizon=ShaderMaterial.new()
var dome=MeshInstance3D.new()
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
 setup_mist(w)
 for actor in w.link.valley.people:
  var pieces=[]
  for obj in actor.rig.find_children("*","MeshInstance3D",true,false):
   if obj is MeshInstance3D and obj.skin!=null:pieces.append([obj,obj.cast_shadow])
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
 w.yaw=wrapf(w.yaw-d.x*4.25/size.x,-PI,PI)
 pitch=clampf(pitch-d.y*1.72/size.y,-.73,.72)
 hold=2.1
func drag(w,p):
 if start.distance_to(p)>11.:looking=true
 if looking:rotate(w,p-prev)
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
 var moving=not jump and last.distance_squared_to(p)>0.
 var mounted=l.rider[i]
 var rate=1.-exp(-dt*5.)
 speed=lerpf(speed,clampf(last.distance_to(p)/maxf(.00001,dt)/(.105 if mounted else .06),0.,1.) if moving else 0.,rate)
 last=p
 hold=maxf(0.,hold-dt)
 var actor=v.people[i]
 if jump:
  ground_y=v.foot(p).y
  w.view_yaw=w.yaw
  speed=0.
  arm=.065 if mounted else .05
 if look_id==-99 and hold<=0. and not w.stick and not w.multi and moving:
  w.yaw=lerp_angle(w.yaw,actor.rotation.y,1.-exp(-dt*(4.1 if mounted else 6.)))
  pitch=lerpf(pitch,0.,1.-exp(-dt*1.7))
 var manual=hold>0. or look_id!=-99 or w.multi
 var rotation_step=angle_difference(w.view_yaw,w.yaw)*(1.-exp(-dt*(23. if manual else 12.)))
 w.view_yaw=wrapf(w.view_yaw+(rotation_step if manual else clampf(rotation_step,-dt*2.78,dt*2.78)),-PI,PI)
 var y=v.foot(p).y
 ground_y=clampf(lerpf(ground_y,y,1.-exp(-dt*14.)),y-.002,y+.002)
 phase+=dt*(10.+speed*3.)
func place(w,dt):
 var l=w.link
 var cam=w.camera
 var first=mode==3
 var p=l.shown[mine]
 var back=Vector2(sin(w.view_yaw),cos(w.view_yaw))
 var right=Vector2(back.y,-back.x)
 var seat=w.chase
 var y=ground_y
 var ahead=w.flora.height(p-back*.049)
 var slope=clampf(atan2(y-ahead,.049),-.38,.38)
 var angle=(.088 if first else .155)+pitch+slope*(.58 if first else .74)
 tilt=lerpf(tilt,angle,1.-exp(-dt*(17. if hold>0. else 6.)))
 var fov=(84. if first else 71.)+speed*(3.+seat*4.)
 cam.fov=clampf(rad_to_deg(2.*atan(tan(deg_to_rad(fov*.5))*w.vp.size.aspect()/1.95)),62.,101.)
 cam.near=.0008 if first else .0016
 var origin=p
 var height=y
 if first:
  origin-=back*.0015
  height+=.0164+.0089*seat+sin(phase)*speed*.00018
 else:
  var length=(.053+.021*seat+.007*speed)*zoom
  var side=.0056*(1.-seat*.65)
  var anchor=.013+.0044*seat
  var safe=length
  # Shorten immediately against walls and trunks. Ease back out when clear.
  for n in range(1,25):
   var r=length*n/24.
   var sample=p+back*r*cos(tilt)+right*side*(n/24.)
   var cell=l.cell(sample)
   if l.mounted_grid.is_in_boundsv(cell) and l.mounted_grid.is_point_solid(cell) and cell!=l.cell(p):
    safe=maxf(.012,r-.007)
    break
   if w.flora.height(sample)+.003>y+anchor+r*sin(tilt):
    safe=maxf(.012,r-.004)
    break
  arm=minf(safe,lerpf(arm,safe,1.-exp(-dt*4.7)))
  origin+=back*arm*cos(tilt)+right*side*minf(1.,arm/.035)
  height+=anchor+arm*sin(tilt)
  height=maxf(height,w.flora.height(origin)+.003)
 cam.position=Vector3(origin.x,height,origin.y)
 cam.rotation=Vector3(-tilt,w.view_yaw,0.)
 w.view_tilt=tilt
 cam.far=w.reach+(0. if first else arm)
 var fog=w.options.values.mist
 var offset=0. if first else arm
 cam.environment.fog_enabled=fog>0
 cam.environment.fog_density=.99
 cam.environment.fog_depth_begin=offset+[.09,.135,.08,.048][fog]
 cam.environment.fog_depth_end=offset+w.reach*[.96,.97,.88,.74][fog]
 cam.environment.fog_depth_curve=fog_curve(w)
 w.sky.directional_shadow_max_distance=.245

# Reuse the sky quad as view-aligned light samples. Real positions are
# needed for Godot's directional shadow cascades and ordinary depth testing.
const SAMPLES=24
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
 haze.set_shader_parameter("scattering",amount*.23/SAMPLES)

func fog_curve(w):
 return maxf(.67,[1.72,1.66,1.22,.96][w.options.values.mist]-.28*w.air.damp)

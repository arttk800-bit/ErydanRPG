extends Node
var w
var deep=0.
var gust=.2
var flow=0.
var shade=0.
var damp=0.
var mist=ShaderMaterial.new()
var wisps=[]
var players=[]
var counter=0.
func setup(world):
 w=world
 if not w.options.values.safe:enable_layers()
func enable_layers():
 if not players.is_empty():return
 mist.shader=preload("res://wild/air.gdshader")
 mist.set_shader_parameter("grain",w.mat.get_shader_parameter("grain"))
 var quad=QuadMesh.new()
 quad.size=Vector2(.137,.093)
 quad.material=mist
 for i in 20:
  var x=107.+i*9.38
  var z=w.link.hunt.trail(x)+sin(2.42*i)*4.3
  var node=MeshInstance3D.new()
  node.mesh=quad
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.extra_cull_margin=.068
  node.position=w.link.valley.ground(w.link.valley.spot(Vector2(x,z)))+Vector3.UP*.031
  w.vp.add_child(node)
  wisps.append(node)
 for file in ["home","wood","rain","embers"]:
  var p=AudioStreamPlayer2D.new()
  p.stream=load("res://wild/"+file+".wav")
  p.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
  p.volume_db=-70.
  p.max_distance=5000.
  add_child(p)
  players.append(p)
func step(dt):
 var p=w.link.shown[w.link.mine]
 var local=(p-w.link.BASE)*100.
 var time=w.sim_clock
 var weather=w.weather
 var inside=w.link.valley.inside>=0 or w.link.valley.shop_id>=0
 var forest=smoothstep(83.,158.,local.x)*(1.-smoothstep(325.,370.,local.x))
 deep=lerpf(deep,forest,1.-exp(-dt*2.7))
 damp=clampf(weather.rain+.54*weather.snow+.38*weather.gale,0.,1.)
 var breeze=.5+.3*sin(time*.78)+.2*sin(time*1.72)
 gust=.12+breeze*.36+weather.rain*.46+weather.gale*.97
 flow+=dt*(.5+gust)
 shade=smoothstep(.1,.77,sin(local.x*.041+time*.114)+.36*cos(local.y*.064-time*.18))*.21
 if w.options.values.safe:
  if not players.is_empty():
   for player in players:
    player.stop()
    player.queue_free()
   players.clear()
   for node in wisps:node.queue_free()
   wisps.clear()
  return
 if players.is_empty():enable_layers()
 mist.set_shader_parameter("wind_time",flow)
 mist.set_shader_parameter("damp",damp)
 mist.set_shader_parameter("air_color",w.camera.environment.background_color)
 mist.set_shader_parameter("sunlit",(1.-damp)*(1.-shade)*smoothstep(.16,.75,w.sky.light_energy))
 counter-=dt
 if counter>0:return
 counter=.12
 for node in wisps:
  node.visible=not inside and w.options.values.grade>0 and node.position.distance_squared_to(w.camera.position)<.34 and w.options.values.lens!=1
 var center=get_viewport().get_visible_rect().size*.5
 var source=w.link.hunt.CAMP+Vector2(0,-.02)
 var offset=source-p
 var camp=1.-smoothstep(.023,.18,offset.length())
 var village=1.-smoothstep(.14,.86,p.distance_to(w.link.BASE))
 var gain=[village*.57*(1.-damp*.65)*smoothstep(.2,.8,w.sky.light_energy),(.075+.20*deep+.17*breeze)*(1.-.44*damp),weather.rain*.56,camp*.71]
 var level=[0.,.56,1.][w.options.values.ambient]*(.19 if inside else 1.)
 for i in players.size():
  var player=players[i]
  var delta=offset if i==3 else w.link.BASE-p if i==0 else Vector2.ZERO
  player.position=center+Vector2(center.x*clampf(delta.rotated(w.view_yaw).x*6.,-.86,.86),0)
  var volume=gain[i]*level
  if volume>.003 and not player.playing:player.play()
  player.volume_db=move_toward(player.volume_db,linear_to_db(maxf(.0003,volume)),8.)
  if volume<=.003 and player.volume_db< -56.:player.stop()

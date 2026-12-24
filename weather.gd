extends Node
var rain=0.
var snow=0.
var gale=0.
var wet=0.
var cover=0.
var ice=0.
var mode=0
var season=0
var active=3
var clock=330.
var density=.79
var accumulation=true
var world
var autumn=1.
var green=0.
var local_time=0.
const YEAR=[[1,2,1,2],[1,1,2,1],[1,2,1,2],[3,4,1,3]]
func setup(w):
 world=w
 var image=Image.create_from_data(1536,1024,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://fresh.bin"))
 w.mat.set_shader_parameter("fresh",ImageTexture.create_from_image(image))
func step(dt):
 clock=fmod(clock+dt,480.)
 var current=season if season!=0 else 1+int(clock/120.)
 if active!=current:local_time=0.
 active=current
 local_time=fmod(local_time+dt,120.)
 var state=YEAR[active-1][int(local_time/30.)] if mode==0 else mode
 rain=move_toward(rain,1. if state==2 else 0.,dt*.48)
 snow=move_toward(snow,1. if state>=3 else 0.,dt*.42)
 gale=move_toward(gale,1. if state==4 else 0.,dt*.32)
 autumn=move_toward(autumn,1. if active==3 else 0.,dt*.14)
 green=move_toward(green,1. if active==1 else 0.,dt*.15)
 var freezing=active==4
 var melt=.0 if freezing else (.028 if active==1 else .043)
 var thaw=minf(cover,dt*(1.-snow)*(melt+.06*rain))
 cover=clampf(cover+dt*snow*(.044+.045*gale)-thaw,0,1)
 wet=clampf(wet+dt*(.115*rain-.037*(1.-rain)-.047*snow)+thaw*.68,0,1)
 ice=move_toward(ice,1. if freezing else 0.,dt*(.052 if freezing else .034))
 world.parties.ice_state(freezing and ice>=.98)
 if world.parties.on_ice():ice=maxf(ice,.93)
 var coat=cover if accumulation else 0.
 world.parties.snow=coat
 world.parties.contact.set_shader_parameter("snow",coat)
 var land=world.mat
 land.set_shader_parameter("wet",wet)
 land.set_shader_parameter("coat",coat)
 land.set_shader_parameter("freeze",ice)
 land.set_shader_parameter("autumn",autumn)
 land.set_shader_parameter("green",green)
 for m in [world.flora.material,world.flora.undergrowth]:
  m.set_shader_parameter("coat",coat)
  m.set_shader_parameter("autumn",autumn)
  m.set_shader_parameter("green",green)
  m.set_shader_parameter("wind",.15+.42*rain+.85*gale)
 var fx=world.grade
 fx.set_shader_parameter("storm",Vector3(rain,snow,gale))
 fx.set_shader_parameter("density",density*(1.-smoothstep(80.,290.,world.span)))
 fx.set_shader_parameter("haze",1.-smoothstep(130.,450.,world.span))

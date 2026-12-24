extends Node
var rain=0.
var snow=0.
var gale=0.
var wet=0.
var cover=0.
var mode=0
var clock=0.
var density=1.
var puddles=true
var accumulation=true
var world
const CYCLE=[1,2,1,3,4,3,1,2,4,1]
func setup(w):
 world=w
func step(dt):
 clock=fmod(clock+dt,CYCLE.size()*45.)
 var state=CYCLE[int(clock/45.)] if mode==0 else mode
 rain=move_toward(rain,1. if state==2 else 0.,dt*.48)
 snow=move_toward(snow,1. if state>=3 else 0.,dt*.42)
 gale=move_toward(gale,1. if state==4 else 0.,dt*.32)
 var thaw=minf(cover,dt*(1.-snow)*(.043+.06*rain))
 cover=clampf(cover+dt*snow*(.062+.065*gale)-thaw,0,1)
 wet=clampf(wet+dt*(.115*rain-.037*(1.-rain)-.047*snow)+thaw*.68,0,1)
 var coat=cover if accumulation else 0.
 var damp=wet if puddles else 0.
 world.parties.snow=coat
 world.parties.contact.set_shader_parameter("snow",coat)
 var land=world.mat
 land.set_shader_parameter("wet",damp)
 land.set_shader_parameter("coat",coat)
 land.set_shader_parameter("rain",rain)
 for m in [world.flora.material,world.flora.undergrowth]:
  m.set_shader_parameter("coat",coat)
  m.set_shader_parameter("wind",.15+.42*rain+.85*gale)
 var fx=world.grade
 fx.set_shader_parameter("storm",Vector3(rain,snow,gale))
 fx.set_shader_parameter("density",density*(1.-smoothstep(80.,290.,world.span)))
 fx.set_shader_parameter("haze",1.-smoothstep(130.,450.,world.span))

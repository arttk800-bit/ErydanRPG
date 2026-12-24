extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var menu=s.options
 var w=s.weather
 var initial=menu.values.duplicate()
 assert(not s.sky.shadow_enabled and s.land.cast_shadow==0)
 for i in 4:
  menu.values.preset=i-1
  menu.adjust("preset",1)
  assert(s.flora.grass==i)
  assert(menu.values.fps==initial.fps)
 menu.adjust("shadow",-1)
 assert(menu.values.preset==4)
 menu.show_page(1)
 w.mode=2
 for j in 65:w.step(.2)
 assert(w.wet>.95 and w.rain>.99)
 w.mode=4
 for j in 70:w.step(.2)
 assert(w.cover>.98 and w.gale>.99)
 w.mode=1
 w.season=2
 for j in 300:w.step(.2)
 assert(w.wet<.01 and w.cover<.01)
 w.mode=0
 w.clock=0.
 w.season=1
 w.local_time=0.
 w.active=1
 w.step(37.)
 assert(w.rain==1.)
 menu.show_page(2)
 menu.values.count=20
 menu.restart()
 menu.values.scale=3
 menu.apply()
 s.parties.advance(.1,s.focus,29.)
 assert(s.parties.bands[0].batch.multimesh.visible_instance_count==20)
 assert(is_equal_approx(s.parties.size_factor,1.2))
 var config=ConfigFile.new()
 assert(config.load(menu.SAVE)==OK and config.get_value("graphics","preset")==4)
 menu.values=initial
 menu.apply()
 for key in initial:config.set_value("graphics",key,initial[key])
 config.save(menu.SAVE)
 print("WEATHER, PRESETS AND PARTIES OK")
 quit()

extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 w.options.select_profile(4)
 w.options.apply()
 w.vp.size=Vector2i(1536,709)
 w.weather.rain=0.
 w.weather.snow=0.
 w.weather.gale=0.
 for lens in [2,3]:
  w.options.values.lens=lens
  w.follow.begin(w,.05)
  for hour in [8.25,12.,17.2]:
   for pitch in [0.,-.90]:
    w.follow.pitch=pitch
    w.view_yaw=(hour-6.)*TAU/24.-PI*1.5
    for i in 12:w.follow.place(w,.12)
    w.light_at(hour)
    var sun=w.follow.horizon.get_shader_parameter("sun")
    var uv=w.camera.unproject_position(w.camera.position+sun)/Vector2(w.vp.size)
    if (hour==12. and pitch<0.) or (hour!=12. and pitch==0.):
     assert(uv.y>0. and uv.y<1. and w.follow.optics.visible)
     assert(w.follow.lens_light.get_shader_parameter("disk").distance_to(uv)<.001)
    print(lens," ",hour," ",pitch," ",uv," rays=",w.follow.lens_light.get_shader_parameter("beams") if w.follow.optics.visible else 0.)
 quit()

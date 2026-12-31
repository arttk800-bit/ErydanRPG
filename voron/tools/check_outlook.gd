extends SceneTree
func _initialize():
 call_deferred("run")
func run():
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 await process_frame
 w.options.values.lens=2
 w.options.values.distance=4
 w.options.apply()
 w.sync_view(.033)
 var o=w.outlook
 print("Bins ",o.canopy.size()," far batches ",w.flora.skyline.get_child_count())
 for x in [0.,35.,70.,100.,140.,165.,192.,235.,260.,285.]:
  var p=Vector2(443.,456.)+Vector2(x,w.link.hunt.trail(x))*.01
  print(x," east/west ",o.target(p,-PI/2.)," ",o.target(p,PI/2.)," density ",o.density(p))
 for lens in [2,3]:
  w.options.values.lens=lens
  w.sync_view(.033)
  var grid=w.land.mesh
  var origin=w.land.position
  for d in [0,1,2,3,5,6,7,8,9,4]:
   w.options.values.distance=d
   w.sync_view(.033)
   assert(w.land.mesh==grid and w.land.position==origin)
   assert(w.mat.get_shader_parameter("local_grid"))
   print("lens ",lens," mode ",d," far ",w.camera.far," fov ",w.camera.fov)
  var fov=w.camera.fov
  w.link.shown[w.link.mine]+=Vector2(.001,0.)
  w.sync_view(.033)
  assert(is_equal_approx(fov,w.camera.fov))
  for frame in 5:
   w.sync_view(.033)
   assert(is_equal_approx(fov,w.camera.fov) and w.land.position==origin)
 w.options.values.safe=0
 w.options.values.rays=3
 w.camera.rotation=Vector3(.4,-PI*.5,0.)
 w.weather.rain=0.
 w.weather.snow=0.
 w.weather.gale=0.
 w.light_at(17.2)
 assert(w.follow.optics.visible and w.follow.lens_light.get_shader_parameter("beams")>0.)
 w.light_at(0.)
 assert(not w.follow.optics.visible)
 assert(o.target(Vector2(443.,456.),PI*.5)>3.)
 var center=Vector2(444.4,456.+w.link.hunt.trail(140.)*.01)
 assert(o.target(center,0.)<1.3)
 assert(o.target(center,PI*.5,1.)>1.)
 for lens in [0,1]:
  w.options.values.lens=lens
  w.sync_view(.033)
  assert(w.land.mesh==w.map_grid)
 print("TEST COMPLETE")
 quit()

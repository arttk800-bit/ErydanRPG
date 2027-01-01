extends RefCounted
# Distances in world units (100 m). Measure canopy at the player and in
# three sight corridors. A clear exit opens the view before crossing it.
var canopy={}
var distance=0.
var wanted=0.
var sample_at=Vector2.INF
var sample_yaw=INF
var previous=-1

func index(groups):
 for group in groups:
  if group[0] not in ["Spire","Fir",0,1,2,3]:continue
  for items in group[1].values():
   for t in items:
    var cell=Vector2i((Vector2(t.origin.x,t.origin.z)*10.).floor())
    canopy[cell]=canopy.get(cell,0)+1

func density(p):
 var cell=Vector2i((p*10.).floor())
 var total=0.
 for y in range(-1,2):
  for x in range(-1,2):
   var key=cell+Vector2i(x,y)
   var d=p*10.-(Vector2(key)+Vector2(.5,.5))
   total+=canopy.get(key,0)*(1.-smoothstep(.35,1.5,d.length()))
 return smoothstep(.5,5.,total)

func target(p,yaw,road=0.):
 var front=Vector2(-sin(yaw),-cos(yaw))
 # Preserve the far shore while looking across the inlet.
 if p.x<442.80 and front.x<-.2:return 43.
 var local=density(p)
 var blockage=0.
 for a in [-.38,0.,.38]:
  var ray=front.rotated(a)
  blockage+=maxf(density(p+ray*.17),density(p+ray*.36)) / 3.
 var village=1.-smoothstep(.32,.68,p.distance_to(Vector2(443.,456.)))
 var open=lerpf(50.,35.,village)
 var edge=lerpf(3.,1.16+.75*road,local)
 return lerpf(lerpf(open,3.8,local),edge,smoothstep(.08,.78,blockage))

func update(w,dt):
 var mode=4 if w.options.enabled("automatic") else -2
 var p=w.focus
 var reset=previous!=mode or p.distance_squared_to(sample_at)>.25
 previous=mode
 if mode!=4:
  distance=w.options.factor("distance")
  return distance
 if canopy.is_empty():index(w.link.hunt.woods_view.sets)
 if reset or p.distance_squared_to(sample_at)>.0001 or absf(angle_difference(sample_yaw,w.view_yaw))>.065:
  sample_at=p
  sample_yaw=w.view_yaw
  var q=(p-w.link.BASE)*100.
  var road=(1.-smoothstep(2.,6.,absf(q.y-w.link.hunt.trail(q.x))))*smoothstep(.65,.97,absf(sin(w.view_yaw)))
  var next=target(p,w.view_yaw,road)
  if reset or absf(next-wanted)>.08:wanted=next
 if reset:distance=wanted
 # Log interpolation gives the same relative change at either end.
 distance=exp(lerpf(log(distance),log(wanted),1.-exp(-dt*(2.3 if wanted>distance else 1.15))))
 if absf(distance-wanted)<.001:distance=wanted
 return distance

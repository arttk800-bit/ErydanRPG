extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var w=s.weather
 var p=s.parties
 var distant=Vector2(768,512)
 var start=Vector2(406,452)
 var end=Vector2(425,452)
 assert(p.nav.plan(start,end).is_empty())
 assert(p.roster.size()==63)
 w.mode=0
 w.season=4
 var fighting=false
 for i in 124:
  w.step(.2)
  p.advance(.2,distant,900.)
  if not p.encounters.is_empty():fighting=true
  if i<90:assert(not p.on_ice())
 assert(fighting and p.wins>0 and w.cover>.9 and p.can_cross)
 assert(p.nav.plan(start,end).size()==2)
 assert(p.roster.size()==63)
 var b=p.bands[0]
 b.distance=b.home
 assert(p.march(b,start))
 for i in 200:
  p.simulate(.1)
  if p.on_ice():break
 assert(p.on_ice())
 b.hold=true
 w.season=1
 for i in 450:
  w.step(.2)
  p.advance(.2,distant,900.)
  if p.on_ice():assert(w.ice>=.93)
 assert(not p.on_ice() and not p.can_cross and w.ice==0 and w.cover==0)
 w.season=0
 w.clock=0.
 var seen={}
 for i in 2400:
  w.step(.2)
  p.advance(.2,distant,900.)
  seen[w.active]=true
 assert(seen.size()==4 and p.wins>13)
 print("SEASONS OK, battles ",p.wins)
 quit()

extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var w=s.weather
 var p=s.parties
 var distant=Vector2(768,512)
 var start=Vector2(406,452)
 var end=Vector2(425,452)
 assert(p.nav.plan(start,end).is_empty())
 w.season=4
 for j in 121:w.step(.2)
 assert(p.can_cross and p.nav.plan(start,end).size()==2)
 assert(p.roster.size()==6)
 w.season=1
 for j in 400:w.step(.2)
 assert(not p.can_cross and p.nav.plan(start,end).is_empty())
 assert(w.ice==0 and w.cover==0)
 print("SEASONS OK")
 quit()

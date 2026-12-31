extends SceneTree
func _initialize():call_deferred("test")
func test():
 if FileAccess.file_exists("user://benchmark.txt"):
  push_error("Use an isolated test profile to preserve the last benchmark")
  quit(1)
  return
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 await process_frame
 var o=w.options
 var b=o.bench
 o.toggle()
 o.show_page(5)
 await process_frame
 print("Panel ",o.panel.size)
 b.start()
 var t=b.begins
 b.tick(t-1)
 assert(b.frames.is_empty())
 for i in 301:b.tick(t+i*100000)
 assert(not b.running and b.frames.size()==300)
 assert("10.0 FPS" in b.last_report)
 assert(FileAccess.get_file_as_string(b.LOG)==b.last_report)
 assert(b.lines.size()==30)
 print(b.last_report.left(330))
 b.start()
 w.world_map.open()
 b.tick(b.begins)
 assert(not b.running and "10.0 FPS" in b.last_report)
 print("BENCH OK")
 quit()

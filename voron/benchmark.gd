extends RefCounted
# Elapsed wall time between game frames, including stalls and the user's FPS cap.
const LOG="user://benchmark.txt"
const CSV="user://benchmark_frames.csv"
const WARMUP=3000000
const LENGTH=30000000
var ui
var running=false
var touring=false
var begins=0
var last=0
var frames=PackedInt64Array()
var start_info=""
var snapshot={}
var last_report=""
var status=Label.new()
var box:TextEdit
var copy:Button
var hide_at=0
var last_second=-1
var bucket_start=0
var bucket_size=0
var worst=0
var worst_at=""
var lines=PackedStringArray()

func setup(menu):
 ui=menu
 if FileAccess.file_exists(LOG):last_report=FileAccess.get_file_as_string(LOG)
 ui.add_child(status)
 status.position=Vector2(24,166)
 status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 status.add_theme_constant_override("outline_size",6)
 status.add_theme_font_size_override("font_size",22)
 status.hide()

func page(container):
 var bar=HBoxContainer.new()
 container.add_child(bar)
 bar.add_child(ui.button(Button.new(),"Маршрут 60 с",route_start))
 bar.add_child(ui.button(Button.new(),"Вручную 30 с",start))
 copy=ui.button(Button.new(),"  Копировать  ",copy_report)
 bar.add_child(copy)
 copy.disabled=last_report.is_empty()
 container.add_child(ui.label("Автомаршрут с прогревом 3 с. Касание отменяет.",ui.ink,21))
 container.add_child(ui.label("Меню, карта и сворачивание отменяют замер.",ui.muted,20))
 box=TextEdit.new()
 box.editable=false
 box.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 box.custom_minimum_size.y=300
 box.add_theme_font_size_override("font_size",19)
 box.text=last_report if last_report!="" else "Здесь появится последний результат."
 container.add_child(box)

func copy_report():
 if last_report.is_empty():return
 DisplayServer.clipboard_set(last_report)
 copy.text="  Скопировано  " if DisplayServer.clipboard_get()==last_report else "  Выделите текст ниже  "
 box.select_all()

func sample():
 var w=ui.world
 var p=(w.link.shown[w.link.mine]-w.link.BASE)*100.
 return "%.1f,%.1f  курс %.0f°  %.0f м  снег %.0f%%  осадки %.0f%%  очередь %d"%[p.x,p.y,rad_to_deg(w.view_yaw),w.panorama*100.,w.weather.cover*100.,maxf(w.weather.rain,w.weather.snow)*100.,w.flora.waiting]

func start():
 if ui.opened:ui.toggle()
 frames.clear()
 zone=0
 duration=60000000 if touring else LENGTH
 stages=[[],[],[],[],[],[]]
 frame_tags.clear()
 lines.clear()
 snapshot=ui.values.duplicate()
 var w=ui.world
 start_info="Eirdan %s  %s  %s  %s\n%s  %s  %s  3D %s\n"%[ProjectSettings.get_setting("application/config/version"),Time.get_datetime_string_from_system(false,true),OS.get_name(),OS.get_model_name(),RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_method(),Engine.get_version_info().string,w.vp.size]
 for k in snapshot:
  if not ui.SCALE.has(k):start_info+=ui.FIELDS[k][0]+"="+ui.describe(k)+" · "
 for k in ui.SCALE:start_info+=ui.SCALE[k][0]+"="+ui.describe(k)+" · "
 for k in ui.SWITCH:start_info+=ui.SWITCH[k]+"="+ui.describe(k)+" · "
 start_info+="\nСтарт от Липок (м) "+sample()+"  час %.2f  сезон %d  верхом %s\n"%[w.hour,w.weather.active,w.link.rider[w.link.mine]]
 begins=Time.get_ticks_usec()+WARMUP
 last=0
 last_second=-1
 worst=0
 running=true
 status.show()
 status.text="Подготовка 3 с"

func message(s):
 status.text=s
 hide_at=Time.get_ticks_usec()+4500000
 running=false

func cancel():
 if running:
  restore()
  message("Замер отменён")

func tick(now):
 if not running:
  if now>hide_at:status.hide()
  return
 var w=ui.world
 if ui.opened or w.world_map.sheet.visible or w.link.panel.visible or w.link.lab.visible or w.link.actions.visible or w.link.hunt.modal.visible or w.link.tavern or ui.values!=snapshot:
  cancel()
  return
 if now<begins:
  if touring:route(0.,.016)
  status.text="Подготовка %d с"%ceili((begins-now)*.000001)
  return
 if last==0:
  last=now
  begins=now
  bucket_start=now
  bucket_size=0
  return
 var us=now-last
 if us<=0:return
 last=now
 frames.append(us)
 if touring:
  stages[zone].append(us)
  var loc=(w.link.shown[w.link.mine]-w.link.BASE)*100.
  frame_tags.append(",%s,%.2f,%.2f,%.1f"%[ZONES[zone],loc.x,loc.y,rad_to_deg(w.view_yaw)])
 if us>worst:
  worst=us
  worst_at=(ZONES[zone]+" " if touring else "")+"%.2f с  "%((now-begins)*.000001)+sample()
 var elapsed=now-begins
 var second=floori(elapsed*.000001)
 if second!=last_second:
  last_second=second
  status.text=(ZONES[mini(5,second/10)] if touring else "Замер")+" %d / %d с"%[second,duration/1000000]
 if now-bucket_start>=1000000 or elapsed>=duration:
  var fps=(frames.size()-bucket_size)*1000000./(now-bucket_start)
  var calls=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
  var tris=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
  lines.append("%.1f с  %.1f FPS  %d выз.  %d прим.  "%[elapsed*.000001,fps,calls,tris]+sample())
  bucket_start=now
  bucket_size=frames.size()
 if elapsed>=duration:finish(elapsed)
 elif touring:route(elapsed*.000001,minf(us*.000001,.15))

func percentile(sorted,p):
 return sorted[ceili(p*sorted.size())-1]*.001

func finish(elapsed):
 var sorted=frames.duplicate()
 sorted.sort()
 var avg=frames.size()*1000000./elapsed
 var slow=0
 var stamp=0
 var raw=PackedStringArray(["frame,elapsed_us,frame_us"+(",zone,x_m,z_m,yaw_deg" if touring else "")])
 for i in frames.size():
  if frames[i]>50000:slow+=1
  stamp+=frames[i]
  raw.append("%d,%d,%d"%[i+1,stamp,frames[i]]+(frame_tags[i] if touring else ""))
 var summary="%.1f FPS • %.2f с • %d кадров"%[avg,elapsed*.000001,frames.size()]
 last_report=summary+"\nКадр, мс   p50 %.1f   p95 %.1f   p99 %.1f   макс. %.1f\nДольше 50 мс  %d\nХудший кадр  "%[percentile(sorted,.5),percentile(sorted,.95),percentile(sorted,.99),worst*.001,slow]+worst_at+"\n"+breakdown()+start_info+"\n"+"\n".join(lines)
 var csv=FileAccess.open(CSV,FileAccess.WRITE)
 if csv:
  csv.store_string("\n".join(raw))
  csv.close()
 var log_file=FileAccess.open(LOG,FileAccess.WRITE)
 if log_file:
  log_file.store_string(last_report)
  log_file.close()
 restore()
 message(summary+("\nОтчёт в настройках → Тест" if log_file else "\nЗапись не удалась, скопируйте отчёт"))

const ZONES=["Липки","Поле","Опушка верхом","Чаща","Снегопад","Метель"]
var saved=[]
var stages=[]
var zone=0
var frame_tags=[]
var duration=LENGTH

func remember(node,keys):
 for key in keys.split(" "):
  var value=node.get(key)
  if value is Array or value is Dictionary:value=value.duplicate(true)
  saved.append([node,key,value])

func route_start():
 var w=ui.world
 var l=w.link
 var v=l.valley
 var i=l.mine
 var a=v.people[i]
 if l.role!=0 or l.hunt.active() or v.inside>=0 or v.shop_id>=0 or l.tavern or l.picking or l.work[i]>0. or a.loaded or a.seated or a.lying or a.timer>0.:
  message("Для маршрута выйди на улицу вне задания и сетевой игры")
  return
 w.cancel_touch()
 saved.clear()
 remember(w,"target focus width span yaw view_yaw hour running_clock chase sim_clock elevation")
 remember(w.follow,"pitch tilt arm zoom ground_y hold last")
 remember(w.weather,"mode season active accumulation clock local_time rain snow gale wet cover ice autumn green")
 remember(w.climate,"growth damp wetness")
 remember(w.air,"deep gust flow shade damp")
 remember(w.trails,"stamps prev feet origin decay")
 remember(w.outlook,"distance wanted sample_at sample_yaw previous")
 remember(l,"shown rider visible")
 remember(a,"transform mode")
 remember(v.horses[i],"transform speed effort gait")
 remember(ui,"values")
 remember(w.flora,"growing")
 remember(v.markers[i],"visible")
 l.set_process(false)
 l.hide()
 w.trails.stamps=[]
 w.trails.prev={}
 w.trails.feet={}
 w.trails.origin=Vector2.INF
 ui.values.lens=2
 w.follow.zoom=1.
 w.follow.pitch=0.
 w.width=.17
 w.span=.17
 a.mode=2
 w.running_clock=false
 w.hour=15.5
 touring=true
 start()
 start_info="Автомаршрут 60 с. Касание отменяет тест.\n"+start_info
 route(0.,0.)

func restore():
 if not touring:return
 touring=false
 var w=ui.world
 var l=w.link
 for item in saved:item[0].set(item[1],item[2])
 saved.clear()
 l.set_process(true)
 w.trails.origin=Vector2.INF
 w.trails.last_draw=-1.
 w.mat.set_shader_parameter("traces",false)
 w.climate.last_damp=[-1.,-1.]
 w.follow.last=l.shown[l.mine]
 var i=l.mine
 l.valley.pose(i,l.shown[i],l.goal[i],0.,0.)
 w.sync_view(0.)
 w.light_at(w.hour)
 l.hunt.update_canopies()
 if ui.opened:ui.show_page(ui.page)

func route(t,dt):
 var w=ui.world
 var l=w.link
 var i=l.mine
 var v=l.valley
 var u=fmod(t,10.)*.1
 var next=mini(5,int(t/10.))
 var cut=zone!=next or t==0.
 zone=next
 var x=[-7.,14.,48.,143.,185.,211.][zone]+u*[12.,22.,90.,38.,24.,16.][zone]
 var z=8. if zone==0 else (7. if zone==1 else l.hunt.trail(x))
 var p=l.BASE+Vector2(x,z)*.01
 var d=p-l.shown[i]
 var riding=zone==2
 l.shown[i]=p
 l.rider[i]=riding
 var dir=Vector2(1.,0. if zone<2 else (l.hunt.trail(x+.3)-l.hunt.trail(x-.3))/.6)
 var facing=atan2(-dir.x,-dir.y)
 v.people[i].rotation.y=facing
 v.people[i].mode=0 if zone in [0,5] else 2
 var s=w.weather
 var cold=zone>=4
 s.mode=4 if zone==5 else (3 if cold else 1)
 s.season=4 if cold else 2
 s.accumulation=true
 s.cover=.82 if cold else 0.
 s.snow=float(cold)
 s.gale=float(zone==5)
 s.rain=0.
 s.autumn=0.
 s.green=0.
 s.wet=0.
 w.climate.growth=0. if cold else 1.
 if cut:
  w.focus=p
  w.follow.last=Vector2.INF
  w.chase=float(riding)
  w.outlook.previous=-1
  w.trails.prev.clear()
 w.yaw=[-.85+u*1.6,-2.8+u*2.7,facing,facing+.32*sin(u*TAU),facing,facing+u*TAU][zone]
 w.view_yaw=w.yaw
 w.follow.pitch=-.10 if zone==1 else (.18 if cold else .0)
 w.sim_clock+=dt
 w.air.step(dt)
 for m in [w.mat,w.grade,w.flora.material,w.flora.undergrowth]:m.set_shader_parameter("sim_clock",w.sim_clock)
 v.lod.begin(w)
 v.pose(i,p,p+dir*.01,dt,0. if cut else d.length()*100.)
 v.markers[i].hide()
 w.sync_view(dt)
 l.hunt.update_canopies()

func breakdown():
 var result=""
 for k in ZONES.size():
  var data=stages[k]
  if data.is_empty():continue
  data.sort()
  result+="%s   %.1f FPS   p95 %.1f мс   пик %.1f мс\n"%[ZONES[k],data.size()*1000000./data.reduce(func(total,value):return total+value,0),percentile(data,.95),data[-1]*.001]
 return result

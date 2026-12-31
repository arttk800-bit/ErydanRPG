extends RefCounted
# Elapsed wall time between game frames, including stalls and the user's FPS cap.
const LOG="user://benchmark.txt"
const CSV="user://benchmark_frames.csv"
const WARMUP=3000000
const LENGTH=30000000
var ui
var running=false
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
 bar.add_child(ui.button(Button.new(),"  Старт • 30 с  ",start))
 copy=ui.button(Button.new(),"  Скопировать отчёт  ",copy_report)
 bar.add_child(copy)
 copy.disabled=last_report.is_empty()
 container.add_child(ui.label("3 с на подготовку. Играй как обычно 30 секунд.",ui.ink,21))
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
 lines.clear()
 snapshot=ui.values.duplicate()
 var w=ui.world
 start_info="Eirdan %s  %s  %s  %s\n%s  %s  %s  3D %s\n"%[ProjectSettings.get_setting("application/config/version"),Time.get_datetime_string_from_system(false,true),OS.get_name(),OS.get_model_name(),RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_method(),Engine.get_version_info().string,w.vp.size]
 for k in snapshot:
  start_info+=ui.FIELDS[k][0]+"="+str(ui.FIELDS[k][1][snapshot[k]])+" · "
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
 if running:message("Замер отменён")

func tick(now):
 if not running:
  if now>hide_at:status.hide()
  return
 var w=ui.world
 if ui.opened or w.world_map.sheet.visible or w.link.panel.visible or w.link.lab.visible or w.link.actions.visible or w.link.hunt.modal.visible or w.link.tavern or ui.values!=snapshot:
  cancel()
  return
 if now<begins:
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
 if us>worst:
  worst=us
  worst_at="%.2f с  "%((now-begins)*.000001)+sample()
 var elapsed=now-begins
 var second=floori(elapsed*.000001)
 if second!=last_second:
  last_second=second
  status.text="Замер %d / 30 с"%second
 if now-bucket_start>=1000000 or elapsed>=LENGTH:
  var fps=(frames.size()-bucket_size)*1000000./(now-bucket_start)
  var calls=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
  var tris=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
  lines.append("%.1f с  %.1f FPS  %d выз.  %d прим.  "%[elapsed*.000001,fps,calls,tris]+sample())
  bucket_start=now
  bucket_size=frames.size()
 if elapsed>=LENGTH:finish(elapsed)

func percentile(sorted,p):
 return sorted[ceili(p*sorted.size())-1]*.001

func finish(elapsed):
 var sorted=frames.duplicate()
 sorted.sort()
 var avg=frames.size()*1000000./elapsed
 var slow=0
 var stamp=0
 var raw=PackedStringArray(["frame,elapsed_us,frame_us"])
 for i in frames.size():
  if frames[i]>50000:slow+=1
  stamp+=frames[i]
  raw.append("%d,%d,%d"%[i+1,stamp,frames[i]])
 var summary="%.1f FPS • %.2f с • %d кадров"%[avg,elapsed*.000001,frames.size()]
 last_report=summary+"\nКадр, мс   p50 %.1f   p95 %.1f   p99 %.1f   макс. %.1f\nДольше 50 мс  %d\nХудший кадр  "%[percentile(sorted,.5),percentile(sorted,.95),percentile(sorted,.99),worst*.001,slow]+worst_at+"\n"+start_info+"\n"+"\n".join(lines)
 var csv=FileAccess.open(CSV,FileAccess.WRITE)
 if csv:
  csv.store_string("\n".join(raw))
  csv.close()
 var log_file=FileAccess.open(LOG,FileAccess.WRITE)
 if log_file:
  log_file.store_string(last_report)
  log_file.close()
 message(summary+("\nОтчёт в настройках → Тест" if log_file else "\nЗапись не удалась, скопируйте отчёт"))

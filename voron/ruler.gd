extends Control
var metres=0.
func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw():
 if metres<=0.:return
 var value=pow(10.,floor(log(metres*.18)/log(10.)))
 if value*5.<=metres*.18:value*=5.
 elif value*2.<=metres*.18:value*=2.
 var start=Vector2(42,size.y-35)
 var end=start+Vector2(size.x*value/metres,0)
 var text=("%d км"%(value*.001)) if value>=1000 else ("%d м"%value)
 var font=ThemeDB.fallback_font
 var label=start+Vector2(0,-14)
 draw_string_outline(font,label,text,HORIZONTAL_ALIGNMENT_LEFT,-1,22,5,Color("10191a"))
 draw_string(font,label,text,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("fff4dc"))
 for thickness in [7,3]:
  draw_polyline(PackedVector2Array([start-Vector2(0,9),start,end,end-Vector2(0,9)]),Color("10191a") if thickness==7 else Color("fff4dc"),thickness)

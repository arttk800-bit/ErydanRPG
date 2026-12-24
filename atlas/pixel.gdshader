shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_nearest;
void fragment(){
 vec2 grid = vec2(1.0/SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y * 288.0,288.);
 vec2 uv = (floor(SCREEN_UV*grid)+.5)/grid;
 vec3 colour = textureLod(frame,uv,0.).rgb;
 COLOR = vec4(floor(colour*48.+.5)/48.,1.);
}

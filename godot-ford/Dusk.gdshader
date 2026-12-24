shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec3 rgb = texture(TEXTURE, UV).rgb;
    float luma = dot(rgb, vec3(.27,.59,.14));
    vec3 ink = mix(rgb, vec3(luma), .43);
    ink = mix(ink, rgb, smoothstep(.47,.95,rgb.r-rgb.b));
    ink = (ink-.38)*1.12+.34;
    ink += mix(vec3(.026,.037,.06),vec3(.055,.007,-.055),smoothstep(.2,.82,luma));
    vec2 grid = floor(UV/TEXTURE_PIXEL_SIZE);
    float grain = (mod(grid.x+grid.y,2.)-.5)*.021;
    float edge = smoothstep(.19,.57,dot(UV-.5,UV-.5));
    ink = ink*(1.-edge*.35)+grain;
    COLOR=vec4(floor(clamp(ink,0.,1.)*30.+.5)/30.,1.);
}

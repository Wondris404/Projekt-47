shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never;
void fragment(){
 vec2 d=(UV-0.5)*2.;
 ALBEDO=vec3(.002,.003,.006);
 ALPHA=.62*pow(1.-smoothstep(.0,1.,length(d)),1.6);
}

shader_type spatial;
render_mode cull_disabled,depth_draw_never;
float hash(vec2 p){return fract(sin(dot(p,vec2(21.3,79.7)))*418.39);}
void fragment(){
 vec2 p=UV*2.-1.;
 float a=atan(p.y,p.x);
 float edge=.68+.12*sin(5.*a)+.044*cos(13.*a)+.053*sin(25.*a);
 float d=length(p);
 ALPHA=(1.-smoothstep(edge-.09,edge,d))*.84;
 ALBEDO=vec3(.118,.005,.003)*(.63+.34*hash(floor(UV*86.)));ROUGHNESS=.42;
}

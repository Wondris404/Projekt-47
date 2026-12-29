shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform float phase=0.;
uniform float power=1.;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool halo=false;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){
 vec2 p=UV*2.-1.;
 if(halo){
  float t=max(0.,1.-length(p));
  ALBEDO=vec3(1.,.207,.035)*t*t*t*power;
 }else{
 float t=TIME*.72+phase;
 float y=1.-UV.y;
 vec2 a=vec2(UV.x*.53,UV.y*.37+t);
 float w=texture(grain,a).r;
 float n=texture(grain,a*vec2(2.4,1.8)+w*.215).r;
 float m=texture(grain,a*vec2(4.,2.)+vec2(t*.3,t*.39)).r;
 float f=1.16-abs(p.x+(w-.5)*.81*y)-y*1.15+.92*(n-.5)+.57*(m-.5);
 f*=smoothstep(0.,.18,y)*(1.-smoothstep(.68,1.,y))*(1.-smoothstep(.66,1.,abs(p.x)));
 ALBEDO=power*vec3(smoothstep(.07,.38,f)*2.1,smoothstep(.24,.76,f)*1.5,smoothstep(.43,1.,f)*.7);
 }

 float depth=texture(opaque_depth,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 depth=depth*2.-1.;
 #endif
 vec4 bg=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
 ALBEDO*=smoothstep(0.,.54,-bg.z/bg.w+VERTEX.z);
}

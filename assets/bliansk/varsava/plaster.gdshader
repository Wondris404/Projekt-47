shader_type spatial;
varying vec3 world;
varying vec3 n;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform bool wood = false;
uniform bool outside = true;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec2 uv=world.xy;
 if(n.x>.65)uv=world.zy;
 if(n.y>.65)uv=world.xz;
 vec2 grain_uv=wood?uv*vec2(.055,1.15):uv*.29;
 float a=texture(grain,grain_uv).r;
 float b=texture(grain,uv*1.35).r;
 float c=texture(grain,grain_uv*vec2(1.35,.27)+a*.042).r;
 float soot=smoothstep(.32,.68,c*.7+a*.3+.1*(b-.5));
 float bottom=outside?smoothstep(0.,2.8,world.y):.88;
 vec3 tile=tint*mix(.52,1.07,bottom);
 float stain=smoothstep(.58,.68,a*.64+b*.36);
 ALBEDO=tile*mix(1.,mix(.23,1.1,soot)*(.66+b*.64)*(1.-.27*stain),outside?.56:.19);
 ROUGHNESS=wood?.64:.91;
 SPECULAR=.24;
}

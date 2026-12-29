shader_type spatial;
varying vec3 world;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=world.xz*vec2(3.2,5.6);
 vec3 s=texture(grain,world.xz*.052).rgb;
 uv+=.07*s.r;uv.x+=mod(floor(uv.y),2.)*.5;
 vec2 p=fract(uv)-.5;
 float h=fract(sin(dot(mod(floor(uv),vec2(79.,181.)),vec2(17.67,43.7)))*4375.1);
 float edge=length(pow(abs(p)*2.,vec2(5.)));
 float stone=1.-smoothstep(.59,.98,edge);
 float wet=smoothstep(.35,.68,s.r);
 float dirt=texture(grain,world.xz*1.1).r;
 ALBEDO=mix(vec3(.026,.024,.021),vec3(.116,.127,.148)*(.62+h*.54),stone)*(.51+dirt)*(.92-wet*.51);
 vec2 slope=p*(.09+.5*smoothstep(.28,.92,edge))*stone;
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,.0,slope.y));
 ROUGHNESS=.74-.59*wet+.08*dirt;SPECULAR=.61;
}

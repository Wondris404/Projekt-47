shader_type spatial;
varying vec3 world;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=world.xz;
 vec2 grid=uv*2.;
 grid.x+=.5*mod(floor(grid.y),2.);
 vec2 edge=abs(fract(grid)-.5);
 float seam=smoothstep(.467,.496,max(edge.x,edge.y));
 float soot=texture(grain,uv*.23).r;
 float grit=texture(grain,uv*2.7).r;
 float slab=fract(sin(dot(floor(grid),vec2(12.9898,78.233)))*43758.5453);
 ALBEDO=vec3(.113,.096,.082)*(.52+.3*slab+.38*grit)*(.42+.75*soot)*(1.-.62*seam);
 ROUGHNESS=.84-.25*soot;
 SPECULAR=.26;
}

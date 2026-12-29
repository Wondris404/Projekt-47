shader_type canvas_item;
render_mode unshaded;
void fragment(){
 vec2 uv=UV-.5;
 float v=smoothstep(.22,.72,length(uv*vec2(.93,1.12)));
 float n=fract(52.982*fract(dot(FRAGCOORD.xy+floor(TIME*19.),vec2(.06711056,.00583715))));
 COLOR=vec4(.008,.015,.029,.55*v+n*.065);
}

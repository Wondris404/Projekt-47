shader_type canvas_item;
float hash(vec2 p){return fract(sin(dot(p,vec2(71.3,17.1)))*43758.5);}
void fragment(){
 vec2 uv=UV;
 uv.x+=uv.y*.14;
 float streak=0.;
 for(int i=1;i<=2;i++){
  vec2 p=uv*vec2(280.,9.)*float(i);
  p.y-=TIME*8.+hash(vec2(floor(p.x),0.))*64.;
  streak+=step(.90,hash(floor(p)))*smoothstep(.0,.48,.5-abs(fract(p.x)-.5))*max(0.,1.-abs(fract(p.y)-.5)*6.);
 }
 COLOR=vec4(.76,.86,.96,.35*streak);
}

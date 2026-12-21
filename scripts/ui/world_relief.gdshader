shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D overview : filter_nearest,repeat_disable;
uniform sampler2D a0 : filter_nearest,repeat_disable;
uniform sampler2D a1 : filter_nearest,repeat_disable;
uniform sampler2D a2 : filter_nearest,repeat_disable;
uniform sampler2D a3 : filter_nearest,repeat_disable;
uniform sampler2D natural : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D political : source_color, filter_linear,repeat_disable;
uniform sampler2D tatry : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D karpaty : source_color, filter_linear_mipmap,repeat_disable;
uniform vec2 first_tile;
uniform float span;
const vec2 grid=vec2(24.,12.);
const vec2 extent=vec2(1439.,719.);
vec2 read_cell(vec2 p){
 vec2 t=p*grid-first_tile;
 if(span>30. || min(t.x,t.y)<0. || max(t.x,t.y)>=2.)return textureLod(overview,p,0.).rg;
 vec2 f=fract(t);
 if(t.y<1.){
  if(t.x<1.)return textureLod(a0,f,0.).rg;
  return textureLod(a1,f,0.).rg;
 }
 if(t.x<1.)return textureLod(a2,f,0.).rg;
 return textureLod(a3,f,0.).rg;
}
float meters(vec2 s){
 float val=max(0.,s.r*255.-14.)*.4;
 return val*val;
}
float dem(vec2 p){
 vec2 res=grid*(span>30.?300.:3600.);
 vec2 coord=p*res-.5;
 vec2 origin=(floor(coord)+.5)/res;
 vec2 delta=1./res;
 vec2 k=fract(coord);
 return mix(mix(meters(read_cell(origin)),meters(read_cell(origin+vec2(delta.x,0))),k.x),
 mix(meters(read_cell(origin+vec2(0,delta.y))),meters(read_cell(origin+delta)),k.x),k.y);
}
void vertex(){
 vec3 loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 UV=loc.xz/extent;
 VERTEX.y=dem(UV)*.00031;
}
void fragment(){
 if(min(UV.x,UV.y)<0. || max(UV.x,UV.y)>1.)discard;
 vec2 cell=read_cell(UV);
 float code=round(cell.g*255.);
 vec3 political_ink=texture(political,UV).rgb;
 vec3 photo=texture(natural,UV).rgb;
 float altitude=dem(UV);
 vec2 delta=max(1./(grid*(span>30.?300.:3600.)),fwidth(UV)*.82);
 float west=dem(UV-vec2(delta.x,0.));
 float north=dem(UV-vec2(0.,delta.y));
 vec2 rise=(vec2(altitude)-vec2(west,north))/(delta*vec2(40075000.*max(.2,sin(UV.y*PI)),20004000.));
 float grade=length(rise);
 float shade=clamp(dot(normalize(vec3(rise*4.,1.)),normalize(vec3(.50,.54,.73))),-.55,1.);
 float lat=abs(UV.y-.5)*180.;
 float dry=smoothstep(.00,.12,photo.r-photo.g)*smoothstep(.10,.24,photo.r);
 vec3 green=mix(vec3(.33,.37,.14),vec3(.044,.14,.085),smoothstep(.0,.08,photo.g-photo.r)+.1);
 green=mix(green,vec3(.59,.39,.18),dry);
 vec3 land=mix(green,photo,.32);
 float rock=smoothstep(.15,.55,grade+altitude*.00004);
 land=mix(land,vec3(.27,.26,.23),rock);
 float ice=clamp(5250.-max(0.,lat-20.)*79.,400.,5250.);
 land=mix(land,vec3(.85,.89,.94),smoothstep(ice-650.,ice+150.,altitude+rise.y*420.));
 float close=1.-smoothstep(6.,46.,span);
 land=mix(political_ink,land,.24+.63*close)*(.57+.59*shade);
 vec2 t=vec2(4096.*UV.x,2048.-2048.*log(tan(PI*.25+clamp((.5-UV.y)*PI,-1.47,1.47)*.5))/PI);
 vec2 region=(t/16.-vec2(137.,84.))/10.;
 vec2 margin=min(region,1.-region);
 vec2 peaks=(t-vec2(2273.,1401.))/vec2(8.,6.);
 vec2 cut=min(peaks,1.-peaks);
 vec3 local=mix(texture(karpaty,region).rgb,texture(tatry,peaks).rgb,smoothstep(.01,.20,min(cut.x,cut.y)));
 land=mix(land,local*(.78+.38*shade),smoothstep(.0,.09,min(margin.x,margin.y))*close);
 float grit=fract(52.982*fract(dot(floor(UV*vec2(160000.,80000.)),vec2(.06711,.005837))));
 land*=.935+grit*.13;
 if(code==0.)land=mix(vec3(.014,.034,.084),vec3(.064,.22,.33),clamp(photo.b*2.,0.,1.));
 if(code==2.)land=vec3(.04,.21,.32);
 if(code==3.)land=mix(land,vec3(.09,.29,.43),.25+.64*close);
 ALBEDO=land;
}

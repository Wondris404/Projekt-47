shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D natural : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D svet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D karpaty : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D political : source_color, filter_linear, repeat_disable;
uniform sampler2D tatry : source_color, filter_linear_mipmap,repeat_disable;
void fragment() {
 vec3 atlas = texture(svet,UV).rgb;
 float lat = clamp((0.5-UV.y)*PI,-1.47,1.47);
 vec2 region = vec2((UV.x*256.0-137.0)*0.1,(44.0-log(tan(PI*0.25+lat*0.5))*128.0/PI)*0.1);
 vec2 edge = min(region,1.0-region);
 float weight = smoothstep(0.0,0.135,min(edge.x,edge.y))*(1.0-smoothstep(0.0012,0.004,length(fwidth(UV))));
 float detail=1.0-smoothstep(0.0004,0.0016,length(fwidth(UV)));
 vec3 terrain = mix(mix(atlas,texture(natural,UV).rgb,detail),texture(karpaty,region).rgb,weight);
 float shade = clamp(dot(normalize(NORMAL),normalize(vec3(-0.4,0.65,0.72))),0.0,1.0);
 vec3 pigment = texture(political,UV).rgb;
 float luma = dot(terrain,vec3(.27,.58,.15));
 float local = dot(texture(natural,UV+vec2(.00033,.00025)).rgb,vec3(.27,.58,.15));
 float relief = clamp(.98 + (luma-.4)*.85 + (luma-local)*.46,.53,1.42);
 float sea = smoothstep(.06,.18,pigment.b-pigment.r)*(1.-smoothstep(.19,.35,pigment.r));
 vec3 land = mix(pigment,terrain,.19)*relief*(.57+shade*.39);
 float snow=smoothstep(.72,.96,terrain.r)*weight;
 land=mix(land,vec3(.86,.87,.90),snow*.75);
 land*=mix(1.,.65+shade*.61,weight);
 // Web Mercator detail at z12. Blend before the survey edges.
 vec2 tile = vec2(4096.*UV.x,2048.-2048.*log(tan(PI*.25+lat*.5))/PI);
 vec2 peaks = (tile-vec2(2273.,1401.))/vec2(8.,6.);
 vec2 margin = min(peaks,1.-peaks);
 float core = smoothstep(.01,.20,min(margin.x,margin.y));
 vec3 slope = mix(texture(karpaty,region).rgb,texture(tatry,peaks).rgb,core);
 float closeup=1.-smoothstep(.000009,.000046,length(fwidth(UV)));
 vec3 lit = slope*(.79+.30*shade);
 vec3 hills = mix(pigment*(.5+.78*shade),lit,.52+closeup*.44);
 land=mix(land,hills,weight);
 float grain=fract(52.982*fract(dot(floor(UV*vec2(28000.,14000.)),vec2(.06711,.005837))));
 ALBEDO=mix(land,pigment*(.70+luma*.9),sea)*(.955+.09*grain);
}

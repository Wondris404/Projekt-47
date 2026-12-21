shader_type canvas_item;
render_mode unshaded;

uniform float map_scale = 1.0;

void fragment() {
	// Decorative ~440 m blocks inside the real polygon, never outside it.
	// This is a texture, not surveyed streets or a municipal boundary.
	vec2 street = mat2(vec2(.96,.28),vec2(-.28,.96))*UV;
	vec2 cell = floor(street);
	vec2 uv = fract(street);
	float seed = fract(sin(dot(cell,vec2(12.9898,78.233))) * 43758.5453);
	float roof = smoothstep(.06,.22,uv.x)*smoothstep(.02,.24,1.-uv.x)*smoothstep(.04,.18,uv.y)*smoothstep(.02,.2,1.-uv.y);
	vec3 roof_color = mix(vec3(0.45,0.34,0.29),vec3(0.77,0.66,0.53),seed);
	vec3 blocks = mix(vec3(0.39,0.39,0.35),roof_color,roof);
	// Hide subpixel blocks instead of enlarging the footprint to fit them.
	float detail = smoothstep(60.0,150.0,map_scale);
	COLOR = vec4(mix(vec3(0.52,0.50,0.45),blocks,detail),0.95);
}

shader_type canvas_item;
render_mode unshaded;

// Colour grade the existing Natural Earth terrain; no copied mod textures.
// Relief samples are tied to the terrain, independent of game time.
uniform sampler2D political : filter_linear,repeat_disable;
uniform vec4 world_rect;
varying vec2 world_uv;
void vertex(){world_uv=(VERTEX-world_rect.xy)/world_rect.zw;}
void fragment() {
	// CanvasItem fragment COLOR already includes the texture sample.
	vec4 source = COLOR;
	float light = dot(source.rgb, vec3(0.299, 0.587, 0.114));
	float blue = source.b - max(source.r * 1.02, source.g * 1.03);
	float water = smoothstep(0.005, 0.055, blue);
	// Accentuate shaded relief without moving the geographic coastline.
 vec2 delta = TEXTURE_PIXEL_SIZE * 1.4;
 vec3 slope = texture(TEXTURE,UV-delta).rgb - texture(TEXTURE,UV+delta).rgb;
 float ridge = clamp(dot(slope,vec3(.21,.60,.19)), -.19,.19);
 vec3 earth = mix(vec3(light),source.rgb,.62) * vec3(.84,.88,.79) + .048 + ridge*.31;
 float shelf = smoothstep(.08,.51,light);
 vec3 ocean = mix(vec3(.043,.123,.193),vec3(.18,.355,.409),shelf);
 vec3 tint=texture(political,world_uv).rgb;
 COLOR = vec4(mix(tint*(.61+light*.78+ridge*.45),mix(earth,ocean,water),.25),source.a);
}

shader_type canvas_item;
uniform sampler2D finishes : source_color, filter_linear, repeat_disable;
uniform vec2 cell;
uniform vec4 bounds;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec2 coords = (UV / TEXTURE_PIXEL_SIZE - bounds.xy) / bounds.zw;
	vec3 material_sample = texture(finishes, (cell + 0.06 + 0.88 * coords)*0.25).rgb;
	float lightness = max(src.r,max(src.g,src.b));
	float gold = smoothstep(0.1,0.36,src.r-src.b) * smoothstep(0.0,0.3,src.g-src.b);
	float amount = (1.0-gold)*smoothstep(0.1,0.36,lightness);
	vec3 surface = material_sample*(0.46+0.65*lightness)+min(src.r,min(src.g,src.b))*0.23;
	COLOR = vec4(mix(src.rgb, surface, amount),src.a);
}

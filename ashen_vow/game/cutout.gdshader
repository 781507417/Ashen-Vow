shader_type canvas_item;
varying vec4 vertex_tint;
void vertex() { vertex_tint = COLOR; }
void fragment() {
	// The two character atlases have soft alpha mattes. Keep their pixel silhouettes crisp.
	if (abs(TEXTURE_PIXEL_SIZE.x - 1.0 / 1619.0) < 0.0000001) {
		vec4 px = texture(TEXTURE, UV);
		COLOR = vec4(px.rgb, smoothstep(0.78, 0.92, px.a)) * vertex_tint;
	}
}

shader_type canvas_item;
uniform sampler2D finishes : source_color, filter_linear, repeat_disable;
uniform vec2 cell;
uniform vec2 surface_center;
uniform vec2 basis;
uniform float contact_flash = 0.0;
uniform vec4 rest = vec4(0.0); // weapon, chest lift, trailing wind, blink
uniform vec2 rest_root;
uniform vec4 eyelid;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 sample_uv = UV;
	vec2 sample_at = UV / TEXTURE_PIXEL_SIZE;
	if (rest.x > 0.0) {
		vec2 q = sample_at - rest_root;
		float height = -q.y;
		// Rigid boots, relaxed shoulders. A drawn bow follows the hand as
		// one piece; low dagger grips are below the breathing pivot.
		float upper = rest.x == 5.0 ? smoothstep(100.0,139.0,height)
			: smoothstep(68.0,105.0,height);
		if (rest.x == 3.0 && q.x > 51.0) { upper = 1.0; }
		float fabric = smoothstep(37.0,116.0,-q.x) * smoothstep(33.0,64.0,height);
		if (rest.x == 5.0) {
			fabric *= smoothstep(86.0,110.0,height);
		}
		float fringe = 1.0 - 0.36 * smoothstep(135.0,165.0,height);
		sample_at.y += round(upper * rest.y + fabric * fringe * rest.z);
		// Let just the eyelids close. The other cel's jaw, bow and feet
		// must never enter the loop. Keep the material coordinates local.
		vec2 eye = sample_at - rest_root - eyelid.xy;
		if (rest.w > 0.0 && abs(eye.x) < 12.0 && eye.y > -12.0 && eye.y < 9.0) {
			sample_at += eyelid.zw;
		}
		sample_uv = sample_at * TEXTURE_PIXEL_SIZE;
	}
	vec4 src = texture(TEXTURE, sample_uv);
	// The cyan key only covers blade metal, the bow limbs, or the magic focus.
	// Keep all original outlines, fingers and occlusions in the sprite.
	float key = smoothstep(0.07, 0.26, min(src.g, src.b) - src.r)
		* (1.0 - smoothstep(0.16, 0.32, abs(src.g - src.b)));
	vec2 p = sample_at - surface_center;
	vec2 coords = vec2(dot(p,basis),dot(p,vec2(-basis.y,basis.x)));
	vec3 pattern = texture(finishes, (cell + 0.5 + clamp(coords,vec2(-0.48),vec2(0.48))) * 0.25).rgb;
	float brightness = (src.g + src.b) * 0.5;
	// Preserve the artist's cutting edge. Texture detail stays under that edge.
	vec3 alloy = mix(pattern,texture(finishes,(cell+vec2(0.44,0.56))*0.25).rgb,0.20);
	vec3 surface = alloy * (0.23 + brightness*0.89) + vec3(0.42*src.r+0.05*brightness);
	vec3 paint = mix(src.rgb, surface, key);
	float inside = smoothstep(0.07,0.35,max(paint.r,max(paint.g,paint.b)));
	paint=mix(paint,vec3(1.0,0.87,0.66),contact_flash*inside);
	COLOR = vec4(paint,smoothstep(0.80,0.92,src.a)) * tint;
}

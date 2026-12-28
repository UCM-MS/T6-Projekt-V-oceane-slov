shader_type canvas_item;
// A paper edge around the whole animal, like in the menu, so it stands out from the seaweed.

uniform vec4 edge_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
/** Width of the edge in the game, whatever the size of the sprite. */
uniform float width = 2.6;
/** The same values as on the sprite. */
uniform vec2 offset = vec2(0.0);
uniform bool flip_h = false;

varying vec2 local;
varying float margin;
varying vec4 tint;

void vertex() {
	// Drawings reach the end of their texture, so make room for the edge around them.
	margin = width / max(length(MODEL_MATRIX[1].xy), 0.001);
	VERTEX += sign(VERTEX - offset) * (margin + 1.0);
	local = VERTEX - offset;
	tint = COLOR;
}

// 1 inside the drawing's part of the texture, 0 outside.
float inside(vec2 uv, vec4 region) {
	vec2 both = step(region.xy, uv) * step(uv, region.xy + region.zw);
	return both.x * both.y;
}

void fragment() {
	// A flipped sprite has a negative size here, but still the same corner.
	vec4 region = vec4(REGION_RECT.xy, abs(REGION_RECT.zw));
	vec2 direction = vec2(flip_h ? -1.0 : 1.0, 1.0);
	vec2 uv = region.xy + region.zw * 0.5 + local * direction * TEXTURE_PIXEL_SIZE;
	vec4 art = texture(TEXTURE, uv) * inside(uv, region);
	float edge = 0.0;
	for (int i = 0; i < 16; i++) {
		float angle = float(i) * TAU / 16.0;
		vec2 step_uv = vec2(cos(angle), sin(angle)) * margin * TEXTURE_PIXEL_SIZE;
		vec2 far = uv + step_uv;
		vec2 near = uv + step_uv * 0.5;
		edge = max(edge, texture(TEXTURE, far).a * inside(far, region));
		edge = max(edge, texture(TEXTURE, near).a * inside(near, region));
	}
	edge = smoothstep(0.25, 0.75, edge);
	float alpha = art.a + edge * (1.0 - art.a);
	COLOR = vec4(mix(edge_color.rgb, art.rgb, art.a), alpha) * tint;
}

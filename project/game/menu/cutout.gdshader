shader_type canvas_item;

uniform bool gold = false;
uniform float edge = 3.0;

void fragment() {
	vec4 paper = texture(TEXTURE, UV);
	float value = clamp((paper.r - 0.5) * 1.36 + 0.58, 0.0, 1.0);
	vec3 ink = gold ? vec3(1.48, 1.17, 0.55) * value : paper.rgb;
	float shadow = texture(TEXTURE, UV - vec2(0.0, dFdy(UV.y) * edge)).a;
	COLOR = vec4(mix(vec3(1.0, 0.96, 0.82), ink, paper.a), max(paper.a, shadow));
}

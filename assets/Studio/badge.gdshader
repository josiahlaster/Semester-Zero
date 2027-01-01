shader_type canvas_item;

uniform float sweep = -2.0;

void fragment() {
	// Frame the artwork, whose center is a little above the source PNG's center.
	vec2 p = UV * 2.0 - 1.0;
	vec3 ink = texture(TEXTURE, (vec2(508., 440.) + p * 394.) / 1024.).rgb;
	float r = length(p);
	float aa = max(fwidth(r), 0.001);
	vec3 rim = mix(vec3(0.10, 0.70, 1.), vec3(0.38, 1., 0.69), UV.y);
	ink = mix(ink, rim, smoothstep(0.977 - aa, 0.977, r));
	float gleam = 1.0 - smoothstep(0.0, 0.24, abs(p.x + p.y * 0.45 - sweep));
	ink += gleam * (vec3(0.055, 0.08, 0.11) + ink * 0.52);
	COLOR = vec4(ink, COLOR.a * (1.0 - smoothstep(0.993 - aa, 0.993, r)));
}

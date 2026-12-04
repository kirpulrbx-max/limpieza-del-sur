shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Ave lejana: silueta en V que aletea (cada instancia con su fase).

uniform vec3 body_color : source_color = vec3(0.95, 0.97, 1.0);
uniform vec3 tip_color : source_color = vec3(0.35, 0.75, 0.95);

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float phase = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 437.5) * 6.28;
	float ang = sin(TIME * 7.0 + phase) * 0.6;
	float ax = abs(VERTEX.x);
	VERTEX.y += ax * sin(ang) * 0.9;
}

void fragment() {
	float tip = smoothstep(0.2, 0.5, abs(UV.x - 0.5));
	ALBEDO = mix(body_color, tip_color, tip);
	ROUGHNESS = 0.4;
}

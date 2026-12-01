shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Cortina de agua de la cascada: flujo vertical animado, vetas de espuma y bordes suaves.

uniform vec3 water_color : source_color = vec3(0.45, 0.9, 1.0);
uniform vec3 foam_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float speed = 1.4;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 uv = UV;
	float flow = texture(noise_tex, vec2(uv.x * 2.0, uv.y * 0.6 - TIME * speed)).r;
	float streak = texture(noise_tex, vec2(uv.x * 6.0, uv.y * 0.25 - TIME * speed * 1.6)).r;
	float foam = smoothstep(0.55, 0.85, streak) + smoothstep(0.75, 1.0, uv.y) * 0.8;
	float edge = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	float top = smoothstep(0.0, 0.06, uv.y);
	float bottom = 1.0 - smoothstep(0.85, 1.0, uv.y);
	vec3 col = mix(water_color * (0.75 + 0.35 * flow), foam_color, clamp(foam, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp((0.55 + 0.35 * flow + foam * 0.3) * edge * top * bottom, 0.0, 0.95);
	EMISSION = col * 0.25;
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
}

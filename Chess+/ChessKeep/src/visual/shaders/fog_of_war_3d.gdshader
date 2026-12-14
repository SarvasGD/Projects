shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 fog_color : source_color = vec4(0.28, 0.58, 0.78, 1.0);
uniform float fog_opacity : hint_range(0.0, 0.8) = 0.42;
uniform float dissolve_progress : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

void fragment() {
	vec2 drift = vec2(TIME * 0.035, -TIME * 0.10);
	vec2 flow_uv = UV * vec2(4.0, 8.0) + drift;
	float broad_cloud = value_noise(flow_uv);
	float fine_cloud = value_noise(flow_uv * 2.7 - drift * 1.4);
	float smoke = clamp(broad_cloud * 0.68 + fine_cloud * 0.32, 0.0, 1.0);
	float energy_filament = 1.0 - smoothstep(
		0.035, 0.22,
		abs(sin((UV.x * 3.2 + UV.y * 5.6 + drift.x) * 5.0 + smoke * 3.8))
	);
	float density = clamp(smoke * 0.74 + energy_filament * 0.26, 0.0, 1.0);
	float remaining = 1.0 - dissolve_progress;
	float dissolved = smoothstep(remaining - 0.10, remaining + 0.10, density);
	float dissolve_edge = 1.0 - smoothstep(0.0, 0.095, abs(density - remaining));

	float alpha = fog_opacity * (1.0 - dissolved) * (0.24 + smoke * 0.92);
	alpha += dissolve_edge * 0.24 * step(0.001, dissolve_progress);
	ALBEDO = fog_color.rgb * (0.72 + smoke * 0.40);
	EMISSION = fog_color.rgb * (0.35 + dissolve_edge * 1.45);
	ALPHA = clamp(alpha, 0.0, 0.72);
}

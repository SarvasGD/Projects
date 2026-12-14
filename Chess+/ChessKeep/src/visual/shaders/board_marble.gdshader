shader_type spatial;

uniform vec4 stone_color : source_color = vec4(0.91, 0.89, 0.83, 1.0);
uniform vec4 vein_color : source_color = vec4(0.66, 0.62, 0.54, 1.0);
uniform float marble_scale : hint_range(0.2, 5.0) = 1.35;
uniform float vein_strength : hint_range(0.0, 1.0) = 0.34;
uniform float metallic : hint_range(0.0, 1.0) = 0.02;
uniform float base_roughness : hint_range(0.05, 1.0) = 0.72;
uniform float roughness_variation : hint_range(0.0, 0.4) = 0.12;

varying vec3 board_position;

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

void vertex() {
	board_position = VERTEX;
}

void fragment() {
	vec2 p = board_position.xz * marble_scale;
	float warp = (value_noise(p * 0.42) - 0.5) * 2.4;
	float grain = value_noise(p * 13.0);
	float vein_wave = sin((p.x + p.y * 0.57 + warp) * 5.4 + grain * 0.8);
	float veins = 1.0 - smoothstep(0.035, 0.22, abs(vein_wave));
	float vein_mask = clamp(veins * vein_strength, 0.0, 0.82);

	ALBEDO = mix(stone_color.rgb, vein_color.rgb, vein_mask);
	METALLIC = metallic;
	ROUGHNESS = clamp(base_roughness + (grain - 0.5) * roughness_variation, 0.12, 0.96);
	SPECULAR = 0.58;
}

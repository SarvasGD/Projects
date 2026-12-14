shader_type spatial;

uniform vec4 albedo_color : source_color = vec4(0.96, 0.94, 0.88, 1.0);
uniform vec4 vein_color : source_color = vec4(0.77, 0.72, 0.62, 1.0);
uniform vec4 rim_color : source_color = vec4(0.97, 0.82, 0.52, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.03;
uniform float roughness : hint_range(0.05, 1.0) = 0.28;
uniform float marble_strength : hint_range(0.0, 0.5) = 0.16;
uniform float rim_power : hint_range(0.5, 6.0) = 2.4;
uniform float rim_intensity : hint_range(0.0, 4.0) = 1.8;
uniform float selected_strength : hint_range(0.0, 1.0) = 0.0;

varying vec3 piece_position;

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
	piece_position = VERTEX;
}

void fragment() {
	vec2 p = vec2(piece_position.x * 4.8 + piece_position.y * 1.25, piece_position.z * 4.8 - piece_position.y * 0.7);
	float grain = value_noise(p * 1.8);
	float warp = (value_noise(p * 0.62) - 0.5) * 1.7;
	float vein_wave = sin((p.x + p.y * 0.48 + warp) * 3.8);
	float veins = 1.0 - smoothstep(0.06, 0.25, abs(vein_wave));
	float vein_mask = veins * marble_strength * (0.72 + grain * 0.5);

	float fresnel = pow(
		1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0),
		rim_power
	);
	float selected_rim = fresnel * selected_strength;

	ALBEDO = mix(albedo_color.rgb, vein_color.rgb, clamp(vein_mask, 0.0, 0.45));
	ALBEDO += rim_color.rgb * selected_rim * 0.10;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = 0.62;
	EMISSION = rim_color.rgb * selected_rim * rim_intensity;
}

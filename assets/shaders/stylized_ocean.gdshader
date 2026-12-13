shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float u_time = 0.0;

uniform float u_amp_1 = 0.28;
uniform float u_freq_1 = 0.18;
uniform float u_speed_1 = 1.35;
uniform vec2 u_dir_1 = vec2(0.9438, 0.3303);

uniform float u_amp_2 = 0.16;
uniform float u_freq_2 = 0.31;
uniform float u_speed_2 = 1.9;
uniform vec2 u_dir_2 = vec2(-0.4511, 0.8924);

uniform vec3 u_shallow_color : source_color = vec3(0.08, 0.72, 0.82);
uniform vec3 u_deep_color : source_color = vec3(0.02, 0.32, 0.62);
uniform vec3 u_foam_color : source_color = vec3(0.92, 0.98, 1.0);
uniform float u_foam_threshold = 0.24;

varying float v_wave_height;
varying vec3 v_world_pos;

float eval_wave(vec2 xz, float t) {
	float p1 = dot(xz, u_dir_1) * u_freq_1 + t * u_speed_1;
	float p2 = dot(xz, u_dir_2) * u_freq_2 + t * u_speed_2;
	return sin(p1) * u_amp_1 + sin(p2) * u_amp_2;
}

void vertex() {
	vec4 world_v = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float h = eval_wave(world_v.xz, u_time);
	VERTEX.y += h;
	v_wave_height = h;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	// Analytical normal approximation for crisp mobile lighting
	float eps = 0.35;
	float hx = eval_wave(world_v.xz + vec2(eps, 0.0), u_time);
	float hz = eval_wave(world_v.xz + vec2(0.0, eps), u_time);
	vec3 n = normalize(vec3(h - hx, eps, h - hz));
	NORMAL = (inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz;
}

void fragment() {
	float max_amp = max(u_amp_1 + u_amp_2, 0.01);
	float height_t = clamp((v_wave_height / max_amp) * 0.5 + 0.5, 0.0, 1.0);

	// Fresnel for sky reflection feel
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 base_col = mix(u_deep_color, u_shallow_color, height_t);
	base_col = mix(base_col, u_shallow_color * 1.25, fresnel * 0.45);

	// Stylized crest foam + subtle animated ripple lines
	float ripple = sin(v_world_pos.x * 0.7 + u_time * 1.4) * cos(v_world_pos.z * 0.7 - u_time * 1.1);
	float foam_mask = smoothstep(u_foam_threshold, u_foam_threshold + 0.14, v_wave_height + ripple * 0.05);

	ALBEDO = mix(base_col, u_foam_color, foam_mask * 0.75);
	ROUGHNESS = mix(0.18, 0.55, foam_mask);
	METALLIC = 0.05;
}

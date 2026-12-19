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

uniform vec3 u_shallow_color : source_color = vec3(0.06, 0.67, 0.78);
uniform vec3 u_deep_color : source_color = vec3(0.02, 0.30, 0.58);
uniform vec3 u_horizon_color : source_color = vec3(0.11, 0.52, 0.84);
uniform vec3 u_foam_color : source_color = vec3(0.94, 0.99, 1.0);
uniform float u_foam_threshold = 0.34;

varying float v_wave_height;
varying vec3 v_world_pos;

float eval_wave(vec2 xz, float t) {
	float p1 = dot(xz, u_dir_1) * u_freq_1 + t * u_speed_1;
	float p2 = dot(xz, u_dir_2) * u_freq_2 + t * u_speed_2;
	return sin(p1) * u_amp_1 + sin(p2) * u_amp_2;
}

float caustic_pattern(vec2 uv, float t) {
	vec2 p = uv * 0.42;
	float a = sin(p.x * 2.1 + t * 0.95 + sin(p.y * 1.7 - t * 0.7));
	float b = cos(p.y * 2.3 - t * 0.85 + cos(p.x * 1.9 + t * 0.65));
	float net = 1.0 - abs(a + b) * 0.5;
	return pow(clamp(net, 0.0, 1.0), 4.0);
}

void vertex() {
	vec4 world_v = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float h = eval_wave(world_v.xz, u_time);
	VERTEX.y += h;
	v_wave_height = h;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	float eps = 0.40;
	float hx = eval_wave(world_v.xz + vec2(eps, 0.0), u_time);
	float hz = eval_wave(world_v.xz + vec2(0.0, eps), u_time);
	vec3 n = normalize(vec3(h - hx, eps, h - hz));
	NORMAL = (inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz;
}

void fragment() {
	float max_amp = max(u_amp_1 + u_amp_2, 0.01);
	float height_t = clamp((v_wave_height / max_amp) * 0.5 + 0.5, 0.0, 1.0);

	// Distance-based depth gradient: bright turquoise nearby -> deep ocean sapphire toward horizon
	float cam_dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float dist_t = smoothstep(8.0, 68.0, cam_dist);

	vec3 near_col = mix(u_deep_color, u_shallow_color, smoothstep(0.15, 0.85, height_t));
	vec3 water_col = mix(near_col, u_horizon_color, dist_t * 0.72);

	// Subtle animated tropical caustics visible in clear water near foreground/midground
	float c1 = caustic_pattern(v_world_pos.xz, u_time);
	float c2 = caustic_pattern(v_world_pos.xz * 1.45 + vec2(3.7, -2.1), -u_time * 0.8);
	float caustics = clamp((c1 + c2) * 0.55, 0.0, 1.0) * (1.0 - dist_t * 0.85);
	water_col += vec3(0.10, 0.24, 0.26) * caustics;

	// Soft sky Fresnel reflection at grazing angles (never blinding white)
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.6);
	vec3 sky_tint = vec3(0.42, 0.80, 0.98);
	water_col = mix(water_col, sky_tint, fresnel * 0.42);

	// Crisp stylized ripple lace & wave-crest foam (no blobby white patches)
	float ripple_wave = sin(v_world_pos.x * 1.35 + v_world_pos.z * 0.85 + u_time * 1.6)
		* cos(v_world_pos.z * 1.25 - v_world_pos.x * 0.65 - u_time * 1.2);
	float crest_foam = smoothstep(u_foam_threshold, u_foam_threshold + 0.12, v_wave_height + ripple_wave * 0.06);
	float sparkle = pow(clamp(sin(v_world_pos.x * 3.1 + u_time * 2.4) * cos(v_world_pos.z * 3.3 - u_time * 2.1), 0.0, 1.0), 10.0);
	float foam_alpha = clamp(crest_foam * 0.42 + sparkle * 0.28 * (1.0 - dist_t), 0.0, 0.75);

	ALBEDO = mix(water_col, u_foam_color, foam_alpha);
	ROUGHNESS = mix(0.16, 0.45, foam_alpha);
	SPECULAR = 0.42;
	METALLIC = 0.04;
}

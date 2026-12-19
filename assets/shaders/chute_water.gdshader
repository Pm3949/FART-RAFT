
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.015, 0.28, 0.58, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.08, 0.68, 0.88, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 0.98, 1.0, 1.0);

uniform float flow_speed : hint_range(0.0, 5.0) = 1.5;
uniform float wave_strength : hint_range(0.0, 2.0) = 0.8;
uniform float foam_amount : hint_range(0.0, 1.0) = 0.5;
uniform vec2 flow_direction = vec2(0.0, -1.0);

varying vec2 water_uv;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;

    for (int i = 0; i < 4; i++) {
        v += noise(p) * a;
        p *= 2.0;
        a *= 0.5;
    }

    return v;
}

void vertex() {
    water_uv = UV;
}

void fragment() {
    float t = TIME * flow_speed;

    // Continuous directional water movement
    vec2 direction = normalize(flow_direction);
    vec2 uv = water_uv * vec2(5.0, 14.0);

    vec2 moving_uv1 = uv - direction * t;
    vec2 moving_uv2 = uv * 1.8 - direction * t * 1.45;
    vec2 moving_uv3 = uv * 3.2 - direction * t * 0.75;

    // Flow distortion
    float distortion = fbm(moving_uv1 * 0.65);
    moving_uv1 += (distortion - 0.5) * 0.7;

    // Elongated directional wave patterns
    float wave1 = fbm(moving_uv1);
    float wave2 = fbm(moving_uv2);
    float wave3 = fbm(moving_uv3);

    float waves = wave1 * 0.5 + wave2 * 0.3 + wave3 * 0.2;

    // Water color variations
    vec3 water = mix(
        water_color.rgb,
        shallow_color.rgb,
        smoothstep(0.25, 0.78, waves)
    );

    // Long flowing current streaks
    float streak = fbm(vec2(
        moving_uv1.x * 0.45,
        moving_uv1.y * 2.8
    ));

    water += vec3(0.04, 0.08, 0.1) * streak * wave_strength;

    // Moving foam patches
    float foam_noise = fbm(vec2(
        moving_uv2.x * 1.4,
        moving_uv2.y * 2.5
    ));

    float foam = smoothstep(
        0.68 - foam_amount * 0.15,
        0.84,
        foam_noise
    );

    // Small white moving highlights
    float highlights = smoothstep(
        0.76,
        0.91,
        noise(moving_uv3 * 2.0)
    );

    water = mix(water, foam_color.rgb, foam * foam_amount);
    water += highlights * 0.15;

    ALBEDO = water;

    // Directional surface normal approximation
    float nx = fbm(moving_uv1 + vec2(0.01, 0.0)) - wave1;
    float nz = fbm(moving_uv1 + vec2(0.0, 0.01)) - wave1;

    NORMAL = normalize(vec3(
        nx * wave_strength * 3.0,
        1.0,
        nz * wave_strength * 3.0
    ));

    ROUGHNESS = 0.2;
    SPECULAR = 0.85;
    METALLIC = 0.02;
}

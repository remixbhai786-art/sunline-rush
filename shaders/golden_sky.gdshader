shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.095, 0.235, 0.560);       // Rich cobalt zenith
uniform vec3 mid_sky_color : source_color = vec3(0.320, 0.455, 0.745);      // Luminous cerulean-lavender mid-band
uniform vec3 horizon_color : source_color = vec3(0.980, 0.625, 0.320);      // Radiant golden-apricot horizon
uniform vec3 low_apricot_color : source_color = vec3(0.960, 0.470, 0.225);  // Warm sunset rim
uniform vec3 ground_color : source_color = vec3(0.369, 0.275, 0.255);       // #5E4641
uniform vec3 sun_color : source_color = vec3(1.000, 0.765, 0.465);          // Golden amber glow
uniform vec3 sun_core_color : source_color = vec3(1.000, 0.935, 0.740);     // #FFF0C2
uniform float sun_size : hint_range(0.01, 0.28) = 0.082;
uniform float cloud_speed : hint_range(0.0, 0.1) = 0.036;
uniform float haze_glow : hint_range(0.0, 1.5) = 0.62;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.04;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);

	// Crisp deep cobalt sky zenith plunging into warm glowing sunset horizon.
	vec3 col = mix(low_apricot_color, horizon_color, smoothstep(0.0, 0.085, h));
	col = mix(col, mid_sky_color, smoothstep(0.075, 0.26, h));
	col = mix(col, zenith_color, smoothstep(0.22, 0.62, h));

	// Radiant sunset glow behind the forward (-Z) urban corridor.
	vec2 flat_dir = normalize(vec2(d.x, d.z) + vec2(0.0001, 0.0));
	float vista_align = max(dot(flat_dir, normalize(vec2(-0.14, -0.99))), 0.0);
	float horizon_band = exp(-abs(d.y - 0.03) * 8.2);
	col += sun_color * pow(vista_align, 2.0) * horizon_band * haze_glow;

	// Subtle warm ground bounce below eye level.
	if (d.y < 0.0) {
		col = mix(low_apricot_color * 0.78, ground_color, smoothstep(0.0, -0.32, d.y));
	}

	// Dual-layer sunlit drifting clouds with crisp golden-peach undersides.
	if (d.y > 0.025) {
		float proj = 1.0 / (d.y + 0.14);
		vec2 drift_a = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);
		vec2 cuv_a = d.xz * proj * 1.12 + drift_a;
		float n_a = fbm(cuv_a);
		float n_b = fbm(cuv_a * 1.9 + vec2(-TIME * cloud_speed * 0.65, 3.7));
		float cloud_mask = smoothstep(0.46, 0.68, n_a * 0.72 + n_b * 0.28);
		cloud_mask *= smoothstep(0.025, 0.14, d.y) * smoothstep(0.95, 0.48, d.y);

		float rim_shade = smoothstep(0.42, 0.70, fbm(cuv_a + vec2(-0.16, -0.10)));
		vec3 cloud_shadow = mix(vec3(0.56, 0.48, 0.72), vec3(1.00, 0.66, 0.42), horizon_band * 0.8 + 0.2);
		vec3 cloud_lit = mix(vec3(1.00, 0.84, 0.60), vec3(1.00, 0.98, 0.92), rim_shade * 0.8);
		vec3 cloud_col = mix(cloud_shadow, cloud_lit, smoothstep(0.05, 0.36, d.y) * 0.4 + rim_shade * 0.6);
		col = mix(col, cloud_col, cloud_mask * 0.78);

		// Delicate high golden cirrus wisps.
		vec2 cirrus_uv = vec2(d.x * proj * 0.95 + TIME * cloud_speed * 1.4, d.z * proj * 2.4);
		float cirrus = smoothstep(0.56, 0.78, fbm(cirrus_uv)) * smoothstep(0.08, 0.26, d.y);
		col = mix(col, sun_core_color, cirrus * 0.32);
	}

	// Crisp glowing sun disc and warm Mie halo aligned to LIGHT0 (key DirectionalLight3D).
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sdot = max(dot(d, sun_dir), 0.0);
	float wide_halo = pow(sdot, 5.0) * 0.34 + pow(sdot, 28.0) * 0.55;
	float disc = smoothstep(cos(sun_size), cos(sun_size * 0.48), sdot);
	col += sun_color * wide_halo;
	col = mix(col, sun_core_color * 1.35, disc);

	COLOR = col;
}

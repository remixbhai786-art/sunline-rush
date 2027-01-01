shader_type canvas_item;
render_mode unshaded;

// Sunline Rush Liquid Glass (Godot 4.8 gl_compatibility / GLES 3.0 safe)
// 9-tap ring frosted blur (5.4x cheaper than 49-tap) + bevel refraction + subtle chroma + specular rim + sheen.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec2 rect_size = vec2(320.0, 96.0);
uniform float radius_px : hint_range(0.0, 999.0) = 28.0;
uniform float aa_px : hint_range(0.5, 2.5) = 1.0;

uniform vec4 glass_tint : source_color = vec4(0.086, 0.075, 0.169, 0.68); // #16132B @ 68%
uniform vec4 rim_color : source_color = vec4(1.0, 0.976, 0.949, 1.0);      // #FFF9F2 sunlit ice
uniform vec4 rim_accent : source_color = vec4(0.369, 0.918, 0.831, 1.0);   // #5EEAD4 aqua-mint bounce

uniform float blur_lod : hint_range(0.0, 4.0) = 1.6;
uniform float blur_radius_px : hint_range(0.0, 12.0) = 3.5; // Set 0.0 on LOW quality for 1-tap mip frost
uniform float refraction_px : hint_range(0.0, 16.0) = 4.5;
uniform float chroma_px : hint_range(0.0, 4.0) = 1.2;       // Set 0.0 on LOW/MED quality
uniform float saturation_boost : hint_range(0.8, 1.6) = 1.18;

uniform float border_width_px : hint_range(0.5, 4.0) = 1.5;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.62;
uniform float bounce_strength : hint_range(0.0, 0.8) = 0.24;

// Set sheen_progress in [0.0, 1.5] to drive manually; leave < 0.0 for periodic auto sheen.
uniform float sheen_progress : hint_range(-1.0, 2.0) = -1.0;
uniform float auto_sheen_period : hint_range(0.0, 60.0) = 6.0; // Divides 3600s rollover cleanly
uniform float sheen_strength : hint_range(0.0, 0.6) = 0.16;
uniform float interaction_energy : hint_range(0.0, 1.0) = 0.0;

float sd_rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - (half_size - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

vec3 sample_frosted_9tap(vec2 uv, vec2 px, float lod, float spread_px) {
	vec2 lo = vec2(0.001);
	vec2 hi = vec2(0.999);
	if (spread_px <= 0.01) {
		return textureLod(screen_tex, clamp(uv, lo, hi), lod).rgb;
	}
	vec2 s1 = px * spread_px * 0.55;
	vec2 s2 = px * spread_px * 1.15;
	vec3 c = textureLod(screen_tex, clamp(uv, lo, hi), lod).rgb * 0.20;
	// Inner cardinal ring (4 taps * 0.12 = 0.48)
	c += textureLod(screen_tex, clamp(uv + vec2( s1.x,  0.0), lo, hi), lod).rgb * 0.12;
	c += textureLod(screen_tex, clamp(uv + vec2(-s1.x,  0.0), lo, hi), lod).rgb * 0.12;
	c += textureLod(screen_tex, clamp(uv + vec2( 0.0,  s1.y), lo, hi), lod).rgb * 0.12;
	c += textureLod(screen_tex, clamp(uv + vec2( 0.0, -s1.y), lo, hi), lod).rgb * 0.12;
	// Outer rotated diagonal ring (4 taps * 0.08 = 0.32)
	vec2 d = s2 * 0.7071;
	c += textureLod(screen_tex, clamp(uv + vec2( d.x,  d.y), lo, hi), lod).rgb * 0.08;
	c += textureLod(screen_tex, clamp(uv + vec2(-d.x,  d.y), lo, hi), lod).rgb * 0.08;
	c += textureLod(screen_tex, clamp(uv + vec2( d.x, -d.y), lo, hi), lod).rgb * 0.08;
	c += textureLod(screen_tex, clamp(uv + vec2(-d.x, -d.y), lo, hi), lod).rgb * 0.08;
	return c;
}

void fragment() {
	float parent_alpha = COLOR.a;
	vec2 safe_size = max(rect_size, vec2(2.0));
	vec2 half_size = safe_size * 0.5;
	float r = clamp(radius_px, 0.0, min(half_size.x, half_size.y));
	vec2 p = UV * safe_size - half_size;
	float sdf = sd_rounded_box(p, half_size, r);

	float mask = smoothstep(aa_px * 0.75, -aa_px * 0.75, sdf);
	if (mask <= 0.001) {
		COLOR = vec4(0.0); // Avoid discard to preserve mobile tile early-Z
	} else {
		float eps = 0.5;
		vec2 grad = vec2(
			sd_rounded_box(p + vec2(eps, 0.0), half_size, r) - sd_rounded_box(p - vec2(eps, 0.0), half_size, r),
			sd_rounded_box(p + vec2(0.0, eps), half_size, r) - sd_rounded_box(p - vec2(0.0, eps), half_size, r)
		);
		vec2 n = grad / max(length(grad), 0.0001);

		float bevel_w = clamp(min(r, 18.0), 4.0, 18.0);
		float edge = clamp(1.0 + sdf / bevel_w, 0.0, 1.0);
		float e2 = edge * edge;
		float lens = e2 * (3.0 - 2.0 * edge);

		vec2 base_uv = clamp(SCREEN_UV - n * (refraction_px * lens) * SCREEN_PIXEL_SIZE, vec2(0.001), vec2(0.999));
		vec3 col = sample_frosted_9tap(base_uv, SCREEN_PIXEL_SIZE, blur_lod, blur_radius_px);

		// Subtle chromatic edge hint strictly inside the beveled perimeter (2 extra taps).
		if (chroma_px > 0.01 && edge > 0.02) {
			vec2 ch = n * (chroma_px * lens) * SCREEN_PIXEL_SIZE;
			float c_lod = max(blur_lod - 0.5, 0.0);
			float cr = textureLod(screen_tex, clamp(base_uv + ch, vec2(0.001), vec2(0.999)), c_lod).r;
			float cb = textureLod(screen_tex, clamp(base_uv - ch, vec2(0.001), vec2(0.999)), c_lod).b;
			float ca_mix = lens * 0.55;
			col.r = mix(col.r, cr, ca_mix);
			col.b = mix(col.b, cb, ca_mix);
		}

		// Vibrancy-preserving frost + clean tint (zero light-mode fit matrices).
		float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
		col = mix(vec3(luma), col, saturation_boost) * 1.03;

		vec2 light_dir = vec2(-0.7071, -0.7071);
		float key_lit = clamp(dot(n, light_dir) * 0.5 + 0.5, 0.0, 1.0);
		float inner_frost = pow(max(edge, 0.0001), 2.2) * (0.05 + 0.09 * key_lit);
		float inner_shade = (e2 * e2) * (1.0 - key_lit) * 0.09;
		col = mix(col, glass_tint.rgb, glass_tint.a);
		col = mix(col, rim_color.rgb, inner_frost) * (1.0 - inner_shade);

		// Hairline top-left specular rim + subtle bottom-right bounce tint.
		float hairline = smoothstep(border_width_px + 0.75, 0.0, -sdf);
		float top_spec = pow(max(key_lit, 0.0001), 2.2) * hairline * rim_strength;
		float edge_base = hairline * 0.16;
		float bot_bounce = pow(max(1.0 - key_lit, 0.0001), 2.6) * hairline * bounce_strength;
		col = mix(col, rim_color.rgb, clamp(edge_base + top_spec, 0.0, 1.0));
		col = mix(col, rim_accent.rgb, clamp(bot_bounce, 0.0, 0.65));

		// Animated diagonal glass sheen sweep (GLES3-safe dd*dd Gaussian).
		float sheen_t = -1.0;
		if (sheen_progress >= 0.0) {
			sheen_t = sheen_progress;
		} else if (auto_sheen_period > 0.0) {
			float phase = fract(TIME / auto_sheen_period);
			if (phase < 0.28) {
				sheen_t = phase / 0.28;
			}
		}
		if (sheen_t >= 0.0 && sheen_t <= 1.5 && sheen_strength > 0.001) {
			float diag = UV.x * 0.76 + UV.y * 0.24;
			float center = mix(-0.25, 1.25, sheen_t);
			float dd = (diag - center) / 0.095;
			float band = exp(-(dd * dd));
			col = mix(col, rim_color.rgb, clamp(band * sheen_strength, 0.0, 0.45));
		}

		// Interactive hover / focus / press luminance lift.
		if (interaction_energy > 0.001) {
			float lift = interaction_energy * (0.055 + e2 * 0.12);
			col = mix(col, rim_color.rgb, clamp(lift, 0.0, 0.28));
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), mask * parent_alpha);
	}
}

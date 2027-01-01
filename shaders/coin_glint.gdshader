shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(1.0, 0.847, 0.239, 1.0); // #FFD83D sunlit warm gold
uniform vec3 shadow_bounce : source_color = vec3(0.95, 0.64, 0.14);   // Warm golden ambient bounce
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.72);
uniform float shine_speed : hint_range(0.2, 6.0) = 3.2;

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.4);
	// Crisp sweeping specular glint ribbon across coin face.
	float sweep = sin((VERTEX.x * 10.5 + VERTEX.y * 8.5) + TIME * shine_speed);
	float band = smoothstep(0.76, 0.97, sweep);
	float micro_sheen = 0.5 + 0.5 * sin(TIME * (shine_speed * 0.65) + VERTEX.z * 6.0);

	ALBEDO = base_color.rgb;
	// Lower metallic vs 0.88 avoids single-scatter brown/black darkening in gl_compatibility!
	METALLIC = 0.56;
	ROUGHNESS = 0.23;
	SPECULAR = 0.72;
	EMISSION = shadow_bounce * 0.36
		+ base_color.rgb * (0.14 + micro_sheen * 0.08)
		+ rim_color * (fresnel * 0.58 + band * 0.62);
}

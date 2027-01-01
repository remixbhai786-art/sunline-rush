shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.15, 0.82, 0.96, 1.0);
uniform vec3 glow_color : source_color = vec3(0.45, 0.95, 1.0);
uniform float pulse_speed : hint_range(0.5, 6.0) = 2.5;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pulse = 0.55 + 0.45 * sin(TIME * pulse_speed + UV.y * 12.0);
	ALBEDO = base_color.rgb;
	METALLIC = 0.45;
	ROUGHNESS = 0.25;
	EMISSION = glow_color * (0.28 + fresnel * 0.65) * pulse;
}

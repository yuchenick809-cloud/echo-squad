shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Volumetric Tactical Laser Beam & Sightline Shader (PEQ-15 / Enemy Laser / Turret Scanner)

uniform vec3 beam_color : source_color = vec3(1.0, 0.12, 0.14);
uniform float intensity : hint_range(0.5, 12.0) = 4.2;
uniform float beam_alpha : hint_range(0.05, 1.0) = 0.65;

void fragment() {
	// Soft core falloff across cylinder circumference using view Fresnel
	float core = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.5);
	float pulse = 0.90 + 0.10 * sin(TIME * 28.0 + UV.y * 24.0);
	ALBEDO = beam_color * intensity * (0.45 + 0.85 * core) * pulse;
	ALPHA = beam_alpha * (0.25 + 0.75 * core);
}

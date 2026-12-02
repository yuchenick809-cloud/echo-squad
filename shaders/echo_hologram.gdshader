shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

// Time-Echo Holographic Rim Overlay for Past-Self Recorded Operators
// Applied as material_overlay so the full detailed PBR armor & weapon remain
// crisp underneath while glowing with chronal Fresnel energy & fine scanlines.

uniform vec3 echo_color : source_color = vec3(0.12, 0.85, 1.0);
uniform float rim_power : hint_range(1.0, 5.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 5.0) = 2.2;
uniform float scanline_density : hint_range(10.0, 120.0) = 55.0;
uniform float glitch_pulse : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;

void vertex() {
	vec3 pos = VERTEX;
	if (glitch_pulse > 0.01) {
		float wave = sin(TIME * 48.0 + pos.y * 28.0);
		pos.x += wave * 0.018 * glitch_pulse;
	}
	VERTEX = pos;
	world_pos = (MODEL_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);

	float scan = 0.65 + 0.35 * sin(world_pos.y * scanline_density - TIME * 7.5);
	float pulse = 0.88 + 0.12 * sin(TIME * 3.8);

	float alpha_val = clamp((fresnel * 0.92 + 0.08 * scan) * pulse + glitch_pulse * 0.35, 0.0, 0.95);
	ALBEDO = echo_color * (rim_strength * fresnel + 0.35 * scan + glitch_pulse * 2.5);
	ALPHA = alpha_val * 0.65;
}

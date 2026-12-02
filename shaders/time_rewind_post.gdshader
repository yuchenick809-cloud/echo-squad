shader_type canvas_item;

// Cinematic AAA Post-Processing Overlay:
// Subtle vignette, Bullet-Time focus grading, Damage crimson pulse, and Tenet-style Rewind chromatic sweep.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float rewind_amount : hint_range(0.0, 1.0) = 0.0;
uniform float bullet_time_amount : hint_range(0.0, 1.0) = 0.0;
uniform float damage_amount : hint_range(0.0, 1.0) = 0.0;
uniform float paradox_flash : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	// Chromatic aberration during Time Rewind or Paradox Saved flash
	float ca = (rewind_amount * 0.009 + paradox_flash * 0.005 + bullet_time_amount * 0.0015) * (0.4 + dist * 1.4);
	vec2 dir = normalize(centered + vec2(0.0001));

	float r = texture(screen_tex, uv + dir * ca).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv - dir * ca).b;
	vec3 col = vec3(r, g, b);

	// Bullet-time cool tactical focus desaturation at screen edges
	if (bullet_time_amount > 0.005) {
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		float edge_mask = smoothstep(0.18, 0.68, dist) * bullet_time_amount;
		vec3 cool_tint = mix(vec3(luma), vec3(luma * 0.85, luma * 0.98, luma * 1.15), 0.7);
		col = mix(col, cool_tint, edge_mask * 0.55);
	}

	// Rewind scanlines & chronal cyan sweep
	if (rewind_amount > 0.005) {
		float scan = 0.85 + 0.15 * sin(uv.y * 540.0 + TIME * 42.0);
		float bar = smoothstep(0.06, 0.0, abs(fract(uv.y + TIME * 2.6) - 0.5));
		col *= scan;
		col += vec3(0.10, 0.78, 1.0) * (bar * 0.35 + 0.10) * rewind_amount;
	}

	// Paradox Saved heroic gold-cyan flash
	if (paradox_flash > 0.005) {
		col += vec3(0.25, 0.95, 1.0) * paradox_flash * (0.18 + 0.35 * dist);
	}

	// Cinematic dark corner vignette + crimson hit vignette
	float vig = smoothstep(0.32, 0.92, dist);
	col *= 1.0 - vig * vignette_strength;
	if (damage_amount > 0.005) {
		col = mix(col, vec3(0.75, 0.06, 0.08), vig * damage_amount * 0.72);
	}

	COLOR = vec4(col, 1.0);
}

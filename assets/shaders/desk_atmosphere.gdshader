shader_type canvas_item;
// MIT License — Somber overhead tungsten desk lamp + subtle CRT scanlines

uniform vec2 lamp_center = vec2(0.58, 0.34);
uniform float lamp_radius : hint_range(0.2, 1.2) = 0.62;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.68;
uniform float scanline_alpha : hint_range(0.0, 0.25) = 0.08;
uniform float flicker_amount : hint_range(0.0, 0.08) = 0.025;

void fragment() {
	vec2 uv = SCREEN_UV;
	float dist = distance(uv, lamp_center);

	// Subtle vintage basement bulb flicker
	float flick = 1.0 - flicker_amount * step(0.96, fract(sin(floor(TIME * 7.0) * 12.9898) * 43758.5453));

	// Warm tungsten center fading to dark damp basement corners
	float light = smoothstep(lamp_radius, 0.08, dist) * flick;
	vec3 warm_tint = vec3(1.0, 0.82, 0.52) * light * 0.14;
	float dark_edge = smoothstep(0.32, 0.95, dist) * vignette_strength;

	// Subtle horizontal scanlines
	float scan = sin(FRAGCOORD.y * 3.14159) * 0.5 + 0.5;
	float scan_dark = (1.0 - scan) * scanline_alpha;

	float alpha = clamp(dark_edge + scan_dark, 0.0, 0.85);
	COLOR = vec4(warm_tint, alpha);
}

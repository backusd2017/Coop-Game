shader_type spatial;
// Greybox surface: flat colour with a world-space 1 m grid (bolder every 4 m) so distances,
// speeds and jump gaps are readable before real art exists. Triplanar, so it works on walls.

uniform vec4 albedo : source_color = vec4(0.56, 0.65, 0.48, 1.0);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
uniform float minor_line_strength : hint_range(0.0, 1.0) = 0.12;
uniform float major_line_strength : hint_range(0.0, 1.0) = 0.22;
// Line width in screen pixels.
uniform float line_width_px : hint_range(0.5, 4.0) = 1.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grid_lines(vec2 p, float spacing) {
	vec2 coord = p / spacing;
	vec2 derivative = max(fwidth(coord), vec2(1e-4));
	vec2 dist_px = abs(fract(coord - 0.5) - 0.5) / derivative;
	return 1.0 - clamp(min(dist_px.x, dist_px.y) - line_width_px * 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 n = abs(world_normal);
	// Pick the projection plane without branching so derivatives stay valid.
	float use_y = step(max(n.x, n.z), n.y);
	float use_x = (1.0 - use_y) * step(n.z, n.x);
	float use_z = (1.0 - use_y) * (1.0 - use_x);
	vec2 p = world_pos.xz * use_y + world_pos.zy * use_x + world_pos.xy * use_z;
	float minor = grid_lines(p, 1.0) * minor_line_strength;
	float major = grid_lines(p, 4.0) * major_line_strength;
	ALBEDO = albedo.rgb * (1.0 - minor) * (1.0 - major);
	ROUGHNESS = roughness_value;
}

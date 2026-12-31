shader_type canvas_item;
// Per-pane Dread and Veil look (ARCHITECTURE §13). Drawn on the pane's SubViewportContainer.

uniform float dread : hint_range(0.0, 1.0) = 0.0;
uniform float fx_intensity : hint_range(0.0, 1.0) = 1.0;
// 0 = no warp or colour fringing (the "Reduce distortion" setting).
uniform float distortion : hint_range(0.0, 1.0) = 1.0;
uniform float veil_tint : hint_range(0.0, 1.0) = 0.0;

float grain(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float uneasy = smoothstep(0.2, 0.3, dread) * fx_intensity;
	float haunted = smoothstep(0.45, 0.55, dread) * fx_intensity;
	float unraveling = smoothstep(0.7, 0.85, dread) * fx_intensity;
	vec2 from_center = UV - 0.5;
	float edge = clamp(length(from_center) * 1.414, 0.0, 1.0);

	vec2 warp = vec2(sin(UV.y * 9.0 + TIME * 0.8), cos(UV.x * 8.0 + TIME * 0.7));
	vec2 uv = clamp(UV + warp * 0.014 * edge * edge * unraveling * distortion, 0.0, 1.0);
	vec2 fringe = from_center * edge * 0.006 * (haunted + unraveling) * distortion;
	vec3 color = vec3(
		texture(TEXTURE, clamp(uv + fringe, 0.0, 1.0)).r,
		texture(TEXTURE, uv).g,
		texture(TEXTURE, clamp(uv - fringe, 0.0, 1.0)).b);

	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(grey), 0.35 * haunted + 0.25 * unraveling);
	color += (grain(UV + fract(TIME)) - 0.5) * 0.04 * (haunted + unraveling);
	float vignette = smoothstep(0.35, 1.05, edge);
	color = mix(color, vec3(0.1, 0.01, 0.09), vignette * (0.35 * uneasy + 0.3 * haunted + 0.2 * unraveling));
	// Veil sight: cooler, dimmer world so the glowing Unseen stands out.
	vec3 moonlit = mix(vec3(dot(color, vec3(0.299, 0.587, 0.114))), color, 0.6) * vec3(0.55, 0.68, 0.78);
	color = mix(color, moonlit, veil_tint * 0.85);
	COLOR = vec4(color, 1.0);
}

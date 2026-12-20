shader_type canvas_item;
render_mode unshaded;

// Lighting for guardian atlases only. The UV rectangle prevents sampling
// a neighbouring pose or limb when an outline reaches the edge of a cell.
uniform vec4 uv_box = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 rim_ink : source_color = vec4(0.80, 0.77, 0.69, 1.0);
uniform vec4 shadow_ink : source_color = vec4(0.09, 0.08, 0.14, 1.0);
uniform float relief : hint_range(0.0, 1.0) = 0.45;
uniform float edge_pixels = 7.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec2 sample_position(vec2 where, vec2 texel) {
	vec2 lo = uv_box.xy + texel * 0.5;
	vec2 hi = uv_box.zw - texel * 0.5;
	return clamp(where, lo, hi);
}

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec4 art = texture(TEXTURE, UV);
	art.a = smoothstep(0.10, 0.38, art.a);
	vec2 stroke = texel * edge_pixels;
	float left = smoothstep(0.16, 0.45, texture(TEXTURE, sample_position(UV - vec2(stroke.x, 0.0), texel)).a);
	float right = smoothstep(0.16, 0.45, texture(TEXTURE, sample_position(UV + vec2(stroke.x, 0.0), texel)).a);
	float up = smoothstep(0.16, 0.45, texture(TEXTURE, sample_position(UV - vec2(0.0, stroke.y), texel)).a);
	float down = smoothstep(0.16, 0.45, texture(TEXTURE, sample_position(UV + vec2(0.0, stroke.y), texel)).a);
	float surround = max(max(left, right), max(up, down));
	float bevel = max(0.0, art.a - up) * 0.52 + max(0.0, art.a - left) * 0.16;
	vec3 rim_colour = mix(shadow_ink.rgb, rim_ink.rgb, 0.18 + down * 0.49);
	vec3 lit = mix(art.rgb, rim_ink.rgb, bevel * relief);
	float ink = surround * (0.32 + relief * 0.42) * (1.0 - art.a);
	float opacity = art.a + ink;
	vec3 layered = (lit * art.a + rim_colour * ink) / max(0.001, opacity);
	COLOR = vec4(layered * tint.rgb, opacity * tint.a);
}

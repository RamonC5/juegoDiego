shader_type canvas_item;
render_mode unshaded;

// Lighting for guardian atlases only. The UV rectangle prevents sampling
// a neighbouring pose or limb when an outline reaches the edge of a cell.
uniform vec4 uv_box = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 rim_ink : source_color = vec4(0.80, 0.77, 0.69, 1.0);
uniform vec4 shadow_ink : source_color = vec4(0.09, 0.08, 0.14, 1.0);
uniform float relief : hint_range(0.0, 1.0) = 0.45;
uniform float edge_pixels = 7.0;
uniform vec3 combat_light = vec3(0.0); // preparación, fase, impacto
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
	vec4 tex_left = texture(TEXTURE, sample_position(UV - vec2(stroke.x, 0.0), texel));
	float left = smoothstep(0.16, 0.45, tex_left.a);
	vec4 tex_right = texture(TEXTURE, sample_position(UV + vec2(stroke.x, 0.0), texel));
	float right = smoothstep(0.16, 0.45, tex_right.a);
	vec4 tex_up = texture(TEXTURE, sample_position(UV - vec2(0.0, stroke.y), texel));
	float up = smoothstep(0.16, 0.45, tex_up.a);
	vec4 tex_down = texture(TEXTURE, sample_position(UV + vec2(0.0, stroke.y), texel));
	float down = smoothstep(0.16, 0.45, tex_down.a);
	float surround = max(max(left, right), max(up, down));
	float bevel = max(0.0, art.a - up) * 0.52 + max(0.0, art.a - left) * 0.16;
	vec3 rim_colour = mix(shadow_ink.rgb, rim_ink.rgb, 0.18 + down * 0.49);
	// Derivar relieve de las mismas muestras de color y alfa del contorno.
	vec3 weights = vec3(0.30, 0.59, 0.11);
	float relief_slope = dot((tex_down.rgb - tex_up.rgb) * up * down
		+ (tex_right.rgb - tex_left.rgb) * left * right * 0.56, weights);
	float glint = smoothstep(0.06, 0.55, relief_slope);
	float cavity = smoothstep(0.05, 0.50, -relief_slope);
	vec3 warm = mix(rim_ink.rgb, vec3(1.0, 0.63, 0.22), combat_light.x);
	vec3 lit = mix(art.rgb, shadow_ink.rgb, cavity * 0.23 * relief);
	lit = mix(lit, warm, min(0.88, bevel * (relief + combat_light.x * 0.40)));
	lit += (1.0 - lit) * warm * glint * (0.25 * relief + 0.43 * combat_light.x);
	// En cada fase sube la luz reflejada desde la base del guardián.
	float v = (UV.y - uv_box.y) / (uv_box.w - uv_box.y);
	float mantle = smoothstep(0.70 - combat_light.y * 0.50, 0.98, v);
	float reflected = (1.0 - down) * 0.34 + mantle * (0.16 + glint * 0.40);
	lit += (1.0 - lit) * rim_ink.rgb * reflected * combat_light.y;
	lit = mix(lit, vec3(1.0, 0.94, 0.78), combat_light.z * 0.31);
	float ink = surround * (0.32 + relief * 0.42) * (1.0 - art.a);
	float opacity = art.a + ink;
	vec3 layered = (lit * art.a + rim_colour * ink) / max(0.001, opacity);
	COLOR = vec4(layered * tint.rgb, opacity * tint.a);
}

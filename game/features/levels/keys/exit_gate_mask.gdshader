shader_type canvas_item;
render_mode unshaded;
// The portal cell is not erased: permanent arch and movable leaf are
// complementary masks of the approved original painted raster.
uniform vec2 origin = vec2(0.0);
uniform vec2 cell = vec2(0.25, 0.5);
uniform vec4 arch = vec4(0.5, 0.25, 0.38, 0.15);
uniform float bottom = 0.976;
uniform int mode = 0;
// 0 raised slab, 1 two sliding leaves, 2 two rigid leaves viewed
// orthographically as they rotate about the outer edge.
uniform int movement = 0;
uniform float progress = 0.0;
uniform bool use_surface = false;
uniform sampler2D leaf_surface : source_color, filter_linear, repeat_disable;
uniform vec2 surf_origin = vec2(0.0);
uniform vec2 surf_cell = vec2(1.0);
float aperture(vec2 p) {
	float q = abs(p.x - arch.x);
	float ell = pow((p.x - arch.x) / arch.y, 2.0) + pow((p.y - arch.z) / arch.w, 2.0);
	float body = (1.0 - smoothstep(arch.y - 0.007, arch.y + 0.006, q)) * smoothstep(arch.z - 0.008, arch.z + 0.002, p.y) * (1.0 - smoothstep(bottom - 0.005, bottom + 0.005, p.y));
	float cap = (1.0 - smoothstep(0.96, 1.04, ell)) * (1.0 - step(arch.z + 0.004, p.y));
	return max(body, cap);
}
// Only the narrow visible mouth of the recess, supported by the permanent
// raster jamb/lintel. The rest of the rigid leaf is behind the structure.
float recess(vec2 p) {
	float apex = arch.z - arch.w;
	if (movement == 0) {
		return (1.0 - smoothstep(arch.y*0.73, arch.y*0.76, abs(p.x-arch.x))) * smoothstep(apex-0.078,apex-0.070,p.y) * (1.0-smoothstep(apex-0.007,apex,p.y));
	}
	float outer = abs(p.x-arch.x)-arch.y;
	return smoothstep(0.001,0.008,outer) * (1.0-smoothstep(0.036,0.044,outer)) * smoothstep(apex+0.035,apex+0.046,p.y) * (1.0-smoothstep(bottom-0.022,bottom-0.012,p.y));
}
void fragment() {
	vec2 p = (UV - origin) / cell;
	vec2 q = p;
	float projected = 1.0;
	if (mode > 0) {
		if (movement == 1) {
			q.x += p.x < arch.x ? progress * arch.y : -progress * arch.y;
		} else if (movement == 2) {
			// Rigid leaf rotation about its outer jamb. The projected width
			// exactly follows the same cosine as leaf_rects().
			projected = max(0.0001, cos(progress * 1.57079632679));
			float edge = arch.x + (p.x < arch.x ? -arch.y : arch.y);
			q.x = edge + (p.x - edge) / projected;
			if (mode == 2) q.x = edge + (p.x < arch.x ? 0.006 : -0.006);
		} else {
			q.y += progress * (bottom - (arch.z - arch.w));
		}
	}
	vec4 c = texture(TEXTURE, origin + clamp(q, vec2(0.001), vec2(0.999)) * cell);
	if (mode > 0 && use_surface) {
		vec2 surf = vec2(0.23 + 0.54 * clamp((q.x - (arch.x - arch.y)) / (2.0 * arch.y), 0.0, 1.0), clamp((q.y - (arch.z - arch.w)) / (bottom - (arch.z - arch.w)), 0.0, 1.0));
		vec3 m = texture(leaf_surface, surf_origin + surf_cell * surf).rgb;
		float shading = 0.77 + 0.14 * (1.0 - abs(q.x - arch.x) / arch.y);
		if (movement == 1 || movement == 2) {
			shading *= 1.0 - 0.60 * (1.0 - smoothstep(0.001, 0.008, abs(q.x - arch.x)));
		}
		if (movement == 2) shading *= mix(0.72, 1.0, projected);
		c.rgb = m * shading;
	}
	float mask = aperture(p);
	float cut = mode == 0 ? 1.0 - mask : aperture(q) * (mode == 2 ? recess(p) : mask);
	if (mode > 0 && (movement == 1 || movement == 2) && (p.x - arch.x) * (q.x - arch.x) < 0.0) cut = 0.0;
	if (mode == 1 && progress >= 0.99999) cut = 0.0; // leaf entirely lodged behind permanent frame, not alpha tween
	if (mode == 2) c.rgb *= 0.72;
	c.a = smoothstep(0.13, 0.40, c.a) * cut;
	COLOR = c;
}

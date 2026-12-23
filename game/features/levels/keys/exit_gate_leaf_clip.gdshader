shader_type canvas_item;
render_mode unshaded;
// Actual CC0 rigid render, moved/rotated as a separate Sprite2D. Clip only
// into fixed arch/recess: no fade and no moving the permanent structure.
uniform vec2 gate_size = vec2(180.0, 260.0);
uniform vec4 arch = vec4(0.5, 0.25, 0.38, 0.15);
uniform float bottom = 0.975;
uniform vec2 sprite_scale = vec2(1.0);
uniform vec2 sprite_origin = vec2(0.0);
uniform int split_side = 0;
uniform bool storage_only = false;
uniform int storage_mode = 0;
varying vec2 gate_at;
varying vec4 tint;
void vertex() {
	gate_at = VERTEX * sprite_scale + sprite_origin;
	tint = COLOR;
}
void fragment() {
	vec2 p = (gate_at + vec2(gate_size.x * 0.5, gate_size.y)) / gate_size;
	float w = abs(p.x - arch.x);
	float ell = pow((p.x - arch.x) / arch.y, 2.0) + pow((p.y - arch.z) / arch.w, 2.0);
	float body = (1.0 - smoothstep(arch.y - 0.003, arch.y + 0.004, w)) * smoothstep(arch.z - 0.006, arch.z + 0.002, p.y) * (1.0 - smoothstep(bottom - 0.003, bottom + 0.004, p.y));
	float cap = (1.0 - smoothstep(0.97, 1.03, ell)) * (1.0 - step(arch.z + 0.004, p.y));
	float mask = max(body, cap);
	if (storage_only) {
		float apex = arch.z - arch.w;
		if (storage_mode == 0) {
			mask = (1.0-smoothstep(arch.y*0.73,arch.y*0.76,w))*smoothstep(apex-0.078,apex-0.070,p.y)*(1.0-smoothstep(apex-0.007,apex,p.y));
		} else {
			float outer = w-arch.y;
			mask = smoothstep(0.001,0.008,outer)*(1.0-smoothstep(0.036,0.044,outer))*smoothstep(apex+0.035,apex+0.046,p.y)*(1.0-smoothstep(bottom-0.022,bottom-0.012,p.y));
			if (storage_mode == 2 && p.x > arch.x) mask=0.0;
		}
	}
	vec4 pixel = texture(TEXTURE, UV);
	if (storage_only) pixel.rgb *= 0.72;
	if (split_side < 0 && UV.x > 0.5) mask = 0.0;
	if (split_side > 0 && UV.x < 0.5) mask = 0.0;
	pixel.a *= mask;
	COLOR = pixel * tint;
}

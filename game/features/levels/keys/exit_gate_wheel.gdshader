shader_type canvas_item;
render_mode unshaded;
uniform vec2 origin;
uniform vec2 region;
uniform vec2 pivot = vec2(0.5, 0.55);
uniform float diameter = 0.48;
uniform float angle = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 p = (UV - origin) / region;
	vec2 d = p - pivot;
	float s = sin(angle);
	float c = cos(angle);
	vec2 q = pivot + vec2(c*d.x - s*d.y, s*d.x + c*d.y);
	float weight = 1.0 - smoothstep(diameter * 0.46, diameter * 0.5, length(d));
	vec4 fixed = texture(TEXTURE, UV);
	vec4 rotor = texture(TEXTURE, origin + q * region);
	vec4 paint = mix(fixed, rotor, weight);
	paint.a = smoothstep(0.13, 0.40, paint.a);
	COLOR = paint * tint;
}

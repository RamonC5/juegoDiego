shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	art.a = smoothstep(0.10, 0.38, art.a);
	COLOR = art * tint;
}

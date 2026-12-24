shader_type canvas_item;
render_mode unshaded;
uniform int mode = 0;
uniform float bottom_uv = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (mode == 0) {
		// El océano se funde atmosféricamente con las nubes, no es una tarjeta.
		c.a *= smoothstep(0.0,0.14,UV.y) * (1.0-smoothstep(0.91,1.0,UV.y));
		c.rgb = mix(c.rgb,vec3(0.86,0.92,0.93),0.11);
	} else {
		// Recuerdo amable: rostro definido y vestuario que se pierde en la luz.
		c.a *= (1.0-smoothstep(0.30,0.97,UV.y / bottom_uv)) * 0.94;
		c.rgb = mix(c.rgb,vec3(1.0,0.87,0.63),0.14);
	}
	COLOR = c;
}

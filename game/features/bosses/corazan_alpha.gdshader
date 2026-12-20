shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	art.a = smoothstep(0.10, 0.38, art.a);
	// Dar volumen al raster antes de aplicar avisos, daño y fundidos.
	float luma = dot(art.rgb, vec3(0.299, 0.587, 0.114));
	vec3 saturated = mix(vec3(luma), art.rgb, 1.20);
	vec3 lit = (saturated - 0.42) * 1.10 + 0.46;
	lit += vec3(0.035, 0.026, 0.065) * (1.0 - smoothstep(0.0, 0.4, luma));
	art.rgb = clamp(lit, vec3(0.0), vec3(1.0));
	COLOR = art * tint;
}

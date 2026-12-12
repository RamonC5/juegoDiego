shader_type canvas_item;

// Reutiliza el relieve del raster original sin arrastrar el verde del bosque.
uniform vec4 shadow_tint : source_color;
uniform vec4 light_tint : source_color;

void fragment() {
	vec4 art = COLOR;
	float value = dot(art.rgb, vec3(0.299, 0.587, 0.114));
	vec3 themed = mix(shadow_tint.rgb, light_tint.rgb, clamp(value * 1.35, 0.0, 1.0));
	COLOR = vec4(themed, art.a);
}

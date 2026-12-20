shader_type canvas_item;
render_mode unshaded;

uniform bool use_raster_light = false;
varying vec3 raster_light;

void vertex() {
	raster_light = COLOR.rgb;
}

// Descarta el alfa residual de las hojas generadas, conservando borde suave.
void fragment() {
	vec4 sample_color = texture(TEXTURE, UV);
	float light = max(max(sample_color.r, sample_color.g), sample_color.b);
	float rim = smoothstep(0.35, 0.80, light) * (1.0 - smoothstep(0.37, 0.80, sample_color.a));
	sample_color.rgb += rim * vec3(0.066, 0.047, 0.024);
	// Un píxel de pantalla sobre el borde interior, incluso en poses reflejadas.
	vec2 key_step = dFdx(UV) * 0.85 + dFdy(UV) * 1.15;
	float key_edge = max(0.0, sample_color.a - texture(TEXTURE, UV - key_step).a);
	float fill_edge = max(0.0, sample_color.a - texture(TEXTURE, UV + key_step).a);
	sample_color.rgb = mix(sample_color.rgb, vec3(1.0, 0.86, 0.58), key_edge * 0.32);
	sample_color.rgb = mix(sample_color.rgb, vec3(0.18, 0.16, 0.32), fill_edge * 0.25);
	sample_color.a = smoothstep(0.13, 0.40, sample_color.a);
	if (use_raster_light) {
		sample_color.rgb *= raster_light;
	}
	COLOR = sample_color;
}

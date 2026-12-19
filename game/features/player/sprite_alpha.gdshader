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
	sample_color.a = smoothstep(0.13, 0.40, sample_color.a);
	if (use_raster_light) {
		sample_color.rgb *= raster_light;
	}
	COLOR = sample_color;
}

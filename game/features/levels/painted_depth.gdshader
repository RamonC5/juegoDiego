shader_type canvas_item;
render_mode unshaded;

// Una sola pasada sobre el fondo, sin copiar el framebuffer. Bajar el
// contraste donde se juega, sin quitar la identidad de la silueta lejana.
uniform vec4 depth_ink : source_color = vec4(0.23,0.42,0.45,1.0);
uniform float screen_height = 720.0;
uniform float strength : hint_range(0.0, 0.45) = 0.16;
varying float stage_height;

void vertex() {
	stage_height = clamp(VERTEX.y / max(screen_height, 1.0), 0.0, 1.0);
}

void fragment() {
	vec4 paint = COLOR;
	float luma = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
	float horizon = smoothstep(0.29, 0.84, stage_height);
	vec3 distant = mix(paint.rgb, vec3(luma), 0.38 + 0.28 * horizon);
	distant = mix(distant, depth_ink.rgb, 0.22 + 0.30 * horizon);
	distant *= mix(1.0, 0.92, horizon);
	paint.rgb = mix(paint.rgb, distant, strength * (0.50 + horizon * 0.80));
	COLOR = paint;
}

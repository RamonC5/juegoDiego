shader_type canvas_item;
render_mode unshaded;

// Solo las tres aventuras del manglar. Reducir el contraste de la
// escenografía en torno a las raíces jugables sin añadir otra capa.
uniform vec4 tint : source_color;
uniform float depth;
uniform bool floating;
uniform float swamp_haze = 0.0;

void fragment() {
	vec4 paint = COLOR;
	float v = fract(UV.y * 3.0);
	float veil = (2.0 - depth) * 0.085;
	float lower = smoothstep(0.52, 1.0, v);
	paint.rgb = mix(paint.rgb, tint.rgb, veil + lower * 0.13 + swamp_haze);
	// La bruma integra raíces lejanas y reflejos en el fondo, sin
	// parecer pisables. Los bordes claros solo pertenecen a los
	// colliders dibujados por mecanismos y plataformas de Pantano.
	if (!floating) {
		paint.a *= 1.0 - lower * (depth < 0.5 ? 0.98 : (depth < 1.5 ? 0.62 : 0.80));
	}
	COLOR = paint;
}

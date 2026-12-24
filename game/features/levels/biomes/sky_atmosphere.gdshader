shader_type canvas_item;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform float depth;
uniform bool floating;
// Velo cromático de las islas lejanas. Opaco, no un duplicado traslúcido.
uniform float sky_haze = 0.0;

void fragment() {
	vec4 paint = COLOR;
	// El recorte de una ilustración puede proceder de otra fila del atlas.
	float v = fract(UV.y * 3.0);
	float veil = (2.0 - depth) * 0.105;
	float lower = smoothstep(0.65, 1.0, v);
	paint.rgb = mix(paint.rgb, tint.rgb, veil + lower * 0.075 + sky_haze);
	// La bruma integra la base en el paisaje sin crear apoyos ilusorios.
	if (!floating) {
		paint.a *= 1.0 - lower * (depth < 0.5 ? 0.97 : 0.64);
	}
	COLOR = paint;
}

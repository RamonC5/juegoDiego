shader_type canvas_item;
render_mode unshaded;

// Recorta suavemente el penacho alto tras el borde físico. La textura
// mantiene su alfa y proporción; al fondo reaparece su silueta pintada
// completa. No se dibujan aristas rectas ni un segundo suelo aparente.
uniform float crown_half : hint_range(0.06, 0.52) = 0.15;
uniform float foot_fade : hint_range(0.0, 0.5) = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float depth = clamp(UV.y, 0.0, 1.0);
	float half_width = mix(crown_half, 0.52, smoothstep(0.035, 0.34, depth));
	float irregular = sin(depth * 19.0) * 0.023 + sin(depth * 41.0) * 0.012;
	float side = abs(UV.x - 0.5 + irregular * (1.0 - depth));
	float taper = 1.0 - smoothstep(max(0.0,half_width - 0.045),half_width + 0.07,side);
	float merge = foot_fade > 0.001 ? (1.0 - smoothstep(1.0 - foot_fade, 1.0, depth)) : 1.0;
	COLOR = vec4(tex.rgb, tex.a * taper * merge) * tint;
}

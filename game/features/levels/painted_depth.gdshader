shader_type canvas_item;
render_mode unshaded;

// Una sola pasada sobre el fondo, sin copiar el framebuffer. Bajar el
// contraste donde se juega, sin quitar la identidad de la silueta lejana.
uniform vec4 depth_ink : source_color = vec4(0.23,0.42,0.45,1.0);
uniform float screen_height = 720.0;
uniform float strength : hint_range(0.0, 0.45) = 0.16;
uniform vec4 sunlight : source_color = vec4(1.0, 0.94, 0.76, 1.0);
uniform float light_offset = 0.0;
uniform bool uplight = false;
varying float stage_height;
varying float ray;
varying float depth;

void vertex() {
	float inv_height = 1.0 / max(screen_height, 1.0);
	stage_height = clamp(VERTEX.y * inv_height, 0.0, 1.0);
	depth = uplight ? 1.0 - stage_height : stage_height;
	// El fondo de campaña ocupa una sola superficie plana. La proyección
	// horizontal y el desplazamiento de luz son afines en todo el quad.
	float screen_x = (CANVAS_MATRIX * MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
	ray = (screen_x + light_offset) * inv_height + depth * 0.39;
}

void fragment() {
	vec4 paint = COLOR;
	float luma = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
	float horizon = smoothstep(0.29, 0.84, stage_height);
	// Agrupar los coeficientes escalares evita tres mezclas RGB sucesivas.
	float amount = strength * (0.50 + horizon * 0.80);
	float ink = 0.22 + 0.30 * horizon;
	float gray = 0.38 + 0.28 * horizon;
	float weight = amount * (1.0 - 0.08 * horizon);
	float art = weight * (1.0 - ink);
	paint.rgb = paint.rgb * (1.0 - amount + art * (1.0 - gray))
		+ vec3(art * gray * luma) + depth_ink.rgb * (weight * ink);
	float broad = abs(fract(ray * 0.78) - 0.5);
	float sliver = abs(fract(ray * 1.52 + 0.23) - 0.5);
	float shafts = 0.13 * (1.0 - smoothstep(0.03, 0.18, broad))
		+ 0.066 * (1.0 - smoothstep(0.008, 0.045, sliver));
	float scatter = shafts * (1.0 - smoothstep(0.08, 0.89, depth));
	paint.rgb += sunlight.rgb * scatter * (1.0 - paint.rgb);
	COLOR = paint;
}

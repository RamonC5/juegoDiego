shader_type canvas_item;
render_mode unshaded;

// Una única pasada sobre la panorámica original, sin segunda textura ni
// copia del framebuffer. Niebla por cota aparente, no agua física:
// esa línea la dibuja el mecanismo a partir de sus parámetros reales.
uniform vec4 depth_ink : source_color;
uniform float screen_height = 720.0;
uniform float strength : hint_range(0.0, 0.45) = 0.26;
uniform vec4 sunlight : source_color;
uniform float light_offset = 0.0;
uniform bool uplight = false;
varying float light_ray;

void vertex() {
	float x = (CANVAS_MATRIX * MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
	light_ray = (x + light_offset) / max(screen_height, 1.0);
}

void fragment() {
	vec4 paint = COLOR;
	float h = SCREEN_UV.y;
	float near_ground = smoothstep(0.36, 0.88, h);
	float luma = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 neutral = mix(vec3(luma), depth_ink.rgb, 0.53 + 0.31 * near_ground);
	// Mantener copa original rica y contrastada en distancia; en el área
	// de acción bajar textura y saturación de troncos pintados.
	float haze = strength * (0.60 + 0.40 * near_ground) + near_ground * 0.28;
	paint.rgb = mix(paint.rgb, neutral, haze);
	float ray = abs(fract(light_ray * 0.8 + h * 0.29) - 0.5);
	float scatter = 0.095 * (1.0 - smoothstep(0.03, 0.2, ray)) * (1.0 - near_ground);
	paint.rgb += sunlight.rgb * scatter * (1.0 - paint.rgb);
	// Diferencia de iluminación entre mañana, bruma y raudal; los
	// avisos/colección/protagonista no llevan este material.
	paint.rgb = mix(paint.rgb, paint.rgb * sunlight.rgb, 0.25 * (1.0 - near_ground));
	COLOR = paint;
}

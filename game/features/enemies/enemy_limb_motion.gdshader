shader_type canvas_item;
render_mode unshaded;

// Articulaciones en UV del PERSONAJE recortado; el raster sigue en UV del atlas.
uniform int joint_count = 0;
uniform vec2 pivots[8];
uniform vec4 zones[8];
uniform float angles[8];
uniform vec2 translations[8];
uniform vec2 source_size = vec2(512.0);
uniform vec2 region_origin = vec2(0.0);
uniform vec2 region_extent = vec2(1.0);
// La luz sigue el mundo, incluso al voltear la malla en un giro.
uniform vec4 bounce : source_color = vec4(1.0, 0.88, 0.62, 1.0);
uniform vec3 combat_light = vec3(0.0); // preparación, fase, impacto
uniform float rim_width = 1.0;
uniform vec4 near_eye = vec4(0.0);
uniform vec4 far_eye = vec4(0.0);
uniform float blink = 0.0;
varying vec2 incident;
varying vec4 tint;

float lid_shift(vec2 position, vec4 eye) {
	vec2 dist = (position - eye.xy) / max(eye.zw, vec2(0.0001));
	return (eye.y - position.y) * (1.0 - smoothstep(0.65, 1.5, length(dist)));
}

void vertex() {
	tint = COLOR;
	incident = region_extent * rim_width * vec2(0.021 * sign(MODEL_MATRIX[0].x), 0.034);
	vec2 rest = UV;
	UV = region_origin + rest * region_extent;
	vec2 displacement = vec2(0.0);
	// Recuento constante: más compatible con los controladores OpenGL ES de Android.
	for (int i = 0; i < 8; i++) {
		if (i >= joint_count) {
			break;
		}
		vec2 local = (rest - zones[i].xy) / max(zones[i].zw, vec2(0.00001));
		float weight = 1.0 - smoothstep(0.30, 1.08, length(local));
		// Rotar en píxeles conserva la anatomía aunque el recorte no sea cuadrado.
		vec2 region_pixels = region_extent * source_size;
		vec2 relative = (rest - pivots[i]) * region_pixels;
		float s = sin(angles[i]);
		float c = cos(angles[i]);
		vec2 rotated = vec2(c * relative.x - s * relative.y, s * relative.x + c * relative.y);
		displacement += ((rotated - relative) / region_pixels + translations[i]) * weight;
	}
	if (blink > 0.0) {
		displacement.y += 0.87 * blink * (lid_shift(rest, near_eye) + lid_shift(rest, far_eye));
	}
	VERTEX = (rest - vec2(0.5, 1.0) + displacement) * region_extent * source_size;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	pixel.a = smoothstep(0.13, 0.40, pixel.a);
	// Dos lecturas acotadas al recorte. El borde interior no amplía la silueta.
	vec2 lo = region_origin + TEXTURE_PIXEL_SIZE * 0.5;
	vec2 hi = region_origin + region_extent - TEXTURE_PIXEL_SIZE * 0.5;
	vec4 above = texture(TEXTURE, clamp(UV - incident, lo, hi));
	vec4 below = texture(TEXTURE, clamp(UV + incident, lo, hi));
	float crest = 1.0 - smoothstep(0.12, 0.58, above.a);
	float underside = 1.0 - smoothstep(0.12, 0.58, below.a);
	float height = (UV.y - region_origin.y) / region_extent.y;
	float shine = smoothstep(0.48, 0.90, dot(pixel.rgb, vec3(0.30, 0.59, 0.11)));
	float focus = combat_light.x;
	vec3 key = mix(vec3(1.0, 0.98, 0.84), vec3(1.0, 0.66, 0.22), focus);
	vec3 lit = pixel.rgb * (1.0 - 0.13 * smoothstep(0.50, 0.98, height));
	lit = mix(lit, key, crest * (0.32 + 0.40 * focus));
	lit += (1.0 - lit) * bounce.rgb * (0.26 * underside + 0.30 * combat_light.y * height);
	lit += (1.0 - lit) * key * (shine * focus * 0.47 + combat_light.z * 0.26);
	COLOR = vec4(lit, pixel.a) * tint;
}

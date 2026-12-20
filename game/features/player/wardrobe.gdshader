shader_type canvas_item;
render_mode unshaded;

uniform bool use_raster_light = false;
varying vec3 raster_light;

void vertex() {
	raster_light = COLOR.rgb;
}

uniform int outfit = 0;
uniform vec4 scarf_color : source_color = vec4(1.0);
uniform vec4 vest_color : source_color = vec4(1.0);
uniform vec4 pants_color : source_color = vec4(1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 rgb = c.rgb;
	float light = max(max(rgb.r, rgb.g), rgb.b);
	// Máscaras también en sombra; conservar piel, pelo, gafas y camiseta.
	float warmth = (rgb.g - rgb.b) / max(rgb.r - rgb.b, 0.001);
	float scarf = smoothstep(0.44, 0.55, warmth)
		* (1.0 - smoothstep(0.22, 0.42, rgb.b / max(rgb.g, 0.001)))
		* step(rgb.g, rgb.r) * step(0.12, rgb.r);
	float vest = step(rgb.r * 1.12, rgb.g) * step(rgb.r * 1.10, rgb.b)
		* step(rgb.b * 0.98, rgb.g) * step(0.10, rgb.g);
	float shorts = step(rgb.g * 1.10, rgb.b) * step(rgb.r * 1.25, rgb.b);
	if (outfit > 0) {
		rgb = mix(rgb, scarf_color.rgb * (0.40 + light * 0.64), scarf * 0.98);
	}
	if (outfit >= 2) {
		float weave = 0.95 + 0.05 * sin((UV.x + UV.y) * 1100.0);
		rgb = mix(rgb, vest_color.rgb * (0.38 + light * 0.82) * weave, vest * 0.98);
	}
	if (outfit >= 3) {
		rgb = mix(rgb, pants_color.rgb * (0.38 + light * 0.72), shorts * 0.97);
	}
	// Estampado de lunares en las prendas existentes, sin dibujar sobre piel o gafas.
	// Coordenadas de textura en píxeles: el patrón mantiene escala entre poses.
	if (outfit >= 5) {
		vec2 texel = UV / TEXTURE_PIXEL_SIZE;
		vec2 tile = fract((texel + vec2(8.0, 6.0)) / 31.0);
		float radius = length(tile - vec2(0.5));
		float spots = 1.0 - smoothstep(0.255, 0.315, radius);
		float fabric = clamp(max(scarf, max(vest, shorts)), 0.0, 1.0);
		if (outfit == 6) {
			float embroidery = (1.0 - smoothstep(0.31, 0.385, radius)) - spots;
			rgb = mix(rgb, vec3(0.98, 0.69, 0.32) * (0.45 + light * 0.7),
				clamp(embroidery, 0.0, 1.0) * fabric * 0.85);
		}
		rgb = mix(rgb, vec3(0.045, 0.047, 0.10) * (0.5 + light * 0.52),
			spots * fabric * 0.97);
	}
	float rim = smoothstep(0.35, 0.80, light) * (1.0 - smoothstep(0.37, 0.80, c.a));
	rgb += rim * vec3(0.066, 0.047, 0.024);
	// Un píxel de pantalla sobre el borde interior, incluso en poses reflejadas.
	vec2 key_step = dFdx(UV) * 0.85 + dFdy(UV) * 1.15;
	float key_edge = max(0.0, c.a - texture(TEXTURE, UV - key_step).a);
	float fill_edge = max(0.0, c.a - texture(TEXTURE, UV + key_step).a);
	rgb = mix(rgb, vec3(1.0, 0.86, 0.58), key_edge * 0.32);
	rgb = mix(rgb, vec3(0.18, 0.16, 0.32), fill_edge * 0.25);
	COLOR = vec4(rgb * (use_raster_light ? raster_light : vec3(1.0)), smoothstep(0.13, 0.40, c.a));
}


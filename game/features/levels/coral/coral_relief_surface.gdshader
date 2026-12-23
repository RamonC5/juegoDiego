shader_type canvas_item;
// Textura original del juego recortada en el polígono físico. Coordenadas
// mundiales en piedra/arena, grano local en madera inclinada. No hay UV
// normalizada al tamaño del obstáculo, ni estiramiento de un sprite.
uniform sampler2D face_texture : source_color, filter_linear;
uniform vec2 atlas_size = vec2(1024.0, 310.0);
uniform vec4 crop_px = vec4(150.0, 75.0, 725.0, 150.0);
uniform int material_kind = 0; // 0 piedra, 1 coral, 2 madera, 3 arena
uniform int chapter = 1;
// Sólo montículos secos V9. El estrato en el extremo se muestrea con
// las mismas coordenadas que el banco de arena plano contiguo.
uniform bool dry_bank_join = false;
uniform bool dry_bank_cap = false;
uniform vec2 dry_bank_bounds = vec2(0.0);
uniform sampler2D bank_sediment : source_color, filter_linear;
varying vec2 world_point;
varying vec2 grain_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	grain_point = UV;
}

vec3 painted_face(vec2 p) {
	// Espejo de la propia muestra, con margen de filtrado. La densidad
	// conserva exactamente un texel por unidad física en ambos ejes.
	vec2 period = crop_px.zw - 2.0;
	vec2 tile = 1.0 - abs(mod(p / period, 2.0) - 1.0);
	vec2 sample_px = crop_px.xy + 1.0 + period * tile;
	return texture(face_texture, sample_px / atlas_size).rgb;
}

vec2 cell_offset(vec2 c) {
	// Desfase constante por región, no por fotograma. Los bordes de
	// varias piezas de la misma roca comparten esta misma fase mundial.
	return fract(sin(vec2(dot(c, vec2(113.3, 277.7)), dot(c, vec2(271.9, 183.7)))) * 43758.5453) * crop_px.zw * 2.0;
}

vec3 region_face(vec2 p, vec2 cell) {
	return painted_face(p + cell_offset(cell));
}

vec3 varied_face(vec2 p) {
	vec2 region_size = vec2(430.0, 130.0);
	if (material_kind == 1) {
		region_size = vec2(210.0, 83.0);
	} else if (material_kind == 2) {
		region_size = vec2(255.0, 112.0);
	} else if (material_kind == 3) {
		region_size = vec2(590.0, 310.0);
	}
	vec2 region = p / region_size;
	vec2 cell = floor(region);
	vec2 fade = smoothstep(vec2(0.25), vec2(0.75), fract(region));
	if (fade.y >= 1.0) {
		cell.y += 1.0;
		fade.y = 0.0;
	}
	// Una sola muestra en el centro de la región; dos o cuatro sólo
	// en las juntas suaves. Desaparece la línea horizontal especular
	// de las conchas y las dunas, sin estirar los texeles originales.
	vec3 first;
	if (fade.x >= 1.0) {
		first = region_face(p, cell + vec2(1.0,0.0));
	} else {
		first = region_face(p, cell);
		if (fade.x > 0.0) {
			first = mix(first, region_face(p, cell + vec2(1.0,0.0)), fade.x);
		}
	}
	if (fade.y <= 0.0) {
		return first;
	}
	vec3 second;
	if (fade.x >= 1.0) {
		second = region_face(p, cell + vec2(1.0,1.0));
	} else {
		second = region_face(p, cell + vec2(0.0,1.0));
		if (fade.x > 0.0) {
			second = mix(second, region_face(p, cell + vec2(1.0,1.0)), fade.x);
		}
	}
	return mix(first, second, fade.y);
}

void fragment() {
	vec2 p = material_kind == 2 ? grain_point : world_point;
	vec3 face = varied_face(p);
	float depth = max(0.0, world_point.y - 618.0);
	float wet = smoothstep(0.0, 100.0, depth);
	float deep = smoothstep(125.0, 880.0, depth);
	vec3 wet_tint = vec3(0.77, 0.98, 1.02);
	if (material_kind == 2) {
		// Madera real, húmeda: conserva los tablones cálidos, no parece
		// roca coloreada. Las juntas de grano siguen el eje de la tabla.
		wet_tint = vec3(0.68, 0.92, 0.97);
		face *= vec3(0.91, 0.92, 0.87);
	} else if (material_kind == 3) {
		wet_tint = vec3(0.68, 0.94, 1.05);
	} else if (material_kind == 1) {
		wet_tint = vec3(0.84, 0.98, 1.02);
	}
	vec3 color = mix(face, face * wet_tint + vec3(0.012, 0.026, 0.028), wet);
	// En cada aventura varía el ambiente submarino: agua clara, pecio
	// verdoso y cañón profundo. Ni el patrón ni los bordes se mueven.
	vec3 haze = chapter == 3 ? vec3(0.72, 0.86, 0.97) : (chapter == 2 ? vec3(0.76, 0.91, 0.92) : vec3(0.85, 0.96, 0.97));
	color *= mix(vec3(1.0), haze, deep);
	float glint = sin(world_point.x * 0.033 + sin(world_point.y * 0.022) * 1.8) * cos(world_point.x * 0.051 + world_point.y * 0.018);
	color += vec3(0.025, 0.039, 0.035) * smoothstep(0.66, 0.96, glint) * wet * (1.0 - deep);
	float opacity = 1.0;
	if (dry_bank_join) {
		float margin = min(world_point.x - dry_bank_bounds.x, dry_bank_bounds.y - world_point.x);
		// Irregularidad de veta en el contacto, no una columna recta ni
		// una máscara que cambie el borde físico. En el extremo, cero.
		float wiggle = (10.0 * sin(world_point.y * 0.051) + 6.0 * sin(world_point.y * 0.117 + world_point.x * 0.018)) * smoothstep(0.0, 30.0, margin);
		float material_mix = smoothstep(0.0, 100.0, margin + wiggle);
		if (dry_bank_cap) {
			// Los tablones se integran gradualmente con la misma
			// fundación; el apoyo sólido no pierde ni gana volumen.
			opacity = material_mix;
		} else {
			float sand_u = 1.0 - abs(mod(world_point.x / 1040.0, 2.0) - 1.0);
			float sand_depth = max(0.0, world_point.y - 600.0);
			float pattern = 1.0 - abs(mod((sand_depth - 410.0) / 370.0, 2.0) - 1.0);
			float sand_v = sand_depth <= 410.0 ? sand_depth / 490.0 : mix(0.55, 410.0 / 490.0, 1.0 - pattern);
			vec3 bank = texture(bank_sediment, vec2(sand_u, clamp(sand_v, 0.002, 0.998))).rgb;
			color = mix(bank, color, material_mix);
		}
	}
	COLOR = vec4(color, opacity) * COLOR;
}

// Dos máscaras cromáticas suaves por material, elegidas por especie.
// Conserva estructura de valor de la ilustración, alfa y blancos de ojos.
uniform bool palette_enabled = false;
uniform vec4 palette_source_0 = vec4(0.0);
uniform vec4 palette_target_0 = vec4(0.0, 1.0, 1.0, 0.0);
uniform vec4 palette_source_1 = vec4(0.0);
uniform vec4 palette_target_1 = vec4(0.0, 1.0, 1.0, 0.0);
uniform vec2 palette_edge = vec2(0.0);

vec3 palette_hsv(vec3 rgb) {
	vec4 k = vec4(0., -1./3., 2./3., -1.);
	vec4 p = mix(vec4(rgb.bg, k.wz), vec4(rgb.gb, k.xy), step(rgb.b, rgb.g));
	vec4 q = mix(vec4(p.xyw, rgb.r), vec4(rgb.r, p.yzx), step(p.x, rgb.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w-q.y)/(6.*d + .00001)), d/(q.x + .00001), q.x);
}
vec3 palette_rgb(vec3 hsv) {
	vec3 p = abs(fract(hsv.xxx + vec3(0., 2./3., 1./3.))*6.-3.);
	return hsv.z * mix(vec3(1.), clamp(p-1., 0., 1.), hsv.y);
}
float palette_mask(vec3 hsv, vec4 source) {
	float difference = abs(fract(hsv.x-source.x+.5)-.5);
	float weight = 1.0-smoothstep(source.y*.48, max(source.y,.001), difference);
	if (source.x < 0.) {
		weight = 1.0-smoothstep(source.z*.55, source.z, hsv.y);
	} else {
		weight *= smoothstep(source.z*.45, source.z, hsv.y);
	}
	if (source.w > 0.) weight *= smoothstep(source.w-.10, source.w+.10, hsv.z);
	if (source.w < 0.) weight *= 1.-smoothstep(-source.w-.10, -source.w+.10, hsv.z);
	return weight * smoothstep(.075, .23, hsv.z);
}
vec3 palette_apply_band(vec3 current, vec3 original, vec4 source, vec4 target) {
	float weight = palette_mask(original, source)*target.w;
	// Mantener variación de tono propia y reflejos, no sustituir por
	// un color sólido. El valor se modela con una curva que conserva
	// el blanco y el negro; contraste de detalle dentro del material.
	float hue_offset = fract(original.x-source.x+.5)-.5;
	float hue = fract(target.x + (source.x < 0. ? 0. : hue_offset*.28));
	float saturation = clamp(original.y * target.y, 0., .96);
	if (source.x < 0.) saturation = max(saturation, target.y*(.94-.46*original.z));
	float value = pow(max(original.z,.00001), 1./target.z);
	vec3 recolor = palette_rgb(vec3(hue,saturation,value));
	return mix(current, recolor, weight);
}
vec3 palette_body(vec3 rgb) {
	if (!palette_enabled) return rgb;
	vec3 hsv = palette_hsv(rgb);
	vec3 a = palette_apply_band(rgb, hsv, palette_source_0, palette_target_0);
	return palette_apply_band(a, hsv, palette_source_1, palette_target_1);
}

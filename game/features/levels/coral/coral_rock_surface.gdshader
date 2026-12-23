shader_type canvas_item;
// El contorno lo proporciona la pieza física, no esta textura. Se repite
// el interior opaco de la roca pintada sin ampliar ni deformar el atlas.
uniform sampler2D reef_rock : source_color, filter_linear;
uniform sampler2D sediment : source_color, filter_linear;
varying vec2 world_point;
varying vec2 local_point;
uniform float face_depth = 120.0;
uniform bool recessed = false;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	local_point = VERTEX;
}

// Mezcla secciones opacas distintas del mismo peñasco, con juntas anchas
// y desfase independiente por celda. La escala de la veta siempre es 1:1.
vec2 hash2(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

vec3 rock_sample(vec2 cell, vec2 p) {
	vec2 random = hash2(cell);
	vec2 phase = p / vec2(725.0, 150.0) + random * 2.0;
	vec2 uv = 1.0 - abs(mod(phase, 2.0) - 1.0);
	return texture(reef_rock, mix(vec2(150.0, 75.0), vec2(875.0, 225.0), uv) / vec2(1024.0, 310.0)).rgb;
}

void fragment() {
	vec2 tile = world_point / vec2(445.0, 170.0);
	vec2 c = floor(tile);
	vec2 mix_uv = smoothstep(vec2(0.25), vec2(0.75), fract(tile));
	vec3 face = mix(mix(rock_sample(c, world_point), rock_sample(c + vec2(1.0,0.0), world_point), mix_uv.x),
		mix(rock_sample(c + vec2(0.0,1.0), world_point), rock_sample(c + vec2(1.0), world_point), mix_uv.x), mix_uv.y);
	float depth = clamp(local_point.y / max(face_depth, 1.0), 0.0, 1.0);
	float top_light = recessed ? 0.80 : mix(1.13, 0.73, smoothstep(0.0, 1.0, depth));
	vec3 stone = face * vec3(1.03, 1.07, 0.98);
	// La arenisca original de la costa se mezcla en la cara del apoyo,
	// no banda superpuesta: conserva el color de la arena contigua.
	vec2 s = 1.0 - abs(mod(world_point / vec2(1040.0, 498.0), 2.0) - 1.0);
	vec3 sand = texture(sediment, s).rgb;
	float sandstone = recessed ? 0.0 : 0.72 * (1.0 - smoothstep(0.0, 95.0, local_point.y));
	vec3 limestone = mix(stone, sand, sandstone);
	if (recessed) {
		limestone = mix(face, vec3(dot(face, vec3(0.299,0.587,0.114))), 0.48) * vec3(0.76, 1.04, 1.18);
	}
	COLOR = vec4(limestone * COLOR.rgb * top_light, COLOR.a);
}

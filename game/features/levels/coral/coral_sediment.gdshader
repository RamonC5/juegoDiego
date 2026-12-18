shader_type canvas_item;

// The level's authored seabed often lies on the same map height as dry sand.
// Carry the light of the continuous underwater scene over that terrain,
// rather than letting it turn dry orange when the beach backs onto a reef.
uniform int span_count = 0;
uniform vec2 sea_spans[12];
varying float level_x;

void vertex() {
	level_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	float underwater = 0.0;
	for (int index = 0; index < span_count; index++) {
		float from_shore = min(level_x - sea_spans[index].x, sea_spans[index].y - level_x);
		underwater = max(underwater, smoothstep(122.0, 420.0, from_shore));
	}
	vec3 original = COLOR.rgb;
	float shimmer = clamp(dot(original, vec3(0.30, 0.53, 0.17)), 0.0, 1.0);
	vec3 reef_sand = original * vec3(0.45, 0.76, 0.90) + shimmer * vec3(0.015, 0.074, 0.11);
	COLOR.rgb = mix(original, reef_sand, underwater);
}

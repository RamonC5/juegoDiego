shader_type canvas_item;

uniform sampler2D sediment : source_color, filter_linear;
uniform int span_count = 0;
uniform vec2 sea_spans[12];
uniform bool slope_mesh = false;
varying vec2 world_point;
varying float local_depth;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	local_depth = VERTEX.y;
}

void fragment() {
	// Keep the same world-space texels at the join from a flat bank to its
	// physical slope. Mirror each width so the texel at either seam matches.
	float u = 1.0 - abs(mod(world_point.x / 1040.0, 2.0) - 1.0);
	float depth = max(0.0, slope_mesh ? UV.y * 560.0 : local_depth);
	// Continúa los estratos profundos en vez de estirar el último texel.
	float deep_pattern = 1.0 - abs(mod((depth - 410.0) / 370.0, 2.0) - 1.0);
	float base_v = depth <= 410.0 ? depth / 490.0 : mix(0.55, 410.0 / 490.0, 1.0 - deep_pattern);
	float v = clamp(base_v, 0.002, 0.998);
	vec3 sand = texture(sediment, vec2(u, v)).rgb;
	float wet_x = 0.0;
	for (int index = 0; index < span_count; index++) {
		float margin = min(world_point.x - sea_spans[index].x, sea_spans[index].y - world_point.x);
		wet_x = max(wet_x, smoothstep(25.0, 136.0, margin));
	}
	float wet = wet_x * smoothstep(616.0, 686.0, world_point.y);
	float falloff = mix(1.0, 0.76, smoothstep(850.0, 1560.0, world_point.y) * wet);
	vec3 cool = (sand * vec3(0.64, 0.92, 0.98) + vec3(0.012, 0.052, 0.057)) * falloff;
	float reflected_light = sin(world_point.x * 0.045 + sin(world_point.y * 0.026) * 2.8);
	reflected_light *= cos(world_point.x * 0.081 + world_point.y * 0.023);
	float caustic = smoothstep(0.56, 1.0, reflected_light)
		* (1.0 - smoothstep(800.0, 1370.0, world_point.y)) * wet;
	vec3 surface = mix(sand, cool, wet) + caustic * vec3(0.025, 0.051, 0.052);
	COLOR = vec4(surface, COLOR.a);
}

shader_type canvas_item;

uniform int layer = 0;
uniform vec2 left_step;
uniform vec2 right_step;
uniform float run_swing;
uniform float bounce;
uniform float belly;
uniform float jaw;
uniform vec2 crouch;
varying vec4 tint;

vec2 joint(vec2 px, vec2 pivot, float angle, float weight) {
	float s = sin(angle);
	float c = cos(angle);
	vec2 r = px - pivot;
	return (vec2(c*r.x-s*r.y, s*r.x+c*r.y)-r) * weight;
}

void vertex() {
	tint = COLOR;
	vec2 at = UV;
	vec2 px = VERTEX + vec2(555.0, 1258.0);
	if (layer != 0) {
		vec2 step = layer == 1 ? left_step : right_step;
		float weight = smoothstep(0.642, 0.88, at.y);
		VERTEX += step * weight;
	} else {
		float near_arm = (1.0-smoothstep(0.21, 0.32, at.x))
			* smoothstep(0.326, 0.56, at.y) * (1.0-smoothstep(0.61, 0.644, at.y));
		float far_arm = smoothstep(0.66, 0.81, at.x)
			* smoothstep(0.36, 0.42, at.y) * (1.0-smoothstep(0.53, 0.59, at.y));
		VERTEX += joint(px, vec2(385.0, 462.0), -run_swing, near_arm);
		VERTEX += joint(px, vec2(795.0, 611.0), run_swing * 0.72, far_arm);
		VERTEX.y += bounce * (1.0-smoothstep(0.55,0.64,at.y));
		vec2 gut = (at - vec2(0.50, 0.514)) / vec2(0.205, 0.115);
		float soft_gut = 1.0-smoothstep(0.27, 1.19, length(gut));
		VERTEX += vec2(930.0 * gut.x + 82.0, 170.0 * (0.50+gut.y)) * soft_gut * belly;
		vec2 chin = (at - vec2(0.68, 0.251)) / vec2(0.10, 0.057);
		VERTEX.y += jaw * 40.0 * (1.0-smoothstep(0.13, 1.01, length(chin)));
	}
	// Baja la cabeza y el respaldo, y flexiona las rodillas por encima
	// de las botas. Los pies y las uniones entre capas quedan en su sitio.
	float fold = 1.0 - smoothstep(0.30, 0.88, at.y);
	VERTEX += crouch * fold;
	VERTEX.x += crouch.y * 0.19 * smoothstep(0.56, 0.72, at.y) * (1.0-smoothstep(0.73, 0.88, at.y));
}

void fragment() {
	float divider = mix(0.416, 0.412, smoothstep(0.64, 0.8, UV.y));
	if ((layer == 0 && UV.y >= 0.642)
		|| (layer != 0 && UV.y < 0.642)
		|| (layer == 1 && UV.x >= divider) || (layer == 2 && UV.x < divider)) {
		discard;
	}
	vec4 rgba = texture(TEXTURE, UV);
	rgba.a = smoothstep(0.07, 0.45, rgba.a);
	COLOR = rgba * tint;
}

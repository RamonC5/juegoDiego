shader_type canvas_item;

uniform int layer;
uniform vec2 step_a;
uniform vec2 step_b;
uniform float arm_swing;
uniform float body_drop;
varying vec4 actor_tint;

void vertex() {
	actor_tint = COLOR;
	vec2 at = VERTEX + vec2(128.0, 241.0);
	if (layer != 0) {
		// Capas disjuntas: un pie puede pasar delante del otro sin plegar la malla.
		VERTEX += (layer == 1 ? step_a : step_b) * smoothstep(207.0, 224.0, at.y);
	} else {
		VERTEX.y += body_drop * smoothstep(67.0, 129.0, at.y) * (1.0 - smoothstep(165.0, 204.0, at.y));
		float arm_height = smoothstep(103.0, 168.0, at.y) * (1.0 - smoothstep(175.0, 190.0, at.y));
		float arms = (1.0 - smoothstep(103.0, 119.0, at.x)) - smoothstep(154.0, 170.0, at.x);
		VERTEX.x += arm_swing * arms * arm_height;
	}
}

void fragment() {
	vec2 at = UV * 512.0;
	float divider = mix(130.0, 146.0, smoothstep(219.0, 235.0, at.y));
	if ((layer == 0 && at.y >= 207.0) || (layer != 0 && at.y < 207.0)
		|| (layer == 1 && at.x >= divider) || (layer == 2 && at.x < divider)) {
		discard;
	}
	vec2 safe_uv = clamp(UV, TEXTURE_PIXEL_SIZE * 0.5, vec2(0.5) - TEXTURE_PIXEL_SIZE * 0.5);
	vec4 pose = texture(TEXTURE, safe_uv);
	// Un píxel de pantalla sobre el borde interior, incluso en poses reflejadas.
	vec2 key_step = dFdx(safe_uv) * 0.85 + dFdy(safe_uv) * 1.15;
	float key_edge = max(0.0, pose.a - texture(TEXTURE, safe_uv - key_step).a);
	float fill_edge = max(0.0, pose.a - texture(TEXTURE, safe_uv + key_step).a);
	pose.rgb = mix(pose.rgb, vec3(1.0, 0.86, 0.58), key_edge * 0.32);
	pose.rgb = mix(pose.rgb, vec3(0.18, 0.16, 0.32), fill_edge * 0.25);
	COLOR = pose * actor_tint;
}

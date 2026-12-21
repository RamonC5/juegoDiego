shader_type canvas_item;

uniform float clock = 0.0;
uniform float charge = 0.0;
uniform float focus = 0.0;
uniform float reflection = 0.0;
uniform float flash = 0.0;

void fragment() {
	// UV del primer cuadrante de una cuadrícula 4 × 4.
	vec2 p = UV * 4.0 - vec2(0.5);
	float glass = 1.0 - smoothstep(0.205, 0.244, length(p));
	float ripple = sin(p.y * 28.0 + clock * 3.0) * (0.003 + flash * 0.009);
	vec4 lens = texture(TEXTURE, UV + vec2(glass * (ripple + reflection * 0.025) * 0.25, 0.0));
	float streak = abs(p.x + p.y * 0.52 - reflection * 0.12 - 0.42 * sin(clock * 1.65));
	float spec = 1.0 - smoothstep(0.0, 0.058, streak);
	lens.rgb *= mix(vec3(0.57, 0.59, 0.68), vec3(1.0), max(focus, charge));
	lens.rgb = mix(lens.rgb, vec3(1.0, 0.83, 0.30), glass * charge * 0.78);
	lens.rgb += vec3(0.78, 0.95, 1.0) * spec * glass * focus * 0.53;
	lens.rgb += vec3(1.0, 0.78, 0.41) * flash * 0.44;
	lens.a *= 1.0 - glass * 0.15;
	COLOR = lens;
}

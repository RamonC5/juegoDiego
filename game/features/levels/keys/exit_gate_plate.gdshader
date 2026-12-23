shader_type canvas_item;
render_mode unshaded;
uniform vec2 origin;
uniform vec2 cell;
uniform vec4 edge_color : source_color = vec4(0.70, 0.50, 0.24, 1.0);
void fragment() {
	vec2 p = (UV - origin) / cell;
	vec2 q = abs(p - vec2(0.5));
	float edge = max(q.x + q.y * 0.49 - 0.65, max(q.x - 0.48, q.y - 0.47));
	float a = 1.0 - smoothstep(-0.02, 0.009, edge);
	float rim = smoothstep(-0.05, -0.002, edge);
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, edge_color.rgb, rim * 0.76);
	c.a *= a;
	COLOR = c;
}

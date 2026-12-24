shader_type canvas_item;
render_mode unshaded;

// Sólo composición del brazo contrario. El terreno y los sensores siguen
// en el mundo físico; este recorte no es ni crea una plataforma.
uniform sampler2D raster : source_color, filter_linear;
uniform vec4 crop = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 period = vec2(430.0, 260.0);
uniform vec4 material_tint : source_color = vec4(0.52,0.54,0.50,1.0);
uniform float lip_y = 0.0;
uniform float hide_direction = 1.0;
uniform vec2 extent = vec2(0.0, 1.0);
uniform float strength = 0.0;
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = world_position;
	// Un borde erosionado y amplio; las vetas se continúan por reflexión
	// de celdas del atlas, sin estirar la textura hasta todo el corredor.
	float ripple = sin(p.x*0.018)*10.0 + sin(p.x*0.043+2.1)*6.0;
	float depth = hide_direction*(p.y-lip_y) + ripple;
	float opening = smoothstep(extent.x, extent.x+145.0, p.x) *
		(1.0-smoothstep(extent.y-145.0, extent.y, p.x));
	vec2 tile = p / period;
	vec2 mirrored = 1.0 - abs(mod(tile,2.0)-1.0);
	vec3 paint = texture(raster,crop.xy+mirrored*crop.zw).rgb;
	float depth_shade = mix(1.10,0.68,smoothstep(0.0,310.0,depth));
	// La misma forma, incluso en gris y movimiento reducido.
	float opacity = strength * opening * smoothstep(0.0,24.0,depth);
	COLOR = vec4(paint * material_tint.rgb * depth_shade, opacity);
}

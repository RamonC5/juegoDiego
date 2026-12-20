shader_type canvas_item;
render_mode unshaded;

// Recorte suave del alfa residual, conservando la opacidad del HUD y la puerta.
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec2 bevel = dFdx(UV) + dFdy(UV);
	float sun = max(0.0, pixel.a - texture(TEXTURE, UV - bevel).a);
	float underside = max(0.0, pixel.a - texture(TEXTURE, UV + bevel).a);
	pixel.rgb = mix(pixel.rgb, vec3(1.0, 0.95, 0.68), sun * 0.60);
	pixel.rgb = mix(pixel.rgb, vec3(0.14, 0.07, 0.25), underside * 0.55);
	pixel.a = smoothstep(0.35, 0.60, pixel.a);
	COLOR = pixel * sprite_tint;
}

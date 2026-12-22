shader_type canvas_item;
render_mode unshaded;

// Los trozos usan las UV del disco, incluyendo los bordes de musgo.
// COLOR en fragment ya lleva textura: conservar separadamente el tinte
// del CanvasItem para aplicar alfa real al animar la salida del fragmento.
varying vec4 shard_tint;

void vertex() {
	shard_tint = COLOR;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	paint.a = smoothstep(0.13, 0.40, paint.a);
	COLOR = vec4(paint.rgb * shard_tint.rgb, paint.a * shard_tint.a);
}

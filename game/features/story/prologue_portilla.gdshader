shader_type canvas_item;
// Durante el giro se pinta solo el cuerpo original. La hoja ilustrada
// ocupa su propia capa y pivota sobre el remache real del atlas abierto.
void fragment() {
	vec4 art = texture(TEXTURE,UV);
	vec2 p = UV*256.0;
	float visible_body = 1.0-step(154.0,p.x)*step(90.0,p.y)*(1.0-step(149.0,p.y));
	COLOR = vec4(art.rgb,art.a*visible_body);
}

extends RefCounted
## Exclusivamente las rampas del mirador. El cuerpo entrega SU perfil: no se
## rellena el espacio bajo una pasarela que realmente se puede atravesar.
const WALKWAY: Texture2D = preload("res://game/assets/textures/environments/islas_del_cielo/pasarela_observatorio_v003.webp")
const LIMESTONE: Texture2D = preload("res://game/assets/textures/environments/islas_del_cielo/celeste_chapter_2_v001.webp")


static func paint(canvas: Node2D, profile: PackedVector2Array, elevated: bool) -> void:
	if profile.size() != 4:
		return
	var start := profile[0]
	var end := profile[1]
	var tangent := (end - start).normalized()
	var normal := Vector2(-tangent.y, tangent.x)
	var depth := 0.0
	for vertex in profile:
		depth = maxf(depth, (vertex - start).dot(normal))
	if depth < 0.1:
		return
	if elevated:
		_hanging_cable(canvas, start, end)
	var tex := WALKWAY if elevated else LIMESTONE
	# La escala es igual en ambos ejes: el listón gira y se repite por su
	# longitud real; la caliza maciza se recorta sin estirar la hierba.
	var scale := depth / float(tex.get_height() - 2)
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	for vertex in profile:
		var delta := vertex - start
		var level := clampf(delta.dot(normal) / depth, 0.0, 1.0)
		uv.append(Vector2(delta.dot(tangent) / scale + 1.0, 1 + level * (tex.get_height() - 2)) / tex.get_size())
		colors.append(Color.WHITE if elevated else Color.WHITE.lerp(Color("8a85a9"), 0.34 * level))
	canvas.draw_polygon(profile, colors, uv, tex)
	if not elevated:
		canvas.draw_line(start + normal * 0.7, end + normal * 0.7, Color("94a085"), 1.3, true)


static func _hanging_cable(canvas: Node2D, start: Vector2, end: Vector2) -> void:
	var cable := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		var at := start.lerp(end,u) + Vector2(0, 11.0)
		var sag := 4.0 * u * (1.0 - u) * 29.0
		var point := at + Vector2(0, sag)
		cable.append(point)
		if i in [3,6,9,12,15]:
			canvas.draw_line(at, point, Color("51495e"), 1.8, true)
	canvas.draw_polyline(cable, Color("3b4754"), 3.2, true)
	canvas.draw_polyline(cable, Color("c4a688"), 1.15, true)

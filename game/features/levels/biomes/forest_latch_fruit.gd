extends Node2D
## Fruto mostrado como contrapeso de la rama; no es coleccionable ni diana.
## Solo recibe el contacto corto de Ramón, nunca un golpe arrojado.

signal plucked

var active := true


func receive_tongue_hit(contact: Vector2) -> void:
	if not active or not contact.is_finite() or global_position.distance_squared_to(contact) > 18.0 * 18.0:
		return
	active = false
	queue_redraw()
	plucked.emit()


func reset_fruit() -> void:
	active = true
	queue_redraw()


func _draw() -> void:
	draw_polyline(PackedVector2Array([Vector2(7, -15), Vector2(15, -48), Vector2(55, -66),
		Vector2(111, -54), Vector2(177, -33)]), Color("4a4931"), 8.0, true)
	draw_polyline(PackedVector2Array([Vector2(7, -15), Vector2(15, -48), Vector2(55, -67),
		Vector2(111, -55), Vector2(177, -34)]), Color("b49762"), 3.0, true)
	if not active:
		draw_line(Vector2(7, -15), Vector2(15, -48), Color("879855"), 3.5, true)
		return
	# Corteza a contraluz, hoja y dos tonos cálidos para conservar silueta
	# legible contra el follaje y distinguirlo de los premios del suelo.
	draw_colored_polygon(PackedVector2Array([Vector2(7,-14), Vector2(25,-25), Vector2(34,-17),
		Vector2(23,-10)]), Color("9bb875"))
	draw_circle(Vector2(3, 3), 24, Color("3d2c22"), true, -1.0, true)
	draw_circle(Vector2(3, 1), 21, Color("a45136"), true, -1.0, true)
	draw_circle(Vector2(-2, -4), 16, Color("df8953"), true, -1.0, true)
	draw_arc(Vector2(-3, -3), 15, 3.27, 4.65, 12, Color("f6c37c"), 2.7, true)

extends Node2D
## Fruto mostrado como contrapeso de la rama; no es coleccionable ni diana.
## Solo recibe el contacto corto de Ramón, nunca un golpe arrojado.

signal plucked

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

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
	ART.prop(self, ART.FRUIT, Vector2(0, -5), 56)

extends Node2D
## Fruto mostrado como contrapeso de la rama; no es coleccionable ni diana.
## Solo recibe el contacto corto de Ramón, nunca un golpe arrojado.

signal plucked

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")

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
	var branch_tie := Vector2(24, -98)
	FINISH.woven_tether(self, branch_tie, Vector2(57, -61),
		Vector2(7, -13) if active else Vector2(31, -48), 19, Color("e4c28e"))
	FINISH.stamp(self, FINISH.KNOT, branch_tie - Vector2(17, 18), 35, Color("e2d5a5"))
	if active:
		ART.prop(self, ART.FRUIT, Vector2(0, -5), 56)

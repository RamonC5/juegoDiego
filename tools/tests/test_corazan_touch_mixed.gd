extends "res://tools/tests/test_corazan_infantil_v2.gd"
## V2: el mismo puntero se convierte de movimiento en nado, el segundo
## ataca sin soltar el primero. Aventura 2 usa disposición zurda real.
func _run() -> void:
	thumbs = true
	await super._run()

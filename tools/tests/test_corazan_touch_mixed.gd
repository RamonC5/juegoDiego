extends "res://tools/tests/test_corazan_infantil_v2.gd"
## V3: el primer pulgar desplaza a Diego por tierra, el segundo salta sobre
## la perla sin soltar el primero. Aventura 2 usa disposición zurda real.
func _run() -> void:
	thumbs = true
	await super._run()

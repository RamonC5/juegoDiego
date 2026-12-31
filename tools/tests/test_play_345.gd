extends "res://tools/tests/test_infantil_345.gd"
## Entrada histórica de capturas/CI. Las victorias antiguas de un tiro tras un
## puzle se sustituyen por nueve combates completos con los controles de verdad.

func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	await super._run()

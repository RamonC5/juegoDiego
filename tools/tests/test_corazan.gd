extends "res://tools/tests/test_corazan_infantil_v2.gd"
## Nombre estable de la Action histórica. La misión de dos bombas, tres
## tomas y tiro seco se sustituyó en V2. La suite juega los tres combates.
func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	if OS.has_environment("CORAZAN_CAPTURE_DIR"):
		capture_dir = OS.get_environment("CORAZAN_CAPTURE_DIR")
	await super._run()

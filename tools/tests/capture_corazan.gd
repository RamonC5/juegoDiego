extends "res://tools/tests/test_corazan_infantil_v2.gd"
## El antiguo punto de entrada de capturas ahora registra estados de las
## tres aventuras jugadas, sin inmortalidad, teletransportes ni bombas.
func _run() -> void:
	capture_dir = OS.get_environment("CORAZAN_CAPTURE_DIR")
	if capture_dir.is_empty(): capture_dir = OS.get_user_data_dir().path_join("corazan-captures")
	await super._run()

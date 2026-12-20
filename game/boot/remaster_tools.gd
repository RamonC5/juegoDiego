extends Node
## Utilidades de la rama de revisión gráfica. No escriben en el perfil.

var _capturing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime"):
		var runtime := Engine.get_singleton("AndroidRuntime")
		var activity: Variant = runtime.call("getActivity")
		if activity != null:
			# Permitir la captura nativa con encendido y volumen abajo.
			activity.runOnUiThread(func() -> void:
				activity.getWindow().clearFlags(0x00002000) # FLAG_SECURE
			)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F12 and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if not _capturing and DisplayServer.get_name() != "headless":
			_capture()


func _capture() -> void:
	_capturing = true
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var folder := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Super Diego")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var filename := "Super-Diego-%s-%d.png" % [stamp, Time.get_ticks_msec()]
	var path := folder.path_join(filename)
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result == OK:
		result = image.save_png(path)
	if result != OK:
		path = ProjectSettings.globalize_path("user://" + filename)
		result = image.save_png(path)
	_capturing = false
	if result != OK:
		OS.alert("No se pudo guardar la captura. Comprueba el espacio disponible.", "Super Diego")
	else:
		print("Captura guardada en ", path)

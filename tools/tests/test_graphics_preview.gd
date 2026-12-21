extends SceneTree
## Ningún desbloqueo temporal debe convertirse en una victoria.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if ProjectSettings.get_setting("application/config/quit_on_go_back", true):
		push_error("Atrás debe dejar que cada pantalla gestione la navegación en Android")
		quit(1)
		return
	var path := "user://preview-spec-%d.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(path)
	for preview: bool in [true, false]:
		ProjectSettings.set_setting("super_diego/preview_routes", preview)
		for index in 8:
			var id := "world_%02d" % (index + 1)
			var menu := ForestAdventureMenu.new()
			menu.world_id = id
			menu.progress = progress
			root.add_child(menu)
			await process_frame
			if menu.level_buttons.size() != 4:
				push_error("Faltan tarjetas en " + id)
				quit(1)
				return
			for i in 4:
				if menu.level_buttons[i].disabled or not "Disponible" in menu.level_buttons[i].accessibility_name:
					push_error("Disponibilidad incorrecta en %s · %d" % [id, i])
					quit(1)
					return
			if not menu.level_buttons[0].has_focus():
				push_error("Foco inicial incorrecto en " + id)
				quit(1)
				return
			menu.queue_free()
			await process_frame
	if not progress.levels.is_empty() or FileAccess.file_exists(path):
		push_error("El mapa ha escrito progreso")
		quit(1)
		return
	print("REVISIÓN · 64 accesos, 16 focos de inicio, sin escritura en el perfil")
	quit()

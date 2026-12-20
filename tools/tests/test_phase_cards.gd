extends SceneTree
## Verifica el selector real, su atlas, los bloqueos y toques sobre las imágenes.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var sample := "user://phase-cards-%d.json" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Este guion comprueba expresamente los bloqueos de la campaña normal.
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	root.content_scale_size = Vector2i(1280, 720)
	var illustrated := {}
	for dimensions in [Vector2i(640, 360), Vector2i(1024, 768)]:
		root.size = dimensions
		await _frames(3)
		var profile := LevelProgress.new(sample)
		for world in range(1, 9):
			var id := "world_%02d" % world
			var scene_path: String = WorldCatalog.scene_for(id, profile)
			_check(not scene_path.is_empty(), "El desbloqueo existente abre " + id)
			if scene_path.is_empty():
				continue
			var menu := (load(scene_path) as PackedScene).instantiate() as ForestAdventureMenu
			menu.progress = profile
			root.add_child(menu)
			current_scene = menu
			await _frames(5)
			var view := menu.get_viewport_rect()
			var catalog := ForestAdventureCatalog.levels_for(id)
			_check(menu.level_buttons.size() == 4 and not menu.status.visible, "Tres aventuras y jefe, sin resumen visible")
			for index in menu.level_buttons.size():
				var button := menu.level_buttons[index]
				var art := button.get_node("ImagenFase") as TextureRect
				var piece := art.texture as AtlasTexture
				illustrated[piece.region] = true
				_check(button.text == catalog[index].name and not button.text.contains("\n")
					and art.visible and art.size.y >= 120 and button.size.y >= 54
					and art.mouse_filter == Control.MOUSE_FILTER_IGNORE and piece.atlas != null
					and view.encloses(button.get_global_rect())
					and button.get_global_rect().encloses(art.get_global_rect()),
					"Una sola imagen y nombre dentro del área de toque: " + catalog[index].id)
				_check(button.disabled == (index != 0)
					and ("Bloqueado" in button.accessibility_name) == (index != 0), "Estado visual accesible sin explicar la misión")
			var folder := OS.get_environment("SUPER_DIEGO_CARD_MENU_CAPTURE")
			if not folder.is_empty() and world in [1, 2, 7]:
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				var path := folder.path_join("%s-%dx%d.png" % [id, dimensions.x, dimensions.y])
				_check(image != null and image.save_png(path) == OK, "Captura de pantalla del selector real.")
			if world in [1, 2]:
				await _tap(menu.level_buttons[1].get_node("ImagenFase"))
				_check(current_scene == menu, "Una imagen bloqueada no abre la ruta.")
				await _tap(menu.level_buttons[0].get_node("ImagenFase"))
				await _frames(10)
				_check(current_scene != menu and current_scene != null
					and current_scene.scene_file_path == catalog[0].scene, "La imagen abre la aventura real.")
			if is_instance_valid(current_scene):
				current_scene.queue_free()
			await _frames(3)
			for index in range(1, 4):
				profile.record_completion("%s_level_%02d" % [id, index], {"seconds": 2})
			profile.record_completion(id + "_boss", {"seconds": 2})
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(sample + suffix)
	_check(illustrated.size() == 32, "El atlas conserva 32 ilustraciones distintas.")
	await CLEANUP.flush(self)
	print("TARJETAS DE FASE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _tap(control: Control) -> void:
	var position := control.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.pressed = down
		root.push_input(event, true)
		await _frames(1)


func _frames(count: int) -> void:
	for frame in count:
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO " + label)

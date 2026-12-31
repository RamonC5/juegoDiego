extends SceneTree
## Verifica el selector real, su atlas, el acceso libre y los toques sobre las imágenes.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var sample := "user://phase-cards-%d.json" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Sin perfil previo ni modo de revisión: todos los destinos deben abrir.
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
			_check(not scene_path.is_empty(), "El mapa abre desde el inicio  " + id)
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
				_check(not button.disabled and "Disponible" in button.accessibility_name
					and not "Rejugar" in button.accessibility_name, "Es accesible sin registrar una victoria")
			var folder := OS.get_environment("SUPER_DIEGO_CARD_MENU_CAPTURE")
			if not folder.is_empty() and world in [1, 2, 7]:
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				var path := folder.path_join("%s-%dx%d.png" % [id, dimensions.x, dimensions.y])
				_check(image != null and image.save_png(path) == OK, "Captura de pantalla del selector real.")
			if world in [1, 2, 8]:
				var chosen := 2 if dimensions.x == 640 else 3
				await _tap(menu.level_buttons[chosen].get_node("ImagenFase"))
				await _frames(10)
				if chosen == 3:
					# La nueva especificación añade la elección pictórica de la dificultad.
					var tier := menu.find_child("GuardianTier1", true, false) as Button
					_check(is_instance_valid(tier) and tier.visible, "Elegir intensidad antes del guardián")
					if is_instance_valid(tier):
						await _tap(tier)
						await _frames(10)
				_check(current_scene != menu and current_scene != null
					and current_scene.scene_file_path == catalog[chosen].scene, "La imagen abre la tercera fase o el jefe sin prerrequisitos.")
			if is_instance_valid(current_scene):
				current_scene.queue_free()
			await _frames(3)
		_check(profile.levels.is_empty() and not FileAccess.file_exists(sample), "Entrar no modifica el progreso.")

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

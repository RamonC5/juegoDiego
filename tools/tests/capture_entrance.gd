extends SceneTree
## Capturas Compatibility de las escenas nuevas con el arte final del repositorio.

const DIRECTORY := "res://art/entrance/previews"
var entrance: Control


func _initialize() -> void:
	_capture.call_deferred()


func frames(count: int = 4) -> void:
	for index in count:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


func save(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var error: Error = root.get_texture().get_image().save_png(DIRECTORY + "/" + name + ".png")
	if error != OK:
		push_error("No se pudo capturar " + name)
		quit(1)
	print("CAPTURA ", name, " ", root.size)


func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	entrance = load("res://game/boot/entrance.tscn").instantiate()
	root.add_child(entrance)
	entrance.show_map()
	await frames(8)
	save("map_preview")
	# Perfil efímero independiente, sin conceder una victoria al jugador.
	var sample := LevelProgress.new("user://muestra-%d.json" % Time.get_ticks_usec())
	sample.levels = {"world_01_level_01": {"completed": true, "secret_discovered": true},
		"world_01_level_02": {"completed": true}, "world_01_level_03": {"completed": true},
		"world_01_boss": {"completed": true}, "world_02_level_02": {"completed": true}}
	var map := AdventureWorldMap.new()
	map.progress = sample
	map.position = entrance.world_map.position
	map.size = entrance.world_map.size
	entrance.world_map.hide()
	entrance.add_child(map)
	map.world_buttons[1].grab_focus()
	await frames()
	save("map_progress")
	var selector := ForestAdventureMenu.new()
	selector.progress = sample
	root.add_child(selector)
	await frames(6)
	save("selector_progress")
	selector.queue_free()
	entrance.queue_free()
	await frames()
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	entrance = load("res://game/boot/entrance.tscn").instantiate()
	root.add_child(entrance)
	entrance.settings.menu_reduced_motion = false
	entrance._apply_motion()
	await frames(8)
	entrance.set_process(false)
	entrance._cover.hide()
	entrance.intro.show() # captura editorial del avance histórico, no de la portada V1
	entrance.intro.set_process(false)
	entrance.intro.set_reduced_motion(false)
	entrance._hero_title.set_process(false)
	entrance._hero_title.clock = 1.0
	entrance._hero_title.queue_redraw()
	for index in WorldCatalog.WORLDS.size():
		entrance.intro.clock = index * AdventureIntro.BEAT_SECONDS + 0.8
		entrance.intro._process(0)
		await frames()
		save("intro_world_%02d" % (index + 1))
	# Fotogramas consecutivos para revisar miembros, impulso, apoyo y balanceo.
	for world in [0, 1, 4, 5, 6]:
		for frame in range(20):
			entrance.intro.clock = world * AdventureIntro.BEAT_SECONDS + 0.16 + frame * 0.18
			entrance.intro._process(0.18)
			await frames(1)
			save("motion_%02d_%02d" % [world, frame])
	entrance.show_map()
	await frames()
	save("map_mobile")
	entrance._request_world("world_08")
	await frames()
	save("map_locked")
	root.size = Vector2i(1024, 768)
	root.content_scale_size = Vector2i(1280, 960)
	await frames(8)
	save("map_tablet")
	entrance.show_intro()
	entrance.settings.menu_reduced_motion = true
	entrance._apply_motion()
	await frames()
	save("intro_tablet_reduced_motion")
	entrance.queue_free()
	await frames()
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var game := (load("res://game/boot/main.tscn") as PackedScene).instantiate() as Node2D
	game.collection_progress = CollectionProgress.new("user://ui-%d.json" % Time.get_ticks_usec())
	root.add_child(game)
	game.settings.classic_touch = false
	game.settings.show_touch = true
	game.touch.refresh()
	await frames(8)
	save("touch_direct")
	game._toggle_pause()
	await frames()
	save("pause")
	game.player.dead = true
	game._open_menu("¡Otra oportunidad!", true)
	await frames()
	save("retry")
	# Vista de autoría. Se evita el manejador de final de fase que guarda el resultado.
	game.player.dead = false
	game.stage.completed = true
	game._result = {"keys": 3, "leaves": 36, "crystals": 2, "seconds": 415, "saved": true}
	game._next_level_button.show()
	game._open_menu("", false)
	await frames()
	save("victory")
	game.queue_free()
	paused = false
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit()



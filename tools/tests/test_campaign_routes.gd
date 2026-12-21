extends SceneTree
## Verifica el progreso y carga las 18 escenas por el mismo destino que usa el selector.

var checks: int
var failures: int


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print("%s %s" % ["OK" if condition else "FALLO", message])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://campaign-test-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch + ".json")
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	check(not WorldCatalog.scene_for("world_01", progress).is_empty(), "Compatibilidad: Bosque accesible")
	check(not WorldCatalog.scene_for("world_02", progress).is_empty(), "Compatibilidad: Costa sigue accesible")
	for w in range(3, 9):
		var id := "world_%02d" % w
		var entries := ForestAdventureCatalog.levels_for(id)
		check(entries.size() >= 3, "%s tiene tres aventuras" % id)
		check(not progress.is_completed(id + "_boss"), "%s no registra una victoria al estar abierto" % id)
		check(not ForestAdventureCatalog.scene_for(id + "_level_03", progress).is_empty(), "%s permite entrar a la tercera fase de inicio" % id)
		var menu_path := WorldCatalog.scene_for(id, progress)
		if menu_path.is_empty():
			check(false, "%s selector disponible en pruebas" % id)
			continue
		var menu := (load(menu_path) as PackedScene).instantiate() as ForestAdventureMenu
		menu.progress = progress
		root.add_child(menu)
		current_scene = menu
		await process_frame
		check(menu.level_buttons.size() == 4 and menu.level_buttons.all(func(button: Button): return not button.disabled),
			"%s ofrece tres aventuras y su jefe en un perfil nuevo" % id)
		menu.queue_free()
		await process_frame
		for n in range(1, 4):
			var level_id := "%s_level_%02d" % [id, n]
			var destination := ForestAdventureCatalog.scene_for(level_id, progress)
			if not ResourceLoader.exists(destination, "PackedScene"):
				check(false, "Ruta de %s cargable" % level_id)
				continue
			var main: Node2D = (load(destination) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			for i in 4:
				await process_frame
			var stage: ForestStage = main.stage
			check(stage is CampaignStage and stage.DEFINITION.level_id == level_id, "%s entra por la escena real" % level_id)
			check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
				and is_instance_valid(stage.exit_door) and not stage.exit_door.is_open,
				"%s tiene tres llaves, dos faroles y salida cerrada" % level_id)
			check(stage.enemies.size() == stage.DEFINITION.enemy_spawns.size(), "%s crea sus enemigos" % level_id)
			main.queue_free()
			await process_frame
	check(progress.levels.is_empty() and not FileAccess.file_exists(progress.path), "Abrir escenas no escribe victorias")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAMPAÑA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

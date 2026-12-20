extends SceneTree
## Produce los 32 recortes del selector desde las escenas reales, sin HUD.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(640, 360)
	root.content_scale_size = Vector2i(1280, 720)
	var output := OS.get_environment("SUPER_DIEGO_CARD_FRAMES")
	if output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Configura SUPER_DIEGO_CARD_FRAMES con un directorio para las capturas.")
		quit(1)
		return
	var arguments := OS.get_cmdline_user_args()
	var only := arguments[0] if not arguments.is_empty() else ""
	var collection := CollectionProgress.new("user://miniaturas-%d.json" % Time.get_ticks_usec())
	for world in range(1, 9):
		for level in ForestAdventureCatalog.levels_for("world_%02d" % world):
			if not only.is_empty() and level.id != only:
				continue
			var path := output.path_join(level.id + ".png")
			if not await _capture(level, path, collection):
				await CLEANUP.flush(self)
				quit(1)
				return
	await CLEANUP.flush(self)
	quit()


func _capture(level: Dictionary, path: String, collection: CollectionProgress) -> bool:
	var main: Node2D = (load(level.scene) as PackedScene).instantiate()
	main.collection_progress = collection
	root.add_child(main)
	current_scene = main
	var stage: ForestStage = main.stage
	var hero: DiegoPlayer = main.player
	main._ui.hide()
	var trail := stage.get_node_or_null("TutiStoryTrail")
	if trail != null:
		trail.queue_free()
	if not level.id.ends_with("_boss"):
		var focus := _stop_for(stage)
		hero.respawn(focus)
		if stage.DEFINITION.world_id == "world_07":
			hero.controls.set_virtual_axis(1.0)
			hero.controls.set_virtual_action(&"jump", true)
	for tick in (28 if level.id.ends_with("_boss") else 17):
		await physics_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var ok := frame != null and frame.save_png(path) == OK
	if not ok:
		push_error("No se pudo capturar " + level.id)
	main.queue_free()
	await process_frame
	return ok


func _stop_for(stage: ForestStage) -> Vector2:
	var id := stage.DEFINITION.level_id
	var focus: Vector2 = stage.get_meta(&"biome_view", stage.DEFINITION.spawn)
	var landmarks := {
		"world_03_level_01": ["GaleriaSolar01", 355.0, 600.0],
		"world_03_level_02": ["LluviaDeArena01", 475.0, 420.0],
		"world_03_level_03": ["ContrapesosDeArena02", 370.0, 565.0],
		"world_04_level_02": ["GrutaCarambano*", -95.0, 600.0],
		"world_04_level_03": ["AristaQuebradiza*", 340.0, 428.0],
		"world_05_level_03": ["CrystalEchoFork", 360.0, 425.0],
		"world_06_level_02": ["MuelleBajamar", 330.0, 588.0],
	}
	if landmarks.has(id):
		var cue: Array = landmarks[id]
		var mechanism := stage.find_child(cue[0], true, false) as Node2D
		if mechanism != null:
			return Vector2(mechanism.global_position.x + float(cue[1]), float(cue[2]))
	var phase := stage.DEFINITION.level_number
	match stage.DEFINITION.world_id:
		"world_01":
			if phase == 2 and is_instance_valid(stage.forest_ride_mount):
				return stage.forest_ride_mount.position - Vector2(225.0, 0)
			if not stage.vine_crossings.is_empty():
				return Vector2(stage.vine_crossings[0].position.x - 100.0, 520.0)
		"world_02":
			if phase == 1 and not stage.ocean_paths.is_empty():
				return Vector2(stage.ocean_paths[0].position.x - 180.0, 600.0)
			if phase == 3:
				for passage: Dictionary in stage.ocean_passages:
					if passage.habitat == &"sluice":
						return passage.point + Vector2(-175.0, 62.0)
			for water: CoralWater in stage.ocean_paths:
				for wreck: CoralWreck in water.wrecks:
					if (phase == 2 and wreck.cargo_rigged) or (phase == 3 and wreck.pulsed):
						return wreck.position + Vector2(-190.0, -70.0)
		"world_05", "world_06":
			if phase > 1:
				return stage.get_meta(&"route_feature_preview", focus)
		"world_07":
			var flight: Node2D = stage.get_node("SkyFlightCourse")
			var chosen := 0
			if phase == 2 and not flight.relays.is_empty():
				chosen = int(flight.relays.keys().front())
			elif phase == 3 and not flight.fronts.is_empty():
				chosen = int(flight.fronts.keys().front())
			var gap: Vector2 = flight.crossings[chosen]
			return Vector2(lerpf(gap.x, gap.y, 0.39), 438.0 if phase != 3 else 350.0)
		"world_08":
			var rooms: Array = stage.get_meta(&"obsidian_pressure_crossings", [])
			if phase == 2 and not rooms.is_empty():
				return Vector2(rooms[0].left_bank + 185.0, 490.0)
			elif phase == 3 and rooms.size() > 2:
				return Vector2(rooms[2].left_bank + 285.0, 490.0)
	return focus

extends SceneTree
## Capturas reales de los 24 recorridos con el arte y componentes del juego.

const DIR := "res://art/biome-route-preview"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var scratch := "user://biome-capture-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var collection := CollectionProgress.new(scratch + ".collection")
	collection.collected["world_01_level_01/leaf/310/551"] = {"level": "world_01_level_01", "kind": "leaf"}
	for world in range(1, 9):
		for level in range(1, 4):
			var id := "world_%02d_level_%02d" % [world, level]
			var route := ForestAdventureCatalog.scene_for(id, progress, true)
			if not await _capture(route, id, collection, world):
				await preload("res://tools/tests/audio_cleanup.gd").flush(self)
				quit(1)
				return
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS DE BIOMAS: 24 recorridos, 3 vistas submarinas y 5 direcciones de nado")
	quit()


func _capture(path: String, id: String, collection: CollectionProgress, world: int) -> bool:
	if path.is_empty():
		push_error("%s no es seleccionable" % id)
		return false
	var main: Node2D = (load(path) as PackedScene).instantiate()
	main.collection_progress = collection
	root.add_child(main)
	current_scene = main
	var stage: ForestStage = main.stage
	var hero: DiegoPlayer = main.player
	var focus := stage.DEFINITION.spawn
	if stage.has_meta("biome_view"):
		focus = stage.get_meta("biome_view")
	elif world == 1 and not stage.vine_crossings.is_empty():
		focus = Vector2(stage.vine_crossings[0].position.x - 135.0, 600.0)
	elif world > 1:
		push_error("%s no ha registrado una vista jugable de su dinámica" % id)
		main.queue_free()
		await process_frame
		return false
	hero.respawn(focus)
	hero.invulnerability = 10.0
	for tick in 14:
		await physics_frame
	await RenderingServer.frame_post_draw
	var ok := _save_frame(id)
	if ok and world == 2:
		if not stage.has_meta("biome_water_view"):
			push_error("%s no tiene una vista submarina" % id)
			ok = false
		else:
			var water_view: Vector2 = stage.get_meta("biome_water_view")
			hero.respawn(water_view)
			hero.invulnerability = 10.0
			for tick in 14:
				await physics_frame
			await RenderingServer.frame_post_draw
			ok = _save_frame(id + "-bajo-el-agua")
	if ok and id == "world_02_level_01":
		ok = await _capture_swim_headings(stage as CoralStage, hero)
	main.queue_free()
	await process_frame
	return ok


func _capture_swim_headings(stage: CoralStage, hero: DiegoPlayer) -> bool:
	var water: CoralWater = stage.ocean_paths.front() if not stage.ocean_paths.is_empty() \
		else stage.dive_waters.filter(func(w: CoralWater) -> bool: return w.has_key)[0]
	var origin := Vector2(water.position.x + (340.0 if water.sealed else water.width * 0.5),
		water.surface_y() + (270.0 if water.sealed else 176.0))
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
	var shots := {
		"derecha": Vector2.RIGHT, "izquierda": Vector2.LEFT,
		"subiendo": Vector2.UP, "buceando": Vector2.DOWN,
		"diagonal": Vector2(1, -1).normalized(),
	}
	for name: String in shots:
		hero.respawn(origin)
		hero.invulnerability = 10.0
		hero.controls.clear_virtual()
		var aim: Vector2 = shots[name]
		hero.controls.set_virtual_axis(aim.x)
		hero.controls.set_virtual_action(&"climb_up", aim.y < 0)
		hero.controls.set_virtual_action(&"crouch", aim.y > 0)
		for tick in 17:
			await physics_frame
		if hero.swim_water != water:
			push_error("La captura no está en el canal: " + name)
			return false
		await RenderingServer.frame_post_draw
		if not _save_frame("world_02-swim-" + name):
			return false
	hero.controls.clear_virtual()
	return true


func _save_frame(id: String) -> bool:
	var frame := root.get_texture().get_image()
	var ok := frame != null and frame.save_png(DIR.path_join(id + ".png")) == OK
	if not ok:
		push_error("No se pudo guardar la vista de " + id)
	return ok

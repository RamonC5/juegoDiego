extends SceneTree

var _directory: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	_directory = "user://new-dynamics-captures" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_directory))
	var collection := CollectionProgress.new("user://new-dynamics-review-%d" % OS.get_process_id())
	var success := true
	for world in range(1, 9):
		var entries := ForestAdventureCatalog.levels_for("world_%02d" % world)
		var entry: Dictionary = entries[1]
		var main: Node2D = (load(entry.scene) as PackedScene).instantiate()
		main.collection_progress = collection
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		var sites: Dictionary = stage.get_meta(&"route_feature_pickups", {})
		if sites.is_empty():
			print("DINÁMICA no localizada: ", entry.id)
			success = false
		else:
			var point: Vector2 = sites.keys()[0]
			var preview: Vector2 = stage.get_meta(&"route_feature_preview", point - Vector2(90, -110))
			hero.respawn(preview)
			hero.invulnerability = 10.0
			for i in range(18):
				if world == 2 and i >= 4 and hero.controls.swimming:
					hero.controls.set_virtual_swim_direction(Vector2(0.61, -0.15))
				await physics_frame
			hero.invulnerability = 0.0
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(_directory.path_join(entry.id + ".png")) != OK:
				success = false
		if world in [3, 4]:
			success = (await _capture_weather(world, stage, hero, entry.id)) and success
		elif world == 7:
			success = (await _capture_paraglider(stage, hero, entry.id)) and success
		main.queue_free()
		await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS DE DINÁMICAS: ", "OK" if success else "INCOMPLETAS")
	quit(0 if success else 1)

## Evidencia de la mecánica actuando, no solo el decorado vacío.
func _capture_weather(world: int, stage: ForestStage, hero: DiegoPlayer, id: String) -> bool:
	var event: Node2D
	var slug: String
	if world == 3:
		# La muestra principal de Ruinas es ahora la cámara de dos
		# reflectores. Capturar un derrame real desde su nicho, no una
		# duna histórica ni una bandera escrita por el capturador.
		event = stage.get_meta(&"ruins_sand_decision", null) as Node2D
		if event == null:
			return false
		slug = "lluvia"
		var points: Array = event.call("control_points")
		if points.is_empty():
			return false
		hero.respawn(stage.to_local(event.to_global(points[0])))
		for tick in 16:
			await physics_frame
		# Dos toques de agacharse para ensayar y elegir el reflector libre.
		for index in 2:
			hero.controls.set_virtual_action(&"crouch", true)
			for tick in 20:
				await physics_frame
			hero.controls.clear_virtual()
			for tick in 12:
				await physics_frame
		for tick in 430:
			await physics_frame
			var coverage: PackedFloat32Array = event.get("sand_cover")
			var spill := int(event.get("next_spill"))
			if bool(event.get("falling")) and coverage[spill] >= 0.35 and coverage[spill] <= 0.85:
				await process_frame
				await RenderingServer.frame_post_draw
				return root.get_texture().get_image().save_png(_directory.path_join(id + "-" + slug + ".png")) == OK
		print("DERRAME no localizado en la captura: ", id)
		return false
	else:
		event = stage.get_node_or_null("IcePeaksRuns/GrutaCarambano1") as Node2D
		if event == null:
			return false
		slug = "carambano"
		hero.respawn(Vector2(event.global_position.x - 585.0, 600.0))
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
	hero.invulnerability = 10.0
	for tick in 160:
		await physics_frame
		if world == 4:
			hero.controls.set_virtual_axis(1.0)
		var active := int(event.get("state")) == 2 and float(event.get("elapsed")) >= 0.22
		if active:
			hero.controls.clear_virtual()
			await process_frame
			await RenderingServer.frame_post_draw
			return root.get_texture().get_image().save_png(_directory.path_join(id + "-" + slug + ".png")) == OK
	print("DINÁMICA no activada para la captura: ", id, " en ", hero.position)
	return false

func _capture_paraglider(stage: ForestStage, hero: DiegoPlayer, id: String) -> bool:
	var flight := stage.get_node_or_null("SkyFlightCourse")
	if flight == null:
		return false
	var gap: Vector2 = flight.crossings[0]
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	hero.respawn(Vector2(gap.x - 62.0, 600.0))
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	for frame in 8:
		await physics_frame
	hero.controls.request_tap_jump()
	for frame in 220:
		hero.controls.touch_jump_held = true
		hero.controls.set_virtual_axis(1.0)
		await physics_frame
		if flight.opened and flight.lift > 0.60 and hero.paraglider_pose_active and hero.velocity.x > 130.0:
			await process_frame
			await RenderingServer.frame_post_draw
			return root.get_texture().get_image().save_png(_directory.path_join(id + "-parapente.png")) == OK
	print("Parapente no se abrió en la corriente para la captura: ", hero.position)
	return false

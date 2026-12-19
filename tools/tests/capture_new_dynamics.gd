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
		main.queue_free()
		await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS DE DINÁMICAS: ", "OK" if success else "INCOMPLETAS")
	quit(0 if success else 1)

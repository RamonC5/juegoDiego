extends SceneTree
## Captura reproducible de seis escenas y red replegada en el renderizador
## real, comparando el mismo encuadre en dos commits. No mide rendimiento.

var _output_dir: String
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	_output_dir = args[0] if not args.is_empty() else "user://bosque-coral-arte"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output_dir))
	for world_id in ["world_01", "world_02"]:
		var entries := ForestAdventureCatalog.levels_for(world_id)
		for index in 3:
			var entry: Dictionary = entries[index]
			var main: Node2D = (load(entry.scene) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new("user://boc-art-%d" % OS.get_process_id())
			root.add_child(main)
			current_scene = main
			var stage: ForestStage = main.stage
			var hero: DiegoPlayer = main.player
			for i in 10:
				await physics_frame
			var anchor: Vector2 = stage.get_meta(&"route_feature_preview", Vector2(740.0, 600.0))
			var wreck: CoralWreck
			if world_id == "world_01":
				if index == 0:
					anchor = Vector2(1130.0, 600.0)
				elif index == 2:
					var wind: Array = stage.get_meta(&"wind_canopy_shortcuts", [])
					if not wind.is_empty():
						anchor = wind.back().gate.position + Vector2(145, -89)
			else:
				var coast := stage as CoralStage
				for water in coast.ocean_paths:
					if not water.wrecks.is_empty():
						wreck = water.wrecks[0]
						break
				if is_instance_valid(wreck):
					anchor = wreck.position + Vector2(8.0, -72.0)
			hero.respawn(anchor)
			if is_instance_valid(wreck):
				for i in 36:
					hero.controls.set_virtual_swim_direction(Vector2(0.13, -0.02))
					await physics_frame
			else:
				for i in 34:
					await physics_frame
			await _capture(entry.id)
			if world_id == "world_02" and index == 1 and is_instance_valid(wreck):
				wreck.route_from(wreck.wheel_world())
				hero.respawn(wreck.position + Vector2(132, -97))
				for i in 42:
					hero.controls.set_virtual_swim_direction(Vector2(0.0, -0.15))
					await physics_frame
				await _capture(entry.id + "-red-replegada")
			main.queue_free()
			await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS BOSQUE Y CORAL: %d/7" % _n)
	quit(0 if _n == 7 else 1)


func _capture(slug: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var snapshot := root.get_texture().get_image()
	if snapshot.save_png(_output_dir.path_join(slug + ".png")) == OK:
		_n += 1

extends "res://tools/tests/test_swamp_journey_routes.gd"
## Evidencia focal. Usa el catálogo y el cuerpo de campaña, no una galería
## de sprites. Un único respawn en tierra firme y salto con los mandos.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := "/tmp/floatwood-v3" if args.is_empty() else args[0]
	var only := int(args[1]) if args.size() > 1 else 0
	DirAccess.make_dir_recursive_absolute(folder)
	for size in [Vector2i(1280,720), Vector2i(640,360)]:
		root.size = size
		root.content_scale_size = size
		for phase in [1,2,3]:
			if only > 0 and phase != only:
				continue
			var key := "world_06_level_%02d" % phase
			var profile := "user://floatwood-shot-%s-%d" % [key, OS.get_process_id()]
			main = (load(ForestAdventureCatalog.scene_for(key, LevelProgress.new(profile))) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(profile + ".c")
			root.add_child(main)
			current_scene = main
			main.settings.show_touch = true
			main.settings.left_handed = size.x == 640
			main.settings.menu_reduced_motion = size.x == 640
			main._apply_settings()
			hero = main.player
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.controls.clear_virtual()
			stage = main.stage
			_isolate_fauna()
			await step(15)
			var target: Node2D
			var kind: String = ["roll", "tide", "sink"][phase-1]
			var cells: Array = stage.get_meta(&"swamp_expansion_v4_cells", [])
			for cell: Dictionary in cells:
				if not cell.has("basin"):
					continue
				if cell.mode == kind and not cell.basin.floats.is_empty():
					target = cell.basin.floats[0]
					break
			if not is_instance_valid(target):
				push_error("No hay mecanismo %s en %s" % [kind,key])
				failures += 1
			else:
				var basin := target.get_parent() as Node2D
				hero.respawn(Vector2(basin.position.x - 46.0, 600.0))
				await step(10)
				var touched := await _v4_jump_to(target) and rides_floor(target)
				for tick in 8:
					_guide(target.global_position.x, .45)
					await step(1)
				var trail := stage.get_node_or_null("TutiStoryTrail")
				if trail:
					trail.set_physics_process(false)
					trail.get("_banner").hide()
				main.get("_reward_toast").hide()
				main.set("_toast_seconds", 0.0)
				await RenderingServer.frame_post_draw
				var filename := folder.path_join("pantano-6-%d-%s-%dx%d.webp" % [phase,kind,size.x,size.y])
				var err := root.get_texture().get_image().save_webp(filename, true, .89)
				print(key," ",kind," ",size," contacto=",touched," captura=",err)
				failures += int(not touched or err != OK)
			await CLEANUP.flush(self)
			main.process_mode = Node.PROCESS_MODE_DISABLED
			current_scene = null
			main.queue_free()
			await process_frame
			await physics_frame
	print("CAPTURAS DE FLOTA V3: fallos=", failures)
	quit(int(failures != 0))

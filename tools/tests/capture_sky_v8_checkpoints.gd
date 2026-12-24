extends SceneTree
## Capturas diagnósticas de los mismos anclajes guardados y meta, no recorrido.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var images := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	for size in [Vector2i(1280,720), Vector2i(640,360)]:
		root.size = size
		root.content_scale_size = size
		for phase in [1,2,3]:
			var game: Node2D = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new("user://sky-v8-capture-%s" % Time.get_ticks_usec())
			root.add_child(game)
			current_scene = game
			var stage: ForestStage = game.stage
			var hero: DiegoPlayer = game.player
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.set_deferred("monitoring", false)
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			game.get("_reward_toast").hide()
			game.set("_toast_seconds", 0.0)
			var faroles := stage.checkpoint_positions()
			var points := {"inicio": stage.DEFINITION.spawn + Vector2(150,0), "farol1": faroles[0] + Vector2(70,0), "farol2": faroles[1] + Vector2(70,0), "porton": stage.DEFINITION.goal - Vector2(230,0)}
			for label in points:
				hero.respawn(points[label])
				for tick in 14:
					await physics_frame
					await process_frame
				await RenderingServer.frame_post_draw
				var name := "%dx%d-7-%d-%s.png" % [size.x,size.y,phase,label]
				var captured := root.get_texture().get_image().save_png(out.path_join(name)) == OK
				failures += int(not captured)
				images += int(captured)
				print("%s %s ubicación %s" % ["OK" if captured else "FALLO",name,hero.position])
			await AUDIO.flush(self)
			game.queue_free()
			await process_frame
			await process_frame
	await AUDIO.flush(self)
	print("CIELO V8 ANCLAJES: %d capturas, %d fallos" % [images,failures])
	quit(int(failures != 0))

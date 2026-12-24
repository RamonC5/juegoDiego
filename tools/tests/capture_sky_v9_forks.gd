extends SceneTree
## Capturas reales Compatibility de una bifurcación por aventura. Muestras
## diagnósticas iniciadas en coordenadas; no son partidas completas.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var total := 0
var failures := 0
var output := ""
var points := {}
var base := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or DisplayServer.get_name() == "headless":
		quit(2)
		return
	output = args[0]
	var coords: String = args[1]
	base = args.has("--base")
	DirAccess.make_dir_recursive_absolute(output)
	if base:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(coords))
		if not parsed is Dictionary:
			quit(2)
			return
		points = parsed
	for dimensions in [Vector2i(1280,720), Vector2i(640,360)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		for phase in [1,2,3]:
			game = load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase).instantiate()
			game.collection_progress = CollectionProgress.new("user://sky-v9-forks-%s" % Time.get_ticks_usec())
			root.add_child(game)
			current_scene = game
			stage = game.stage
			hero = game.player
			game.settings.show_touch = true
			game.settings.left_handed = dimensions.x == 640
			game.settings.menu_reduced_motion = dimensions.x == 640
			game._apply_settings()
			for foe in stage.enemies:
				if is_instance_valid(foe):
					foe.set_physics_process(false)
					foe.collision_layer = 0
					foe._contact.set_deferred("monitoring", false)
					foe._stomp.collision_layer = 0
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			game.get("_reward_toast").hide()
			game.set("_toast_seconds", 0.0)
			var phase_key := str(phase)
			if not base:
				var forks: Array = stage.get_meta(&"sky_route_forks_v9", [])
				if forks.is_empty():
					quit(2)
					return
				var fork: Dictionary = forks[0]
				var decks: Array = fork.decks
				var chosen: Rect2 = decks[decks.size() / 2]
				points[phase_key] = {"entry": [fork.start.x, fork.start.y], "low": [chosen.get_center().x, chosen.position.y], "air": [lerpf(fork.span.x, fork.span.y, 0.32), 374.0], "id": str(fork.id)}
			var data: Dictionary = points[phase_key]
			var label := "%dx%d-7-%d" % [dimensions.x,dimensions.y,phase]
			hero.respawn(Vector2(data.entry[0], data.entry[1]))
			await _ticks(16)
			await _save(label + "-entrada")
			if not base:
				hero.respawn(Vector2(data.low[0], data.low[1] - 4.0))
				await _ticks(12)
				await _save(label + "-rama-baja")
			hero.respawn(Vector2(data.air[0], data.air[1]))
			hero.jumps_used = 2
			hero.controls.touch_jump_held = true
			hero.controls.set_virtual_axis(0.35)
			await _ticks(15)
			await _save(label + "-vuelo")
			hero.controls.clear_virtual()
			await AUDIO.flush(self)
			game.queue_free()
			await _ticks(3)
	if not base:
		var f := FileAccess.open(coords, FileAccess.WRITE)
		f.store_string(JSON.stringify(points, "\t"))
		f.close()
	await AUDIO.flush(self)
	print("CIELO V9 CAPTURAS: %d correctas, %d fallos, base=%s" % [total, failures, base])
	quit(int(failures != 0))

func _ticks(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame

func _save(label: String) -> void:
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(output.path_join(label + ".png")) == OK
	total += int(ok)
	failures += int(not ok)
	print("%s %s, Diego %s" % ["OK" if ok else "FALLO", label, hero.position])

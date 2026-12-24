extends SceneTree
## Encuadres de las tres escenas reales. Posición diagnóstica inicial;
## las rutas físicas completas se prueban en test_volcan_campaign_forks.gd.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const COORDS := [Vector2(3200.3, 406), Vector2(8477,388), Vector2(7715,397)]
var folder := "/tmp/volcan-forks-captures"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	var baseline := "--base" in args
	DirAccess.make_dir_recursive_absolute(folder)
	for dimensions in [Vector2i(1280,720), Vector2i(640,360)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		for phase in [1,2,3]:
			var scene := ForestAdventureCatalog.scene_for("world_08_level_%02d" % phase, LevelProgress.new("user://volcan-fork-cap-%d" % OS.get_process_id()))
			var game: Node2D = (load(scene) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new("user://volcan-forks-cap-%d.c" % Time.get_ticks_usec())
			root.add_child(game)
			current_scene = game
			game.settings.show_touch = true
			game.settings.left_handed = dimensions.x == 640
			game.settings.menu_reduced_motion = dimensions.x == 640
			game._apply_settings()
			var stage: ForestStage = game.stage
			var hero: DiegoPlayer = game.player
			for foe in stage.enemies:
				foe.set_physics_process(false)
				foe.collision_layer = 0
				foe._stomp.collision_layer = 0
				foe._contact.set_deferred("monitoring", false)
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			game.get("_reward_toast").hide()
			game.set("_toast_seconds", 0.0)
			var label := "%dx%d-8-%d" % [dimensions.x,dimensions.y,phase]
			var at: Vector2 = COORDS[phase-1]
			if not baseline:
				var fork: Dictionary = stage.get_meta(&"campaign_forks_v1")[0]
				at = fork.steps[2].rect.get_center()
				at.y = fork.steps[2].rect.position.y
			hero.respawn(Vector2(at.x, 600))
			await _ticks(14)
			await _save(label + "-bajo")
			if not baseline:
				hero.respawn(at - Vector2(0, 3))
				await _ticks(16)
				await _save(label + "-alto")
			await AUDIO.flush(self)
			game.queue_free()
			await _ticks(3)
	await AUDIO.flush(self)
	quit(int(failures != 0))

func _ticks(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame

func _save(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_webp(folder.path_join(label + ".webp"), false, 0.90)
	failures += int(err != OK)
	print("%s %s" % [label, err])

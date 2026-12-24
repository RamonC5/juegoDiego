extends SceneTree
## Inspección editorial de los capítulos (no es un recorrido). Las mismas
## posiciones, resolución, cámara, y pose en base/candidata. Los x se fijan
## en coordenadas mundiales para que los bancos nuevos no falseen el A/B.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const SITES := [
	[Vector2(994,600), Vector2(15150,525), Vector2(17900,558), Vector2(32500,600), Vector2(40800,600)],
	[Vector2(994,600), Vector2(16560,600), Vector2(18700,510), Vector2(34560,520), Vector2(43500,600)],
	[Vector2(994,600), Vector2(15260,540), Vector2(27420,570), Vector2(37030,560), Vector2(46800,600)],
]
var output := ""
var failures := 0
var count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	output = "user://sky-v8-terrain" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var progress := CollectionProgress.new("user://sky-v8-terrain-%d" % OS.get_process_id())
	for size in [Vector2i(1280,720), Vector2i(640,360)]:
		root.size = size
		root.content_scale_size = size
		await _ticks(2)
		for phase in [1,2,3]:
			var scene = load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase).instantiate()
			scene.collection_progress = progress
			root.add_child(scene)
			current_scene = scene
			var stage: ForestStage = scene.stage
			var hero: DiegoPlayer = scene.player
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			hero.controls.automatic_run = false
			hero.controls.clear_virtual()
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			scene.get("_reward_toast").hide()
			scene.set("_toast_seconds", 0.0)
			hero.set_physics_process(false)
			for i in SITES[phase-1].size():
				hero.respawn(SITES[phase-1][i])
				await _ticks(28)
				var label := "%dx%d-7-%d-%d" % [size.x,size.y,phase,i]
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(output.path_join(label + ".png")) != OK:
					failures += 1
				else:
					count += 1
			await AUDIO.flush(self)
			current_scene = null
			scene.queue_free()
			await _ticks(3)
	print("TERRENO CIELO V8: ", count, " capturas, ", failures, " fallos.")
	quit(int(failures != 0))


func _ticks(frames: int) -> void:
	for _index in frames:
		await physics_frame
		await process_frame

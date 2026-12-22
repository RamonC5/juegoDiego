extends SceneTree
## Inspección de arte, no recorrido: encuadres reproducibles de escenas reales.
## Render Compatibility; directorio después de --. No escribe el progreso real.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var output := ""
var failures := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	output = "user://sky-art" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var progress := CollectionProgress.new("user://sky-art-%d" % OS.get_process_id())
	for dimensions in [Vector2i(1280,720), Vector2i(1200,540)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		await _ticks(2)
		for phase in [1,2,3]:
			var scene = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.collection_progress = progress
			root.add_child(scene)
			current_scene = scene
			var stage: ForestStage = scene.stage
			var course = stage.get_node("SkyFlightCourse")
			var hero: DiegoPlayer = scene.player
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.set_deferred("monitoring", false)
			hero.controls.automatic_run = false
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			scene.get("_reward_toast").hide()
			scene.set("_toast_seconds", 0.0)
			var label := "%dx%d-7-%d" % [dimensions.x, dimensions.y, phase]
			var first: Vector2 = course.crossings[0]
			hero.respawn(Vector2(first.x - 156, 600))
			await _ticks(31)
			await _save(label + "-orilla")
			var vent: Rect2 = course.jets[0][0]
			hero.respawn(Vector2(vent.get_center().x, vent.position.y + 105))
			hero.controls.touch_jump_held = true
			await _ticks(21)
			await _save(label + "-corriente")
			hero.controls.touch_jump_held = false
			if phase == 1 and not course.soaring_lanes.is_empty():
				var key: int = course.soaring_lanes.keys()[0]
				hero.respawn(Vector2(course.soaring_lanes[key], 615))
				await _ticks(22)
				await _save(label + "-rescate")
			elif phase == 2 and not course.relays.is_empty():
				var relay: Node2D = course.relays.values()[0]
				hero.respawn(relay.position + Vector2(0,-62))
				await _ticks(21)
				await _save(label + "-vela")
			elif phase == 3 and not course.fronts.is_empty():
				var front: Rect2 = course.fronts.values()[0]
				hero.respawn(front.get_center() - Vector2(110,25))
				hero.controls.touch_jump_held = true
				await _ticks(21)
				await _save(label + "-tormenta")
			hero.controls.touch_jump_held = false
			scene.queue_free()
			await _ticks(3)
	await AUDIO.flush(self)
	print("ARTE CIELO: ", count, " capturas; ", failures, " fallidas.")
	quit(0 if failures == 0 else 1)

func _ticks(frames: int) -> void:
	for _i in frames:
		await physics_frame
		await process_frame

func _save(label: String) -> void:
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if pic.save_png(output.path_join(label + ".png")) != OK:
		failures += 1
	else:
		count += 1
		print("Captura ", label)

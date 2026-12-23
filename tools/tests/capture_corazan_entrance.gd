extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var game := preload("res://game/boot/coral_boss.tscn").instantiate()
	game.collection_progress = CollectionProgress.new("user://corazan-ab-%d.collection" % OS.get_process_id())
	root.add_child(game)
	current_scene = game
	game.settings.show_touch = true
	game.settings.classic_touch = true
	game.settings.left_handed = false
	game.settings.legacy_touch_zones = false
	game.touch.refresh()
	for i in 12:
		await physics_frame
		await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var target := OS.get_environment("CORAZAN_AB_PATH")
	if target.is_empty():
		target = "user://corazan-entrada.png"
	var result := frame.save_png(target)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	game.queue_free()
	await process_frame
	quit(result)

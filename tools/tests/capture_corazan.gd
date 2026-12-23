extends SceneTree
## Capturas reales con Compatibility de dos avisos y la perla visible.

const SCENE := preload("res://game/boot/coral_boss.tscn")
var main: Node2D
var boss: CorazanBoss


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new("user://corazan-capture-collection.json")
	root.add_child(main)
	current_scene = main
	boss = main.stage.boss
	main.player.invulnerability = 99999
	var output: String = OS.get_environment("CORAZAN_CAPTURE_DIR")
	if output.is_empty():
		output = "user://corazan-captures"
	DirAccess.make_dir_recursive_absolute(output)
	for wanted in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.BELL_WARNING, CorazanBoss.State.OPEN]:
		if wanted == CorazanBoss.State.OPEN:
			if not await preload("res://tools/tests/corazan_fixture_driver.gd").open_from_fixture(self, main.stage, main.player):
				push_error("No se abrió la bomba de Corazán en la captura")
				quit(1)
				return
		else:
			var found := false
			for i in 950:
				if boss.state == wanted:
					found = true
					break
				await physics_frame
			if not found:
				push_error("No se alcanzó el estado de captura de Corazán")
				quit(1)
				return
		for i in (57 if wanted == CorazanBoss.State.CLAW_WARNING else 20):
			await physics_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame == null or frame.save_png(output.path_join("corazan-%d.png" % wanted)) != OK:
			push_error("No se pudo guardar la captura de Corazán")
			main.queue_free()
			await process_frame
			await preload("res://tools/tests/audio_cleanup.gd").flush(self)
			quit(1)
			return
	main.queue_free()
	await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit()

extends "res://tools/tests/test_swamp_campaign_forks.gd"
## Capturas reales Compatibility de riendas, raíces y mangle. Ejecutar con
## pantalla (Xvfb o escritorio), PANTANO_CAPTURE_DIR=/ruta y --fixed-fps 60.

func _run() -> void:
	var folder := OS.get_environment("PANTANO_CAPTURE_DIR")
	if folder.is_empty():
		push_error("Indica PANTANO_CAPTURE_DIR")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	Engine.physics_ticks_per_second = 60
	var requested := int(OS.get_environment("PANTANO_CAPTURE_PHASE"))
	var phases := [requested] if requested in [1,2,3] else [1,2,3]
	var small := OS.get_environment("PANTANO_CAPTURE_COMPACT") == "1"
	for phase in phases:
		await _load(phase, small)
		if small:
			root.size = Vector2i(640, 360)
			root.content_scale_size = root.size
			pad.refresh()
			await _step(8)
			anchor = Vector2(pad.size.x*0.72,pad.size.y*0.66)
		var forks: Array = stage.get_meta(&"campaign_forks_v1", [])
		if forks.is_empty():
			quit(2)
			return
		var fork: Dictionary = forks[0]
		stage.respawn_position = fork.start
		stage.respawn_player()
		await _step(24)
		await _picture(folder.path_join("6-%d-ribera.png" % phase))
		# Dos apoyos altos, usando las mismas pulsaciones que la prueba focal.
		for i in [0,1,2]:
			var deck: Rect2 = fork.decks[i]
			var feet := Vector2(deck.get_center().x,deck.position.y)
			if not await _jump_to(feet, fork.bodies[i]):
				quit(1)
				return
			await _walk(feet,26.0)
		await _step(14)
		await _picture(folder.path_join("6-%d-copa.png" % phase))
		_axis(0)
		paused = false
		game.process_mode = Node.PROCESS_MODE_DISABLED
		await AUDIO.flush(self)
		current_scene = null
		game.queue_free()
		await _step(4)
	quit()


func _picture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("No hay framebuffer: "+path)
		return
	image.save_png(path)
	print("CAPTURA ",path," ", image.get_size())

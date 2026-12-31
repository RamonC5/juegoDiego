extends SceneTree
# Captura reproducible de la entrada real para el A/B de V4. Puede ejecutarse
# también en la base #502 (el método de la cartela V4 aún no existe allí).
var output: String
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _save(name: String, scene: Control) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output.path_join(name + ".png")) != OK:
		failed = true
		push_error("No se pudo capturar " + name)
	var mark = scene._hero_title
	var plate := Rect2()
	if mark.has_method("visible_subtitle_rect") and mark.visible:
		plate = mark.visible_subtitle_rect()
	print("VISTA_PORTADA ", JSON.stringify({"name": name, "size": str(root.size),
		"plate": [plate.position.x, plate.position.y, plate.size.x, plate.size.y],
		"visibility": mark.visible, "calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}))


func _run() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	AudioServer.set_bus_mute(0, true)
	for dims: Vector2i in [Vector2i(1280,720), Vector2i(640,360), Vector2i(1440,648),
			Vector2i(1024,768), Vector2i(800,360), Vector2i(640,480)]:
		root.size = dims
		root.content_scale_size = dims
		var scene = load("res://game/boot/entrance.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		scene.settings.menu_reduced_motion = false
		scene._apply_motion()
		for i in 8: await process_frame
		var regular: Rect2 = scene._safe
		for mode in ["normal", "inset"]:
			scene._safe = regular if mode == "normal" else Rect2(regular.position + Vector2(24,8), regular.size - Vector2(36,16))
			scene._layout_title()
			scene._cover.set_process(false)
			for time in [0.10, 0.48, 1.10, 3.0]:
				scene._cover.clock = time
				scene._cover._arrange()
				await _save("%dx%d-%s-%.2f" % [dims.x,dims.y,mode,time],scene)
		scene._safe = regular
		scene._layout_title()
		if dims == Vector2i(640,360):
			scene._open_settings()
			await _save("ajustes-640", scene)
			scene.settings.menu_reduced_motion = true
			scene._apply_motion()
			scene._close_settings()
			await _save("reducido-640", scene)
			scene.show_map()
			await _save("mapa-640", scene)
			scene.show_intro()
			await _save("retorno-640", scene)
		scene.queue_free()
		for i in 4: await process_frame
	print("CAPTURAS_PORTADA_V4_OK ", not failed)
	quit(int(failed))

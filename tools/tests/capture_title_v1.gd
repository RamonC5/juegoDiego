extends SceneTree
# Captura editorial de la portada real, sin iniciar niveles ni modificar guardados.
var directory := ""
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	directory=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(directory)
	AudioServer.set_bus_mute(0,true)
	for dimensions:Vector2i in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1440,648),Vector2i(1024,768)]:
		root.size=dimensions
		root.content_scale_size=dimensions
		var scene:Control=load("res://game/boot/entrance.tscn").instantiate()
		root.add_child(scene)
		current_scene=scene
		scene.settings.menu_reduced_motion=false
		scene._apply_motion()
		for i in 45:
			await process_frame
		await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		if pic.save_webp(directory.path_join("%dx%d.webp"%[dimensions.x,dimensions.y]),true,0.92)!=OK:
			quit(1)
			return
		print("TITLE CAPTURE ",dimensions," play=",scene.play_button.get_global_rect()," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		scene.queue_free()
		for i in 4:await process_frame
	quit(0)

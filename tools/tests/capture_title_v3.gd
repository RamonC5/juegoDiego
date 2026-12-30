extends SceneTree
# Capturas del farol: misma escena de entrada a cuatro resoluciones, gestos y retorno.
var directory: String
func _initialize()->void:
	_run.call_deferred()
func save(name:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic.save_webp(directory.path_join(name+".webp"),true,0.92)!=OK:
		push_error("No se pudo guardar "+name)
	print("CAPTURA ",name," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _run()->void:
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
		for i in 45: await process_frame
		await save("%dx%d"%[dimensions.x,dimensions.y])
		if dimensions==Vector2i(1280,720):
			scene._cover.set_process(false)
			for time in [0.10,0.48,1.10,3.0,7.50,8.50,12.0,15.95]:
				scene._cover.clock=time
				scene._cover._arrange()
				await save("ciclo-%.2f"%time)
			scene._open_settings()
			await save("ajustes")
			scene._settings_panel.select_tab(3)
			scene._settings_panel._switches["menu_reduced_motion"].pressed.emit()
			scene._close_settings()
			await save("reducido")
		scene.queue_free()
		for i in 4: await process_frame
	quit(0)

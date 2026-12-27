extends SceneTree
## Capturas comparables: reloj fijo, cuatro tamaños, poses de actuación.
## No carga las aventuras, no modifica guardado ni hace mockup.
var directory:String
func _initialize()->void:
	_run.call_deferred()
func save(name:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic.save_webp(directory.path_join(name+".webp"),true,0.93)!=OK:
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
		for i in 12: await process_frame
		scene._cover.set_process(false)
		var label:="%dx%d"%[dimensions.x,dimensions.y]
		var times:=[0.45,0.91,1.12,2.0]
		for time:float in times:
			scene._cover.clock=time
			scene._cover._arrange()
			await save(label+"-%.2f"%time)
		scene._cover.set_reduced(true)
		await save(label+"-reducido")
		scene.queue_free()
		for i in 4: await process_frame
	quit(0)

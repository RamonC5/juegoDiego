extends SceneTree
## Capturas diagnósticas escena real A/B. Puntos de cámara editoriales
## idénticos en base y candidato, no medición de cámara o rendimiento.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
const LOCATIONS:=[
	[[&"bajio_abanicos",5950],[&"escollera_segunda_cala",19100]],
	[[&"rada_astillero",7600],[&"costillas_pecio",16590]],
	[[&"escarpa_espuma",3850],[&"remanso_faro",45635]],
]
func _initialize()->void:call_deferred("_run")
func _run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	var folder:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	var captures:=0
	for phase in range(1,4):
		var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%phase) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://coral-fork-art-%d-%d"%[phase,Time.get_ticks_usec()])
		root.add_child(scene)
		current_scene=scene
		await physics_frame
		await process_frame
		for compact in [false,true]:
			root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
			root.content_scale_size=root.size
			for site in LOCATIONS[phase-1]:
				var start:=Vector2(float(site[1])-55,600)
				scene.player.respawn(start)
				for i in 12:await physics_frame
				var camera:Camera2D=scene._camera
				scene.set_process(false)
				camera.position_smoothing_enabled=false
				camera.zoom=Vector2(0.82,0.82) if compact else Vector2.ONE
				camera.limit_top=-100000
				camera.limit_bottom=100000
				camera.position=Vector2(start.x+285,520)
				camera.force_update_scroll()
				scene.backdrop.camera_x=camera.get_screen_center_position().x
				scene.backdrop.camera_y=camera.get_screen_center_position().y
				await process_frame
				await RenderingServer.frame_post_draw
				var slug:="2-%d-%s-%s.webp"%[phase,str(site[0]),"640" if compact else "1280"]
				captures+=int(root.get_texture().get_image().save_webp(folder.path_join(slug),true,0.89)==OK)
				scene.set_process(true)
		await CLEAN.retire_scene(self,scene)
	await CLEAN.flush(self)
	print("CORAL BIFURCACIONES CAPTURAS ",captures,"/12")
	quit(int(captures!=12))

extends SceneTree
## Diagnóstico editorial: una imagen de cada brazo real (superficie y
## galería de buceo), con el mismo escenario y toda su fauna.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():quit(2);return
	var folder:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	var captures:=0
	for phase in range(1,4):
		var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%phase) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://coral-independiente-art-%d-%d"%[phase,Time.get_ticks_usec()])
		root.add_child(scene); current_scene=scene
		await physics_frame;await process_frame
		var stage:CoralStage=scene.stage
		for compact in [false,true]:
			root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
			root.content_scale_size=root.size
			for fork:Dictionary in stage.get_meta(&"campaign_fork_routes_v2",[]):
				for route:Dictionary in fork.routes:
					var feet:Vector2
					if route.id==&"superficie":
						var enemy:Dictionary=route.encounters[0]
						feet=Vector2(enemy.position.x-160,enemy.position.y-10)
					else:
						var points:Array=route.waypoints
						feet=points[mini(points.size()-2,3)]
					scene.player.respawn(feet)
					for i in 12:await physics_frame
					if route.id==&"buceo" and scene.player.controls.swimming:
						scene.player.controls.set_virtual_swim_direction(Vector2(.8,-.4))
						for i in 9:await physics_frame
						scene.player.controls.clear_virtual()
					var camera:Camera2D=scene._camera
					scene.set_process(false);camera.position_smoothing_enabled=false
					camera.zoom=Vector2(.82,.82) if compact else Vector2.ONE
					camera.limit_top=-100000;camera.limit_bottom=100000
					camera.position=scene.player.global_position+Vector2(170,-56 if route.id==&"superficie" else -40)
					camera.force_update_scroll()
					scene.backdrop.camera_x=camera.get_screen_center_position().x
					scene.backdrop.camera_y=camera.get_screen_center_position().y
					await process_frame;await RenderingServer.frame_post_draw
					var slug:="2-%d-%s-%s-%s.webp"%[phase,str(fork.id),str(route.id),"640" if compact else "1280"]
					captures+=int(root.get_texture().get_image().save_webp(folder.path_join(slug),true,.89)==OK)
					scene.set_process(true)
		await CLEAN.retire_scene(self,scene)
	await CLEAN.flush(self)
	print("CORAL RUTAS V2 CAPTURAS ",captures,"/24")
	quit(int(captures!=24))

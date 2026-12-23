extends SceneTree
## Comparativa editorial de escenas REALES #439/V9, misma cámara, tamaño,
## modo visual y 30 ticks desde aparición. No se mueve Diego ni se modifican
## estados, colisiones o IA. No es una partida ni una medida de FPS.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
# [superficie, buceo]. Coordenadas de autoría V9, registradas antes de capturar.
const TARGETS := [
	[Vector2(4450,430),Vector2(7650,890)],
	[Vector2(6900,430),Vector2(9400,920)],
	[Vector2(31500,330),Vector2(5700,890)],
]

func _initialize() -> void:
	_run.call_deferred()

func _ticks(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame

func _run() -> void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		push_error("Se necesita Compatibility real y directorio de capturas")
		quit(2)
		return
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	var count := 0
	var errors := 0
	for dims:Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=dims
		root.content_scale_size=dims
		for phase in [1,2,3]:
			seed(39751+phase)
			var save:="user://coral-v9-ab-%d-%d-%d"%[OS.get_process_id(),dims.x,phase]
			var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%phase) as PackedScene).instantiate()
			scene.progress=LevelProgress.new(save)
			scene.collection_progress=CollectionProgress.new(save+".collection")
			root.add_child(scene)
			current_scene=scene
			scene.settings.menu_reduced_motion=true
			scene.settings.left_handed=dims.x==640
			scene._apply_settings()
			scene.touch.refresh()
			await _ticks(30)
			var camera:Camera2D=scene._camera
			scene.set_process(false)
			camera.position_smoothing_enabled=false
			camera.limit_bottom=10000000
			camera.limit_top=-10000000
			camera.limit_left=-10000000
			camera.limit_right=10000000
			camera.zoom=Vector2.ONE*(0.74 if dims.x==640 else 1.0)
			for index in [0,1]:
				camera.position=TARGETS[phase-1][index]
				camera.force_update_scroll()
				scene.backdrop.camera_x=camera.get_screen_center_position().x
				scene.backdrop.camera_y=camera.get_screen_center_position().y
				await process_frame
				await RenderingServer.frame_post_draw
				var name:="%d-2-%d-%s"%[dims.x,phase,"superficie" if index==0 else "buceo"]
				var picture:=root.get_texture().get_image()
				if picture==null or picture.save_webp(folder.path_join(name+".webp"),true,0.90)!=OK:
					errors+=1
				else:
					count+=1
				print("CORAL V9 AB ",name," centro=",camera.get_screen_center_position()," zoom=",camera.zoom,
					" Diego sin mover=",scene.player.position," llamadas=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			await CLEAN.retire_scene(self,scene)
			await _ticks(4)
	await CLEAN.flush(self)
	print("CORAL V9 AB CAPTURA ",count,"/12, fallos=",errors)
	quit(0 if count==12 and errors==0 else 1)

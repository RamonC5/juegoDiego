extends SceneTree
## Capturas comparables de tres desvíos y refugios reales: misma escena,
## cuerpo, resolución, escala y cámara. No mide una partida completa.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var count := 0
var errors := 0
var folder := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0, true)
	for dims: Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size = dims
		root.content_scale_size = dims
		for phase in [1,2,3]:
			seed(12345+phase)
			var save := "user://coral-contours-%d-%d-%d" % [OS.get_process_id(),dims.x,phase]
			var scene: Node2D = load("res://game/boot/coral_level_%02d.tscn" % phase).instantiate()
			scene.progress = LevelProgress.new(save)
			scene.collection_progress = CollectionProgress.new(save + ".collection")
			root.add_child(scene)
			current_scene = scene
			scene.settings.menu_reduced_motion = true
			scene.settings.left_handed = dims.x == 640
			scene._apply_settings()
			scene.touch.refresh()
			var stage := scene.stage as CoralStage
			var entry: Vector2 = stage.DEFINITION.secret_grove
			var bed: float = [255.0,330.0,332.0][phase-1]
			await _ticks(30)
			await _sample(scene, entry+Vector2(-45,0), entry+Vector2(190,100), "%d-%d-entry" % [dims.x,phase])
			await _sample(scene, entry+Vector2(820,bed), entry+Vector2(870,140), "%d-%d-secret" % [dims.x,phase])
			await _sample(scene, entry+Vector2(1200,bed), entry+Vector2(1320,100), "%d-%d-exit" % [dims.x,phase])
			if not stage.shelters.is_empty():
				var point: Vector2 = stage.shelters[0]
				await _sample(scene, point+Vector2(0,52),point,"%d-%d-refuge" % [dims.x,phase])
			await AUDIO.retire_scene(self,scene)
			await _ticks(4)
	print("CORAL CONTORNOS: ",count," capturas, ",errors," fallos")
	quit(0 if count==24 and errors==0 else 1)

func _ticks(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame

func _sample(scene: Node2D, foot: Vector2, camera_point: Vector2, title: String) -> void:
	var hero: DiegoPlayer = scene.player
	hero.respawn(foot)
	await _ticks(9)
	var camera: Camera2D = scene._camera
	scene.set_process(false)
	var before: Vector2 = camera.zoom
	camera.zoom = Vector2.ONE * (0.74 if root.size.x==640 else 1.0)
	camera.position = camera_point
	camera.force_update_scroll()
	scene.backdrop.camera_x = camera.get_screen_center_position().x
	scene.backdrop.camera_y = camera.get_screen_center_position().y
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_png(folder.path_join(title+".png")) != OK:
		errors += 1
	else:
		count += 1
	print(title, " pie=", hero.position, " salud=", hero.health, " cam=",camera.get_screen_center_position()," zoom=",camera.zoom," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	camera.zoom=before
	scene.set_process(true)
	scene._camera_look_reset=true

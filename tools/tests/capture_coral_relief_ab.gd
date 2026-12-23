extends SceneTree
## Capturas A/B del escenario jugable real. La única intervención es la
## cámara editorial fija: Diego permanece en su lugar de entrada. No se
## teletransporta ni se alteran estados de juego/IA/colisión.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const TARGETS := [Vector2(6800,850), Vector2(9840,1100), Vector2(15988,1250)]
var folder := ""
var count := 0
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _ticks(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	if OS.get_cmdline_user_args().is_empty():
		push_error("Indica directorio de destino de capturas después de --")
		quit(2)
		return
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0, true)
	var phases := [2] if OS.has_environment("CORAL_RELIEF_AB_PECIO") else [1,2,3]
	var expected := phases.size()*2
	for dims: Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size = dims
		root.content_scale_size = dims
		for phase in phases:
			seed(12345+phase)
			var save := "user://coral-relief-visual-%d-%d-%d" % [OS.get_process_id(),dims.x,phase]
			var scene: Node2D = (load("res://game/boot/coral_level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.progress = LevelProgress.new(save)
			scene.collection_progress = CollectionProgress.new(save + ".collection")
			root.add_child(scene)
			current_scene = scene
			scene.settings.menu_reduced_motion = true
			scene.settings.left_handed = dims.x == 640
			scene._apply_settings()
			scene.touch.refresh()
			await _ticks(30)
			var camera: Camera2D = scene._camera
			scene.set_process(false)
			camera.position_smoothing_enabled = false
			camera.limit_bottom = 10000000
			camera.limit_top = -10000000
			camera.zoom = Vector2.ONE * (0.74 if dims.x == 640 else 1.0)
			camera.position = TARGETS[phase-1]
			camera.force_update_scroll()
			scene.backdrop.camera_x = camera.get_screen_center_position().x
			scene.backdrop.camera_y = camera.get_screen_center_position().y
			await process_frame
			await RenderingServer.frame_post_draw
			var title := "%d-2-%d" % [dims.x,phase]
			var image := root.get_texture().get_image()
			if image == null or image.save_png(folder.path_join(title+".png")) != OK:
				errors += 1
			else:
				count += 1
			print("CORAL AB ",title," cota=",camera.get_screen_center_position()," zoom=",camera.zoom," Diego sin mover=",scene.player.position," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			await CLEAN.retire_scene(self,scene)
			await _ticks(4)
	await CLEAN.flush(self)
	print("CORAL AB CAPTURA ",count,"/",expected,", fallos=",errors)
	quit(0 if count==expected and errors==0 else 1)

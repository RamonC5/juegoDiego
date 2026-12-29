extends SceneTree
## Fotografías editoriales de las escenas de campaña. Se coloca al nadador
## bajo control de la sonda únicamente para comparar el mismo encuadre; no
## es una partida ni un recorrido de victoria. No modifica colisiones ni fauna.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var folder := OS.get_environment("CORAL_ARTE_V3_OUT")
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _snapshot(scene: Node2D, pos: Vector2, filename: String, dims: Vector2i) -> void:
	# El encuadre usa el contexto real del héroe. El modo espejo compacto
	# muestra el margen existente de los dos controles de acción.
	var hero: DiegoPlayer = scene.player
	var is_seam := filename.ends_with("-costa")
	if is_seam:
		hero.set_physics_process(false)
	else:
		# Entrada real al medio y brazada física, no se asigna una pose del
		# atlas. Congelar la sonda después permite comparar ambos encuadres.
		hero.set_physics_process(true)
		hero.respawn(pos + Vector2(-53.0,40.0))
		await _ticks(4) # Entrar de verdad en CoralWater antes de ordenar brazada.
		if not hero.controls.swimming:
			errors += 1
			push_error("Entrada editorial fuera del agua: "+filename)
		Input.action_press("move_right")
		hero.controls.set_virtual_swim_direction(Vector2(1.0,0.10))
		await _ticks(19)
		hero.set_physics_process(false)
		Input.action_release("move_right")
		hero.controls.set_virtual_swim_direction(Vector2.ZERO)
		hero.invulnerability = 0.0
	var story := (scene.stage as Node).get_node_or_null("TutiStoryTrail")
	if story != null and story.notice_visible():
		# Foto editorial una vez expirado el texto previsto de 4,8 s;
		# se avanza sólo su reloj. HUD, fauna y mandos siguen visibles.
		story.get("_banner")._process(4.81)
	await _ticks(3)
	var camera: Camera2D = scene._camera
	scene.set_process(false)
	camera.position_smoothing_enabled = false
	camera.limit_bottom = 10000000
	camera.limit_top = -10000000
	camera.position = pos - Vector2(0,37)
	camera.zoom = Vector2.ONE * (0.76 if dims.x == 640 else 1.0)
	camera.reset_smoothing()
	camera.force_update_scroll()
	scene.backdrop.camera_x = camera.get_screen_center_position().x
	scene.backdrop.camera_y = camera.get_screen_center_position().y
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var code := image.save_webp(folder.path_join(filename + ".webp"),true,0.89) if image != null else ERR_UNAVAILABLE
	errors += int(code != OK)
	print("CORAL_REFUGIO ",filename," pos=",pos," centro=",camera.get_screen_center_position()," draw=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _run() -> void:
	if DisplayServer.get_name() == "headless" or folder.is_empty():
		push_error("Requiere OpenGL y CORAL_ARTE_V3_OUT")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	for dims: Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size = dims
		root.content_scale_size = dims
		for phase in range(1,4):
			seed(86271 + phase)
			var save := "user://coral-refugios-v3-%d-%d-%d" % [OS.get_process_id(),dims.x,phase]
			var scene: Node2D = (load("res://game/boot/coral_level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.progress = LevelProgress.new(save)
			scene.collection_progress = CollectionProgress.new(save + ".collection")
			root.add_child(scene)
			current_scene = scene
			scene.settings.show_touch = true
			scene.settings.menu_reduced_motion = dims.x == 640
			scene.settings.left_handed = dims.x == 640
			scene._apply_settings()
			scene.touch.refresh()
			await _ticks(12)
			var stage := scene.stage as CoralStage
			var pos: Vector2 = stage.shelters[0]
			# Revisar los refugios a distintas profundidades y la instalación
			# montada en la rueda de 2-2 (sin ocultar el mecanismo funcional).
			await _snapshot(scene,pos,"2-%d-%d-refugio" % [phase,dims.x],dims)
			if phase == 2:
				await _snapshot(scene,stage.shelters[-1],"2-2-%d-esclusa" % dims.x,dims)
				# Costura real de la arena contigua y la caliza del pecio secreto.
				await _snapshot(scene,Vector2(27905.0,757.0),"2-2-%d-costa" % dims.x,dims)
			for i in range(stage.shelters.size()):
				var p: Vector2 = stage.shelters[i]
				var water := stage.water_at(p.x)
				if dims.x == 1280:
					print("SITIO ",phase,"#",i," ",p," lecho=",water.floor_y_at(p.x) if water else -1.0)
			await CLEAN.retire_scene(self,scene)
			await _ticks(3)
	await CLEAN.flush(self)
	quit(1 if errors > 0 else 0)

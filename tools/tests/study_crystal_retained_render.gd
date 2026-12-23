extends SceneTree
## Microperfil de presentation: fixture a cámara/pie idénticos y controles reales.
## No es una partida humana ni medición de FPS en teléfono.
var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var sizes := [Vector2i(1280,720), Vector2i(640,360)]
var checks := 0
var failures := 0

func _initialize():
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("OK " if ok else "FALLO ",label)

func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw

func _set_camera(at: Vector2) -> void:
	# Solo el microperfil fija la cámara al mismo rectángulo. Jugabilidad y
	# física siguen activas. La prueba de cámara normal se hace aparte.
	main.set_process(false)
	main._camera.position = at
	main._camera.reset_smoothing()
	main._camera.force_update_scroll()

func _run():
	var output := OS.get_environment("CRISTAL_RENDER_DIR")
	# Un microperfil no debe abrir o escribir la partida real. Se exige
	# un directorio de datos aislado, y no sustituir capturas anteriores.
	if not output.is_absolute_path() or OS.get_user_data_dir().get_base_dir().simplify_path() != output.path_join("data").simplify_path():
		push_error("CRISTAL_RENDER_DIR absoluto y XDG_DATA_HOME=$CRISTAL_RENDER_DIR/data son obligatorios.")
		quit(2)
		return
	for size in sizes:
		for label: String in ["bridge-idle", "bridge-reduced-idle", "geode-idle", "fork-idle"]:
			if FileAccess.file_exists(output.path_join("%s-%d.webp" % [label, size.x])):
				push_error("Use un directorio nuevo; no sustituir capturas de una medición anterior.")
				quit(2)
				return
	for size in sizes:
		root.size = size
		root.content_scale_size = size
		main = load("res://game/boot/campaign/world_05/level_02.tscn").instantiate()
		main.collection_progress = CollectionProgress.new("user://crystal-retained-%d-%d" % [OS.get_process_id(),size.x])
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		# Fixture de lectura: aislar combate para posiciones idénticas.
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _wait_frames(12)
		var bridge = stage.bridges[0]
		bridge.restore_open()
		_set_camera(bridge.position + Vector2(95,-65))
		hero.respawn(bridge.to_global(bridge.shore_point(1)))
		var max_error := 0.0
		for sample in 75:
			await _wait_frames(1)
			if bridge.has_method("art_surface"):
				for i in bridge.decks.size():
					max_error = maxf(max_error, bridge.art_surface(i).position.distance_to(bridge.support_rect(i).position))
		_check(bridge.pulse_count == 1 and bridge.support_rect(1).position.y < -60.0,"primer pulso y cota real")
		if bridge.has_method("art_surface"):
			_check(max_error < 0.02,"error máximo de transform dibujo/collider %.5f px" % max_error)
		else:
			print("BASE sin CanvasItem hijo: error de transform no medido")
		await _sample(bridge,"bridge-idle",size,100)
		# Repetir con movimiento reducido, la física no desaparece.
		main.settings.menu_reduced_motion = true
		hero.reduced_actor_motion = true
		bridge.restore_open()
		hero.respawn(bridge.to_global(bridge.shore_point(1) + Vector2(-107,0)))
		await _wait_frames(9)
		hero.controls.set_virtual_axis(0.7)
		for tick in 78:
			await _wait_frames(1)
			if absf(hero.position.x - (bridge.position.x - 74.0)) < 14.0:
				break
		hero.controls.clear_virtual()
		await _wait_frames(75)
		_check(bridge.pulse_count == 1 and bridge.support_rect(1).position.y < -60.0,"pulso reducido conserva altura")
		await _sample(bridge,"bridge-reduced-idle",size,90)
		var room = stage.get_node("CrystalResonance")
		hero.reduced_actor_motion = false
		main.settings.menu_reduced_motion = false
		_set_camera(room.position + Vector2(-385,-125))
		hero.respawn(room.position + Vector2(-390,0))
		await _wait_frames(30)
		_check(room.progress == 0,"geoda sin nota falsa en espacio neutro")
		await _sample(room,"geode-idle",size,90)
		var fork = stage.get_node("CrystalEchoFork")
		_set_camera(fork.position + Vector2(317,470))
		hero.respawn(fork.to_global(fork.pad_points[0]))
		await _wait_frames(85)
		_check(fork.pulse_count == 1 and fork.second.collision_layer == 0,"desvío espera contacto de segunda figura")
		await _sample(fork,"fork-idle",size,90)
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
	print("RETAINED CRISTAL: ",checks," checks ",failures," failures")
	quit(0 if failures == 0 else 1)

func _sample(node: Node, label: String, size: Vector2i, frames: int) -> void:
	var before: int = node.art_redraw_count
	var child_before := int(node.get("piece_redraw_count")) if "piece_redraw_count" in node else (int(node.get("sign_redraw_count")) if "sign_redraw_count" in node else (int(node.get("plate_redraw_count")) if "plate_redraw_count" in node else 0))
	var draws: Array[int] = []
	var objects: Array[int] = []
	for i in frames:
		await _wait_frames(1)
		draws.append(roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		objects.append(roundi(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	var child_after := int(node.get("piece_redraw_count")) if "piece_redraw_count" in node else (int(node.get("sign_redraw_count")) if "sign_redraw_count" in node else (int(node.get("plate_redraw_count")) if "plate_redraw_count" in node else 0))
	if "piece_redraw_count" in node or "sign_redraw_count" in node or "plate_redraw_count" in node:
		_check(node.art_redraw_count - before <= 1 and child_after - child_before <= 1, "%s: arte retenido tras completar el pulso" % label)
	draws.sort()
	objects.sort()
	print("PROFILE ",label," size=",size," pos=",hero.position," cam=",main._camera.get_screen_center_position()," frames=",frames," parent_redraws=",node.art_redraw_count-before," child_redraws=",child_after-child_before," calls_median/p95=",draws[frames/2],"/",draws[mini(frames-1,floori(frames*0.95))]," objects=",objects[frames/2])
	var output := OS.get_environment("CRISTAL_RENDER_DIR")
	if not output.is_empty() and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_webp(output + "/%s-%d.webp" % [label,size.x],false,0.9)

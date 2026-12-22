extends "res://tools/tests/capture_revision_diego.gd"
## Tiempo real de cuadros con movimiento/cámara, NO usa --fixed-fps.
## Son trayectos locales compartidos, no la prueba 30/60 de las soluciones.
## Deja los actores, su animación y escenario activos. Las entradas virtuales
## son constantes para comparar el mismo recorrido, no para afirmar tacto real.

const WALK_SITES := {
	"world_01_level_02": {"name":"cerca-del-tronco", "start":7930.0, "end":8275.0, "y":600.0, "axis":1.0, "crouch":true},
	"world_08_level_01": {"name":"banco-antes-de-descenso", "start":14730.0, "end":14869.0, "y":600.0, "axis":0.34, "crouch":false},
	"world_08_level_02": {"name":"antes-de-la-bandeja", "start":19550.0, "end":19690.0, "y":600.0, "axis":0.34, "crouch":false},
	"world_08_level_03": {"name":"antes-de-la-escoria-baja", "start":23686.0, "end":23822.0, "y":600.0, "axis":0.34, "crouch":false},
}
const ATTEMPTS := 3
const WARM_FRAMES := 30


func _run() -> void:
	if _forced_clock_requested():
		push_error("Rendimiento de marcha: prohibido --fixed-fps o --write-movie.")
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		push_error("Rendimiento de marcha: hace falta render visible-GPU o llvmpipe.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Falta la carpeta de resultados.")
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) != OK:
		quit(2)
		return
	results = FileAccess.open(out.path_join("marcha.jsonl"), FileAccess.WRITE)
	if results == null:
		quit(2)
		return
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(REPEATABLE_SEED)
	var progress := LevelProgress.new("user://marcha-ritmo-%d" % OS.get_process_id())
	var book := CollectionProgress.new("user://progreso-marcha-ritmo-%d" % OS.get_process_id())
	book.collected["world_01_level_01/leaf/310/551"] = {"level":"world_01_level_01", "kind":"leaf"}
	var focus := OS.get_environment("RITMO_MARCHA_ID")
	if not focus.is_empty() and not WALK_SITES.has(focus):
		push_error("No existe el tramo de marcha " + focus)
		quit(2)
		return
	for id in WALK_SITES:
		if not focus.is_empty() and id != focus:
			continue
		var path := ForestAdventureCatalog.scene_for(id, progress)
		var start := Time.get_ticks_usec()
		var pack := load(path) as PackedScene
		if pack == null:
			push_error("Escena de marcha no cargada: %s." % id)
			failed += 1
			continue
		var level := pack.instantiate() as Node2D
		level.collection_progress = book
		root.add_child(level)
		current_scene = level
		await RenderingServer.frame_post_draw
		var first_frame := (Time.get_ticks_usec() - start) / 1000.0
		level.settings.show_touch = true
		level.settings.menu_reduced_motion = false
		level.settings.automatic_run = false
		level._apply_settings()
		level.touch.refresh()
		var trail: Node = level.stage.get_node_or_null("TutiStoryTrail")
		if is_instance_valid(trail):
			trail.set_physics_process(false)
			trail.get("_banner").hide()
		for i in range(1, ATTEMPTS + 1):
			await _walk_profile(level, id, first_frame, i, WALK_SITES[id])
		level.queue_free()
		for i in 3:
			await process_frame
	await CLEANUP.flush(self)
	results.close()
	print("MARCHA REAL: %d muestras, %d fallos." % [profiled, failed])
	quit(int(failed > 0))


func _walk_profile(scene: Node2D, id: String, first_frame: float, attempt: int, config: Dictionary) -> void:
	var stage := scene.stage as ForestStage
	var hero := scene.player as DiegoPlayer
	hero.controls.clear_virtual()
	hero.respawn(Vector2(config.start, config.y - 6.0))
	for i in 10:
		await physics_frame
	for i in WARM_FRAMES:
		await RenderingServer.frame_post_draw
	if not hero.is_on_floor():
		failed += 1
		push_error("%s no inició la marcha sobre su banco compartido." % id)
		return
	var health := hero.health
	var start_x := hero.position.x
	var start_y := hero.position.y
	var start_t := stage.seconds
	var start_cam: Vector2 = scene._camera.position
	hero.controls.set_virtual_action(&"crouch", bool(config.crouch))
	hero.controls.set_virtual_axis(float(config.axis))
	var ticks := Time.get_ticks_usec()
	var intervals: Array[float] = []
	var calls: Array[float] = []
	var done := false
	var real_began := ticks
	for i in 480:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append((now - ticks) / 1000.0)
		ticks = now
		calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if hero.dead or hero.health != health:
			break
		if hero.position.x >= float(config.end):
			done = true
			break
		if now - real_began > 14_000_000:
			break
	hero.controls.clear_virtual()
	var end_cam: Vector2 = scene._camera.position
	intervals.sort()
	var dur := stage.seconds - start_t
	var p95 := intervals[ceili(0.95 * intervals.size()) - 1] if not intervals.is_empty() else INF
	var average := _mean(intervals) if not intervals.is_empty() else INF
	var passed := done and intervals.size() >= 20 and absf(hero.position.y - float(config.y)) < 12.0
	var row := {"escenario":id, "tramo":str(config.name), "intento":attempt, "bien":passed, "muestras":intervals.size(),
		"desde":[start_x,start_y], "hasta":[hero.position.x,hero.position.y], "salud":[health,hero.health],
		"camera_inicio":[start_cam.x,start_cam.y], "camera_fin":[end_cam.x,end_cam.y],
		"medio_ms":snappedf(average,0.01), "p95_ms":snappedf(p95,0.01),
		"max_ms":snappedf(intervals[-1],0.01), "sim_s":snappedf(dur,0.001),
		"real_ms":snappedf((ticks - real_began) / 1000.0,0.01),
		"fps_medio":snappedf(1000.0 / average,0.01), "pct_16_67":snappedf(100.0 * _count_at_most(intervals, 1000.0 / 60.0) / intervals.size(),0.01),
		"resolucion":[root.size.x,root.size.y], "draws_promedio":snappedf(_mean(calls),0.1),
		"texturas_B":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"godot_heap_B":int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"rss_sesion_linux_pico_B":_linux_peak_rss_bytes(), "carga_y_1_frame_ms":snappedf(first_frame,0.01),
		"render":RenderingServer.get_video_adapter_name(), "api":RenderingServer.get_video_adapter_api_version()}
	results.store_line(JSON.stringify(row))
	results.flush()
	print("PERFIL MARCHA ", JSON.stringify(row))
	if passed:
		profiled += 1
	else:
		failed += 1
		push_error("%s no mantuvo el recorrido común en el intento %d; comparar es incorrecto." % [id, attempt])

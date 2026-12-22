extends SceneTree
## Comparison fixture for review of worlds 1, 4 and 8.
## Visual pass: use --fixed-fps 60; opt into real frame measurement with
## --perf and omit --fixed-fps. Every view is a fixed inspection point;
## none of the views is evidence of a complete playthrough.
##
## Example (visible Compatibility display, same command for both worktrees):
## godot --rendering-method gl_compatibility --resolution 1280x720 \
##   --audio-driver Dummy --fixed-fps 60 --path . \
##   --script tools/tests/capture_revision_diego.gd -- /tmp/frames
## godot --rendering-method gl_compatibility --resolution 1280x720 \
##   --audio-driver Dummy --disable-vsync --path . \
##   --script tools/tests/capture_revision_diego.gd -- /tmp/perf --perf

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const SITES := {
	"world_01_level_01": Vector2(525, 600), # Enseñanza: rama y copa sobre suelo.
	"world_01_level_02": Vector2(7485, 510), # Fruto, rama, tronco.
	"world_01_level_03": Vector2(12105, 480), # Nudo alto y red de rescate.
	"world_04_level_01": Vector2(1715, 615), # Hielo y nieve, salida alta.
	"world_04_level_02": Vector2(5650, 615), # Refugio y carámbano.
	"world_04_level_03": Vector2(3420, 535), # Cornisa, carril bajo y transbordador.
	"world_08_level_01": Vector2(25560, 565), # Puente sobre lava.
	"world_08_level_02": Vector2(25790, 565), # Articulación y salida del pistón.
	"world_08_level_03": Vector2(26980, 570), # Dos puentes del aliviadero.
}
const REPEATABLE_SEED := 4526
const WARMUP_FRAMES := 40
const PERF_FRAMES := 120

var out: String
var failed := 0
var images := 0
var profiled := 0
var warm_mode := false
var alert_mode := false
var results: FileAccess


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	warm_mode = "--perf" in args
	alert_mode = "--avisos" in args
	for arg in args:
		if not arg.begins_with("--"):
			out = arg
			break
	if warm_mode and _forced_clock_requested():
		push_error("El perfil real no puede ejecutarse con --fixed-fps ni --write-movie.")
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		push_error("La comparación requiere un render visible (Compatibility), no headless.")
		quit(2)
		return
	if out.is_empty():
		out = "user://revision-diego"
	if warm_mode and alert_mode:
		push_error("Perf y avisos son pases distintos.")
		quit(2)
		return
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if err != OK:
		push_error("No se pudo crear el directorio de evidencia: %s (%d)." % [out, err])
		quit(2)
		return
	results = FileAccess.open(out.path_join("medidas.jsonl" if warm_mode else ("avisos.jsonl" if alert_mode else "encuadres.jsonl")), FileAccess.WRITE)
	if results == null:
		push_error("No se pudieron abrir los resultados.")
		quit(2)
		return
	seed(REPEATABLE_SEED)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	if warm_mode:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var book := CollectionProgress.new("user://revision-diego-%d" % OS.get_process_id())
	# Quitamos solo la invitación inaugural de guardarropa, que se activa con 0 hojas,
	# no el HUD, los controles de toque, ni las ayudas o el inicio de la historia.
	book.collected["world_01_level_01/leaf/310/551"] = {"level": "world_01_level_01", "kind": "leaf"}
	for world in [1, 4, 8]:
		for level: Dictionary in ForestAdventureCatalog.levels_for("world_%02d" % world):
			var id := str(level.id)
			if not SITES.has(id) or (alert_mode and id not in ["world_01_level_03", "world_04_level_02", "world_08_level_03"]):
				continue
			var start := Time.get_ticks_usec()
			var pack := load(level.scene) as PackedScene
			if pack == null:
				push_error("No se abrió %s." % id)
				failed += 1
				continue
			var scene := pack.instantiate() as Node2D
			scene.collection_progress = book
			root.add_child(scene)
			current_scene = scene
			await RenderingServer.frame_post_draw
			var first_frame := (Time.get_ticks_usec() - start) / 1000.0
			if alert_mode:
				await _alert_sequence(scene, id)
			else:
				await _sample_adventure(scene, id, first_frame)
			scene.queue_free()
			for i in 3:
				await process_frame
	await CLEANUP.flush(self)
	results.close()
	print("REVISIÓN DIEGO: %d capturas, %d perfiles, %d fallos." % [images, profiled, failed])
	quit(1 if failed > 0 else 0)


func _sample_adventure(scene: Node2D, id: String, first_frame: float) -> void:
	var stage := scene.stage as ForestStage
	var data := stage.DEFINITION
	var hero := scene.player as DiegoPlayer
	scene.settings.show_touch = true
	scene.settings.menu_reduced_motion = false
	scene._apply_settings()
	scene.touch.refresh()
	# Personaje puesto a pie fijo: encuadre idéntico, cámara y parallax normales.
	# Animaciones y escenas NO se pausan; los nueve perfiles son en contexto renderizado.
	hero.set_physics_process(false)
	var opening := stage.get_node_or_null("TutiStoryTrail")
	var labels := ["01-inicio", "02-tercio", "03-mitad", "04-ultimo", "05-meta", "06-mecanismo", "07-especial"]
	var points: Array[Vector2] = [
		data.spawn,
		_authored_ground(data, data.spawn.lerp(data.goal, 0.3333)),
		_authored_ground(data, data.spawn.lerp(data.goal, 0.5)),
		_authored_ground(data, data.spawn.lerp(data.goal, 0.6667)),
		_authored_ground(data, data.goal - Vector2(220, 0)),
		SITES[id],
		_special_view(data),
	]
	if warm_mode:
		_place(hero, points[5])
		if is_instance_valid(opening):
			opening.set_physics_process(false)
			opening.get("_banner").hide()
		for i in WARMUP_FRAMES:
			await RenderingServer.frame_post_draw
		await _profile(scene, id, first_frame, hero.position)
		return
	for i in labels.size():
		if i == 1 and is_instance_valid(opening):
			# Solo examinamos solapamiento narrativo en la toma inicial.
			opening.set_physics_process(false)
			opening.get("_banner").hide()
		_place(hero, points[i])
		for settle in 5:
			await RenderingServer.frame_post_draw
		var view := root.get_texture().get_image()
		var label: String = id + "-" + labels[i]
		var code := view.save_webp(out.path_join(label + ".webp"), true, 0.87) if view != null else ERR_UNAVAILABLE
		if code != OK:
			failed += 1
			push_error("Captura fallida %s: %d." % [label, code])
		else:
			images += 1
			results.store_line(JSON.stringify({
				"punto": label,
				"resolucion": [view.get_width(), view.get_height()],
				"personaje": [hero.position.x, hero.position.y],
				"camera": [scene._camera.position.x, scene._camera.position.y],
			}))


func _alert_sequence(scene: Node2D, id: String) -> void:
	var stage := scene.stage as ForestStage
	var hero := scene.player as DiegoPlayer
	scene.settings.show_touch = true
	scene.settings.menu_reduced_motion = false
	scene._apply_settings()
	scene.touch.refresh()
	# Arranques locales en los tres mecanismos reales. Aislamos solo la fauna
	# general; la amenaza del mecanismo sigue su lógica física.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await _physics_ticks(6)
	match id:
		"world_01_level_03":
			await _alert_canopy(stage, hero, id)
		"world_04_level_02":
			await _alert_ice(stage, hero, id)
		"world_08_level_03":
			await _alert_volcano(stage, hero, id)


func _alert_canopy(stage: ForestStage, hero: DiegoPlayer, id: String) -> void:
	var cross: Node2D = stage.get_meta(&"forest_canopy_crossing", null)
	if cross == null:
		_alert_error(id, "cruce")
		return
	var route: Node2D = stage.get_node_or_null("ForestSpringRoute")
	if route == null:
		_alert_error(id, "rama")
		return
	var branch: ForestSpringBranch = route.get("branches")[1]
	hero.respawn(branch.rest_position - Vector2(0, 15))
	await _physics_ticks(8)
	var warned := false
	var late_warning := false
	for i in 190:
		await physics_frame
		var state := int(cross.get("state"))
		var elapsed := float(cross.get("elapsed"))
		if not warned and state == 1 and elapsed >= 0.44:
			warned = true
			await _alert_shot(id + "-aviso", state, elapsed, hero)
		if warned and not late_warning and state == 1 and elapsed >= 0.78:
			late_warning = true
			await _alert_shot(id + "-aviso-tarde", state, elapsed, hero)
		if late_warning and state == 2 and elapsed >= 0.24:
			await _alert_shot(id + "-ejecucion", state, elapsed, hero)
			return
	_alert_error(id, "aviso y vuelo en secuencia")


func _alert_ice(stage: ForestStage, hero: DiegoPlayer, id: String) -> void:
	var course := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	if course == null or course.alcoves.size() <= 2:
		_alert_error(id, "carámbano")
		return
	var alcove: Node2D = course.alcoves[2]
	hero.respawn(alcove.position - Vector2(253, 0))
	await _physics_ticks(6)
	var warned := false
	var late_warning := false
	for i in 210:
		await physics_frame
		var state := int(alcove.get("state"))
		var elapsed := float(alcove.get("elapsed"))
		if not warned and state == 1 and elapsed >= 0.38:
			warned = true
			await _alert_shot(id + "-aviso", state, elapsed, hero)
		if warned and not late_warning and state == 1 and elapsed >= 0.51:
			late_warning = true
			await _alert_shot(id + "-aviso-tarde", state, elapsed, hero)
		if late_warning and state == 2 and elapsed >= 0.22:
			await _alert_shot(id + "-ejecucion", state, elapsed, hero)
			return
	_alert_error(id, "aviso y caída en secuencia")


func _alert_volcano(stage: ForestStage, hero: DiegoPlayer, id: String) -> void:
	var bridges: Array = stage.get_meta(&"obsidian_tilting_bridges", [])
	if bridges.size() < 2:
		_alert_error(id, "puente final")
		return
	var bridge: Node2D = bridges[-1]
	var route: Node2D = bridge.get_meta(&"volcan_route")
	var crossing: Node2D = route.get("crossing")
	var valve: Vector2 = crossing.call("valve_position", 1)
	hero.respawn(valve)
	await _physics_ticks(6)
	hero.controls.set_virtual_action(&"crouch", true)
	await _physics_ticks(64)
	hero.controls.clear_virtual()
	if int(crossing.get("mode")) != 1 or not bool(crossing.call("settled")):
		_alert_error(id, "válvula")
		return
	bridge.call("reset_bridge")
	await _physics_ticks(3)
	var local_x := float(bridge.get("span")) * 0.34
	var at: Vector2 = bridge.call("surface_point", local_x)
	var deck: AnimatableBody2D = bridge.get("deck_body")
	hero.respawn(at - Vector2(0, 27))
	var landed := false
	for i in 35:
		await physics_frame
		if hero.is_on_floor():
			for j in hero.get_slide_collision_count():
				if hero.get_slide_collision(j).get_collider() == deck:
					landed = true
		if landed:
			break
	if not landed:
		_alert_error(id, "contacto en el tablero")
		return
	var warned := false
	var late_warning := false
	for i in 200:
		var here := deck.to_local(hero.global_position).x
		hero.controls.set_virtual_axis(clampf((local_x - here) * 0.070, -0.8, 0.8))
		await physics_frame
		var warning := float(bridge.get("warning_progress"))
		var failed_anchor := bool(bridge.get("anchor_broken"))
		if not warned and not failed_anchor and warning >= 0.44:
			warned = true
			await _alert_shot(id + "-aviso", 1, warning, hero)
		if warned and not late_warning and not failed_anchor and warning >= 0.78:
			late_warning = true
			await _alert_shot(id + "-aviso-tarde", 1, warning, hero)
		if late_warning and failed_anchor:
			await _physics_ticks(3)
			await _alert_shot(id + "-ejecucion", 2, warning, hero)
			hero.controls.clear_virtual()
			return
	hero.controls.clear_virtual()
	_alert_error(id, "aviso y rotura en secuencia")


func _alert_error(id: String, condition: String) -> void:
	failed += 1
	push_error("Aviso no capturado %s (%s)." % [id, condition])


func _alert_shot(label: String, state: int, cue_progress: float, hero: DiegoPlayer) -> void:
	await RenderingServer.frame_post_draw
	var view := root.get_texture().get_image()
	if view == null or view.save_webp(out.path_join(label + ".webp"), true, 0.87) != OK:
		_alert_error(label, "captura")
		return
	images += 1
	view.adjust_bcs(1.0, 1.0, 0.0)
	if view.save_webp(out.path_join(label + "-gris.webp"), true, 0.87) != OK:
		_alert_error(label, "captura sin color")
		return
	images += 1
	results.store_line(JSON.stringify({
		"punto": label,
		"estado": state,
		"tiempo_o_progreso": cue_progress,
		"personaje": [hero.position.x, hero.position.y],
		"resolucion": [view.get_width(), view.get_height()],
	}))


func _physics_ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _authored_ground(data: ForestLevelDefinition, aim: Vector2) -> Vector2:
	# La configuración de terreno de las fases no cambia con el arte dinámico.
	var best := INF
	var at := aim
	for bank: Rect2 in data.ground_sections:
		if bank.size.x < 52.0:
			continue
		var candidate := Vector2(clampf(aim.x, bank.position.x + 23.0, bank.end.x - 23.0), bank.position.y)
		var cost := absf(candidate.x - aim.x) + 0.4 * absf(candidate.y - aim.y)
		if cost < best:
			best = cost
			at = candidate
	return at


func _special_view(data: ForestLevelDefinition) -> Vector2:
	# Mirar a unos pasos de la entrada, no confundir la llave obligatoria con
	# el contenido opcional del mundo. Solo si no hay secreto ni fragmento
	# mostramos la zona especial que conduce a la segunda llave de la fase.
	for spot: Vector2 in [data.secret_grove, data.canopy_secret]:
		if spot.x >= 0.0:
			return spot - Vector2(70.0, 0.0)
	if not data.fragment_positions.is_empty():
		return data.fragment_positions[0] - Vector2(70.0, 0.0)
	return _authored_ground(data, data.key_positions[1])


func _place(hero: DiegoPlayer, point: Vector2) -> void:
	hero.position = point
	hero.velocity = Vector2.ZERO
	hero.invulnerability = 0.0
	hero.reset_physics_interpolation()
	hero.queue_redraw()


func _profile(scene: Node2D, id: String, first_frame: float, point: Vector2) -> void:
	var frame_ms: Array[float] = []
	var draw_calls: Array[float] = []
	var peak_scene_heap := 0
	var peak_video_mem := 0
	var peak_tex_mem := 0
	var start := Time.get_ticks_usec()
	for i in PERF_FRAMES:
		await RenderingServer.frame_post_draw
		var stop := Time.get_ticks_usec()
		frame_ms.append((stop - start) / 1000.0)
		start = stop
		draw_calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		peak_scene_heap = maxi(peak_scene_heap, int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		peak_video_mem = maxi(peak_video_mem, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		peak_tex_mem = maxi(peak_tex_mem, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	frame_ms.sort()
	draw_calls.sort()
	var mean := _mean(frame_ms)
	var record := {
		"nivel": id,
		"punto": [point.x, point.y],
		"camera": [scene._camera.position.x, scene._camera.position.y],
		"resolucion": [root.size.x, root.size.y],
		"render": RenderingServer.get_video_adapter_name(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"muestras": frame_ms.size(),
		"fps_promedio": snappedf(1000.0 / mean, 0.01),
		"fps_min_inst": snappedf(1000.0 / frame_ms[-1], 0.01),
		"frame_ms_promedio": snappedf(mean, 0.01),
		"frame_ms_p50": snappedf(frame_ms[frame_ms.size() / 2], 0.01),
		"frame_ms_p95": snappedf(frame_ms[ceili(0.95 * frame_ms.size()) - 1], 0.01),
		"frame_ms_max": snappedf(frame_ms[-1], 0.01),
		"muestras_en_16_67_ms_pct": snappedf(100.0 * _count_at_most(frame_ms, 1000.0 / 60.0) / frame_ms.size(), 0.01),
		"draw_calls_promedio": snappedf(_mean(draw_calls), 0.1),
		"draw_calls_p95": draw_calls[ceili(0.95 * draw_calls.size()) - 1],
		"draw_calls_max": draw_calls[-1],
		"godot_heap_pico_B": peak_scene_heap,
		"video_mem_pico_B": peak_video_mem,
		"texturas_mem_pico_B": peak_tex_mem,
		"rss_sesion_linux_pico_B": _linux_peak_rss_bytes(),
		"carga_y_primer_frame_ms": snappedf(first_frame, 0.01),
	}
	profiled += 1
	results.store_line(JSON.stringify(record))
	print("PERFIL ", JSON.stringify(record))


func _mean(samples: Array[float]) -> float:
	var aggregate := 0.0
	for measurement in samples:
		aggregate += measurement
	return aggregate / float(samples.size())


func _count_at_most(sorted_samples: Array[float], limit: float) -> int:
	var count := 0
	for sample in sorted_samples:
		if sample > limit:
			break
		count += 1
	return count


func _forced_clock_requested() -> bool:
	# Godot retira opciones propias, como --fixed-fps, de get_cmdline_args().
	# En Linux verificamos los flags efectivos, no la lista ya filtrada.
	var args := OS.get_cmdline_args()
	if OS.get_name() == "Linux":
		var proc := FileAccess.open("/proc/self/cmdline", FileAccess.READ)
		if proc != null:
			var bytes := proc.get_buffer(16384)
			var begin := 0
			for i in bytes.size():
				if bytes[i] != 0:
					continue
				var arg := bytes.slice(begin, i).get_string_from_utf8()
				if arg == "--":
					break
				args.append(arg)
				begin = i + 1
	return "--fixed-fps" in args or "--write-movie" in args


func _linux_peak_rss_bytes() -> int:
	if OS.get_name() != "Linux":
		return -1
	var status := FileAccess.open("/proc/self/status", FileAccess.READ)
	if status == null:
		return -1
	while not status.eof_reached():
		var line := status.get_line()
		if line.begins_with("VmHWM:"):
			return line.get_slice(":", 1).strip_edges().to_int() * 1024
	return -1

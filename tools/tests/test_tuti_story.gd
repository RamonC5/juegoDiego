extends SceneTree
## Historia integrada, con escenas reales, colisión y movimiento del jugador.
## No utiliza la cuenta/partida del teléfono: los resultados van a un perfil temporal.

const STORY := preload("res://game/features/story/campaign_story.gd")
const ENDING := preload("res://game/boot/campaign_ending.tscn")
const RIBBON := preload("res://game/features/story/story_ribbon.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var scratch := "user://tuti-test-%d.json" % OS.get_process_id()
var captured := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			var rate := arg.trim_prefix("--ticks=").to_int()
			if rate not in [30,60]:
				quit(2)
				return
			Engine.physics_ticks_per_second = rate
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	captured = OS.get_environment("SUPER_DIEGO_TUTI_CAPTURE")
	await _opening()
	await _guardians()
	await _ending()
	if FileAccess.file_exists(scratch):
		DirAccess.remove_absolute(scratch)
	await CLEAN.flush(self)
	print("RESCATE DE TUTI: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _opening() -> void:
	var game: Node2D = load("res://game/boot/main.tscn").instantiate()
	game.set_meta(&"replay_tuti_opening", true)
	root.add_child(game)
	await _step(6)
	var stage: ForestStage = game.stage
	var trail: Node = stage.get_node_or_null("TutiStoryTrail")
	var hero: DiegoPlayer = game.player
	_check(trail != null and trail.opening and not trail.lit, "El farol de Tuti está apagado al comenzar")
	_check(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3, "Farol narrativo no cuenta como tercer guardado")
	if trail != null:
		_check(_same_knot(trail),"Bosque directo presenta la misma cinta, anclada a la madera y sin área de colisión")
		_check(trail._banner.title_label.text=="Tuti","El hablante de la escena abreviada se identifica únicamente como Tuti")
		_check(trail._banner.panel.size.y < 130.0, "El subtítulo no tapa la zona de juego")
		await _capture("01-prologo")
		hero.controls.set_virtual_axis(1.0)
		var count := 0
		while not trail.lit and count < 120:
			await _step(1)
			count += 1
		hero.controls.clear_virtual()
		_check(trail.lit and hero.position.x > stage.DEFINITION.spawn.x + 98.0, "Caminar con el mismo control enciende la luz")
		# El prólogo muestra a Calderón y su aviso durante un intervalo físico
		# (1,24–2,5 s). Una espera fija de 79 frames sólo funciona a 60 FPS;
		# a 30 FPS puede haber terminado la escena antes de comprobarla.
		for i in Engine.physics_ticks_per_second * 2:
			if trail.finished or (trail._calderon.visible and "Calderón" in trail._banner.title_label.text):
				break
			await _step(1)
		_check(trail._calderon.visible and "Calderón" in trail._banner.title_label.text
			and trail._calderon.guardian_id == "calderon" and is_instance_valid(trail._calderon.rig),
			"Calderón aparece con el rig vigente y la misión se enuncia en la escena")
		await _capture("02-calderon")
		for i in Engine.physics_ticks_per_second * 3:
			if trail.finished:
				break
			await _step(1)
		_check(trail.finished and STORY.introduction_seen and stage.active_checkpoint_index < 0 and not stage.completed,
			"El prólogo termina sin tocar progreso, victoria ni guardado")
	await CLEAN.flush(self)
	game.queue_free()
	await _step(4)

	# Entrada real después de terminar u omitir Mundo 0: el indicador
	# narrativo se lee antes de que _ready instale el primer mojón.
	var marker_path := "user://tuti-test-marker-%d.cfg"%OS.get_process_id()
	STORY.mark_prologue_seen(marker_path)
	var seen: Node2D = load("res://game/boot/main.tscn").instantiate()
	root.add_child(seen)
	await _step(6)
	var next: Node = seen.stage.get_node_or_null("TutiStoryTrail")
	_check(next!=null and not next.opening and not is_instance_valid(next._calderon) and _same_knot(next),
		"Entrar en 1-1 tras el prólogo no vuelve a secuestrar a Tuti: deja el mojón con la misma cinta")
	await _capture("02b-mojon-despues")
	await CLEAN.flush(self)
	seen.queue_free()
	await _step(4)
	if FileAccess.file_exists(marker_path): DirAccess.remove_absolute(marker_path)

	var old: Node2D = load("res://game/boot/main.tscn").instantiate()
	root.add_child(old)
	await _step(3)
	var existing: Node = old.stage.get_node_or_null("TutiStoryTrail")
	if existing != null:
		existing.free()
	STORY.introduction_seen = false
	old.progress = LevelProgress.new(scratch)
	old.progress.record_completion("world_01_level_01", {"keys": 3, "seconds": 51.0})
	STORY.install(old)
	var archived: Node = old.stage.get_node_or_null("TutiStoryTrail")
	_check(archived != null and not archived.opening, "La partida antigua entra directamente en Bosque")
	_check(_same_knot(archived) and not is_instance_valid(archived._calderon),
		"La señal permanece sin reproducir el secuestro para una partida ya iniciada")
	await _step(3)
	await _capture("02c-perfil-antiguo")
	await CLEAN.flush(self)
	old.queue_free()
	await _step(4)

	var replay: Node2D = load("res://game/boot/main.tscn").instantiate()
	replay.set_meta(&"replay_tuti_opening", true)
	root.add_child(replay)
	await _step(4)
	var skip: Node = replay.stage.get_node_or_null("TutiStoryTrail")
	_check(skip != null and skip._banner.skip_button.visible, "Prólogo rejugable y omisible de inmediato")
	if skip != null:
		skip._banner.skip_button.pressed.emit()
		_check(skip.finished and not skip._banner.skip_button.visible and replay.player.controls.enabled,
			"Omitir conserva el control y la misión")
		_check(_same_knot(skip) and skip._banner.title_label.text=="Rescata a Tuti",
			"Al omitir se mantiene la pista y el objetivo canónico")
	await CLEAN.flush(self)
	replay.queue_free()
	await _step(4)


func _same_knot(trail: Node2D) -> bool:
	if not is_instance_valid(trail) or not is_instance_valid(trail.ribbon) or not trail.ribbon.is_visible_in_tree():
		return false
	var knot: Sprite2D = trail.ribbon
	return (knot.texture!=null and knot.texture.resource_path==RIBBON.PATH and
		knot.offset == -RIBBON.KNOT and
		knot.global_position.distance_to(trail._lamp.to_global(Vector2(78,70)-Vector2(96,220)))<0.05 and
		knot.get_child_count()==0)


func _guardians() -> void:
	var profile := LevelProgress.new(scratch)
	for w in range(1,9):
		var id := "world_%02d" % w
		var route: String = ForestAdventureCatalog.levels_for(id).back().scene
		var game: Node2D = load(route).instantiate()
		root.add_child(game)
		game.progress = profile
		var stage: ForestStage = game.stage
		await _step(3)
		_check(stage.get_node_or_null("TutiStoryPayoff") == null, id + ": el mundo sigue cerrado antes del jefe")
		STORY.guardian_victory(game)
		_check(stage.get_node_or_null("TutiStoryPayoff") == null, id + ": no se activa con un intento")
		# Las suites de combate ganan con objetos físicos; esta provoca solo
		# la señal terminal para probar la integración de presentación.
		stage.boss.defeated.emit()
		await _step(3)
		var payoff: Node = stage.get_node_or_null("TutiStoryPayoff")
		_check(payoff != null and payoff.world_number == w and profile.is_completed(id + "_boss"),
			id + ": victoria auténtica para el nivel activa su escena de camino")
		if payoff != null:
			var first := payoff.get_instance_id()
			STORY.guardian_victory(game)
			_check(stage.get_node("TutiStoryPayoff").get_instance_id() == first,
				id + ": no crea una segunda escena ni repite la victoria")
		await CLEAN.flush(self)
		game.queue_free()
		await _step(4)
		paused = false


func _ending() -> void:
	var profile := LevelProgress.new(scratch)
	var without_boss := LevelProgress.new()
	without_boss.levels.clear()
	var gated: Control = ENDING.instantiate()
	gated.progress = without_boss
	root.add_child(gated)
	await _step(6)
	_check(not is_instance_valid(gated) and current_scene.scene_file_path.ends_with("entrance.tscn"),
		"El final directo regresa al mapa si Calderón no se ha vencido")
	current_scene.queue_free()
	await _step(3)
	_check(STORY.objective_for_map(profile) == "Rescata a Tuti · Final disponible" and not profile.is_completed(STORY.RESCUE_ID),
		"Un perfil antiguo con los ocho jefes tiene final disponible, no rescate inventado")
	var entrance: Control = load("res://game/boot/entrance.tscn").instantiate()
	entrance.initial_page = &"map"
	root.add_child(entrance)
	current_scene = entrance
	entrance.world_map.progress = profile
	entrance.show_map()
	_check(entrance._map_final_button.visible and entrance._map_final_button.text == "Rescatar a Tuti",
		"El mapa permite entrar al final sin repetir Calderón")
	entrance._map_final_button.pressed.emit()
	await _step(5)
	var ending: Control = current_scene
	_check(ending.scene_file_path.ends_with("campaign_ending.tscn") and ending.phase == 0
		and ending.gate.collision_layer == 1, "Tuti espera dentro de un portón que realmente impide el paso")
	var previous_boss: Dictionary = profile.levels["world_08_boss"].duplicate(true)
	ending._settings.classic_touch = true
	ending._settings.legacy_touch_zones = true
	ending._settings.left_handed = false
	ending._settings.show_touch = true
	ending.touch.refresh()
	var finger := Vector2(890, 500)
	var moved_finger := finger + Vector2(130, 0)
	_touch(finger, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = moved_finger
	root.push_input(drag, true)
	var ticks := 0
	var action_count := 0
	var saw_tuti_first := false
	while ending.phase < 3 and ticks < 900:
		await _step(1)
		ticks += 1
		if ending.phase == 1 and ending._banner.panel.visible:
			var name_text: String = ending._banner.panel.accessibility_name
			saw_tuti_first = (
				ending._banner.title_label.text == "Tuti" and name_text.begins_with("Tuti. ")
				and not name_text.to_lower().contains("abuela")
			)
		if ticks == 150:
			await _capture("03-puente")
		if action_count == 0 and ending.hero.position.x >= 817.0:
			_touch(moved_finger, false)
			await _step(36)
			_check(ending.escape.opened == 0 and ending.phase == 2 and ending.hero.position.x < 930.0
				and not profile.is_completed(STORY.RESCUE_ID), "Llegar al vapor no completa la fuga ni acciona la válvula")
			await _valve_tap()
			_check(ending.escape.opened == 1, "Acción clásica acciona de verdad la primera válvula del puente")
			_check(ending._banner.title_label.text == "Tuti" and ending._banner.panel.accessibility_name.begins_with("Tuti. ")
				and not ending._banner.panel.accessibility_name.to_lower().contains("abuela"),
				"El segundo parlamento del desenlace identifica a Tuti también para lector de pantalla")
			await _capture("03b-tuti-valvula")
			_touch(finger, true)
			root.push_input(drag, true)
			action_count += 1
		elif action_count == 1 and ending.hero.position.x >= 1213.0:
			_touch(moved_finger, false)
			await _step(12)
			_check(ending.tuti.position.x < 1295.1 and ending.escape.opened == 1,
				"Tuti espera protegida detrás del segundo chorro")
			await _valve_tap()
			_check(ending.escape.opened == 2, "La segunda válvula despeja el camino físico a los dos")
			_touch(finger, true)
			root.push_input(drag, true)
			action_count += 1
	_touch(moved_finger, false)
	_check(saw_tuti_first,"Tuti se presenta al abrir el portón y el nombre accesible coincide")
	_check(ending.phase == 3 and ending.crossing_ticks > 20 and ending.gate.collision_layer == 0,
		"Tuti abre el portón y Diego pisa el puente de vuelta")
	_check(ending.tuti.position.x >= ending.OUTSIDE - 90.0 and ending.hero.position.x >= ending.OUTSIDE,
		"Tuti acompaña el cruce físicamente hasta tierra firme")
	await _step(12)
	await _capture("04-reencuentro")
	await _step(128)
	_check(ending.phase == 4 and ending.get_viewport().gui_get_focus_owner() == ending.return_button,
		"Reencuentro jugado antes de los créditos y salida visible")
	var reloaded := LevelProgress.new(scratch)
	_check(reloaded.is_completed(STORY.RESCUE_ID) and int(reloaded.levels[STORY.RESCUE_ID].completions) == 1
		and reloaded.levels["world_08_boss"] == previous_boss,
		"El rescate persiste una vez y conserva la victoria anterior intacta")
	ending.return_button.pressed.emit()
	await _step(5)
	_check(current_scene.scene_file_path.ends_with("entrance.tscn"), "Desde créditos se vuelve al mapa")
	current_scene.queue_free()
	await _step(3)

	var replay: Control = ENDING.instantiate()
	replay.progress = reloaded
	root.add_child(replay)
	await _step(4)
	_check(replay.skip_button.visible, "También se puede omitir el desenlace rejugado")
	replay.skip_button.pressed.emit()
	await _step(5)
	_check(replay.phase == 4 and int(LevelProgress.new(scratch).levels[STORY.RESCUE_ID].completions) == 1,
		"Omitir conduce a los créditos; no duplica el rescate")
	replay.queue_free()
	await _step(4)


func _capture(name: String) -> void:
	if captured.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	RenderingServer.force_draw()
	var image := root.get_texture().get_image()
	image.save_png(captured.path_join(name + ".png"))


func _valve_tap() -> void:
	_touch(Vector2(968.0, 495.0), true)
	await _step(4)
	_touch(Vector2(968.0, 495.0), false)
	await _step(7)


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = down
	root.push_input(event, true)

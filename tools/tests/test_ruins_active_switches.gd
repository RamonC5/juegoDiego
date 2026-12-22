extends SceneTree
## Salir y volver por el mapa real durante un mecanismo de Ruinas activo.
## Complementa las rutas completas: focaliza al personaje antes de la
## maniobra para medir liberación, no simula estados del puzzle ni progreso.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var base_map_count := -1
var phase_node_counts := {}
var peak_orphans := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _ticks(count: int) -> void:
	# La física del proyecto se ejecuta a 60 ticks incluso en imagen 30.
	for i in count:
		await physics_frame


func _open_phase(number: int) -> Node2D:
	var menu = current_scene
	if not _check(is_instance_valid(menu) and menu.get("page") == &"map" and is_instance_valid(menu.get("world_map")), "mapa real antes de 3-%d" % number):
		return null
	var button: Button = menu.world_map.world_buttons[2]
	if not _check(not button.disabled and button.visible, "Ruinas disponible en mapa normal"):
		return null
	button.pressed.emit()
	for i in 90:
		await process_frame
		if current_scene is ForestAdventureMenu:
			break
	if not _check(current_scene is ForestAdventureMenu and current_scene.world_id == "world_03", "selector real de Ruinas"):
		return null
	var selector := current_scene as ForestAdventureMenu
	var phase := selector.level_buttons[number - 1]
	if not _check(not phase.disabled, "tarjeta disponible 3-%d" % number):
		return null
	phase.pressed.emit()
	for i in 120:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage:
			break
	if not _check(is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage, "carga aventura desde tarjeta"):
		return null
	await _ticks(8)
	return current_scene as Node2D


func _exercise(number: int, index: int) -> bool:
	var label := "vuelta %d, 3-%d" % [index, number]
	var game := await _open_phase(number)
	if game == null: return false
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	var expected := "world_03_level_%02d" % number
	_check(stage.DEFINITION.level_id == expected and stage.collected_keys.is_empty()
		and not stage.exit_door.is_open, label + ": intento nuevo no regala llaves de otro")
	var count := get_node_count()
	if phase_node_counts.has(number):
		_check(phase_node_counts[number] == count, label + ": mismo número de nodos vivos")
	else:
		phase_node_counts[number] = count
	var mechanism := _mechanism(stage, number)
	if not _check(is_instance_valid(mechanism), label + ": estación jugable real"):
		return false
	var references: Array[WeakRef] = [weakref(game), weakref(stage), weakref(hero), weakref(mechanism)]
	for body: Node in mechanism.find_children("*", "CollisionObject2D", true, false):
		references.append(weakref(body))
	# Esta prueba aísla la actividad del mecanismo de interrupciones de
	# patrulla. Otras suites prueban fauna con máscaras y daño activos.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	if not await _activate_phase(game, mechanism, number, label):
		return false
	game._toggle_pause()
	await _ticks(6)
	var before := _snapshot_mechanism(mechanism, number)
	await _ticks(18)
	_check(paused and before == _snapshot_mechanism(mechanism, number), label + ": pausa congela reloj, óptica y cuerpos en movimiento")
	var map_button: Button
	for node in game.find_children("*", "Button", true, false):
		if node.text == "Mapa de mundos" and node.is_visible_in_tree():
			map_button = node
			break
	if not _check(is_instance_valid(map_button), label + ": botón Mapa en pausa"):
		return false
	await CLEANUP.quiesce_audio(self, game)
	map_button.pressed.emit()
	await _ticks(12)
	await process_frame
	peak_orphans = maxi(peak_orphans, int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	_check(references.all(func(w: WeakRef) -> bool: return w.get_ref() == null),
		label + ": escena, héroe, estación y sus cuerpos liberados")
	_check(not paused and is_instance_valid(current_scene) and current_scene.get("page") == &"map", label + ": regreso al mapa normal")
	_check(get_node_count() == base_map_count, label + ": mapa conserva %d nodos, no %d" % [base_map_count, get_node_count()])
	return true


func _run() -> void:
	root.size = Vector2i(1050, 590)
	root.content_scale_size = root.size
	var entrance = load("res://game/boot/entrance.tscn").instantiate()
	entrance.initial_page = &"map"
	root.add_child(entrance)
	current_scene = entrance
	await _ticks(12)
	base_map_count = get_node_count()
	var order := [1, 2, 3, 3, 2, 1, 1, 2, 3]
	for i in order.size():
		if not await _exercise(order[i], i + 1):
			break
	_check(peak_orphans == 0, "ningún nodo huérfano al abandonar fase activa (%d)" % peak_orphans)
	await CLEANUP.flush(self)
	print("RUINAS CAMBIOS ACTIVOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))


func _mechanism(stage: ForestStage, phase: int) -> Node2D:
	if phase == 1:
		return stage.get_node_or_null("SunRuinsStation") as Node2D
	return stage.get_meta(&"ruins_sand_decision" if phase == 2 else &"ruins_weight_ascent", null) as Node2D


func _activate_phase(game: Node2D, mechanism: Node2D, phase: int, label: String) -> bool:
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	var spot: Vector2
	if phase == 2:
		spot = Vector2(90.0, 600.0)
	else:
		var controls: Array = mechanism.call("control_points")
		if not _check(controls.size() > (0 if phase == 1 else 2), label + ": punto de maniobra real"):
			return false
		spot = controls[0 if phase == 1 else 2]
	hero.respawn(stage.to_local(mechanism.to_global(spot)))
	await _ticks(8)
	if phase == 1:
		hero.controls.set_virtual_action(&"crouch", true)
		for i in 95:
			await _ticks(1)
			var selected: int = mechanism.get("orientation_index")
			if selected != 0 and not is_equal_approx(float(mechanism.get("angle")), float(mechanism.call("_angle_for", selected))):
				hero.controls.clear_virtual()
				return _check(not hero.dead, label + ": espejo girando antes de salir")
	elif phase == 2:
		for i in 430:
			await _ticks(1)
			if bool(mechanism.get("falling")):
				return _check(not hero.dead, label + ": derrame de arena activo antes de salir")
	else:
		hero.controls.set_virtual_action(&"crouch", true)
		for i in 120:
			await _ticks(1)
			var fraction: float = mechanism.get("lift_fraction")
			if fraction > 0.10 and fraction < 0.82:
				hero.controls.clear_virtual()
				return _check(not hero.dead, label + ": lente en elevación física antes de salir")
	hero.controls.clear_virtual()
	return _check(false, label + ": no se alcanzó el estado activo mediante controles")


func _snapshot_mechanism(mechanism: Node2D, phase: int) -> Array:
	var properties: Array = ["orientation_index", "angle", "beam_paths"] if phase == 1 else (
		["falling", "sand_cover", "warning_remaining", "next_spill", "passage", "beam_paths"] if phase == 2 else
		["lift_fraction", "passage", "beam_paths"])
	var values: Array = []
	for property: String in properties:
		var value: Variant = mechanism.get(property)
		if value is Array or value is Dictionary:
			value = value.duplicate(true)
		values.append(value)
	for body: Node in mechanism.find_children("*", "CollisionObject2D", true, false):
		if body is Node2D:
			values.append(body.position)
	return values

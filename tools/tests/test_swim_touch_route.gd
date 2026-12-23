extends SceneTree
## Selector y balsa de producción. Solo coloca al jugador en la arena antes del
## canal. Desde la arena hasta la otra orilla, toda la entrada son eventos táctiles.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const MOVE_FINGER := 5
const JUMP_FINGER := 11
const NEW_FINGER := 14
const PENDING_FINGER := 17

var game: Node2D
var hero: DiegoPlayer
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://swim-touch-route-%s.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(path)
	for part in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + part, {})
	for number in range(1, 4):
		var id := "world_02_level_%02d" % number
		var selector: Control = load("res://game/boot/coral_adventures.tscn").instantiate()
		selector.progress = progress
		root.add_child(selector)
		current_scene = selector
		await _step(4)
		if not _check(not selector.level_buttons[number - 1].disabled, id + ": disponible en el selector"):
			selector.queue_free()
			break
		selector.level_buttons[number - 1].pressed.emit()
		await _step(10)
		game = current_scene as Node2D
		if not _check(game != null and game.stage.DEFINITION.level_id == id, id + ": abre su escena real"):
			break
		# La escena del selector sigue intacta; cualquier hoja que roce el
		# recorrido va a una colección temporal, nunca al vestuario del jugador.
		var collection := CollectionProgress.new(path + ".collection")
		collection.register_level(id, game.stage.collection_progress._manifests.get(id, {}))
		game.stage.collection_progress = collection
		hero = game.player
		await _verify_channel(id, number == 2)
		paused = false
		await AUDIO_CLEANUP.flush(self)
		game.queue_free()
		await _step(4)
		# Solo se prepara el desbloqueo del siguiente selector; no una victoria ficticia en la escena.
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("RUTA TÁCTIL DE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_channel(id: String, mirrored: bool) -> void:
	var stage = game.stage
	game.settings.left_handed = mirrored
	game.settings.gesture_scale = 1.0
	game.settings.classic_touch = true
	game.settings.show_touch = true
	game.touch.refresh()
	# Aquí se evalúa el control sin daño ni persecución; las balsas y llaves quedan intactas.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	var water: CoralWater
	for candidate in stage.dive_waters:
		if candidate.has_key:
			water = candidate
			break
	var ferry: ForestMovingPlatform
	if water != null:
		for platform in stage.moving_platforms:
			if platform.is_ferry and water.covers_x(platform.definition.start_position.x) \
					and water.covers_x(platform.definition.end_position.x):
				ferry = platform
				break
	if not _check(ferry != null and water != null, id + ": balsa y canal con llave reales"):
		return
	var key: Node2D = stage.level_keys[0]
	var move_start := Vector2(945 if mirrored else 335, 350)
	var action_point: Vector2 = game.touch.control_rect(&"jump").get_center()
	var beach := water.position.x
	hero.respawn(Vector2(beach - 29.0, 600.0))
	await _step(8)
	if not _check(await _board(ferry, move_start, action_point), id + ": sube desde arena con salto y arrastre táctiles"):
		return
	var departure_x := ferry.position.x
	for tick in 460:
		if ferry.carries(hero) and ferry.position.x - departure_x > 70.0:
			break
		await _step(1)
	if not _check(ferry.carries(hero) and ferry.position.x - departure_x > 70.0,
			id + ": recorre la balsa en movimiento sin recolocar a Diego"):
		return
	var dive := move_start + Vector2(0, 65)
	_drag(MOVE_FINGER, dive)
	for tick in 24:
		await _step(1)
		if hero.swim_water == water:
			break
	if not _check(hero.swim_water == water and game.touch._pointers.has(MOVE_FINGER)
			and not hero.controls.held(&"crouch") and hero.controls.swim_direction().y > 0.35,
			id + ": el pulgar que embarcó baja del suelo al nado sin soltar"):
		return
	var entering := hero.position
	_drag(MOVE_FINGER, dive + Vector2(45, 0))
	await _step(25)
	if not _check(hero.position.x > entering.x + 12.0 and hero.position.y > entering.y + 23.0
			and hero.swim_water == water and not key.get("taken"), id + ": abajo-derecha corrige ambos ejes a la vez"):
		return
	# Las nuevas lenguas de arena ocupan los 149 px junto a la orilla.
	# Conservamos el dedo y abrimos espacio para que la inversión mida el
	# gesto, no cuánto retrocede Diego contra una pendiente submarina sólida.
	_drag(MOVE_FINGER, move_start + Vector2(70, 0))
	for tick in 115:
		if hero.position.x >= beach + 305.0:
			break
		await _step(1)
	if not _check(hero.position.x >= beach + 305.0 and hero.swim_water == water
			and game.touch._pointers.has(MOVE_FINGER), id + ": supera el bajío sin soltar el pulgar"):
		return
	var turning := hero.position
	_drag(MOVE_FINGER, dive + Vector2(-45, 0))
	await _step(34)
	_check(hero.position.x < turning.x - 12.0 and hero.position.y > turning.y + 35.0
		and game.touch._pointers.has(MOVE_FINGER), id + ": invierte a abajo-izquierda sin levantar el dedo")
	var idle := hero.position
	game._toggle_pause()
	_drag(MOVE_FINGER, dive + Vector2(-40, 0))
	await _step(19)
	_check(paused and hero.position.distance_to(idle) < 0.1 and hero.swim_water == water,
		id + ": la pausa conserva posición exacta y canal")
	game._resume_button.pressed.emit()
	_drag(MOVE_FINGER, dive + Vector2(-40, 0))
	await _step(5)
	_check(not paused and not game.touch._pointers.has(MOVE_FINGER)
		and hero.controls.swim_direction().is_zero_approx(), id + ": el dedo previo ya no manda al reanudar")
	_touch(MOVE_FINGER, dive, false)
	_touch(NEW_FINGER, move_start, true)
	for tick in 270:
		var delta := key.position + Vector2(0, 37) - hero.position
		var vector := Vector2(delta.x * 0.65 - water.current_at(hero.position.y) * 0.22, delta.y * 0.65)
		_drag(NEW_FINGER, move_start + vector.limit_length(58.0))
		await _step(1)
		if key.get("taken"):
			break
	if not _check(key.get("taken") and stage.collected_keys.has(0) and not stage.exit_door.is_open
			and hero.position.y > CoralWater.SURFACE + 205.0 and hero.swim_water == water,
			id + ": recoge la primera llave a profundidad sin abrir todavía la puerta"):
		return
	var depth := hero.position
	_drag(NEW_FINGER, move_start + Vector2(38, 0))
	_tap(JUMP_FINGER, action_point)
	await _step(25)
	_check(hero.position.y < depth.y - 44.0 and hero.position.x > depth.x + 13.0
		and game.touch._pointers.has(NEW_FINGER), id + ": brazada del otro pulgar mientras mantiene la dirección")
	var far_beach := beach + water.width
	var steering := move_start
	var short_touch := move_start + Vector2(-52, -64)
	var pending_ticks := -1
	var pending_released := false
	var pending_is_clean := false
	for tick in 380:
		# El arrastre lateral ya no hace flotar por sí solo: primero arriba-derecha.
		steering = move_start + (Vector2(38, -41) if hero.position.y > CoralWater.SURFACE + 23.0 else Vector2(54, 0))
		_drag(NEW_FINGER, steering)
		await _step(1)
		if pending_ticks >= 0 and not pending_released:
			pending_ticks += 1
			if not is_instance_valid(hero.swim_water):
				pending_is_clean = pending_ticks < 23 and game.touch._pointers.has(PENDING_FINGER)
				_touch(PENDING_FINGER, short_touch, false)
				pending_is_clean = pending_is_clean and not hero.controls._presses.has(&"grab_throw")
				pending_released = true
		elif (pending_ticks < 0 and hero.swim_water == water and hero.position.x > far_beach - 105.0
				and hero.position.y <= CoralWater.SURFACE + 17.0):
			# Contacto corto y quieto en la zona de dirección, iniciado aún en agua.
			# La rampa física aflora unos 65 px antes del límite horizontal del canal.
			# Se suelta en el primer paso seco para descubrir un toque de recoger fantasma.
			_touch(PENDING_FINGER, short_touch, true)
			pending_ticks = 0
		if hero.position.x > far_beach + 27.0 and not is_instance_valid(hero.swim_water) and hero.is_on_floor():
			break
	_touch(NEW_FINGER, steering, false)
	_check(hero.position.x > far_beach + 27.0 and not is_instance_valid(hero.swim_water)
		and hero.is_on_floor() and absf(hero.position.y - 600.0) < 4.0 and not hero.dead,
		id + ": alcanza arena segura en la otra orilla%s" % (" con mitades invertidas" if mirrored else ""))
	_check(pending_released and pending_is_clean,
		id + ": soltar al salir un segundo toque iniciado en agua no activa recoger ni lanzar")
	_check(not hero.controls._presses.has(&"grab_throw") and hero.held_object == null
		and hero.controls.swim_direction().is_zero_approx() and is_zero_approx(hero.controls.horizontal()),
		id + ": al soltar no ejecuta un toque de recoger/lanzar ni deja dirección retenida")
	await _step(4)


func _board(ferry: ForestMovingPlatform, origin: Vector2, opposite: Vector2) -> bool:
	for tick in 1000:
		if absf(ferry.position.x - ferry.definition.start_position.x) < 4.0:
			break
		await _step(1)
	_touch(MOVE_FINGER, origin, true)
	_tap(JUMP_FINGER, opposite)
	for tick in 98:
		var target := ferry.position.x - 21.0
		_drag(MOVE_FINGER, origin + Vector2(clampf((target - hero.position.x) * 0.48, -34, 34), 0))
		await _step(1)
		if ferry.carries(hero):
			_drag(MOVE_FINGER, origin)
			return true
	return false


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s · %s" % ["OK" if ok else "FALLO", label, hero.position if is_instance_valid(hero) else Vector2.ZERO])
	return ok


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _tap(index: int, point: Vector2) -> void:
	_touch(index, point, true)
	_touch(index, point, false)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)

extends SceneTree
## El selector real carga las tres aventuras. Prueba la primera orilla de
## mar de cada una con un solo dedo, desde tierra y de vuelta sin recolocar.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const MOVE_FINGER := 5

var game: Node2D
var hero: DiegoPlayer
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://shore-touch-route-%s.json" % Time.get_ticks_usec()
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
		await _verify_shore(id, number == 2)
		paused = false
		await AUDIO_CLEANUP.flush(self)
		game.queue_free()
		await _step(4)
		# Solo se prepara el desbloqueo del siguiente selector; no una victoria ficticia en la escena.
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("TACTO CONTINUO EN LA ORILLA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_shore(id: String, mirrored: bool) -> void:
	var stage = game.stage
	game.settings.left_handed = mirrored
	game.settings.gesture_scale = 1.0
	game.settings.show_touch = true
	game.touch.refresh()
	# Aquí se evalúa el control sin daño ni persecución; las balsas y llaves quedan intactas.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	var water: CoralWater = stage.ocean_paths[0]
	var move_start := Vector2(335 if mirrored else 945, 350)
	for automatic: bool in [true, false]:
		hero.controls.automatic_run = automatic
		var mode := " (correr)" if automatic else " (andar)"
		for direction: float in [1.0, -1.0]:
			await _cross_real_shore(id + mode, water, direction, move_start)


func _cross_real_shore(id: String, water: CoralWater, direction: float, move_start: Vector2) -> void:
	var shore := water.position.x + (water.width if direction < 0.0 else 0.0)
	var label := id + (" costa izquierda" if direction > 0.0 else " costa derecha")
	_check(water.physical_shore_at(shore + direction * 100.0)
		and is_equal_approx(water.play_surface_y(shore + direction * 57.0), water.play_surface_y(shore + direction * 161.0)),
		label + ": la línea física del mar es horizontal")
	hero.respawn(Vector2(shore - 42.0 * direction, 600.0))
	await _step(8)
	_touch(MOVE_FINGER, move_start, true)
	var ankle := false
	var knees := false
	var wet_x := 0.0
	for tick in 160:
		_drag(MOVE_FINGER, move_start + Vector2(62.0 * direction, 0))
		await _step(1)
		var depth: float = hero.position.y - water.play_surface_y(hero.position.x)
		if hero.is_on_floor() and not hero.controls.swimming:
			ankle = ankle or (depth > 8.0 and depth < 24.0)
			knees = knees or (depth > 32.0 and depth < 52.0)
		if hero.swim_water == water and (hero.position.x - shore) * direction > 242.0:
			wet_x = hero.position.x
			break
	if not _check(ankle and knees and not is_zero_approx(wet_x) and game.touch._pointers.has(MOVE_FINGER)
			and hero.controls.swim_direction().x * direction > 0.55 and hero.swim_rig.visible,
			label + ": mismo pulgar camina, baja apoyado por tobillos y rodillas y activa brazadas"):
		_touch(MOVE_FINGER, move_start, false)
		return
	var climbing := false
	var reversal := false
	for tick in 190:
		_drag(MOVE_FINGER, move_start + Vector2(-85.0 * direction, 0))
		await _step(1)
		reversal = reversal or (hero.swim_water == water and (wet_x - hero.position.x) * direction > 25.0)
		climbing = climbing or (not hero.controls.swimming and hero.is_on_floor()
			and hero.position.y > 626.0 and hero.position.y < 648.0)
		if (hero.position.x - shore) * direction < -35.0:
			break
	_check(reversal and climbing and (hero.position.x - shore) * direction < -35.0 and not hero.controls.swimming
		and hero.is_on_floor() and absf(hero.position.y - 600.0) < 1.0 and game.touch._pointers.has(MOVE_FINGER),
		label + ": vuelve a subir la arena sin soltar ni pulsar salto")
	_touch(MOVE_FINGER, move_start + Vector2(-85.0 * direction, 0), false)
	await _step(3)
	_check(is_zero_approx(hero.controls.horizontal()) and hero.held_object == null and hero._action.is_empty()
		and not hero.controls._presses.has(&"grab_throw") and not hero.swim_rig.visible,
		label + ": al soltar no queda dirección ni recoge/lanza por error")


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


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)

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
	var shore := water.position.x
	var move_start := Vector2(335 if mirrored else 945, 350)
	hero.respawn(Vector2(shore - 42.0, 600.0))
	await _step(8)
	_touch(MOVE_FINGER, move_start, true)
	var in_wade := false
	var wet_x := 0.0
	for tick in 160:
		_drag(MOVE_FINGER, move_start + Vector2(62, 0))
		await _step(1)
		in_wade = in_wade or (not hero.controls.swimming and hero._wade_depth > 0.12)
		if hero.swim_water == water and hero.position.x > shore + 242:
			wet_x = hero.position.x
			break
	if not _check(in_wade and wet_x > 0.0 and game.touch._pointers.has(MOVE_FINGER)
			and hero.controls.swim_direction().x > 0.55 and hero.swim_rig.visible,
			id + ": el mismo pulgar camina, vadea y activa brazadas"):
		_touch(MOVE_FINGER, move_start, false)
		return
	var out_wade := false
	var reversal := false
	for tick in 190:
		_drag(MOVE_FINGER, move_start + Vector2(-85, 0))
		await _step(1)
		reversal = reversal or (hero.swim_water == water and hero.position.x < wet_x - 25.0)
		out_wade = out_wade or (not hero.controls.swimming and hero._wade_depth > 0.10)
		if hero.position.x < shore - 35.0:
			break
	_check(reversal and out_wade and hero.position.x < shore - 35.0 and not hero.controls.swimming
		and hero.is_on_floor() and game.touch._pointers.has(MOVE_FINGER),
		id + ": invierte y vuelve a la arena sin soltar ni pulsar salto")
	_touch(MOVE_FINGER, move_start + Vector2(-85, 0), false)
	await _step(3)
	_check(is_zero_approx(hero.controls.horizontal()) and hero.held_object == null and hero._action.is_empty()
		and not hero.controls._presses.has(&"grab_throw") and not hero.swim_rig.visible,
		id + ": al soltar no queda dirección ni recoge/lanza por error")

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

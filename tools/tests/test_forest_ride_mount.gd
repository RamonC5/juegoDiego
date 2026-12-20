extends SceneTree
## Prueba la montura en el recorrido del selector y mediante los dos tipos de toque.
## No cambia el sistema de guardado ni necesita recursos nuevos para verificar física.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var main: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var pad: HeroTouchControls
var mount: ForestRideMount
var cues: Array[StringName] = []
var requested_mouths: Array[Vector2] = []
var scratch := "user://montura-%d" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _step(count: int) -> void:
	for i in count:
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


func _button(index: int, key: StringName, down: bool) -> void:
	_touch(index, pad.control_rect(key).get_center(), down)


func _tap(key: StringName) -> void:
	_button(1, key, true)
	_button(1, key, false)
	await _step(3)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch)
	progress.record_completion("world_01_level_01", {})
	var selector = load("res://game/boot/forest_adventures.tscn").instantiate()
	selector.progress = progress
	root.add_child(selector)
	current_scene = selector
	await _step(5)
	selector.level_buttons[1].pressed.emit()
	await _step(12)
	main = current_scene
	stage = main.stage
	hero = main.player
	pad = main.touch
	mount = stage.forest_ride_mount
	_check(stage.DEFINITION.level_id == "world_01_level_02" and is_instance_valid(mount)
		and mount == stage.get_node_or_null("ForestRideMount"), "la montura está en la escena real Bosque 1-2")
	if not is_instance_valid(mount):
		quit(1)
		return
	main.settings.show_touch = true
	main.settings.classic_touch = false
	main.settings.left_handed = false
	main.settings.full_jump = false
	main.settings.automatic_run = true
	main._apply_settings()
	pad.refresh()
	# Los ensayos de destreza aíslan la física de entrada del daño enemigo;
	# las pruebas de fauna ejecutan combate y colección real por separado.
	hero.collision_mask = 1
	for foe in stage.enemies:
		foe.collision_layer = 0
		foe._contact.monitoring = false
		foe.set_physics_process(false)
	var original_y := hero.position.y
	var old_shape := hero.body_collision.shape
	var old_keys := stage.level_keys.duplicate()
	var old_checkpoints := stage.checkpoint_positions()
	mount.voice_cue.connect(func(cue: StringName): cues.append(cue))
	await _tap(&"action")
	_check(mount.rider == null, "Acción lejos del explorador no monta ni cambia la posición")
	_button(0, &"right", true)
	await _step(27)
	_button(0, &"right", false)
	await _step(10)
	var before_mount := hero.position
	await _tap(&"action")
	_check(mount.rider == hero and mount.global_position.distance_to(hero.global_position) < 0.1
		and hero.body_collision.shape == old_shape and absf(hero.position.y - original_y) < 2.0
		and absf(hero.position.x - before_mount.x) < 3.0,
		"el botón visible monta con los pies en el suelo, sin teletransporte ni colisión extra")
	_check(hero.facing_node.position.y <= -mount.saddle_height + 0.5 and cues.is_empty(),
		"el personaje queda en la silla; montar quieto no duplica «arre»")
	var original_eating := mount.try_eat
	mount.try_eat = func(who: DiegoPlayer, mouth: Vector2, direction: float) -> bool:
		if who == hero and direction == mount.facing:
			requested_mouths.append(mouth)
		return false
	await _tap(&"action")
	_check(requested_mouths.size() == 1 and mount.rider == hero
		and requested_mouths[0].distance_to(mount.mouth_global_position()) < 2.0,
		"Acción se ofrece una vez a la boca: fallar no desmonta")
	mount.try_eat = original_eating
	_button(0, &"right", true)
	await _step(59)
	_button(0, &"right", false)
	await _step(28)
	_check(cues == [&"arre", &"shoo"], "voz: arranque al galopar y «shoo» al parar de verdad, una vez")
	_button(0, &"left", true)
	await _step(7)
	_button(0, &"left", false)
	await _step(30)
	_check(cues.size() == 2, "un paso breve o el cooldown no provocan voces repetidas")
	var launch := hero.position
	var rode := await _flight()
	_check(mount.rider == hero and rode.flutter >= 8 and rode.flutter <= 21 and rode.peak >= 120.0,
		"mantener Salto da un vuelo corto tras el ápice (%.0f pasos de apoyo)" % rode.flutter)
	_check(cues.size() == 2 and hero.position.distance_to(launch) < 2.0, "flotar o tocar suelo quieto no anuncia otra parada")
	_button(2, &"down", true)
	await _tap(&"action")
	_button(2, &"down", false)
	await _step(5)
	_check(mount.rider == null and hero.facing_node.position.is_zero_approx(), "Abajo + Acción baja y recupera la postura normal")
	var alone := await _flight()
	_check(alone.flutter == 0 and alone.elapsed + 4 < rode.elapsed and absf(alone.peak - rode.peak) < 2.0,
		"la montura prolonga solo la caída; conserva el salto y la ruta normal")
	_check(stage.level_keys == old_keys and stage.checkpoint_positions() == old_checkpoints,
		"no se modifican las tres llaves ni los dos faroles")
	await _legacy()
	await _recovery()
	await CLEANUP.flush(self)
	main.queue_free()
	await _step(4)
	await _verify_absent(progress)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("MONTURA DEL BOSQUE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _flight() -> Dictionary:
	var origin := hero.position
	var peak := 0.0
	var flutter := 0
	var elapsed := 0
	_button(1, &"jump", true)
	for frame in 100:
		await _step(1)
		elapsed += 1
		peak = maxf(peak, origin.y - hero.position.y)
		flutter += int(mount.pose == &"flutter")
		if frame > 12 and hero.is_on_floor():
			break
	_button(1, &"jump", false)
	await _step(4)
	return {"peak": peak, "flutter": flutter, "elapsed": elapsed}


func _legacy() -> void:
	main.settings.classic_touch = true
	main.settings.left_handed = true
	pad.refresh()
	var gesture := Vector2(335, 420)
	_touch(1, gesture, true)
	_touch(1, gesture, false)
	await _step(5)
	_check(mount.rider == hero, "el toque de Acción clásico y espejado también monta")
	var steer := Vector2(945, 420)
	var toward_down := steer + Vector2(0, 67)
	_touch(2, steer, true)
	_drag(2, toward_down)
	await _step(3)
	_touch(3, gesture + Vector2(99, 0), true)
	_touch(3, gesture + Vector2(99, 0), false)
	await _step(3)
	_touch(2, toward_down, false)
	_check(mount.rider == null, "los gestos separados permiten bajar con Abajo + Acción")
	main.settings.classic_touch = false
	main.settings.left_handed = false
	pad.refresh()


func _recovery() -> void:
	await _tap(&"action")
	if not _check(mount.rider == hero, "monta de nuevo antes de simular un golpe"):
		return
	hero.invulnerability = 0.0
	hero.take_damage(hero.global_position + Vector2.RIGHT * 18.0)
	await _step(3)
	_check(mount.rider == null and hero.facing_node.position.is_zero_approx(), "el golpe separa los personajes sin alterar su colisión")
	stage._on_checkpoint(hero, 0)
	var at := stage.respawn_position
	stage.respawn_player()
	await _step(6)
	_check(hero.position.distance_to(at) < 2.0 and mount.position.distance_to(at) < 115.0
		and mount.rider == null and hero.health == hero.maximum_health,
		"al reaparecer el explorador espera en el claro real, sin conceder otro guardado")
	_controller(JOY_BUTTON_X, true)
	await _step(2)
	_controller(JOY_BUTTON_X, false)
	_check(mount.rider == hero, "el botón de Acción del mando también monta")
	_controller(JOY_BUTTON_DPAD_DOWN, true)
	_controller(JOY_BUTTON_X, true)
	await _step(2)
	_controller(JOY_BUTTON_X, false)
	_controller(JOY_BUTTON_DPAD_DOWN, false)
	_check(mount.rider == null, "el mando comparte la combinación explícita para bajar")


func _controller(button: JoyButton, down: bool) -> void:
	var joy := InputEventJoypadButton.new()
	joy.device = 0
	joy.button_index = button
	joy.pressed = down
	Input.parse_input_event(joy)


func _verify_absent(progress: LevelProgress) -> void:
	progress.record_completion("world_01_level_02", {})
	for path in ["res://game/boot/main.tscn", "res://game/boot/forest_level_03.tscn", "res://game/boot/forest_boss.tscn"]:
		var other: Node2D = (load(path) as PackedScene).instantiate()
		root.add_child(other)
		current_scene = other
		await _step(6)
		_check(other.stage.forest_ride_mount == null and other.player.forest_ride_mount == null,
			"no hay montura fuera de Bosque 1-2: " + other.stage.DEFINITION.level_id)
		other.queue_free()
		await _step(3)

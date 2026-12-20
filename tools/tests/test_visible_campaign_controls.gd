extends SceneTree
## Gestos clásicos y cruceta opcional ejercitados en las 24 escenas reales.

var checks: int
var failures: int
var game: Node2D
var hero: DiegoPlayer
var pad: HeroTouchControls

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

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

func _key(index: int, key: StringName, down: bool) -> void:
	_touch(index, pad.control_rect(key).get_center(), down)

func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	root.push_input(event, true)

func _pad_button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)

func _set_layout(mirrored: bool) -> void:
	game.settings.classic_touch = false
	game.settings.show_touch = true
	game.settings.left_handed = mirrored
	game.settings.gesture_scale = 1.0
	game.settings.full_jump = false
	game.settings.automatic_run = true
	game._apply_settings()
	pad.refresh()

func _neutral_at(at: Vector2) -> void:
	hero.respawn(at)
	hero.invulnerability = 10.0
	await _step(6)

func _jump_height(at: Vector2, hold_frames: int, on_controller: bool = false) -> float:
	await _neutral_at(at)
	var top := hero.position.y
	for i in 57:
		if i in [0, hold_frames]:
			if on_controller:
				_pad_button(JOY_BUTTON_A, i == 0)
			else:
				_key(1, &"jump", i == 0)
		await _step(1)
		top = minf(top, hero.position.y)
	return at.y - top

func _load_settings(path: String) -> ControlSettings:
	var service := ControlSettings.new()
	service.storage_path = path
	root.add_child(service)
	return service


func _check_default_profiles() -> void:
	var path := "user://revisar-mandos-%d.cfg" % Time.get_ticks_usec()
	var fresh := _load_settings(path)
	_check(fresh.classic_touch and not fresh.legacy_touch_zones, "una partida nueva separa Acción de los gestos")
	fresh.free()
	var legacy := ConfigFile.new()
	legacy.set_value("controls", "classic_touch", false)
	legacy.set_value("controls", "left_handed", true)
	legacy.set_value("controls", "gesture_scale", 1.24)
	legacy.set_value("audio", "music_volume", 0.39)
	legacy.save(path)
	var migrated := _load_settings(path)
	_check(migrated.classic_touch and not migrated.legacy_touch_zones and migrated.left_handed
		and is_equal_approx(migrated.gesture_scale, 1.24)
		and is_equal_approx(migrated.music_volume, 0.39),
		"0.36.0 vuelve a gestos sin perder mano, tamaño ni volumen")
	migrated.classic_touch = false
	migrated.legacy_touch_zones = true
	migrated.save()
	migrated.free()
	var chosen := _load_settings(path)
	_check(not chosen.classic_touch and chosen.legacy_touch_zones and chosen.left_handed,
		"una elección posterior de cruceta persiste al reiniciar")
	chosen.free()
	DirAccess.remove_absolute(path)


func _classic_at(spawn: Vector2, mirrored: bool, id: String) -> void:
	game.settings.classic_touch = true
	game.settings.show_touch = true
	game.settings.left_handed = mirrored
	game.settings.gesture_scale = 1.0
	game.settings.automatic_run = true
	game._apply_settings()
	pad.refresh()
	await _neutral_at(spawn)
	var slide := Vector2(873 if mirrored else 365, 475)
	var action := Vector2(265 if mirrored else 965, 398)
	var jump := pad.control_rect(&"jump").get_center()
	_touch(7, slide, true)
	_touch(7, slide, false)
	_check(not hero.controls.consume(&"grab_throw") and not hero.controls.consume(&"jump")
		and is_zero_approx(hero.controls.horizontal()), id + ": un toque en dirección no acciona ni salta")
	_touch(7, action, true)
	_drag(7, action + Vector2(0, 75))
	_drag(7, action)
	_touch(7, action, false)
	_check(not hero.controls.consume(&"grab_throw") and not hero.controls.consume(&"jump")
		and not hero.controls.held(&"crouch"), id + ": arrastrar por Acción no cambia postura ni dispara")
	_touch(7, action, true)
	_touch(7, action, false)
	_check(hero.controls.consume(&"grab_throw") and not hero.controls.consume(&"grab_throw")
		and not hero.controls.consume(&"jump"), id + ": toque libre de Acción genera una sola orden")
	_touch(7, slide, true)
	_drag(7, slide + Vector2(0, 65))
	var crouch_only := hero.controls.held(&"crouch") and not hero.controls.held(&"climb_up")
	_touch(7, slide + Vector2(0, 65), false)
	_touch(7, slide, true)
	_drag(7, slide - Vector2(0, 65))
	_check(crouch_only and hero.controls.held(&"climb_up")
		and not hero.controls.held(&"crouch") and not hero.controls.consume(&"grab_throw"),
		id + ": arriba y abajo son gestos distintos sin Acción")
	_touch(7, slide - Vector2(0, 65), false)
	_touch(0, slide, true)
	_drag(0, slide + Vector2(110, 0))
	await _step(8)
	var moved := hero.position.x > spawn.x + 8.0 and hero.controls.horizontal() > 0.95
	_touch(7, action, true)
	_touch(7, action, false)
	_check(hero.controls.consume(&"grab_throw") and hero.controls.horizontal() > 0.95,
		id + ": Acción con el otro pulgar no suelta la dirección")
	_touch(1, jump, true)
	_touch(1, jump, false)
	await _step(9)
	_check(moved and not hero.controls.direct_touch_scheme and hero.controls.horizontal() > 0.95
		and hero.position.y < spawn.y - 42.0 and hero.velocity.x > 0.0 and not hero.crouching,
		id + ": arrastre y salto clásico a dos pulgares" + (" con manos invertidas" if mirrored else ""))
	var over: Vector2 = slide + Vector2(-335 if mirrored else 335, 0)
	_drag(0, over)
	_touch(0, over, false)
	_check(is_zero_approx(hero.controls.horizontal()) and not hero.controls.consume(&"grab_throw"),
		id + ": soltar el arrastre en la otra mitad no activa Acción")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	_check_default_profiles()
	var scratch := "user://mandos-campana-%d" % Time.get_ticks_usec()
	var profile := CollectionProgress.new(scratch)
	for w in range(1, 9):
		var entries := ForestAdventureCatalog.levels_for("world_%02d" % w)
		for index in 3:
			var entry: Dictionary = entries[index]
			game = (load(entry.scene) as PackedScene).instantiate()
			game.collection_progress = profile
			root.add_child(game)
			current_scene = game
			pad = game.touch
			hero = game.player
			var stage: ForestStage = game.stage
			await _step(5)
			var spawn := stage.DEFINITION.spawn
			hero.collision_mask = 1
			for enemy in stage.enemies:
				enemy.collision_layer = 0
				enemy.set_physics_process(false)
				enemy._contact.monitoring = false
			await _classic_at(spawn, index == 1, entry.id)
			_set_layout(index == 1)
			await _neutral_at(spawn)
			_check(not pad.control_rect(&"jump").intersects(pad.control_rect(&"pad"))
				and pad.control_rect(&"jump").size.x >= 48.0
				and pad.control_rect(&"action").size.x >= 48.0
				and (pad.control_rect(&"right").get_center().x > pad.size.x * 0.5) == (index == 1),
				entry.id + ": mando legible, espejable y separado")
			_key(0, &"right", true)
			await _step(8)
			var speed := hero.velocity.x
			_check(hero.position.x > spawn.x + 5.0 and speed > 145.0 and speed < 245.0,
				entry.id + ": caminar responde al primer contacto, sin correr de golpe")
			_key(1, &"jump", true)
			await _step(2)
			_key(1, &"jump", false)
			await _step(3)
			_check(hero.velocity.y < -200.0 and hero.velocity.x > 145.0
				and not hero.controls.held(&"crouch") and not hero.controls.consume(&"grab_throw"),
				entry.id + ": dos pulgares mueven y saltan sin agachar ni lanzar")
			_key(0, &"right", false)
			pad.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			_check(is_zero_approx(hero.controls.horizontal()) and not hero.controls.jump_hold()
				and pad._pointers.is_empty(), entry.id + ": al perder el foco suelta todos los contactos")
			if w == 1 and index == 0:
				await _forest_precision(spawn)
			if w == 2:
				await _underwater(stage as CoralStage)
			if w == 4:
				await _on_ice(stage)
			await preload("res://tools/tests/audio_cleanup.gd").flush(self)
			game.queue_free()
			await _step(2)
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	print("GESTOS Y CRUCETA DE CAMPAÑA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _forest_precision(at: Vector2) -> void:
	at.x += 165.0
	var short := await _jump_height(at, 1)
	var high := await _jump_height(at, 29)
	var gamepad_short := await _jump_height(at, 1, true)
	var gamepad_high := await _jump_height(at, 29, true)
	_check(short >= 52.0 and high >= 118.0 and high - short >= 34.0,
		"altura táctil corta %.1f frente a mantenida %.1f" % [short, high])
	_check(absf(gamepad_short - short) < 3.0 and absf(gamepad_high - high) < 3.0,
		"mando físico de API y pantalla comparten alturas: %.1f / %.1f" % [gamepad_short, gamepad_high])
	hero.controls.full_jump = true
	var accessibility := await _jump_height(at, 1)
	_check(absf(accessibility - high) < 3.0, "una pulsación da la altura completa si se elige")
	hero.controls.full_jump = false
	await _neutral_at(at)
	_key(0, &"right", true)
	await _step(25)
	var peak := hero.velocity.x
	_key(0, &"right", false)
	await _step(8)
	_check(peak > 318.0 and absf(hero.velocity.x) < 1.0, "carrera larga y frenada rápida al soltar")
	await _neutral_at(at)
	_pad_button(JOY_BUTTON_DPAD_RIGHT, true)
	await _step(25)
	var pad_peak := hero.velocity.x
	_pad_button(JOY_BUTTON_DPAD_RIGHT, false)
	await _step(8)
	_check(absf(pad_peak - peak) < 3.0 and absf(hero.velocity.x) < 1.0,
		"la cruceta física comparte la carrera progresiva y la frenada")
	await _neutral_at(at)
	_key(2, &"down", true)
	await _step(3)
	_check(hero.crouching, "la cruceta tiene abajo explícito")
	_key(2, &"down", false)
	await _step(3)
	_check(not hero.crouching, "sin gesto extra se vuelve a erguir")
	_key(3, &"action", true)
	_key(3, &"action", false)
	_check(hero.controls.consume(&"grab_throw") and not hero.controls.consume(&"jump")
		and not hero.controls.consume(&"grab_throw"), "Acción genera una orden independiente, sin salto")
	await _neutral_at(at)
	_key(1, &"jump", true)
	_key(2, &"jump", true)
	await _step(4)
	_check(hero.jumps_used == 1, "dos contactos superpuestos no gastan el doble salto")
	_key(2, &"jump", false)
	game._open_menu("Pausa")
	_key(1, &"jump", false)
	await process_frame
	game._resume()
	await _step(6)
	_check(pad._pointers.is_empty() and not hero.controls.jump_hold()
		and hero.jumps_used < 2, "pausa y reanudación no generan doble salto fantasma")
	root.size = Vector2i(1024, 768)
	root.content_scale_size = root.size
	await _step(4)
	_set_layout(true)
	game.settings.classic_touch = true
	pad.refresh()
	var tablet_action := Vector2(pad.size.x * 0.25, pad.size.y * 0.55)
	_touch(7, tablet_action, true)
	_touch(7, tablet_action, false)
	_check(hero.controls.consume(&"grab_throw") and pad._play_area.encloses(pad.control_rect(&"jump"))
		and not hero.controls.consume(&"jump"), "Acción zurda en tablet 4:3 sin salto")
	_key(1, &"jump", true)
	_key(2, &"jump", true)
	_check(hero.controls.consume(&"jump") and not hero.controls.consume(&"jump"),
		"dos dedos en el mismo botón no gastan ambos saltos")
	_key(2, &"jump", false)
	_key(1, &"jump", false)
	_set_layout(true)
	_check(pad.control_rect(&"jump").get_center().x < pad.size.x * 0.5
		and pad._play_area.encloses(pad.control_rect(&"jump"))
		and pad._play_area.encloses(pad.control_rect(&"pad")), "mando zurdo cabe en tablet 4:3")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _step(4)

func _underwater(stage: CoralStage) -> void:
	var water: CoralWater = stage.ocean_paths.front()
	var shore := water.position.x
	await _neutral_at(Vector2(shore - 256.0, 600.0))
	_key(0, &"right", true)
	var waded := false
	for i in 300:
		await _step(1)
		waded = waded or (not hero.controls.swimming and hero._wade_depth > 0.10)
		if hero.swim_water == water and hero.position.x > shore + 535.0:
			break
	_check(waded and hero.swim_water == water and hero.controls.swim_direction().x > 0.85
		and pad._pointers.has(0), "playa: el mismo contacto baja por la orilla y entra remando")
	_key(0, &"right", false)
	var at := Vector2(shore + water.width * 0.31, water.surface_y() + 263.0)
	await _neutral_at(at)
	_check(hero.swim_water == water, stage.DEFINITION.level_id + ": mando en la cámara submarina real")
	var center := pad.control_rect(&"pad").get_center()
	var unit := pad.control_rect(&"right").get_center().x - center.x
	_touch(1, center, true)
	var minimum := 1.0
	for i in 8:
		var aim := Vector2.RIGHT.rotated(i * TAU / 8.0)
		_drag(1, center + aim * unit * 0.95)
		minimum = minf(minimum, hero.controls.swim_direction().dot(aim))
	_check(minimum >= 0.95 and not hero.controls.held(&"crouch"), "dirección submarina continua en ocho rumbos")
	_drag(1, center + Vector2.RIGHT * unit * 0.95)
	_key(2, &"jump", true)
	await _step(8)
	_key(2, &"jump", false)
	_check(hero.velocity.y < -120.0 and hero.controls.swim_direction().x > 0.9 and not hero.dead,
		"la brazada usa el otro pulgar, sin alterar la dirección")
	_touch(1, center, false)
	_check(hero.controls.swim_direction().is_zero_approx(), "soltar dirección libera el eje en agua")

func _on_ice(stage: ForestStage) -> void:
	var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
	var bay := run.snow_bays[0]
	await _neutral_at(Vector2(bay.position.x - 30.0, bay.position.y))
	_key(4, &"right", true)
	await _step(4)
	var moving := run.sliding and hero.velocity.x > 128.0 and not hero.crouching
	var before := hero.position.x
	_key(4, &"right", false)
	await _step(55)
	_check(moving and hero.position.x > before + 17.0 and run.snow_at(hero.position)
		and not run.sliding and absf(hero.velocity.x) < 1.0 and not hero.crouching,
		"el mando nuevo conserva el derrape erguido y solo frena en nieve")

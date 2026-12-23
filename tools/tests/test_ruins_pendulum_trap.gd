extends "res://tools/tests/test_forest_route.gd"
## Pesa opcional en 3-2. Forma consultada real, aviso visible, pausa,
## tiempo de cruzar, recuperación desde farol y camino bajo seguro.
const TRAP := preload("res://game/features/levels/biomes/solar_pendulum_trap.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var trap: TRAP
var _settings_mirror := false
var _scratch: String
var _axis_down := false
var _move_at := Vector2.ZERO


func _run() -> void:
	_settings_mirror = OS.get_environment("RUINAS_TRAP_COMPACT") == "1"
	root.size = Vector2i(640, 360) if _settings_mirror else Vector2i(1280, 720)
	root.content_scale_size = root.size
	_scratch = "user://ruinas-pesa-" + str(Time.get_ticks_usec())
	main = load("res://game/boot/campaign/world_03/level_02.tscn").instantiate()
	main.collection_progress = CollectionProgress.new(_scratch + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(_scratch + ".progress")
	stage = main.stage
	hero = main.player
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = _settings_mirror
	main.settings.show_touch = true
	main.settings.full_jump = true
	main.settings.automatic_run = true
	main._apply_settings()
	main.touch.refresh()
	# El ensayo geométrico aísla fauna; no desactiva el cuerpo del
	# protagonista, el daño de la pesa ni la colisión del terreno.
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	await step(10)
	_move_at = Vector2(root.size.x * (0.75 if _settings_mirror else 0.25), root.size.y * 0.75)
	trap = stage.get_node_or_null("SolarPendulumTrap") as TRAP
	if not check(trap != null and stage.get_meta(&"ruins_pendulum_trap", null) == trap
			and stage.DEFINITION.level_number == 2, "Una pesa anclada en la repisa opcional de 3-2"):
		quit(1)
		return
	check(trap.position == TRAP.PIVOT and TRAP.DECK in stage.DEFINITION.raised_platforms
		and trap._mass.shape is CircleShape2D and (trap._mass.shape as CircleShape2D).radius == TRAP.MASS_RADIUS,
		"Vínculo con el apoyo de autoría y forma real de la masa")
	# Alternativa baja completa por debajo de la pesa; no se exige
	# ni subir a la repisa ni conseguir su premio.
	hero.respawn(Vector2(39945.0, 600.0))
	await step(24)
	check(await _walk_to(40190.0) and hero.position.x > TRAP.PIVOT.x + 70.0 and hero.is_on_floor() and absf(hero.position.y - 600.0) < 3.0
		and hero.health == 3 and trap.state == TRAP.State.IDLE, "El recorrido principal por suelo es seguro y no arma la trampa")
	# Observación desde el borde izquierdo: esperar es una opción
	# sin precisión. No se asigna el estado de la pesa ni su tiempo.
	hero.respawn(Vector2(40033.0, 446.0))
	await step(30)
	check(hero.is_on_floor() and hero.health == 3 and trap.state == TRAP.State.WARNING,
		"Desde un apoyo real del extremo se anticipa la pesa")
	var first_warning := trap.elapsed
	var frozen_angle := trap.angle
	paused = true
	await step(25)
	check(trap.state == TRAP.State.WARNING and is_equal_approx(trap.elapsed, first_warning)
		and trap.angle == frozen_angle and hero.health == 3, "Pausa congela el aviso y el torno")
	paused = false
	var seen_warning := 0.0
	var swing_ticks := 0
	var last_swing_elapsed := 0.0
	var sweep_error := 0.0
	var min_bottom := INF
	var max_bottom := -INF
	var ground_overlap := false
	var paused_swing := false
	for i in 200:
		if trap.state == TRAP.State.WARNING:
			seen_warning = maxf(seen_warning, trap.elapsed)
			check_warning_health()
		await step(1)
		if trap.state == TRAP.State.SWING:
			swing_ticks += 1
			last_swing_elapsed = trap.elapsed
			var expected := lerpf(-TRAP.ANGLE, TRAP.ANGLE, 0.5 - 0.5 * cos(PI * (trap.elapsed / TRAP.SWING_TIME)))
			sweep_error = maxf(sweep_error, absf(expected - trap.angle))
			var bottom := trap._mass.global_position.y + TRAP.MASS_RADIUS
			min_bottom = minf(min_bottom, bottom)
			max_bottom = maxf(max_bottom, bottom)
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = trap._mass.shape
			query.transform = trap._mass.global_transform
			query.collision_mask = 1
			query.collide_with_areas = false
			ground_overlap = ground_overlap or not trap.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
			if swing_ticks == 13:
				var previous_pose := trap._head.transform
				var previous_time := trap.elapsed
				paused = true
				await step(18)
				paused_swing = previous_pose == trap._head.transform and previous_time == trap.elapsed
				paused = false
		if trap.safe_to_cross():
			break
	check(seen_warning >= TRAP.WARNING_TIME - 0.04 and hero.health == 3, "Aviso completo y extremo seguro, sin daño anticipado")
	check(paused_swing and swing_ticks >= 28 and last_swing_elapsed >= TRAP.SWING_TIME - 0.06 and sweep_error < 0.001 and not ground_overlap
		and max_bottom <= TRAP.DECK.position.y and min_bottom > 410.0,
		"Cuerpo real sigue la oscilación y nunca corta suelo ni repisa; pausa incluida")
	check(trap.safe_to_cross() and hero.health == 3, "Después del golpe queda una ventana de paso sin daño")
	var prize: Node2D
	for item in stage.collectibles:
		if String(item.get_meta(&"route_pickup", "")) == "repisa del contrafuerte":
			prize = item
			break
	if check(is_instance_valid(prize) and not prize.taken, "El premio opcional conserva su ID existente"):
		check(await _walk_to(prize.position.x) and hero.health == 3 and prize.taken
			and main.collection_progress.has_item(prize.persistent_id), "Cruzar después de la pesa y recoger el premio por contacto")
	# Rearmar al salir de vista, no en la cara del jugador. Sin tocar
	# salud o estado de la trampa durante el golpe.
	hero.respawn(Vector2(39300.0, 600.0))
	await step(8)
	check(trap.state == TRAP.State.IDLE and trap.angle == -TRAP.ANGLE, "Alejarse rearma la pesa sin transición visible")
	hero.respawn(Vector2(40110.0, 446.0))
	await step(24)
	var vulnerable := hero.health == 3 and hero.invulnerability == 0.0
	var real_hit := false
	for i in 210:
		await step(1)
		if trap.state == TRAP.State.WARNING:
			vulnerable = vulnerable and hero.health == 3
		if trap.state == TRAP.State.SWING and hero.health == 2:
			real_hit = real_hit or trap._hit_this_pass
		if trap.safe_to_cross():
			break
	check(vulnerable and real_hit and hero.health == 2 and not hero.dead and trap.safe_to_cross(), "Ignorar aviso en centro de la repisa causa exactamente un corazón real")
	await step(100)
	check(hero.health == 2, "El mismo ciclo no vuelve a dañar en reposo")
	stage.respawn_position = stage.checkpoint_positions()[1]
	stage.respawn_player()
	await step(10)
	check(trap.state == TRAP.State.IDLE and not trap._hit_this_pass and trap.angle == -TRAP.ANGLE,
		"Farol rearma el ciclo y no añade campos de guardado")
	check(is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty(), "Mandos táctiles, no eje virtual")
	# Alcance independiente: las otras dos fases y Escaral no montan esta
	# trampa; el fixture general verifica las otras 29 escenas.
	await _close()
	for path in ["res://game/boot/campaign/world_03/level_01.tscn", "res://game/boot/campaign/world_03/level_03.tscn", "res://game/boot/campaign/world_03/boss.tscn", "res://game/boot/campaign/world_04/level_01.tscn"]:
		main = load(path).instantiate()
		root.add_child(main)
		current_scene = main
		await step(5)
		check(main.stage.get_node_or_null("SolarPendulumTrap") == null, "Sin pesa ajena en " + path.get_file())
		await _close()
	await CLEAN.flush(self)
	for kind in [".collection", ".progress"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(_scratch + kind + suffix)
	print("PESA SOLAR: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func check_warning_health() -> void:
	# La aserción final contabiliza el resultado del recorrido; una
	# pérdida durante el aviso se sigue registrando como fallo explícito.
	if hero.health != 3:
		check(false, "Daño durante aviso: no permitido")


func _walk_to(target: float) -> bool:
	# La huella que avanza se mantiene, como un pulgar real. No reducir
	# artificialmente cada frame el arrastre provocando rebase del
	# origen por cambio de dirección (correcto comportamiento del mando).
	var direction := signf(target - hero.position.x)
	var touch := InputEventScreenTouch.new()
	touch.index = 9
	touch.position = _move_at
	touch.pressed = true
	root.push_input(touch, true)
	_axis_down = true
	var drag := InputEventScreenDrag.new()
	drag.index = 9
	drag.position = _move_at + Vector2(direction * 82.0, 0)
	root.push_input(drag, true)
	for i in 220:
		if (target - hero.position.x) * direction <= 8.0:
			_release()
			await step(8)
			return (hero.position.x - target) * direction >= -18.0
		await step(1)
	_release()
	return false


func _release() -> void:
	if not _axis_down:
		return
	var touch := InputEventScreenTouch.new()
	touch.index = 9
	touch.position = _move_at
	touch.pressed = false
	root.push_input(touch, true)
	_axis_down = false


func _close() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEAN.flush(self)
	current_scene = null
	main.queue_free()
	await step(6)
	await CLEAN.flush(self)

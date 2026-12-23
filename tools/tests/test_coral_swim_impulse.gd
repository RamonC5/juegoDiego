extends SceneTree
## Física del impulso de Diego en una aventura normal abierta por selector.
## El barrido se registra con un receptor de instrumentación en agua libre:
## esta sonda verifica movimiento, contrato, una aceptación y estados, no
## sustituye los ensayos de golpes reales contra las nueve especies.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const PREP := DiegoPlayer.SwimCombatPhase.PREPARE
const ACTIVE := DiegoPlayer.SwimCombatPhase.ACTIVE
const RECOVER := DiegoPlayer.SwimCombatPhase.RECOVER
const IDLE := DiegoPlayer.SwimCombatPhase.IDLE
var checks := 0
var failures := 0
var ticks := 60
var compact := false
var game: Node2D
var stage: CoralStage
var hero: DiegoPlayer
var water: CoralWater
var site := Vector2.ZERO
var resolve_original: Callable
var calls: Array[Dictionary] = []
var requested_result: StringName = &""
var scratch := "user://coral-impulse-%d" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			ticks = int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second = ticks
	compact = OS.has_environment("SUPER_DIEGO_CORAL_IMPULSE_COMPACT")
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch)
	var path := ForestAdventureCatalog.scene_for("world_02_level_01", progress)
	game = (load(path) as PackedScene).instantiate()
	game.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(game)
	current_scene = game
	stage = game.stage
	hero = game.player
	await _step(3)
	_check(hero.coral_combat_enabled and hero.swim_combat_resolver.is_valid(),
		"Selector normal: opt-in real y resolver de Costa")
	resolve_original = hero.swim_combat_resolver
	await _choose_open_water()
	_check(is_instance_valid(water) and site != Vector2.ZERO, "Agua real con ocho rumbos físicamente despejados")
	if site == Vector2.ZERO:
		await _close()
		return
	hero.swim_combat_resolver = _record
	for n in 8:
		await _direction(Vector2.from_angle(float(n) * TAU / 8.0), n)
	await _hold_and_rearm()
	await _contact_and_damage()
	await _neutral_and_shallow()
	await _terrain_block()
	await _touch_inputs()
	hero.swim_combat_resolver = resolve_original
	await _item_priority()
	await _open_surface()
	await _adjacent_channels()
	await _close()


func _choose_open_water() -> void:
	# La cámara debe ser la auténtica, no la escena de práctica. Buscar
	# una plaza libre de formas de roca y alejada de los enemigos vivos,
	# sin cambiar sus posiciones, colisiones ni simulación.
	for candidate in stage.dive_waters:
		if not candidate.sealed:
			continue
		for ix in range(500, int(candidate.width) - 450, 180):
			for iy in range(285, int(candidate.depth) - 190, 60):
				var at := candidate.global_position + Vector2(ix, iy)
				if stage.sheltered(at - Vector2(0, 49)):
					continue
				var close := false
				for foe in stage.enemies + stage.hunters:
					if is_instance_valid(foe) and foe.global_position.distance_to(at) < 510.0:
						close = true
						break
				if close:
					continue
				var pose := hero.global_transform
				pose.origin = at
				for n in 8:
					if hero.test_move(pose, Vector2.from_angle(float(n) * TAU / 8.0) * 205.0):
						close = true
						break
				if not close:
					water = candidate
					site = at
					print("PLAZA ", site, " agua ", water.global_position, " corriente ", water.current_at(site.y, site.x))
					return


func _record(actor: DiegoPlayer, origin: Vector2, tip: Vector2, radius: float, aim: Vector2) -> StringName:
	calls.append({"serial": actor.swim_combat_serial, "phase": actor.swim_combat_phase, "from": origin,
		"to": tip, "radius": radius, "aim": aim, "body": actor.body_collision.global_position})
	if requested_result != &"":
		actor.note_swim_combat_contact(origin.lerp(tip, 0.63))
	return requested_result


func _start(at: Vector2) -> void:
	game.touch.release_all()
	hero.respawn(at, 3)
	requested_result = &""
	calls.clear()
	await _step(ceili(0.13 * ticks))


func _direction(dir: Vector2, n: int) -> void:
	await _start(site)
	var serial := hero.swim_combat_serial
	var body_shape := hero.body_collision.shape
	var body_transform := hero.body_collision.transform
	var origin := hero.position
	hero.controls.set_virtual_swim_direction(dir)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(1)
	_check(hero.swim_combat_serial == serial + 1 and hero.swim_combat_phase == PREP
		and hero.swim_combat_aim.dot(dir) > 0.99 and calls.is_empty(),
		"%d°: flanco inicia preparación orientada sin golpe" % (n * 45))
	var pre_steps := 1
	while hero.swim_combat_phase == PREP and pre_steps < ticks:
		await _step(1)
		pre_steps += 1
	var active_start := hero.position
	var active_steps := 0
	var max_rel := 0.0
	var locked := true
	# Girar el mando al rumbo opuesto después de comprometerse; el
	# recorrido no telegira y se vuelve libre al recuperar.
	hero.controls.set_virtual_swim_direction(-dir)
	while hero.swim_combat_phase == ACTIVE and active_steps < ticks:
		await _step(1)
		active_steps += 1
		var drift := Vector2(water.current_at(hero.position.y, hero.position.x),
			water.vertical_current_at(hero.position.x, hero.position.y))
		max_rel = maxf(max_rel, (hero.velocity - drift).dot(dir))
		locked = locked and hero.swim_combat_aim.dot(dir) > 0.99
	var displacement := (hero.position - active_start).dot(dir)
	var valid_sweep := not calls.is_empty() and calls.all(func(call):
		return call.phase == ACTIVE and call.serial == serial + 1 and call.aim.dot(dir) > 0.99 			and call.radius == DiegoPlayer.SWIM_COMBAT_RADIUS and Vector2(call.from).distance_to(call.body) < 90.0 			and Vector2(call.to).distance_to(call.body) < 90.0 and (Vector2(call.to) - Vector2(call.from)).dot(dir) >= -5.0)
	print("MEDIDA ", n * 45, " prep=", pre_steps, " activo=", active_steps, " recorrido=", displacement,
		" vmax relativa=", max_rel, " total=", (hero.position-origin).dot(dir), " barridos=", calls.size())
	_check(pre_steps / float(ticks) >= 0.10 and pre_steps / float(ticks) <= 0.17 		and active_steps / float(ticks) >= 0.18 and active_steps / float(ticks) <= 0.27 		and displacement >= 62.0 and displacement <= 112.0 and max_rel >= 380.0 and max_rel <= 450.0
		and locked and valid_sweep and hero.swim_combat_outcome == &"miss",
		"%d°: aceleración y barrido reales al compromiso, rumbo fijo" % (n * 45))
	_check(hero.body_collision.shape == body_shape and hero.body_collision.transform == body_transform
		and hero.swim_water == water and hero.health == 3,
		"%d°: cápsula, sensores y agua originales; sin daño de prueba" % (n * 45))
	hero.controls.set_virtual_action(&"jump", false)
	await _step(ceili(0.27 * ticks))
	_check(hero.velocity.dot(-dir) > 60.0, "%d°: durante la recuperación vuelve a gobernar el mando" % (n * 45))


func _hold_and_rearm() -> void:
	await _start(site)
	var serial := hero.swim_combat_serial
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(ceili(0.38 * ticks))
	var old_y := hero.position.y
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	await _step(ceili(0.66 * ticks))
	_check(hero.swim_combat_serial == serial + 1 and hero.swim_combat_phase == IDLE
		and absf(hero.position.y - old_y) < 34.0 and hero.health == 3,
		"Botón mantenido: no repite impulso, ni convierte nado lateral en ascenso")
	hero.controls.set_virtual_action(&"jump", false)
	await _step(1)
	hero.controls.set_virtual_swim_direction(Vector2.LEFT)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(1)
	_check(hero.swim_combat_serial == serial + 2, "Suelta y nueva pulsación tras rearme inician otro golpe")
	await _step(ceili(0.38 * ticks))
	hero.controls.set_virtual_action(&"jump", false)
	await _step(1)
	hero.controls.set_virtual_swim_direction(Vector2.DOWN)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(ceili(0.12 * ticks))
	_check(hero.swim_combat_serial == serial + 2 and hero.velocity.y > -30.0,
		"Pulsación durante rearme no acumula golpe ni ascenso vertical")
	hero.controls.clear_virtual()


func _contact_and_damage() -> void:
	await _start(site)
	requested_result = &"repelled"
	var serial := hero.swim_combat_serial
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	hero.controls.set_virtual_action(&"jump", true)
	for i in ticks:
		await _step(1)
		if hero.swim_combat_phase == RECOVER:
			break
	_check(hero.swim_combat_phase == RECOVER and hero.swim_combat_outcome == &"repelled"
		and calls.size() == 1 and hero.health == 3 and hero.velocity.x < 0.0
		and hero._swim_combat_contact.is_equal_approx(Vector2(calls[0].from).lerp(Vector2(calls[0].to), 0.63)),
		"Receptor instrumentado: defensa y rebote físico en contacto real comunicado, no consume vida")
	await _step(ceili(0.12 * ticks))
	_check(calls.size() == 1 and hero.swim_combat_serial == serial + 1,
		"Receptor acepta una sola vez por activación")
	_check(hero.take_damage(hero.global_position + Vector2(80, 0)) and hero.health == 2
		and hero.swim_combat_phase == IDLE and hero.invulnerability > 0.0,
		"El daño normal durante recuperación cancela estados y resta un corazón")
	hero.controls.clear_virtual()
	await _start(site)
	requested_result = &"hit"
	hero.controls.set_virtual_swim_direction(Vector2.LEFT)
	hero.controls.request_tap_jump()
	for i in ticks:
		await _step(1)
		if hero.swim_combat_phase == RECOVER:
			break
	_check(hero.swim_combat_outcome == &"hit" and calls.size() == 1 and absf(hero.velocity.x) < 220.0,
		"Receptor instrumentado: impacto aceptado una vez, frena el impulso")


func _neutral_and_shallow() -> void:
	await _start(site)
	var serial := hero.swim_combat_serial
	var y := hero.position.y
	hero.controls.request_tap_jump()
	await _step(ceili(0.21 * ticks))
	_check(hero.swim_combat_serial == serial and hero.position.y < y - 28.0 and calls.is_empty(),
		"Sin dirección: brazada ascendente antigua, nunca ofensiva")
	await _start(Vector2(site.x, water.play_surface_y(site.x) + 99.0))
	serial = hero.swim_combat_serial
	hero.controls.set_virtual_swim_direction(Vector2.UP)
	hero.controls.request_tap_jump()
	await _step(ceili(0.16 * ticks))
	_check(hero.swim_combat_serial == serial and calls.is_empty() and hero.swim_water == water
		and hero.position.y >= water.play_surface_y(hero.position.x),
		"Arriba en superficie: brazada normal sin ataque fuera del agua")
	await _start(Vector2(site.x, water.play_surface_y(site.x) + 147.0))
	serial = hero.swim_combat_serial
	hero.controls.set_virtual_swim_direction(Vector2.UP)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(ceili(0.40 * ticks))
	_check(hero.swim_combat_serial == serial + 1 and hero.swim_combat_outcome == &"surface"
		and hero.position.y >= water.play_surface_y(hero.position.x),
		"Ascenso ofensivo desde agua profunda se corta limpiamente al alcanzar calado")
	hero.controls.clear_virtual()


func _terrain_block() -> void:
	# Elegir un costado de roca realmente sólido, a distancia de una
	# maniobra, evitando cuerpos de fauna. No crear una pared de prueba.
	var at := Vector2.ZERO
	var aim := Vector2.ZERO
	var contact := Vector2.ZERO
	for ix in range(260, int(water.width) - 260, 42):
		if at != Vector2.ZERO:
			break
		for iy in range(160, int(water.depth) - 140, 45):
			var candidate := water.global_position + Vector2(ix, iy)
			var near := false
			for foe in stage.enemies + stage.hunters:
				if is_instance_valid(foe) and foe.global_position.distance_to(candidate) < 280.0:
					near = true
					break
			if near:
				continue
			var pose := hero.global_transform
			pose.origin = candidate
			if hero.test_move(pose, Vector2.ZERO, null, 0.08, true):
				continue
			for side in [Vector2.LEFT, Vector2.RIGHT]:
				var collision := KinematicCollision2D.new()
				if not hero.test_move(pose, side * 115.0, collision):
					continue
				var solid := collision.get_collider() as CollisionObject2D
				if is_instance_valid(solid) and solid.get_collision_layer_value(1) \
						and collision.get_travel().length() > 57.0 and collision.get_travel().length() < 98.0:
					at = candidate
					aim = side
					contact = collision.get_position()
					break
			if at != Vector2.ZERO:
				break
	if not _check(at != Vector2.ZERO, "Roca de autoría y contacto barrido alcanzable por impulso"):
		return
	await _start(at)
	hero.controls.set_virtual_swim_direction(aim)
	hero.controls.request_tap_jump()
	for i in ticks:
		await _step(1)
		if hero.swim_combat_phase == RECOVER:
			break
	_check(hero.swim_combat_outcome == &"blocked" and (contact-hero.position).dot(aim) >= 13.0
		and hero.swim_water == water and hero.health == 3,
		"Choque real de cápsula contra roca termina impulso; no atraviesa pared ni daña")
	hero.controls.clear_virtual()


func _touch_inputs() -> void:
	await _start(site)
	hero.reduced_actor_motion = compact
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = false
	game.settings.show_touch = true
	game.settings.left_handed = compact
	game.touch.refresh()
	await _step(2)
	var move := Vector2(root.size.x * (0.74 if compact else 0.26), root.size.y * 0.72)
	var jump: Vector2 = game.touch.control_rect(&"jump").get_center()
	var action: Vector2 = game.touch.control_rect(&"action").get_center()
	var dest: Vector2 = move + Vector2(1, -1).normalized() * game.touch._travel * 1.12
	_touch(1, move, true)
	_drag(1, dest)
	var old := hero.swim_combat_serial
	_touch(2, jump, true)
	await _step(1)
	_check(hero.swim_combat_serial == old + 1 and hero.swim_combat_aim.dot(Vector2(1, -1).normalized()) > 0.96
		and hero.controls.swim_direction().length() > 0.80,
		"Táctil clásico %s: dos pulgares y brazada diagonal" % ("espejo compacto" if compact else "normal"))
	var phase := hero.swim_combat_phase
	var elapsed := hero.swim_combat_elapsed
	game._toggle_pause()
	await _step(7)
	_check(paused and hero.swim_combat_phase == phase and is_equal_approx(hero.swim_combat_elapsed, elapsed),
		"Pausa congela el gesto, no acumula pulsaciones")
	game._resume()
	await _step(2)
	_touch(1, dest, false)
	_touch(2, jump, false)
	await _step(ceili(0.86 * ticks))
	_check(hero.swim_combat_serial == old + 1 and hero.swim_combat_phase == IDLE
		and (not compact or hero._swim_combat_effects.is_empty()),
		"Reanudar y soltar no repiten un ataque; reducido sin estela decorativa")
	await _start(site)
	_touch(1, move, true)
	_drag(1, dest)
	old = hero.swim_combat_serial
	_touch(2, action, true)
	_touch(2, action, false)
	await _step(2)
	_check(hero.swim_combat_serial == old, "Acción por sí sola nunca es impulso")
	_touch(1, dest, false)


func _item_priority() -> void:
	var item: ThrowableObject
	for candidate in stage.object_stations:
		if is_instance_valid(candidate) and candidate.aquatic:
			item = candidate
			break
	if not _check(is_instance_valid(item), "Existe objeto acuático auténtico del nivel"):
		return
	await _start(item.position + Vector2(-30, 45))
	var old := hero.swim_combat_serial
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	hero.controls.set_virtual_action(&"grab_throw", true)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(1)
	_check(hero.swim_combat_serial == old and hero._action == &"grab",
		"Acción + Brazada: la recogida válida recibe la prioridad")
	hero.controls.clear_virtual()
	await _step(ceili(0.42 * ticks))
	_check(hero.held_object == item, "Objeto real recogido por la acción y su marcador")
	hero.controls.set_virtual_swim_direction(Vector2.LEFT)
	hero.controls.set_virtual_action(&"grab_throw", true)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(1)
	_check(hero.swim_combat_serial == old and hero._action == &"throw",
		"Acción + Brazada: lanzamiento válido no se sustituye por golpe")
	hero.controls.clear_virtual()


func _open_surface() -> void:
	var open: CoralWater
	for candidate in stage.dive_waters:
		if not candidate.sealed:
			open = candidate
			break
	if not is_instance_valid(open):
		_check(false, "Existe canal abierto de superficie")
		return
	var x := open.global_position.x + open.width * 0.5
	await _start(Vector2(x, open.play_surface_y(x) + 84.0))
	var old := hero.swim_combat_serial
	hero.controls.set_virtual_swim_direction(Vector2.UP)
	hero.controls.set_virtual_action(&"jump", true)
	var dry := false
	for i in ticks:
		await _step(1)
		if not hero.controls.swimming:
			dry = true
			break
	_check(dry and hero.swim_combat_serial == old and hero.swim_combat_phase == IDLE
		and not hero.swim_rig.visible and hero.body_collision.rotation == 0.0,
		"Canal abierto: salida voluntaria original, limpia pose y ataque")
	hero.controls.clear_virtual()


func _adjacent_channels() -> void:
	# Sonda adicional de frontera: dos CoralWater reales contiguos y
	# el cuerpo original de Diego. La campaña ya se probó arriba;
	# aquí se aísla únicamente el cambio de volumen, no hay fauna
	# inventada ni modificación de capas para simular una unión.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var room := Node2D.new()
	root.add_child(room)
	var left := CoralWater.new()
	left.position = Vector2(50, 165)
	left.width = 300.0
	left.depth = 480.0
	left.sealed = true
	room.add_child(left)
	var right := CoralWater.new()
	right.position = Vector2(350, 165)
	right.width = 460.0
	right.depth = 480.0
	right.sealed = true
	room.add_child(right)
	var swimmer := (load("res://game/features/player/diego.tscn") as PackedScene).instantiate() as DiegoPlayer
	swimmer.position = Vector2(290, 420)
	room.add_child(swimmer)
	swimmer.swim_waters.append(left)
	swimmer.swim_waters.append(right)
	swimmer.coral_combat_enabled = true
	swimmer.swim_combat_resolver = _record
	requested_result = &""
	calls.clear()
	await _step(ceili(0.15 * ticks))
	var original_y := swimmer.position.y
	swimmer.controls.set_virtual_axis(1.0)
	swimmer.controls.set_virtual_action(&"jump", true)
	await _step(ceili(0.70 * ticks))
	_check(swimmer.swim_water == right and swimmer.swim_combat_serial == 1
		and swimmer.swim_combat_phase == IDLE and absf(swimmer.position.y - original_y) < 10.0,
		"Dos volúmenes contiguos: cruzar durante el ataque y mantener botón no dispara otro ni asciende")
	swimmer.controls.set_virtual_action(&"jump", false)
	await _step(1)
	swimmer.controls.set_virtual_action(&"jump", true)
	await _step(1)
	_check(swimmer.swim_combat_serial == 2, "Suelta y pulsación nueva en otro volumen permiten otro ataque legal")
	swimmer.controls.clear_virtual()
	room.queue_free()
	await _step(3)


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


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _close() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	await AUDIO.flush(self)
	current_scene = null
	game.queue_free()
	await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO.flush(self)
	print("IMPULSO SUBMARINO · %d Hz compacto=%s: %d comprobaciones, %d fallos" % [ticks, compact, checks, failures])
	quit(0 if failures == 0 else 1)

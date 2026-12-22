extends "res://tools/tests/test_ice_banked_routes.gd"
## Diferencias de fase por el punto de entrada real y con toques inyectados.
## El combate de fauna se aísla para medir daño y apoyos del propio hielo.
const ALCOVE := preload("res://game/features/levels/biomes/ice_icicle_alcove.gd")
const CORNICE := preload("res://game/features/levels/biomes/ice_cracking_cornice.gd")

var _direction_button := Vector2.ZERO
var _jump_button := Vector2.ZERO
var _relay_thumb := Vector2.ZERO
var _relay_input := Vector2.ZERO
var _relay_pressed := false
var _relay_sign := 0.0


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		main = load("res://game/boot/campaign/world_04/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(_profile)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		_disable_enemies()
		await step(6)
		var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		check(run.alcoves.size() == [0, 6, 0][number - 1] and run.cornices.size() == [0, 0, 2][number - 1],
			"4-%d tiene solo el encuentro propio de su fase" % number)
		check(run.snow_bays.size() == 4 and stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3,
			"4-%d conserva cuatro nieves, dos faroles y tres llaves" % number)
		if number == 2:
			await _cross_icicle(run.alcoves[1], 1.0, true, true, false)
			await _cross_icicle(run.alcoves[1], 1.0, false, true, false)
			await _cross_icicle(run.alcoves[1], -1.0, true, false, true)
			await _cross_icicle(run.alcoves[0], 1.0, true, true, false)
			await _ride_debris(run.alcoves[0])
			await _try_debris_vault(run.alcoves[0])
			await _reset_from_real_checkpoint(run.alcoves[3])
		if number == 3:
			await _travel_high(run, 0, 1.0, false, true)
			await _travel_relay_backwards(run)
			await _try_cornice_launch(run.cornices[0], 1.0, false)
			await _try_cornice_launch(run.cornices[1], -1.0, true)
			await _collapse_and_recover(run.cornices[0])
		main.queue_free()
		paused = false
		await step(6)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_profile + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VARIEDAD DE HIELO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _disable_enemies() -> void:
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false


func _start_touch(direction: float, left_handed: bool, running: bool) -> void:
	main.settings.left_handed = left_handed
	main.settings.classic_touch = true
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.automatic_run = running
	hero.controls.full_jump = true
	var thumb := Vector2(945 if left_handed else 335, 350)
	_jump_button = main.touch.control_rect(&"jump").get_center()
	_direction_button = thumb + Vector2(direction * (105.0 if running else 60.0), 0)
	_drag(thumb, _direction_button)


func _end_touch() -> void:
	_touch(7, _direction_button, false)


func _cross_icicle(alcove: ALCOVE, direction: float, evade: bool, running: bool, mirrored: bool) -> void:
	hero.respawn(Vector2(alcove.position.x - direction * 585.0, 600.0))
	alcove.reset_for_respawn(Vector2.ZERO)
	await step(6)
	_start_touch(direction, mirrored, running)
	var warned := 0.0
	var attacked := false
	var jumped := false
	var arrived := false
	var health := hero.health
	var on_ice := false
	for i in 300:
		var ahead := (alcove.position.x - hero.position.x) * direction
		if alcove.state == ALCOVE.State.WARNING:
			warned = maxf(warned, alcove.elapsed)
		attacked = attacked or alcove.state == ALCOVE.State.FALLING
		if evade and not jumped and ahead < 94.0 and ahead > 37.0 and alcove.state == ALCOVE.State.IMPACT and hero.is_on_floor():
			_tap(_jump_button)
			jumped = true
		await step(1)
		on_ice = on_ice or (hero.ice_rink_active and not hero.crouching)
		if hero.dead or hero.health != health and not evade:
			break
		if ahead < -108.0 and hero.is_on_floor():
			arrived = true
			break
	_end_touch()
	check(warned >= ALCOVE.WARNING_TIME - 0.075 and attacked and on_ice, "4-2: grieta visible antes de la caída y derrape erguido (%s)" % alcove.name)
	check((arrived and jumped and hero.health == health) if evade else hero.health == health - 1,
		"4-2: %s (%s, carrera %s)" % [
			"salta las esquirlas sin daño" if evade else "la trayectoria sin reacción sí recibe un impacto",
			"gestos invertidos" if mirrored else "gestos clásicos", "sí" if running else "no"])


func _ride_debris(alcove: ALCOVE) -> void:
	await step(60)
	check(alcove.state == ALCOVE.State.REST and alcove._debris_live,
		"4-2: los trozos de esta caída conservan una rampa física")
	hero.respawn(Vector2(alcove.position.x - 103.0, 599.0))
	await step(5)
	_start_touch(1.0, false, true)
	var rode := false
	for i in 65:
		await step(1)
		if hero.is_on_floor() and hero.ice_rink_active and alcove.supports(hero.global_position) and hero.position.y < 591.0:
			rode = true
		if hero.position.x > alcove.position.x + 123.0:
			break
	_end_touch()
	check(rode, "4-2: no son esquirlas pintadas; Diego sube y patina sobre la rampa")


func _reset_from_real_checkpoint(alcove: ALCOVE) -> void:
	var farol := stage.checkpoint_positions()[0]
	hero.respawn(farol - Vector2(100, 0))
	await step(5)
	_start_touch(1.0, false, true)
	for i in 55:
		await step(1)
		if stage.active_checkpoint_index == 0:
			break
	_end_touch()
	check(stage.active_checkpoint_index == 0, "4-2: los gestos activan el farol antes del tramo de prueba")
	hero.respawn(Vector2(alcove.position.x - 380.0, 600.0))
	await step(5)
	_start_touch(1.0, false, true)
	for i in 110:
		await step(1)
		if alcove.state == ALCOVE.State.WARNING:
			break
	_end_touch()
	check(alcove.state == ALCOVE.State.WARNING, "4-2: se arma al entrar físicamente en la gruta")
	var before := alcove.elapsed
	paused = true
	await step(18)
	check(is_equal_approx(alcove.elapsed, before), "4-2: el aviso no avanza durante pausa")
	paused = false
	stage.respawn_player()
	await step(6)
	check(alcove.state == ALCOVE.State.HANGING and hero.position.distance_to(farol) < 70.0
		and stage.active_checkpoint_index == 0, "4-2: reaparecer en el farol rearma el tramo")


func _travel_high(run: IcePeaksRuns, descent_index: int, direction: float, mirrored: bool, running: bool) -> void:
	var descent := run.descents[descent_index]
	var gap: Vector2 = descent.jump_gaps[0]
	var lip: float = descent.position.x + (gap.x if direction > 0 else gap.y)
	var path: PackedVector2Array = descent.paths[1]
	var end: float = descent.position.x + path[-1].x
	var start := descent.position.x - 111.0 if direction > 0 else end + 109.0
	hero.respawn(Vector2(start, 600.0))
	await step(6)
	_start_touch(direction, mirrored, running)
	var first := false
	var second := false
	var crossed := false
	var cracked := false
	var cornice := run.cornices[0 if descent_index == 0 else 1]
	var min_y := INF
	for i in 390:
		var approach := (lip - hero.position.x) * direction
		if not first and approach < 106.0 and approach > 35.0 and hero.is_on_floor():
			_tap(_jump_button)
			first = true
		min_y = minf(min_y, hero.position.y)
		if cornice.state == CORNICE.State.CRACKING:
			cracked = true
			if not second and cornice.elapsed > 0.19 and hero.is_on_floor():
				_tap(_jump_button)
				second = true
		if (hero.position.x > end + 22.0 if direction > 0 else hero.position.x < descent.position.x - 22.0) and hero.is_on_floor():
			crossed = true
			break
		if hero.dead:
			break
		await step(1)
	_end_touch()
	check(first and cracked and second and crossed and not hero.dead,
		"4-3: toma la cornisa desde la curva y salta al crujir (%s, y mínima %.1f, %s/%s/%s)" %
		["invertido" if mirrored else "clásico", min_y, cracked, second, crossed])


func _travel_relay_backwards(run: IcePeaksRuns) -> void:
	var cornice := run.cornices[1]
	var access := cornice.relay_access[1]
	var right := cornice._slab_rects[3]
	var left := cornice._slab_rects[2]
	var health := hero.health
	cornice.reset_for_respawn(Vector2.ZERO)
	hero.respawn(cornice.to_global(Vector2(access.end.x + 98.0, 0.0)))
	main.settings.left_handed = true
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.show_touch = true
	main._apply_settings()
	main.touch.refresh()
	hero.controls.automatic_run = false
	hero.controls.full_jump = true
	_relay_thumb = Vector2(881.0, 261.0)
	_jump_button = main.touch.control_rect(&"jump").get_center()
	await step(8)
	var targets := [access, right, left]
	var result: Array[bool] = []
	var right_warned_only := false
	for i in targets.size():
		var area: Rect2 = targets[i]
		var feet := cornice.to_global(Vector2(area.get_center().x, area.position.y))
		var landed := await _relay_touch_jump(feet)
		await step(3)
		var slab := cornice._slab_under(hero)
		var grounded := access.grow(5.0).has_point(cornice.to_local(hero.global_position)) if i == 0 else (
			slab >= cornice.RELAY_GROUP_SIZE if i == 1 else slab >= 0 and slab < cornice.RELAY_GROUP_SIZE)
		result.push_back(landed and grounded)
		if not result[i]:
			break
		if i == 1:
			right_warned_only = cornice._relay_start[1] >= 0.0 and cornice._relay_start[0] < 0.0
	var both := cornice._relay_start[0] >= 0.0 and cornice._relay_start[1] >= 0.0
	var crossed := false
	if result.size() == 3 and result[2]:
		_relay_touch_axis(-1.0)
		for i in 180:
			await step(1)
			if hero.position.x < cornice.position.x - 384.0 and hero.is_on_floor():
				crossed = true
				break
			if hero.dead:
				break
	_relay_touch_axis(0.0)
	check(crossed and right_warned_only and both and hero.health == health,
		"4-3: el tramo alto invertido da un descanso de acceso, dos contactos en orden inverso y regreso seguro (%s, %s/%s/%s)"
		% [str(result), right_warned_only, both, crossed])


func _relay_touch_axis(value: float) -> void:
	var direction := 0.0 if absf(value) < 0.11 else signf(value)
	if _relay_pressed and not is_equal_approx(direction, _relay_sign):
		_touch(7, _relay_input, false)
		_relay_pressed = false
	if direction == 0.0:
		return
	_relay_input = _relay_thumb + Vector2(direction * lerpf(15.0, 86.0, absf(value)), 0.0)
	if not _relay_pressed:
		_touch(7, _relay_thumb, true)
		_relay_pressed = true
		_relay_sign = direction
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = _relay_input
	root.push_input(drag, true)


func _relay_touch_jump(at: Vector2) -> bool:
	_tap(_jump_button)
	var airborne := false
	for i in 120:
		var aim := clampf((at.x - hero.position.x) / 37.0 - hero.velocity.x / 390.0, -1.0, 1.0)
		_relay_touch_axis(aim)
		await step(1)
		airborne = airborne or not hero.is_on_floor()
		if airborne and hero.is_on_floor():
			_relay_touch_axis(0.0)
			return absf(hero.position.y - at.y) < 6.0
		if hero.dead:
			break
	_relay_touch_axis(0.0)
	return false


func _collapse_and_recover(cornice: CORNICE) -> void:
	cornice.reset_for_respawn(Vector2.ZERO)
	hero.respawn(cornice.position + Vector2(0, cornice.high.position.y - 2.0))
	await step(10)
	check(hero.is_on_floor() and cornice.state == CORNICE.State.CRACKING, "4-3: el peso agrieta la cornisa real")
	await step(115)
	var feet := hero.global_position
	check(cornice.state == CORNICE.State.EMPTY and hero.is_on_floor() and cornice.supports(feet) and not hero.dead
		and feet.y > cornice.position.y + 110.0, "4-3: el desprendimiento cae al piso de recuperación sin perder vida")
	_start_touch(1.0, false, true)
	var jumped := false
	var jumped_twice := false
	var saw_floor := false
	for i in 230:
		var x := hero.position.x - cornice.position.x
		if not jumped and hero.is_on_floor() and x > 10:
			_tap(_jump_button)
			jumped = true
		if jumped and not jumped_twice and hero.position.y < cornice.position.y + 58.0 and hero.velocity.y > -80.0:
			_tap(_jump_button)
			jumped_twice = true
		if hero.is_on_floor() and x > 166.0 and hero.position.y < cornice.position.y + 62.0:
			saw_floor = true
			break
		if hero.dead:
			break
		await step(1)
	_end_touch()
	check(jumped and saw_floor and not hero.dead, "4-3: regreso desde abajo con salto existente, sin recolocar")


func _try_debris_vault(alcove: ALCOVE) -> void:
	hero.respawn(Vector2(alcove.position.x - 104.0, 598.0))
	await step(6)
	_start_touch(1.0, true, true)
	var jumped := false
	var swift := false
	var on_upper := false
	for i in 145:
		var local := alcove.to_local(hero.global_position)
		if not jumped and hero.is_on_floor() and local.x >= 6.0 and local.x <= 41.0 and local.y < -11.0:
			_tap(_jump_button)
			jumped = true
			await step(1)
			swift = hero.velocity.x > hero.tuning.run_speed + 48.0
		else:
			await step(1)
		if hero.is_on_floor() and absf(hero.position.y - (alcove.position.y + ALCOVE.UPPER_RUN.position.y)) < 4.0:
			on_upper = true
			break
	_end_touch()
	check(jumped and swift and on_upper and not hero.dead,
		"4-2: toca la cresta para ganar impulso y llega al balcón físico (%s/%s/%s)" % [jumped, swift, on_upper])


func _try_cornice_launch(cornice: CORNICE, direction: float, mirrored: bool) -> void:
	cornice.reset_for_respawn(Vector2.ZERO)
	var launch := Vector2(direction * -55.0, cornice.high.position.y - 3.0)
	if cornice.relay:
		# En el relevo la muesca ya no tiene suelo. Probar el despegue
		# en el labio exterior tras alcanzar la segunda banda en ese sentido.
		var last := cornice._slab_rects[2 if direction < 0.0 else 3]
		launch = Vector2(last.get_center().x, last.position.y - 3.0)
	hero.respawn(cornice.to_global(launch))
	await step(8)
	_start_touch(direction, mirrored, true)
	var jumped := false
	var swift := false
	for i in 38:
		var local := cornice.to_local(hero.global_position)
		if cornice.state == CORNICE.State.CRACKING and hero.is_on_floor() and local.x * direction > 9.0 \
				and direction * hero.velocity.x > 160.0:
			var before := absf(hero.velocity.x)
			_tap(_jump_button)
			await step(1)
			swift = direction * hero.velocity.x > before + 85.0
			jumped = true
			break
		await step(1)
	_end_touch()
	check(jumped and swift and not hero.dead, "4-3: el salto en el borde agrietado aprovecha la trazada (rumbo %s)" % direction)

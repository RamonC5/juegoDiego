extends "res://tools/tests/test_swamp_full_fauna.gd"
## Ensayo de todo 6-1 por eventos de pantalla: no usa eje virtual ni salto
## directo. El guion analítico deriva gestos en la mitad de movimiento y
## pulsaciones en el botón de salto del HUD; fauna y daño activos.
## PANTANO_TOUCH_MIRROR=1 coloca el movimiento en el lado derecho.
## El total de eventos refleja correcciones automatizadas por tick, no
## la cantidad de gestos que necesita una persona durante una partida.

var _move_at := Vector2.ZERO
var _jump_at := Vector2.ZERO
var _finger := false
var _event_count := 0
var _only_touch := true


func step(count: int) -> void:
	for frame in count:
		await super.step(1)
		if _observe and is_instance_valid(hero):
			_only_touch = _only_touch and is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty()



func _run() -> void:
	root.size = Vector2i(1200, 540)
	root.content_scale_size = root.size
	var scratch := "user://swamp-full-touch-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var mirror := OS.get_environment("PANTANO_TOUCH_MIRROR") == "1"
	main = (load("res://game/boot/campaign/world_06/level_01.tscn") as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(scratch)
	stage = main.stage
	hero = main.player
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = mirror
	main.settings.show_touch = true
	main.settings.gesture_scale = 1.0
	main.settings.automatic_run = true
	main.settings.full_jump = true
	main._apply_settings()
	main.touch.refresh()
	await process_frame
	await step(12)
	_move_at = Vector2(900 if mirror else 300, 315)
	_jump_at = main.touch.control_rect(&"jump").get_center()
	_route_pause_done = false
	_route_crossings = 0
	_track_damage()
	_observe = true
	check(hero.position.distance_to(stage.DEFINITION.spawn) < 3 and hero.health == 3 and hero.controls.enabled,
		"Inicio normal, mandos de pantalla compactos")
	var result := await _journey(1)
	check(result and stage.completed and stage.collected_keys.size() == 3 and stage.active_checkpoint_index == 1
		and not hero.dead and LevelProgress.new(scratch).is_completed(stage.DEFINITION.level_id),
		"Toda la aventura por gestos de pantalla")
	check(_masks_intact and _max_immunity <= hero.tuning.invulnerability_seconds + 0.01,
		"Fauna, máscaras e inmunidad naturales")
	check(_only_touch and _event_count > 1000, "Solo eventos de pantalla durante todos los pasos")
	print("GESTOS 6-1 espejo=", mirror, " eventos=", _event_count, " segundos=", stage.seconds,
		" llaves=", stage.collected_keys, " vida=", hero.health, " impactos=", _damage_count, " inmunidad=", _max_immunity)
	_observe = false
	if paused:
		paused = false
	await CLEANUP.flush(self)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	current_scene = null
	main.queue_free()
	await process_frame
	await step(2)
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PANTANO AVENTURA TÁCTIL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _touch(id: int, point: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = id
	ev.position = point
	ev.pressed = down
	root.push_input(ev, true)
	_event_count += 1


func _set_axis(axis: float) -> void:
	if _finger:
		_touch(10, _move_at, false)
		_finger = false
	if absf(axis) < 0.13:
		return
	_touch(10, _move_at, true)
	_finger = true
	var drag := InputEventScreenDrag.new()
	drag.index = 10
	var pixels := signf(axis) * maxf(15.0, 6.0 + pow(absf(axis), 1.0 / 0.82) * 43.0)
	drag.position = _move_at + Vector2(pixels, 0)
	root.push_input(drag, true)
	_event_count += 1


func _jump() -> void:
	_touch(11, _jump_at, true)
	_touch(11, _jump_at, false)


func _guide(target: float, limit := 1.0) -> void:
	var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
	var dx := target - hero.position.x
	_set_axis(clampf((dx - brake) / 27.0, -limit, limit))


func _navigate(x: float, timeout := 2500) -> bool:
	for i in timeout:
		if stage.completed:
			return true
		if hero.dead:
			break
		var distance := x - hero.position.x
		if absf(distance) <= 8.0 and absf(hero.velocity.x) <= 35.0:
			hero.controls.clear_virtual()
			return await _settle()
		_guide(x)
		# Saltar al ver un cuerpo terrestre o bajo que está justo en la
		# trayectoria; no se consultan hitboxes ocultas antes del aviso.
		if absf(distance) > 160.0:
			for enemy in stage.enemies:
				if not is_instance_valid(enemy):
					continue
				var e := enemy as BiomeEnemy
				if e == null or not e.active or e.entrance_progress < 0.3:
					continue
				var offset := e.global_position - hero.global_position
				var ahead := offset.x * signf(distance)
				var normal_jump := hero.is_on_floor() and ahead > 24.0 and ahead < (200.0 if e._height >= 60.0 else 172.0) \
					and offset.y > -35.0 and offset.y < 115.0
				var high_jump := not hero.is_on_floor() and hero.jumps_used < 2 and hero.velocity.y > -20.0 \
					and e._height >= 60.0 and ahead > -12.0 and ahead < 125.0 and offset.y < e._height + 22.0 and offset.y > -35.0
				if normal_jump or high_jump:
					_jump()
					_jumps_avoiding += 1
					break
		await step(1)
	hero.controls.clear_virtual()
	return false


func _land_on(x: float, y: float, tolerance := 37.0, double_jump := false) -> bool:
	if not await _settle():
		return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y - y) < 6.0 and absf(hero.position.x - x) < tolerance:
			return true
		var was_air := false
		var jumped_twice := false
		_jump()
		for tick in 145:
			_guide(x)
			await step(1)
			if hero.dead:
				break
			was_air = was_air or not hero.is_on_floor()
			if was_air and hero.is_on_floor() and tick > 5:
				break
			if double_jump and not jumped_twice and was_air and hero.velocity.y > -30.0 and absf(hero.position.x - x) > 85.0:
				_jump()
				jumped_twice = true
		hero.controls.clear_virtual()
		if hero.is_on_floor() and absf(hero.position.y - y) < 6.0 and absf(hero.position.x - x) < tolerance:
			return true
		if hero.dead or not hero.is_on_floor():
			break
	print("SALTO fallido hacia ", Vector2(x, y), " pie=", hero.position)
	return false


func _board_root(crossing: RootSwamp) -> bool:
	if not await _navigate(crossing.near_bank.x - 28.0) or not await _settle():
		return false
	for i in 450:
		if crossing.travel < 0.002:
			break
		await step(1)
	if crossing.travel > 0.02:
		return false
	_jump()
	for tick in 165:
		_guide(crossing.raft.position.x, 0.95)
		await step(1)
		if crossing.raft.carries(hero):
			hero.controls.clear_virtual()
			return true
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false


func _cross_root(crossing: RootSwamp, phase: int) -> bool:
	if not await _board_root(crossing):
		print("No pudo embarcar ", crossing.name, " pie=", hero.position, " balsa=", crossing.raft.position)
		return false
	var moving := false
	for tick in 2200:
		var relative := crossing.raft.definition.width * 0.23
		var offset := hero.position.x - crossing.raft.position.x
		_set_axis(clampf((relative - offset - hero.velocity.x * 0.075) / 33.0, -0.85, 0.85))
		await step(1)
		if crossing.travel > 0.08 and crossing.travel < 0.88 and crossing.raft.carries(hero):
			moving = true
			if not await _pause_while_loading(crossing.raft):
				return false
		if crossing.travel >= 0.998:
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not moving or not crossing.raft.carries(hero) or crossing.travel < 0.995:
		print("No llegó ", crossing.name, " travel=", crossing.travel, " pie=", hero.position, " balsa=", crossing.raft.position)
		return false
	if phase == 1 and crossing.raft.definition.platform_id == &"pantano_1_key_dock":
		var landing: Rect2 = crossing.landing_root_rect
		if not check(landing.has_area() and await _land_on(crossing.position.x + landing.position.x + 26.0, crossing.position.y + landing.position.y, 24.0)
			and rides_floor(crossing.landing_root), "6-1 atraca y salta a la raíz auténtica junto a la llave"):
			return false
		await step(5)
		var reward := false
		var collection := CollectionProgress.new(main.collection_progress.path)
		for item in stage.collectibles:
			if String(item.get_meta(&"route_pickup", "")) == "amarre de raíces":
				reward = item.taken and main.collection_progress.has_item(item.persistent_id) and collection.has_item(item.persistent_id)
		return check(reward, "6-1 el premio opcional del amarre se recoge y persiste tras recargar el perfil")
	return await _land_on(crossing.far_bank.x + 42.0, 600.0)


func _gate_input_mode() -> String:
	return "touch"


func _v4_tap() -> void:
	_jump()

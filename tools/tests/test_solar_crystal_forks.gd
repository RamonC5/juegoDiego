extends "res://tools/tests/test_forest_route.gd"
## Selector, física y recogida de los desvíos: se omite solo el combate para
## encontrar los puntos de decisión sin que una patrulla mueva al jugador.

const SOLAR := preload("res://game/features/levels/biomes/solar_counterweights.gd")
const ECHO := preload("res://game/features/levels/biomes/crystal_echo_fork.gd")
const PICKUPS := preload("res://game/features/levels/campaign_pickup_routes.gd")
var _label := ""
var _progress_path := "user://solar-crystal-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func step(count: int) -> void:
	# Los tiempos de retención y salto corresponden a ticks de física,
	# no a la frecuencia de dibujo. Mantener el mismo gesto a 30 y 60.
	for frame in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(_progress_path + ".progress")
	for world in range(1, 6):
		for level in [1, 2, 3]:
			progress.record_completion("world_%02d_level_%02d" % [world, level], {})
		progress.record_completion("world_%02d_boss" % world, {})
	for world in [3, 5]:
		for number in [1, 2, 3]:
			_label = "%d-%d" % [world, number]
			var id := "world_%02d_level_%02d" % [world, number]
			var path := ForestAdventureCatalog.scene_for(id, progress)
			main = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(_progress_path)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			main.settings.classic_touch = true
			main.settings.legacy_touch_zones = true
			main.settings.show_touch = true
			main.settings.left_handed = false
			main.settings.full_jump = true
			main.touch.refresh()
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await step(5)
			check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and not stage.exit_door.is_open,
				_label + " tres llaves, dos guardados y meta intactos")
			check(stage.collectibles.size() + stage.fragments.size() == PICKUPS.CAMPAIGN_TOTAL[number - 1],
				_label + " sin nuevas piezas ni cambios al objetivo de recogida")
			var prize_map: Dictionary = stage.get_meta("route_feature_pickups", {})
			var prizes: Array[ForestCollectible] = []
			var new_solar_prizes: Array[ForestCollectible] = []
			var route_prizes: Array[ForestCollectible] = []
			var route_labels: Array = stage.get_meta(&"ruins_route_variation", []).map(func(site: Dictionary): return str(site.reward_label))
			for item in stage.collectibles:
				if not prize_map.has(item.position):
					continue
				# Ruinas reserva también premios de las cámaras principales.
				# El contrato antiguo es alcanzar las dos piezas del BALCÓN,
				# no contar todas las piezas señalizadas de la aventura.
				if world == 3 and str(prize_map[item.position]) in route_labels:
					route_prizes.append(item)
				elif world == 3 and str(prize_map[item.position]) not in ["escalones", "junto al espejo"]:
					new_solar_prizes.append(item)
				elif world != 5 or str(prize_map[item.position]) in ["geoda", "eco de notas"]:
					prizes.append(item)
			check(prizes.size() == 2 and prizes.all(func(item: ForestCollectible): return not item.taken and item.has_meta("route_pickup")),
				_label + (" dos piezas históricas del balcón separadas de su cristal único" if world == 5 and number == 3 else " dos piezas históricas ya presupuestadas en el balcón"))
			if world == 3:
				check(new_solar_prizes.size() == 2 and new_solar_prizes.all(func(item: ForestCollectible): return not item.taken and item.has_meta("route_pickup")),
					_label + " dos piezas reubicadas del mismo roster señalan las cámaras nuevas")
				check(route_prizes.size() == 2 and route_prizes.all(func(item: ForestCollectible): return not item.taken and item.has_meta("route_pickup")),
					_label + " dos piezas del mismo roster señalizan las nuevas decisiones espaciales")
			if world == 3:
				var station := stage.get_node_or_null("SolarCounterweights") as SOLAR
				if check(station != null, _label + " sustituye el desvío sin sustituir sus heliostatos"):
					await _solar(station, prizes)
			else:
				var echo := stage.get_node_or_null("CrystalEchoFork") as ECHO
				if check(echo != null and stage.has_node("CrystalResonance"), _label + " cámara de geoda original y nuevo desvío por contacto"):
					await _crystal(echo, prizes)
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)
	for path in [_progress_path, _progress_path + ".progress"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(path + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ESPEJOS Y ECOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _soles_on(deck: AnimatableBody2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() == deck:
			return true
	return false


func _double_jump(x: float, y: float) -> bool:
	hero.controls.set_virtual_action(&"jump", false)
	await step(2)
	hero.controls.set_virtual_action(&"jump", true)
	for frame in 112:
		if frame == 13:
			hero.controls.set_virtual_action(&"jump", false)
		elif frame == 18:
			hero.controls.set_virtual_action(&"jump", true)
		var offset := x - hero.position.x
		var steer := clampf(offset / 25.0, -1.0, 1.0)
		hero.controls.set_virtual_axis(steer)
		await step(1)
		if frame > 20 and hero.is_on_floor():
			var found := absf(hero.position.y - y) < 3.0
			hero.controls.clear_virtual()
			await step(3)
			return found
	hero.controls.clear_virtual()
	return false


func _solar(station: SOLAR, prizes: Array[ForestCollectible]) -> void:
	var baseline_left := station.left.position.y
	var baseline_right := station.right.position.y
	var ax := station.position.x
	hero.respawn(Vector2(ax + station.PEDAL.x, 600.0))
	await step(8)
	check(not station.high_route and station.lift == 0.0, _label + " no gira por pasar andando")
	_touch(Vector2(335, 330), true)
	await step(2)
	_touch(Vector2(335, 330), false)
	await step(60)
	check(station.high_route, _label + " el salto táctil activa el espejo al aterrizar")
	await step(84)
	check(absf(station.left.position.y - station.left_top.y) < 1.0
		and station.left.position.y < baseline_left - 120 and station.right.position.y > baseline_right + 50,
		_label + " el torno sube una losa física y baja la otra")
	hero.respawn(Vector2(ax + 67.0, 600.0))
	await step(8)
	var lesson := await jump_to(ax + 71.0, 528.0)
	check(lesson, _label + " la primera repisa permite mirar sin peligro")
	var boarding := lesson and await _double_jump(ax + station.left_top.x + 23.0, station.left_top.y)
	check(boarding and _soles_on(station.left), _label + " sube a la losa alzada con el mismo doble salto")
	var high := boarding and await _double_jump(ax + station.balcony.position.x + 33.0, station.balcony.position.y)
	check(high, _label + " salto físico de la losa al balcón")
	if high:
		await walk_to(ax + station.balcony.end.x - 18.0, 100)
		check(prizes.size() == 2 and prizes.all(func(item: ForestCollectible): return item.taken),
			_label + " ambos soles se recogen al recorrer el balcón")
	stage.respawn_player()
	await step(15)
	check(not station.high_route and is_zero_approx(station.lift) and absf(station.left.position.y - baseline_left) < 1.0,
		_label + " reaparecer antes del desvío rearma el espejo")


func _crystal(echo: ECHO, prizes: Array[ForestCollectible]) -> void:
	var ax := echo.position.x
	var level := stage.DEFINITION.level_number
	var special: ForestCollectible
	var common_before: ForestCollectible
	var common_after: ForestCollectible
	if level == 3:
		special = _historical_item("crystal/47170/266")
		common_before = _historical_item("leaf/15140/551")
		common_after = _historical_item("leaf/15330/551")
		if not check(is_instance_valid(special) and special.crystal and special.position == stage.get_meta(&"crystal_v2_fork_reward", Vector2.INF)
			and is_instance_valid(common_before) and common_before.position == Vector2(14320,448)
			and is_instance_valid(common_after) and common_after.position == Vector2(15430,448),
			_label + " el cristal histórico exclusivo queda en la galería y las dos comunes conservan ID fuera de ella"):
			return
		hero.respawn(Vector2(ax - 230.0, 600.0))
		await step(9)
		if not check(await _collect_above_floor(common_before), _label + " recoge la esquirla histórica anterior con salto real"):
			return
		if not await walk_to(ax + 40.0, 160):
			return
	else:
		hero.respawn(Vector2(ax + 40.0, 600.0))
		await step(9)
	check(echo.pulse_count == 0 and echo.second.collision_layer == 0 and not echo.second.visible,
		_label + " no hay compás que materialice la segunda geoda sin pisadas")
	if level == 3:
		var low_call := await walk_to(ax + ECHO.LOW_PAD.x, 100)
		if not check(low_call and not echo.high_route and echo.pulse_count == 1, _label + " la placa baja elige ramal corto físicamente"):
			return
		if not await _traverse_echo(echo, false):
			return
		if not check(not special.taken, _label + " el ramal corto no concede el cristal de la galería alta"):
			return
		if not check(await _collect_above_floor(common_after), _label + " recoge la esquirla histórica posterior con salto real"):
			return
		# Retornar a la otra placa usando el suelo de verdad. No recolocar
		# al jugador ni forzar selector de rama desde una geoda activa.
		if not check(await walk_to(ax + 72.0, 290), _label + " vuelve por el suelo hasta la elección alta"):
			return
	elif level == 2:
		if not check(await walk_to(ax + ECHO.LOW_PAD.x, 100) and echo.pulse_count == 1,
			_label + " placa inferior eleva la primera recepción"):
			return
		if not await walk_to(ax + ECHO.HIGH_PAD.x, 100):
			return
	var lesson := await jump_to(ax + ECHO.HIGH_PAD.x, ECHO.HIGH_PAD.y)
	check(lesson, _label + " la repisa permite aprender el pulso sin caer")
	var initial := echo.cycle
	var first_at := echo.first.position
	paused = true
	await step(45)
	paused = false
	check(is_equal_approx(echo.cycle, initial) and echo.first.position == first_at,
		_label + " el pulso y las cubiertas no avanzan bajo pausa")
	if not lesson:
		return
	check(echo.pulse_count == 1 and echo.high_route and echo.second.collision_layer == 0,
		_label + " primer pulso visible y segunda geoda aún inactiva")
	if not await _traverse_echo(echo, true):
		return
	var high := await _double_jump(ax + echo.high_bank.position.x + 34.0, echo.high_bank.position.y)
	check(high, _label + " salta a la veta alta desde la geoda")
	if high:
		await walk_to(ax + echo.high_bank.end.x - 18.0, 100)
		if level == 3:
			check(special.taken and common_before.taken and common_after.taken
				and stage.collection_progress.has_item(special.persistent_id),
				_label + " recoge el cristal exclusivo en la galería por contacto y persisten los tres IDs")
		else:
			check(prizes.size() == 2 and prizes.all(func(item: ForestCollectible): return item.taken),
				_label + " recoge esquirlas físicas sin alterar las placas")
	stage.respawn_player()
	await step(8)
	check(echo.pulse_count == 0 and echo.phase == ECHO.Phase.IDLE and echo.second.collision_layer == 0,
		_label + " farol restaura la ruta sin conservar ecos o apoyos antiguos")


func _historical_item(suffix: String) -> ForestCollectible:
	var id := stage.DEFINITION.level_id + "/" + suffix
	for item in stage.collectibles:
		if item.persistent_id == id:
			return item
	return null


func _collect_above_floor(item: ForestCollectible) -> bool:
	# La gema común está a 152 px del suelo, al alcance del cuerpo de
	# Diego en el salto; no se llama al método de recogida ni se baja.
	if not is_instance_valid(item) or item.taken or not await walk_to(item.position.x, 170):
		return false
	for step_index in 90:
		var dx := item.position.x - hero.position.x
		if hero.is_on_floor() and absf(hero.position.y - 600.0) < 4.0 and absf(dx) < 7.0 and absf(hero.velocity.x) < 12.0:
			break
		hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.12) / 30.0, -0.75, 0.75))
		await step(1)
	hero.controls.clear_virtual()
	if not hero.is_on_floor() or absf(hero.position.y - 600.0) > 4.0:
		return false
	hero.controls.request_tap_jump()
	var left_floor := false
	for tick in 105:
		var dx := item.position.x - hero.position.x
		hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.10) / 30.0, -0.6, 0.6))
		await step(1)
		left_floor = left_floor or not hero.is_on_floor()
		if left_floor and hero.is_on_floor():
			break
	hero.controls.clear_virtual()
	return item.taken and stage.collection_progress.has_item(item.persistent_id) and hero.is_on_floor()


func _traverse_echo(echo: ECHO, high: bool) -> bool:
	for frame in 130:
		if echo._motion_age >= ECHO.CALL_TIME - 0.00001:
			break
		await step(1)
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	for frame in 105:
		var offset := echo.first.global_position.x - 7.0 - hero.global_position.x - hero.velocity.x * 0.10
		hero.controls.set_virtual_axis(clampf(offset / 30.0, -0.89, 0.89))
		await step(1)
		if _soles_on(echo.first):
			break
	hero.controls.clear_virtual()
	var on_first := _soles_on(echo.first)
	if not check(on_first, _label + " aborda físicamente la primera geoda desde su placa"):
		return false
	for frame in 220:
		if echo.alignment > 0.999 and echo.phase == ECHO.Phase.JOINED:
			break
		await step(1)
	await step(2)
	if not check(echo.pulse_count == 2 and echo.second.collision_layer == 1 and echo.high_route == high
		and absf(echo.first.position.y - echo.second.position.y) < 1.0 and absf(echo.second.position.x - echo.first.position.x - 140.0) < 1.0,
		_label + " el peso real alinea y fija dos suelos, no solo el dibujo"):
		return false
	for frame in 108:
		var goal := echo.second.global_position.x + 21.0
		hero.controls.set_virtual_axis(clampf((goal - hero.global_position.x - hero.velocity.x * 0.11) / 25.0, -0.90, 0.90))
		await step(1)
		if _soles_on(echo.second) and absf(hero.global_position.x - goal) < 7.0 and absf(hero.velocity.x) < 14.0:
			break
	hero.controls.clear_virtual()
	if not check(_soles_on(echo.second), _label + " cruza la unión sin un salto adicional"):
		return false
	var warning_observed := false
	for frame in 200:
		warning_observed = warning_observed or echo.warning_active
		if echo.phase == ECHO.Phase.ARRIVED:
			break
		await step(1)
	if not check(warning_observed and echo.phase == ECHO.Phase.ARRIVED and _soles_on(echo.second)
		and echo.second.position.distance_to(echo._delivery_point()) < 2.0,
		_label + " avisa y transporta al pasajero sobre la geoda a la cota elegida"):
		return false
	if not high:
		var exit := echo.position.x + echo.high_bank.end.x + 40.0
		if not check(await walk_to(exit, 260) and absf(hero.position.y - 600.0) < 4.0,
			_label + " ramal corto vuelve al sendero firme"):
			return false
	return true

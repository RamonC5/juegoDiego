extends "res://tools/tests/test_swamp_volcanic_machines.gd"
## Entradas táctiles clásicas en las tres escenas reales. El tronco navega,
## cambia de vía y permite volver sin recolocar a Diego durante la travesía.

const TIDE := preload("res://game/features/levels/biomes/swamp_tide_crossing.gd")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-navigation-%d" % Time.get_ticks_usec()
	for number in [1, 2, 3]:
		main = (load("res://game/boot/campaign/world_06/level_%02d.tscn" % number) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.left_handed = false
		main.settings.show_touch = true
		main.settings.gesture_scale = 1.0
		main.touch.refresh()
		hero.controls.full_jump = number != 1
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		var channels: Array[RootSwamp] = []
		var longs: Array[RootSwamp] = []
		for child in stage.get_children():
			if child is RootSwamp:
				var id := String(child.raft.definition.platform_id)
				if id.contains("_channel_"):
					channels.append(child)
				elif id.contains("_long_"):
					longs.append(child)
		var tide := stage.get_node_or_null("MuelleBajamar") as TIDE
		if check(channels.size() == (0 if number == 2 else 1) and longs.size() == (3 if number == 3 else 1)
				and ((tide != null) == (number == 2)),
				"6-%d: conserva las travesías salvo los islotes que convierten 6-2 en bajamar" % number):
			if number == 2:
				await _exercise_tide(tide)
			else:
				await _exercise(channels[0], number)
			await _exercise(longs[0], number)
			if number == 3:
				await _exercise_sluice(longs[0])
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		await step(4)
	print("NAVEGACIÓN PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _exercise(crossing: RootSwamp, number: int) -> void:
	var prefix := "6-%d: " % number
	var bank := crossing.near_bank + Vector2(-32.0, -15.0)
	var other := crossing.far_bank + Vector2(40.0, -15.0)
	stage.respawn_position = bank
	stage.respawn_player()
	await step(8)
	var ray := PhysicsRayQueryParameters2D.create(stage.to_global(Vector2(crossing.near_bank.x + 370.0, 545.0)),
		stage.to_global(Vector2(crossing.near_bank.x + 370.0, 680.0)), 1)
	check(stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(),
		prefix + "los viejos islotes no ofrecen un suelo de avance paralelo")
	if not check(await _board_touch(crossing.raft), prefix + "sube desde terreno firme con toque de salto"):
		return
	await _shift(crossing.raft, 0.0, 28)
	axis(0.0)
	await step(36)
	var stop := crossing.travel
	await step(35)
	check(absf(crossing.travel - stop) < 0.004 and crossing.raft.carries(hero),
		prefix + "el centro detiene el tronco; esperar no lo mueve")
	var calm := false
	for i in 300:
		_trim(crossing.raft, 49.0)
		await step(1)
		if crossing.fork == 1 and crossing.travel > 0.31:
			calm = true
			break
	check(calm, prefix + "un poco de peso toma el remanso")
	var reverse_at := crossing.travel
	await _shift(crossing.raft, -56.0, 38)
	for i in 95:
		_trim(crossing.raft, -56.0)
		await step(1)
		if crossing.travel + 0.16 < reverse_at:
			break
	check(crossing.travel + 0.16 < reverse_at and crossing.raft.carries(hero), prefix + "la punta opuesta invierte el trayecto sin desmontar")
	var low := false
	var second := false
	for i in 470:
		_trim(crossing.raft, 88.0)
		await step(1)
		if crossing.fork == 2 and crossing.travel < 0.50:
			low = true
		if crossing.fork == 2 and crossing.travel > 0.60:
			second = true
		if crossing.travel == 1.0 or hero.dead:
			break
	axis(0.0)
	check(low and (crossing.fork_count < 2 or second), prefix + "el peso alto toma la vía rápida en la curva o curvas")
	if not check(crossing.travel == 1.0 and crossing.raft.carries(hero), prefix + "alcanza el amarre opuesto sobre el mismo tronco"):
		return
	check(await _jump_ashore(other), prefix + "salta a tierra firme con el mismo gesto")
	stage.respawn_position = bank
	stage.respawn_player()
	await step(9)
	check(crossing.travel == 0.0 and crossing.fork == 0 and is_zero_approx(crossing.speed),
		prefix + "el guardado anterior rearma solo la travesía")


func _exercise_tide(tide: TIDE) -> void:
	var bank := tide.position + Vector2(-tide.PAD_CENTER, 0)
	stage.respawn_position = bank
	stage.respawn_player()
	await step(8)
	var middle := tide.position + tide.LOW[0].get_center()
	check(not tide.low_tide and not _mud_support(middle), "6-2: pleamar oculta el barro y su colisión")
	_vertical(1)
	await step(5)
	touch(11, MOVE, false)
	check(tide.low_tide and hero.is_on_floor(), "6-2: agacharse sobre la raíz de la orilla abre el desagüe")
	var level := tide.water_level
	paused = true
	await step(30)
	check(is_equal_approx(tide.water_level, level), "6-2: la pausa detiene la bajamar")
	paused = false
	axis(1)
	await step(13)
	axis(0)
	check(await _tide_route(tide, true, 1), "6-2: el sendero de barro permite cruzar cuando baja el agua")
	check(await _tide_route(tide, true, -1), "6-2: el barro deja volver sin recargar la fase")
	check(_mud_support(middle), "6-2: el apoyo descubierto existe físicamente")
	stage.respawn_position = tide.position + Vector2(tide.width + 95, 0)
	stage.respawn_player()
	await step(6)
	check(tide.low_tide, "6-2: reaparición al otro lado conserva el paso resuelto")
	_vertical(1)
	await step(38)
	touch(11, MOVE, false)
	check(not tide.low_tide and not _mud_support(middle), "6-2: la orilla contraria puede volver a inundarlo")
	check(await _tide_route(tide, false, -1), "6-2: las raíces altas permiten cruzar con pleamar")
	stage.respawn_position = bank
	stage.respawn_player()
	await step(8)
	check(not tide.low_tide and is_equal_approx(tide.water_level, tide.WATER_HIGH),
		"6-2: el farol previo rearma el desagüe")


func _tide_route(tide: TIDE, low: bool, direction: int) -> bool:
	var near := tide.position.x - 26.0 if direction == 1 else tide.position.x + tide.width + 26.0
	axis(float(direction))
	for i in 48:
		if (near - hero.position.x) * direction < 3.0:
			break
		await step(1)
	axis(0.0)
	if low:
		var mud_end := tide.position.x + (tide.width - 45.0 if direction == 1 else 45.0)
		var walked_mud := false
		axis(float(direction))
		for i in 190:
			if rides_floor(tide._mud_bodies[0]) and absf(hero.position.x - (tide.position.x + tide.width * 0.5)) < 185.0:
				walked_mud = true
			if (mud_end - hero.position.x) * direction < 4.0 or hero.dead:
				break
			await step(1)
		axis(0)
		# El amarre oblicuo y la cubierta encallada tienen pendiente y
		# diferencia de cota. Esperar el asentamiento físico al soltar el
		# pulgar antes de pedir el salto de desembarco.
		await step(6)
		# Una vez que el vado físico se ha transitado, el punto de salida
		# puede estar en el muelle flotante oblicuo y no en y648 exacto.
		if hero.dead or not hero.is_on_floor() or not walked_mud or absf(hero.position.y - tide.position.y) > 56.0:
			print("VADO: contacto barro=%s suelo=%s altura=%.1f" % [walked_mud, hero.is_on_floor(), hero.position.y])
			return false
	else:
		var rails: Array = tide.HIGH.duplicate()
		if direction < 0:
			rails.reverse()
		for deck: Rect2 in rails:
			if not await _jump_ashore(tide.position + Vector2(deck.get_center().x, deck.position.y)):
				return false
	var end_x := tide.width + 52.0 if direction == 1 else -52.0
	return await _jump_ashore(tide.position + Vector2(end_x, 0.0))


func _mud_support(at: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(at - Vector2(0, 40), at + Vector2(0, 25), 1)
	return not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _exercise_sluice(crossing: RootSwamp) -> void:
	if not check(crossing.has_sluice and crossing._sluice_vines.size() == 2,
			"6-3: hay un nudo real del canal a cada lado"):
		return
	var bank := crossing.near_bank + Vector2(-92.0, -15.0)
	stage.respawn_position = bank
	stage.respawn_player()
	await step(8)
	_vertical(-1)
	tap(8, JUMP)
	for i in 36:
		await step(1)
		if crossing.diverted:
			break
	touch(11, MOVE, false)
	if not check(crossing.diverted and hero.attached_vine == crossing._sluice_vines[0],
			"6-3: un salto y el gesto arriba enganchan la liana y desvían el agua"):
		return
	await step(15)
	if not check(await _jump_ashore(crossing.near_bank + Vector2(-28.0, -15.0)),
			"6-3: suelta el nudo y vuelve a la orilla"):
		return
	if not check(await _board_touch(crossing.raft), "6-3: embarca en el mismo tronco tras liberar la compuerta"):
		return
	var stopped := false
	for i in 430:
		_trim(crossing.raft, 82.0)
		await step(1)
		if crossing.depth > 80.0 and crossing.raft.carries(hero) and absf(crossing.speed) < 8.0 and crossing.travel > 0.18:
			stopped = true
			break
	axis(0)
	check(stopped and not hero.crouching and crossing.travel < 0.65,
		"6-3: el raudal frena antes de la rama sólida si Diego no está agachado")
	_vertical(1)
	var crossed_deep := false
	var beneath := false
	for i in 630:
		_trim(crossing.raft, 82.0)
		await step(1)
		crossed_deep = crossed_deep or (crossing.depth > 80.0 and crossing.raft.carries(hero))
		var feet_x := hero.position.x - crossing.position.x
		if feet_x > crossing.low_branch.position.x + 30.0 and feet_x < crossing.low_branch.end.x - 30.0 and crossing.raft.carries(hero):
			beneath = beneath or (hero.crouching and not hero.can_stand())
		if crossing.travel == 1.0 or hero.dead:
			break
	axis(0)
	touch(11, MOVE, false)
	check(crossed_deep and beneath and crossing.travel == 1.0 and not hero.dead,
		"6-3: navegar agachado bajo la rama real alcanza físicamente la otra orilla")
	stage.respawn_position = bank
	stage.respawn_player()
	await step(6)
	check(not crossing.diverted and is_zero_approx(crossing.depth),
		"6-3: volver al farol previo cierra la compuerta")


func _vertical(direction: float) -> void:
	touch(11, MOVE, true)
	var event := InputEventScreenDrag.new()
	event.index = 11
	event.position = MOVE + Vector2(0.0, direction * 108.0)
	root.push_input(event, true)


func _trim(raft: ForestMovingPlatform, relative: float) -> void:
	var target := raft.position.x + relative
	var error := target - hero.position.x - hero.velocity.x * 0.10
	axis(clampf(error / 51.0, -0.78, 0.78) if absf(error) > 5.0 else 0.0)


func _shift(raft: ForestMovingPlatform, relative: float, frames: int) -> void:
	for i in frames:
		_trim(raft, relative)
		await step(1)


func _board_touch(raft: ForestMovingPlatform) -> bool:
	tap(8, JUMP)
	for i in 110:
		_trim(raft, 0.0)
		await step(1)
		if raft.carries(hero):
			axis(0.0)
			return true
	axis(0.0)
	return false


func _jump_ashore(land: Vector2) -> bool:
	tap(8, JUMP)
	for i in 112:
		var offset := land.x - hero.position.x - hero.velocity.x * 0.08
		axis(clampf(offset / 45.0, -0.9, 0.9) if absf(offset) > 5.0 else 0.0)
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - land.y) < 4.0 and absf(hero.position.x - land.x) < 32.0:
			axis(0.0)
			return true
	axis(0.0)
	return false

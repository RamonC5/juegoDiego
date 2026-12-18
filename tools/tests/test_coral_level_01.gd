extends "res://tools/tests/test_forest_route.gd"
## Controles reales para todo el recorrido. Se aísla el combate durante la navegación.


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var entrance: Control = load("res://game/boot/entrance.tscn").instantiate()
	entrance.initial_page = &"map"
	root.add_child(entrance)
	current_scene = entrance
	await step(4)
	entrance.world_map.world_buttons[1].pressed.emit()
	await step(8)
	var adventures := current_scene as ForestAdventureMenu
	if not check(adventures != null and adventures.world_id == "world_02", "El mapa abre el selector de Costa de Coral"):
		quit(1)
		return
	adventures.level_buttons[0].pressed.emit()
	await step(8)
	main = current_scene as Node2D
	if not check(main != null and main.stage is CoralStage, "El selector abre Costa de Coral 2-1"):
		quit(1)
		return
	hero = main.player
	stage = main.stage
	var storage: String = "user://coral01-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	main.progress = LevelProgress.new(storage)
	check(main._hud_title.text == "2–1" and stage.DEFINITION.key_definition.theme_id == &"coral",
		"Nivel 2–1 y llaves de coral")
	check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 3,
		"Exactamente tres llaves y tres faroles")
	check(stage.moving_platforms.size() == 5, "Cinco balsas físicas")
	await _check_pinza_marea()
	hero.respawn(stage.DEFINITION.spawn)
	hero.invulnerability = 100000.0
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
	await step(10)
	var ferry_index: int = 0
	for region in range(16):
		var x: float = stage.DEFINITION.region_starts[region].x
		if region in [4, 8, 12]:
			if not check(await _move_to(x + 180) and stage.active_checkpoint_index == region / 4 - 1 and hero.health == 2,
					"Farol %d por contacto físico sin curación" % (region / 4)):
				_finish()
				return
		if region in [2, 6, 9, 12, 14]:
			var ferry: ForestMovingPlatform = stage.moving_platforms[ferry_index]
			var crossed: bool = await _dive_for_first_key(ferry) if region == 2 else await _cross_ferry(ferry)
			var label := "Primera llave mediante buceo real en el canal" if region == 2 else "Balsa %d de muelle a muelle" % (ferry_index + 1)
			if not check(crossed, label):
				_finish()
				return
			ferry_index += 1
		if region in [4, 10]:
			if not check(await _cross_rocks(x), "Cruce de charcos por rocas"):
				_finish()
				return
		if region in [7, 13]:
			if not check(await _collect_key(x), "Ascenso y recogida física de la llave %d" % ([7, 13].find(region) + 2)):
				_finish()
				return
		if region == 8:
			if not check(await _cross_roof(), "La ruta principal pasa por encima de la gruta"):
				_finish()
				return
	check(not stage._secret_life_taken() and hero.health == 2, "La gruta es opcional")
	check(await _move_to(stage.DEFINITION.goal.x - 20) and stage.completed, "Las tres llaves permiten completar el nivel")
	check(LevelProgress.new(storage).is_completed("world_02_level_01"), "La victoria se guarda por ID")
	await step(110)
	check(main._next_level_button.is_visible_in_tree() and "2–2" in main._next_level_button.text,
		"El menú de victoria de 2-1 ofrece continuar a 2-2")
	print("COSTA 2-1: %.1f segundos de ruta automática sin combate." % stage.seconds)
	main._next_level_button.pressed.emit()
	await step(8)
	main = current_scene as Node2D
	if not check(main != null and main.stage.DEFINITION.level_id == "world_02_level_02", "Continuar abre Costa de Coral 2-2"):
		quit(1)
		return
	main.queue_free()
	await step(3)
	main = load("res://game/boot/coral_level_01.tscn").instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	hero = main.player
	stage = main.stage
	hero.respawn(stage.DEFINITION.secret_grove + Vector2(-70, 0))
	check(await _check_grotto(), "Entrada baja, vida única y retorno por las rocas")
	_finish()


func _check_pinza_marea() -> void:
	# Consulta el estado de la instancia ya creada. Este arnés también es
	# base de otras rutas; no debe precargar el script de fauna antes del jugador.
	var enemy: Variant = null
	for contender in stage.enemies:
		if contender.kind == "pinzamarea" and contender.is_in_group("biome_fauna"):
			enemy = contender
			break
	if not check(enemy != null and enemy.has_visible_art() and enemy.design.attack == "claw",
			"Pinzamarea es un cangrejo nativo jugable con pinza anunciada"):
		return
	var actions: Dictionary = enemy.get_script().get_script_constant_map()["Action"]
	for contender in stage.enemies:
		if contender != enemy:
			contender.set_physics_process(false)
			contender.collision_layer = 0
			contender._contact.monitoring = false
	var start: float = enemy.position.x
	await step(35)
	check(absf(enemy.position.x - start) > 10.0 and not enemy.can_see_player(),
		"Pinzamarea patrulla de lado y no detecta a Diego desde la salida")
	hero.respawn(enemy.position - Vector2(float(enemy.design.reach) * 0.65, 0.0))
	var health: int = hero.health
	for frame in 90:
		await step(1)
		if enemy.action == actions.TELL:
			break
	if not check(enemy.action == actions.TELL and enemy.can_see_player() and enemy.strike_count == 0,
			"Al detectar a Diego, primero anuncia hacia el lado correcto"):
		return
	var aim: Vector2 = enemy.aimed_at
	var harmless_warning := true
	var warning_frames := 0
	while enemy.action == actions.TELL and warning_frames <= 90:
		harmless_warning = harmless_warning and hero.health == health and enemy.aimed_at == aim
		warning_frames += 1
		await step(1)
	check(harmless_warning and warning_frames >= floori(float(enemy.design.windup) * 60.0) - 1
		and aim.x < enemy.position.x and enemy.action == actions.STRIKE,
		"La pinza avisa durante toda su ventana sin daño ni reorientación")
	for frame in 65:
		await step(1)
		if enemy.action == actions.RECOVER:
			break
	if not check(enemy.action == actions.RECOVER and enemy.strike_count == 1 and hero.health == health - 1,
			"Solo la pinza activa quita un corazón y deja una apertura"):
		return
	hero.respawn(enemy.position - Vector2(0, 180))
	health = hero.health
	for frame in 60:
		await step(1)
		if not enemy.active:
			break
	check(not enemy.active and hero.velocity.y < 0 and hero.health == health,
		"Pisotón real durante la recuperación: rebote y ningún daño a Diego")


func _move_to(x: float, limit: int = 1800) -> bool:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for frame in limit:
		if stage.completed:
			return true
		if hero.dead:
			return false
		var diff: float = x - hero.position.x
		if absf(diff) < 8.0:
			hero.controls.set_virtual_axis(0)
			await step(8)
			return true
		hero.controls.set_virtual_axis(signf(diff))
		await step(1)
	hero.controls.set_virtual_axis(0)
	return false


func _board_ferry(ferry: ForestMovingPlatform) -> bool:
	var left: float = ferry.definition.start_position.x - 156
	if not await _move_to(left - 29):
		return false
	for frame in 850:
		if ferry.position.x < ferry.definition.start_position.x + 4:
			break
		await step(1)
	hero.controls.request_tap_jump()
	for frame in 75:
		var diff: float = ferry.position.x - hero.position.x
		hero.controls.set_virtual_axis(signf(diff) if absf(diff) > 13 else 0.0)
		await step(1)
		if ferry.carries(hero):
			break
	hero.controls.clear_virtual()
	return ferry.carries(hero)


func _cross_ferry(ferry: ForestMovingPlatform) -> bool:
	if not await _board_ferry(ferry):
		return false
	var right: float = ferry.definition.end_position.x + 156.0
	for frame in 800:
		if ferry.position.x > ferry.definition.end_position.x - 8:
			return await jump_to(right + 45, 600)
		await step(1)
	return false


func _dive_for_first_key(ferry: ForestMovingPlatform) -> bool:
	var coral := stage as CoralStage
	var water: CoralWater
	for channel in coral.dive_waters:
		if channel.has_key:
			water = channel
			break
	if water == null or stage.collected_keys.has(0) or not await _board_ferry(ferry):
		return false
	var key_x: float = stage.level_keys[0].position.x
	var deepest := 0.0
	hero.controls.set_virtual_action(&"crouch", true)
	for frame in 340:
		var distance := key_x - hero.position.x
		hero.controls.set_virtual_axis(clampf(distance / 61.0, -1.0, 1.0))
		await step(1)
		if hero.swim_water == water:
			deepest = maxf(deepest, hero.position.y - CoralWater.SURFACE)
		if stage.collected_keys.has(0):
			break
	hero.controls.clear_virtual()
	if not stage.collected_keys.has(0) or deepest < 205.0 or hero.dead:
		return false
	# La brazada horizontal conserva la profundidad. Subir y avanzar a la vez.
	hero.controls.set_virtual_axis(1.0)
	hero.controls.set_virtual_action(&"climb_up", true)
	var right := water.global_position.x + water.width
	for frame in 400:
		await step(1)
		if hero.position.x > right + 26.0 and absf(hero.position.y - 600.0) < 4.0 and not is_instance_valid(hero.swim_water):
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	return false


func _cross_rocks(x: float) -> bool:
	return await _move_to(x + 1518) \
		and await jump_to(x + 1705, 620) \
		and await jump_to(x + 1908, 557) \
		and await jump_to(x + 2125, 620) \
		and await jump_to(x + 2305, 600)


func _collect_key(x: float) -> bool:
	var count: int = stage.collected_keys.size()
	if not await _move_to(x + 1335) or not await jump_to(x + 1480, 512):
		return false
	if not await _move_to(x + 1648) or not await jump_to(x + 1802, 415):
		return false
	if not await _move_to(x + 2028) or not await jump_to(x + 2182, 325):
		return false
	return await _move_to(x + 2295) and stage.collected_keys.size() == count + 1 \
		and await _move_to(x + 2900)


func _cross_roof() -> bool:
	var x: float = stage.DEFINITION.secret_grove.x
	return await _move_to(x - 268) and await jump_to(x - 151, 508) \
		and await _move_to(x - 96) and await jump_to(x + 70, 430) \
		and await _move_to(x + 1292) and await jump_to(x + 1580, 600)


func _check_grotto() -> bool:
	var x: float = stage.DEFINITION.secret_grove.x
	await step(8)
	hero.controls.set_virtual_axis(1)
	await step(35)
	if hero.position.x >= x:
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	for frame in 260:
		await step(1)
		if hero.position.y > 640:
			break
	hero.controls.clear_virtual()
	await step(48)
	if hero.position.y < 840 or hero.dead:
		return false
	if not await _move_to(x + 920) or not stage._secret_life_taken() or hero.maximum_health != 4:
		return false
	if not await _move_to(x + 1118) or not await jump_to(x + 1235, 762) \
		or not await _move_to(x + 1283) or not await jump_to(x + 1403, 684) \
		or not await _move_to(x + 1450) or not await jump_to(x + 1585, 600) or hero.dead:
		return false
	hero.respawn(Vector2(x + 920, 855))
	await step(8)
	return stage._secret_life_taken() and hero.maximum_health == 4

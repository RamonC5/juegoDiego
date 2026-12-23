extends "res://tools/tests/test_coral_level_01.gd"
## Pruebas de rutas 6-1 a 6-3, con controles de movimiento reales y combate aislado.

const IDS: Array[String] = ["El primer manglar", "El muelle sumergido", "El corazón del pantano"]


# Las ventanas del péndulo usan ticks físicos, no el render. A 30 FPS
# esperar también process_frame se salta pasos del balanceo.
func step(count: int) -> void:
	for frame in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		var path: String = "user://pantano-route-%d-%d-%d.json" % [number, OS.get_process_id(), Time.get_ticks_usec()]
		var data: ForestLevelDefinition = load("res://game/data/worlds/world_06/level_%02d.tres" % number)
		if not check(data != null and data.subtitle == IDS[number - 1], "Carga la aventura 6-%d" % number):
			quit(1)
			return
		main = load("res://game/boot/campaign/world_06/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(path + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(path)
		stage = main.stage
		hero = main.player
		data = stage.DEFINITION
		hero.health = 2
		hero.invulnerability = 100000.0
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(10)
		check(stage.level_keys.size() == 3 and not stage.exit_door.is_open and data.key_definition.theme_id == &"raices",
			"Tres llaves de raíces y salida cerrada")
		check(stage.checkpoint_positions().size() == 2 and data.crystal_positions.size() == 3,
			"Dos faroles y cristales opcionales por aventura")
		check(stage.campaign_secret != null and data.secret_grove.x < 0 and data.canopy_secret.x < 0,
			"Se conserva el secreto de campaña existente en lugar de añadir una gruta del bosque")
		if number == 1 and not check(await _manual_practice(stage.vine_crossings[0]),
				"Agarrar, trepar manualmente y aterrizar en el claro seguro"):
			_finish()
			return
		for i in data.key_positions.size():
			var key_at: Vector2 = data.key_positions[i]
			if not check(await _take_key(key_at, i + 1), "Llave física %d de 6-%d" % [i + 1, number]):
				_finish()
				return
			check(not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), "Recoger llaves no inserta ni abre la salida")
		for i in data.checkpoints.size():
			var at: Vector2 = data.checkpoints[i]
			hero.respawn(at + Vector2(-105, 0))
			hero.health = 2
			await step(7)
			check(await _move_to(at.x + 55) and stage.active_checkpoint_index == {0: 0, 1: 0, 2: 1}[i] and hero.health == 2,
				"Claro %d físico sin curación y solo guardan los señalados" % (i + 1))
		if number == 2:
			if not check(await cross_vine_ravine(0, true), "Cruce principal de cinco lianas con saltos reales"):
				_finish()
				return
			if not check(await _try_ferry(stage.moving_platforms[0]), "Tronco flotante recorrido con contacto real"):
				_finish()
				return
		if number == 3:
			var bridge: RootBridge = stage.bridges[0]
			hero.respawn(Vector2(bridge.definition.pine_position.x - 100, 600))
			await step(8)
			if not check(await _move_to(bridge.definition.pine_position.x), "Camina hasta el flotador sin lanzar"):
				_finish()
				return
			await step(100)
			check(bridge.state == RootBridge.State.OPEN and await _move_to(bridge.definition.bridge_rect.end.x + 75),
				"El puente abierto soporta un cruce real")
		hero.respawn(data.goal + Vector2(-195, 0))
		await step(10)
		check(await _move_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed and LevelProgress.new(path).is_completed(data.level_id),
			"Puerta, victoria y guardado v1 para 6-%d" % number)
		main.queue_free()
		paused = false
		await step(6)
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(path + ".collection")
	print("PANTANO RUTAS: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)


func _manual_practice(crossing: ForestVineCrossing) -> bool:
	var start_x: float = crossing.position.x + 1615.0
	var vine: ForestSwingingVine = crossing.vines[0]
	hero.respawn(Vector2(start_x, 600))
	await step(10)
	hero.controls.full_jump = true
	for frame in 340:
		var delta: float = vine.grip_global_position().x - hero.position.x
		hero.controls.set_virtual_axis(signf(delta) if absf(delta) > 10 else 0)
		if hero.is_on_floor() and frame % 15 == 0:
			hero.controls.request_tap_jump()
		await step(1)
		if hero.attached_vine == vine:
			break
	hero.controls.clear_virtual()
	if hero.attached_vine != vine:
		return false
	await step(10)
	if hero.vine_climb_distance > 1:
		return false
	hero.controls.set_virtual_action(&"climb_up", true)
	await step(34)
	hero.controls.set_virtual_action(&"climb_up", false)
	if hero.vine_climb_distance < 35.0:
		return false
	hero.controls.set_virtual_axis(-1)
	hero.controls.request_tap_jump()
	await step(54)
	hero.controls.clear_virtual()
	await step(32)
	return not hero.dead and hero.is_on_floor()


func _take_key(key_at: Vector2, expected: int) -> bool:
	var top: Rect2
	for platform in stage.DEFINITION.raised_platforms:
		if absf(platform.position.y - key_at.y - 49.0) < 2 and platform.has_point(key_at + Vector2(0, 50.0)):
			top = platform
			break
	if not top.has_area():
		return false
	var first_x: float = top.position.x - 639.0
	var middle_x: float = top.position.x - 325.0
	var middle_y: float = 426.0 - 8.0 * stage.DEFINITION.level_number
	hero.respawn(Vector2(first_x - 20, 600))
	await step(9)
	return await jump_to(first_x + 75, 508) and await _move_to(first_x + 247) \
		and await jump_to(middle_x + 65, middle_y) and await _move_to(middle_x + 258) \
		and await jump_to(top.position.x + 100, top.position.y) and await _move_to(key_at.x) \
		and stage.collected_keys.size() == expected


func _try_ferry(platform: ForestMovingPlatform) -> bool:
	hero.respawn(Vector2(platform.definition.start_position.x - 330, 600))
	await step(10)
	for child in stage.get_children():
		var crossing := child as RootSwamp
		if crossing != null and crossing.raft == platform:
			if not await _board_ferry(platform):
				return false
			if not await preload("res://tools/tests/swamp_steer.gd").ride(self, hero, crossing, 1.0):
				return false
			return await jump_to(crossing.far_bank.x + 45.0, 600.0)
	return false

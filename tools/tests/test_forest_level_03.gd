extends "res://tools/tests/test_forest_route.gd"
## Recorrido físico completo sin teletransportes, con enemigos aislados.
## Navegación, no curación y persistencia se contrastan aparte del combate existente.


func reach_station(station: RootBridgeDefinition) -> bool:
	var floor_y: float = station.pine_position.y + 26
	if not is_equal_approx(floor_y, 260):
		return await super.reach_station(station)
	var spring: ForestSpringPad
	for candidate in stage.spring_pads:
		if absf(candidate.position.x - station.pine_position.x + 255) < 2:
			spring = candidate
			break
	if spring == null or not await ground_to(spring.position.x - 120):
		return false
	hero.controls.set_virtual_action(&"jump", true)
	var bounced: bool = false
	for frame in 220:
		var target: float = station.pine_position.x if bounced else spring.position.x
		var distance: float = target - hero.position.x
		hero.controls.set_virtual_axis(signf(distance) if absf(distance) > 5 else 0.0)
		await step(1)
		if hero.velocity.y < -950:
			bounced = true
			hero.controls.set_virtual_action(&"jump", false)
		if bounced and hero.is_on_floor() and absf(hero.position.y - floor_y) < 4:
			hero.controls.clear_virtual()
			await step(5)
			return await walk_to(station.pine_position.x)
	hero.controls.clear_virtual()
	return false


func _run() -> void:
	var storage: String = "user://forest03-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progression := LevelProgress.new(storage + ".progress")
	var collection := CollectionProgress.new(storage)
	check(not ForestAdventureCatalog.scene_for("world_01_level_03", progression).is_empty(), "La aventura está disponible en una partida nueva")
	check(ForestAdventureCatalog.scene_for("invalid", progression).is_empty(), "Rechazar rutas desconocidas")
	check(progression.record_completion("world_01_level_02", {"seconds": 100, "keys": 3}) == OK, "Guardar victoria anterior")
	progression = LevelProgress.new(storage + ".progress")
	check(not ForestAdventureCatalog.scene_for("world_01_level_03", progression).is_empty(), "Guardado v1 conserva el acceso a Bosque 1-3")
	var menu := ForestAdventureMenu.new()
	menu.progress = progression
	root.add_child(menu)
	await step(3)
	check(not menu.level_buttons[2].disabled and menu.level_buttons[2].has_focus(), "Tercera aventura disponible con foco")
	menu.queue_free()
	await step(2)
	main = load("res://game/boot/forest_level_03.tscn").instantiate()
	main.collection_progress = collection
	root.add_child(main)
	stage = main.stage
	hero = main.player
	main.progress = progression
	await step(8)
	check(stage.DEFINITION.level_id == "world_01_level_03" and main._hud_title.text == "1–3", "Escena e interfaz del tercer nivel")
	check(stage.DEFINITION.subtitle == "Las raíces de Nudor" and stage.bridges[0].definition.display_name == "Las raíces antiguas", "Nombres acentuados conservados al cargar el recurso")
	check(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3, "Tres llaves y exactamente dos faroles")
	check(not is_instance_valid(stage.secret_grove) and not is_instance_valid(stage.canopy_secret), "Secreto pendiente, sin construir una ubicación no validada")
	check(stage.spring_pads.size() == stage.DEFINITION.spring_positions.size() and not stage.spring_pads.is_empty() and stage.enemies.size() == stage.DEFINITION.enemy_spawns.size() and stage.route_pacing.compact(main.level_definition).enemy_spawns.size() < main.level_definition.enemy_spawns.size() and stage.enemies.filter(func(e: ForestEnemy): return e.kind == "bananeco").size() == 4, "Contenido nuevo compuesto en el nivel real")
	check(stage.firefly != null, "El ayudante puede acompañar en la nueva aventura")
	hero.invulnerability = 100000.0
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false
	var windy := true
	for crossing: ForestVineCrossing in stage.vine_crossings:
		var first: ForestSwingingVine = crossing.vines[0]
		var second: ForestSwingingVine = crossing.vines[1]
		var gust_x := 0.0
		for i in 120:
			var t := float(i) / 30.0
			var calm := first.swing_amplitude * sin(t * ForestSwingingVine.SWING_SPEED + first.phase_offset)
			gust_x = maxf(gust_x, absf(sin(first.angle_at(t)) - sin(calm)) * first.length)
		windy = windy and crossing.gusts_enabled and gust_x > 32.0 and first.gust_side == -second.gust_side
	check(windy, "Los tres barrancos tienen ráfagas físicas que acercan las lianas por parejas")
	var vine_index: int = 0
	for gate in stage.root_gates:
		var index := int(str(gate.definition.gate_id).get_slice("_", 2))
		var natural := gate.has_meta(&"forest_rhythm_passage")
		if not natural and not check(await throw_station(gate.definition.stations[0]), "Tramo %d: ascenso y diana real" % index):
			_finish()
			return
		if index in [3, 7, 10]:
			if not check(await cross_vine_ravine(vine_index, false), "Tramo %d: cinco lianas sin teletransporte" % index):
				_finish()
				return
			vine_index += 1
		for bridge in stage.bridges:
			if bridge.state == RootBridge.State.CLOSED and bridge.definition.pine_position.x > stage.route_pacing.project(index * 4800.0) and bridge.definition.pine_position.x < gate.position.x:
				if not check(await throw_station(bridge.definition), "Tramo %d: desplegar puente" % index):
					_finish()
					return
		if natural and not check(await cross_natural_pass(gate), "Tramo %d: el nuevo paso se cruza por contacto" % index):
			_finish()
			return
		if not natural and not check(await throw_station(gate.definition.stations[1]), "Tramo %d: segunda diana real" % index):
			_finish()
			return
		if index in [3, 8, 14]:
			var origin_x: float = index * 4800
			if not check(await walk_to(stage.route_pacing.project(origin_x + 3950)) and await jump_to(stage.route_pacing.project(origin_x + 4025), 215)
				and await walk_to(stage.route_pacing.project(origin_x + 4080)) and await jump_to(stage.route_pacing.project(origin_x + 4240), 85)
				and await walk_to(stage.route_pacing.project(origin_x + 4290)) and await jump_to(stage.route_pacing.project(origin_x + 4445), -45), "Desvío máximo de cristal, con saltos reales"):
				_finish()
				return
		var safe_exit := gate.position.x + 110.0
		if not check(gate.is_open and await walk_to(safe_exit), "Tramo %d: cruce y retorno abierto" % index):
			_finish()
			return
		if index in [3, 8, 14]:
			var count: int = {3: 1, 8: 2, 14: 3}[index]
			if not check(await reach_canopy_key(count - 1) and stage.collected_keys.size() == count, "Llave de copa recogida por contacto físico"):
				_finish()
				return
		if index in [4, 8, 12]:
			check(stage.active_checkpoint_index == {4: 0, 8: 0, 12: 1}[index] and hero.health == 2, "Contacto con farol conserva las dos vidas actuales")
	check(stage.crystals == 3 and collection.count("crystal", "world_01_level_03") == 3, "Cristales opcionales persistentes y únicos")
	check(await ground_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed and not hero.dead, "Ruta completa hasta la salida con tres llaves")
	check(progression.is_completed("world_01_level_03"), "Resultado independiente del tercer nivel")
	var reopened := CollectionProgress.new(storage)
	check(reopened.count("crystal", "world_01_level_03") == 3, "Colección conservada al reabrir")
	print("BOSQUE 1-3: %.1f segundos de ruta automática protegida; duración humana pendiente." % stage.seconds)
	_finish()

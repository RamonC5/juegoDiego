extends "res://tools/tests/test_forest_route.gd"
## Comprueba interacción real en sitios representativos, no una partida continua.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch_paths: Array[String] = []
	for number in range(1, 4):
		var expected := "world_03_level_%02d" % number
		var data := load("res://game/data/worlds/world_03/level_%02d.tres" % number) as ForestLevelDefinition
		if not check(data != null and data.level_id == expected and data.level_number == number, "Identidad 3-%d" % number):
			quit(1)
			return
		var storage := "user://ruinas-%d-%d-%d" % [number, OS.get_process_id(), Time.get_ticks_usec()]
		scratch_paths.append(storage + ".progress")
		scratch_paths.append(storage + ".collection")
		var progress := LevelProgress.new(storage + ".progress")
		for earlier_world in ["world_01", "world_02"]:
			for node in ["level_01", "level_02", "level_03", "boss"]:
				progress.record_completion(earlier_world + "_" + node, {})
		for previous in range(1, number):
			progress.record_completion("world_03_level_%02d" % previous, {})
		var selector := ForestAdventureMenu.new()
		selector.world_id = "world_03"
		selector.progress = progress
		root.add_child(selector)
		current_scene = selector
		await step(4)
		check(not selector.level_buttons[number - 1].disabled, "Aventura disponible en el selector real")
		selector.level_buttons[number - 1].pressed.emit()
		await step(12)
		main = current_scene
		if not check(main != null and main != selector and main.stage.DEFINITION.level_id == expected,
			"El selector carga %s" % expected):
			quit(1)
			return
		main.progress = progress
		var collection := CollectionProgress.new(storage + ".collection")
		collection.register_level(expected, main.stage.collection_progress._manifests.get(expected, {}))
		main.stage.collection_progress = collection
		stage = main.stage
		hero = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		hero.invulnerability = 100000
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(10)

		check(data.region_names.size() == 16 and data.key_definition.theme_id == &"arenisca", "16 tramos con llaves de arenisca")
		check(stage.level_keys.size() == 3 and not stage.exit_door.is_open, "Puerta cerrada antes de las tres llaves")
		check(stage.checkpoint_positions().size() == 2, "Exactamente dos faroles")
		check(data.crystal_positions.size() == 3 and not stage.root_gates.is_empty() and not stage.moving_platforms.is_empty(),
			"Cristales opcionales, portones y losas físicas")
		hero.health = 2
		if number == 1:
			var roof := stage.DEFINITION.recovery_platforms[0]
			hero.respawn(Vector2(roof.position.x - 75, 600))
			await step(10)
			hero.controls.set_virtual_axis(1)
			await step(50)
			check(hero.position.x < roof.position.x, "El primer arco sólido impide entrar de pie")
			hero.controls.set_virtual_action(&"crouch", true)
			hero.controls.set_virtual_axis(1)
			await step(330)
			check(hero.position.x > roof.end.x and not hero.dead, "Agacharse permite cruzar el arco en ambos niveles de colisión")
			hero.controls.clear_virtual()
		check(stage.root_gates.size() == 3 and not stage.throw_targets.is_empty() and stage.pine_stations.is_empty(),
			"Tres portones solares, conservando el trazado")
		for gate: ForestRootGate in stage.root_gates:
			check(not gate.is_open and gate._shape.disabled == false,
				"El portón de arenisca empieza bloqueado")
			for definition: RootBridgeDefinition in gate.definition.stations:
				var station: ForestThrowTarget
				for at: ForestThrowTarget in stage.throw_targets:
					if at.definition.mechanism_id == definition.mechanism_id:
						station = at
						break
				if not check(station != null and station.collision_layer == 0 and station.collision_mask == 0
						and station.get_child_count() == 1
						and station.get_child(0).get_script() == preload("res://game/features/levels/biomes/solar_lens.gd")
						and station.find_children("*", "CollisionObject2D", true, false).is_empty()
						and station.find_children("*", "CollisionShape2D", true, false).is_empty()
						and station.find_children("*", "CollisionPolygon2D", true, false).is_empty(),
						"Heliostato, sin diana ni cuerpo para proyectiles"):
					continue
				hero.respawn(station.position)
				await step(16)
				check(not stage.activated_mechanisms.has(definition.mechanism_id),
					"Permanecer de pie no resuelve el pedal")
				hero.controls.request_tap_jump()
				await step(72)
				check(stage.activated_mechanisms.has(definition.mechanism_id) and not station.active,
					"Aterrizaje real orienta el heliostato en %s" % definition.mechanism_id)
			# La marca ya se ha enclavado, pero la hoja de piedra debe
			# terminar su retirada física. No exigir desaparición instantánea.
			for tick in 45:
				if gate._shape.disabled:
					break
				await step(1)
			check(gate.is_open and gate._shape.disabled, "La luz alza el portón y despeja su colisión")
			if gate == stage.root_gates[0]:
				hero.respawn(stage.checkpoint_positions()[0] + Vector2(0, -6))
				hero.health = 2
				await step(18)
				check(stage.active_checkpoint_index == 0 and hero.health == 2,
					"El primer farol consolida el portón anterior sin curación")
		stage.respawn_player()
		await step(18)
		check(stage.root_gates[0].is_open and stage.root_gates[0]._shape.disabled
			and stage.root_gates.slice(1).all(func(gate: ForestRootGate): return not gate.is_open and not gate._shape.disabled),
			"La reaparición restaura el primer portón y rearma los dos siguientes")
		hero.health = 2
		for index in range(1, stage.checkpoint_positions().size()):
			var at := stage.checkpoint_positions()[index]
			hero.position = at + Vector2(0, -6)
			hero.velocity = Vector2.ZERO
			await step(18)
			check(stage.active_checkpoint_index == index and hero.health == 2, "Farol %d-%d sin curación" % [number, index + 1])
		for index in 3:
			var focus: Vector2 = stage.DEFINITION.key_positions[index]
			hero.respawn(focus + Vector2(0, 33))
			await step(10)
			check(stage.collected_keys.size() == index + 1 and not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(),
				"Recogida automática de llave %d y estado correcto de puerta" % (index + 1))
		check(await GATE_DRIVER.fixture_at_approach(self,stage,hero) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed and LevelProgress.new(storage + ".progress").is_completed(expected), "La meta guarda la victoria independiente de %s" % expected)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		paused = false
		await step(5)
	for path in scratch_paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS DEL SOL: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)

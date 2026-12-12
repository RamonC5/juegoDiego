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
		main = load("res://game/boot/campaign/world_03/level_%02d.tscn" % number).instantiate()
		var storage := "user://ruinas-%d-%d-%d" % [number, OS.get_process_id(), Time.get_ticks_usec()]
		scratch_paths.append(storage + ".progress")
		scratch_paths.append(storage + ".collection")
		main.collection_progress = CollectionProgress.new(storage + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(storage + ".progress")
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
		check(stage.checkpoint_positions().size() == 3, "Exactamente tres faroles")
		check(data.crystal_positions.size() == 3 and not stage.root_gates.is_empty() and not stage.moving_platforms.is_empty(),
			"Cristales opcionales, portones y losas físicas")
		hero.health = 2
		for index in 3:
			var at := stage.checkpoint_positions()[index]
			hero.position = at + Vector2(0, -6)
			hero.velocity = Vector2.ZERO
			await step(18)
			check(stage.active_checkpoint_index == index and hero.health == 2, "Farol %d-%d sin curación" % [number, index + 1])
		if number == 1:
			var roof := data.recovery_platforms[0]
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
			var gate: ForestRootGate = stage.root_gates[0]
			var station: RootBridgeDefinition = gate.definition.stations[0]
			hero.respawn(Vector2(station.pine_position.x, 600))
			await step(15)
			check(await throw_station(station) and gate.is_open, "El primer tiro real abre el portón correspondiente")
		for index in 3:
			var focus: Vector2 = data.key_positions[index]
			hero.respawn(focus + Vector2(0, 33))
			await step(10)
			check(stage.collected_keys.size() == index + 1 and stage.exit_door.is_open == (index == 2),
				"Recogida automática de llave %d y estado correcto de puerta" % (index + 1))
		hero.respawn(data.goal - Vector2(20, 0))
		await step(25)
		check(stage.completed and LevelProgress.new(storage + ".progress").is_completed(expected), "La meta guarda la victoria independiente de %s" % expected)
		main.queue_free()
		paused = false
		await step(5)
	for path in scratch_paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS DEL SOL: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)

extends "res://tools/tests/test_forest_route.gd"
## Pruebas de los encuentros publicados en Costa de Coral, en las escenas reales.

const ADDED := [6, 7, 8]
const ADDED_FLYERS := [0, 2, 3]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://coral-rhythm-%s" % Time.get_ticks_usec()
	for level in range(1, 4):
		main = load("res://game/boot/coral_level_%02d.tscn" % level).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		stage = main.stage
		hero = main.player
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		var pace: RoutePacing = stage.route_pacing
		await step(4)
		var total := stage.enemies.size()
		var added := int(ADDED[level - 1])
		var compact_total := pace.compact(stage.original_definition).enemy_spawns.size()
		check(total == stage.DEFINITION.enemy_spawns.size() and compact_total > added,
			"2-%d: todos los enemigos de la ruta corta están cargados" % level)
		var flyers: Array[ForestEnemy] = []
		for enemy in stage.enemies.slice(compact_total - added, compact_total):
			var spec := stage.DEFINITION.enemy_spawns[enemy.spawn_index]
			var safe := spec.z < spec.w and spec.x >= spec.z and spec.x <= spec.w
			for lantern in stage.checkpoint_positions():
				safe = safe and absf(lantern.x - spec.x) >= 650.0
			safe = safe and (spec.w < stage.DEFINITION.secret_grove.x - 280.0
				or spec.z > stage.DEFINITION.secret_grove.x + 1850.0)
			check(safe and enemy.has_visible_art(), "2-%d: enemigo visible fuera de faroles y secretos" % level)
			if enemy.kind == "noctilo":
				flyers.append(enemy)
			else:
				check(await _check_support(enemy, spec), "2-%d: patrulla con apoyo físico" % level)
		check(flyers.size() == ADDED_FLYERS[level - 1], "2-%d: vuelos nuevos previstos en el recorrido" % level)
		if level == 1:
			hero.respawn(pace.point(Vector2(2305, 470)))
			hero.invulnerability = 0.0
			await step(4)
			var health := hero.health
			var first := await jump_to(pace.project(2540), 413)
			var second := first and await jump_to(pace.project(2800), 490)
			check(second and hero.health == health, "2-1: dos saltos por arriba evitan las patrullas de arena")
		elif not flyers.is_empty():
			var bat := flyers[0]
			var start_x: float = bat.patrol.x - 60.0
			hero.respawn(Vector2(start_x, 600))
			hero.invulnerability = 0.0
			await step(5)
			var health := hero.health
			var flight_clock := bat.flight_seconds
			var passed_under := false
			hero.controls.set_virtual_axis(1)
			for i in 115:
				await step(1)
				if absf(hero.position.x - bat.position.x) < 30 and hero.is_on_floor():
					passed_under = true
				if hero.position.x > bat.patrol.y + 10:
					break
			hero.controls.clear_virtual()
			check(passed_under and hero.health == health and bat.flight_seconds > flight_clock,
				"2-%d: Diego puede pasar por debajo del vuelo sin saltar ni recibir daño" % level)
			if level == 3:
				# Salir del saliente más alto, ajustar en el aire y caer sobre el vuelo activo.
				hero.respawn(pace.point(Vector2(1940, 349)))
				hero.invulnerability = 0.0
				await step(5)
				health = hero.health
				hero.controls.request_tap_jump()
				for i in 95:
					if i == 30:
						hero.controls.request_tap_jump()
					var target := bat.flight_position(bat.flight_seconds + 0.12).x
					var dx := target - hero.position.x
					hero.controls.set_virtual_axis(signf(dx) if absf(dx) > 8 else 0.0)
					await step(1)
					if not bat.active:
						break
				hero.controls.clear_virtual()
				check(not bat.active and hero.velocity.y < 0 and hero.health == health,
					"2-3: salto desde una repisa, pisotón a un Nóctilo activo y rebote sin daño")
		check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 3
			and not stage.exit_door.is_open, "2-%d: tres llaves, tres faroles y salida sin cambios" % level)
		main.queue_free()
		main = null
		await process_frame
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RITMO DE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_support(enemy: ForestEnemy, spec: Vector4) -> bool:
	# Observación desde suelo seguro: el enemigo entra en rango de simulación
	# sin que Diego se interponga en su ruta.
	hero.respawn(Vector2(spec.x - 1080.0, spec.y - 100.0))
	hero.set_physics_process(false)
	await step(8)
	hero.set_physics_process(true)
	return enemy.is_on_floor() and absf(enemy.position.y - spec.y) < 2.0

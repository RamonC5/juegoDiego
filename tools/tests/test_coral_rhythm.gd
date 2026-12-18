extends "res://tools/tests/test_forest_route.gd"
## Pruebas de los encuentros publicados en Costa de Coral, en las escenas reales.

const ADDED := [6, 7, 8]
const ADDED_FLYERS := [0, 2, 3]
const CORAL_FAUNA := ["brincamar", "erifaro", "pinzamarea", "rayaleta", "tintapop"]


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
		var species := {}
		for enemy in stage.enemies:
			if enemy is BiomeEnemy:
				species[enemy.kind] = true
		var ids := species.keys()
		ids.sort()
		check(ids == CORAL_FAUNA and stage.enemies.all(func(enemy: ForestEnemy): return enemy is BiomeEnemy),
			"2-%d: las cinco especies locales están activas; no hay intrusos" % level)
		var flyers: Array[BiomeEnemy] = []
		for enemy: BiomeEnemy in stage.enemies.slice(compact_total - added, compact_total):
			var spec := stage.DEFINITION.enemy_spawns[enemy.spawn_index]
			var safe := spec.z < spec.w and spec.x >= spec.z and spec.x <= spec.w
			for lantern in stage.checkpoint_positions():
				safe = safe and absf(lantern.x - spec.x) >= 650.0
			safe = safe and (spec.w < stage.DEFINITION.secret_grove.x - 280.0
				or spec.z > stage.DEFINITION.secret_grove.x + 1850.0)
			check(safe and enemy.has_visible_art(), "2-%d: enemigo visible fuera de faroles y secretos" % level)
			if enemy.design.habitat == "air":
				flyers.append(enemy)
			else:
				check(await _check_support(enemy, spec), "2-%d: patrulla con apoyo físico" % level)
		check(flyers.size() == ADDED_FLYERS[level - 1]
			and flyers.all(func(enemy: BiomeEnemy): return enemy.kind == "rayaleta" and enemy.design.attack == "dive"),
			"2-%d: los encuentros aéreos de las repisas conservan el vuelo, ahora de Rayaleta" % level)
		if level == 1:
			hero.respawn(pace.point(Vector2(2305, 470)))
			hero.invulnerability = 0.0
			await step(4)
			var health := hero.health
			var first := await jump_to(pace.project(2540), 413)
			var second := first and await jump_to(pace.project(2800), 490)
			check(second and hero.health == health, "2-1: dos saltos por arriba evitan las patrullas de arena")
		elif not flyers.is_empty():
			var flyer := flyers[0]
			var start_x: float = flyer.patrol.x - 60.0
			hero.respawn(Vector2(start_x, 600))
			hero.invulnerability = 0.0
			await step(5)
			var health := hero.health
			var flight_clock := flyer.flight_seconds
			var passed_under := false
			hero.controls.set_virtual_axis(1)
			for i in 115:
				await step(1)
				if absf(hero.position.x - flyer.position.x) < 30 and hero.is_on_floor():
					passed_under = true
				if hero.position.x > flyer.patrol.y + 10:
					break
			hero.controls.clear_virtual()
			check(passed_under and hero.position.x > flyer.patrol.y + 10 and hero.health == health
					and (flyer.flight_seconds > flight_clock or flyer.action != BiomeEnemy.Action.ROAM),
				"2-%d: Diego puede pasar por debajo de Rayaleta sin saltar ni recibir daño" % level)
			if level == 3:
				check(await _ledge_bounce(flyer, pace),
					"2-3: salto desde una repisa, pisotón a Rayaleta activa y rebote sin daño")
		await _check_channel_encounters(level)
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


func _ledge_bounce(flyer: BiomeEnemy, pace: RoutePacing) -> bool:
	var ledge := pace.point(Vector2(1940, 349))
	var edge := pace.project(2040.0)
	hero.respawn(ledge)
	await step(5)
	var health := hero.health
	# Desde la repisa, deja que acabe el picado ya anunciado en la arena.
	# Despega al ver la apertura al otro lado del borde, no en un fotograma
	# fijo: perseguir a la raya durante el picado llevaría de vuelta a la repisa.
	var opening := false
	for tick in 190:
		if flyer.action == BiomeEnemy.Action.RECOVER and flyer.position.x > edge + 45.0:
			opening = true
			break
		await step(1)
	if not opening or not hero.is_on_floor() or hero.health != health:
		return false
	hero.controls.request_tap_jump()
	for tick in 130:
		var target := flyer.position.x + flyer.velocity.x * 0.11
		if flyer.action == BiomeEnemy.Action.ROAM:
			target = flyer.flight_position(flyer.flight_seconds + 0.12).x
		# La huella debe pasar el borde; de otro modo aterriza sobre la repisa.
		var dx := maxf(edge + 26.0, target) - hero.position.x
		hero.controls.set_virtual_axis(signf(dx) if absf(dx) > 7.0 else 0.0)
		await step(1)
		if not flyer.active or hero.health != health:
			break
	hero.controls.clear_virtual()
	return not flyer.active and hero.velocity.y < 0.0 and hero.health == health


func _check_channel_encounters(level: int) -> void:
	var coral := stage as CoralStage
	var deepest := 0.0
	var channel_enemies := 0
	var leaper: BiomeEnemy
	var near_surface: CoralWater
	for enemy: BiomeEnemy in stage.enemies:
		if enemy.design.habitat != "water":
			continue
		channel_enemies += 1
		var point := stage.DEFINITION.enemy_spawns[enemy.spawn_index]
		deepest = maxf(deepest, point.y)
		var contained := false
		for water in coral.dive_waters:
			if water.covers_x(point.z) and water.covers_x(point.w):
				contained = true
				if enemy.kind == "brincamar":
					leaper = enemy
					near_surface = water
				break
		check(contained and point.y > CoralWater.SURFACE and point.y < CoralWater.FLOOR
			and enemy.has_visible_art() and absf(stage.level_keys[0].position.x - point.x) >= 240.0,
			"2-%d: %s ocupa un canal real sin tapar la primera llave" % [level, enemy.kind])
	check(channel_enemies >= 2 and deepest >= CoralWater.SURFACE + 140.0,
		"2-%d: hay fauna distinta junto a la superficie y a mayor profundidad" % level)
	if level == 1 and near_surface != null:
		check(await _dive_away_from_leap(leaper, near_surface),
			"2-1: tras el aviso de Brincamar, Diego esquiva sumergiéndose mientras el pez salta por encima del agua")


func _dive_away_from_leap(leaper: BiomeEnemy, water: CoralWater) -> bool:
	var origin := stage.DEFINITION.enemy_spawns[leaper.spawn_index]
	hero.respawn(Vector2(origin.x - 100.0, CoralWater.SURFACE + 26.0))
	var health := hero.health
	for tick in 220:
		await step(1)
		if leaper.action == BiomeEnemy.Action.TELL:
			break
	if leaper.action != BiomeEnemy.Action.TELL or hero.swim_water != water or hero.health != health:
		return false
	var struck := leaper.strike_count
	var surfaced := false
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 150:
		await step(1)
		surfaced = surfaced or (leaper.action == BiomeEnemy.Action.STRIKE and leaper.position.y < CoralWater.SURFACE)
		if surfaced and hero.position.y > CoralWater.SURFACE + 110.0:
			break
	hero.controls.clear_virtual()
	return surfaced and leaper.strike_count == struck + 1 and hero.swim_water == water and hero.health == health

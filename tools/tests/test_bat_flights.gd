extends "res://tools/tests/test_forest_route.gd"
## Compatibilidad del vuelo histórico y cobertura del encuentro público con fauna local.

const FAUNA_PATH := "res://game/features/enemies/fauna/biome_fauna.gd"

func _run() -> void:
	main = load("res://game/boot/forest_level_02.tscn").instantiate()
	# Una copia explícita del recurso conserva la geometría y los ocho vuelos
	# originales para comprobar el motor legado sin publicar Nóctilos repetidos.
	main.level_definition = main.level_definition.duplicate()
	main.collection_progress = CollectionProgress.new("user://bat-test-%d.json" % Time.get_ticks_usec())
	root.add_child(main)
	stage = main.stage
	hero = main.player
	# No heredar opciones guardadas por otras suites o por el perfil local.
	hero.controls.automatic_run = false
	hero.controls.full_jump = true
	await step(5)
	var bats: Array[ForestEnemy] = []
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		if enemy.kind == "noctilo":
			bats.append(enemy)
		else:
			enemy._contact.monitoring = false
	check(bats.size() == 8 and stage.enemies.size() == stage.DEFINITION.enemy_spawns.size(), "Ocho murciélagos y patrullas registradas en el recorrido compacto")
	check(stage.checkpoint_positions().size() == 3, "Conservar exactamente tres faroles")
	check(preload("res://game/data/worlds/world_01/level_01.tres").enemy_kinds.count("noctilo") == 0, "El nivel 1 conserva su reparto")
	if bats.size() != 8:
		_finish()
		return
	var bat: ForestEnemy = bats[0]
	check(bat.has_visible_art() and bat._visual.profile.flying, "Raster histórico y perfil de alas en la composición de compatibilidad")
	# Fuera de alcance, el reloj de autoría conserva la misma trayectoria.
	hero.set_physics_process(false)
	var maximum_speed: float = 0.0
	for tick in 900:
		var dt: float = 1.0 / 60.0
		var sample: float = float(tick + 1) * dt
		var previous: Vector2 = bat.position
		hero.position = bat._home + Vector2(500 if tick % 2 == 0 else -500, -250 if tick % 3 == 0 else 275)
		bat._physics_process(dt)
		maximum_speed = maxf(maximum_speed, previous.distance_to(bat.position) / dt)
		if tick % 90 == 0:
			check(bat.position.distance_to(bat.flight_position(sample)) < 0.01 and bat.behaviour == ForestEnemy.Behaviour.PATROL and not bat.can_see_player(), "Fuera de alcance el vuelo conserva ruta y altura")
	check(maximum_speed < 135.0, "Giros suaves y velocidad legible sin saltos de posición")
	check(bat.position.y < bat._home.y + 13.0, "El vuelo de patrulla no cae por gravedad")
	bat.set_physics_process(true)
	var frozen: Vector2 = bat.position
	var wing_phase: float = bat._visual.phase
	paused = true
	await step(20)
	check(bat.position == frozen and bat._visual.phase == wing_phase, "La pausa congela vuelo y aleteo")
	paused = false
	bat.set_physics_process(false)
	hero.set_physics_process(true)
	for flyer in bats:
		var bounded: bool = true
		for tick in 25:
			var point: Vector2 = flyer.flight_position(float(tick))
			bounded = bounded and point.x >= flyer.patrol.x and point.x <= flyer.patrol.y and absf(point.y - flyer._home.y) <= ForestEnemy.FLIGHT_BOB
		check(bounded, "Vuelo %d: ruta acotada y huecos estables entre alturas" % flyer.spawn_index)
		flyer.reset_awareness()
		flyer.set_physics_process(true)
	stage.vine_crossings[0].reset_vines()
	# Ensayar la decisión nueva: agarrarse físicamente, subir antes del vuelo
	# y dejar pasar el cuerpo por debajo, sin proteger al jugador.
	var waiting_vine: ForestSwingingVine = stage.vine_crossings[0].vines[2]
	var low_flight: ForestEnemy = bats[1]
	var phase: float = float(low_flight.spawn_index) * 1.41
	var period: float = 12.0 + float(low_flight.spawn_index % 3)
	low_flight.flight_seconds = fposmod(PI / 2.0 - phase, TAU) * period / TAU
	low_flight.position = low_flight.flight_position(low_flight.flight_seconds)
	hero.respawn(waiting_vine.grip_global_position() - DiegoPlayer.VINE_HAND_OFFSET - Vector2(0, 12))
	hero.velocity.y = 40.0
	await step(3)
	hero.controls.set_virtual_action(&"climb_up", true)
	await step(90)
	hero.controls.clear_virtual()
	var passed_below: bool = false
	for tick in 840:
		await step(1)
		if absf(low_flight.position.x - hero.position.x) < 65 and low_flight.position.y > hero.position.y + 55:
			passed_below = true
	check(passed_below and hero.attached_vine == waiting_vine and hero.health == 3, "Trepar con entradas reales deja pasar el vuelo por debajo sin protección ni daño")
	for flyer in bats:
		flyer.set_physics_process(false)
	# Daño físico lateral, incluyendo soltar una liana real.
	var vine: ForestSwingingVine = stage.vine_crossings[0].vines[0]
	hero.respawn(bat.position + Vector2(0, 40))
	hero.invulnerability = 0.0
	hero.attached_vine = vine
	bat._contact.monitoring = true
	await step(1)
	# Congelar solo el desplazamiento de Diego mientras los sensores sincronizan.
	hero.set_physics_process(false)
	hero.position = bat.position + Vector2(0, 40)
	await step(3)
	bat._physics_process(0.0)
	check(hero.health == 2 and hero.attached_vine == null, "Contacto lateral quita un corazón y suelta el agarre")
	bat._physics_process(0.0)
	check(hero.health == 2, "La invulnerabilidad evita daño repetido por el mismo contacto")
	hero.set_physics_process(true)
	# Pisotón con caída, sensor de pies y rebote auténticos.
	hero.respawn(bat.position + Vector2(0, -125))
	hero.invulnerability = 0.0
	hero.velocity.y = 260.0
	for tick in 60:
		await step(1)
		if not bat.active:
			break
	check(not bat.active and hero.velocity.y < 0.0 and hero.health == 3, "Caer encima derrota al murciélago y produce rebote sin daño")
	# El farol consolida derrotas anteriores; las posteriores se reponen una vez.
	stage._on_checkpoint(hero, 0)
	var after: ForestEnemy = bats[2]
	var before_index: int = bat.spawn_index
	var after_index: int = after.spawn_index
	after.defeat(false)
	stage.respawn_player()
	await step(2)
	check(not is_instance_valid(stage.enemies[before_index]) or not stage.enemies[before_index].active, "La derrota anterior al farol permanece")
	var restored: ForestEnemy = stage.enemies[after_index]
	check(restored.active and restored.kind == "noctilo" and restored.flight_seconds == 0.0, "La derrota posterior reaparece con su ciclo inicial")
	check(stage.defeated_enemies == 1 and stage.enemies.size() == stage.DEFINITION.enemy_spawns.size(), "La reaparición no duplica enemigos ni derrotas")
	# Suelo seguro bajo el primer vuelo: caminar sin saltar no causa daño.
	hero.respawn(Vector2(11050, 600))
	hero.invulnerability = 0.0
	for enemy in stage.enemies:
		if is_instance_valid(enemy) and enemy.active and enemy.kind == "noctilo":
			enemy.set_physics_process(true)
	hero.controls.set_virtual_axis(1.0)
	await step(65)
	hero.controls.clear_virtual()
	check(hero.health == 3 and hero.is_on_floor(), "La primera observación se hace sobre orilla firme sin daño")
	main.queue_free()
	await process_frame
	await _verify_public_flights()
	_finish()


func _verify_public_flights() -> void:
	var progress := LevelProgress.new("user://biome-flight-selector-%d.json" % Time.get_ticks_usec())
	progress.record_completion("world_01_level_01", {})
	var destination := ForestAdventureCatalog.scene_for("world_01_level_02", progress)
	if not check(ResourceLoader.exists(destination, "PackedScene"), "1-2: abre por el selector normal"):
		return
	main = (load(destination) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new("user://biome-flight-collection-%d.json" % Time.get_ticks_usec())
	root.add_child(main)
	stage = main.stage
	hero = main.player
	await step(3)
	var fauna := load(FAUNA_PATH) as Script
	var flyers: Array[ForestEnemy] = []
	for enemy in stage.enemies:
		if enemy.is_flyer() and fauna.profile(enemy.kind).get("habitat", "") == "air":
			flyers.append(enemy)
		enemy.set_physics_process(false)
		enemy._contact.monitoring = false
	if not check(flyers.size() >= 8 and flyers.all(func(e: ForestEnemy): return e.kind != "noctilo" and e.has_visible_art()),
			"1-2: conserva las ocho plazas originales de vuelo con especies exclusivas y alas visibles"):
		return
	var flyer := flyers[0]
	var home := flyer._home
	hero.respawn(home + Vector2(700, -240))
	hero.set_physics_process(false)
	flyer.set_physics_process(true)
	await step(65)
	check(flyer.active and not flyer.is_on_floor() and absf(flyer.position.y - home.y) < 70.0
		and flyer.position.distance_to(home) > 2.0, "1-2: vuelo activo no cae por gravedad ni queda inmóvil")
	var still := flyer.position
	paused = true
	await step(14)
	check(flyer.position == still, "1-2: pausar también congela el vuelo exclusivo")
	paused = false
	flyer.set_physics_process(false)
	hero.respawn(flyer.position + Vector2(0, -128))
	hero.set_physics_process(true)
	hero.velocity.y = 255.0
	for tick in 55:
		await step(1)
		if not flyer.active:
			break
	check(not flyer.active and hero.velocity.y < 0 and hero.health == 3,
		"1-2: pisotón y rebote reales contra un volador exclusivo")
	var kind := flyer.kind
	var index := flyer.spawn_index
	stage.respawn_player()
	await step(2)
	check(is_instance_valid(stage.enemies[index]) and stage.enemies[index].active
		and stage.enemies[index].kind == kind and stage.enemies[index].has_visible_art(),
		"1-2: reponer un vuelo recupera el mismo tipo y sprite")

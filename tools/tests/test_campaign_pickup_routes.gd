extends "res://tools/tests/test_forest_route.gd"
## Escenas reales, colisiones y movimiento real. No depende del arte del objeto.

const STYLES := [
	["ramas", "salida de liana"], ["buceo"], ["escalones", "junto al espejo"],
	["derrape"], ["geoda", "eco de notas"], ["desembarco", "raíces"],
	["travesía de cometa", "corriente de cometa"], ["salto entre refugios"],
]
const LEGACY_FIRST := "world_01_level_01/leaf/310/551"
var _profile := "user://campaign-pickups-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var previous := CollectionProgress.new(_profile)
	previous.register_level("world_01_level_01", {LEGACY_FIRST: "leaf"})
	check(previous.collect_item("world_01_level_01", LEGACY_FIRST, "leaf"), "se guarda una pieza antigua")
	var profile := CollectionProgress.new(_profile)
	for world in range(1, 9):
		var levels := ForestAdventureCatalog.levels_for("world_%02d" % world)
		for index in 3:
			await _phase(world, index, levels[index], profile)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_profile + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RECOGIDA DE CAMPAÑA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _phase(world: int, index: int, entry: Dictionary, profile: CollectionProgress) -> void:
	main = (load(entry.scene) as PackedScene).instantiate()
	main.collection_progress = profile
	root.add_child(main)
	stage = main.stage
	hero = main.player
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(5)
	var mix := {}
	var identities := {}
	var duplicate := false
	var solid: Array[String] = []
	var coverage := [0, 0, 0, 0]
	var not_legacy: Array[String] = []
	var normal := 0
	var old_ids := _historic_regular_ids()
	var spaces := stage.get_world_2d().direct_space_state
	for item in stage.collectibles + stage.fragments:
		duplicate = duplicate or identities.has(item.persistent_id)
		identities[item.persistent_id] = true
		if not item.has_meta(&"route_pickup"):
			continue
		var label: String = item.get_meta(&"route_pickup")
		mix[label] = int(mix.get(label, 0)) + 1
		normal += 1
		var section: float = 4 * (item.position.x - stage.DEFINITION.spawn.x) / (stage.DEFINITION.goal.x - stage.DEFINITION.spawn.x)
		coverage[clampi(int(section), 0, 3)] += 1
		if not old_ids.has(item.persistent_id):
			not_legacy.append(item.persistent_id)
		var query := PhysicsPointQueryParameters2D.new()
		query.position = item.global_position
		query.collision_mask = 1
		if not spaces.intersect_point(query).is_empty():
			solid.append("%s %s" % [item.persistent_id, item.position])
	var optional := stage.collectibles.size() + stage.fragments.size()
	check(optional >= 65 and optional <= 100 and not duplicate, entry.id + ": %d piezas opcionales, tope 100 e IDs únicos" % optional)
	check(stage.level_keys.size() == 3 and not stage.exit_door.is_open, entry.id + ": las tres llaves siguen aparte")
	check(normal >= BossArsenal.THRESHOLDS[index] and coverage.min() >= 10, entry.id + ": arsenal y reparto en los cuatro tramos %s" % str(coverage))
	check(not_legacy.is_empty() and solid.is_empty(),
		entry.id + ": coordenadas nuevas sin colisión sólida, IDs históricos %s %s" % [not_legacy, solid])
	check(int(mix.get("inicio", 0)) <= 1, entry.id + ": como máximo una muestra de suelo en la salida")
	for name: String in STYLES[world - 1]:
		check(int(mix.get(name, 0)) >= 1, entry.id + ": reto propio «%s»" % name)
	if world == 1 and index == 0:
		var old_item: ForestCollectible
		for item in stage.collectibles:
			if item.persistent_id == LEGACY_FIRST:
				old_item = item
		check(is_instance_valid(old_item) and old_item.taken and not old_item.visible and stage.leaves == 1,
			"Bosque 1-1: la pieza del guardado antiguo no reaparece ni se duplica")
	if world == 2:
		check(int(mix.get("buceo", 0)) > normal * 0.7, entry.id + ": mayoría de piezas profundas")
		await _dive(entry.id)
	elif world == 7:
		await _fly_to_pickup(entry.id)
	else:
		await _jump(entry.id)
	main.queue_free()
	await step(2)


func _historic_regular_ids() -> Dictionary:
	var source := stage.original_definition if stage.original_definition != null else stage.DEFINITION
	var points: Array[Vector2] = []
	for section in source.ground_sections:
		var x := section.position.x + 310.0
		while x < section.end.x - 140.0:
			points.append(Vector2(minf(x, source.goal.x - 130.0), 551.0))
			if x >= source.goal.x - 130.0:
				break
			x += 190.0
	for section in source.raised_platforms:
		for offset: float in [65.0, 130.0, 195.0]:
			if offset < section.size.x - 20.0:
				points.append(section.position + Vector2(offset, -45.0))
	for section in source.ground_sections.slice(0, source.ground_sections.size() - 1):
		for offset: float in [0.0, 60.0, 120.0]:
			points.append(Vector2(section.end.x + offset, 490.0 if offset == 60.0 else 525.0))
	var ids := {}
	for point in points:
		ids["%s/leaf/%d/%d" % [source.level_id, int(point.x), int(point.y)]] = true
	return ids


func _jump(id: String) -> void:
	# La muestra salta por lo menos una pieza física en cada aventura seca.
	# Se aísla un tramo ancho; las pruebas específicas recorren los mecanismos.
	var spaces := stage.get_world_2d().direct_space_state
	for item in stage.collectibles:
		if item.taken or not ["salto", "derrape"].has(item.get_meta(&"route_pickup", "")):
			continue
		var floors: Array[float] = []
		for x in [-80.0, 0.0, 80.0]:
			var at := item.global_position + Vector2(x, 0)
			var ray := PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 225), 1)
			var hit := spaces.intersect_ray(ray)
			if not hit.is_empty():
				floors.append(hit.position.y)
		if floors.size() != 3 or floors.max() - floors.min() > 2.0 or floors[0] - item.global_position.y > 174.0:
			continue
		var at := Vector2(item.global_position.x - 68.0, floors[0])
		# El ensayo de recogida necesita atravesar el punto sin abrir
		# un mecanismo. Tres sondas verticales prueban suelo, no que
		# no haya un portón o pilar delante del cuerpo. Comprobar el
		# corredor horizontal completo, incluido el radio de Diego.
		# Las pruebas de cada bioma sí recorren las puertas activas.
		var clear := true
		for height in [16.0, 49.0, 78.0]:
			var horizontal := PhysicsRayQueryParameters2D.create(
				at - Vector2(20.0, height),
				Vector2(item.global_position.x + 55.0, floors[0] - height), 1)
			if not spaces.intersect_ray(horizontal).is_empty():
				clear = false
				break
		if not clear:
			continue
		hero.respawn(at)
		hero.invulnerability = 10.0
		await step(4)
		hero.controls.set_virtual_axis(1)
		for frame in 45:
			await step(1)
			if hero.global_position.x > item.global_position.x + 35.0:
				break
		check(not item.taken and hero.global_position.x > item.global_position.x + 35.0, id + ": caminar o deslizar por debajo no basta")
		hero.respawn(Vector2(item.global_position.x, floors[0]))
		hero.invulnerability = 10.0
		await step(3)
		hero.controls.set_virtual_action(&"jump", true)
		for frame in 26:
			await step(1)
			if item.taken:
				break
		hero.controls.clear_virtual()
		check(item.taken, id + ": el salto sí recoge una pieza real")
		return
	check(false, id + ": faltó encontrar un salto claro para el control físico")


func _dive(id: String) -> void:
	for item in stage.collectibles:
		if item.taken or item.get_meta(&"route_pickup", "") != "buceo":
			continue
		var at := item.global_position - Vector2(0, 115)
		var ray := PhysicsRayQueryParameters2D.create(at, item.global_position, 1)
		if not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		hero.respawn(at)
		hero.invulnerability = 10.0
		await step(4)
		if not hero.controls.swimming or item.taken:
			continue
		for frame in 68:
			var dx := item.global_position.x - hero.global_position.x
			hero.controls.set_virtual_swim_direction(Vector2(clampf(dx / 48.0, -0.75, 0.75), 0.8))
			await step(1)
			if item.taken:
				break
		hero.controls.clear_virtual()
		if item.taken and hero.controls.swimming:
			check(true, id + ": bucear hasta una pieza la recoge físicamente")
			return
	check(false, id + ": faltó encontrar una bajada despejada para el control físico")



func _fly_to_pickup(id: String) -> void:
	var course := stage.get_node("SkyFlightCourse")
	var gap: Vector2 = course.crossings[1]
	var prize: ForestCollectible
	for item in stage.collectibles:
		if item.taken or item.get_meta(&"route_pickup", "") != "travesía de cometa":
			continue
		if item.position.x > gap.x + 90.0 and item.position.x < gap.y - 90.0:
			prize = item
			break
	if not check(is_instance_valid(prize), id + ": una recompensa visible en la corriente de la segunda travesía"):
		return
	hero.respawn(Vector2(gap.x - 58.0, 600.0))
	hero.invulnerability = 10.0
	await step(8)
	hero.controls.request_tap_jump()
	hero.controls.touch_jump_held = true
	var gliding := false
	for i in 420:
		var distance := prize.position.x - (hero.position.x + hero.velocity.x * 0.13)
		hero.controls.set_virtual_axis(clampf(distance / 41.0, -1.0, 1.0))
		await step(1)
		gliding = gliding or course.opened
		if prize.taken or hero.dead:
			break
	hero.controls.clear_virtual()
	check(prize.taken and gliding and not hero.dead and not hero.is_on_floor(),
		id + ": la recompensa nueva se recoge físicamente durante el vuelo")

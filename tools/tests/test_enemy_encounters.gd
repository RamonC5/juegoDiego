extends SceneTree
## Protege la geometría de los encuentros publicados y el compositor histórico.
## La exclusividad de la fauna que usa esas plazas se cubre en test_biome_fauna.
## No cronometra partidas completas ni presupone que una combinación sea fácil en móvil.

var checks: int
var failures: int
var kinds_seen: Dictionary
var total_added: int


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://enemy-roster-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for world in range(1, 9):
		var world_id := "world_%02d" % world
		for number in range(1, 4):
			var id := "%s_level_%02d" % [world_id, number]
			var route := ForestAdventureCatalog.scene_for(id, progress, true)
			_check(not route.is_empty() and ResourceLoader.exists(route), id + ": entra desde el selector")
			if route.is_empty():
				continue
			var main: Node2D = (load(route) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			var source: ForestLevelDefinition = main.level_definition
			var base := RoutePacing.for_level(id).compact(source)
			root.add_child(main)
			current_scene = main
			await physics_frame
			var stage: ForestStage = main.stage
			var spec := stage.DEFINITION
			# Acceder al corredor ya cargado evita precargar la clase de Costa.
			var in_ocean: bool = world == 2 and not stage.get("ocean_paths").is_empty()
			var legacy := EnemyEncounters.populate(base, stage.route_pacing)
			var added := legacy.enemy_kinds.size() - base.enemy_kinds.size()
			total_added += added
			_check(added == (2 if number == 1 else 3), id + ": dos o tres malvados nuevos, sin reescribir los anteriores")
			_check(source == stage.original_definition and base.width == spec.width and spec.goal == base.goal,
				id + ": mantiene el recorrido corto")
			var expected_keys := base.key_positions.duplicate()
			if in_ocean:
				for i in expected_keys.size():
					expected_keys[i] = (stage as CoralStage).ocean_point(expected_keys[i])
			elif world == 1:
				var paths: Array = stage.get_meta(&"canopy_key_routes", [])
				for i in mini(paths.size(), expected_keys.size()):
					var crown: Vector2 = paths[i][-1]
					expected_keys[i].y = crown.y - 52.0
			elif world == 3:
				expected_keys = preload("res://game/features/levels/biomes/solar_pyramid.gd").key_positions(number)
			_check(spec.key_positions == expected_keys and spec.checkpoints == base.checkpoints
				and spec.secret_grove == base.secret_grove and spec.canopy_secret == base.canopy_secret,
				id + ": llaves, faroles y secretos intactos")
			_check(legacy.enemy_spawns.slice(0, base.enemy_spawns.size()) == base.enemy_spawns
				and legacy.enemy_kinds.slice(0, base.enemy_kinds.size()) == base.enemy_kinds,
				id + ": los recursos históricos conservan posiciones, tipos e índices")
			_check(stage.enemies.size() == spec.enemy_spawns.size(), id + ": todos los malvados cargados")
			if in_ocean:
				# Las antiguas repisas aéreas se reubican en el arrecife. Comprueba
				# las nuevas instancias sin exigirles ocupar un origen antiguo.
				var live_ocean_kinds := {}
				var stable := true
				for idx in stage.enemies.size():
					var native := stage.enemies[idx]
					stable = stable and is_instance_valid(native) and native.is_in_group("biome_fauna") \
						and native.spawn_index == idx and native.has_visible_art()
					if native != null:
						var water := native.get("water") as Node2D
						if water != null and water.sealed:
							live_ocean_kinds[native.kind] = true
				_check(stable and live_ocean_kinds.size() == number + 2,
					id + ": plazas recompuestas y %d especies marinas de esta aventura visibles" % (number + 2))
			if world == 7:
				# El compositor de bioma mantiene el orden y las identidades de
				# las plazas; el posterior plan de Cielo solo cambia su posición.
				# Comparar con el inventario intermedio independiente, no consigo mismo.
				var biome := BiomeFauna.populate(legacy, stage.route_pacing)
				_check(spec.enemy_kinds == biome.enemy_kinds and spec.enemy_spawns.size() == biome.enemy_spawns.size()
					and spec.enemy_spawns.size() == legacy.enemy_spawns.size(),
					id + ": mismos índices, especies y número antes y después de recolocar plazas")
			var added_kinds := {}
			for idx in range(base.enemy_spawns.size(), legacy.enemy_spawns.size()):
				var historical_kind: String = legacy.enemy_kinds[idx]
				var at: Vector4 = legacy.enemy_spawns[idx]
				added_kinds[historical_kind] = true
				kinds_seen[historical_kind] = true
				var valid_origin := at.z < at.x and at.x < at.w
				if in_ocean:
					_check(valid_origin, "%s: la plaza histórica conserva sus límites en x=%.0f" % [id, at.x])
				else:
					var current: Variant = stage.enemies[idx] if idx < stage.enemies.size() else null
					var placed := spec.enemy_spawns[idx] == at
					if world == 7 and is_instance_valid(current):
						# La isla/ruina histórica dejó de existir en su antigua
						# cota. Comprobar la nueva plaza al completo, no eximirla.
						placed = _verify_sky_site(stage, current as BiomeEnemy, spec.enemy_spawns[idx], at)
					_check(is_instance_valid(current) and current.spawn_index == idx and current.has_visible_art()
						and placed and valid_origin, "%s: patrulla local visible en la ruta prevista (x histórica=%.0f)" % [id, at.x])
				var footprint := Rect2(at.z - 55, 574, at.w - at.z + 110, 26)
				var grounded := false
				for bank in legacy.ground_sections:
					if absf(bank.position.y - 600.0) < 1 and bank.position.x < footprint.position.x and bank.end.x > footprint.end.x:
						grounded = true
						break
				var safe := grounded and at.x - legacy.spawn.x > 750.0 and legacy.goal.x - at.x > 750.0
				for pos in legacy.checkpoints:
					safe = safe and absf(pos.x - at.x) >= 800.0
				for pos in legacy.key_positions:
					safe = safe and absf(pos.x - at.x) >= 400.0
				_check(safe, id + ": arena seca y lejos de faroles/llaves " + historical_kind)
			_check(added_kinds.size() == added, id + ": el compositor histórico no repite tipos entre sus plazas adicionales")
			main.queue_free()
			await process_frame
	_check(kinds_seen.size() == 6 and total_added == 64, "El compositor previo conserva seis tipos y 64 plazas adicionales")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("REPARTO: %d comprobaciones, %d fallos, %d malvados añadidos" % [checks, failures, total_added])
	quit(0 if failures == 0 else 1)


func _verify_sky_site(stage: ForestStage, enemy: BiomeEnemy, at: Vector4, historical: Vector4) -> bool:
	if not is_instance_valid(enemy):
		return false
	var spec := stage.DEFINITION
	var id := "%s #%d" % [spec.level_id, enemy.spawn_index]
	var actual := Vector2(at.x, at.y)
	var stable: bool = enemy.kind == spec.enemy_kinds[enemy.spawn_index] and enemy._home.is_equal_approx(actual) \
		and at.z < at.x and at.x < at.w and at.z > spec.spawn.x and at.w < spec.goal.x
	stable = stable and enemy.patrol.x >= at.z - 0.1 and enemy.patrol.y <= at.w + 0.1 and enemy.patrol.x < enemy.patrol.y
	_check(stable, id + ": índice y origen de la instancia coinciden con la plaza compuesta")
	if not stable:
		return false
	var airborne := enemy.is_flyer()
	var clearances := true
	for rest in stage.authored_rest_positions():
		# Los extremos de una patrulla terrestre no entran en la zona
		# neutra de un farol; el planeo no empieza sobre su claro.
		var margin := 280.0 if airborne else ForestEnemy.SANCTUARY_RADIUS + enemy._half_width
		clearances = clearances and (at.w < rest.x - margin or at.z > rest.x + margin)
	for key in spec.key_positions:
		if absf(at.y - key.y) < (180.0 if airborne else 130.0):
			clearances = clearances and (at.w < key.x - 100.0 or at.z > key.x + 100.0)
	_check(clearances, id + ": patrulla actual no invade faroles o recogida de llaves")
	if not airborne:
		var support := spec.ground_sections.any(func(bank: Rect2): return absf(bank.position.y - at.y) < 1.0 and \
			at.z - enemy._half_width > bank.position.x and at.w + enemy._half_width < bank.end.x)
		for x in [at.z, at.x, at.w]:
			var ground := stage.to_global(Vector2(x, at.y))
			var ray := PhysicsRayQueryParameters2D.create(ground - Vector2(0, 7.0), ground + Vector2(0, 12.0), 1)
			support = support and not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
		_check(support, id + ": suelo físico bajo ambos extremos y centro de su nueva patrulla")
		return stable and clearances and support
	var course := stage.get_node_or_null("SkyFlightCourse")
	if course == null:
		return false
	var gap_index := -1
	for i in course.crossings.size():
		var gap: Vector2 = course.crossings[i]
		if at.z - enemy._half_width > gap.x and at.w + enemy._half_width < gap.y:
			gap_index = i
			break
	var birds: Dictionary = stage.get_meta(&"sky_relay_birds", {})
	var in_relay: bool = gap_index >= 0 and course.relays.has(gap_index)
	var station_ok := gap_index > 0 and at.y > 150.0 and at.y < 580.0
	if in_relay:
		# Este índice histórico se convirtió específicamente en un ave que
		# avisa el cruce al tensarse SU vela, no otra plataforma.
		var relay: ForestMovingPlatform = course.relays[gap_index]
		station_ok = station_ok and birds.get(enemy.spawn_index, -1) == gap_index and enemy.get("relay") == relay \
			and enemy.kind == "cometin" and enemy.entrance_ready and relay.has_signal(&"gust_warned")
	else:
		station_ok = station_ok and not birds.has(enemy.spawn_index)
		if gap_index >= 0:
			var front: Rect2 = course.fronts.get(gap_index, Rect2())
			if front.has_area():
				station_ok = station_ok and (at.w < front.position.x or at.z > front.end.x)
			var rescue: Rect2 = course.rescue_sails.get(gap_index, Rect2())
			if rescue.has_area():
				station_ok = station_ok and (at.w < rescue.position.x or at.z > rescue.end.x)
	_check(station_ok, id + ": carril real en travesía despejada o unión inequívoca a vela física")
	var clear_path := true
	var swept := true
	# Contrastar la geometría independiente sobre el RID físico de la
	# criatura durante su ciclo, más el arco completo al atacar desde ella.
	# Una plaza que cabe en reposo pero termina incrustada no es válida.
	for sample in 17:
		var origin := stage.to_global(enemy.flight_position(float(sample) * 0.41))
		var transform := enemy.global_transform
		transform.origin = origin
		clear_path = clear_path and not enemy.test_move(transform, Vector2.ZERO, null, 0.08, true)
		var directions := [-1.0] if in_relay or enemy.design.attack == "drop" else [-1.0, 1.0]
		for direction: float in directions:
			var previous := origin
			var reach := minf(220.0, float(enemy.design.reach))
			for step in range(1, 13):
				var t := float(step) / 12.0
				var offset := Vector2(0.0, minf(reach, 174.0) * t) if enemy.design.attack == "drop" \
					else Vector2(direction * reach * t, minf(reach * 0.59, 106.0) * sin(t * PI * 0.5))
				if in_relay:
					offset = Vector2(direction * 214.0 * t, 54.0 * sin(t * PI * 0.5))
				transform.origin = previous
				var next := origin + offset
				swept = swept and not enemy.test_move(transform, next - previous, null, 0.08, true)
				previous = next
	_check(clear_path, id + ": rectángulo de contacto libre en diecisiete muestras de patrulla")
	_check(swept, id + ": barrido completo del ataque sin atravesar roca/repisa")
	print("CIELO PLAZA %s: antiguo %.0f → (%0.1f, %0.1f), travesía %d%s" % \
		[id, historical.x, at.x, at.y, gap_index + 1, " vela" if in_relay else ""])
	return stable and clearances and station_ok and clear_path and swept

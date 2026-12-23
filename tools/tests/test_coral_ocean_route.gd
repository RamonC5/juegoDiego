extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Recorre cada tramo oceánico de punta a punta con controles y geometría reales.
## Por defecto solo recoloca en arena entre tramos. Con SUPER_DIEGO_TEST_CORAL_OCEAN_FULL=1
## y SUPER_DIEGO_TEST_CORAL_OCEAN=1 recorre 2-1 desde la aparición hasta la victoria sin recolocarse.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var stage: Node2D
var hero: Node2D
var checks := 0
var failures := 0
var wet_farthest := 0.0
var first_swim := INF


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://coral-ocean-route-%s.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(path)
	for part in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + part, {})
	var only := int(OS.get_environment("SUPER_DIEGO_TEST_CORAL_OCEAN"))
	for number in range(1, 4):
		var id := "world_02_level_%02d" % number
		if only == 0 or only == number:
			await _open_and_verify(number, id, progress, path)
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("CORAL SUMERGIDA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open_and_verify(number: int, id: String, progress: LevelProgress, path: String) -> void:
	var selector: Control = load("res://game/boot/coral_adventures.tscn").instantiate()
	selector.progress = progress
	root.add_child(selector)
	current_scene = selector
	await _step(4)
	selector.level_buttons[number - 1].pressed.emit()
	await _step(10)
	game = current_scene as Node2D
	if not _check(game != null and game.stage.DEFINITION.level_id == id, id + ": carga desde el selector real"):
		return
	stage = game.stage
	hero = game.player
	game.progress = progress
	var collection := CollectionProgress.new(path + ".collection")
	collection.register_level(id, stage.collection_progress._manifests.get(id, {}))
	stage.collection_progress = collection
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	if number == 1 and OS.get_environment("SUPER_DIEGO_TEST_CORAL_OCEAN_FULL") == "1":
		await _full_reef_route(id, path)
	else:
		await _check_sea(number, id)
		if number == 1:
			await _check_flat_shore_exit(id)
	await AUDIO_CLEANUP.flush(self)
	game.queue_free()
	paused = false
	await _step(4)


func _check_sea(number: int, id: String) -> void:
	var design = stage.DEFINITION
	var secret := float(design.secret_grove.x)
	var old_secret_width: float = [1540, 1515, 1530][number - 1]
	var protected := true
	for water in stage.ocean_paths:
		protected = protected and (water.position.x + water.width < secret or water.position.x > secret + old_secret_width)
		for farol in stage.checkpoint_positions():
			protected = protected and not water.covers_x(farol.x)
	_check(protected and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
		id + ": secretos secos y tres llaves/faroles")
	_check(stage.submerged_route_share() > 0.55 and stage.ocean_paths.all(func(water: CoralWater): return water.sealed),
		id + ": más del 55% del trazado obligatorio en agua sellada")
	_check_tidal_choices(number, id)
	var covered := 0.0
	var max_depth := 0.0
	var sea_complete := true
	for water: CoralWater in stage.ocean_paths:
		var result := await _swim_span(water, true)
		sea_complete = _check(result.x > water.width - _shore_traversal_margin(water), "%s: nado físico %.0f–%.0f" %
			[id, water.position.x, water.position.x + water.width]) and sea_complete
		covered += result.x
		max_depth = maxf(max_depth, result.y)
		if hero.dead:
			paused = false
	var wet_share: float = covered / (design.goal.x - design.spawn.x)
	_check(sea_complete and wet_share > 0.55,
		"%s: %.1f%% de x cubierta moviendo a Diego físicamente en agua" % [id, 100.0 * wet_share])
	_check(stage.collected_keys.has(1) and stage.collected_keys.has(2) and not stage.exit_door.is_open,
		id + ": las dos llaves de los arrecifes se recogen nadando sin sustituir la del canal")
	if number == 2:
		var first: CoralWater = stage.ocean_paths[0]
		_check(first.current_at(first.surface_y() + 100.0) * first.current_at(first.floor_y() - 150.0) < 0.0,
			id + ": las dos capas de corriente empujan en sentidos opuestos")
	if number == 3:
		_check(max_depth >= 800.0 + stage._sea_offset, id + ": baja por debajo de un techo de roca hasta la zanja del faro")
	for index in stage.checkpoint_positions().size():
		var farol: Vector2 = stage.checkpoint_positions()[index]
		hero.respawn(farol - Vector2(110.0, 0.0))
		hero.health = 2
		hero.controls.set_virtual_axis(1)
		await _step(27)
		hero.controls.clear_virtual()
		_check(stage.active_checkpoint_index == index and not is_instance_valid(hero.swim_water) and hero.health == 2,
			"%s: farol seco %d sin curación" % [id, index + 1])


func _check_flat_shore_exit(id: String) -> void:
	# La física podía tratar una junta de arena como pared al salir del quinto
	# corredor, según la fracción de píxel al abandonar la natación.
	var water: CoralWater = stage.ocean_paths[4]
	var edge := water.position.x + water.width
	for offset_y in [-0.01, 0.0, 0.045]:
		hero.respawn(Vector2(edge - 2.07, 600.0 + offset_y))
		hero.controls.set_virtual_axis(1)
		await _step(24)
		_check(hero.position.x > edge + 55.0 and hero.is_on_floor()
			and not is_instance_valid(hero.swim_water), "%s: la salida plana es continua a y=%.3f" % [id, 600.0 + offset_y])
	hero.controls.clear_virtual()


func _check_tidal_choices(number: int, id: String) -> void:
	var total := 0
	var physical := true
	var habitat := true
	var alternates := true
	var shelters := 0
	var warning_before_force := true
	var directions: Array[float] = []
	for water: CoralWater in stage.ocean_paths:
		for reef in water.reef_flows:
			total += 1
			var x: float = reef.center.x
			var y: float = reef.depth_at(0.0)
			var active: float = 2.0 - reef.phase
			var quiet: float = -reef.phase
			var current: Vector2 = reef.current(Vector2(x, y), active)
			physical = physical and current.x * reef.direction > 30.0
			physical = physical and reef.current(Vector2(x - 490.0, y), active).is_zero_approx()
			habitat = habitat and water.shore_distance(x) >= 750.0
			habitat = habitat and stage.ocean_passages.any(func(opening: Dictionary) -> bool:
				return opening.habitat != &"wreck" and opening.point == reef.center)
			if reef.shelter_center.is_finite():
				shelters += int(reef.shelter(reef.shelter_center) > 0.96
					and reef.shelter(reef.shelter_center + Vector2(180.0, 0)) < 0.01)
			if reef.warned:
				directions.append(reef.direction)
				warning_before_force = warning_before_force and reef.warning(0.55 - reef.phase) > 0.8 \
					and reef.warning(active) < 0.01 and reef.strength(active) > reef.strength(0.55 - reef.phase) * 3.0
			if number == 1:
				alternates = alternates and is_equal_approx(reef.strength(active), reef.strength(quiet))
			elif number == 2:
				var opposite: Vector2 = reef.current(Vector2(x, y + reef.OUTER_DEPTH * 1.75), active)
				alternates = alternates and current.x * opposite.x < 0.0
			else:
				var below: Vector2 = reef.current(Vector2(x, y + 80.0), active)
				alternates = alternates and below.is_zero_approx() \
					and current.length() > 3.0 * reef.current(Vector2(x, y), quiet).length()
	_check(total >= [12, 8, 8][number - 1] and habitat,
		"%s: %d mareas de arrecife ligadas a una abertura física, fuera del vadeo" % [id, total])
	_check(physical and alternates, id + ": elige el flujo, cambia de estrato o pasa bajo el pulso según la aventura")
	if number == 1:
		_check(shelters >= 4, id + ": hay remansos protegidos y corriente abierta entre ellos")
	if number == 3:
		_check(shelters >= 6 and directions.has(1.0) and directions.has(-1.0) and warning_before_force,
			id + ": los focos avisan antes del chorro y el refugio alterna de lado")
	_check(stage.ocean_passages.size() >= [19, 14, 15][number - 1],
		id + ": tramos vacíos sustituidos por pasos, sin cambiar la distancia")


func _full_reef_route(id: String, path: String) -> void:
	var faroles: Array[int] = []
	stage.checkpoint_reached.connect(func(): faroles.append(stage.active_checkpoint_index))
	var waters: Array[CoralWater] = stage.dive_waters.duplicate()
	waters.sort_custom(func(a: CoralWater, b: CoralWater) -> bool: return a.position.x < b.position.x)
	var cave: float = stage.DEFINITION.secret_grove.x
	var covered := 0.0
	for water in waters:
		var left := water.position.x
		if hero.position.x < cave - 280.0 and left > cave + 1540.0:
			if not _check(await _dry_cross_grotto(cave), id + ": cruza físicamente sobre la gruta, sin entrar"):
				return
		if not _check(await _walk_to(left - 32.0), "%s: llega sin recolocarse a x %.0f" % [id, left]):
			return
		if water.sealed:
			var result := await _swim_span(water, false)
			if not _check(result.x > water.width - _shore_traversal_margin(water), "%s: supera corredor submarino %.0f" % [id, left]):
				return
			covered += result.x
		elif not _check(await _cross_open_pool(water), "%s: sale del canal abierto %.0f" % [id, left]):
			return
	var goal: Vector2 = stage.DEFINITION.goal
	_check(await _walk_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed and stage.collected_keys.size() == 3
		and LevelProgress.new(path).is_completed(id), id + ": desde la aparición hasta la victoria persistida")
	_check(faroles == [0, 1] and not stage._secret_life_taken(), id + ": pisa en orden los dos guardados secos")
	_check(covered / (goal.x - stage.DEFINITION.spawn.x) > 0.55,
		"%s: %.1f%% nadado en un solo recorrido sin recolocaciones" % [id, 100.0 * covered / (goal.x - stage.DEFINITION.spawn.x)])


func _cross_open_pool(water: CoralWater) -> bool:
	var left := water.position.x
	var right := left + water.width
	if not await _steer_to(water, Vector2(left + 90.0, CoralWater.SURFACE + 50.0), -1):
		return false
	if water.has_key:
		var key: Vector2 = stage.level_keys[0].position
		if not await _steer_to(water, key + Vector2(0, 42), 0):
			return false
	for tick in 680:
		if hero.position.x > right + 26.0 and not is_instance_valid(hero.swim_water) and hero.is_on_floor():
			hero.controls.clear_virtual()
			return true
		if hero.swim_water == water:
			hero.controls.set_virtual_axis(0)
			var direction := Vector2(0.65, -0.75) if hero.position.y > CoralWater.SURFACE + 43.0 else Vector2.RIGHT
			hero.controls.set_virtual_swim_direction(direction)
		else:
			hero.controls.set_virtual_axis(1)
		await _step(1)
		if hero.dead:
			return false
	return false


func _walk_to(x: float) -> bool:
	for tick in 2600:
		if stage.completed:
			return true
		if hero.dead:
			return false
		var diff: float = x - hero.position.x
		if absf(diff) < 9.0:
			hero.controls.clear_virtual()
			await _step(5)
			return true
		hero.controls.set_virtual_axis(signf(diff))
		await _step(1)
	hero.controls.clear_virtual()
	return false


func _jump_to(x: float, y: float) -> bool:
	hero.controls.request_tap_jump()
	for tick in 110:
		var diff: float = x - hero.position.x
		hero.controls.set_virtual_axis(clampf(diff / 23.0, -1.0, 1.0))
		await _step(1)
		if tick > 12 and hero.is_on_floor():
			hero.controls.clear_virtual()
			return absf(hero.position.y - y) < 4.0
	hero.controls.clear_virtual()
	return false


func _dry_cross_grotto(x: float) -> bool:
	return (await _walk_to(x - 268.0) and await _jump_to(x - 151.0, 508.0)
		and await _walk_to(x - 96.0) and await _jump_to(x + 70.0, 430.0)
		and await _walk_to(x + 1292.0) and await _jump_to(x + 1580.0, 600.0))


func _shore_traversal_margin(water: CoralWater) -> float:
	# La distancia nadada excluye el tramo donde Diego tiene los pies en
	# la arena. Los bancos reales se comprueban por separado con tacto.
	return 300.0 + 55.0 * (water.shore_banks.x + water.shore_banks.y)


func _swim_span(water: CoralWater, reposition: bool) -> Vector2:
	var left := water.position.x
	var right := left + water.width
	wet_farthest = left
	first_swim = INF
	if reposition:
		hero.respawn(Vector2(left - 40.0, 600.0))
		await _step(7)
	var depth := 0.0
	var route: Array[Dictionary] = []
	var relief_added: Array[StringName] = []
	for gate: Dictionary in stage.ocean_passages:
		var p: Vector2 = gate.point
		if not water.covers_x(p.x):
			continue
		if gate.deep:
			var trench: Vector2 = gate.trench
			route.append({"at": stage.ocean_point(Vector2(trench.x + 82.0, 512.0)), "at_key": -1})
			route.append({"at": Vector2(trench.x + 95.0, p.y), "at_key": -1})
			route.append({"at": Vector2(p.x, p.y), "at_key": -1})
			route.append({"at": Vector2(trench.y - 78.0, p.y), "at_key": -1})
			route.append({"at": stage.ocean_point(Vector2(trench.y - 62.0, 508.0)), "at_key": -1})
		elif gate.habitat == &"relief":
			var id: StringName = gate.get("relief_chapter",&"")
			if not relief_added.has(id):
				relief_added.append(id)
				var chapter: Dictionary = stage.relief_at(p.x)
				# Puntos de tránsito comprobados con cápsula y obstáculos.
				# No teletransportar ni fabricar objetivos dentro de taludes.
				var real_points: Array = chapter.get("route_points",[])
				# La ruta alta de las costillas evita la pinza/erizo de fondo;
				# es una decisión del jugador, no un salto del escenario.
				if id == &"costillas_del_pecio" and not chapter.get("alternate_route_points",[]).is_empty():
					real_points = chapter.alternate_route_points
				if real_points.is_empty():
					real_points = chapter.get("points",[p])
				for at: Vector2 in real_points:
					route.append({"at":at,"at_key":-1})
		elif gate.habitat == &"wreck":
			# El pecio inclinado de 2-2 conserva el carril inferior real
			# y166 respecto al casco. El antiguo y120 cruza la tabla
			# y el apoyo hundido: elegir la abertura visible, no la roca.
			var y := p.y + 34.0
			for wreck in water.wrecks:
				if absf(wreck.position.x-p.x)<5.0 and wreck.uses_inclined_deck():
					y = wreck.position.y+166.0
					break
			for delta in [-315.0, 0.0, 315.0]:
				route.append({"at": Vector2(p.x+delta,y), "at_key": -1})
		else:
			for delta in [-118.0, 0.0, 105.0]:
				route.append({"at": p + Vector2(delta, 0.0), "at_key": -1})
	for pillar: Rect2 in stage.DEFINITION.recovery_platforms:
		if not water.covers_x(pillar.get_center().x):
			continue
		var y := pillar.position.y - 32.0
		for x in [pillar.position.x - 100.0, pillar.get_center().x, pillar.end.x + 56.0]:
			# Si el talud nuevo ya ofrece un corredor alrededor de la
			# plataforma, la antigua cota intermedia puede caer debajo
			# de una repisa unilateral desde el nuevo sentido de llegada.
			if not stage.relief_at(x).is_empty():
				continue
			route.append({"at": Vector2(x, y), "at_key": -1})
	if stage.has_meta(&"route_choice_swim_lanes"):
		var fork: Rect2 = stage.get_meta(&"route_choice_bounds")
		var lanes: Vector2 = stage.get_meta(&"route_choice_swim_lanes")
		if water.covers_x(fork.get_center().x):
			for x in [fork.position.x + 27.0, fork.get_center().x, fork.end.x - 23.0]:
				route.append({"at": Vector2(x, lanes.x), "at_key": -1})
	# La repisa de la escollera tiene un borde unilateral a media agua:
	# allí se pasa por encima en vez de insistir horizontalmente de lado.
	if stage.DEFINITION.level_number == 3 and water.covers_x(stage.route_pacing.project(16530.0)):
		for x in [16406.0, 16784.0]:
			route.append({"at": stage.ocean_point(Vector2(stage.route_pacing.project(x), 338.0)), "at_key": -1})
	for key_index in [1, 2]:
		var at: Vector2 = stage.level_keys[key_index].position
		if water.covers_x(at.x):
			route.append({"at": at + Vector2(0, 43), "at_key": key_index})
	route.append({"at": Vector2(right - 385.0, water.surface_y() + 165.0), "at_key": -1})
	route.append({"at": Vector2(right - 235.0, water.surface_y() + 70.0), "at_key": -1})
	route.append({"at": Vector2(right + 55.0, 570.0), "at_key": -1})
	route.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x < b.at.x)
	var entrance := Vector2(left + maxf(95.0, water.shore_width * 0.5), 502.0)
	if water.shore_banks.x > 0.0:
		# La cota visible a +200 está todavía sobre la arena sumergida.
		# Entrar por el bajío antes de dirigirse hacia la primera abertura.
		entrance = Vector2(left + 260.0, water.surface_y() + 105.0)
	if not await _steer_to(water, entrance, -1):
		print("NO PASO: entrada ", entrance, " en ", hero.position)
		return Vector2.ZERO
	for item in route:
		if not await _steer_to(water, item.at, item.at_key):
			print("NO PASO: ", item, " comienzo ", left, " en ", hero.position)
			hero.controls.clear_virtual()
			return Vector2.ZERO
		depth = maxf(depth, hero.position.y)
	hero.controls.clear_virtual()
	return Vector2(clampf(wet_farthest - first_swim, 0.0, water.width), depth)


func _steer_to(water: CoralWater, target: Vector2, key_index: int) -> bool:
	for tick in 2100:
		if hero.dead:
			return false
		var diff: Vector2 = target - hero.position
		if key_index >= 0 and stage.collected_keys.has(key_index):
			return true
		if absf(diff.x) < 12.0 and (absf(diff.y) < 28.0 or (not water.covers_x(target.x) and not is_instance_valid(hero.swim_water))):
			return true
		if hero.swim_water == water:
			first_swim = minf(first_swim, hero.position.x)
			wet_farthest = maxf(wet_farthest, hero.position.x)
			hero.controls.set_virtual_axis(0)
			var drift := water.current_at(hero.position.y, hero.position.x)
			var vertical := water.vertical_current_at(hero.position.x, hero.position.y)
			var vector := Vector2(clampf(diff.x / 65.0 - drift / 232.0, -1.0, 1.0),
				clampf(diff.y / 78.0 - vertical / 185.0, -1.0, 1.0))
			hero.controls.set_virtual_swim_direction(vector.limit_length())
		else:
			hero.controls.set_virtual_axis(signf(diff.x))
		await _step(1)
	return false


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame

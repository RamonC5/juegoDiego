extends "res://tools/tests/test_forest_route.gd"
## Recorre las tres escenas reales desde el selector, sin saltarse la geometría.
## Única derrota inyectada: justo después de tocar un farol, para probar su botón de retorno.
## Combate aislado para que las métricas midan el recorrido y no el daño.

var _restored: Dictionary = {}
var _pending_retry := false
var _timed_pause := false
var _finished_phases := 0


func step(count: int) -> void:
	for tick in count:
		await physics_frame
		if _pending_retry and is_instance_valid(hero):
			_pending_retry = false
			_retry_farol()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://forest-accept-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for number in range(1, 4):
		if not await _adventure(number, scratch):
			break
	check(_finished_phases == 3, "Se recorren las tres aventuras de inicio a meta")
	if _finished_phases == 3:
		await _guard(scratch)
	for suffix in [".progress", ".progress.new", ".collection", ".collection.new", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ACEPTACIÓN BOSQUE: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _adventure(number: int, scratch: String) -> bool:
	var id := "world_01_level_%02d" % number
	var progress := LevelProgress.new(scratch + ".progress")
	var path := ForestAdventureCatalog.scene_for(id, progress)
	if not check(ResourceLoader.exists(path, "PackedScene"), "%s accesible desde catálogo real" % id):
		return false
	main = load(path).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	main.progress = progress
	_restored.clear()
	_pending_retry = false
	_timed_pause = false
	stage.checkpoint_reached.connect(func(): _pending_retry = true)
	_isolate_combat()
	await step(8)
	var landmarks: Array[Vector2] = stage.authored_rest_positions()
	check(stage.DEFINITION.level_id == id and landmarks.size() == 3 and stage.checkpoint_positions().size() == 2,
		"%s conserva tres claros y dos faroles jugables" % id)
	check(stage.level_keys.size() == 3 and not stage.exit_door.is_open,
		"%s inicia con tres llaves distintas pendientes" % id)

	var complete := await _traverse(number)
	if complete:
		var persisted := LevelProgress.new(progress.path)
		var entry: Dictionary = persisted.levels.get(id, {})
		check(_timed_pause, "%s congeló cuerpo y cronómetro durante el salto" % id)
		check(_restored.has(0) and _restored.has(1), "%s reintenta desde los dos faroles tocados" % id)
		check(stage.completed and stage.exit_door.is_open and stage.collected_keys.size() == 3,
			"%s abre la salida real con las tres llaves" % id)
		check(persisted.is_completed(id) and int(entry.get("best_keys", -1)) == 3
			and is_equal_approx(float(entry.get("best_seconds", -1.0)), stage.seconds),
			"%s conserva llaves y tiempo después de recargar guardado" % id)
		print("ACEPTACIÓN BOSQUE %s: %.2f s simulados, %d llaves y %d faroles reintentados; combate aislado." %
			[id, stage.seconds, stage.collected_keys.size(), _restored.size()])
		_finished_phases += 1
	_pending_retry = false
	main.queue_free()
	await process_frame
	await step(3)
	return complete


func _traverse(number: int) -> bool:
	if number == 1:
		for i in 2:
			if not check(await throw_station(stage.DEFINITION.bridges[i]), "1-1: abre el puente %d con lanzamiento real" % (i + 1)):
				return false
	var vine_index := 0
	var crossing_legs: Array = {1: [5], 2: [2, 9, 13], 3: [3, 7, 10]}[number]
	var key_legs: Array = [3, 6, 9] if number == 1 else [3, 8, 14]
	for gate in stage.root_gates:
		var leg := int(str(gate.definition.gate_id).get_slice("_", 1 if number == 1 else 2))
		if not check(await throw_station(gate.definition.stations[0]), "1-%d tramo %d: abre la primera diana con lanzamiento" % [number, leg]):
			return false
		if crossing_legs.has(leg):
			if not check(await cross_vine_ravine(vine_index, false), "1-%d tramo %d: cruza lianas por sus agarres" % [number, leg]):
				return false
			vine_index += 1
		var search_start := gate.definition.stations[0].pine_position.x if number == 1 else stage.route_pacing.project(leg * 4800.0)
		for bridge in stage.bridges:
			if bridge.state == RootBridge.State.CLOSED and bridge.definition.pine_position.x > search_start and bridge.definition.pine_position.x < gate.position.x:
				if not check(await throw_station(bridge.definition), "1-%d tramo %d: despliega puente con lanzamiento" % [number, leg]):
					return false
		if gate.definition.stations.size() > 1:
			if not check(await throw_station(gate.definition.stations[1]), "1-%d tramo %d: abre segunda diana" % [number, leg]):
				return false
		if not check(gate.is_open and await walk_to(gate.position.x + (105.0 if number == 1 else 110.0)), "1-%d tramo %d: cruza raíces que abrió" % [number, leg]):
			return false
		if key_legs.has(leg):
			var index := key_legs.find(leg)
			if not check(await reach_canopy_key(index) and stage.collected_keys.size() == index + 1,
					"1-%d: recoge físicamente la llave %d sin atajos de guardado" % [number, index + 1]):
				return false
	if not check(await walk_to(stage.DEFINITION.goal.x - 20.0) and stage.completed and not hero.dead,
			"1-%d: llega a la salida sin recolocar a Diego" % number):
		return false
	return true


func reach_station(station: RootBridgeDefinition) -> bool:
	var floor_y: float = station.pine_position.y + 26
	if stage.DEFINITION.level_number == 1 or not is_equal_approx(floor_y, 260):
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


func jump_to(x: float, floor_y: float) -> bool:
	if not _timed_pause and is_instance_valid(hero) and hero.is_on_floor():
		# La pausa se realiza en vuelo y luego vuelve a iniciar salto normal.
		hero.controls.set_virtual_action(&"jump", false)
		await step(2)
		hero.controls.set_virtual_action(&"jump", true)
		for tick in 9:
			await step(1)
			if not hero.is_on_floor() and hero.velocity.y < -100:
				var at := hero.position
				var t := stage.seconds
				paused = true
				await step(12)
				_timed_pause = hero.position.is_equal_approx(at) and is_equal_approx(stage.seconds, t)
				paused = false
				break
		hero.controls.clear_virtual()
		for tick in 90:
			await step(1)
			if hero.is_on_floor():
				break
	return await super.jump_to(x, floor_y)


func reach_canopy_key(slot: int) -> bool:
	if await super.reach_canopy_key(slot):
		return true
	# El bot puede quedarse corto una vez con salto normal. Reintenta la
	# subida desde el mismo suelo y hace el segundo toque en el ápice.
	if hero.dead or stage.level_keys[slot].taken:
		return false
	var routes: Array = stage.get_meta(&"canopy_key_routes", [])
	for target: Vector2 in routes[slot]:
		if target == routes[slot][0] and not await walk_to(target.x):
			return false
		if hero.is_on_floor() and absf(hero.position.y - target.y) < 14.0 and absf(hero.position.x - target.x) < 65.0:
			continue
		hero.controls.request_tap_jump()
		var second := false
		var reached := false
		for tick in 115:
			var diff := target.x - hero.position.x
			hero.controls.set_virtual_axis(clampf(diff / 23.0, -1.0, 1.0))
			await step(1)
			if not second and hero.jumps_used == 1 and not hero.is_on_floor() and hero.velocity.y > -100.0 and hero.position.y > target.y - 20.0:
				hero.controls.request_tap_jump()
				second = true
			if stage.level_keys[slot].taken or (tick > 6 and hero.is_on_floor() and absf(hero.position.y - target.y) < 14.0):
				reached = true
				break
		hero.controls.clear_virtual()
		await step(5)
		if not reached:
			return false
		if stage.level_keys[slot].taken:
			break
	if not stage.level_keys[slot].taken:
		return false
	var key_x := stage.level_keys[slot].position.x
	var exit_x := key_x + (-134.0 if stage.DEFINITION.goal.x - key_x < 400.0 else 348.0)
	if not await walk_to(exit_x):
		return false
	await step(48)
	return not hero.dead and hero.is_on_floor()


func _rope_intercept(current: ForestSwingingVine, following: ForestSwingingVine) -> bool:
	var origin := hero.position + DiegoPlayer.VINE_HAND_OFFSET
	var grip_velocity := current.velocity_at(hero.vine_climb_distance)
	var takeoff := Vector2(clampf(320.0 + grip_velocity.x * 0.75, -510.0, 510.0),
		-510.0 + minf(grip_velocity.y * 0.35, 0.0))
	var boost_time := maxf(hero.tuning.run_speed - takeoff.x, 0.0) / hero.tuning.air_acceleration
	for i in range(12, 49):
		var t := float(i) / 60.0
		var b := minf(t, boost_time)
		var dx := takeoff.x * t + hero.tuning.air_acceleration * b * (t - b * 0.5)
		var hand_at := origin + Vector2(dx, takeoff.y * t + (hero.tuning.gravity * 0.5) * t * t)
		var tilt := following.angle_at(following.elapsed + t)
		var knot := following.global_position + Vector2(sin(tilt), cos(tilt)) * following.length
		if hand_at.distance_to(knot) < 20.0:
			return true
	return false


func _isolate_combat() -> void:
	hero.invulnerability = 100000.0
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false


func _retry_farol() -> void:
	var checkpoint := stage.active_checkpoint_index
	if checkpoint < 0 or _restored.has(checkpoint) or stage.completed:
		return
	var before := stage.collected_keys.duplicate()
	var at := stage.respawn_position
	check(hero.health == 2, "Farol %d: pasar por su sensor no cura a Diego" % (checkpoint + 1))
	hero._die()
	main._resume()
	check(not hero.dead and hero.position.distance_to(at) < 3.0 and stage.active_checkpoint_index == checkpoint
		and stage.collected_keys == before, "Farol %d: el botón normal repone posición y llaves sin saltarse tramo" % (checkpoint + 1))
	_restored[checkpoint] = true
	_isolate_combat()


func _guard(scratch: String) -> void:
	var progress := LevelProgress.new(scratch + ".progress")
	var id := "world_01_boss"
	var path := ForestAdventureCatalog.scene_for(id, progress)
	if not check(ResourceLoader.exists(path, "PackedScene") and not progress.is_completed(id),
		"Nudor accesible en selector sin falsificar victoria"):
		return
	main = load(path).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	await step(6)
	check(stage is ForestBossStage and stage.DEFINITION.level_id == id and not hero.dead,
		"El selector carga la arena jugable real de Nudor")
	main.queue_free()
	await process_frame

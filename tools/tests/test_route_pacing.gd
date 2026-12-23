extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Escenas que usa el selector: pasar los empalmes con física real y comprobar
## faroles, llaves, IDs y salida. No es un cronometraje de primera partida.

var checks := 0
var failures := 0
var scratch := "user://pacing-test-%s" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _walk_to(hero: DiegoPlayer, target: float) -> void:
	var direction := signf(target - hero.position.x)
	for i in 84:
		hero.controls.set_virtual_axis(direction)
		await _step(1)
		if (hero.position.x - target) * direction >= 0.0:
			break
	hero.controls.set_virtual_axis(0)


func _beach_at_seam(stage: ForestStage, seam: float) -> CoralWater:
	if stage is CoralStage:
		for water: CoralWater in (stage as CoralStage).ocean_paths:
			if water.covers_x(seam):
				return water
	return null


func _beach_floor(hero: DiegoPlayer, x: float, limit: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, 570), Vector2(x, limit), 1, [hero.get_rid()])
	var hit := hero.get_world_2d().direct_space_state.intersect_ray(query)
	return INF if hit.is_empty() else (hit.position as Vector2).y


func _cross_beach_seam(hero: DiegoPlayer, water: CoralWater, seam: float, direction: float) -> bool:
	var start_x := seam - direction * 112.0
	var floor_y := _beach_floor(hero, start_x, water.floor_y() + 50.0)
	if is_inf(floor_y):
		return false
	var headroom := floor_y
	if water.covers_x(start_x):
		headroom = minf(headroom, water.surface_y() + 160.0)
	hero.respawn(Vector2(start_x, headroom - 1.0))
	hero.invulnerability = 10.0
	await _step(3)
	# El talud puede cruzar la unión a distinta altura y el tramo hondo se
	# cruza nadando. Debe haber suelo continuo y no se permiten saltos.
	await _walk_to(hero, seam + direction * 45.0)
	var end_floor := _beach_floor(hero, hero.position.x, water.floor_y() + 50.0)
	var on_sand := hero.is_on_floor() and absf(hero.position.y - end_floor) < 10.0
	var in_sea := hero.swim_water == water and hero.position.y >= water.play_surface_y(hero.position.x) - 8.0
	return (hero.position.x - seam) * direction > 25.0 and not is_inf(end_floor) \
		and hero.position.y <= end_floor + 4.0 and not hero.dead and (on_sand or in_sea)


func _check_playable_checkpoints(stage: ForestStage, faroles: Array[Vector2], id: String) -> bool:
	var rest := stage.authored_rest_positions()
	var safe := faroles.size() == 2 and rest.size() == 3 and faroles[0] == rest[0] \
		and rest.has(faroles[1]) and faroles[1].x > faroles[0].x
	for at in faroles:
		var ratio := inverse_lerp(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, at.x)
		safe = safe and ratio >= 0.16 and ratio <= 0.84
		if stage is CoralStage:
			safe = safe and (stage as CoralStage).water_at(at.x) == null
	_check(safe, id + ": solo dos claros de guardado dentro del recorrido")
	if stage.DEFINITION.world_id == "world_04":
		var rink := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
		var snow_ok := rink != null and rink.snow_bays.size() == 4 \
			and faroles.all(func(at: Vector2): return rink.snow_at(at)) and rink.snow_at(stage.DEFINITION.goal)
		if snow_ok and stage.DEFINITION.level_number in [1, 2]:
			var middle := stage.to_global(rest[1])
			var ray := PhysicsRayQueryParameters2D.create(middle - Vector2(0, 7), middle + Vector2(0, 10), 1)
			var floor := stage.get_world_2d().direct_space_state.intersect_ray(ray)
			# The spare braking bank moved to the new teaching/decision beat;
			# the original third physical clearing remains independently.
			snow_ok = not floor.is_empty() and not rink.snow_at(rest[1])
		elif snow_ok:
			snow_ok = rink.snow_at(rest[1])
		_check(snow_ok, id + ": cuatro zonas de nieve y los tres claros físicos, con dos faroles")
	return safe


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch + ".progress")
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for w in range(1, 9):
		for n in range(1, 4):
			var id := "world_%02d_level_%02d" % [w, n]
			var route := ForestAdventureCatalog.scene_for(id, progress, true)
			_check(not route.is_empty() and ResourceLoader.exists(route), id + ": destino real seleccionable")
			if route.is_empty():
				continue
			var main: Node2D = (load(route) as PackedScene).instantiate()
			var source: ForestLevelDefinition = main.level_definition
			var save := CollectionProgress.new(scratch + ".collection")
			var old_crystal := source.crystal_positions[0]
			var saved_id := "%s/crystal/%d/%d" % [id, int(old_crystal.x), int(old_crystal.y)]
			save.register_level(id,{saved_id: "crystal"})
			if not save.has_item(saved_id):
				_check(save.collect_item(id, saved_id, "crystal"), id + ": fixture de partida anterior")
			main.collection_progress = save
			root.add_child(main)
			current_scene = main
			main.progress = progress
			var stage: ForestStage = main.stage
			var hero: DiegoPlayer = main.player
			var pacing: RoutePacing = stage.route_pacing
			_check(pacing != null and stage.original_definition == source, id + ": entra a la versión corta")
			if pacing == null or stage.original_definition == null:
				main.queue_free()
				await process_frame
				continue
			await _step(6)
			var now := stage.DEFINITION
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			_check(now.goal.x < source.goal.x and now.width < source.width and now.spawn == source.spawn,
				id + ": inicio conservado y salida más cerca")
			_check(stage.level_keys.size() == 3 and now.checkpoints.size() == 3 and not stage.exit_door.is_open,
				id + ": llaves y faroles conservados, salida cerrada")
			_check(now.crystal_positions.size() == source.crystal_positions.size() and now.fragment_ids == source.fragment_ids,
				id + ": conserva cristales y fragmentos")
			var crystal_at := pacing.point(old_crystal)
			var sky_course := stage.get_node_or_null("SkyFlightCourse")
			var flight_gaps: Array[Vector2] = []
			if stage is CoralStage:
				crystal_at = stage._lift_pickup_above_shore(stage.ocean_point(crystal_at), 44.0)
			elif sky_course != null:
				flight_gaps.assign(sky_course.get("crossings"))
				var in_flight := false
				for crossing in flight_gaps:
					if crystal_at.x >= crossing.x and crystal_at.x <= crossing.y:
						crystal_at = sky_course.call("stable_reward", crystal_at.x)
						in_flight = true
						break
				if not in_flight:
					crystal_at.y = clampf(crystal_at.y + 44.0, 365.0, 545.0) - 44.0
			var old_reward_found := false
			for c in stage.collectibles:
				if c.persistent_id == saved_id:
					old_reward_found = c.taken and c.position.is_equal_approx(crystal_at)
			_check(old_reward_found and save.count("crystal",id) == 1, id + ": cristal guardado no reaparece")
			for i in now.checkpoints.size():
				_check(now.checkpoints[i].is_equal_approx(pacing.point(source.checkpoints[i])) and not pacing.omits(source.checkpoints[i].x),
					id + ": farol conserva su posición relativa")
			for i in now.key_positions.size():
				var key_at := pacing.point(source.key_positions[i])
				if stage is CoralStage:
					key_at = stage.ocean_point(key_at)
				elif w == 1:
					var paths: Array = stage.get_meta(&"canopy_key_routes", [])
					var crown: Vector2 = paths[i][-1]
					key_at.y = crown.y - 52.0
				elif w == 3:
					key_at = preload("res://game/features/levels/biomes/solar_pyramid.gd").key_positions(n)[i]
				_check(now.key_positions[i].is_equal_approx(key_at) and stage.level_keys[i].slot == i
					and not pacing.omits(source.key_positions[i].x), id + ": llave conserva su índice y su ubicación diseñada")
			var faroles := stage.checkpoint_positions()
			if _check_playable_checkpoints(stage, faroles, id):
				var expected := -1
				for index in now.checkpoints.size():
					var at: Vector2 = now.checkpoints[index]
					hero.respawn(at + Vector2(0, -6.0))
					hero.health = 2
					await _step(8)
					expected = maxi(expected, faroles.find(at))
					_check(stage.active_checkpoint_index == expected and hero.health == 2,
						id + ": sensores sin curación y el claro sin farol no guarda")
				hero.health = 2
				stage.respawn_player()
				await _step(8)
				_check(hero.position.distance_to(faroles[1] + Vector2(55, 0)) < 10.0,
					id + ": caída recupera el segundo guardado")
			if stage is CampaignStage:
				var secret := (stage as CampaignStage).campaign_secret
				var filename := "res://game/data/worlds/world_%02d/secret_%02d.json" % [w, n]
				var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(filename))
				_check(secret != null and is_equal_approx(secret.position.x, pacing.project(float(spec.x)))
					and secret.data.mode == spec.mode and not pacing.omits(float(spec.x)), id + ": secreto y actividad conservados")
			for band in pacing.bands:
				if band.z < band.y - band.x:
					continue
				var seam := pacing.project(band.x)
				# En Islas, el recorte puede caer dentro de un barranco nuevo.
				# El recorrido físico íntegro con cometa está en test_world_07_routes.
				var airway := Vector2.ZERO
				for crossing in flight_gaps:
					if crossing.x < seam + 116.0 and crossing.y > seam - 116.0:
						airway = crossing
						break
				if airway != Vector2.ZERO:
					_check(airway.y - airway.x > 790.0 and not hero.dead,
						id + ": la unión aérea pertenece a un cruce de cometa real")
					continue
				var beach := _beach_at_seam(stage, seam)
				if beach != null:
					for direction: float in [1.0, -1.0]:
						var crossed := await _cross_beach_seam(hero, beach, seam, direction)
						_check(crossed, id + ": cruza la unión del talud sin saltar (%s → %s, dir %s)" %
							[hero.position, seam, direction])
					continue
				hero.respawn(Vector2(seam - 112, 600))
				hero.invulnerability = 10.0
				await _walk_to(hero, seam + 45)
				_check(hero.position.x > seam + 25 and hero.position.y < 606 and not hero.dead,
					id + ": cruza físicamente la unión sin caer (%s → %s)" % [str(hero.position), seam])
				hero.respawn(Vector2(seam + 112, 600))
				hero.invulnerability = 10.0
				await _walk_to(hero, seam - 45)
				_check(hero.position.x < seam - 25 and hero.position.y < 606 and not hero.dead,
					id + ": puede regresar por la unión (%s → %s)" % [str(hero.position), seam])
			for key in stage.level_keys:
				hero.respawn(key.position + Vector2(0, 40))
				hero.invulnerability = 10.0
				await _step(5)
			_check(stage.collected_keys.size() == 3 and not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), id + ": tres contactos no abren el portón")
			_check(await GATE_DRIVER.fixture_at_approach(self,stage,hero) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed and progress.is_completed(id), id + ": encajar y atravesar el portón guarda victoria")
			main.queue_free()
			await process_frame
	DirAccess.remove_absolute(scratch + ".collection")
	DirAccess.remove_absolute(scratch + ".collection.bak")
	DirAccess.remove_absolute(scratch + ".progress")
	DirAccess.remove_absolute(scratch + ".progress.bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RITMO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

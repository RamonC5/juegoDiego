extends "res://tools/tests/test_forest_spring_route.gd"
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Prueba producción y tacto clásico (incluido modo zurdo), aislando choques
## de fauna. La colocación prepara cada tramo, no reemplaza los saltos.

func _run() -> void:
	var scratch := "user://canopy-tests-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	for i in range(1, 4):
		var id := "world_01_level_%02d" % i
		var path := ForestAdventureCatalog.scene_for(id, progress)
		_assert(ResourceLoader.exists(path, "PackedScene"), id + ": acceso por el selector normal")
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		main.progress = progress
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.left_handed = i == 2
		main.touch.refresh()
		await _step(6)
		var area: Vector2 = main.touch.size
		move_at = Vector2(area.x * (0.25 if i == 2 else 0.75), area.y * 0.66)
		tap_at = Vector2(area.x * (0.80 if i == 2 else 0.20), area.y * 0.66)
		hero.controls.full_jump = false
		hero.controls.automatic_run = false
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false
		var sites: Array = stage.get_meta(&"canopy_key_routes", [])
		_assert(sites.size() == 3 and stage.checkpoint_positions().size() == 2, id + ": tres ascensos y dos faroles")
		for slot in sites.size():
			var key := stage.level_keys[slot]
			await _neutral_at(Vector2(key.position.x, 600.0))
			_tap()
			await _step(21)
			_tap()
			await _step(70)
			_assert(not key.taken, "%s #%d: ni el salto doble bajo la copa evita el ascenso (%s)" % [id, slot, hero.position])
			var steps: Array = sites[slot]
			await _neutral_at(Vector2(steps[0].x, 600.0))
			for at: Vector2 in steps:
				if key.taken:
					break
				_tap()
				for frame in 112:
					var d := at.x - hero.position.x
					_direction(signf(d) if absf(d) > 16.0 else 0.0)
					await _step()
					if key.taken or (frame > 10 and hero.is_on_floor() and absf(hero.position.y - at.y) < 20.0):
						break
					if frame == 22 and hero.velocity.y > -170.0 and hero.position.y > at.y - 14.0:
						_tap()
				_direction(0)
			_assert(key.taken and stage.collected_keys.has(slot), "%s #%d: llegar con las pulsaciones clásicas, sin salto largo forzado (%s)" % [id, slot, hero.position])
		if i >= 2:
			var vine: ForestSwingingVine
			for candidate in hero.swinging_vines:
				if candidate.deliberate_grip:
					vine = candidate
					break
			_assert(is_instance_valid(vine), id + ": ruta lateral de liana registrada")
			if is_instance_valid(vine):
				await _neutral_at(Vector2(vine.position.x, 600.0))
				_tap()
				await _step(24)
				_assert(not is_instance_valid(hero.attached_vine), id + ": no roba un salto al pasar cerca")
				await _neutral_at(Vector2(vine.position.x, 600.0))
				_touch(0, move_at, true)
				var up := InputEventScreenDrag.new()
				up.index = 0
				up.position = move_at - Vector2(0, 1.4 * float(main.touch._travel))
				root.push_input(up, true)
				_tap()
				for frame in 32:
					await _step()
					if hero.attached_vine == vine:
						break
				_assert(hero.attached_vine == vine, id + ": se agarra al pedir trepa con el gesto clásico")
				_touch(0, up.position, false)
		if i == 3:
			await _verify_windy_shortcuts(id)
		_assert(not stage.exit_door.is_open and stage.collected_keys.size() == 3 and stage.exit_door.get("inserted_slots").is_empty(), id + ": tres llaves recogidas, portón cerrado")
		_assert(await GATE_DRIVER.fixture_at_approach(self,stage,hero) and await GATE_DRIVER.finish(self,stage,hero,"touch") and progress.is_completed(id), id + ": cierre y cruce físicos guardan victoria")
		main.queue_free()
		await _step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("LLAVES EN LAS COPAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _verify_windy_shortcuts(id: String) -> void:
	var routes: Array = stage.get_meta(&"wind_canopy_shortcuts", [])
	_assert(routes.size() == 3, id + ": salida alta en los tres barrancos")
	for route: Dictionary in routes:
		var gate: ForestRootGate = route.gate
		var vine: ForestSwingingVine = route.vine
		for direction in [1.0, -1.0]:
			var crossed := await _cross_root_by_vine(gate, vine, direction)
			# La alternativa aérea sigue usando agarre y apoyos reales
			# también en el tramo del Trompiz, ahora sin portón debajo.
			var expected_gate := (gate.is_open and gate._shape == null) if gate.has_meta(&"forest_rhythm_passage") else (not gate.is_open and not gate._shape.disabled)
			_assert(crossed and expected_gate and gate.activated.is_empty(),
				"%s %s %.0f: cruza la raíz con gestos sin romper las dianas (%s)"
				% [id, gate.definition.gate_id, direction, hero.position])


func _cross_root_by_vine(gate: ForestRootGate, vine: ForestSwingingVine, direction: float) -> bool:
	var edge := gate.position.x
	await _neutral_at(Vector2(edge - direction * 177.0, 600.0))
	_tap()
	for i in 58:
		await _step()
		if i > 12 and hero.is_on_floor():
			break
	if not hero.is_on_floor() or absf(hero.position.y - 516.0) > 4.0:
		return false
	# El salto no se inicia a ciegas: espera que el nudo vuelva a esta
	# orilla. El gesto dirige a Diego; la cuerda siempre sigue en física.
	for i in 220:
		await _step()
		if (vine.grip_global_position().x - edge) * direction < -55.0:
			break
	_tap()
	for i in 110:
		var dx := vine.grip_global_position().x - hero.position.x
		_direction(signf(dx) if absf(dx) > 16.0 else 0.0)
		await _step()
		if hero.attached_vine == vine:
			break
		if i > 30 and hero.is_on_floor():
			return false
	if hero.attached_vine != vine:
		return false
	_direction(direction)
	for i in 240:
		await _step()
		if i > 14 and (hero.position.x - edge) * direction > 19.0 and vine.grip_velocity.x * direction > 25.0:
			_tap()
			break
	for i in 130:
		await _step()
		if hero.is_on_floor() and (hero.position.x - edge) * direction > 78.0:
			_direction(0)
			return true
	_direction(0)
	return false

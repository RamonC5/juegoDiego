extends "res://tools/tests/test_forest_route.gd"
## Recorre tres rutas en orden: entradas reales, secuencias de pisadas, plataformas y salida.
## Sus enemigos no causan contacto para aislar recorrido. No mide duración humana.

const CRYSTAL_CROSSING := preload("res://game/features/levels/biomes/crystal_bridge.gd")

var save_path: String


func _run() -> void:
	save_path = "user://cuevas-route-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for number in range(1, 4):
		if not await _test_route(number):
			break
		main.queue_free()
		paused = false
		await step(5)
	if is_instance_valid(main):
		main.queue_free()
	paused = false
	await step(4)
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(save_path + ".collection")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CUEVAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _test_route(number: int) -> bool:
	var id := "world_05_level_%02d" % number
	var definition: ForestLevelDefinition = load("res://game/data/worlds/world_05/level_%02d.tres" % number)
	var scene := "res://game/boot/campaign/world_05/level_%02d.tscn" % number
	if not check(definition != null and definition.level_id == id and definition.level_number == number, "5-%d identidad" % number):
		return false
	if not check(ResourceLoader.exists(scene), "5-%d escena real de campaña" % number):
		return false
	var selector: ForestAdventureMenu = load("res://game/boot/campaign/world_05/menu.tscn").instantiate()
	selector.progress = LevelProgress.new(save_path)
	for world in range(1, 5):
		selector.progress.record_completion("world_%02d_boss" % world, {})
	root.add_child(selector)
	current_scene = selector
	await step(5)
	if not check(not selector.level_buttons[number - 1].disabled, "5-%d habilitada en el selector" % number):
		return false
	if number == 1 and not check("La galería de los ecos" in selector.level_buttons[0].text,
			"5-1 el selector nombra la nueva dinámica"):
		return false
	selector.level_buttons[number - 1].pressed.emit()
	await step(10)
	main = current_scene
	if not check(main != null and main.scene_file_path == scene, "5-%d abre la escena desde el selector" % number):
		return false
	main.progress = LevelProgress.new(save_path)
	stage = main.stage
	var collection := CollectionProgress.new(save_path + ".collection")
	collection.register_level(id, stage.collection_progress._manifests.get(id, {}))
	stage.collection_progress = collection
	hero = main.player
	var authored := definition
	definition = stage.DEFINITION
	var resonance := stage.get_node_or_null("CrystalResonance") as CrystalCaves
	await step(8)
	if not check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2, "5-%d: tres llaves y dos faroles exactos" % number):
		return false
	var native_targets := stage.throw_targets.all(func(item: ForestThrowTarget) -> bool:
		return item.get_script().resource_path.ends_with("/crystal_gate_station.gd") and item.collision_layer == 0)
	if not check(native_targets and not stage.throw_targets.is_empty() and stage.pine_stations.is_empty(),
			"5-%d: los pasos tienen losas, sin dianas ni munición de bosque" % number):
		return false
	check(not stage.exit_door.is_open and definition.key_definition.theme_id == &"cristal", "5-%d: puerta cerrada y temática" % number)
	hero.invulnerability = 100000.0
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false

	for i in definition.region_starts.size():
		var x: float = definition.region_starts[i].x
		var end: float = definition.region_starts[i + 1].x if i + 1 < definition.region_starts.size() else definition.width
		for farol in stage.checkpoint_positions():
			if farol.x > x and farol.x < end:
				if not check(await move_along(farol.x + 45) and stage.active_checkpoint_index == stage.checkpoint_positions().find(farol)
						and hero.health == 2, "5-%d farol sin curación después de tramo %d" % [number, i]):
					return false
		for bridge in stage.bridges:
			if bridge.position.x > x and bridge.position.x < end:
				if not check(await play_station(bridge.definition) and float(hero.position.x) < bridge.position.x, "5-%d abre puente %d pisando las losas" % [number, i]):
					return false
				await step(40)
				if not check(bridge.state == RootBridge.State.OPEN and await cross_crystal(bridge as CRYSTAL_CROSSING, 1, bridge.definition.bridge_rect.end.x + 90), "5-%d cruza puente %d" % [number, i]):
					return false
				if i == 1 or i == 5:
					if not check(await cross_crystal(bridge as CRYSTAL_CROSSING, -1, bridge.position.x - 55) and await cross_crystal(bridge as CRYSTAL_CROSSING, 1, bridge.definition.bridge_rect.end.x + 90),
							"5-%d puente %d vuelve a ambas orillas" % [number, i]):
						return false
		var old_rock_start: float = authored.region_starts[i].x + 1180.0
		var rock_start: float = stage.route_pacing.project(old_rock_start)
		if (i == 9 and number == 1 or i == 5 and number in [2, 3]) and not stage.route_pacing.omits(old_rock_start):
			if not check(await move_along(rock_start - 65) and await jump_to(rock_start + 164, 625)
					and await jump_to(rock_start + 400, 556) and await move_along(rock_start + 461)
					and await jump_to(rock_start + 755, 600),
					"5-%d cruza los dos apoyos sobre el hueco" % number):
				return false
		for gate in stage.root_gates:
			if gate.position.x < x or gate.position.x >= end:
				continue
			for station in gate.definition.stations:
				if not check(await play_station(station), "5-%d tramo %d resonancia %s" % [number, i, station.mechanism_id]):
					return false
			if not check(gate.is_open and await finish_gate(gate.position.x + 110.0), "5-%d cruza el portón %d" % [number, i]):
				return false
		for key in definition.key_positions:
			if key.x > x and key.x < end:
				if resonance != null and is_equal_approx(key.x, resonance.position.x):
					for note in resonance.sequence:
						if not await walk_floor(resonance.position.x + CrystalCaves.PAD_X[note]):
							return check(false, "5-%d alcanza las placas de resonancia desde la ruta" % number)
					if not check(resonance.open, "5-%d abre la geoda con el orden grabado" % number):
						return false
				if not check(await walk_floor(key.x + 16) and stage.collected_keys.size() == definition.key_positions.find(key) + 1,
						"5-%d recoge llave %d sin equipamiento" % [number, definition.key_positions.find(key) + 1]):
					return false
	if not check(await move_along(definition.goal.x - 17) and stage.completed and main.progress.is_completed(id),
			"5-%d alcanza salida y registra victoria" % number):
		return false
	print("5-%d: %.1f s simulados, con combate aislado" % [number, stage.seconds])
	return true


func cross_crystal(bridge: CRYSTAL_CROSSING, direction: int, exit_x: float) -> bool:
	if not is_instance_valid(bridge):
		return false
	if bridge.crossing == CRYSTAL_CROSSING.Crossing.WAVE:
		return await move_along(exit_x)
	var near := bridge.position.x - 76.0 if direction == 1 else bridge.definition.bridge_rect.end.x + 76.0
	if not await move_along(near):
		return false
	var order := range(0, bridge.decks.size()) if direction > 0 else range(bridge.decks.size() - 1, -1, -1)
	for index: int in order:
		var deck := bridge.decks[index]
		if not await _jump_crystal(bridge.position.x + bridge.piece_rects[index].get_center().x, deck):
			return false
	# El último apoyo termina a ras de suelo. Bajar caminando evita
	# confundir las viejas repisas por encima de la salida con la orilla.
	return await move_along(exit_x)


func _jump_crystal(x: float, collider: CollisionShape2D) -> bool:
	hero.controls.request_tap_jump()
	for frame in 76:
		var delta: float = x - hero.position.x - hero.velocity.x * 0.11
		hero.controls.set_virtual_axis(clampf(delta / 41.0, -0.91, 0.91) if absf(delta) > 4.0 else 0.0)
		await step(1)
		if hero.dead:
			break
		if frame > 12 and hero.is_on_floor():
			for i in hero.get_slide_collision_count():
				if hero.get_slide_collision(i).get_collider() == collider.get_parent():
					hero.controls.clear_virtual()
					return true
	hero.controls.clear_virtual()
	return false


func move_along(x: float, limit: int = 1700) -> bool:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for frame in limit:
		if hero.dead:
			break
		var difference: float = x - hero.position.x
		if absf(difference) < 8.0 or stage.completed:
			hero.controls.clear_virtual()
			await step(7)
			return true
		hero.controls.set_virtual_axis(signf(difference))
		await step(1)
	hero.controls.clear_virtual()
	return false


func walk_floor(x: float) -> bool:
	if not await move_along(x):
		return false
	await step(44)
	return not hero.dead and absf(hero.position.y - 600.0) < 4.0


func finish_gate(x: float) -> bool:
	# La terraza termina antes del portón; se baja por la derecha y se regresa al suelo.
	return await walk_floor(x)


func get_on_station(station: RootBridgeDefinition) -> bool:
	var floor_y: float = station.pine_position.y + 26
	if floor_y >= 590:
		return await walk_floor(station.pine_position.x)
	var crest := Rect2()
	for rect in stage.DEFINITION.raised_platforms:
		if is_equal_approx(rect.position.y, floor_y) and rect.has_point(Vector2(station.pine_position.x, floor_y + 5.0)):
			crest = rect
			break
	if not crest.has_area():
		return false

	if is_equal_approx(floor_y, 345.0):
		var low: float = crest.position.x - 520.0
		if not await walk_floor(low + 75) or not await jump_to(low + 108, 515):
			return false
		if not await move_along(low + 216) or not await jump_to(low + 365, 430):
			return false
		if not await move_along(low + 477) or not await jump_to(crest.position.x + 89, 345):
			return false
	else:
		var lift: ForestMovingPlatform
		for candidate in stage.moving_platforms:
			if is_equal_approx(candidate.definition.end_position.x + 170.0, crest.position.x):
				lift = candidate
				break
		if lift == null or not await walk_floor(lift.definition.start_position.x):
			return false
		for frame in 720:
			if lift.carries(hero):
				break
			if hero.is_on_floor() and lift.position.y >= 518:
				hero.controls.request_tap_jump()
			await step(1)
		hero.controls.clear_virtual()
		if not lift.carries(hero):
			return false
		for frame in 620:
			if lift.position.y <= lift.definition.end_position.y + 5:
				break
			await step(1)
		if not await jump_to(crest.position.x + 90.0, floor_y):
			return false
	return await move_along(station.pine_position.x)


func play_station(station: RootBridgeDefinition) -> bool:
	var target: ForestThrowTarget
	for item: ForestThrowTarget in stage.throw_targets:
		if item.definition.mechanism_id == station.mechanism_id:
			target = item
			break
	if not is_instance_valid(target) or target.collision_layer != 0:
		return false
	if not await get_on_station(station):
		return false
	var notes: Array = target.get("sequence")
	if notes.size() < 2:
		return false
	for i in range(int(target.get("progress")), notes.size()):
		if not await move_along(station.pine_position.x + 76.0 * int(notes[i])):
			return false
	return stage.activated_mechanisms.has(station.mechanism_id)

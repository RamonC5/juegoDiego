extends "res://tools/tests/test_forest_route.gd"
## Recorrido real y continuo de las tres aventuras. El guion solo utiliza el
## mismo eje, saltos y agachado que reciben Diego y su entrada; no altera
## posición, velocidades ni estados de mecanismo. Se aísla fauna para medir
## navegabilidad; muerte deliberada únicamente para probar el botón Farol.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")

var _route_pause_done := false
var _route_crossings := 0
var _alternate: bool = OS.get_environment("PANTANO_ROUTE_ALTERNATE") == "1"


# El reloj de las físicas, no los cuadros de render (30/60), decide los
# intentos, pulsaciones y temporización de la navegación.
func step(count: int) -> void:
	for frame in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://swamp-journey-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(path)
	var requested := int(OS.get_environment("PANTANO_TEST_PHASE"))
	var phases := [requested] if requested in [1, 2, 3] else ([2, 3] if _alternate else [1, 2, 3])
	for phase in phases:
		var id := "world_06_level_%02d" % phase
		var entry := ForestAdventureCatalog.scene_for(id, progress)
		if not check(not entry.is_empty() and ResourceLoader.exists(entry), id + ": selector accesible"):
			break
		main = load(entry).instantiate()
		main.collection_progress = CollectionProgress.new(path + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(path)
		stage = main.stage
		hero = main.player
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		hero.health = 2
		_isolate_fauna()
		_route_pause_done = false
		_route_crossings = 0
		await step(10)
		check(hero.position.distance_to(stage.DEFINITION.spawn) < 3.0 and stage.level_keys.size() == 3 and not stage.exit_door.is_open,
			id + ": comienza por la entrada normal con las tres llaves pendientes")
		check(stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3 and stage.campaign_secret != null,
			id + ": dos faroles jugables, tres claros y secreto original")
		var total := stage.collectibles.size() + stage.DEFINITION.fragment_positions.size()
		check(total == [74, 80, 86][phase - 1], id + ": presupuesto opcional histórico (%d) ≤ 100" % total)
		var feature: Node = stage.get_meta([&"swamp_key_dock", &"swamp_tide_route", &"swamp_course_gate"][phase - 1], null)
		check(is_instance_valid(feature), id + ": mecanismo destacado conectado a la escena auténtica")
		var label: String = ["amarre de raíces", "raíces de la pleamar", "descanso del remanso"][phase - 1]
		var mark := false
		for item in stage.collectibles:
			mark = mark or String(item.get_meta(&"route_pickup", "")) == label
		check(mark, id + ": premio del inventario estable en el nuevo recorrido")
		var traversed := await _journey(phase)
		check(traversed, id + ": viaje continuo con controles normales")
		check(_route_pause_done, id + ": pausó una navegación física y volvió a ella")
		if traversed:
			await step(8)
			check(stage.completed and LevelProgress.new(path).is_completed(id), id + ": puerta real, victoria y guardado recargado por ID")
			print("MEDIDA %s: %.2fs simulados, %d cruces físicos, %d llaves y %d faroles; no equivale a partida humana." % [id, stage.seconds, _route_crossings, stage.collected_keys.size(), stage.checkpoint_positions().size()])
			progress = LevelProgress.new(path)
		if paused:
			paused = false
		# Drenar audio con la escena aún viva, evitando teardown asíncrono.
		await CLEANUP.flush(self)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		current_scene = null
		main.queue_free()
		await process_frame
		await step(2)
		if not traversed:
			break
	var saved := LevelProgress.new(path)
	if phases.size() == 3:
		var boss_path := ForestAdventureCatalog.scene_for("world_06_boss", saved)
		var all_won := saved.is_completed("world_06_level_01") and saved.is_completed("world_06_level_02") and saved.is_completed("world_06_level_03")
		if check(all_won and not boss_path.is_empty() and not saved.is_completed("world_06_boss"),
			"Guardian Manglón accesible tras las tres victorias guardadas, sin simular su derrota"):
			main = load(boss_path).instantiate()
			main.collection_progress = CollectionProgress.new(path + ".collection")
			root.add_child(main)
			current_scene = main
			main.progress = saved
			stage = main.stage
			hero = main.player
			await step(10)
			var arena := stage as CampaignBossStage
			check(arena != null and stage.DEFINITION.level_id == "world_06_boss" and is_instance_valid(arena.boss)
				and arena.boss.health == arena.boss.maximum_health and not stage.completed,
				"La arena real de Manglón abre con su resistencia íntegra y el combate pendiente")
			await CLEANUP.flush(self)
			main.process_mode = Node.PROCESS_MODE_DISABLED
			current_scene = null
			main.queue_free()
			await process_frame
			await step(2)
	else:
		for phase in phases:
			check(saved.is_completed("world_06_level_%02d" % phase), "Ejecución adicional: victoria guardada tras recorrer toda la aventura %d" % phase)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("PANTANO AVENTURAS CONTINUAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _isolate_fauna() -> void:
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		if not is_instance_valid(enemy):
			continue
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false


func _journey(phase: int) -> bool:
	var banks := stage.DEFINITION.ground_sections
	var actions: Array[Dictionary] = []
	for i in range(banks.size() - 1):
		if banks[i + 1].position.x > banks[i].end.x + 8.0:
			actions.append({"x": banks[i].end.x, "end": banks[i + 1].position.x, "kind": "gap"})
	for i in stage.level_keys.size():
		actions.append({"x": stage.level_keys[i].position.x, "index": i, "kind": "key"})
	for i in stage.checkpoint_positions().size():
		actions.append({"x": stage.checkpoint_positions()[i].x, "index": i, "kind": "checkpoint"})
	actions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.x) < float(b.x))
	for event in actions:
		var passed := false
		match String(event.kind):
			"gap":
				passed = await _cross_gap(float(event.x), float(event.end), phase)
				passed = check(passed, "6-%d cauce %d..%d por apoyo físico y regreso a tierra" % [phase, int(event.x), int(event.end)])
				if passed:
					_route_crossings += 1
			"key":
				passed = await _climb_key(int(event.index))
				passed = check(passed, "6-%d recoge llave %d sin trasladar a Diego" % [phase, int(event.index) + 1])
				check(not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), "Incluso tres llaves recogidas no abren sin insertar")
			"checkpoint":
				passed = await _reach_checkpoint(int(event.index))
		if not passed:
			print("ITINERARIO detenido: ", event, " pie=", hero.position, " velocidad=", hero.velocity)
			return false
	return await _navigate(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero,_gate_input_mode()) and stage.completed


func _guide(target: float, limit := 1.0) -> void:
	var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
	var dx := target - hero.position.x
	hero.controls.set_virtual_axis(clampf((dx - brake) / 27.0, -limit, limit))


func _navigate(x: float, timeout := 2500) -> bool:
	for i in timeout:
		if stage.completed:
			return true
		if hero.dead:
			break
		if absf(hero.position.x - x) <= 8.0 and absf(hero.velocity.x) <= 35.0:
			hero.controls.clear_virtual()
			return true
		_guide(x)
		await step(1)
	hero.controls.clear_virtual()
	return false


func _settle() -> bool:
	hero.controls.clear_virtual()
	for i in 100:
		if hero.dead:
			return false
		if hero.is_on_floor():
			return true
		await step(1)
	return false


func _land_on(x: float, y: float, tolerance := 37.0, double_jump := false) -> bool:
	if not await _settle():
		return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y - y) < 6.0 and absf(hero.position.x - x) < tolerance:
			return true
		var was_air := false
		var jumped_twice := false
		hero.controls.request_tap_jump()
		for tick in 145:
			_guide(x)
			await step(1)
			if hero.dead:
				break
			was_air = was_air or not hero.is_on_floor()
			if was_air and hero.is_on_floor() and tick > 5:
				break
			if double_jump and not jumped_twice and was_air and hero.velocity.y > -30.0 and absf(hero.position.x - x) > 85.0:
				hero.controls.request_tap_jump()
				jumped_twice = true
		hero.controls.clear_virtual()
		if hero.is_on_floor() and absf(hero.position.y - y) < 6.0 and absf(hero.position.x - x) < tolerance:
			return true
		if hero.dead or not hero.is_on_floor():
			break
	print("SALTO fallido hacia ", Vector2(x, y), " pie=", hero.position)
	return false


func _climb_key(index: int) -> bool:
	var at: Vector2 = stage.level_keys[index].position
	var top := Rect2()
	for deck in stage.DEFINITION.raised_platforms:
		if absf(deck.position.y - at.y - 49.0) < 2.0 and deck.has_point(at + Vector2(0, 50.0)):
			top = deck
			break
	if not top.has_area():
		return false
	var first_x := top.position.x - 639.0
	var middle_x := top.position.x - 325.0
	var middle_y := 426.0 - 8.0 * stage.DEFINITION.level_number
	if not await _navigate(first_x + 75.0) or not await _land_on(first_x + 75.0, 508.0):
		return false
	if not await _navigate(first_x + 247.0) or not await _land_on(middle_x + 65.0, middle_y):
		return false
	if not await _navigate(middle_x + 255.0) or not await _land_on(top.position.x + 100.0, top.position.y):
		return false
	if not await _navigate(at.x):
		return false
	await step(6)
	return stage.collected_keys.has(index)


func _reach_checkpoint(index: int) -> bool:
	var at: Vector2 = stage.checkpoint_positions()[index]
	# Una vida parcial prueba que el sensor no cura. El encuentro posterior
	# usa la muerte del juego, el menú y Volver al farol sin editar el spawn.
	hero.health = 2
	if not await _navigate(at.x + 55.0):
		return false
	await step(8)
	if not check(stage.active_checkpoint_index == index and hero.health == 2 and hero.is_on_floor(),
		"Farol %d alcanzado físicamente sin curación" % (index + 1)):
		return false
	var keys := stage.collected_keys.duplicate()
	if not await _navigate(at.x + 103.0):
		return false
	hero.health = 1
	hero.invulnerability = 0.0
	hero.take_damage(hero.position + Vector2(10.0, 0.0))
	for i in 100:
		await step(1)
		if paused:
			break
	if not check(hero.dead and paused and main._resume_button.text == "Volver al farol", "El intento perdido abre el menú real de farol"):
		return false
	main._resume_button.pressed.emit()
	await step(12)
	_isolate_fauna()
	return check(not hero.dead and not paused and hero.position.distance_to(stage.respawn_position) < 8.0
		and stage.collected_keys == keys and stage.active_checkpoint_index == index,
		"Reintento por el menú restaura el farol %d y sus llaves" % (index + 1))


func _cross_gap(left: float, right: float, phase: int) -> bool:
	for cell: Dictionary in stage.get_meta(&"swamp_expansion_v4_cells", []):
		if absf(float(cell.left)-left)<1.0 and absf(float(cell.right)-right)<1.0:
			if cell.has("crossing"):
				return await _cross_root(cell.crossing,phase)
			return await _v4_basin(cell.basin,left,right)
	for i in stage.bridges.size():
		var bridge := stage.bridges[i]
		if absf(bridge.definition.bridge_rect.position.x - left) < 1.0:
			var station := stage.throw_targets[i]
			if not await _navigate(station.position.x):
				return false
			await step(100)
			return bridge.state == RootBridge.State.OPEN and await _navigate(right + 58.0)
	for i in stage.vine_crossings.size():
		var vine := stage.vine_crossings[i]
		if absf(vine.position.x + ForestVineCrossing.RAVINE_LEFT - left) < 1.0:
			# El único barranco de lianas de 6-2 conserva su solución normal.
			return await cross_vine_ravine(i, false, false)
	var tide := stage.get_node_or_null("MuelleBajamar") as Node2D
	if is_instance_valid(tide) and absf(tide.position.x - left) < 1.0:
		return await _cross_tide(tide)
	for child in stage.get_children():
		if child is RootSwamp and absf(child.near_bank.x - left) < 1.0:
			return await _cross_root(child, phase)
	print("Sin mecanismo para ", left, "..", right)
	return false


func _pause_while_loading(body: Node2D) -> bool:
	if _route_pause_done:
		return true
	var before := body.position
	var seconds := stage.seconds
	main._toggle_pause()
	for i in 18:
		await process_frame
	var frozen := paused and body.position.is_equal_approx(before) and is_equal_approx(stage.seconds, seconds)
	main._resume_button.pressed.emit()
	await step(2)
	_route_pause_done = check(frozen and not paused, "Pausa real congela el apoyo móvil y el reloj")
	return _route_pause_done


func _board_root(crossing: RootSwamp) -> bool:
	if not await _navigate(crossing.near_bank.x - 28.0) or not await _settle():
		return false
	for i in 450:
		if crossing.travel < 0.002:
			break
		await step(1)
	if crossing.travel > 0.02:
		return false
	hero.controls.request_tap_jump()
	for tick in 165:
		_guide(crossing.raft.position.x, 0.95)
		await step(1)
		if crossing.raft.carries(hero):
			hero.controls.clear_virtual()
			return true
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false


func _cross_root(crossing: RootSwamp, phase: int) -> bool:
	if not await _board_root(crossing):
		print("No pudo embarcar ", crossing.name, " pie=", hero.position, " balsa=", crossing.raft.position)
		return false
	var moving := false
	var fast: bool = phase == 3 and crossing.has_sluice and (crossing == stage.get_meta(&"swamp_course_gate", null) or String(crossing.raft.definition.platform_id).begins_with("pantano_v4_"))
	var passed_branch := false
	if fast and _alternate:
		return await _cross_remanso(crossing)
	if fast:
		# Pesar la boya central sin marcha; la compuerta se acciona con el
		# botón habitual y el cuerpo de Diego apoyado en el tronco.
		for tick in 220:
			hero.controls.set_virtual_action(&"crouch", true)
			var dx := crossing.raft.position.x - hero.position.x
			hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.075) / 25.0, -0.75, 0.75))
			await step(1)
			if crossing.diverted:
				break
		if not check(crossing.diverted and crossing.raft.carries(hero) and is_instance_valid(crossing.branch_body), "6-3 acciona el contrapeso físico desde la misma balsa con rama baja real"):
			return false
	for tick in 2200:
		var relative := crossing.raft.definition.width * 0.23
		if fast:
			hero.controls.set_virtual_action(&"crouch", crossing.travel > 0.22 and crossing.travel < 0.78)
			passed_branch = passed_branch or (crossing.travel > 0.43 and crossing.travel < 0.64 and hero.crouching and crossing.raft.carries(hero))
		var offset := hero.position.x - crossing.raft.position.x
		hero.controls.set_virtual_axis(clampf((relative - offset - hero.velocity.x * 0.075) / 33.0, -0.85, 0.85))
		await step(1)
		if crossing.travel > 0.08 and crossing.travel < 0.88 and crossing.raft.carries(hero):
			moving = true
			if not await _pause_while_loading(crossing.raft):
				return false
		if crossing.travel >= 0.998:
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not moving or not crossing.raft.carries(hero) or crossing.travel < 0.995:
		print("No llegó ", crossing.name, " travel=", crossing.travel, " pie=", hero.position, " balsa=", crossing.raft.position)
		return false
	if fast and not check(passed_branch, "6-3 atraviesa la rama baja agachado en el raudal"):
		return false
	if phase == 1 and crossing.raft.definition.platform_id == &"pantano_1_key_dock":
		var landing: Rect2 = crossing.landing_root_rect
		if not check(landing.has_area() and await _land_on(crossing.position.x + landing.position.x + 26.0, crossing.position.y + landing.position.y, 24.0)
			and rides_floor(crossing.landing_root), "6-1 atraca y salta a la raíz auténtica junto a la llave"):
			return false
		await step(5)
		var reward := false
		var collection := CollectionProgress.new(main.collection_progress.path)
		for item in stage.collectibles:
			if String(item.get_meta(&"route_pickup", "")) == "amarre de raíces":
				reward = item.taken and main.collection_progress.has_item(item.persistent_id) and collection.has_item(item.persistent_id)
		return check(reward, "6-1 el premio opcional del amarre se recoge y persiste tras recargar el perfil")
	return await _land_on(crossing.far_bank.x + 42.0, 600.0)


func _cross_tide(tide: Node2D) -> bool:
	if _alternate:
		return await _cross_tide_high(tide)
	# Embarcar en pleamar y abandonar la cubierta físicamente en bajamar.
	# El rasante emergido y los amarres se rigen por la propia marea.
	var bank: Vector2 = tide.position + Vector2(-86.0, 0.0)
	if not await _navigate(bank.x):
		return false
	if bool(tide.get("low_tide")):
		hero.controls.set_virtual_action(&"crouch", true)
		await step(8)
		hero.controls.clear_virtual()
	var raft: ForestMovingPlatform = tide.get("raft")
	if not is_instance_valid(raft):
		return false
	for wait in 400:
		if float(tide.get("water_level")) < 22.0 and float(tide.get("travel")) < 0.02:
			break
		await step(1)
	if float(tide.get("water_level")) > 22.0 or not await _navigate(tide.position.x - 26.0):
		return false
	hero.controls.request_tap_jump()
	for tick in 160:
		_guide(raft.global_position.x - 20.0, 0.85)
		await step(1)
		if raft.carries(hero):
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not check(raft.carries(hero), "6-2 embarca físicamente antes de que baje la marea"):
		return false
	var aboard_when_drained := false
	for tick in 800:
		# Mantén el centro hasta que el nivel baje; no se adelanta el
		# reloj ni se modifica el estado de agua desde la prueba.
		var dx := raft.global_position.x - hero.position.x
		hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.075) / 30.0, -0.75, 0.75))
		await step(1)
		if float(tide.get("water_level")) >= 94.0 and raft.carries(hero):
			aboard_when_drained = true
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not check(aboard_when_drained, "6-2 espera el descenso real del agua sobre el tronco"):
		return false
	# Salir del extremo del tronco, situado unos px sobre el vado, y
	# confirmar apoyo real bajo el cuerpo en las raíces emergidas.
	var exit_x := raft.global_position.x + raft.definition.width * 0.5 + 65.0
	if not await _navigate(exit_x) or not await _settle():
		return false
	var on_mud := false
	for floor: StaticBody2D in tide.get("_mud_bodies"):
		on_mud = on_mud or rides_floor(floor)
	if not check(on_mud and not raft.carries(hero), "6-2 desembarca en una raíz descubierta con apoyo físico"):
		return false
	var mud_end: float = tide.position.x + float(tide.get("width")) - 138.0
	if not await _navigate(mud_end) or not hero.is_on_floor():
		return false
	return await _land_on(tide.position.x + float(tide.get("width")) + 55.0, 600.0)


func _cross_tide_high(tide: Node2D) -> bool:
	# Ruta alternativa de pleamar: la misma llave y meta pueden alcanzarse
	# aunque el jugador no utilice el vado. Sin congelar el reloj de marea.
	if not await _navigate(tide.position.x - 26.0):
		return false
	var decks: Array = tide.get_script().get_script_constant_map().HIGH
	for deck: Rect2 in decks:
		var landing: Vector2 = tide.position + Vector2(deck.get_center().x, deck.position.y)
		if not await _land_on(landing.x, landing.y, 36.0, true):
			return false
		var collider := PhysicsRayQueryParameters2D.create(hero.global_position - Vector2(0, 3.0), hero.global_position + Vector2(0, 6.0), 1)
		var hit: Dictionary = stage.get_world_2d().direct_space_state.intersect_ray(collider)
		if not check(not hit.is_empty() and rides_floor(hit.collider), "6-2 alternativa pisa una raíz alta física a y%d" % int(landing.y)):
			return false
	var picked := 0
	for item in stage.collectibles:
		if String(item.get_meta(&"route_pickup", "")) == "raíces de la pleamar" and item.taken and main.collection_progress.has_item(item.persistent_id):
			picked += 1
	return check(picked >= 1, "6-2 recoge un premio histórico en la alternativa de raíces altas") \
		and await _land_on(tide.position.x + float(tide.get("width")) + 48.0, 600.0, 34.0, true)


func _cross_remanso(crossing: RootSwamp) -> bool:
	if not check(not crossing.diverted and is_instance_valid(crossing.resting_root), "6-3 alternativa mantiene la compuerta del remanso y su descanso físico"):
		return false
	var rect := crossing.resting_root_rect
	var landing := crossing.position + Vector2(rect.get_center().x, rect.position.y)
	# La balsa llega al apoyo de descanso con peso moderado; lo dejamos
	# como plataforma física, no se mueve el personaje a la raíz.
	for tick in 650:
		var relative := crossing.raft.definition.width * 0.22
		var dx := crossing.raft.position.x + relative - hero.position.x
		hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.075) / 33.0, -0.85, 0.85))
		await step(1)
		if crossing.raft.position.x > landing.x - 112.0 and crossing.raft.carries(hero):
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not check(await _land_on(landing.x, landing.y, 28.0) and rides_floor(crossing.resting_root), "6-3 desembarca de verdad en la raíz de descanso"):
		return false
	await step(35)
	var reward := false
	for item in stage.collectibles:
		if String(item.get_meta(&"route_pickup", "")) == "descanso del remanso":
			reward = item.taken and main.collection_progress.has_item(item.persistent_id)
	if not check(reward, "6-3 el premio opcional del remanso se recoge y conserva físicamente"):
		return false
	if not check(rides_floor(crossing.resting_root) and not hero.dead and not crossing.diverted, "6-3 puede descansar sobre la raíz sin cambiar la ruta"):
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 450:
		await step(1)
		if absf(crossing.raft.position.x - landing.x) < 11.0:
			break
	hero.controls.clear_virtual()
	if not check(absf(crossing.raft.position.x - landing.x) < 15.0, "6-3 recupera la balsa desde la raíz con el mismo gesto"):
		return false
	for tick in 180:
		_guide(crossing.raft.position.x + crossing.raft.definition.width * 0.39)
		await step(1)
		if crossing.raft.carries(hero):
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not check(crossing.raft.carries(hero), "6-3 regresa a la misma cubierta desde la raíz"):
		return false
	var high_pass := false
	for tick in 1500:
		var relative := crossing.raft.definition.width * 0.23
		var dx := crossing.raft.position.x + relative - hero.position.x
		hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.075) / 33.0, -0.85, 0.85))
		await step(1)
		if crossing.travel > 0.44 and crossing.travel < 0.60 and crossing.raft.carries(hero):
			high_pass = high_pass or (not hero.crouching and not crossing.active_diverted and hero.position.y < crossing.position.y + crossing.low_branch.position.y)
		if crossing.travel >= 0.998 or hero.dead:
			break
	hero.controls.clear_virtual()
	return check(high_pass and crossing.travel >= 0.998 and crossing.raft.carries(hero), "6-3 ruta del remanso supera la rama de pie y reúne los cauces") 		and await _land_on(crossing.far_bank.x + 42.0, 600.0)


func _gate_input_mode() -> String:
	return "virtual"


# V4: mismo conductor para la nueva aventura final, sin posicionar al héroe
# ni a los mecanismos, con contacto físico y saltos reales.
func _v4_tap() -> void:
	hero.controls.request_tap_jump()


func _v4_target(body:Node2D) -> Vector2:
	if body is ForestMovingPlatform:
		return body.position
	if body.has_method("surface_y"):
		return Vector2(body.global_position.x,float(body.call("surface_y")))
	var fixture:=body.get_child(0) as CollisionShape2D
	return body.global_position-Vector2(0,(fixture.shape as RectangleShape2D).size.y*0.5)


func _v4_jump_to(body:Node2D, fallback:=Vector2.ZERO, strict:=true) -> bool:
	if not await _settle(): return false
	var rate:=Engine.physics_ticks_per_second
	for attempt in 4:
		var target:=_v4_target(body) if is_instance_valid(body) else fallback
		if is_instance_valid(body) and rides_floor(body):return true
		if body==null and hero.is_on_floor() and absf(hero.position.y-target.y)<7 and absf(hero.position.x-target.x)<40:return true
		var origin:=hero.position
		var air:=false
		var doubled:=false
		_v4_tap()
		for tick in rate*3:
			target=_v4_target(body) if is_instance_valid(body) else fallback
			_guide(target.x)
			await step(1)
			if hero.dead: return false
			air=air or not hero.is_on_floor()
			if air and hero.is_on_floor() and tick>3:break
			if air and not doubled and hero.velocity.y>-38 and hero.jumps_used<2 \
					and (absf(target.x-hero.position.x)>82 or hero.position.y>target.y+6.0):
				_v4_tap();doubled=true
		_guide(hero.position.x,0.0)
		if body==null and hero.is_on_floor() and absf(hero.position.y-target.y)<7 and absf(hero.position.x-target.x)<54:return true
		if is_instance_valid(body) and rides_floor(body): return true
		# Una repisa opcional entre dos rodillos es otra solución física;
		# no forzar descenso al objetivo anterior si ya ganó la altura.
		if not strict and hero.is_on_floor() and absf(hero.position.x-target.x)<105 and hero.position.x>=origin.x+70:
			return true
		if hero.dead or not hero.is_on_floor(): break
	print("V4 salto fallido ",body," pie=",hero.position," destino=",_v4_target(body) if is_instance_valid(body) else fallback)
	return false


func _v4_basin(basin:Node2D,left:float,right:float) -> bool:
	var rate:=Engine.physics_ticks_per_second
	if not await _navigate(left-38) or not await _settle():return false
	var begin:=stage.seconds
	if not basin.ferries.is_empty():
		for i in basin.ferries.size():
			var raft:ForestMovingPlatform=basin.ferries[i]
			var ready:=false
			for tick in rate*16:
				if absf(raft.position.x-raft.definition.start_position.x)<48.0:
					ready=true;break
				await step(1)
			if not ready or not await _v4_jump_to(raft):return false
			var board:=raft.position.x
			var lost_ticks:=0
			for tick in rate*12:
				_guide(raft.position.x,.42) if lost_ticks>0 else _guide(hero.position.x,0.0)
				await step(1)
				if raft.carries(hero):
					lost_ticks=0
				else:
					lost_ticks+=1
					_guide(raft.position.x,0.42)
				if hero.dead or lost_ticks>roundi(rate*.25):
					print("V4 raíz de corriente sin apoyo ",raft.definition.platform_id," pie=",hero.position," balsa=",raft.position," piso=",hero.is_on_floor());return false
				if absf(raft.position.x-raft.definition.end_position.x)<36.0:break
			if not check(raft.position.x-board>120.0 and raft.carries(hero),"V4 traslado físico %s"%raft.definition.platform_id):return false
			if i<basin.relays.size():
				if not await _v4_jump_to(basin.relays[i]):return false
			else:
				if not await _v4_jump_to(null,Vector2(right+44,600)):return false
	else:
		var contacts:=0
		for body:Node2D in basin.sequence:
			# La raíz especial del premio no debe obligar a retroceder.
			if _v4_target(body).x<hero.position.x-50:continue
			if not await _v4_jump_to(body,Vector2.ZERO,false):return false
			if rides_floor(body):
				contacts+=1
				if body.has_method("surface_y") and contacts==1:
					if not await _pause_while_loading(body):return false
				# Se queda únicamente lo necesario para leer el apoyo: el
				# giro o descenso será la propia respuesta de la plataforma.
				if body.has_method("surface_y"):
					for tick in maxi(2,roundi(rate*.12)):
						_guide(body.global_position.x,.45)
						await step(1)
						if hero.dead:return false
		if not check(contacts>=maxi(2,basin.sequence.size()/2),"V4 pies sobre %d apoyos de %s"%[contacts,basin.name]):return false
		if not await _v4_jump_to(null,Vector2(right+44,600)):return false
	print("V4 CAUCE %s %.2fs %s"%[basin.name,stage.seconds-begin,hero.position])
	return hero.is_on_floor() and hero.position.x>=right and absf(hero.position.y-600)<8


func _rope_intercept(current: ForestSwingingVine, following: ForestSwingingVine) -> bool:
	# El farol V4 ya no reinicia la fase de la liana histórica antes
	# del barranco de 6-2. No solicitar salto mientras el agarre aún
	# tiene su bloqueo de 0,19 s: el buffer lo retrasaría y la predicción
	# de ese instante dejaría de corresponder a la suelta real.
	if hero._vine_jump_lock>0.0 or hero._vine_attach_offset.length()>4.0:
		return false
	return super._rope_intercept(current,following)

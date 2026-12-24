extends "res://tools/tests/test_coral_level_01.gd"
## Recorrido con controles físicos y combate aislado; no manipula la posición de Diego.

const ADVENTURES: Array[PackedScene] = [
	preload("res://game/boot/campaign/world_08/level_01.tscn"),
	preload("res://game/boot/campaign/world_08/level_02.tscn"),
	preload("res://game/boot/campaign/world_08/level_03.tscn"),
]


func step(count: int) -> void:
	# El mando de prueba cambia a la frecuencia de física en ambas pasadas.
	# No duplicar pulsos ni esperas con el reloj de dibujo a 30 FPS.
	for tick in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var only_level: int = int(OS.get_environment("SUPER_DIEGO_TEST_LEVEL_08"))
	var save := "user://world08-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(save + ".json")
	for previous in range(1, 8):
		progress.record_completion("world_%02d_boss" % previous, {})
	for i in ADVENTURES.size():
		if only_level > 0 and i + 1 != only_level:
			continue
		main = ADVENTURES[i].instantiate()
		main.collection_progress = CollectionProgress.new(save + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = progress
		stage = main.stage
		hero = main.player
		var d := stage.DEFINITION
		hero.invulnerability = 0.0
		hero.health = 2
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(10)
		check(stage is CampaignStage, "Escena de campaña y terreno temático reales")
		check(d.world_id == "world_08" and d.key_definition.theme_id == &"obsidiana", "Llaves de obsidiana")
		check(stage.level_keys.size() == 3 and not stage.exit_door.is_open, "Puerta cerrada antes de las tres llaves")
		check(stage.checkpoint_positions().size() == 2 and d.crystal_positions.size() == 3, "Dos faroles y tres cristales opcionales")
		var secret := (stage as CampaignStage).campaign_secret
		if not check(await _run_route(d) and LevelProgress.new(save + ".json").is_completed(d.level_id)
				and not secret.solved and hero.health == 2,
				"Ruta 8-%d terminada y persistida" % d.level_number):
			_finish()
			return
		print("VOLCÁN 8-%d: %.1f segundos simulados, sin combate ni reposiciones." % [d.level_number, stage.seconds])
		main.queue_free()
		paused = false
		await step(4)
		var reloaded := CollectionProgress.new(save + ".collection")
		check(reloaded.count("leaf", d.level_id) > 0, "Colección de la fase persiste al recargar")
		await _verify_lamp_recovery(ADVENTURES[i], progress, save)
	if only_level == 0:
		var boss_path := ForestAdventureCatalog.scene_for("world_08_boss", LevelProgress.new(save + ".json"))
		if check(not boss_path.is_empty(), "Calderón abre tras las tres victorias reales recargadas"):
			var boss: Node = load(boss_path).instantiate()
			root.add_child(boss)
			await step(3)
			check(is_instance_valid(boss.stage), "La arena final de Calderón carga")
			boss.queue_free()
			await step(3)
	for suffix in [".json", ".json.bak", ".json.tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(save + suffix)
	print("VOLCÁN: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)


func _run_route(d: ForestLevelDefinition) -> bool:
	if d.level_number == 1:
		var training: Node2D = stage.get_node("PuenteDeEnsayo")
		var shelves: Array = training.get("fixed_decks")
		var bridge: Node2D = training.get("bridges")[0]
		var deck: AnimatableBody2D = bridge.get("deck_body")
		if not await _move_to(shelves[0].position.x + 45.0):
			return false
		var board: Vector2 = bridge.call("surface_point", -48.0)
		if not check(await _jump_landing(board, deck), "Puente de ensayo desde el comienzo de 8-1"):
			return false
		if not await _advance_on_bridge(deck, bridge.position.x + 105.0):
			return false
		var exit: Rect2 = shelves[1]
		if not await _jump_landing(Vector2(exit.get_center().x, exit.position.y)):
			return false
	var crossings_seen := 0
	var keys_seen := 0
	var extension:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var old_width:float=float(extension.get("start",d.width))
	for i in d.region_starts.size():
		var start: float = d.region_starts[i].x
		if start>=old_width-0.01:
			break
		var end: float = minf(old_width,d.region_starts[i + 1].x if i + 1 < d.region_starts.size() else d.width)
		if i in [4,8,12]:
			var expected:=-1
			for c in stage.checkpoint_positions().size():
				if stage.checkpoint_positions()[c].x<=start+187:expected=c
			if not check(await _move_to(start+187) and stage.active_checkpoint_index==expected and hero.health==2,
					"Claro histórico %d, farol real si corresponde"%(i/4)):
				return false
		var crossings: Array = stage.get_meta(&"obsidian_pressure_crossings", []).duplicate()
		crossings.sort_custom(func(a: ObsidianVolcano, b: ObsidianVolcano): return a.left_bank < b.left_bank)
		for crossing in crossings:
			if crossing.left_bank < start or crossing.right_bank >= end:
				continue
			var alternative := OS.get_environment("SUPER_DIEGO_VOLCAN_ROUTE") == "alt"
			if crossing.has_method("alternate_nozzles") and not (crossing.call("alternate_nozzles") as Array).is_empty():
				if not check(await _cross_exhalation(crossing, alternative),
						"8-3: dos respiraderos alternos, %s" % ("enlace sin pausa intermedia" if alternative else "resguardo de escoria")):
					return false
			elif crossing.has_method("quiet_lava_vent"):
				if not check(await _cross_rhythm(crossing, alternative),
						"Sustitución 8-%d %.0f → %.0f con entradas normales%s" % [
							d.level_number, crossing.left_bank, crossing.right_bank, " (alternativa)" if alternative else ""]):
					return false
			else:
				var route_mode := 2 if d.level_number > 1 and crossings_seen % 2 == 0 else 1
				var finale_bridge: bool = is_instance_valid(crossing.get("bridge_route"))
				var pass_description := "Cruce principal: %.0f → %.0f; circuito %d" % [crossing.left_bank, crossing.right_bank, route_mode]
				if finale_bridge:
					pass_description = "Puente principal %.0f → %.0f" % [crossing.left_bank, crossing.right_bank]
				if not check(await _cross_pressure(crossing, route_mode), pass_description):
					return false
			crossings_seen += 1
		# La losa cerrada mantiene el paso recto; agacharse para entrar es optativo.
		var secret: CampaignSecret = (stage as CampaignStage).campaign_secret
		if is_instance_valid(secret) and secret.lower and secret.position.x >= start and secret.position.x < end:
			var edge: float = secret.position.x
			if not check(await _move_to(edge + 218) and hero.is_on_floor()
					and absf(hero.position.y - 600.0) < 4.0 and not secret.solved,
					"Paso continuo sobre la losa del secreto sin activarlo"):
				return false
		for slot in d.key_positions.size():
			var key := d.key_positions[slot]
			if key.x <= start or key.x >= end:
				continue
			# Una llave a ras del suelo puede recogerse ya al pasar.
			if not stage.collected_keys.has(slot):
				if key.y < 500:
					if not await _reach_high_key(d, start, key):
						return false
				elif not await _move_to(key.x):
					return false
			keys_seen += 1
			if not check(stage.collected_keys.has(slot) and stage.collected_keys.size() == keys_seen, "Llave %d recogida" % keys_seen):
				return false
			if not check(not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), "Puerta cerrada hasta tres inserciones"):
				return false
	if not check(crossings_seen == [4,6,7][d.level_number-1] and hero.health==2,
			"Todos los cruces históricos superados sin daño"):
		return false
	if not extension.is_empty():
		if not await _move_to(old_width+50):
			return false
		var added_start:=stage.seconds
		for chapter:Dictionary in extension.chapters:
			if not check(await _cross_expansion_chapter(chapter),"Capítulo V4 "+str(chapter.name)):
				return false
		var added:=stage.seconds-added_start
		print("VOLCAN V4 ",d.level_number," tiempo activo=%.2f"%added," salud=",hero.health)
		if not check(added>=105.0 and added<=135.0,"Ampliación +105–135s simulados"):
			return false
	return await _move_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed


func _cross_expansion_chapter(chapter:Dictionary)->bool:
	var crossing:Node2D=chapter.crossing
	var gaps:Array=chapter.small_gaps
	var first:Vector2=gaps[0]
	var start_y:float=stage.DEFINITION.ground_sections.filter(func(r:Rect2):return r.position.x==first.y)[0].position.y
	if not await _move_to(first.x-26) or not await _jump_landing(Vector2(first.y+57,start_y)):
		return false
	if start_y>600:
		if not await _move_to(crossing.left_bank-316) or not await _jump_landing(Vector2(crossing.left_bank-220,600)):
			return false
	if not await _move_to(crossing.left_bank-32):
		return false
	var profile:StringName=crossing.profile
	var decks:Array[Rect2]=crossing.decks
	if profile==&"carrier" and is_instance_valid(crossing.carriage):
		var body:ForestMovingPlatform=crossing.carriage
		if not await _jump_landing(body.position,body):
			return false
		for i in 300:
			hero.controls.set_virtual_axis(0)
			await physics_frame
			if hero.dead or hero.health<2:return false
			if body.position.distance_to(body.definition.end_position)<18:break
		if not await _jump_landing(Vector2(crossing.right_bank+75,600)):
			return false
	elif profile in [&"balance",&"break"]:
		if not await _jump_landing(Vector2(decks[0].get_center().x,decks[0].position.y)):
			return false
		var bridge:Node2D=crossing.bridge_route
		var body:AnimatableBody2D=bridge.deck_body
		if not await _jump_landing(bridge.surface_point(-76),body):
			return false
		if not await _advance_on_bridge(body,bridge.position.x+43):
			return false
		if not await _jump_landing(Vector2(decks[-1].get_center().x,decks[-1].position.y)):
			return false
		if not await _jump_landing(Vector2(crossing.right_bank+55,600)):
			return false
	else:
		var usable:Array[Rect2]=[]
		for deck in decks:
			if profile==&"tide" and deck.position.y>650:continue
			usable.append(deck)
		for deck in usable:
			if not await _jump_landing(Vector2(deck.get_center().x,deck.position.y)):
				return false
			if deck==usable[0] and profile in [&"steam",&"linked"] and not crossing.pistons.is_empty():
				var piston:AnimatableBody2D=crossing.pistons[0]
				var initial_y:=piston.position.y
				if not await _jump_landing(piston.position,piston):return false
				for tick in 80:
					await physics_frame
					if hero.dead or hero.health<2:return false
					if piston.position.y<initial_y-90:break
				if not check(piston.position.y<initial_y-85 and hero.is_on_floor(),"Prensa V4 por peso transporta en contacto"):return false
		if not await _jump_landing(Vector2(crossing.right_bank+55,600)):
			return false
	for tail:Vector2 in gaps.slice(1):
		if not await _move_to(tail.x-26) or not await _jump_landing(Vector2(tail.y+60,600)):
			return false
	var end:Vector2=chapter.end
	return await _move_to(minf(end.x-80,stage.DEFINITION.goal.x-235))


func _cross_pressure(crossing: ObsidianVolcano, route_mode: int) -> bool:
	var bridge_route := crossing.get("bridge_route") as Node2D
	if is_instance_valid(bridge_route):
		return await _cross_bridge_finale(crossing, bridge_route)
	var valve: Vector2 = crossing.call("valve_position", route_mode)
	if not await _move_to(valve.x):
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	await step(59)
	hero.controls.clear_virtual()
	await step(2)
	if int(crossing.get("mode")) != route_mode or not bool(crossing.call("settled")):
		return false
	if not await _move_to(crossing.left_bank - 23.0):
		return false
	var decks: Array[Rect2] = crossing.call("supports_for", route_mode)
	for deck in decks:
		var index := decks.find(deck)
		var steam: Array[int] = crossing.call("steam_indices")
		if route_mode == 2 and index in steam:
			if not await _lift_steam(crossing, index, deck):
				return false
			continue
		if not await jump_to(deck.get_center().x, deck.position.y):
			print("fallo apoyo ", deck, " real ", hero.position)
			return false
	return await _jump_landing(Vector2(crossing.right_bank + 70, 600)) and hero.health == 2


func _cross_rhythm(crossing: ObsidianVolcano, alternative: bool) -> bool:
	var left := crossing.left_bank
	var right := crossing.right_bank
	var high: Array[Rect2] = crossing.call("supports_for", 2)
	var low: Array[Rect2] = crossing.call("supports_for", 1)
	if not await _move_to(left - 38.0):
		return false
	var stage_health := hero.health
	match stage.DEFINITION.level_number:
		1:
			if alternative:
				if not await _over_ridge(high):
					return false
			else:
				if not await _move_to(left + 352.0):
					return false
				if not check(hero.is_on_floor() and absf(hero.position.y - low[1].position.y) < 4.0,
						"8-1: caída voluntaria a la repisa, sin válvula ni daño"):
					return false
				if not await _move_to(low[2].end.x - 26.0):
					return false
		2:
			var approach := low[0].end.x - (12.0 if alternative else 29.0)
			if not await _move_to(approach):
				return false
			if alternative:
				# Un salto alto de más toma el balcón: para seguir por el
				# paso bajo se cruza sobre la bandeja con un solo salto.
				if not await _jump_landing(Vector2(low[1].position.x + 28.0, low[1].position.y), null, false):
					return false
				if not check(is_zero_approx(float(crossing.get("ride"))), "8-2: itinerario bajo sin pisar ni esperar la prensa"):
					return false
				if not await _move_to(low[1].end.x - 26.0):
					return false
			else:
				var tray := crossing.get("lift_body") as AnimatableBody2D
				var dock: Vector2 = crossing.get("lift_dock")
				if not await _jump_landing(dock, tray):
					return false
				for tick in 95:
					await physics_frame
					if _floor_is(tray) and hero.position.y <= high[0].position.y + 3.0:
						break
				if not check(_floor_is(tray) and hero.position.y <= high[0].position.y + 3.0,
						"8-2: la prensa parte de abajo y asciende con los pies en contacto"):
					return false
				if not await _jump_landing(Vector2(high[1].position.x + 46.0, high[1].position.y)):
					return false
				if not await _move_to(high[1].end.x - 33.0):
					return false
		3:
			if alternative:
				if not await _move_to(left + 179.0):
					return false
				var crossed := false
				hero.controls.set_virtual_action(&"crouch", true)
				hero.controls.set_virtual_axis(1.0)
				for tick in 285:
					await physics_frame
					if hero.position.x > high[1].end.x + 27.0:
						crossed = hero.crouching and hero.is_on_floor() and absf(hero.position.y - low[1].position.y) < 4.0
						break
				hero.controls.clear_virtual()
				await step(6)
				if not check(crossed and not hero.crouching, "8-3: paso agachado y recuperación de postura al salir"):
					return false
				if not await _move_to(low[2].end.x - 23.0):
					return false
			else:
				if not await _over_ridge(high):
					return false
	return await _jump_landing(Vector2(right + 58.0, 600.0)) and hero.health == stage_health


func _over_ridge(decks: Array[Rect2]) -> bool:
	for deck: Rect2 in decks:
		if not await _jump_landing(Vector2(deck.position.x + minf(deck.size.x * 0.53, 56.0), deck.position.y)):
			return false
		if not await _move_to(deck.end.x - 31.0):
			return false
	return true


func _cross_exhalation(crossing: ObsidianVolcano, linked: bool, reverse := false,
		test_refuge := false, without_initial_wait := false) -> bool:
	var start_x := crossing.right_bank + 32.0 if reverse else crossing.left_bank - 32.0
	var end_x := crossing.left_bank - 58.0 if reverse else crossing.right_bank + 58.0
	var side := -1.0 if reverse else 1.0
	var field: Node2D = stage.volcano_lava
	var pool := _pool_for(crossing)
	if pool.is_empty() or not await _move_to(start_x):
		return false
	var decks: Array[Rect2] = crossing.call("supports_for", 1)
	if reverse:
		decks = decks.duplicate()
		decks.reverse()
	var touches_first := await _jump_landing(Vector2(decks[0].get_center().x, decks[0].position.y))
	var into_channel := _takeoff_position(decks[0], side)
	if not touches_first or not await _move_to(into_channel):
		return false
	var first := 1 if reverse else 0
	var last := 1 - first
	var ready := false
	for ticks in (1 if without_initial_wait else 380):
		var arriving := _jet_window_clear(pool, first, 0.0, 0.95)
		var onward := _jet_window_clear(pool, last, 0.88, 2.45)
		if arriving and (onward or not linked):
			ready = true
			break
		await step(1)
	if not ready:
		print("No se encontró la ventana de embarque a ", pool.clock, " s (sin espera: ", without_initial_wait, ").")
		return false
	var connected_at: float = stage.seconds
	var center := decks[1].get_center().x
	if test_refuge:
		# La sonda del bono aterriza antes de la brasa; no la toma por
		# casualidad durante el primer arco.
		center = decks[1].end.x - 35.0 if reverse else decks[1].position.x + 35.0
	if not await _jump_landing(Vector2(center, decks[1].position.y)):
		return false
	if test_refuge:
		var safety := true
		var cycles_seen: Array[float] = []
		var hearts: int = hero.health
		for i in 400:
			await physics_frame
			var ball: Vector2 = field.ball_at(pool, pool.clock)
			if ball.is_finite() and ball.y < float(field.surface(pool)) - 82.0 and not cycles_seen.has(ball.x):
				cycles_seen.append(ball.x)
				await _observe_live_exhalation(ball.x, crossing.left_bank)
			if not hero.is_on_floor() or hero.health != hearts:
				safety = false
				break
		if not check(safety and cycles_seen.size() == 2,
				"8-3: el refugio central recibe un ciclo completo sin daño y se ven las dos bocas"):
			return false
		if not await _exercise_refuge(crossing):
			return false
	if not await _move_to(_takeoff_position(decks[1], side)):
		return false
	if not linked:
		var openings := false
		for ticks in 380:
			if _jet_window_clear(pool, last, 0.0, 0.95):
				openings = true
				break
			await step(1)
		if not openings:
			return false
	if not await _jump_landing(Vector2(decks[2].get_center().x, decks[2].position.y)):
		return false
	if linked and not check(stage.seconds - connected_at < 2.57,
			"8-3: se enlazan ambas bocas sin esperar otro ciclo en el refugio"):
		return false
	if not await _move_to(_takeoff_position(decks[2], side)):
		return false
	return await _jump_landing(Vector2(end_x, 600.0)) and hero.health == 2


func _exercise_refuge(_crossing: ObsidianVolcano) -> bool:
	return true


func _observe_live_exhalation(_nozzle_x: float, _left_x: float) -> void:
	await process_frame


func _pool_for(crossing: ObsidianVolcano) -> Dictionary:
	for pool: Dictionary in stage.volcano_lava.pools:
		if pool.cross == crossing:
			return pool
	return {}


func _takeoff_position(deck: Rect2, direction: float) -> float:
	return deck.end.x - 31.0 if direction > 0 else deck.position.x + 31.0


func _jet_window_clear(pool: Dictionary, index: int, from: float, until: float) -> bool:
	# Sonda de ritmo, no control del juego: no modifica el reloj y nunca
	# coloca a Diego ni hace que el chorro se abra.
	var nozzle: Vector2 = pool.schedule[index]
	var burst_length: float = 2.0 * float(pool.velocity) / 1700.0
	var begin: float = pool.clock + from
	var ends: float = pool.clock + until
	for roundtrip in [0.0, float(pool.cycle)]:
		var shot_begin: float = nozzle.y + float(roundtrip)
		var shot_end := shot_begin + burst_length
		if minf(ends, shot_end) > maxf(begin, shot_begin):
			return false
	return true


func _lift_steam(crossing: ObsidianVolcano, index: int, upper: Rect2) -> bool:
	var dock: Vector2 = crossing.call("steam_dock", index)
	var coils: Array = crossing.get("_drive_pistons")
	var coil: AnimatableBody2D = coils[index]
	hero.controls.set_virtual_action(&"jump", false)
	await step(2)
	hero.controls.set_virtual_action(&"jump", true)
	var attached := false
	for frame in 125:
		var diff := dock.x - hero.position.x
		hero.controls.set_virtual_axis(signf(diff) if absf(diff) > 6.0 else 0.0)
		await step(1)
		if hero.is_on_floor():
			for contact in hero.get_slide_collision_count():
				if hero.get_slide_collision(contact).get_collider() == coil:
					attached = true
					break
		if attached and hero.is_on_floor() and absf(hero.position.y - upper.position.y) < 3.5:
			hero.controls.clear_virtual()
			return check(absf(dock.y - hero.position.y) > 53.0, "La chimenea eleva a Diego en contacto real")
	hero.controls.clear_virtual()
	print("La chimenea no elevó a Diego: ", hero.position, " cubierta ", coil.position)
	return false


func _reach_high_key(d: ForestLevelDefinition, start: float, key: Vector2) -> bool:
	var steps: Array[Rect2] = []
	for shelf in d.raised_platforms:
		if shelf.position.x > start and shelf.end.x < start + 1800:
			steps.append(shelf)
	if steps.size() != 3 or not await _move_to(start + 718):
		return false
	for shelf in steps:
		if not check(await jump_to(shelf.position.x + 82, shelf.position.y), "Repisas a la llave: y %.0f" % shelf.position.y):
			return false
	return await _move_to(key.x) and await _move_to(steps[-1].end.x + 95)


func _cross_bridge_finale(crossing: ObsidianVolcano, route: Node2D) -> bool:
	var phase := int(route.get("phase"))
	if phase == 3:
		var valve: Vector2 = crossing.call("valve_position", 1)
		if not await _move_to(valve.x):
			return false
		hero.controls.set_virtual_action(&"crouch", true)
		await step(59)
		hero.controls.clear_virtual()
		if int(crossing.get("mode")) != 1 or not bool(crossing.call("settled")):
			return false
	if not await _move_to(crossing.left_bank - 27.0):
		return false
	var shelves: Array = route.get("fixed_decks")
	var bridges: Array = route.get("bridges")
	var first_shelf: Rect2 = shelves[0]
	if not await _jump_landing(Vector2(first_shelf.get_center().x, first_shelf.position.y)):
		return false
	for index in bridges.size():
		var bridge: Node2D = bridges[index]
		var deck: AnimatableBody2D = bridge.get("deck_body")
		var board: Vector2 = bridge.call("surface_point", -48.0)
		if not check(await _jump_landing(board, deck), "Contacto físico con puente %d, 8-%d" % [index + 1, phase]):
			return false
		# Caminar por el eje y saltar desde el lado de salida antes de la pendiente.
		if not await _advance_on_bridge(deck, bridge.position.x + (70.0 if phase == 2 else 105.0)):
			return false
		if phase == 2:
			var piston: AnimatableBody2D = route.get("piston")
			var dock: Vector2 = route.get("piston_dock")
			var lifted_y := dock.y - float(route.get("piston_travel"))
			if not await _jump_landing(dock, piston):
				return false
			for tick in 255:
				await physics_frame
				if _floor_is(piston) and hero.position.y <= lifted_y + 7.0:
					break
			if not check(_floor_is(piston) and hero.position.y <= lifted_y + 7.0, "Pistón cíclico eleva a Diego en contacto real"):
				return false
		var shelf: Rect2 = shelves[index + 1]
		if not await _jump_landing(Vector2(shelf.get_center().x, shelf.position.y)):
			return false
	if shelves.size() > bridges.size() + 1:
		var last: Rect2 = shelves.back()
		if not await _jump_landing(Vector2(last.get_center().x, last.position.y)):
			return false
	return await _jump_landing(Vector2(crossing.right_bank + 70.0, 600.0)) and hero.health == 2


func _floor_is(body: Node2D) -> bool:
	if not hero.is_on_floor():
		return false
	for index in hero.get_slide_collision_count():
		if hero.get_slide_collision(index).get_collider() == body:
			return true
	return false


func _advance_on_bridge(deck: AnimatableBody2D, x: float) -> bool:
	for tick in 80:
		if hero.position.x >= x - 5.0 and _floor_is(deck):
			return true
		hero.controls.set_virtual_axis(1.0)
		await physics_frame
	hero.controls.clear_virtual()
	print("No se alcanzó el punto de salto sobre puente: ", hero.position, " destino ", x)
	return false


func _jump_landing(at: Vector2, deck: AnimatableBody2D = null, allow_double := true) -> bool:
	hero.controls.set_virtual_action(&"jump", false)
	await physics_frame
	hero.controls.set_virtual_action(&"jump", true)
	var health_at_takeoff := hero.health
	for i in 108:
		var diff := at.x - hero.position.x
		hero.controls.set_virtual_axis(clampf(diff / 37.0, -1.0, 1.0))
		await physics_frame
		if hero.dead or hero.health < health_at_takeoff:
			break
		if allow_double and i == 30 and absf(diff) > 85.0 and not hero.is_on_floor():
			hero.controls.set_virtual_action(&"jump", false)
			await physics_frame
			hero.controls.set_virtual_action(&"jump", true)
		if i > 5 and hero.is_on_floor() and absf(hero.position.x - at.x) < 70.0 and (
				_floor_is(deck) if deck != null else absf(hero.position.y - at.y) < 5.0):
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	print("Fallo de aterrizaje ", at, " · posición ", hero.position, " · salud ", hero.health)
	return false


func _verify_lamp_recovery(scene: PackedScene, progress: LevelProgress, save: String) -> void:
	main = scene.instantiate()
	main.collection_progress = CollectionProgress.new(save + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = progress
	stage = main.stage
	hero = main.player
	await step(3)
	for i in stage.checkpoint_positions().size():
		var lamp: Vector2 = stage.checkpoint_positions()[i]
		hero.respawn(lamp - Vector2(90.0, 0), 2)
		await step(4)
		if check(await _move_to(lamp.x + 82.0, 160) and stage.active_checkpoint_index == i and hero.health == 2,
				"Farol %d alcanzado sin curación en escena recargada" % (i + 1)):
			var from_farol := stage.respawn_position
			stage.respawn_player()
			check(hero.position.distance_to(from_farol) < 1.0, "Reintento por el farol %d" % (i + 1))
	main.queue_free()
	paused = false
	await step(4)

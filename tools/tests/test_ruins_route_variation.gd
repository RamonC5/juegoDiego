extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Sonda focal de seis sustituciones espaciales en las escenas REALES.
## Comienza una vez sobre suelo firme a la izquierda de cada maniobra;
## después cruza ambas opciones y REGRESA por colisiones y gestos reales.
## Se aísla fauna exclusivamente para medir apoyo/retorno; la campaña
## completa con `test_ruins_touch_journeys` conserva fauna y daño activos.
## RUINAS_TOUCH_MIRROR=1 intercambia los lados. RUINAS_SUITE=1|2|3 focaliza.

const ROUTE_STARTS := {
	&"vigia": 16630.0, &"patio_hundido": 32810.0,
	&"cantera_doble": 16630.0, &"contrafuerte": 38780.0,
	&"gradas_del_templo": 22950.0, &"losa_ascendente": 38810.0,
}


func _run() -> void:
	live = false
	root.size = _viewport_size()
	root.content_scale_size = root.size
	var scratch := "user://ruins-variation-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("RUINAS_SUITE"))
	var phases := [requested] if requested in [1,2,3] else [1,2,3]
	for phase in phases:
		var id := "world_03_level_%02d" % phase
		main = (load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(scratch)
		stage = main.stage
		hero = main.player
		_isolate_fauna()
		await _configure_controls()
		_observe = true
		await step(15)
		var sites: Array = stage.get_meta(&"ruins_route_variation", [])
		if not check(sites.size() == 2, id + ": dos sustituciones reales de tramos"):
			await _close_focal()
			continue
		for site: Dictionary in sites:
			if not _check_supports(site):
				continue
			# Solo se sitúa el comienzo focal en firme. Nunca se pone a
			# Diego sobre un apoyo nuevo, un rescate ni una losa móvil.
			var start: float = ROUTE_STARTS[site.id]
			hero.respawn(Vector2(start,585.0))
			await step(20)
			if not check(hero.is_on_floor() and absf(hero.position.y - 600.0) < 5.0, "%s empieza sobre suelo firme" % site.id):
				continue
			var mover := _site_transport(site)
			var clean := true
			for alternate in [false, true]:
				ruins_alternate = alternate
				var crossed := await _solve_variation(site.id, mover)
				if not check(crossed and not hero.dead, "%s ida %s por gesto real" % [site.id, "alternativa" if alternate else "principal"]):
					clean = false
					break
				if not check(await _return_site(site, mover, alternate), "%s regreso %s sin teletransporte" % [site.id, "alto" if alternate else "bajo/normal"]):
					clean = false
					break
				# Volver al punto de aproximación, no al punto exacto de spawn.
				if not check(hero.is_on_floor() and absf(hero.position.y - 600.0) < 5.0
					and hero.health == hero.maximum_health and not hero.dead,
					"%s retorno sobre apoyo real sin perder vida" % site.id):
					clean = false
					break
			if clean and site.id == &"cantera_doble":
				check(await _quarry_rescue(site, mover), "Cantera: bajar deliberadamente al refugio central y recuperar embarcando")
			if clean and site.id == &"losa_ascendente":
				check(await _lift_rescue(site, mover), "Losa: perder una recepción alta y recuperar el suelo desde la ménsula baja")
			_input_clear()
		var crystal_sites := sites.filter(func(site: Dictionary): return site.crystal_reward.is_finite())
		if check(crystal_sites.size() == 1, id + ": un cristal histórico fuera del secreto"):
			var crystal_site: Dictionary = crystal_sites[0]
			var legacy: Vector2 = crystal_site.crystal_legacy
			var persistent_id := "%s/crystal/%d/%d" % [id, int(legacy.x), int(legacy.y)]
			var crystals := stage.collectibles.filter(func(item):return item.persistent_id == persistent_id)
			check(crystals.size() == 1 and crystals[0].position == crystal_site.crystal_reward and crystals[0].taken
				and CollectionProgress.new(scratch + ".collection").has_item(persistent_id),
				id + ": cristal recogido por gestos y persistente al recargar el ID antiguo")
		check(_only_touch and _events > 0, id + ": solo contactos reales, ningún eje/acción virtual")
		await _close_focal()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("RUINAS RECORRIDOS ESPACIALES: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _side_crystal_jump() -> bool:
	if OS.get_environment("RUINAS_VARIABLE_CRYSTAL") != "1":
		return await super._side_crystal_jump()
	# El control clásico solicita altura completa por diseño. Cambiar
	# solo full_jump a false NO probaría la altura variable del botón.
	# Seleccionar la cruceta directa auténtica para esta pulsación corta.
	var classic_before: bool = main.settings.classic_touch
	var full_before: bool = main.settings.full_jump
	main.settings.classic_touch = false
	main.settings.full_jump = false
	main._apply_settings()
	main.touch.refresh()
	await process_frame
	var button: Vector2 = main.touch.control_rect(&"jump").get_center()
	var base := hero.position.y
	var apex := base
	_touch(11,button,true)
	var held := hero.controls.direct_touch_scheme and not hero.controls.full_jump and hero.controls.touch_variable_jump_held
	for tick in 6:
		await step(1)
		held = held and hero.controls.held(&"jump")
		apex = minf(apex,hero.position.y)
	_touch(11,button,false)
	var released := not hero.controls.touch_variable_jump_held and not hero.controls.held(&"jump")
	for tick in 46:
		await step(1)
		apex = minf(apex,hero.position.y)
	var landed := await _route_floor(40185.0,446.0,28.0)
	var site := _variation_site(&"contrafuerte")
	var collected := stage.collectibles.any(func(item):return item.position==site.crystal_reward and item.taken)
	main.settings.classic_touch = classic_before
	main.settings.full_jump = full_before
	main._apply_settings()
	main.touch.refresh()
	print("CRISTAL VARIABLE REAL: altura ",base-apex," px; dedo 6 ticks, recogido=",collected)
	return check(landed and collected and held and released and base-apex>50.0 and base-apex<120.0,
		"Cristal alcanzado por altura variable real: 0.10s de dedo, ápice menor que salto completo")

func _close_focal() -> void:
	_observe = false
	_input_clear()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	current_scene = null
	main.queue_free()
	await process_frame
	await physics_frame


func _check_supports(site: Dictionary) -> bool:
	var actual: Array[ForestPlatform] = []
	for child in stage.get_children():
		if child is ForestPlatform:
			actual.append(child)
	var result := true
	for category in ["raised", "solid", "ground", "rescue"]:
		for rect: Rect2 in site.get(category, []):
			var matches := actual.filter(func(tile: ForestPlatform):
				return Rect2(tile.position, tile.dimensions) == rect and tile.collision_layer == 1)
			var physical := matches.size() == 1
			if physical:
				var shape := matches[0].get_child(0) as CollisionShape2D
				physical = shape != null and not shape.disabled and shape.shape is RectangleShape2D \
					and (shape.shape as RectangleShape2D).size == rect.size \
					and shape.one_way_collision == (category in ["raised", "rescue"])
			result = check(physical, "%s %s: apoyo y colisión coinciden %s" % [site.id, category, rect]) and result
	var reward := stage.collectibles.filter(func(item):return str(item.get_meta(&"route_pickup", "")) == str(site.reward_label))
	result = check(reward.size() == 1 and reward[0].position == site.reward and not reward[0].persistent_id.is_empty(),
		"%s premio opcional real de la colección" % site.id) and result
	return result


func _site_transport(site: Dictionary) -> ForestMovingPlatform:
	for mover in stage.moving_platforms:
		if mover.definition.platform_id == site.moving_id:
			return mover
	return null


func _reverse_crawl(rect: Rect2) -> bool:
	if not await _travel_to(rect.end.x + 35.0):
		return false
	if hero.position.y < 590.0:
		_input_axis(-1.0)
		for tick in 90:
			if hero.is_on_floor() and hero.position.y >= 595.0:
				break
			await step(1)
		_input_clear()
	_set_down(true)
	_input_axis(-1.0)
	for tick in 620:
		if hero.position.x < rect.position.x - 65.0:
			_input_clear()
			await step(12)
			return hero.is_on_floor() and absf(hero.position.y - 600.0) < 5.0
		if hero.dead:
			break
		await step(1)
	_input_clear()
	return false


func _return_site(site: Dictionary, mover: ForestMovingPlatform, alternate: bool) -> bool:
	var raised: Array = site.raised
	var solid: Array = site.solid
	match site.id:
		&"vigia":
			if not alternate:
				return await _reverse_crawl(solid[0]) and await _walk_on(16690.0, 600.0)
			if not await _walk_on(18170.0, 600.0) or not await jump_to(18010.0, 525.0):
				return false
			if not await _route_edge_jump(raised[3], raised[2], 17715.0) or not await _route_edge_jump(raised[2], solid[0], 17440.0):
				return false
			if not await _route_edge_jump(solid[0], raised[1], 17000.0) or not await _route_edge_jump(raised[1], raised[0], 16875.0):
				return false
			return await _walk_on(16690.0, 600.0)
		&"patio_hundido":
			if not alternate:
				if not await _walk_on(33470.0, 688.0) or not await _walk_on(33210.0, 688.0) or not await jump_to(33095.0, 640.0):
					return false
				if not await jump_to(32975.0, 525.0):
					return false
				return await _walk_on(32895.0, 600.0)
			if not await _walk_on(34235.0, 600.0) or not await jump_to(34095.0, 520.0):
				return false
			if not await _route_edge_jump(raised[2], raised[1], 33470.0) or not await _route_edge_jump(raised[1], raised[0], 33135.0):
				return false
			return await _walk_on(32895.0, 600.0)
		&"cantera_doble":
			if not alternate:
				if not await _board_from_right(mover, 17980.0, 600.0) or not await _ride_to_start(mover):
					return false
				if not await jump_to(16830.0, 550.0):
					return false
				return await _walk_on(16685.0, 600.0)
			if not await _walk_on(18020.0, 600.0) or not await jump_to(17885.0, 500.0):
				return false
			if not await _route_edge_jump(raised[3], raised[2], 17510.0) or not await _route_edge_jump(raised[2], raised[1], 17190.0) \
				or not await _route_edge_jump(raised[1], raised[0], 16830.0):
				return false
			return await _walk_on(16685.0, 600.0)
		&"contrafuerte":
			if not await _walk_on(39955.0, 600.0) or not await jump_to(39835.0, 508.0) or not await _walk_on(39675.0, 600.0):
				return false
			return await _reverse_crawl(Rect2(38885,120,310,414)) and await _walk_on(38780.0, 600.0)
		&"gradas_del_templo":
			if not await _walk_on(24385.0, 600.0) or not await jump_to(24225.0, 525.0):
				return false
			if not await _route_edge_jump(raised[1], raised[0], 24055.0) or not await _route_edge_jump(raised[0], solid[2], 23860.0):
				return false
			if not await _route_edge_jump(solid[2], solid[1], 23530.0) or not await _route_edge_jump(solid[1], solid[0], 23170.0):
				return false
			return await _walk_on(22990.0, 600.0)
		&"losa_ascendente":
			if not await _walk_on(40495.0, 600.0) or not await jump_to(40345.0, 523.0):
				return false
			if not await _route_edge_jump(raised[1], raised[0], 40110.0):
				return false
			if not await _board_from_right(mover, 40030.0, 440.0) or not await _ride_to_start(mover):
				return false
			return await jump_to(38865.0, 600.0)
	return false


func _board_from_right(deck: ForestMovingPlatform, x: float, y: float) -> bool:
	if not is_instance_valid(deck) or not await _walk_on(x, y):
		return false
	for tick in 850:
		if deck.position.distance_to(deck.definition.end_position) < 4.0:
			break
		await step(1)
	_input_axis(-1.0)
	for tick in 75:
		await step(1)
		if deck.carries(hero):
			_input_clear()
			return true
		if hero.dead:
			break
	_input_clear()
	return false


func _ride_to_start(deck: ForestMovingPlatform) -> bool:
	_input_clear()
	for tick in 800:
		if hero.dead or not deck.carries(hero):
			return false
		if deck.position.distance_to(deck.definition.start_position) < 5.0:
			return true
		await step(1)
	return false


func _quarry_rescue(site: Dictionary, deck: ForestMovingPlatform) -> bool:
	if not await _walk_on(16685.0, 600.0) or not await jump_to(16820.0, 550.0):
		return false
	if not await _route_edge_jump(site.raised[0], site.raised[1], 17135.0) or not await _walk_on(17245.0, 472.0):
		return false
	# Elegir un instante de losa apartada, como haría el jugador. Caer
	# sobre la ménsula central no es una simulación ni una posición forzada.
	for tick in 850:
		if deck.position.x > 17700.0:
			break
		await step(1)
	if not await _travel_to(17385.0) or not await _route_floor(17385.0, 650.0):
		return false
	if not check(await _walk_on(17445.0, 650.0), "Cantera: Diego pisa de verdad el refugio central"):
		return false
	# Interceptar la losa que se acerca, en lugar de perseguirla por
	# un vacío si se aleja. Si el primer salto falla, se vuelve al
	# centro de la ménsula para probar en el siguiente viaje.
	var boarded := false
	for attempt in 3:
		var previous := deck.position.x
		for tick in 850:
			if deck.position.x >= 17155.0 and deck.position.x <= 17220.0 and deck.position.x > previous:
				break
			previous = deck.position.x
			await step(1)
		_input_jump()
		for tick in 95:
			_guide(clampf(deck.position.x, 17395.0, 17510.0))
			await step(1)
			if deck.carries(hero):
				boarded = true
				break
			if hero.dead:
				return false
		_input_clear()
		if boarded:
			break
		if not hero.is_on_floor() or absf(hero.position.y - 650.0) > 5.0 or not await _walk_on(17445.0, 650.0):
			return false
	if not check(boarded, "Cantera: intercepta la losa y recupera el contacto de pie"):
		return false
	# Puede estar viajando hacia atrás. La espera se realiza sobre la
	# misma losa hasta alcanzar realmente la orilla de salida.
	if not await _ride_to_end(deck):
		return false
	return await jump_to(18015.0, 600.0)


func _lift_rescue(site: Dictionary, deck: ForestMovingPlatform) -> bool:
	if not await _board_ferry(deck) or not await _ride_to_end(deck):
		return false
	if not await _walk_on(39915.0, 440.0) or not await jump_to(40085.0, 440.0):
		return false
	# Esperar que el apoyo se aleje y perder longitudinalmente el borde
	# de desembarco. La ménsula baja debe recibir a Diego sin muerte.
	for tick in 850:
		if deck.position.x < 39650.0:
			break
		await step(1)
	if not await _travel_to(39935.0) or not await _route_floor(39935.0, 668.0):
		return false
	return await jump_to(40048.0, 600.0) and not hero.dead

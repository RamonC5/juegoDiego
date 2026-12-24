extends "res://tools/tests/test_world_03_traverse.gd"
## Recorre las tres escenas reales de Ruinas desde el nacimiento hasta
## guardar la victoria. No coloca a Diego ni manipula el estado de un
## puzzle. RUINAS_LIVE=1 conserva todos los enemigos y el daño natural;
## sin ese parámetro se aísla fauna para comprobar reintentos de farol.
## RUINAS_ALTERNATE=1: pasaje bajo, otro reflector, soltar peso y corregir.
## RUINAS_SUITE=1|2|3 permite ensayar una sola aventura.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")

var live := OS.get_environment("RUINAS_LIVE") == "1"
# Una pasada opcional lee los avisos visibles de los encuentros de
# 3-1 y 3-2. No cambia el daño ni el comportamiento de las criaturas.
var _cautious := OS.get_environment("RUINAS_CAUTIOUS") == "1"
var _cues_read: Dictionary = {}
var _gallery_safe_crossed := false
var _paused_optics := false
var _observe := false
var _masks_intact := true
var _max_immunity := 0.0
var _damage := 0
var _last_health := 0
var _jumps_avoiding := 0
var _corner_recoveries := 0
var _farols_visited := 0


func step(count: int) -> void:
	for frame in count:
		await physics_frame
		if _observe and is_instance_valid(hero):
			_masks_intact = _masks_intact and hero.collision_mask == 5 and hero.foot_sensor.collision_mask == 64
			_max_immunity = maxf(_max_immunity, hero.invulnerability)


func _viewport_size() -> Vector2i:
	return Vector2i(1280, 720)


func _configure_controls() -> void:
	hero.controls.full_jump = true
	hero.controls.automatic_run = true


func _run() -> void:
	root.size = _viewport_size()
	root.content_scale_size = root.size
	var scratch := "user://ruins-journey-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("RUINAS_SUITE"))
	var phases := [requested] if requested in [1, 2, 3] else [1, 2, 3]
	var completed_all := true
	for phase in phases:
		var id := "world_03_level_%02d" % phase
		var path := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))
		if not check(not path.is_empty() and ResourceLoader.exists(path), id + ": selector legítimo"):
			completed_all = false
			continue
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(scratch)
		stage = main.stage
		hero = main.player
		await _configure_controls()
		cleared_rooms = 0
		_farols_visited = 0
		_paused_optics = false
		_masks_intact = true
		_max_immunity = 0.0
		_damage = 0
		_jumps_avoiding = 0
		_corner_recoveries = 0
		_cues_read.clear()
		_gallery_safe_crossed = false
		_last_health = hero.health
		hero.health_changed.connect(_health_change)
		_observe = live
		if not live:
			_isolate_fauna()
		await step(12)
		check(hero.position.distance_to(stage.DEFINITION.spawn) < 3.0 and stage.collected_keys.is_empty()
			and stage.level_keys.size() == 3 and not stage.exit_door.is_open, id + ": comienza sin llaves en su entrada original")
		check(stage.authored_rest_positions().size() == 3 and stage.checkpoint_positions().size() == 2
			and stage.campaign_secret != null, id + ": tres claros, dos faroles jugables y secreto original")
		check(stage.total_leaves + stage.total_crystals + stage.fragments.size() == [74, 80, 86][phase - 1],
			id + ": presupuesto opcional histórico")
		if live:
			check(hero.health == hero.maximum_health and stage.enemies.all(func(e): return e.is_physics_processing()),
				id + ": todos los malvados activos y salud natural")
		var traversed := await _journey(phase)
		completed_all = completed_all and traversed
		check(traversed and stage.completed and stage.collected_keys.size() == 3 and stage.active_checkpoint_index == 1
			and _farols_visited == 2 and cleared_rooms == [4, 3, 3][phase - 1] and _paused_optics,
			id + ": ruta continua, tres llaves, ambos guardados, pausa, salas y victoria")
		check(LevelProgress.new(scratch).is_completed(id), id + ": la victoria real persiste al recargar el guardado")
		if traversed:
			_check_feature_rewards(phase, scratch + ".collection")
		if live:
			check(_masks_intact and _max_immunity <= hero.tuning.invulnerability_seconds + 0.01,
				id + ": máscaras conservadas durante cada paso, sin inmunidad añadida")
			if _cautious and phase in [1,2]:
				check(not _cues_read.is_empty() and hero.health >= 2 and not hero.dead,
					"Ruta de contrajuego visible: espera/retirada de avisos y margen de al menos dos corazones")
		print("MEDIDA RUINAS %s %s %s: %.2fs simulados, %d salas, %d llaves, %d faroles, salud=%d/%d, impactos naturales=%s, inmunidad máxima=%.3fs, esquivas=%d, saltos de borde=%d"
			% [id, "viva" if live else "geometría", "alternativa" if ruins_alternate else "principal",
				stage.seconds, cleared_rooms, stage.collected_keys.size(), _farols_visited, hero.health,
				hero.maximum_health, str(_damage) if live else "no se mide (dos derrotas deliberadas)", _max_immunity, _jumps_avoiding, _corner_recoveries])
		_observe = false
		if paused:
			paused = false
		await _close_scene()
	if phases.size() == 3 and completed_all:
		var saved := LevelProgress.new(scratch)
		if check(saved.is_completed("world_03_level_01") and saved.is_completed("world_03_level_02")
			and saved.is_completed("world_03_level_03") and not saved.is_completed("world_03_boss"),
			"Las tres victorias se leen del archivo, no se simula la derrota de Escaral"):
			var arena_path := ForestAdventureCatalog.scene_for("world_03_boss", saved)
			if check(not arena_path.is_empty() and ResourceLoader.exists(arena_path), "El catálogo permite entrar a Escaral"):
				main = (load(arena_path) as PackedScene).instantiate()
				main.collection_progress = CollectionProgress.new(scratch + ".collection")
				root.add_child(main)
				current_scene = main
				main.progress = saved
				stage = main.stage
				hero = main.player
				await step(12)
				var arena := stage as CampaignBossStage
				check(arena != null and stage.DEFINITION.level_id == "world_03_boss"
					and is_instance_valid(arena.boss) and arena.boss.health == arena.boss.maximum_health and not stage.completed,
					"La arena real de Escaral inicia el combate pendiente con resistencia íntegra")
				await _close_scene()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("RUINAS AVENTURAS CONTINUAS: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _close_scene() -> void:
	await CLEANUP.retire_scene(self, main)


func _health_change(health: int) -> void:
	if health < _last_health:
		_damage += _last_health - health
		if live:
			var nearby: Array = []
			for candidate in stage.enemies:
				if is_instance_valid(candidate) and candidate is BiomeEnemy and candidate.position.distance_to(hero.position)<370.0:
					nearby.append([candidate.spawn_index,candidate.kind,candidate.action,candidate.strike_count,candidate.position])
			print("IMPACTO NATURAL t=",stage.seconds," pie=",hero.position," salud=",health," cercanos=",nearby)
	_last_health = health


func _check_feature_rewards(phase: int, storage: String) -> void:
	var labels: Array = [["escalón del primer reflejo", "galería de luz"],
		["nicho de observación solar", "galería exterior"],
		["peldaño del contrapeso", "ascenso de la lente sellada"]][phase - 1]
	var present := 0
	var collected := 0
	var saved := CollectionProgress.new(storage)
	for item in stage.collectibles:
		if String(item.get_meta(&"route_pickup", "")) not in labels:
			continue
		present += 1
		if item.taken and main.collection_progress.has_item(item.persistent_id) and saved.has_item(item.persistent_id):
			collected += 1
	# Los premios señalan el recorrido y siempre son opcionales; el guion
	# recoge al menos uno al ejecutar la nueva maniobra, sin exigir todos.
	check(present == 2 and collected >= 1,
		"Dos premios históricos señalizan el reto; %d recogidos por contacto y persistentes al recargar" % collected)
	var route_labels: Array = stage.get_meta(&"ruins_route_variation", []).map(func(site: Dictionary): return str(site.reward_label))
	var route_items := stage.collectibles.filter(func(item): return str(item.get_meta(&"route_pickup", "")) in route_labels)
	var route_taken := route_items.filter(func(item): return item.taken)
	check(route_labels.size() == 2 and route_items.size() == 2
		and route_taken.all(func(item): return main.collection_progress.has_item(item.persistent_id) and saved.has_item(item.persistent_id))
		and (ruins_alternate or not route_taken.is_empty()),
		"Dos soles de recorrido existentes, %d recogidos físicamente y persistentes (opcionales)" % route_taken.size())
	var crystal_sites: Array = stage.get_meta(&"ruins_route_variation", []).filter(func(site: Dictionary): return site.crystal_reward.is_finite())
	if not check(crystal_sites.size() == 1, "Un cristal histórico trasladado por aventura, sin tocar el secreto"):
		return
	var crystal_site: Dictionary = crystal_sites[0]
	var legacy: Vector2 = crystal_site.crystal_legacy
	var persistent_id := "%s/crystal/%d/%d" % [stage.DEFINITION.level_id, int(legacy.x), int(legacy.y)]
	var special := stage.collectibles.filter(func(item): return item.persistent_id == persistent_id)
	if not check(special.size() == 1 and special[0].crystal and special[0].position == crystal_site.crystal_reward,
		"El cristal conserva su ID exacto y ocupa el reto nuevo"):
		return
	check((ruins_alternate and not special[0].taken) or (not ruins_alternate and special[0].taken
		and main.collection_progress.has_item(persistent_id) and saved.has_item(persistent_id)),
		"Cristal opcional: ruta principal lo recoge y persiste; alternativa puede omitirlo")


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


func _journey(level_number: int) -> bool:
	var data := stage.original_definition
	var sequence: Array = PATTERNS[level_number - 1]
	var next_gate := 0
	var next_lift := 0
	for i in sequence.size():
		var raw_origin: float = data.region_starts[i].x
		var shape: String = sequence[i]
		if stage.route_pacing.omits(raw_origin + 1000.0):
			continue
		var origin: float = stage.route_pacing.project(raw_origin + 1000.0) - 1000.0
		var ok := true
		if i in [4, 8, 12]:
			ok = await _visit_clear({4: 0, 8: 1, 12: 2}[i])
		if ok and i == 0 and level_number == 3:
			ok = await _solve_sun_gate()
		if ok:
			match shape:
				"vigia", "patio_hundido", "contrafuerte", "gradas_del_templo":
					ok = await _solve_variation(StringName(shape))
				"cantera_doble", "losa_ascendente":
					ok = await _solve_variation(StringName(shape), stage.moving_platforms[next_lift])
					next_lift += 1
				"crawl", "crawl_pair":
					ok = await _crawl_through(origin, shape == "crawl_pair")
				"single", "double", "single_high", "double_high":
					ok = await _open_gate(stage.root_gates[next_gate], origin)
					next_gate += 1
				"key_steps":
					ok = await _move_to(origin + 2310)
				"key_lift":
					ok = await _move_to(origin + 2480)
					next_lift += 2
				"practice_lift":
					var rise := stage.moving_platforms[next_lift]
					var top := rise.definition.end_position.y - 32.0
					ok = await _board_lift(rise) and await _rise(rise) and await jump_to(origin + 1520, top)
					ok = ok and await _move_to(origin + 1760) and await _move_to(origin + 2480)
					await step(65)
					next_lift += 2
				"steps_gap":
					ok = await _move_to(origin + 1240) and await jump_to(origin + 1430, 644.0)
					ok = ok and await jump_to(origin + 1655, 568.0) and await jump_to(origin + 1870, 506.0)
					ok = ok and await jump_to(origin + 2155, 600.0)
				"slab_gap", "split_gap":
					ok = await _cross_ferry(stage.moving_platforms[next_lift])
					next_lift += 1
					if ok and shape == "split_gap":
						ok = await _cross_ferry(stage.moving_platforms[next_lift])
						next_lift += 1
		if ok and i == 0 and level_number < 3:
			ok = await _solve_sun_gate()
		if not check(ok and not hero.dead, "3-%d %s: %s" % [level_number, shape, data.region_names[i]]):
			print("TRAMO INTERRUMPIDO ", i, " pie=", hero.position, " vida=", hero.health)
			return false
	return await _move_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero,_gate_input_mode()) and stage.completed


func _visit_clear(index: int) -> bool:
	var at: Vector2 = stage.authored_rest_positions()[index]
	if not await _move_to(at.x - 120.0):
		return false
	if not live and index != 1:
		hero.health = 2
	var life := hero.health
	if not await _move_to(at.x + 55.0):
		return false
	await step(8)
	var expected: int = [0, 0, 1][index]
	if not check(stage.active_checkpoint_index == expected and hero.health == life and hero.is_on_floor(),
		"Claro %d: apoyo físico, guardado %d, no cambia salud" % [index + 1, expected + 1]):
		return false
	if index == 1:
		return true
	_farols_visited += 1
	if live:
		return true
	var keys := stage.collected_keys.duplicate()
	var resolved := []
	var pending := []
	for room in stage.get_meta(&"pyramid_chambers", []):
		if room.position.x + ROOM.WIDTH < at.x:
			resolved.append(room)
		elif room.position.x > at.x:
			pending.append(room)
	var earlier_gates := []
	for gate in stage.root_gates:
		if gate.position.x < at.x:
			earlier_gates.append(gate)
	if not await _move_to(at.x + 103.0):
		return false
	# El efecto de daño real provoca exactamente el menú de derrota del
	# juego; no se llama respawn ni se cambia la posición de reaparición.
	hero.health = 1
	hero.invulnerability = 0.0
	hero.take_damage(hero.position + Vector2(10.0, 0.0))
	for tick in 130:
		await step(1)
		if paused:
			break
	if not check(hero.dead and paused and main._resume_button.text == "Volver al farol", "Derrota real: aparece el botón de reintento"):
		return false
	main._resume_button.pressed.emit()
	await step(14)
	_isolate_fauna()
	var sun := stage.get_node("SunRuinsStation") as SunRuinsStation
	return check(not hero.dead and not paused and hero.position.distance_to(stage.respawn_position) < 8.0
		and stage.collected_keys == keys and stage.active_checkpoint_index == expected and sun.is_open
		and resolved.all(func(room: Node2D): return int(room.get("passage")) != 0)
		and pending.all(func(room: Node2D): return int(room.get("passage")) == 0)
		and earlier_gates.all(func(gate: ForestRootGate): return gate.is_open),
		"Volver al farol %d restaura llaves y puertas anteriores al claro" % (expected + 1))


func _mechanism_state(room: Node2D) -> Array:
	var result := [room.position]
	for key in ["orientation_index", "aligned", "is_open", "_opening", "selected_route", "sand_cover", "sand_elapsed", "warning_remaining", "falling", "_clock", "angle", "_selector_angle", "lift_fraction", "locked", "receiver_hits", "passage"]:
		if key in room:
			var value: Variant = room.get(key)
			result.append(value.duplicate(true) if value is Array or value is Dictionary else value)
	return result


func _pause_optics(room: Node2D) -> bool:
	if _paused_optics:
		return true
	var before := _mechanism_state(room)
	var seconds := stage.seconds
	var crouching := hero.controls.held(&"crouch")
	main._toggle_pause()
	for i in 18:
		await process_frame
	var frozen := paused and before == _mechanism_state(room) and is_equal_approx(stage.seconds, seconds)
	main._resume_button.pressed.emit()
	await step(2)
	# El menú suelta las entradas. Si el guion estaba cargando la cesta,
	# reproduce explícitamente la orden de agacharse al continuar.
	if crouching:
		_set_down(true)
	_paused_optics = check(frozen and not paused, "Pausa real congela el mecanismo y el reloj; después vuelve a actuar")
	return _paused_optics


func _guide(x: float, limit := 1.0) -> void:
	var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
	_input_axis(clampf((x - hero.position.x - brake) / 27.0, -limit, limit))


func _settle() -> bool:
	_input_clear()
	for tick in 100:
		if hero.dead:
			break
		if hero.is_on_floor():
			return true
		await step(1)
	return false


func _travel_to(x: float, limit: int = 1800) -> bool:
	var corner_ticks:=0
	for frame in limit:
		if stage.completed:
			return true
		if hero.dead:
			break
		# El guardián del balcón de 3-2 anuncia un rayo a altura de cuerpo.
		# Saltar exclusivamente por proximidad no responde a ese aviso;
		# el recorrido normal también practica su contrajuego visible.
		if live and stage.DEFINITION.level_number in [1,2] and await _read_visible_ruins_cue(x, not _cautious):
			# x27510 es un marcador de avance del tramo anterior a la
			# cámara, no una llave ni un pedal. Una vez físicamente a
			# salvo en el nicho, no volver detrás de la criatura para
			# alcanzar una coordenada de conductor innecesaria.
			if _gallery_safe_crossed and stage.has_meta(&"ruins_sand_decision"):
				var room:Node2D = stage.get_meta(&"ruins_sand_decision")
				if is_instance_valid(room) and absf(x-(room.position.x-495.0))<8.0 and hero.position.x>=room.position.x-105.0:
					return await _settle()
			continue
		var distance := x - hero.position.x
		if absf(distance) <= 8.0 and absf(hero.velocity.x) <= 35.0:
			_input_clear()
			return await _settle()
		# Llegar desde un pisotón a la esquina superior de una repisa
		# puede dejar suelo y pared a la vez. Un jugador no insiste
		# treinta segundos con el pulgar: da otro salto desde el apoyo.
		# Sólo hacemos esto si el contacto es con una repisa real, no
		# una compuerta cerrada ni una pared sin apoyo de llegada.
		corner_ticks = corner_ticks+1 if absf(distance)>55.0 and _raised_corner(x) else 0
		if corner_ticks>=10:
			_input_jump()
			_corner_recoveries+=1
			corner_ticks=0
			print("APOYO DE ESQUINA: salto real de recuperación · pie=",hero.position," destino=",x)
		_guide(x)
		# La galería V2 de 3-1 conserva la ruta de misión pero contiene
		# dos sillares caídos reales. El recorrido continuo los salta
		# mediante el mismo control, sin mover al personaje de sitio.
		if hero.is_on_floor():
			for fork: Dictionary in stage.get_meta(&"campaign_forks_v1",[]):
				for rock: Rect2 in fork.get("rubble",[]):
					var near_edge := rock.position.x-hero.position.x
					if distance>110.0 and x>rock.end.x and near_edge>24.0 and near_edge<100.0 and hero.position.y>=580.0:
						_input_jump()
		if live and absf(distance) > 160.0:
			for enemy in stage.enemies:
				if not is_instance_valid(enemy):
					continue
				var e := enemy as BiomeEnemy
				if e == null or not e.active or e.entrance_progress < 0.3:
					continue
				var offset := e.global_position - hero.global_position
				var ahead := offset.x * signf(distance)
				var normal_jump := hero.is_on_floor() and ahead > 24.0 and ahead < (200.0 if e._height >= 60.0 else 172.0) \
					and offset.y > -35.0 and offset.y < 115.0
				var high_jump := not hero.is_on_floor() and hero.jumps_used < 2 and hero.velocity.y > -20.0 \
					and e._height >= 60.0 and ahead > -12.0 and ahead < 125.0 and offset.y < e._height + 22.0 and offset.y > -35.0
				if normal_jump or high_jump:
					_input_jump()
					_jumps_avoiding += 1
					break
		await step(1)
	_input_clear()
	return false


func _raised_corner(goal_x: float) -> bool:
	if not hero.is_on_floor() or not hero.is_on_wall() or hero.jumps_used!=0 or absf(hero.velocity.x)>12.0:
		return false
	var direction:=signf(goal_x-hero.position.x)
	for index in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(index)
		var normal:=hit.get_normal()
		if normal.x*direction>-.3 or normal.y>-.25:
			continue
		var at:=stage.to_local(hit.get_position())
		for rect:Rect2 in stage.DEFINITION.raised_platforms:
			var edge:=rect.position.x if direction>0.0 else rect.end.x
			if absf(at.x-edge)<=4.0 and absf(at.y-rect.position.y)<=4.0 \
				and hero.position.y>=rect.position.y-2.0 and hero.position.y<=rect.position.y+26.0:
				return true
	return false

func _read_visible_ruins_cue(destination: float, balcony_only := false) -> bool:
	# Solo se reacciona al estado de AVISO que ya dibuja la trayectoria.
	# Ninguna invulnerabilidad, posición, reloj o ataque del enemigo se
	# altera. El espejo táctil hereda los mismos gestos de desplazamiento.
	for candidate in stage.enemies:
		# Una derrota normal libera su nodo sin sacar inmediatamente
		# la referencia del registro histórico de spawns.
		if not is_instance_valid(candidate):
			continue
		var foe := candidate as BiomeEnemy
		if not is_instance_valid(foe) or not foe.active or foe.action != BiomeEnemy.Action.TELL:
			continue
		var cue := "%d:%d"%[foe.spawn_index,foe.strike_count]
		if _cues_read.has(cue):
			continue
		var phase := stage.DEFINITION.level_number
		var arcilon := phase == 2 and foe.kind == "arcilon" and str(foe.design.get("ruins_tactic", "")) == "sand_loft" and foe.spawn_index == 16 and destination>hero.position.x and foe.position.x>=hero.position.x-25.0
		var scarab := phase == 2 and str(foe.design.get("ruins_variant", "")) == "scarab" and destination > hero.position.x
		var tablizo := foe.kind == "tablizo" and (foe.spawn_index in [5,19] if phase == 1 else foe.spawn_index == 12) and destination > hero.position.x and foe.position.x >= hero.position.x - 25.0
		var dunizco := phase == 1 and foe.kind == "dunizco" and foe.spawn_index == 8 and destination > hero.position.x and hero.is_on_floor() and absf(hero.position.y-450.0)<5.0 and foe.position.x>=hero.position.x-25.0
		if balcony_only and not (phase == 2 and tablizo):
			continue
		if not arcilon and not scarab and not tablizo and not dunizco:
			continue
		if absf(foe.position.x - hero.position.x) > 370.0:
			continue
		var label := "Arcilón de la entrada" if arcilon else ("Tablizo de la plaza" if tablizo and phase == 1 and foe.spawn_index == 5 else ("Tablizo del balcón" if tablizo else ("Dunizco del vigía" if dunizco else "escarabajo de la galería")))
		var threshold := 0.18 if arcilon or dunizco else (0.25 if tablizo else 0.21)
		_input_clear()
		for tick in 110:
			if not is_instance_valid(foe) or foe.action != BiomeEnemy.Action.TELL or foe.remaining <= threshold or hero.dead:
				break
			await step(1)
		if not is_instance_valid(foe) or foe.action != BiomeEnemy.Action.TELL or hero.dead:
			return false
		var life := hero.health
		if arcilon or tablizo or dunizco:
			# Retirarse al lado de origen mientras la parábola o el rayo
			# mantiene su dirección. Volver sólo después del ataque real.
			var start := hero.position.x
			var retreat := 130.0 if tablizo else (clampf(start - 17655.0, 0.0, 82.0) if dunizco else 150.0)
			_input_axis(-0.65 if dunizco else -0.86)
			for tick in 75:
				if hero.position.x <= start - retreat or hero.dead:
					break
				await step(1)
			_input_clear()
			for tick in 125:
				if not is_instance_valid(foe) or (foe.action == BiomeEnemy.Action.RECOVER and foe._attacks.is_empty()):
					break
				if hero.dead:
					break
				await step(1)
		else:
			# Salto y avance hasta el refugio real. Una huella adicional
			# permite superar el cuerpo si aún queda un salto disponible;
			# si se aterriza justo delante, otro despegue nace en suelo.
			# Nunca retroceder hacia la criatura sólo por un waypoint.
			_gallery_safe_crossed = await _escape_gallery(foe)
		_cues_read[cue] = true
		if balcony_only:
			check(hero.health == life and not hero.dead,
				"Tablizo del balcón: esquiva real de rayo anunciado sin perder salud")
		print("AVISO LEÍDO ", label, " ciclo=",cue," salud ", life, "→", hero.health, " pie=", hero.position)
		return true
	return false


func _escape_gallery(foe: BiomeEnemy) -> bool:
	var room:Node2D = stage.get_meta(&"ruins_sand_decision",null)
	if not is_instance_valid(room):
		return false
	var refuge := room.position.x-95.0
	_input_jump()
	_jumps_avoiding += 1
	_input_axis(1.0)
	for tick in 180:
		if hero.dead:
			break
		if hero.position.x>=refuge:
			_input_clear()
			return await _settle()
		var obstacle := is_instance_valid(foe) and absf(foe.position.x-hero.position.x)<180.0
		if obstacle and tick>9 and hero.is_on_floor():
			_input_jump()
			_jumps_avoiding += 1
		elif obstacle and not hero.is_on_floor() and hero.jumps_used<2 and hero.velocity.y>-35.0:
			_input_jump()
			_jumps_avoiding += 1
		_input_axis(1.0)
		await step(1)
	_input_clear()
	print("Refugio de galería no alcanzado por gesto real · pie=",hero.position)
	return false

func _solve_optical_chamber(room: Node2D) -> bool:
	if not await super._solve_optical_chamber(room):
		return false
	if room.phase!=3 or stage.DEFINITION.level_number!=3:
		return true
	# El sol del ascenso ya no debe tocarse andando junto a un rayo.
	# Tras abrir ambos haces y cruzar físicamente a la repisa de
	# retorno, practicar el salto voluntario y volver al mismo apoyo.
	var rewards:=stage.collectibles.filter(func(item):return str(item.get_meta(&"route_pickup",""))=="ascenso de la lente sellada")
	if not check(rewards.size()==1,"Premio del ascenso original presente"):
		return false
	var reward:ForestCollectible=rewards[0]
	if reward.taken:
		return true
	var x:=reward.position.x-10.0
	if not check(room.locked and room._upper.disabled and stage.collected_keys.has(2) and absf(hero.position.y-378.0)<5.0
		and x>room.position.x+545.0 and x<room.position.x+680.0,"Premio sobre retorno real ya abierto, sin atajo a llave"):
		return false
	if not await _walk_on(x,378.0):
		return false
	_input_jump()
	await step(60)
	return check(reward.taken and await _route_floor(x,378.0,40.0),"Salto deliberado al sol del ascenso y regreso al apoyo")

func _route_edge_jump(from: Rect2, to: Rect2, target := INF) -> bool:
	if live and _cautious and stage.DEFINITION.level_number == 1 and absf(from.position.x-17080.0)<1.0 and absf(to.position.x-17580.0)<1.0:
		# Desde la corona, recepcionar en el comienzo libre de la repisa.
		# Antes de entrar al arco del zorro se puede leer su aviso y
		# retroceder sobre la misma piedra, no a través del abismo.
		return await super._route_edge_jump(from,to,17640.0)
	return await super._route_edge_jump(from,to,target)


func jump_to(x: float, floor_y: float) -> bool:
	if not await _settle():
		return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y - floor_y) < 5.0 and absf(hero.position.x - x) < 32.0:
			return true
		var was_air := false
		_input_jump()
		for tick in 145:
			_guide(x)
			await step(1)
			if hero.dead:
				break
			was_air = was_air or not hero.is_on_floor()
			if was_air and hero.is_on_floor() and tick > 5:
				break
		_input_clear()
		if hero.is_on_floor() and absf(hero.position.y - floor_y) < 5.0 and absf(hero.position.x - x) < 32.0:
			return true
		if hero.dead or not hero.is_on_floor():
			break
	print("SALTO: destino ", Vector2(x, floor_y), " pie=", hero.position)
	return false


func _gate_input_mode() -> String:
	return "virtual"

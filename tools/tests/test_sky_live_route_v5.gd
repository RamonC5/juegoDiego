extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
const WALK_FORK := preload("res://tools/tests/sky_walk_fork_driver.gd")
## Recorrido continuo de las tres aventuras con entrada real simulada:
## fauna íntegra, colisiones y salud originales. Ejecución MANUAL a 60 Hz
## (V8 admite también física de 30 Hz con umbrales en segundos).
## --headless --path . --fixed-fps 60 --script tools/tests/test_sky_live_route_v5.gd
## Opcional tras --: --phase=1|2|3 --ticks=30|60.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var flight: Node
var paused_in_flight := false
var peak_speed := 0.0
var tick_rate := 60
var compact := false
var mirrored := false
var lower_route := false
var crossing_low := false
var route_seconds := 0.0
var flight_seconds := 0.0
var prior_health := 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://sky-route-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	var numbers := [1, 2, 3]
	for arg in OS.get_cmdline_user_args():
		if arg in ["--phase=1", "--phase=2", "--phase=3"]:
			numbers = [int(arg.trim_prefix("--phase="))]
		elif arg == "--compact":
			compact = true
		elif arg == "--mirror":
			mirrored = true
		elif arg == "--ramas-bajas":
			lower_route = true
		elif arg in ["--ticks=30", "--ticks=60"]:
			tick_rate = int(arg.trim_prefix("--ticks="))
		else:
			push_error("Uso: -- [--phase=1|2|3] [--ticks=30|60]")
			quit(2)
			return
	Engine.physics_ticks_per_second = tick_rate
	if compact:
		root.size = Vector2i(640,360)
		root.content_scale_size = root.size
	for n: int in numbers:
		var id := "world_07_level_%02d" % n
		var path := ForestAdventureCatalog.scene_for(id, progress, true)
		game = (load(path) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		game.progress = progress
		game.settings.left_handed = mirrored
		game.settings.show_touch = true
		game._apply_settings()
		game.touch.refresh()
		stage = game.stage
		hero = game.player
		flight = stage.get_node("SkyFlightCourse")
		paused_in_flight = false
		peak_speed = 0.0
		route_seconds = 0.0
		flight_seconds = 0.0
		hero.controls.full_jump = true
		hero.controls.automatic_run = n != 2
		prior_health = hero.health
		await _step(6)
		_check(stage.level_keys.size() == 3 and not stage.exit_door.is_open
			and stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3
			and hero.health == 3 and stage.enemies.all(func(e): return is_instance_valid(e) and e.is_physics_processing()),
			"%s: tres llaves, dos faroles, salud inicial y fauna activa" % id)
		var objectives: Array[Dictionary] = []
		var span_air := 0.0
		for index in flight.crossings.size():
			var gap: Vector2 = flight.crossings[index]
			span_air += gap.y - gap.x
			objectives.append({"x": gap.x, "type": "cruce", "slot": index})
		for k in stage.level_keys:
			objectives.append({"x": k.position.x, "type": "llave", "slot": k.slot})
		for cp in stage.checkpoint_positions():
			objectives.append({"x": cp.x, "type": "farol"})
		objectives.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.x) < float(b.x))
		_check(span_air / (stage.DEFINITION.goal.x - stage.DEFINITION.spawn.x) >= 0.35 \
			and span_air / (stage.DEFINITION.goal.x - stage.DEFINITION.spawn.x) <= 0.75,
			id + ": alterna desplazamiento sobre bancos y travesías reales V8")
		var visits := 0
		var low_visits := 0
		var forks := {}
		for fork: Dictionary in stage.get_meta(&"sky_route_forks_v9", []):
			forks[int(fork.index)] = fork
		var stops := 0
		var solved := true
		for task in objectives:
			match task.type:
				"cruce":
					var index: int = task.slot
					if lower_route and forks.has(index):
						var fork: Dictionary = forks[index]
						var ready := await _walk(fork.start.x - 26.0)
						crossing_low = true
						var completed := ready and await WALK_FORK.cross(hero, flight, fork, 1, _step, tick_rate)
						crossing_low = false
						if not _check(completed, "%s: rama baja real %s" % [id, fork.id]):
							solved = false
							break
						low_visits += 1
					else:
						if not _check(await _fly(index), "%s: travesía real %d" % [id, index + 1]):
							solved = false
							break
						visits += 1
				"llave":
					if not _check(await _key(task.slot), "%s: llave %d en su isla" % [id, task.slot + 1]):
						solved = false
						break
				"farol":
					var health_before := hero.health
					if not _check(await _walk(float(task.x) + 32.0) and stage.active_checkpoint_index == stops
							and hero.health <= health_before, "%s: farol %d alcanzado sin curación" % [id, stops + 1]):
						solved = false
						break
					stops += 1
		if solved:
			var finished_gate := await _walk(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self, stage, hero)
			var recovered := LevelProgress.new(scratch)
			_check(finished_gate and stage.completed and recovered.is_completed(id) and stage.collected_keys.size() == 3
				and stage.exit_door.is_open and not (stage as CampaignStage).campaign_secret.solved and hero.health >= 1,
				id + ": meta y victoria guardadas sin resolver el secreto aprobado")
			var stats: Dictionary = recovered.levels.get(id, {})
			_check(int(stats.get("best_keys", 0)) == 3 and
				is_equal_approx(float(stats.get("best_seconds", -1.0)), float(stage.seconds)),
				id + ": duración y tres llaves en el perfil recargado")
			_check(not recovered.is_completed("world_07_boss") and ResourceLoader.exists(
				ForestAdventureCatalog.scene_for("world_07_boss", recovered), "PackedScene"),
				id + ": jefe accesible sin simular victoria de jefe")
		_check(paused_in_flight and stops == 2, id + ": pausa en vuelo y ambos faroles")
		print("%s · pico %.1f px/s · salud final %d/3 · pausa %s" % [id, peak_speed, hero.health, paused_in_flight])
		print("%s · %d vuelos y %d ramas bajas /%d cruces · %.1f %% de tramo aéreo histórico · %.1f s simulados" %
			[id, visits, low_visits, flight.crossings.size(), 100.0 * span_air / stage.DEFINITION.goal.x, stage.seconds])
		var flight_ratio := flight_seconds / maxf(0.01, route_seconds)
		print("%s · %.1f %% de tiempo de navegación aérea (%.2f/%.2fs, sin pausa)" % [id, 100.0 * flight_ratio, flight_seconds, route_seconds])
		if solved:
			if lower_route:
				_check(low_visits == forks.size() and low_visits >= 2 and flight_ratio < 0.40, id + ": todas las alternativas terrestres y menos tiempo de vuelo")
			else:
				_check(flight_ratio >= 0.35 and flight_ratio <= 0.45, id + ": objetivo 40% vuelo/60% plataforma (±5 puntos)")
				if stage.has_meta(&"campaign_expansion_v4"):
					var baseline:float=([143.9,229.5,166.4] if tick_rate==30 else [144.8,228.7,165.5])[n-1]
					var added:float=stage.seconds-baseline
					print("CIELO V4 "+id+" ampliación=%.2fs"%added)
					_check(added>=105.0 and added<=135.0,id+" duración ampliada 105–135s frente a base")
		await AUDIO.flush(self)
		current_scene = null
		game.queue_free()
		paused = false
		await _step(4)
	for ending in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + ending)
	await AUDIO.flush(self)
	print("ISLAS DEL CIELO · FAUNA V5 VIVA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _walk(at: float) -> bool:
	for i in 1500:
		if stage.completed:
			return true
		if hero.dead:
			break
		_guide(at)
		if hero.is_on_floor():
			var direction := signf(at - hero.position.x)
			var expansion:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
			if hero.position.x>=float(expansion.get("start",INF))-15 and absf(at-hero.position.x)>90:
				var ahead:=hero.position+Vector2(direction*83.0,-6.0)
				var query:=PhysicsRayQueryParameters2D.create(ahead,ahead+Vector2(0,112),1,[hero.get_rid()])
				var hit:=stage.get_world_2d().direct_space_state.intersect_ray(query)
				var wall:=PhysicsRayQueryParameters2D.create(hero.position-Vector2(0,52),hero.position+Vector2(direction*49,-52),1,[hero.get_rid()])
				var ankle:=PhysicsRayQueryParameters2D.create(hero.position-Vector2(0,3),hero.position+Vector2(direction*49,-3),1,[hero.get_rid()])
				if hit.is_empty() or hit.position.y>hero.position.y+39.0 or not stage.get_world_2d().direct_space_state.intersect_ray(wall).is_empty() or not stage.get_world_2d().direct_space_state.intersect_ray(ankle).is_empty():
					hero.controls.request_tap_jump()
			for foe in stage.enemies:
				if not is_instance_valid(foe) or not foe.active or not foe._point_visible(foe._source()):
					continue
				var gap := foe.position - hero.position
				if direction * gap.x > 0.0 and absf(gap.x) < 154.0 and absf(gap.y) < 88.0 and absf(at - hero.position.x) > 40.0:
					hero.controls.request_tap_jump()
					break
		if not hero.is_on_floor() and hero.is_on_wall() and hero.jumps_used==1 and hero.velocity.y>-100.0 and absf(at-hero.position.x)>90:
			var expansion:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
			if hero.position.x>=float(expansion.get("start",INF)):
				hero.controls.request_tap_jump()
		await _step(1)
		if absf(hero.position.x - at) < 9 and (hero.is_on_floor() or stage.completed):
			hero.controls.set_virtual_axis(0)
			return true
	hero.controls.set_virtual_axis(0)
	print("No se alcanzó %.1f desde %s; suelo=%s muerto=%s" % [at, hero.position, hero.is_on_floor(), hero.dead])
	return false


func _guide(at: float) -> void:
	var ahead := at - (hero.position.x + hero.velocity.x * 0.14)
	hero.controls.set_virtual_axis(clampf(ahead / 32.0, -1.0, 1.0))


func _hold(wanted: bool) -> void:
	if not wanted:
		hero.controls.set_virtual_action(&"jump", false)
	else:
		# La reapertura en el aire no finge un segundo salto. Emula el
		# canal sostenido independiente que usa el mando táctil clásico.
		hero.controls.touch_jump_held = true
		return
	hero.controls.touch_jump_held = false


func _fly(index: int) -> bool:
	var gap: Vector2 = flight.crossings[index]
	if not await _walk(gap.x - 57.0):
		return false
	var original_x := hero.position.x
	var landed_x := gap.y + 92.0
	var sustained := 0
	var at_rock := -1
	var blockers: Array = flight.obstructions[index]
	var steering_end := minf(landed_x, stage.DEFINITION.goal.x - 290.0)
	var relay = flight.relays.get(index)
	var starting_launches := int(relay.launch_count) if is_instance_valid(relay) else 0
	var boarded_sail := false
	var dropped_leeward := false
	var carried := 0
	var evading: BiomeEnemy
	var recovering_height := false
	hero.controls.request_tap_jump()
	_hold(true)
	for tick in 1850:
		if hero.dead:
			break
		var aim := steering_end
		var keep := hero.position.x < gap.y - 20.0
		var position := hero.position
		for slot in blockers.size():
			var obstacle: Rect2 = blockers[slot]
			if position.x < obstacle.position.x - 290.0 or position.x > obstacle.end.x + 38:
				continue
			at_rock = slot
			if obstacle.position.y < 340.0:
				if position.x < obstacle.position.x + 15.0 and position.y < obstacle.end.y + 108.0:
					aim = obstacle.position.x - 66.0
					keep = false
				elif position.x <= obstacle.end.x + 23.0:
					# Reabrir al entrar en la garganta frena la caída sin
					# dejarnos subir contra el techo.
					keep = true
			else:
				if position.x < obstacle.position.x - 23.0 and position.y > obstacle.position.y - 11.0:
					aim = obstacle.position.x - 86.0
				keep = true
			break
		if flight.fronts.has(index):
			var front: Rect2 = flight.fronts[index]
			dropped_leeward = dropped_leeward or (not keep and front.grow(110.0).has_point(position))
		if is_instance_valid(relay):
			if relay.carries(hero) and relay.launch_count == starting_launches:
				boarded_sail = true
				carried += 1
				# El centro es un refugio físico. Si el Cometín de esa vela
				# muestra su gesto o está llegando, espera bajo el mástil;
				# solo tras pasar, camina al borde para tomar la ráfaga.
				# Esto usa la pose/posición visible, no la curva futura.
				var danger := false
				for foe in stage.enemies:
					if is_instance_valid(foe) and foe.active and foe.get("relay") == relay and foe._point_visible(foe._source()):
						if foe.action in [BiomeEnemy.Action.TELL, BiomeEnemy.Action.STRIKE]:
							danger = true
							break
				_hold(false)
				_guide(relay.position.x + (0.0 if danger else 72.0))
				await _step(1)
				continue
			elif relay.launch_count == starting_launches:
				var deck: Vector2 = relay.position
				aim = deck.x
				keep = absf(position.x - deck.x) > 160.0
				if not keep and position.y > deck.y + 15.0 and hero.jumps_used < 2:
					hero.controls.request_tap_jump()
		# Si una criatura visible se interpone en el planeo,
		# bajar brevemente soltando la cometa y reabrir al pasar por debajo.
		# Esquiva por su cuerpo presente, no por una ruta interna.
		if keep and not hero.is_on_floor():
			if is_instance_valid(evading):
				var separation := hero.position.y - evading.position.y
				if not evading.active or evading.position.x < hero.position.x - 75.0 \
						or separation >= 120.0 or hero.position.y >= 614.0:
					evading = null
				else:
					keep = false
			if keep and not is_instance_valid(evading):
				for foe in stage.enemies:
					if not is_instance_valid(foe) or not foe.active or not foe.is_flyer() or not foe._point_visible(foe._source()):
						continue
					var offset: Vector2 = foe._source() - (hero.position - Vector2(0, 44.0))
					if offset.x > -22.0 and offset.x < 140.0 and offset.y > -66.0 and offset.y < 72.0:
						# Si el propio cuerpo impide avanzar, sostener una esquiva
						# hasta pasar debajo; en el resto, descenso breve histórico.
						if hero.is_on_wall() and absf(hero.velocity.x) < 30.0 and hero.position.y < 555.0 and hero.position.x < gap.y - 180.0:
							evading = foe
							keep = false
						elif hero.position.y < 520.0:
							keep = false
						if not keep:
							break
		# Si la esquiva deja a Diego bajo la cota de llegada, no sueltes
		# Salto y te estrelles bajo la isla. El jugador puede frenar en la
		# última columna visible y subir antes de salir hacia el borde.
		if not is_instance_valid(relay) and blockers.is_empty() and not flight.fronts.has(index) and not hero.is_on_floor():
			var landing_y: float = flight.crossing_arrivals[index].y
			if hero.position.x >= gap.y - 290.0 and hero.position.x < gap.y + 6.0 and hero.position.y > landing_y - 40.0:
				recovering_height = true
			if recovering_height:
				if hero.position.y <= landing_y - 108.0:
					recovering_height = false
				else:
					var last_x := gap.x
					for vent: Rect2 in flight.jets[index]:
						var x := vent.get_center().x
						if x < gap.y - 45.0 and x > last_x:
							last_x = x
					aim = last_x
					keep = true
		# V2: si Diego aterrizó sobre el macizo superior, puede volver a
		# despegar con un toque, igual que desde cualquier isla real.
		if keep and hero.is_on_floor() and position.x>gap.x and position.x<gap.y:
			var independent: Array = stage.get_meta(&"campaign_fork_routes_v2",[])
			for fork:Dictionary in independent:
				if fork.start.x<position.x and fork.merge.x>position.x:
					hero.controls.request_tap_jump()
					break
		_hold(keep)
		_guide(aim)
		# Si aterrizó sobre el comienzo de la isla y el escalón de la
		# llave frena el paso, una pulsación normal permite subirlo. No
		# empujar treinta segundos contra la pared de una repisa.
		if hero.is_on_floor() and hero.is_on_wall() and hero.position.x >= gap.y and hero.position.x < landed_x:
			hero.controls.request_tap_jump()
		await _step(1)
		if flight.opened and not hero.is_on_floor():
			sustained += 1
			peak_speed = maxf(peak_speed, absf(hero.velocity.x))
			if not paused_in_flight and index == 0:
				game._toggle_pause()
				var before := hero.position
				var clock_before: float = flight.clock
				var stage_before: float = stage.seconds
				for pause_tick in 12:
					await process_frame
				paused_in_flight = paused and hero.position == before and flight.clock == clock_before and stage.seconds == stage_before
				game._resume()
		if hero.is_on_floor() and hero.position.x >= gap.y + 22.0:
			_hold(false)
			hero.controls.set_virtual_axis(0)
			var exercise: bool = (not is_instance_valid(relay) or (boarded_sail and relay.linked and carried >= ceili(0.20 * tick_rate)
				and relay.launch_count > starting_launches and relay.last_launch_direction > 0.0)) \
				and (not flight.fronts.has(index) or dropped_leeward)
			if is_instance_valid(relay):
				print("  VELA %d · apoyo %d ticks, ráfagas %d, lanzamiento hacia derecha %s" %
					[index, carried, relay.gust_count, relay.last_launch_direction > 0.0])
			return exercise and sustained >= ceili((1.70 if is_instance_valid(relay) else 115.0 / 60.0) * tick_rate) and hero.position.x - original_x >= gap.y - gap.x
	_hold(false)
	print("Vuelo detenido en %s para %s, contacto=%s y bloque=%d, apoyo=%s" %
		[hero.position, gap, hero.is_on_wall(), at_rock, hero.is_on_floor()])
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		print("CONTACTO ",hit.get_collider()," ",hit.get_normal())
	for e in stage.enemies:
		if is_instance_valid(e) and e.active and e.global_position.distance_to(hero.position) < 220.0:
			print("CERCA ",e.kind,"#",e.spawn_index," ",e.global_position," acción ",e.action," visto ",e.get("reactive_seen")," dominio ",e.get("reactive_domain"))
	return false


func _key(slot: int) -> bool:
	var at := stage.level_keys[slot].position
	if slot in stage.collected_keys:
		return true
	var supports: Array[Rect2] = []
	for tile in stage.DEFINITION.raised_platforms:
		if tile.position.x >= at.x - 156.5 and tile.end.x <= at.x + 63.0 and tile.position.y >= at.y + 47.0:
			supports.append(tile)
	supports.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y > b.position.y)
	if supports.is_empty() or not await _walk(supports[0].get_center().x):
		return false
	for tile in supports:
		if slot in stage.collected_keys:
			return true
		if hero.position.y <= tile.position.y + 2.0:
			continue
		var obtained := false
		hero.controls.request_tap_jump()
		for i in ceili(95.0 / 60.0 * tick_rate):
			_guide(tile.get_center().x)
			await _step(1)
			if slot in stage.collected_keys:
				return true
			if i > ceili(5.0 / 60.0 * tick_rate) and hero.is_on_floor():
				obtained = hero.position.y - tile.position.y < 3.0
				break
		if not obtained:
			print("Escalera llave %d: %s vs %s" % [slot, hero.position, tile])
			return false
	return slot in stage.collected_keys


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		if not paused and is_instance_valid(hero) and is_instance_valid(flight) and not hero.dead and not stage.completed:
			var dt := 1.0 / float(Engine.physics_ticks_per_second)
			route_seconds += dt
			if not crossing_low and not hero.is_on_floor():
				for pair: Vector2 in flight.crossings:
					if hero.position.x > pair.x and hero.position.x < pair.y:
						flight_seconds += dt
						break
		if is_instance_valid(hero) and prior_health != hero.health:
			var near: Array[String] = []
			for e in stage.enemies:
				if is_instance_valid(e) and e.active and e.global_position.distance_to(hero.global_position) < 270.0:
					near.append("%s#%d %s %.0f %s" % [e.kind, e.spawn_index, e.position, e.global_position.distance_to(hero.global_position), e.action])
			print("SALUD ",prior_health,"->",hero.health," Diego ",hero.position," vecinos ",near," muertos ",hero.dead)
			prior_health = hero.health


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error(label)
	return ok

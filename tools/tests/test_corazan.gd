extends "res://tools/tests/test_forest_route.gd"
## V9 · Entrada pública, evasiones en seco, dos ruedas submarinas y
## un impacto real en seco y dos tomas. Camino completo sin recolocar a Diego.

const SCENE := preload("res://game/boot/coral_boss.tscn")
const MENU := preload("res://game/boot/coral_adventures.tscn")
const ID := "world_02_boss"
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var boss: CorazanBoss
var arena: CoralBossStage
var wins := 0
var rate := 60.0
var compact := false
var path: String
var capture_dir := ""


func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds * rate))


func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	var requested := OS.get_environment("CORAZAN_RATE")
	if not requested.is_empty():
		Engine.physics_ticks_per_second = int(requested)
	rate = float(Engine.physics_ticks_per_second)
	compact = OS.has_environment("CORAZAN_COMPACT")
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	capture_dir = OS.get_environment("CORAZAN_CAPTURE_DIR")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
	path = "user://corazan-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(path)
	check(not ForestAdventureCatalog.scene_for(ID, progress).is_empty(), "Corazán disponible con perfil nuevo")
	check(not progress.is_completed(ID), "Acceso sin registrar una victoria")
	progress.record_completion("world_02_level_03", {})
	check(ForestAdventureCatalog.next_after("world_02_level_03", progress) == SCENE.resource_path, "2-3 conduce a Corazán")
	var menu: ForestAdventureMenu = MENU.instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await step(5)
	check(menu.level_buttons.size() == 4, "Cuarto acceso al guardián")
	menu.level_buttons[3].pressed.emit()
	await step(8)
	main = current_scene
	if not check(main != null and main.stage is CoralBossStage, "Selector entra en la arena real"):
		quit(1)
		return
	await CLEANUP.flush(self)
	main.queue_free()
	await step(4)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = progress
	stage = main.stage
	arena = stage
	hero = main.player
	boss = arena.boss
	boss.defeated.connect(func(): wins += 1)
	main.settings.left_handed = compact
	main.settings.gesture_scale = 1.0
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.full_jump = true
	await step(8)
	check(hero.swim_water == null and hero.is_on_floor() and not arena.pool.sealed
		and arena.pool.surface_landings.size() == 4, "Inicio seco y cuatro plataformas de superficie")
	check(arena.pool.floor_y() == arena.DEFINITION.ground_sections[0].position.y, "Fondo real de agua")
	await _capture("01-entrada-seca")
	check(arena.checkpoint_positions().is_empty() and not main._keys_card.visible, "Arena independiente sin faroles ni llaves")
	check(arena.pine_stations.size() == 2 and arena.object_stations.size() == 1
		and not arena.pine_stations[0].aquatic and not arena.pine_stations[1].aquatic,
		"Tres puestos básicos renovables, secos y sin colección")
	check(boss.maximum_health == 1 and not boss.has_method("receive_stomp"), "Dos fases y un impacto, nunca por pisotón")
	check(boss.actor.is_inside_tree(), "Atlas raster conservado")
	var time: float = boss.elapsed
	paused = true
	await step(ticks(0.5))
	check(is_equal_approx(time, boss.elapsed), "Pausa congela la secuencia")
	paused = false
	check(await _wait_state(CorazanBoss.State.CLAW_WARNING, 4.0), "Primera amenaza de superficie")
	var bounds := boss.warning_bounds()
	await _capture("02-aviso-pinza")
	check(bounds.position.y < CoralBossStage.SURFACE_Y and not boss.valve_latched, "Pinza baja y válvula cerrada")
	# Ataque real contra un jugador que no hace nada. No se debe escudar
	# por estar fuera del agua como en el antiguo combate.
	check(await _wait_state(CorazanBoss.State.BELL_WARNING, 6.0) and hero.health == 2, "La pinza sí alcanza a Diego inmóvil en seco")
	hero._die()
	main._resume()
	await step(4)
	check(not hero.dead and hero.swim_water == null and boss.health == 1 and not boss.valve_latched
		and arena.pool.flow_bands.is_empty() and boss.state == CorazanBoss.State.INTRO, "Reintento limpia bomba, amenaza y munición")
	# Contrastar la coraza cerrada mediante un impacto físico aislado,
	# con el mismo toque de recoger/lanzar. Después reiniciar la arena.
	await _closed_armor_fixture()
	arena.respawn_player()
	await step(4)
	await _wet_armor_fixture()
	arena.respawn_player()
	await step(4)
	check(not boss.valve_latched and arena.pool.flow_bands.is_empty() and not arena.pump_art[0].latched,
		"Reinicio tras abrir realmente la bomba restaura toda la hidráulica")
	var victory_start := arena.seconds
	var hp := hero.health
	check(await _evade_chain(), "Salta pinza y onda sin recibir daño")
	check(hero.health == hp and boss.state == CorazanBoss.State.VALVE and boss.health == 1,
		"Dos ataques esquivados no abren todavía la perla")
	await _action(0.16)
	check(boss.state == CorazanBoss.State.VALVE and not boss.valve_latched, "Acción desde la cornisa no gira rueda sumergida")
	# Intento auténtico de lanzar contra caparazón cerrado, antes de bucear:
	# el objeto puede soltarse pero no daña la perla.
	if not await _solve_valve():
		await _finish_v9()
		return
	if not await _actual_shot(0):
		await _finish_v9()
		return
	check(wins == 0 and not arena.completed and boss.health == 0, "Romper el único cierre no concede la victoria")
	if not check(await _evade_chain(), "Esquiva la segunda cadena en seco"):
		await _finish_v9()
		return
	check(boss.combat_phase() == 2 and not boss.valve_latched and arena.pool.flow_bands.is_empty()
		and not boss._wave_from_right and boss._wave_countered and not boss._wave_contact,
		"La segunda fase invierte el frente y exige una válvula distinta")
	if not await _solve_valve():
		await _finish_v9()
		return
	for i in 3:
		var target: Vector2 = boss.ROUTE[i] + Vector2(0, 60)
		for frame in ticks(6.0):
			if boss.passed > i or boss.state == CorazanBoss.State.RELEASE:
				break
			hero.controls.set_virtual_swim_direction(((target - hero.position) / 30.0).limit_length())
			await step(1)
		hero.controls.set_virtual_swim_direction(Vector2.ZERO)
		check(boss.passed > i or boss.state == CorazanBoss.State.RELEASE, "Nado real por tramo %d" % (i + 1))
		await _capture("04-ruta-%d" % i)
		if i == 0:
			paused = true
			var before := boss.elapsed
			await step(ticks(0.55))
			check(is_equal_approx(before, boss.elapsed) and boss.passed == 1, "Pausa conserva la primera toma")
			paused = false
	check(hero.held_object == null and boss.state == CorazanBoss.State.RELEASE, "Manos libres invierten la corriente")
	await step(ticks(2.2))
	boss.skip_sequence()
	check(wins == 1 and arena.completed and progress.is_completed(ID), "Victoria única guardada sin repetir las aventuras")
	print("Duración desde reinicio de victoria: %.2f segundos" % (arena.seconds - victory_start))
	await _capture("05-victoria")
	check(not hero.dead and hero.health == hero.maximum_health, "Recorrido de victoria sin recolocaciones ni inmunidad artificial")
	await step(ticks(2.0))
	check(wins == 1 and main._next_level_button.visible, "Victoria ofrece continuar a Ruinas")
	await _finish_v9()


func _closed_armor_fixture() -> void:
	# Colocación de sonda, separada del recorrido de victoria.
	hero.respawn(Vector2(854.0, CoralBossStage.SHOT_LANE_Y))
	await step(5)
	var item := arena.object_stations[0]
	var contacts: Array[Node] = []
	item.hit_target.connect(func(target: Node): contacts.append(target), CONNECT_ONE_SHOT)
	await _action(0.37)
	check(hero.held_object == item, "Recogida real de prueba antes de abrir")
	await _action(0.68)
	check(contacts.has(boss) and boss.health == boss.maximum_health and not boss.valve_latched,
		"El tiro seco toca la coraza cerrada pero no resta salud")


func _wet_armor_fixture() -> void:
	# Sonda aparte: abre una rueda por Acción y aterrizaje real. Un
	# proyectil mojado debe tocar la carcasa sin causar daño, aun abierta.
	if not check(await preload("res://tools/tests/corazan_fixture_driver.gd").open_from_fixture(self, arena, hero),
			"La sonda de tiro mojado abre la perla mediante la válvula"):
		return
	hero.respawn(Vector2(854, CoralBossStage.SHOT_LANE_Y))
	hero.invulnerability = 99
	await step(6)
	var item := arena.object_stations[0]
	await _action(0.37)
	if not check(hero.held_object == item, "Objeto real para comprobar tiro mojado"):
		return
	for i in ticks(2.0):
		hero.controls.set_virtual_axis(clampf((975.0 - hero.position.x) / 22.0, -1.0, 1.0))
		if hero.swim_water == arena.pool:
			break
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	var at := Vector2(973, 546)
	for i in ticks(2.0):
		hero.controls.set_virtual_swim_direction(((at - hero.position) / 28.0).limit_length())
		if hero.position.distance_to(at) < 10.0:
			break
		await step(1)
	var aim := (boss.pearl_position() - (hero.position + Vector2(0, -60))).normalized()
	hero.controls.set_virtual_swim_direction(aim)
	await step(ticks(0.12))
	var touched: Array[Node] = []
	item.hit_target.connect(func(target: Node): touched.append(target), CONNECT_ONE_SHOT)
	# Entrada virtual de Acción preserva la dirección diagonal, equivalente
	# a mantener el pulgar de movimiento durante la pulsación.
	hero.controls.set_virtual_action(&"grab_throw", true)
	await step(1)
	hero.controls.set_virtual_action(&"grab_throw", false)
	await step(ticks(0.8))
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	check(touched.has(boss) and item._thrown_wet and boss.health == boss.maximum_health
		and boss.state == CorazanBoss.State.OPEN, "El proyectil mojado contacta perla abierta sin restar salud")
	for i in ticks(8.0):
		if boss.state != CorazanBoss.State.OPEN:
			break
		await step(1)
	check(boss.valve_latched and boss.health == boss.maximum_health and boss.state != CorazanBoss.State.OPEN,
		"Perder el turno no pierde el mecanismo; vuelve otra cadena")


func _wait_state(wanted: int, duration: float) -> bool:
	for i in ticks(duration):
		if boss.state == wanted:
			return true
		await step(1)
	return false


func _evade_chain() -> bool:
	# La evasión anticipa la llegada del frente que se ve en cámara.
	# La misma maniobra funciona antes y después de la mitad de salud.
	var events := 0
	var last := -1
	var jumped := false
	var previous_health := hero.health
	for i in ticks(20.0):
		if hero.dead:
			break
		if hero.health != previous_health:
			print("Daño durante evasión: estado=", boss.state, " segundos=", boss.elapsed,
				" Diego=", hero.position, " pinza=", boss.position, " onda=", boss.wave_x)
			previous_health = hero.health
		if boss.state in [CorazanBoss.State.VALVE, CorazanBoss.State.RETURN, CorazanBoss.State.OPEN]:
			print("Evasiones activas: ", events, " salud ", hero.health)
			return hero.health == hero.maximum_health
		if boss.state != last:
			last = boss.state
			if boss.state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.BELL_WARNING]:
				jumped = false
		if hero.is_on_floor() and not jumped:
			var until := INF
			if boss.state in [CorazanBoss.State.CLAW, CorazanBoss.State.CLAW_WARNING]:
				var entry_x := hero.position.x + 66.0 + 19.0
				var contact_time := 0.0
				for sample in 128:
					contact_time = boss._charge_time() * float(sample) / 127.0
					var x := lerpf(CoralBossStage.BOSS_DOCK.x, CorazanBoss.CHARGE_END_X,
						smoothstep(0.0, boss._charge_time(), contact_time))
					if x <= entry_x:
						break
				until = contact_time - boss.elapsed if boss.state == CorazanBoss.State.CLAW \
					else contact_time + boss._warning_time() - boss.elapsed
			elif boss.state == CorazanBoss.State.WAVE:
				until = (absf(boss.wave_x - hero.position.x) - 48.0) / (478.0 if boss.combat_phase() == 2 else 422.0)
			if until >= -0.02 and until <= 0.23:
				_tap(&"jump")
				events += 1
				jumped = true
		await step(1)
	return false


func _solve_valve() -> bool:
	var valve := boss.valve_position()
	var index := boss.combat_phase()
	if not check(boss.state == CorazanBoss.State.VALVE and not arena.pool.flow_bands.size(),
			"Bomba %d espera bajo agua" % index):
		return false
	# Desde cada cornisa próxima, caminar por su borde real y zambullirse.
	for i in ticks(8.0):
		if hero.swim_water == arena.pool:
			break
		hero.controls.set_virtual_axis(clampf((valve.x - hero.position.x) / 22.0, -1.0, 1.0))
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	if not check(hero.swim_water == arena.pool, "Entra al canal por el hueco físico de la bomba %d" % index):
		return false
	var feet := valve + Vector2(0, 49.0)
	for i in ticks(6.0):
		var difference := feet - hero.position
		hero.controls.set_virtual_swim_direction((difference / 28.0).limit_length())
		if difference.length() <= 9.0:
			break
		await step(1)
	if not check((hero.position - feet).length() < 24.0 and hero.swim_water == arena.pool,
			"Alcanza la rueda realmente sumergido %d" % index):
		return false
	var previous := boss.health
	await _action(0.15)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	if index == 2:
		return check(boss.valve_latched and boss.state == CorazanBoss.State.SUCTION and boss.health == previous,
			"La segunda rueda conecta el circuito sin abrir otra ventana de tiro")
	if not check(boss.valve_latched and boss.state == CorazanBoss.State.RETURN and boss.health == previous
			and arena.pool.vertical_current_at(valve.x, valve.y) < -35.0, "Rueda %d abre chorro y prepara perla sin causar daño" % index):
		return false
	if not capture_dir.is_empty():
		await step(ticks(0.2))
	await _capture("03-bomba-%d" % index)
	var time := boss.elapsed
	var turn: float = arena.pump_art[index - 1]._turn
	paused = true
	await step(ticks(0.33))
	check(is_equal_approx(time, boss.elapsed) and is_equal_approx(turn, arena.pump_art[index - 1]._turn),
		"La pausa congela rueda y estado de retorno")
	paused = false
	return await _reach_firing_deck()


func _reach_firing_deck() -> bool:
	var target := Vector2(775, CoralBossStage.SHOT_LANE_Y)
	# Nadar debajo de la cornisa y elevarse por su colisión de una cara.
	# Usar una única brazada y, sólo si hace falta tras emerger, doble salto.
	for i in ticks(8.0):
		if hero.swim_water == arena.pool:
			var diff := Vector2(target.x, CoralBossStage.SURFACE_Y + 84.0) - hero.position
			hero.controls.set_virtual_swim_direction((diff / 34.0).limit_length())
			if diff.length() < 12.0:
				break
		else:
			break
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	if hero.swim_water == arena.pool:
		_tap(&"jump")
	for i in ticks(4.0):
		if boss.state == CorazanBoss.State.OPEN:
			break
		if hero.swim_water == null:
			hero.controls.set_virtual_axis(clampf((target.x - hero.position.x) / 20.0, -1.0, 1.0))
			if not hero.is_on_floor() and hero.jumps_used < 2 and hero.position.y >= CoralBossStage.SHOT_LANE_Y:
				_tap(&"jump")
		elif i % ticks(0.72) == ticks(0.72) - 1:
			_tap(&"jump")
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	if capture_dir != "" and boss.health == 1:
		await step(ticks(0.19))
		await _capture("04-perla")
	return check(hero.swim_water == null and hero.is_on_floor() and boss.state == CorazanBoss.State.OPEN,
		"Sale de agua con brazada, pisa cornisa real y empieza la ventana")


func _actual_shot(hit: int) -> bool:
	# Esperar a que un objeto vuelva a su puesto; no reponerlo desde código.
	for i in ticks(3.0):
		if boss.state != CorazanBoss.State.OPEN:
			break
		var candidate: ThrowableObject
		var best := INF
		for item in [arena.pine_stations[1], arena.object_stations[0]]:
			if item.can_be_picked_up() and item.position.y < CoralBossStage.SURFACE_Y:
				var distance: float = absf(item.position.x - hero.position.x)
				if distance < best:
					best = distance
					candidate = item
		if candidate != null:
			for j in ticks(0.9):
				var diff: float = candidate.position.x - hero.position.x
				hero.controls.set_virtual_axis(clampf(diff / 22.0, -1.0, 1.0))
				if absf(diff) < 12.0:
					break
				await step(1)
			hero.controls.set_virtual_axis(0.0)
			await _action(0.37)
			if hero.held_object != null:
				break
		await step(1)
	if not check(hero.held_object != null and hero.swim_water == null,
			"Recoge un objeto seco renovable %d" % (hit + 1)):
		return false
	var object := hero.held_object
	hero.controls.set_virtual_axis(1.0)
	await step(ticks(0.07))
	hero.controls.set_virtual_axis(0.0)
	var health := boss.health
	var serial := object.launch_serial
	await _action(0.9)
	return check(object.launch_serial == serial + 1 and not object._thrown_wet and boss.health == health - 1,
		"Tiro seco real llega a la perla %d (salud anterior %.0f)" % [hit + 1, health])


func _tap(control: StringName) -> void:
	var point: Vector2 = main.touch.control_rect(control).get_center()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 9 if control == &"action" else 10
		event.position = point
		event.pressed = down
		root.push_input(event, true)


func _action(seconds: float) -> void:
	# Pulsación de Acción en su propio lado lógico (también espejo).
	_tap(&"action")
	await step(ticks(seconds))


func _capture(name_: String) -> void:
	if capture_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_png(capture_dir.path_join(name_ + ".png")) != OK:
		failures += 1
		push_error("No se pudo capturar " + name_)


func _finish_v9() -> void:
	await CLEANUP.flush(self)
	if is_instance_valid(main):
		main.queue_free()
	await step(3)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(path + suffix)
	print("CORAZÁN V9 · %d Hz compacto=%s: %d comprobaciones, %d fallos" % [int(rate), compact, checks, failures])
	quit(0 if failures == 0 else 1)

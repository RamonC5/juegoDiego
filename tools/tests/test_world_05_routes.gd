extends "res://tools/tests/test_forest_route.gd"
## Recorre tres rutas en orden: entradas reales, secuencias de pisadas, plataformas y salida.
## Aísla contacto de fauna para medir la ruta (el combate se verifica en otras suites).
## Con el mismo mando virtual reproduce las decisiones y salta físicamente. No mide duración humana.

const CRYSTAL_CROSSING := preload("res://game/features/levels/biomes/crystal_bridge.gd")

var save_path: String
var _alternate := OS.get_environment("CRISTAL_ALTERNATE") == "1"
var _pause_wave_seen := false
var _main_wave_count := 0
var _live := OS.get_environment("CRISTAL_LIVE") == "1"
var _dodges := 0
var _expansion_pause_seen:=false


func _run() -> void:
	root.size = _viewport_size()
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0, true)
	save_path = "user://cuevas-route-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for number in range(1, 4):
		if not await _test_route(number):
			break
		await _close_route()
	if failures == 0:
		await _check_boss_access()
	if is_instance_valid(main):
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)
	paused = false
	await step(4)
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(save_path + ".collection")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CUEVAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _close_route() -> void:
	await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)
	main = null


func _test_route(number: int) -> bool:
	_dodges = 0
	_pause_wave_seen = false
	_main_wave_count = 0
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
	await _configure_inputs()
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
	# Aislamiento geométrico explícito en la pasada de regresión; la
	# pasada viva deja vida, enemigos, sensores y daño originales.
	if not _live:
		hero.health = 2
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false

	var varied: Array = stage.get_meta(&"crystal_route_variation", [])
	if not check(varied.size() == 2, "5-%d instala sus dos sustituciones de recorrido" % number):
		return false
	for i in definition.region_starts.size():
		var x: float = definition.region_starts[i].x
		if stage.has_meta(&"campaign_expansion_v4") and x >= float(stage.get_meta(&"campaign_expansion_v4").start):
			break
		var end: float = definition.region_starts[i + 1].x if i + 1 < definition.region_starts.size() else definition.width
		for farol in stage.checkpoint_positions():
			if farol.x > x and farol.x < end:
				var before_life := hero.health
				if not check(await move_along(farol.x + 45) and stage.active_checkpoint_index == stage.checkpoint_positions().find(farol)
						and hero.health == before_life, "5-%d farol sin curación después de tramo %d" % [number, i]):
					return false
				if not _live:
					var secured := stage.collected_keys.duplicate()
					var checkpoint_position := stage.respawn_position
					stage.respawn_player()
					await step(7)
					if not check(hero.position.distance_to(checkpoint_position) < 10.0 and stage.collected_keys == secured,
							"5-%d reaparición desde el farol real conserva las llaves" % number):
						return false
		for site: Dictionary in varied:
			var entry: Vector2 = site.entry
			if entry.x >= x and entry.x < end:
				if not check(await _pass_site(site), "5-%d %s por ruta %s" % [number, site.id, "alta" if _alternate else "principal"]):
					return false
		# La galería alta del desvío de ecos 5-3 conserva un cristal
		# histórico. Sólo se exige al probar la alternativa.
		if number == 3 and _alternate and i == 4:
			if not check(await _visit_echo_fork(), "5-3 asciende por ambos ecos y recoge el cristal histórico del desvío"):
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
		var independent: Dictionary=stage.get_meta(&"crystal_campaign_forks",{})
		if independent.has("massif") and independent.entry.x>=x and independent.entry.x<end:
			if not check(await _pass_independent(independent,_alternate),"5-%d galería independiente %s"%[number,"alta" if _alternate else "baja"]):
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
					if not await _solve_geode(resonance):
						return check(false, "5-%d alcanza las placas de resonancia desde la ruta" % number)
					if not check(resonance.open, "5-%d abre la geoda con el orden grabado" % number):
						return false
				if not check(await walk_floor(key.x + 16) and stage.collected_keys.size() == definition.key_positions.find(key) + 1,
						"5-%d recoge llave %d sin equipamiento" % [number, definition.key_positions.find(key) + 1]):
					return false
	if not await _pass_expansion():
		return false
	if not check(await move_along(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero,_gate_input_mode()) and stage.completed and main.progress.is_completed(id),
			"5-%d alcanza salida y registra victoria" % number):
		return false
	check(LevelProgress.new(save_path).is_completed(id), "5-%d victoria persiste al recargar" % number)
	check(_pause_wave_seen and _main_wave_count > 0, "5-%d pausa una onda activa, reanudada en el recorrido" % number)
	print("5-%d: %.1f s simulados, %s, ruta %s, puentes=%d, vida=%d, evasiones=%d" % [number, stage.seconds, "fauna viva" if _live else "con combate aislado", "alta" if _alternate else "principal", _main_wave_count, hero.health, _dodges])
	await _finish_inputs()
	return true



func _viewport_size() -> Vector2i:
	return Vector2i(1280,720)


func _configure_inputs() -> void:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	await step(2)


func _finish_inputs() -> void:
	_input_clear()


func _input_axis(value: float) -> void:
	hero.controls.set_virtual_axis(value)


func _input_jump() -> void:
	hero.controls.request_tap_jump()


func _input_clear() -> void:
	hero.controls.clear_virtual()


func _input_down(pressed: bool) -> void:
	hero.controls.set_virtual_action(&"crouch", pressed)


func _observe_enemies(difference: float) -> void:
	# La evasión observa cuerpos/avisos existentes. No escribe posición,
	# salud, invulnerabilidad, reloj, máscara ni estado del enemigo.
	for enemy in stage.enemies:
		if not is_instance_valid(enemy):
			continue
		var e := enemy as BiomeEnemy
		if e == null or not e.active or e.entrance_progress < 0.3:
			continue
		var offset := e.global_position-hero.global_position
		var ahead := offset.x*signf(difference)
		var normal_jump := hero.is_on_floor() and ahead>24.0 and ahead<174.0 and offset.y > -35.0 and offset.y<115.0
		var high_jump := not hero.is_on_floor() and hero.jumps_used<2 and hero.velocity.y > -20.0 and e._height>=60.0 and ahead>-12.0 and ahead<125.0 and offset.y<e._height+22.0 and offset.y>-35.0
		# La línea de carga ya está anunciada: saltar cuando se acerca el
		# cuerpo, en lugar de anticipar un estado de daño futuro invisible.
		var tell := e.action==BiomeEnemy.Action.TELL and e.kind=="geodin" and hero.is_on_floor() and ahead>20.0 and ahead<205.0 and absf(offset.y)<35.0
		if normal_jump or high_jump or tell:
			_input_jump()
			_dodges+=1
			break



func cross_crystal(bridge: CRYSTAL_CROSSING, direction: int, exit_x: float) -> bool:
	if not is_instance_valid(bridge):
		return false
	var near := bridge.position.x - 76.0 if direction == 1 else bridge.definition.bridge_rect.end.x + 76.0
	if not await move_along(near):
		return false
	# El ensayo focal puede haber elegido manualmente el arco antes
	# de llamar al conductor. Mantener la elección ya física.
	var chose_high := bridge.upper_branch or _alternate
	if _alternate and bridge.crossing == CRYSTAL_CROSSING.Crossing.FORK:
		_input_down(true)
		await step(7)
		_input_clear()
		await step(2)
	if not _pause_wave_seen and bridge.wave_age >= 0.0:
		var age := bridge.wave_age
		var offsets := bridge._shape_offsets.duplicate()
		paused = true
		await step(20)
		_pause_wave_seen = check(is_equal_approx(bridge.wave_age, age) and offsets == bridge._shape_offsets,
			"El eco y sus apoyos físicos se congelan durante la pausa")
		paused = false
	if bridge.crossing == CRYSTAL_CROSSING.Crossing.FORK and not check(bridge.upper_branch==chose_high,
		"Puente: dirige el eco por la cota elegida"):
		return false
	_main_wave_count += 1
	if bridge.crossing == CRYSTAL_CROSSING.Crossing.WAVE:
		var reception := bridge.reception_index()
		var at := bridge.position.x+bridge.piece_rects[reception].get_center().x
		if not await move_along(at):
			return false
		if not check(bridge.pulse_count==2,"La primera recepción física emite el segundo pulso"):
			return false
		return await move_along(exit_x)
	var order := range(0, bridge.decks.size()) if direction > 0 else range(bridge.decks.size() - 1, -1, -1)
	for index: int in order:
		var deck := bridge.decks[index]
		if not await _jump_crystal(bridge.position.x + bridge.piece_rects[index].get_center().x, deck):
			return false
		if index==bridge.reception_index():
			for wait in 56:
				if bridge.pulse_count==2:
					break
				await step(1)
			if not check(bridge.pulse_count==2 and bridge.pinned,
					"Recepción elevada: el apoyo queda fijado al emitir el segundo pulso"):
				return false
	return await move_along(exit_x)


func _jump_crystal(x: float, collider: CollisionShape2D) -> bool:
	# La segunda nota sólo nace al apoyar el pie: no avanzar si
	# el casco del cristal todavía no tiene soporte físico.
	for wait in 56:
		if not collider.disabled:
			break
		await step(1)
	if collider.disabled:
		print("CRISTAL SIN ACTIVAR: destino ", x, " pie=", hero.position)
		return false
	_input_jump()
	var airborne := false
	for frame in 110:
		var distance := x - hero.position.x - hero.velocity.x * absf(hero.velocity.x) / 4100.0
		_input_axis(clampf(distance / 31.0, -0.91, 0.91))
		await step(1)
		airborne = airborne or not hero.is_on_floor()
		if hero.dead:
			break
		if airborne and hero.is_on_floor():
			for i in hero.get_slide_collision_count():
				if hero.get_slide_collision(i).get_collider() == collider.get_parent() and absf(hero.position.x - x) <= 42.0:
					_input_clear()
					return true
			break
	_input_clear()
	print("SALTO CRISTAL: destino ", x, " pie=", hero.position, " soporte=", collider.get_parent())
	return false


func move_along(x: float, limit: int = 1700) -> bool:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for frame in limit:
		if stage.completed:
			return true
		if hero.dead:
			break
		var difference := x - hero.position.x
		if absf(difference) < 8.0 and absf(hero.velocity.x) < 35.0:
			_input_clear()
			await step(7)
			if not hero.dead and absf(x - hero.position.x) < 8.0:
				return true
			continue
		var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
		_input_axis(clampf((difference - brake) / 27.0, -1.0, 1.0))
		if _live and absf(difference)>160.0:
			_observe_enemies(difference)
		await step(1)
	_input_clear()
	print("CAMINAR CRISTAL: destino ", x, " pie=", hero.position)
	return false


func jump_to(x: float, floor_y: float) -> bool:
	# Salto/doble impulso con inercia real y llegada comprobada en X/Y.
	# Hasta tres intentos físicos; nunca teletransporta ni ignora muros.
	_input_clear()
	for wait in 100:
		if hero.dead:
			return false
		if hero.is_on_floor():
			break
		await step(1)
	if not hero.is_on_floor():
		return false
	for attempt in 3:
		if absf(hero.position.x-x) < 24.0 and absf(hero.position.y-floor_y) < 4.0 and hero.is_on_floor():
			return true
		var airborne := false
		var doubled := false
		_input_jump()
		for frame in 140:
			var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
			_input_axis(clampf((x-hero.position.x-brake) / 27.0, -1.0, 1.0))
			await step(1)
			airborne = airborne or not hero.is_on_floor()
			if hero.dead or (airborne and hero.is_on_floor()):
				break
			if frame >= 15 and not doubled and airborne and hero.velocity.y > -100.0 and (absf(x-hero.position.x) > 105.0 or hero.position.y > floor_y-16.0):
				_input_jump()
				doubled = true
		_input_clear()
		if hero.is_on_floor() and absf(hero.position.x-x) < 32.0 and absf(hero.position.y-floor_y) < 4.0:
			return true
		if hero.dead or not hero.is_on_floor():
			break
	print("SALTO DE RUTA CRISTAL: destino ", Vector2(x,floor_y), " pie=", hero.position)
	return false


func _solve_geode(room: CrystalCaves) -> bool:
	# La alternativa vuelve a leer el orden explícitamente, falla la nota
	# final y repite la pista desde el atril real, nunca desde un setter.
	if _alternate and room.has_method("pad_point"):
		for i in range(room.sequence.size()-1):
			if not await _press_geode_note(room,room.sequence[i]):
				return false
			if room.progress!=i+1:
				return false
		var final_note: int = room.sequence[-1]
		var wrong := (final_note+1) % (2 if room.sequence.size()==2 else 3)
		# Soltar físicamente la placa anterior aunque se elija esa misma
		# figura equivocada; no cuenta quedarse encima de ella.
		if wrong==room.sequence[-2]:
			var local: Vector2 = room.call("pad_point",wrong)
			if not await move_along(room.position.x+local.x-65.0):
				return false
		var before := int(room.get("replay_count"))
		if not await _press_geode_note(room,wrong):
			return false
		if not check(not room.open and room.progress<room.sequence.size() and int(room.get("pulse_count"))<=1,
			"Geoda: falla la última figura sin abrir ni apilar ondas"):
			return false
		if not await move_along(room.position.x-585.0):
			return false
		await step(48)
		if not check(int(room.get("replay_count"))>before and not room.open,
			"Geoda: repite pista desde el atril pisado"):
			return false
	for i in range(room.progress,room.sequence.size()):
		if not await _press_geode_note(room, room.sequence[i]):
			return false
		if room.progress!=i+1:
			return false
	return room.open


func _press_geode_note(room: CrystalCaves, note: int) -> bool:
	var relative := Vector2(CrystalCaves.PAD_X[note], 0)
	if room.has_method("pad_point"):
		relative = room.call("pad_point", note)
	var at := room.position + relative
	if at.y < 595.0:
		if absf(at.x-hero.position.x)>225.0:
			# Llegar por el pasillo antes de saltar. Detenerse entre las
			# dos marcas evita pulsar una nota no elegida.
			var approach := at.x - signf(at.x-hero.position.x)*86.0
			if not await move_along(approach):
				return false
		if not await jump_to(at.x, at.y) or not await move_along(at.x):
			return false
	else:
		if not await move_along(at.x):
			return false
		for tick in 90:
			if hero.is_on_floor() and absf(hero.position.y-at.y)<5.0:
				break
			await step(1)
	await step(44)
	return not hero.dead and hero.is_on_floor() and absf(hero.position.y-at.y)<5.0


func _pass_site(site: Dictionary) -> bool:
	if not await move_along(site.entry.x):
		return false
	if not _alternate:
		match site.id:
			&"mica_hendida":
				if not await move_along(16560.0):
					return false
				await step(22)
				if not check(hero.is_on_floor() and absf(hero.position.y-680)<4.0, "Mica: fondo real recuperable"):
					return false
				if not await move_along(16665.0) or not await jump_to(16798.0,636.0) or not await jump_to(16900.0,600.0):
					return false
			&"arco_de_amatista":
				if not await move_along(site.crouch_from):
					return false
				_input_down(true)
				_input_axis(1.0)
				var crossed_low := false
				for tick in 550:
					await step(1)
					if hero.position.x>31065.0 and hero.position.x<31430.0 and hero.crouching and hero.is_on_floor():
						crossed_low = true
					if hero.dead or hero.position.x>site.crouch_to:
						break
				_input_clear()
				if not check(crossed_low and hero.position.x>site.crouch_to, "Arco: cruza agachado bajo colisión real"):
					return false
			&"estratos_gemelos":
				if not await jump_to(14120.0,522.0) or not await move_along(14450.0):
					return false
				await step(15)
				if not await move_along(14590.0) or not await jump_to(14725.0,510.0):
					return false
			&"tridente_de_cuarzo":
				for at: Vector2 in site.lower_steps:
					if not await jump_to(at.x,at.y):
						return false
			_:
				pass
	else:
		if site.id == &"ascenso_diagonal":
			if not await _board_diagonal(site):
				return false
		for at: Vector2 in site.upper_steps:
			if not await jump_to(at.x,at.y):
				return false
			if site.has("crystal_reward") and absf(at.y-site.crystal_reward.y-49.0)<3.0:
				if not await move_along(site.crystal_reward.x):
					return false
				await step(5)
				if site.id==&"arco_de_amatista":
					if not await _collect_common_at("leaf/34680/551", Vector2(31077,301), false):
						return false
	if _alternate and site.has("crystal_reward"):
		if not check(stage.collectibles.any(func(item):return item.crystal and item.position==site.crystal_reward and item.taken),
			"El cristal histórico de la ruta alta se recoge por contacto, no por señal"):
			return false
	if not await move_along(site.exit.x):
		return false
	for wait in 80:
		if hero.is_on_floor() and absf(hero.position.y - site.exit.y)<4.0:
			break
		await step(1)
	return not hero.dead and hero.is_on_floor() and absf(hero.position.y-site.exit.y)<4.0


func _board_diagonal(site: Dictionary) -> bool:
	var lift: ForestMovingPlatform
	for candidate in stage.moving_platforms:
		if candidate.definition.platform_id == site.moving_id:
			lift = candidate
			break
	if not is_instance_valid(lift) or not await move_along(lift.definition.start_position.x):
		return false
	for tick in 850:
		if lift.carries(hero):
			break
		if hero.is_on_floor() and lift.position.distance_to(lift.definition.start_position)<45.0:
			_input_jump()
		await step(1)
	_input_clear()
	if not check(lift.carries(hero), "Geoda diagonal: embarque por contacto físico"):
		return false
	for tick in 870:
		if lift.position.distance_to(lift.definition.end_position)<10.0:
			break
		await step(1)
	return check(lift.carries(hero) and lift.position.distance_to(lift.definition.end_position)<16.0,
		"Geoda diagonal: la plataforma lleva a Diego a la cota superior")


func _visit_echo_fork() -> bool:
	# La bifurcación se puede rectificar desde roca firme: primero se
	# solicita el ramal bajo, luego desde la repisa se dirige el eco alto.
	var fork := stage.get_node_or_null("CrystalEchoFork")
	if fork == null or not stage.has_meta(&"crystal_v2_fork_reward"):
		return false
	var pads: Array = fork.get("pad_points")
	if pads.size()<2:
		return false
	var low: Vector2 = fork.position+pads[0]
	var high: Vector2 = fork.position+pads[1]
	if not await _collect_common_at("leaf/15140/551",Vector2(14320,448),true):
		return false
	if not await move_along(low.x):
		return false
	await step(12)
	if not check(fork.get("pulse_count")==1 and not fork.get("high_route"),
			"Bifurcación: la placa baja elige la vía corta"):
		return false
	if not await move_along(high.x) or not await jump_to(high.x,high.y):
		return false
	for wait in 120:
		await step(1)
	if not check(fork.get("pulse_count")==1 and fork.get("high_route"),
			"Bifurcación: desde placa alta rectifica el primer pulso"):
		return false
	var first := fork.get("first") as Node2D
	var second := fork.get("second") as Node2D
	if not await jump_to(first.global_position.x, first.global_position.y):
		return false
	for tick in 240:
		if float(fork.get("alignment")) >= 0.999:
			break
		await step(1)
	if not check(rides_floor(first) and fork.get("pulse_count")==2 and float(fork.get("alignment"))>=0.999,
		"Bifurcación: el aterrizaje real encadena ambas geodas"):
		return false
	if not await move_along(second.global_position.x+24.0):
		return false
	for tick in 350:
		if int(fork.get("phase"))==5:
			break
		await step(1)
	if not check(rides_floor(second) and int(fork.get("phase"))==5,
		"Bifurcación: la segunda geoda lleva a Diego hacia el banco alto"):
		return false
	var bank: Rect2 = fork.get("high_bank")
	var reward: Vector2 = stage.get_meta(&"crystal_v2_fork_reward")
	var target := Vector2(reward.x,fork.position.y+bank.position.y)
	if not await jump_to(target.x,target.y):
		return false
	if not stage.collectibles.any(func(item):return item.position==reward and item.taken):
		_input_jump()
		await step(40)
	var persistent := "%s/crystal/47170/266" % stage.DEFINITION.level_id
	if not stage.collectibles.any(func(item):return item.position==reward and item.taken and item.persistent_id==persistent) \
		or not CollectionProgress.new(save_path+".collection").has_item(persistent) or not await walk_floor(fork.position.x+bank.end.x+85.0):
		return false
	return await _collect_common_at("leaf/15330/551",Vector2(15430,448),true)


func _collect_common_at(relative_id:String, at:Vector2, jump:bool)->bool:
	var full_id:=stage.DEFINITION.level_id+"/"+relative_id
	var item:ForestCollectible
	for candidate in stage.collectibles:
		if candidate.persistent_id==full_id:
			item=candidate
			break
	if not check(is_instance_valid(item) and item.position==at and not item.crystal,
			"Premio separado: conserva posición de recorrido e ID "+relative_id):
		return false
	if not item.taken:
		if not await move_along(at.x):
			return false
		if jump:
			_input_jump()
			for i in 110:
				await step(1)
				if item.taken and hero.is_on_floor() and i>10:
					break
				if hero.dead:
					return false
		else:
			await step(10)
	var saved:=CollectionProgress.new(save_path+".collection")
	return check(item.taken and saved.has_item(full_id),
		"Premio separado: contacto físico y persistencia real "+relative_id)


func _check_boss_access() -> void:
	var progress := LevelProgress.new(save_path)
	if not check([1,2,3].all(func(n):return progress.is_completed("world_05_level_%02d" % n)),
			"Cristal: las tres victorias persisten tras recarga"):
		return
	var menu: ForestAdventureMenu = load("res://game/boot/campaign/world_05/menu.tscn").instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await step(5)
	if not check(menu.level_buttons.size()>=4 and not menu.level_buttons[-1].disabled,"Amatista: acceso real desde el catálogo"):
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,menu)
		return
	menu.level_buttons[-1].pressed.emit()
	await step(10)
	main=current_scene
	check(is_instance_valid(main) and main.scene_file_path.ends_with("/world_05/boss.tscn") and not progress.is_completed("world_05_boss"),
		"Amatista: arena entra sin simular victoria")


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
				_input_jump()
			await step(1)
		_input_clear()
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


func _gate_input_mode() -> String:
	return "virtual"


# V2: el mismo conductor se usa en recorrido completo y prueba focal.
func _floor_at_y(y:float)->bool:
	for i in 100:
		if hero.is_on_floor() and absf(hero.position.y-y)<4.0:
			return true
		if hero.dead:
			break
		await step(1)
	return false


func _branch_waypoint(at:Vector2)->bool:
	if hero.is_on_floor() and at.y<hero.position.y-4.0:
		return await jump_to(at.x,at.y)
	return await move_along(at.x) and await _floor_at_y(at.y)


func _pass_independent(plan:Dictionary, high:bool)->bool:
	if not await move_along(plan.entry.x) or not await _floor_at_y(plan.entry.y):
		return false
	if high:
		if plan.has("moving_id") and not await _independent_geode(plan):
			return false
		var rim:Rect2=plan.massif.back()
		for at:Vector2 in plan.upper_steps:
			if not await _branch_waypoint(at):
				# Al superar el último macizo, caer directamente a tierra
				# es otra recepción válida. No obliga a pisar cada peldaño
				# de descenso si un ataque te empuja fuera de la cornisa.
				if at.x>=rim.end.x-100.0 and hero.position.x>=rim.end.x and hero.is_on_floor() and absf(hero.position.y-600.0)<4.0:
					print("Galería: recepción directa después del último canto")
					break
				return false
	else:
		for at:Vector2 in plan.lower_steps:
			for obstacle:Rect2 in plan.lower_obstacles:
				if at.y==obstacle.position.y and obstacle.has_point(at+Vector2(0,1.0)):
					if not await move_along(obstacle.position.x-66.0) or not await _floor_at_y(600.0):
						return false
			if plan.has("crouch") and at.x>plan.crouch.end.x and hero.position.x<plan.crouch.position.x:
				if not await _independent_crouch(plan.crouch):
					return false
			if not await _branch_waypoint(at):
				return false
	return await move_along(plan.exit.x) and await _floor_at_y(plan.exit.y)


func _independent_crouch(choke:Rect2)->bool:
	if not await move_along(choke.position.x-58.0):
		return false
	_input_down(true)
	_input_axis(1.0)
	var contact:=false
	for tick in 600:
		await step(1)
		contact=contact or (hero.crouching and hero.is_on_floor() and hero.position.x>choke.position.x+20 and hero.position.x<choke.end.x-20)
		if hero.dead or hero.position.x>choke.end.x+58:
			break
	_input_clear()
	return check(contact and not hero.dead and hero.position.x>choke.end.x+58,"Túnel: cruza agachado el techo sólido")


func _independent_geode(plan:Dictionary)->bool:
	var mover:ForestMovingPlatform
	for item in stage.moving_platforms:
		if item.definition.platform_id==plan.moving_id:
			mover=item
			break
	if not is_instance_valid(mover) or not await move_along(plan.moving_start.x):
		return false
	var boarded:=false
	var jumping:=false
	for tick in 1100:
		if mover.carries(hero):
			boarded=true
			break
		if hero.dead:
			break
		if hero.is_on_floor() and mover.position.distance_to(plan.moving_start)<18.0:
			_input_jump()
			jumping=true
		if jumping:
			var brake:=hero.velocity.x*absf(hero.velocity.x)/4100.0
			_input_axis(clampf((mover.position.x-hero.position.x-brake)/24.0,-1.0,1.0))
		await step(1)
	_input_clear()
	if not check(boarded,"Galería: embarque físico en geoda"):
		return false
	for tick in 1000:
		if not mover.carries(hero):
			break
		if mover.position.distance_to(plan.moving_end)<9.0:
			return check(mover.carries(hero),"Galería: recepción elevada mediante geoda")
		await step(1)
	return false


# V4: el mismo conductor físico sirve a las rutas completas y a la prueba
# focal (que sólo coloca al héroe en el claro previo a la expansión).
func _pass_expansion() -> bool:
	var spec:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	if spec.is_empty():return true
	var detail:Dictionary=stage.get_meta(&"crystal_expansion_v4",{})
	if not await move_along(float(spec.start)+40.0):return false
	var began:=stage.seconds
	_expansion_pause_seen=false
	for module in detail.parts:
		var launch_time:=stage.seconds
		for action:Dictionary in module.actions:
			if not await _expansion_action(module,action):
				return check(false,"Mina %s %s %s"%[module.name,module.kind,str(action)])
		print("TRAMO V4 ", module.name," ", module.kind," s=", snappedf(stage.seconds-launch_time,.1))
		check(true,"Mina %s: cruza con entradas físicas"%module.name)
	print("AMPLIACIÓN CRISTAL fase=",stage.DEFINITION.level_number," segundos=",snappedf(stage.seconds-began,.1))
	var all_fractured:=true
	for module in detail.parts:
		if not module.fractures.is_empty():
			all_fractured=all_fractured and module.fractured_count>=module.fractures.size() and module.recovered_count>=module.fractures.size()
	check(all_fractured,"Losas dejan de sostener y se regeneran después del paso")
	check(_expansion_pause_seen,"Una reacción nueva queda congelada por pausa")
	if stage.checkpoint_positions()[-1].x>=float(spec.start):
		check(stage.active_checkpoint_index==1,"El segundo farol real se activa dentro de la ampliación")
	return not hero.dead and hero.is_on_floor()


func _expansion_action(module:Node2D,action:Dictionary)->bool:
	var at:Vector2=action.get("at",Vector2.ZERO)
	match action.type:
		"foot":
			if not await move_along(at.x):return false
			if await _floor_at_y(at.y):return true
			# Una esquiva puede aterrizar sobre la cornisa opcional. Se
			# baja caminando de ella, sin escribir posición ni salud.
			if not hero.dead and hero.is_on_floor() and hero.position.y<at.y-6:
				return await move_along(at.x+115.0) and await _floor_at_y(at.y) and await move_along(at.x)
			return false
		"jump":return await jump_to(at.x,at.y)
		"hit":
			if not await move_along(at.x) or not await _floor_at_y(at.y):return false
			var index:int=action.index
			if module.switches[index].on:return true
			_input_jump()
			for tick in 100:
				await step(1)
				if module.switches[index].on or hero.dead:break
			_input_clear()
			if module.switches[index].on and not _expansion_pause_seen:
				var age:float=module.wave_age
				var p:float=module.gate_progress
				paused=true
				await step(12)
				_expansion_pause_seen=is_equal_approx(age,module.wave_age) and is_equal_approx(p,module.gate_progress)
				paused=false
			return check(module.switches[index].on,"Racimo: impacto físico desde abajo") and await _floor_at_y(at.y)
		"wait_gate":
			for tick in 110:
				if module.gate_progress>=.999:break
				await step(1)
			return check(module.gate_progress>=.999 and module.gate.position.y<module.gate_y-260,"Resonancia: compuerta desplaza el sólido")
		"bank":
			var b:Dictionary=module.banks[action.index]
			for tick in 140:
				if b.ready:break
				await step(1)
			if not b.ready:return false
			var target:Vector2=module.to_global(b.target)
			if not await jump_to(target.x,target.y):return false
			return check(rides_floor(b.body),"Banco de fase: soporte animado recibe al héroe")
		"fracture":
			var d:Dictionary=module.fractures[action.index]
			if not await jump_to(at.x,at.y):return false
			await step(2)
			return check(d.state==1 and rides_floor(d.body),"Fractura: nace por la pisada física")
		"ride":return await _expansion_geode(module.movers[action.index],action.board)
		"duck":
			var from:Vector2=action.from
			var to:Vector2=action.to
			return await _independent_crouch(Rect2(from.x+60,335,to.x-from.x-122,201))
	return false


func _expansion_geode(mover:ForestMovingPlatform,board:Vector2)->bool:
	if not await move_along(board.x) or not await _floor_at_y(board.y):return false
	var boarded:=false
	var jumping:=false
	for tick in 750:
		if mover.carries(hero):
			boarded=true
			break
		if hero.dead:break
		if hero.is_on_floor() and mover.position.distance_to(mover.definition.start_position)<15.0:
			_input_jump()
			jumping=true
		if jumping:
			var brake:=hero.velocity.x*absf(hero.velocity.x)/4100.0
			_input_axis(clampf((mover.position.x-hero.position.x-brake)/24.0,-1.0,1.0))
		await step(1)
	_input_clear()
	if not check(boarded,"Geoda: embarque por contacto físico"):return false
	for tick in 680:
		if not mover.carries(hero):break
		if mover.position.distance_to(mover.definition.end_position)<10.0:
			return check(mover.carries(hero),"Geoda: transporte continuo hasta extremo")
		await step(1)
	return false

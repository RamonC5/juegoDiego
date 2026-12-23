extends "res://tools/tests/test_swamp_journey_routes.gd"
## Comprobación focal de los cinco caminos que llegan a la segunda llave.
## Tras situarse en tierra antes de cada nuevo tramo, todos los malvados,
## sensores, ataques, daño, agua y guardado siguen activos. No es una partida
## desde el principio ni modifica inventario, salud o la llave.

var _jumps_avoiding := 0
var _damage_count := 0
var _last_health := 0

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--fps="))
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-fauna-route-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("PANTANO_TEST_PHASE"))
	var profiles := PackedStringArray()
	for phase in [1, 2, 3]:
		if requested != 0 and phase != requested:
			continue
		for option in ([false] if phase == 1 else [false, true]):
			_alternate = option
			main = (load("res://game/boot/campaign/world_06/level_%02d.tscn" % phase) as PackedScene).instantiate()
			var profile := scratch + "-%d-%d.collection" % [phase, int(option)]
			profiles.append(profile)
			main.collection_progress = CollectionProgress.new(profile)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			hero.controls.full_jump = true
			hero.controls.automatic_run = true
			await step(305)
			_route_pause_done = false
			_jumps_avoiding = 0
			var label := "6-%d %s" % [phase, "alternativa" if option else "principal"]
			var crossing: Node2D = stage.get_meta([&"swamp_key_dock", &"swamp_tide_route", &"swamp_course_gate"][phase - 1])
			var gap_left: float = crossing.position.x
			var gap_right: float = crossing.far_bank.x if crossing is RootSwamp else crossing.position.x + float(crossing.get("width"))
			# Única colocación inicial: en firme. Desde aquí no se cambia
			# posición/velocidad, ni se impide el contacto con un malvado.
			hero.respawn(Vector2(gap_left - 105.0, 585.0))
			await step(16)
			var life := hero.health
			_track_damage()
			check(hero.controls.enabled and hero.collision_mask & 4 != 0 and hero.is_on_floor()
				and stage.enemies.all(func(e): return e.is_physics_processing()), label + ": escena viva y daño habilitado")
			var traversed := await _cross_gap(gap_left, gap_right, phase)
			if check(traversed and not hero.dead, label + ": maniobra física con todos los enemigos activos"):
				var destination := stage.level_keys[1].position.x
				var banks := stage.DEFINITION.ground_sections
				for i in range(banks.size() - 1):
					var left: float = banks[i].end.x
					var right: float = banks[i + 1].position.x
					if left >= gap_right and left < destination and right > left + 8.0:
						traversed = await _cross_gap(left, right, phase)
						if not check(traversed and not hero.dead, label + ": cauce posterior %d..%d con fauna" % [left,right]):
							break
				if traversed:
					traversed = await _climb_key(1)
					check(traversed and stage.collected_keys.has(1) and not hero.dead and not stage.exit_door.is_open,
						label + ": la segunda llave sigue alcanzable con amenazas reales, no abre la puerta sola")
			check(hero.health == life and _damage_count == 0 and not hero.dead, label + ": el recorrido permite evitar todos los impactos sin inmunidad añadida")
			print("TRAMO VIVO %s vida %d→%d, saltos de esquiva=%d, pie=%s" % [label,life,hero.health,_jumps_avoiding,hero.position])
			hero.controls.clear_virtual()
			if paused:
				paused = false
			await CLEANUP.flush(self)
			main.process_mode = Node.PROCESS_MODE_DISABLED
			current_scene = null
			main.queue_free()
			await process_frame
			await step(2)
	for profile in profiles:
		for suffix in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(profile + suffix):
				DirAccess.remove_absolute(profile + suffix)
	print("PANTANO TRAMOS CON FAUNA: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _track_damage() -> void:
	_damage_count = 0
	_last_health = hero.health
	hero.health_changed.connect(_health_change)


func _health_change(health: int) -> void:
	if health < _last_health:
		_damage_count += _last_health - health
	_last_health = health


func walk_to(x: float, max_frames: int = 2200) -> bool:
	return await _navigate(x, max_frames)


func _navigate(x: float, timeout := 2500) -> bool:
	for i in timeout:
		if stage.completed:
			return true
		if hero.dead:
			break
		var distance := x - hero.position.x
		if absf(distance) <= 8.0 and absf(hero.velocity.x) <= 35.0:
			hero.controls.clear_virtual()
			return await _settle()
		_guide(x)
		# Saltar al ver un cuerpo terrestre o bajo que está justo en la
		# trayectoria; no se consultan hitboxes ocultas antes del aviso.
		if absf(distance) > 160.0:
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
					hero.controls.request_tap_jump()
					_jumps_avoiding += 1
					break
		await step(1)
	hero.controls.clear_virtual()
	return false


func _cross_root(crossing: RootSwamp, phase: int) -> bool:
	# La Turbiona realmente saltadora de 6-3 ha dejado de anunciar un
	# dibujo de arco prefijado. Leer solo su gesto físico y las burbujas
	# que nacen sobre el pez: frenar el tronco hasta que termine.
	var fish: BiomeEnemy
	if phase == 3:
		for enemy in stage.enemies:
			if is_instance_valid(enemy) and enemy.kind == "turbiona" and enemy.get("_water_channel") == crossing:
				fish = enemy
				break
	if not is_instance_valid(fish):
		return await super._cross_root(crossing, phase)
	if not await _board_root(crossing):
		return false
	var moving := false
	var braked := false
	for tick in 2200:
		var gesture := is_instance_valid(fish) and fish.active and fish.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE] \
			and fish._visual.modulate.a > .5 and bool(fish.call("_point_visible",fish.call("_cue_point")))
		# La maniobra es accesible: volver al centro con el mismo mando.
		# No consulta el destino del salto, la IA ni temporizadores.
		var relative := 0.0 if gesture else crossing.raft.definition.width * .23
		braked = braked or gesture
		var offset := hero.position.x - crossing.raft.position.x
		hero.controls.set_virtual_axis(clampf((relative-offset-hero.velocity.x*.075)/33.0,-.85,.85))
		await step(1)
		if crossing.travel > .08 and crossing.travel < .88 and crossing.raft.carries(hero):
			moving = true
			if not await _pause_while_loading(crossing.raft):
				return false
		if crossing.travel>=.998 or hero.dead:
			break
	hero.controls.clear_virtual()
	if not check(braked and moving and crossing.travel >= .995 and crossing.raft.carries(hero) and not hero.dead,
			"6-3 la estela de Turbiona permite frenar y cruzar el cauce real sin mirar su destino"):
		return false
	return await _land_on(crossing.far_bank.x+42.0,600.0)

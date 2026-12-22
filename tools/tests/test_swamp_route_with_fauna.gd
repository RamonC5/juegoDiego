extends "res://tools/tests/test_swamp_journey_routes.gd"
## Comprobación focal de los cinco caminos que llegan a la segunda llave.
## Tras situarse en tierra antes de cada nuevo tramo, todos los malvados,
## sensores, ataques, daño, agua y guardado siguen activos. No es una partida
## desde el principio ni modifica inventario, salud o la llave.

var _jumps_avoiding := 0
var _damage_count := 0
var _last_health := 0

func _run() -> void:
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

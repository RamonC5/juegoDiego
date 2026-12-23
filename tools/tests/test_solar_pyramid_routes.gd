extends "res://tools/tests/ruins_optical_driver.gd"
## Playable route checks: three actual map entries, differentiated physical rooms,
## supported directions, mirrored classic touch and checkpoint persistence.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const SAND_ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")
const FLUSH := preload("res://tools/tests/audio_cleanup.gd")
var side := false
var storage := ""


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	storage = "user://pyramid-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(storage + ".progress")
	for world in ["world_01", "world_02"]:
		for part in ["level_01", "level_02", "level_03", "boss"]:
			progress.record_completion(world + "_" + part, {})
	for n in range(1, 4):
		var menu := (load("res://game/boot/campaign/world_03/menu.tscn") as PackedScene).instantiate() as ForestAdventureMenu
		menu.progress = progress
		root.add_child(menu)
		current_scene = menu
		await step(5)
		var center := menu.level_buttons[n - 1].get_global_rect().get_center()
		_touch(1, center, true)
		await step(1)
		_touch(1, center, false)
		await step(16)
		main = current_scene
		if not check(main != menu and main.scene_file_path.ends_with("world_03/level_%02d.tscn" % n), "Selector táctil: 3-%d" % n):
			quit(1)
			return
		stage = main.stage
		hero = main.player
		main.progress = progress
		side = n % 2 == 0
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.show_touch = true
		main.settings.left_handed = side
		main.touch.refresh()
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy: ForestEnemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var rooms: Array = stage.get_meta(&"pyramid_chambers", [])
		check(rooms.size() == [4, 3, 3][n - 1] and stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3,
			"Salas propias de cada aventura, dos faroles y tres llaves")
		check(stage.get_meta(&"pyramid_mirrors", []).size() == (4 if n == 1 else 0)
			and stage.get_meta(&"pyramid_sand_rooms", []).size() == (0 if n == 1 else 2)
			and stage.get_meta(&"pyramid_optical_rooms", []).size() == (0 if n == 1 else 1),
			"La cámara de decisión o ascenso sustituye una repetición de arena, sin añadir otro tramo")
		check(stage.total_leaves + stage.total_crystals + stage.fragments.size() == [74, 80, 86][n - 1],
			"Conserva el presupuesto original de colección")
		if n == 1:
			var first := stage.get_meta(&"ruins_first_reflection") as SunRuinsStation
			hero.respawn(Vector2(first.discs[0] - 95.0, 600.0))
			await step(10)
			if not await _solve_first_reflection(first):
				_cleanup()
				await _finish_suite()
				return
		for index in rooms.size():
			var room: Node2D = rooms[index]
			check(_clear_terrain(room), "3-%d sala %d: suelo continuo, sin tapar llaves, faroles ni estructuras" % [n, index + 1])
			hero.respawn(Vector2(room.position.x + 63.0, 600.0))
			await step(9)
			var crossed := false
			if room is ROOM:
				var mirror := room as ROOM
				if mirror.allows_low:
					check(await _solve_room(mirror, true, false), "El espejo intermedio permite escoger el pasaje agachado")
					mirror._on_respawn(mirror.position - Vector2(30, 0))
					hero.respawn(Vector2(mirror.position.x + 63.0, 600.0))
					await step(9)
				crossed = await _solve_room(mirror, false, index == 0)
			elif room is SAND_ROOM:
				crossed = await _solve_sand_room(room as SAND_ROOM)
			else:
				check(room.passage == 0 and not room._upper.disabled and not room._lower.disabled,
					"La cámara nueva comienza cerrada por colisión real, no por una marca")
				var saved_alternative := ruins_alternate
				if n == 3:
					# El ascenso nuevo debe demostrar también que soltar el
					# peso antes de encajar no abre la galería.
					ruins_alternate = true
				crossed = await _solve_optical_chamber(room)
				if crossed and n == 2:
					# La segunda orientación se recorre en la misma sala,
					# a partir de un intento focal nuevo, conservando la llave.
					check(await _walk(room.position.x + 482.0) and await _walk(room.position.x + 625.0),
						"La primera orientación admite volver por la galería")
					room._on_respawn(room.position - Vector2(30, 0))
					hero.respawn(Vector2(room.position.x + 63.0, 600.0))
					await step(9)
					ruins_alternate = true
					crossed = await _solve_optical_chamber(room)
					if crossed:
						if not await _walk(room.position.x + 607.0):
							crossed = false
						else:
							var before := int(room.get("selected_route"))
							await _crouch_touch()
							check(int(room.get("selected_route")) != before and room.passage == 1 and room._upper.disabled,
								"El mando de retorno gira el reflector sin cerrar la puerta enclavada")
				elif crossed and n == 3:
					check(room.locked and room.lift_fraction > 0.97 and room.receiver_hits == [true, true],
						"Al dejar el contrapeso las dos luces y la losa permanecen fijadas")
				ruins_alternate = saved_alternative
				if crossed:
					crossed = check(await _walk(room.position.x + 482.0) and await _walk(room.position.x + 625.0)
						and absf(hero.position.y - ROOM.CREST) < 4.0,
						"La nueva cámara permite volver por la galería física sin cerrar al jugador")
			if not crossed:
				check(false, "Solución física interrumpida en 3-%d sala %d" % [n, index + 1])
				_cleanup()
				await _finish_suite()
				return
		check(stage.collected_keys.size() == 3 and not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), "Las tres llaves se recogen al cruzar galerías; el portón espera tres encajes")
		check(await _checkpoint_test(rooms), "3-%d: guarda lo anterior y rearma lo posterior sin cerrar a Diego" % n)
		check(await GATE_DRIVER.fixture_at_approach(self,stage,hero) and await GATE_DRIVER.finish(self,stage,hero,"touch") and progress.is_completed(stage.DEFINITION.level_id), "Tres inserciones y un cruce físicos guardan victoria")
		await FLUSH.flush(self)
		main.queue_free()
		paused = false
		await step(5)
		await FLUSH.flush(self)
	_cleanup()
	await _finish_suite()


func _clear_terrain(room: Node2D) -> bool:
	var start := room.position.x
	var end := start + ROOM.WIDTH
	var footprint := Rect2(start, 188, ROOM.WIDTH, 410)
	var flats := stage.DEFINITION.ground_sections.duplicate()
	flats.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var edge := start
	for rect: Rect2 in flats:
		if absf(rect.position.y - ROOM.BASE) <= 0.1 and rect.position.x <= edge + 0.1 and rect.end.x >= edge:
			edge = rect.end.x
	if edge < end:
		return false
	for rect: Rect2 in stage.DEFINITION.raised_platforms + stage.DEFINITION.recovery_platforms:
		if rect.intersects(footprint):
			return false
	for at: Vector2 in stage.DEFINITION.crystal_positions + stage.checkpoint_positions():
		if at.x >= start - 60.0 and at.x <= end + 60.0:
			return false
	return true


func _solve_room(room: ROOM, low: bool, test_dark: bool) -> bool:
	var x := room.position.x
	if test_dark:
		hero.controls.set_virtual_axis(1)
		await step(140)
		check(hero.position.x < x + room.WALL_X and room.passage == 0 and room._stairs[0].disabled,
			"Avanzar a oscuras choca con la pared real")
		hero.controls.clear_virtual()
		await step(5)
	if not await _walk(x + room._plate_data[0].x):
		return false
	await _crouch_touch()
	if not await _wait_room_lit(room, 1, true):
		return false
	if not check(room.lit == 1 and not room._stairs[0].disabled and room._stair_reveal(0) == 1.0,
		"El espejo táctil enciende el relieve y despliega físicamente la escalera"):
		return false
	if not await jump_to(x + 187.0, 526.0) or not await jump_to(x + 283.0, 452.0):
		return false
	if room.phase == 3 and room.room_number >= 2:
		if not await _walk(x + room._plate_data[1].x):
			return false
		if room.passage != 0:
			return false
		await _crouch_touch()
		if not await _wait_room_lit(room, 2) or room.passage != 0:
			return false
	if room._plate_data.size() > 1:
		var mirror: Vector2 = room._plate_data[room._selector_start + int(low)]
		if not await jump_to(x + mirror.x, room.CREST) or not await _walk(x + mirror.x):
			return false
		await _crouch_touch()
	else:
		if not await jump_to(x + 360.0, room.CREST):
			return false
	if not check(room.passage == (room.OPEN_LOW if low else room.OPEN_HIGH)
			and room._shutters[1 if low else 0].disabled and not room._shutters[0 if low else 1].disabled,
			"El haz abre solo la galería elegida"):
		return false
	if low:
		await step(45)
		if not check(hero.is_on_floor() and absf(hero.position.y - ROOM.BASE) <= 3.0
				and room._stairs[0].disabled, "La escalera se repliega y deja una bajada real al pasaje"):
			return false
		if not await _walk(x + 488.0):
			return false
		check(hero.position.x < x + room.WALL_X, "El pasadizo bajo no permite pasar de pie")
		if not await _walk(x + 612.0, true):
			return false
		if not await _walk(x + 441.0, true):
			return false
		if not await _walk(x + 612.0, true):
			return false
	else:
		if not await _walk(x + 617.0) or not await _walk(x + 480.0) or not await _walk(x + 625.0):
			return false
		if absf(hero.position.y - room.CREST) > 4.0:
			return false
	return check(hero.position.x > x + 570.0 and not hero.dead, "Salida física y retorno sin consumir recursos")


func _wait_legacy(condition: Callable, frames := 360) -> bool:
	for i in frames:
		if condition.call():
			return true
		if hero.dead:
			break
		await step(1)
	return bool(condition.call())


func _dune_jump(room: SAND_ROOM, index: int, x: float) -> bool:
	var body := room._dune_parts[index]
	var rect: Rect2 = room.DUNE_LEDGES[index]
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var second := false
	for i in 145:
		var y := rect.position.y + body.position.y
		var error := x - hero.position.x - hero.velocity.x * 0.075
		hero.controls.set_virtual_axis(clampf(error / 35.0, -0.95, 0.95) if absf(error) > 5.0 else 0.0)
		if i > 10 and not second and not hero.is_on_floor() and hero.velocity.y > -35.0 and hero.position.y > y + 2.0:
			hero.controls.request_tap_jump()
			second = true
		await step(1)
		if i > 12 and rides_floor(body) and absf(hero.position.x - x) < 27.0:
			hero.controls.clear_virtual()
			await step(4)
			return rides_floor(body) and absf(hero.position.y - rect.position.y - body.position.y) < 4.0
	hero.controls.clear_virtual()
	return false


func _hold_legacy(room: SAND_ROOM, first: bool) -> bool:
	# La pausa y el mando son reales; no se asigna la carga del torno.
	_set_down(true)
	var latched := await _wait_legacy(func(): return room._first_latched if first else room._second_latched, 165)
	_set_down(false)
	await step(8)
	return latched


func _solve_sand_room(room: SAND_ROOM) -> bool:
	var x := room.position.x
	if room.phase == 2:
		if room.variant != 0:
			check(not room._started and room._lower.disabled, "Antes de soltar arena el paso bajo está realmente abierto")
			if not await _walk(x + 607.0, true) or not await _walk(x + 95.0, true):
				return false
			if not check(not room._started and room._low_latched and room.passage == room.OPEN_LOW and room._lower.disabled,
				"Elegir el pasaje temprano permite ida y retorno sin accionar la descarga"):
				return false
			await _crouch_touch()
		elif not await _walk(x + 98.0):
			return false
		check(room._started and not room._upper.disabled, "El movimiento avisa antes de abrir la galería alta")
		if not check(await _wait_legacy(func(): return room._fill >= 0.99 and room._upper.disabled and (room._low_latched or room._low_buried), 430),
			"La duna escalonada llena, revela los apoyos y libera la galería alta"):
			return false
		if room.variant != 0:
			check(room._low_latched and not room._low_buried and room._lower.disabled,
				"Tras elegir abajo la descarga permite ahora ambas rutas, sin cerrar el retorno")
		else:
			check(room._low_buried and not room._lower.disabled,
				"Si se espera en seguro, la arena ocupa físicamente el paso bajo")
		if not await _dune_jump(room, 0, x + 185.0) or not await _dune_jump(room, 1, x + 283.0) or not await _dune_jump(room, 2, x + 395.0):
			return false
	else:
		if not await _walk(x + SAND_ROOM.LEVER_X):
			return false
		# La primera prueba de peso es breve: al soltar antes de fijar,
		# el cuerpo vuelve físicamente a su cota de partida.
		_set_down(true)
		await step(30)
		check(room._left_charge > 0.05 and room._left_charge < 0.99 and not room._first_latched,
			"Una presión breve inicia la elevación, no concede un enclavamiento automático")
		_set_down(false)
		if not check(await _wait_legacy(func(): return room._left_charge < 0.001 and absf(room._left.position.y - room._left_pos.y) < 1.0, 130)
			and not room._first_latched and not room._upper.disabled,
			"Soltar el primer peso antes de tiempo devuelve el apoyo real"):
			return false
		if not await _hold_legacy(room, true):
			return false
		if not check(room._first_latched and room._left_charge > 0.98 and absf(room._left.position.y - 454.0) < 1.0,
			"El peso mantenido fija la primera losa física"):
			return false
		if not await jump_to(x + 140.0, 548.0) or not await jump_to(x + 258.0, 454.0):
			return false
		if room.variant != 0:
			check(not room._second_latched and not room._upper.disabled, "La segunda cesta aún no está fijada sin alcanzar la losa")
			if not await _walk(x + SAND_ROOM.LEFT_X + 19.0):
				return false
			_set_down(true)
			await step(32)
			check(room._right_charge > 0.05 and not room._second_latched and rides_floor(room._left),
				"La segunda presión ocurre sobre el apoyo real; aún se puede abortar")
			_set_down(false)
			if not check(await _wait_legacy(func(): return room._right_charge < 0.001 and absf(room._right.position.y - room._right_pos.y) < 1.0, 140)
				and room._first_latched and absf(room._left.position.y - 454.0) < 1.0,
				"Soltar la segunda cesta no arrastra ni deshace el apoyo seguro anterior"):
				return false
			if not await _hold_legacy(room, false):
				return false
		if not check(await _wait_legacy(func(): return room._upper.disabled, 100) and room._second_latched and room._right_charge > 0.98,
			"La segunda cesta abre y retira físicamente la puerta cuando alcanza la galería"):
			return false
		if not await jump_to(x + 404.0, ROOM.CREST):
			return false
	if not await _walk(x + 616.0) or not await _walk(x + 482.0) or not await _walk(x + 625.0):
		return false
	return check(absf(hero.position.y - ROOM.CREST) < 4.0, "Diego atraviesa la galería física y puede volver por arriba")


func _walk(at: float, crouched := false) -> bool:
	for frame in 625:
		var error := at - hero.position.x
		if absf(error) < 6.5:
			hero.controls.clear_virtual()
			await step(8)
			return true
		hero.controls.set_virtual_axis(signf(error))
		hero.controls.set_virtual_action(&"crouch", crouched)
		await step(1)
	hero.controls.clear_virtual()
	return false


func _checkpoint_test(rooms: Array) -> bool:
	var at := stage.checkpoint_positions()[0]
	var before: Node2D
	var after: Node2D
	for room: Node2D in rooms:
		if room.position.x < at.x - ROOM.WIDTH:
			before = room
		elif after == null:
			after = room
	hero.respawn(at + Vector2(0, -6.0))
	hero.health = 2
	await step(18)
	if stage.active_checkpoint_index != 0 or hero.health != 2:
		return false
	stage.respawn_player()
	await step(15)
	return before != null and after != null and int(before.get("passage")) != 0 and int(after.get("passage")) == 0 and absf(hero.position.x - at.x - 55) < 3.0


func _set_down(pressed: bool) -> void:
	var start := Vector2(325.0 if side else 935.0, 420.0)
	var down := start + Vector2(0, 72.0)
	if pressed:
		_touch(2, start, true)
		var event := InputEventScreenDrag.new()
		event.index = 2
		event.position = down
		root.push_input(event, true)
	else:
		_touch(2, down, false)


func _crouch_touch() -> void:
	_set_down(true)
	await step(28)
	_set_down(false)
	await step(6)


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _cleanup() -> void:
	DirAccess.remove_absolute(storage + ".progress")


func _finish_suite() -> void:
	await FLUSH.flush(self)
	if is_instance_valid(main):
		main.queue_free()
		await step(5)
		await FLUSH.flush(self)
	print("PIRÁMIDE SOLAR: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)

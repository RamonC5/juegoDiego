extends "res://tools/tests/test_forest_route.gd"
## Playable route checks: three actual map entries, 33 physical rooms,
## supported directions, mirrored classic touch and checkpoint persistence.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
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
		side = n % 2 == 0
		main.settings.classic_touch = true
		main.settings.show_touch = true
		main.settings.left_handed = side
		main.touch.refresh()
		hero.invulnerability = 100000.0
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy: ForestEnemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var rooms: Array = stage.get_meta(&"pyramid_chambers", [])
		check(rooms.size() == 11 and stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3,
			"Once cámaras obligatorias, dos faroles y tres llaves")
		check(stage.total_leaves + stage.total_crystals + stage.fragments.size() == [74, 80, 86][n - 1],
			"Conserva el presupuesto original de colección")
		for index in rooms.size():
			var room: ROOM = rooms[index]
			check(_clear_terrain(room), "3-%d sala %d: suelo continuo, sin tapar llaves, faroles ni estructuras" % [n, index + 1])
			hero.respawn(Vector2(room.position.x + 63.0, 600.0))
			await step(9)
			if not await _solve_room(room, n > 1 and index % 2 == 1 and not room.holds_key, index == 0):
				check(false, "Solución física interrumpida en 3-%d sala %d" % [n, index + 1])
				_cleanup()
				await _finish_suite()
				return
		check(stage.collected_keys.size() == 3 and stage.exit_door.is_open, "Las tres llaves se recogen al cruzar sus galerías reales")
		check(await _checkpoint_test(rooms), "3-%d: guarda lo anterior y rearma lo posterior sin cerrar a Diego" % n)
		progress.record_completion(stage.DEFINITION.level_id, {})
		await FLUSH.flush(self)
		main.queue_free()
		paused = false
		await step(5)
		await FLUSH.flush(self)
	_cleanup()
	await _finish_suite()


func _clear_terrain(room: ROOM) -> bool:
	var start := room.position.x
	var end := start + room.WIDTH
	var footprint := Rect2(start, 188, room.WIDTH, 410)
	var flats := stage.DEFINITION.ground_sections.duplicate()
	flats.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var edge := start
	for rect: Rect2 in flats:
		if absf(rect.position.y - room.BASE) <= 0.1 and rect.position.x <= edge + 0.1 and rect.end.x >= edge:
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
	if not check(room.lit == 1 and not room._stairs[0].disabled, "Espejo táctil despliega el apoyo físico"):
		return false
	if not await jump_to(x + 187.0, 526.0) or not await jump_to(x + 283.0, 452.0):
		return false
	if room.phase == 3 and room.room_number >= 2:
		if not await _walk(x + room._plate_data[1].x):
			return false
		if room.passage != 0:
			return false
		await _crouch_touch()
		if room.lit != 2 or room.passage != 0:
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
		if not check(hero.is_on_floor() and absf(hero.position.y - room.BASE) <= 3.0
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
	var before: ROOM
	var after: ROOM
	for room: ROOM in rooms:
		if room.position.x < at.x - room.WIDTH:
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
	return before != null and after != null and before.passage != 0 and after.passage == 0 and absf(hero.position.x - at.x - 55) < 3.0


func _crouch_touch() -> void:
	var start := Vector2(325.0 if side else 935.0, 420.0)
	var down := start + Vector2(0, 72.0)
	_touch(2, start, true)
	var event := InputEventScreenDrag.new()
	event.index = 2
	event.position = down
	root.push_input(event, true)
	await step(28)
	_touch(2, down, false)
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

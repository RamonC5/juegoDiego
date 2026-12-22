extends "res://tools/tests/test_ruins_journey_routes.gd"
## Evidencia Compatibility de los tres retos ópticos. La muestra empieza
## sobre arena firme, delante de cada mecanismo. A partir de ahí los estados
## no se simulan, ni se cambian arena, reflejos, posiciones, daño o colisiones.
## Fauna y HUD activos; solo se emplea la entrada de juego habitual.
var _directory := ""
var _images := 0


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Se necesita una ventana Compatibility")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	_directory = "user://ruins-moments" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_directory))
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-moments-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("RUINAS_SUITE"))
	var phases := [requested] if requested in [1, 2, 3] else [1, 2, 3]
	for phase in phases:
		var id := "world_03_level_%02d" % phase
		main = (load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(scratch)
		main.settings.show_touch = true
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.menu_reduced_motion = false
		main._apply_settings()
		main.touch.refresh()
		stage = main.stage
		hero = main.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		live = true
		await step(300)
		match phase:
			1: await _first_reflection()
			2: await _sand_decision()
			3: await _weight_ascent()
		hero.controls.clear_virtual()
		await _close_scene()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	var expected: int = 8 if phases.size() == 3 else [2, 3, 3][requested - 1]
	print("RUINAS MOMENTOS: %d capturas reales, %d fallos" % [_images, failures])
	quit(0 if failures == 0 and expected == _images else 1)


func _pause_optics(_room: Node2D) -> bool:
	return true


func _save(name: String, valid: bool) -> void:
	if not check(valid and not hero.dead and hero.health == hero.maximum_health
		and hero.collision_mask == 5 and hero.foot_sensor.collision_mask == 64 and is_zero_approx(hero.invulnerability)
		and not paused, name + ": física y fauna reales"):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(_directory.path_join(name + ".png")) == OK:
		_images += 1
		print("CAPTURA ", name, " pie=", hero.position, " salud=", hero.health)
	else:
		failures += 1


func _first_reflection() -> void:
	var sun := stage.get_meta(&"ruins_first_reflection", null) as SunRuinsStation
	if not is_instance_valid(sun):
		check(false, "Falta la puerta inicial")
		return
	hero.respawn(Vector2(sun.discs[0] - 95.0, 585.0))
	await step(16)
	if not await _travel_to(sun.discs[0]):
		check(false, "No alcanza el espejo")
		return
	_set_down(true)
	await step(19)
	await _save("3-1-giro-y-haz-previsto", sun.orientation_index == 1 and not sun.is_open
		and not sun.receiver_lit and sun.beam_paths.size() >= 2 and hero.crouching)
	_set_down(false)
	await step(40)
	_set_down(true)
	await step(21)
	_set_down(false)
	for tick in 180:
		if sun.is_open and sun._barrier.disabled:
			break
		await step(1)
	await _save("3-1-reflejo-abre-puerta", sun.is_open and sun._barrier.disabled and sun.receiver_lit)


func _sand_decision() -> void:
	var room: Node2D = stage.get_meta(&"ruins_sand_decision", null)
	if not is_instance_valid(room):
		check(false, "Falta cámara de arena óptica")
		return
	hero.respawn(room.position + Vector2(-105, 585))
	await step(16)
	var niche: Vector2 = room.position + Vector2(room.control_points()[0])
	if not await _travel_to(niche.x) or not await jump_to(niche.x, niche.y):
		check(false, "No llega al nicho de observación")
		return
	for tick in 1000:
		if room.is_blocked(0) and not room.is_blocked(1) and room.warning_remaining > 0.7:
			break
		await step(1)
	await _save("3-2-nicho-sombra-siguiente-derrame", room.is_blocked(0) and not room.is_blocked(1)
		and room.warning_remaining > 0.0 and hero.is_on_floor() and absf(hero.position.y - niche.y) < 5.0)
	# Orientar primero hacia la montura cubierta permite ver la oclusión.
	_set_down(true)
	await step(21)
	_set_down(false)
	for tick in 40:
		if room.selected_route == 0 and room.beam_paths.any(func(segment: Dictionary): return segment.kind == &"sand" and not segment.preview):
			break
		await step(1)
	await _save("3-2-haz-cortado-por-arena", room.selected_route == 0 and not room.receiver_lit
		and room.passage == 0 and room.beam_paths.any(func(segment: Dictionary): return segment.kind == &"sand" and not segment.preview))
	_set_down(true)
	await step(21)
	_set_down(false)
	for tick in 1000:
		if room.passage == 1 and room._upper.disabled and room.receiver_lit:
			break
		await step(1)
	await _save("3-2-haz-libre-y-galeria-abierta", room.passage == 1 and room._upper.disabled
		and room.selected_route == 1 and room.receiver_lit)


func _weight_ascent() -> void:
	var room: Node2D = stage.get_meta(&"ruins_weight_ascent", null)
	if not is_instance_valid(room):
		check(false, "Falta cámara de contrapeso óptico")
		return
	hero.respawn(room.position + Vector2(-105, 585))
	await step(16)
	var controls: Array = room.control_points()
	for index in [0, 1]:
		var station: Vector2 = room.position + Vector2(controls[index])
		if not await _travel_to(station.x):
			check(false, "No llega al espejo %d" % index)
			return
		for turns in 4:
			if room.orientation(index) == room.required_orientation(index):
				break
			if not await _crouch_turn(room):
				return
	var weight: Vector2 = room.position + Vector2(controls[2])
	if not await _travel_to(weight.x):
		check(false, "No llega al contrapeso")
		return
	_set_down(true)
	await step(45)
	var raised: float = room.lift_fraction
	await _save("3-3-lente-subiendo-antes-del-enclavamiento", raised > 0.25 and raised < 0.80
		and not room.locked and room.passage == 0 and room.weight_held and hero.crouching)
	_set_down(false)
	await step(48)
	if not check(room.lift_fraction < raised and not room.locked, "Soltar la carga baja la lente"):
		return
	_set_down(true)
	for tick in 250:
		if room.locked and room._upper.disabled:
			break
		await step(1)
	await _save("3-3-dos-haces-fijados", room.locked and room._upper.disabled and room.receiver_hits == [true, true]
		and room.lift_fraction > 0.97)
	_set_down(false)
	hero.controls.clear_virtual()
	var x := room.position.x
	if not await _travel_to(x + 160.0) or not await jump_to(x + 160.0, 548.0) \
		or not await _climb_optical_support(x + 300.0, 454.0) \
		or not await _climb_optical_support(x + 350.0, 378.0) \
		or not await _travel_to(x + 470.0) or not await _travel_to(x + 617.0):
		check(false, "No completa el ascenso desde el contrapeso")
		return
	await _save("3-3-llave-tras-el-ascenso", room.locked and stage.collected_keys.has(2)
		and hero.is_on_floor() and absf(hero.position.y - 378.0) < 5.0)

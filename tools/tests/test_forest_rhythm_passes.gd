extends "res://tools/tests/test_forest_route.gd"
## Ramales reales de la edición de ritmo. Se prepara a Diego antes de cada
## cruce, pero solo los mandos y la colisión le llevan al otro lado.
## El recorrido continuo desde el catálogo se comprueba por separado.

const STORY := preload("res://game/features/story/campaign_story.gd")

var pad: HeroTouchControls
var mirrored := false
var _storage: String
var _captures: String


func step(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		# La toma presenta el recorrido después del prólogo. No es una
		# imagen del diálogo inicial sobre una posición de laboratorio.
		STORY.introduction_seen = true
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	_storage = "user://bosque-ritmo-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var selector := LevelProgress.new(_storage + ".progress")
	for phase in range(1, 4):
		for flip in [false, true]:
			mirrored = flip
			var id := "world_01_level_%02d" % phase
			var path := ForestAdventureCatalog.scene_for(id, selector)
			main = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(_storage + ".collection")
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			pad = main.touch
			main.settings.show_touch = true
			main.settings.classic_touch = true
			main.settings.left_handed = mirrored
			main.settings.full_jump = true
			main._apply_settings()
			pad.refresh()
			for foe in stage.enemies:
				foe.set_physics_process(false)
				foe.collision_layer = 0
				foe._contact.monitoring = false
				foe._stomp.collision_layer = 0
			await step(8)
			var label := "%s %s" % [id, "espejo" if mirrored else "normal"]
			var route: ForestRootGate = stage.get_meta(&"forest_rhythm_passage", null)
			if check(is_instance_valid(route), label + ": escena real con nueva decisión física"):
				if not mirrored:
					_check_gate_roster(label, phase)
				match phase:
					1:
						await _branch_high(route, label)
					2:
						await _tunnel(route, label)
						await _roof(route, label)
						await _vine_gate(label)
					3:
						await _net(route, label)
			main.queue_free()
			await process_frame
			await step(3)
	for suffix in [".progress", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(_storage + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RITMO BOSQUE: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _check_gate_roster(label: String, phase: int) -> void:
	var gates: Array = stage.get_meta(&"forest_rhythm_passages", [])
	var retired: Array[StringName] = []
	var run := 0
	var longest := 0
	for gate in stage.root_gates:
		if gate in gates:
			run = 0
			for station in gate.definition.stations:
				retired.append(station.mechanism_id)
		else:
			run += 1
			longest = maxi(longest, run)
	check(longest == 4 and gates.size() == [2, 3, 3][phase - 1],
		label + ": las secuencias de portones restantes tienen como máximo cuatro")
	check(retired.size() == [4, 6, 6][phase - 1]
		and stage.throw_targets.all(func(t: ForestThrowTarget): return not retired.has(t.definition.mechanism_id)),
		label + ": los ID de autoría siguen; su rutina no reinstala dianas")
	check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
		and stage.authored_rest_positions().size() == 3 and not stage.exit_door.is_open,
		label + ": tres llaves, tres claros y dos faroles; no se regala la salida")


func _place(x: float, y: float = 600.0) -> void:
	hero.controls.clear_virtual()
	hero.respawn(Vector2(x, y))
	hero.invulnerability = 0.0
	await step(8)


func _touch(at: Vector2, down: bool, slot: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = slot
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _drag(at: Vector2, slot: int = 0) -> void:
	var event := InputEventScreenDrag.new()
	event.index = slot
	event.position = at
	root.push_input(event, true)


func _capture(label: String) -> void:
	if mirrored or _captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame != null and frame.save_jpg(_captures.path_join(label + ".jpg"), 0.88) == OK,
		"Captura desde la cámara normal: " + label)


func _movement_origin() -> Vector2:
	return Vector2(844 if mirrored else 325, 462)


func _tap_jump() -> void:
	var at := pad.control_rect(&"jump").get_center()
	_touch(at, true, 1)
	_touch(at, false, 1)


func _aim(x: float) -> void:
	var stop := hero.velocity.x * absf(hero.velocity.x) / 2200.0
	hero.controls.set_virtual_axis(clampf((x - hero.position.x - stop) / 26.0, -1.0, 1.0))


func _branch_high(route: ForestRootGate, label: String) -> void:
	var spring: ForestSpringBranch = route.get("spring")
	var top: ForestCanopyBranch = route.get("top")
	await _place(spring.global_position.x - 105.0)
	if not mirrored and not _captures.is_empty():
		await step(305)
	_tap_jump()
	for tick in 85:
		_aim(spring.global_position.x)
		await step(1)
		if spring.carries(hero) and spring.recovery_open():
			break
	if not check(spring.carries(hero) and spring.recovery_open(),
			label + ": alcanza la rama real desde suelo firme y ve su recuperación"):
		return
	await _capture("1-1-rama-timing")
	var before := spring.position
	paused = true
	await step(10)
	check(spring.position == before and spring.recovery_open(),
		label + ": la pausa congela la recuperación")
	paused = false
	var stop := top.global_position.x + top.dimensions.x * 0.45
	_tap_jump()
	await step(1)
	var boosted := false
	var landed := false
	for tick in 110:
		_aim(stop)
		boosted = boosted or hero.velocity.y < -950.0
		await step(1)
		if rides_floor(top):
			landed = true
			break
	hero.controls.clear_virtual()
	check(boosted and landed, label + ": un toque en la ventana enlaza la copa alta, sin diana")
	if landed:
		await _capture("1-1-copa-alta")
	var continued := landed and await walk_to(float(route.get("leave_x")))
	await step(48)
	check(continued and hero.is_on_floor() and absf(hero.position.y - 600.0) < 3 and hero.health == 3,
		label + ": la copa vuelve al suelo por delante con salud intacta")


func _tunnel(route: ForestRootGate, label: String) -> void:
	var roof: StaticBody2D = route.get("obstacle")
	var edge := roof.global_position.x
	var span: Vector2 = roof.get_meta(&"extent")
	await _place(edge - 86)
	var base := _movement_origin()
	_touch(base, true)
	_drag(base + Vector2(112, 0))
	await step(50)
	_touch(base + Vector2(112, 0), false)
	check(hero.position.x < edge and hero.position.x > edge - 45 and not hero.crouching,
		label + ": la altura de pie choca de verdad con el techo del paso")
	_touch(base, true)
	_drag(base + Vector2(0, 66))
	_drag(base + Vector2(109, 66))
	var low := false
	for i in 235:
		await step(1)
		var at_cover := hero.crouching and hero.is_on_floor() and hero.position.x >= edge + 57 and hero.position.x <= edge + span.x - 25
		if at_cover and not low:
			low = true
			await _capture("1-2-bajo-el-tronco")
		if hero.position.x > edge + span.x + 41:
			break
	_touch(base + Vector2(109, 66), false)
	await step(6)
	check(low and hero.position.x > edge + span.x + 36 and not hero.crouching and hero.health == 3,
		label + ": el gesto abajo y adelante cruza agachado en vez de pulsar Acción")


func _roof(route: ForestRootGate, label: String) -> void:
	var roof: StaticBody2D = route.get("obstacle")
	await _place(roof.global_position.x - 75)
	var before := hero.health
	var finish_x := roof.global_position.x + 90.0
	_tap_jump()
	for i in 115:
		_aim(finish_x)
		await step(1)
		if rides_floor(roof):
			break
	hero.controls.clear_virtual()
	var crossed := rides_floor(roof)
	if crossed:
		crossed = await walk_to(float(route.get("leave_x")))
	check(crossed and hero.health == before and stage.forest_ride_mount.rider != hero,
		label + ": también se cruza por arriba con un salto a pie, sin exigir a Ramón")


func _vine_gate(label: String) -> void:
	var gate: ForestRootGate
	for candidate in stage.root_gates:
		if candidate.definition.gate_id == &"copas_porton_07":
			gate = candidate
			break
	if not check(is_instance_valid(gate), label + ": conserva el tramo del puente"):
		return
	var bridge: RootBridge = gate.get("tension_bridge")
	var vine: ForestSwingingVine = gate.get("counterweight")
	if not check(is_instance_valid(bridge) and is_instance_valid(vine), label + ": liana y puente de campaña instalados"):
		return
	var checkpoint := stage.checkpoint_positions()[0]
	await _place(checkpoint.x)
	check(stage.active_checkpoint_index == 0, label + ": el farol previo se toca por contacto real")
	var saved_position := stage.respawn_position
	await _place(vine.global_position.x - 24)
	var base := _movement_origin()
	_touch(base, true)
	_drag(base + Vector2(0, -65))
	_tap_jump()
	var held := false
	for tick in 115:
		_aim(vine.grip_global_position().x)
		await step(1)
		if hero.attached_vine == vine:
			held = true
			break
	_touch(base + Vector2(0, -65), false)
	hero.controls.clear_virtual()
	if held:
		_tap_jump()
		await step(9)
	check(held and bridge.state == RootBridge.State.CLOSED,
		label + ": soltar antes de tensar no activa el puente")
	await _place(vine.global_position.x - 43)
	var opened := await pull_natural_bridge(gate, bridge)
	check(opened and not is_instance_valid(hero.held_object), label + ": agarrar y cargar la liana sustituye el lanzamiento")
	if not opened:
		return
	await _capture("1-2-puente-tensado")
	var target_before: ForestThrowTarget
	for target in stage.throw_targets:
		if target.definition.mechanism_id == bridge.definition.mechanism_id:
			target_before = target
	check(is_instance_valid(target_before) and not target_before.active, label + ": el puente es el mismo y no duplica el receptor")
	check(await walk_to(float(gate.get("leave_x"))), label + ": cruza físicamente hasta la otra orilla")
	hero._die()
	main._resume()
	await step(9)
	check(hero.position.distance_to(saved_position) < 4 and stage.active_checkpoint_index == 0
		and bridge.state == RootBridge.State.CLOSED and bool(target_before.active),
		label + ": reintentar antes del mecanismo rearma cuerda, diana y apoyo (%s, %s)" %
		[RootBridge.State.keys()[bridge.state], target_before.active])
	if mirrored:
		return
	# La alternativa histórica usa su piña real, no comparte la bandera de
	# la liana. Al tocar después un farol, queda resuelta para volver por él.
	await _place(bridge.definition.pine_position.x - 55.0)
	var thrown := await throw_station(bridge.definition)
	check(thrown and bridge.state == RootBridge.State.OPEN, label + ": la piña sigue siendo una alternativa real")
	if not thrown:
		return
	var after := stage.checkpoint_positions()[1]
	await _place(after.x)
	var saved_after := stage.respawn_position
	hero._die()
	main._resume()
	await step(9)
	check(stage.active_checkpoint_index == 1 and hero.position.distance_to(saved_after) < 4.0
		and bridge.state == RootBridge.State.OPEN and not target_before.active,
		label + ": tras el farol posterior se conserva abierto al volver")


func _net(route: ForestRootGate, label: String) -> void:
	var crossing: Node2D = stage.get_meta(&"forest_canopy_crossing", null)
	var obstacle: StaticBody2D = route.get("obstacle")
	var at := obstacle.global_position.x
	await _place(at - 102)
	_tap_jump()
	var touched := false
	for tick in 112:
		_aim(at + 71.0)
		await step(1)
		if rides_floor(crossing.net):
			touched = true
			break
	hero.controls.clear_virtual()
	check(touched, label + ": desde el sendero un salto lleva a la red física, no a otra diana")
	if touched:
		await _capture("1-3-cruce-por-la-red")
	check(touched and await walk_to(float(route.get("leave_x"))) and not hero.dead and hero.health == 3,
		label + ": el camino bajo continúa y no recibe daño de Plumín")

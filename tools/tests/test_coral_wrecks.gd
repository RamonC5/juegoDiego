extends SceneTree
## Open the real selector and use the same event path as two thumbs on a
## phone. Lower crossings never require a stroke, shell, or route reset.
const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const MOVE := 6
const STROKE := 7
const MOVE_AT := Vector2(940.0, 340.0)
const STROKE_AT := Vector2(335.0, 340.0)
var game: Node2D
var hero: DiegoPlayer
var stage: Node2D
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://coral-wrecks-%d.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	for number in range(1, 4):
		var id := "world_02_level_%02d" % number
		if await _open_scene(progress, number):
			await _verify_scene(scratch, number, id)
			await AUDIO_CLEANUP.flush(self)
			game.queue_free()
			await _step(3)
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PECIOS DE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open_scene(progress: LevelProgress, number: int) -> bool:
	var selector: Control = load("res://game/boot/coral_adventures.tscn").instantiate()
	selector.progress = progress
	root.add_child(selector)
	current_scene = selector
	await _step(4)
	selector.level_buttons[number - 1].pressed.emit()
	await _step(9)
	game = current_scene as Node2D
	return _check(game != null and game.stage.has_method("submerged_route_share") and game.stage.DEFINITION.level_number == number,
		"2-%d: escena real desde el selector" % number)


func _verify_scene(scratch: String, number: int, id: String) -> void:
	hero = game.player
	stage = game.stage
	var collection := CollectionProgress.new(scratch + ".collection")
	collection.register_level(id, stage.collection_progress._manifests.get(id, {}))
	stage.collection_progress = collection
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = true
	game.settings.show_touch = true
	game.settings.gesture_scale = 1.0
	game.settings.left_handed = false
	game.touch.refresh()
	# Controlled swimmer input/geometry trial: no damage or pursuers change
	# the trajectory; dedicated fauna and combat suites retain those.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	var count := 0
	var actual_optional: int = stage.collectibles.size() + stage.fragments.size()
	_check(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3
		and actual_optional == [74, 80, 86][number - 1],
		id + ": tres llaves, dos guardados y sin añadir piezas")
	for water: CoralWater in stage.ocean_paths:
		for wreck: CoralWreck in water.wrecks:
			await _verify_wreck(water, wreck, id, number, count)
			count += 1
	_check(count == [1, 3, 2][number - 1], id + ": emplazamientos previstos")
	_check(stage.collected_keys.is_empty() and stage.active_checkpoint_index < 0 and not stage.completed,
		id + ": los pecios no reemplazan llaves, meta ni guardado")


func _verify_wreck(water: CoralWater, wreck: CoralWreck, id: String, number: int, index: int) -> void:
	var label := "%s, pecio %d" % [id, index + 1]
	var at := wreck.position
	var direction := wreck.direction
	var rush := at + Vector2(-61.0 * direction, 23.0)
	var rib := float(CoralWreck.RIBS[0 if direction > 0 else 1])
	var lee := at + Vector2(rib + 62.0 * direction, 78.0)
	var fast := Vector2(water.current_at(rush.y, rush.x), water.vertical_current_at(rush.x, rush.y))
	var slow := Vector2(water.current_at(lee.y, lee.x), water.vertical_current_at(lee.x, lee.y))
	_check(water.play_surface_y(at.x) == 618.0 and fast.x * direction > 8.0 and slow.length() < fast.length() * 0.62,
		"%s: corriente dirigida y remanso real sin mover el mar (%d → %d px/s)"
		% [label, roundi(fast.length()), roundi(slow.length())])
	if wreck.pulsed:
		_check(wreck.current_modifier(rush, 1.7).w > 1.9 * wreck.current_modifier(rush, 0.1).w,
			label + ": la fuerza cambia con el pulso")
		var strong := wreck.stroke_boost(rush, Vector2(direction, -0.1), 1.7)
		var slack := wreck.stroke_boost(rush, Vector2(direction, -0.1), 0.1)
		_check(strong.y < slack.y * 2.5,
			label + ": entrar en la bocana durante el pulso fuerte aumenta la subida")
	elif not wreck.boarded:
		var boost := wreck.stroke_boost(rush, Vector2(direction, -0.08), 0.0)
		_check(boost.x * direction > 19.0 and boost.y < 0.0
			and wreck.stroke_boost(rush, Vector2(-direction, -0.08), 0.0).is_zero_approx(),
			label + ": el casco de ensayo amplifica la brazada solo a favor de la corriente")
	var entrance := at + Vector2(-320.0 * direction, 166.0)
	var exit := at + Vector2(320.0 * direction, 166.0)
	hero.respawn(entrance)
	await _step(6)
	_touch(MOVE, MOVE_AT, true)
	var across := await _go(water, exit)
	var back := await _go(water, entrance)
	_touch(MOVE, MOVE_AT, false)
	_check(across and back and hero.swim_water == water, label + ": paso inferior en ambos sentidos, sin brazada")
	if wreck.boarded:
		var boost := wreck.stroke_boost(rush, Vector2(direction, -0.15), 1.6)
		_check(boost.x * direction > 23.0 and boost.y < 0.0
			and wreck.stroke_boost(rush, -Vector2(direction, 0), 1.6).is_zero_approx()
			and wreck.stroke_boost(exit, Vector2(direction, 0), 1.6).is_zero_approx(),
			label + ": la brazada ayuda solo a favor de la corriente y cerca de la escotilla")
	var shell: ForestCollectible
	for item: ForestCollectible in stage.collectibles:
		if not item.crystal and item.position.distance_squared_to(wreck.reward_points()[0]) < 0.1:
			shell = item
			break
	if not _check(is_instance_valid(shell) and not shell.taken, label + ": concha real sin recoger tras cruzar por debajo"):
		return
	_touch(MOVE, MOVE_AT, true)
	if not wreck.boarded:
		var gathered := await _go(water, shell.position + Vector2(0, 40))
		_check(gathered and shell.taken and hero.swim_water == water, label + ": alcanza la concha del primer remanso sin brazada")
		_touch(MOVE, MOVE_AT, false)
		return
	var hatch := at + Vector2(-29.0 * direction, 39.0)
	# La nueva repisa de 2-2 obliga a pasar por su carril inferior
	# antes de subir por el hueco; las demás aventuras no cambian.
	var center_below := true
	if wreck.uses_inclined_deck():
		center_below = await _go(water, at + Vector2(-29.0 * direction, 166.0))
	var under_hatch := await _go(water, at + Vector2(-29.0 * direction, 96.0))
	under_hatch = center_below and under_hatch
	if under_hatch:
		await _go(water, hatch)
		_steer(Vector2(direction * 0.46, 0.0))
		_touch(STROKE, STROKE_AT, true)
		await _step(5)
		_touch(STROKE, STROKE_AT, false)
	# Once in the hatch, stop the horizontal sweep; actual boards remain
	# solid, so steering too early into the sides must not pass through.
	await _go(water, shell.position + Vector2(0, 40))
	_touch(MOVE, MOVE_AT, false)
	_check(under_hatch and shell.taken and hero.swim_water == water
		and hero.position.y < at.y - 48.0, label + ": segundo pulgar y brazada recogen la concha desde la escotilla")
	if number == 2 and index == 0 and DisplayServer.get_name() != "headless":
		var path := OS.get_environment("SUPER_DIEGO_CORAL_WRECK_CAPTURE")
		if not path.is_empty():
			await _step(14)
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(path) == OK, "captura real 2-2")
	var high_lane_y := -114.0 if wreck.uses_inclined_deck() else -126.0
	var side_direction: float = direction if wreck.uses_inclined_deck() else 1.0
	if wreck.cargo_rigged:
		var net := wreck.get_node_or_null("SuspendedCargoNet") as AnimatableBody2D
		_check(is_instance_valid(net) and net.collision_layer == 1 and net.position.y > -170.0,
			label + ": la red cerrada tiene colisión visible de terreno")
		# Desde la concha se baja a la rueda con los mismos gestos; no
		# recolocar entre la rueda, el repliegue y la salida lateral.
		_touch(MOVE, MOVE_AT, true)
		var reached_wheel := await _go(water, wreck.wheel_world() + Vector2(0, 50))
		_touch(MOVE, MOVE_AT, false)
		_touch(MOVE, MOVE_AT, true)
		_touch(MOVE, MOVE_AT, false)
		await _step(40)
		_check(reached_wheel and wreck.hatch_routed_low and net.position.y < -234.0,
			label + ": Acción en la rueda iza la red física antes del cruce")
		_touch(MOVE, MOVE_AT, true)
		var rose := await _go(water, at + Vector2(18.0, high_lane_y))
		_touch(MOVE, MOVE_AT, false)
		_check(rose and hero.swim_water == water, label + ": sube a la ruta alta sin salir del agua")
	_touch(MOVE, MOVE_AT, true)
	var side := await _go(water, at + Vector2(305.0 * side_direction, high_lane_y))
	var returned := await _go(water, at + Vector2(320.0 * side_direction, 166.0))
	_touch(MOVE, MOVE_AT, false)
	_check(side and returned and not hero.dead and hero.swim_water == water,
		label + ": salida lateral de la escotilla de vuelta al trayecto, sin reiniciar")
	if number == 2 and index == 0:
		_check(wreck._cargo_departed, label + ": cruzar la red abierta registra el tramo de dominio")
		wreck.reset_route(at - Vector2(310.0, 0.0))
		await _step(4)
		_check(not wreck.hatch_routed_low and wreck.cargo_center().y > -170.0,
			label + ": el guardado anterior devuelve red y compuerta a su posición")
		await _verify_manual_hatch(water, wreck, label)


func _verify_manual_hatch(water: CoralWater, wreck: CoralWreck, label: String) -> void:
	var wheel := wreck.wheel_world()
	hero.respawn(wheel + Vector2(0, 49))
	await _step(6)
	_check(hero.swim_water == water and not wreck.hatch_routed_low,
		label + ": la rueda accesible no altera por sí sola el rumbo")
	var probe := wreck.position + Vector2(81.0 * wreck.direction, 93.0)
	var up := wreck.current_modifier(probe, 0.0).w
	_touch(MOVE, MOVE_AT, true)
	_touch(MOVE, MOVE_AT, false)
	await _step(8)
	var down := wreck.current_modifier(probe, 0.0).w
	_check(wreck.hatch_routed_low and down > up + 0.23
		and wreck.stroke_boost(wreck.position + Vector2(-61.0 * wreck.direction, 23.0),
			Vector2(wreck.direction, 0.0), 0.0).is_zero_approx(),
		label + ": el toque clásico desvía el chorro hacia abajo, no solo el dibujo")
	game.settings.classic_touch = false
	game.touch.refresh()
	var button: Vector2 = game.touch.control_rect(&"action").get_center()
	_touch(MOVE, button, true)
	_touch(MOVE, button, false)
	await _step(8)
	_check(not wreck.hatch_routed_low, label + ": el botón visible devuelve el chorro a la escotilla")
	var payload := ThrowableObject.new()
	payload.definition = ThrowableCatalog.DEFINITIONS[2]
	payload.position = wheel
	payload.aquatic = true
	stage.add_child(payload)
	payload.pick_up(hero.hand)
	hero.held_object = payload
	_touch(MOVE, button, true)
	_touch(MOVE, button, false)
	await _step(30)
	_check(not wreck.hatch_routed_low and not is_instance_valid(hero.held_object)
		and payload.state == ThrowableObject.State.THROWN,
		label + ": junto a la rueda, Acción todavía lanza un objeto sostenido")
	payload.queue_free()
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = true
	game.touch.refresh()
	hero.respawn(wheel + Vector2(0, 49))
	await _step(6)
	_touch(MOVE, MOVE_AT, true)
	_touch(MOVE, MOVE_AT, false)
	await _step(4)
	stage.biome_respawned.emit(wheel - Vector2(10.0, 0.0))
	_check(not wreck.hatch_routed_low, label + ": reaparecer antes del pecio rearma su escotilla")


func _go(water: CoralWater, target: Vector2) -> bool:
	for i in 390:
		var distance := target - hero.position
		if absf(distance.x) <= 14.0 and absf(distance.y) <= 16.0:
			return true
		if hero.dead or not is_instance_valid(hero.swim_water):
			return false
		var drift := water.current_at(hero.position.y, hero.position.x)
		var vertical := water.vertical_current_at(hero.position.x, hero.position.y)
		_steer(Vector2(clampf(distance.x / 104.0 - drift / 232.0, -0.96, 0.96),
			clampf(distance.y / 96.0 - vertical / 185.0, -0.96, 0.96)).limit_length())
		await _step(1)
	print("DESTINO DE PECIO NO ALCANZADO ", target, " desde ", hero.position)
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		var against := contact.get_collider() as Node2D
		print("CONTACTO ", against.name, " ", against.position, " n=", contact.get_normal(), " lay=", against.collision_layer)
	return false


func _steer(heading: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = MOVE
	event.position = MOVE_AT + heading * float(game.touch._travel)
	root.push_input(event, true)


func _touch(which: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = which
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s · %s" % ["OK" if ok else "FALLO", label, str(hero.position) if is_instance_valid(hero) else "selector"])
	return ok


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

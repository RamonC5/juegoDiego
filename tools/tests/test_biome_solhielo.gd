extends "res://tools/tests/test_forest_route.gd"
## Las seis escenas de aventura reales, con gestos/entradas virtuales dirigidos
## a la mecánica local. No mide duración ni prueba toda la ruta desde el menú.

var scratch: String


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	scratch = "user://sol-hielo-%s" % Time.get_ticks_usec()
	for world in [3, 4]:
		for number in range(1, 4):
			main = load("res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, number]).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			main.progress = LevelProgress.new(scratch + ".progress")
			stage = main.stage
			hero = main.player
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await step(6)
			check(stage.DEFINITION.level_id == "world_%02d_level_%02d" % [world, number] \
				and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 3 \
				and not stage.exit_door.is_open and is_instance_valid(stage.campaign_secret),
				"%d-%d conserva aventura, 3 llaves, 3 faroles y su zona secreta" % [world, number])
			if world == 3:
				await _ruins(number)
			else:
				await _ice(number)
			main.queue_free()
			paused = false
			await step(4)
	for kind in [".collection", ".progress"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(scratch + kind + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("BIOMAS SOL Y HIELO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _ruins(number: int) -> void:
	var station := stage.get_node_or_null("SunRuinsStation") as SunRuinsStation
	if not check(station != null and station.discs.size() == number, "3-%d instala sus espejos" % number):
		return
	hero.respawn(Vector2(station.shutter_x - 120.0, 600.0))
	await step(4)
	hero.controls.set_virtual_axis(1.0)
	await step(66)
	hero.controls.clear_virtual()
	check(hero.position.x < station.shutter_x - 25.0 and not station.is_open,
		"3-%d la puerta bloquea físicamente la ruta antes de alinear" % number)
	if number > 1:
		var wrong := await _go_to_disc(station.discs[1])
		hero.controls.set_virtual_action(&"crouch", true)
		await step(26)
		hero.controls.clear_virtual()
		check(wrong and station.aligned == 0, "3-%d agacharse en el disco no iluminado no salta el orden" % number)
	for index in station.discs.size():
		if not check(await _go_to_disc(station.discs[index]), "3-%d disco %d alcanzado a pie" % [number, index + 1]):
			return
		await step(23)
		check(station.aligned == index, "3-%d quedarse de pie no resuelve el espejo" % number)
		hero.controls.set_virtual_action(&"crouch", true)
		await step(9)
		if index == 0:
			paused = true
			await step(30)
			check(station.aligned == 0, "3-%d la pausa no termina de alinear" % number)
			paused = false
		await step(19)
		hero.controls.clear_virtual()
		await step(4)
		check(station.aligned == index + 1, "3-%d gesto de agacharse alinea espejo %d" % [number, index + 1])
	var crossed := await _pass_shutter(station.shutter_x + 76.0, 1.0)
	var returned := crossed and await _pass_shutter(station.shutter_x - 76.0, -1.0)
	check(station.is_open and crossed and returned, "3-%d la puerta se cruza y admite el regreso" % number)
	var spawn_farol: Vector2 = stage.checkpoint_positions()[0]
	hero.respawn(spawn_farol)
	hero.health = 2
	await step(12)
	check(stage.active_checkpoint_index == 0 and hero.health == 2, "3-%d farol real y sin curación" % number)
	stage.respawn_player()
	await step(3)
	check(station.is_open, "3-%d conserva puerta resuelta antes del farol" % number)
	stage.respawn_position = stage.DEFINITION.spawn
	stage.respawn_player()
	await step(3)
	check(not station.is_open and station.aligned == 0 and not station._barrier.disabled,
		"3-%d reinicia los espejos posteriores al punto de reaparición" % number)


func _pass_shutter(x: float, direction: float) -> bool:
	hero.controls.set_virtual_axis(direction)
	for frame in 130:
		if (hero.position.x - x) * direction > 0.0:
			hero.controls.clear_virtual()
			await step(8)
			return true
		await step(1)
	hero.controls.clear_virtual()
	return false


func _go_to_disc(x: float) -> bool:
	hero.controls.clear_virtual()
	await step(6)
	var reached := await walk_to(x, 430)
	await step(12)
	return reached and hero.is_on_floor() and absf(hero.position.x - x) <= 24.0


func _ice(number: int) -> void:
	var run := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	if not check(run != null and run.regions.size() >= 2, "4-%d instala hielo local" % number):
		return
	var initial := run.regions[0]
	var dry := hero.tuning
	hero.respawn(Vector2(230.0, 600.0))
	await step(5)
	var dry_drift := await _coast_distance()
	hero.respawn(initial.position + Vector2(26.0, 0.0))
	await step(5)
	var ice_drift := await _coast_distance()
	check(run.sliding and hero.tuning != dry and ice_drift >= dry_drift + 18.0,
		"4-%d al soltar, el hielo desliza %.0f px frente a %.0f en suelo" % [number, ice_drift, dry_drift])
	var frozen_at := hero.position
	paused = true
	await step(22)
	check(hero.position == frozen_at, "4-%d la pausa congela el deslizamiento" % number)
	paused = false
	hero.controls.set_virtual_action(&"crouch", true)
	await step(12)
	check(not run.sliding and hero.crouching and hero.tuning == dry and absf(hero.velocity.x) < 1.0,
		"4-%d agacharse frena sin botón nuevo" % number)
	hero.controls.clear_virtual()
	hero.respawn(Vector2(initial.end.x + 35.0, initial.position.y))
	await step(5)
	check(not run.sliding and hero.tuning == dry, "4-%d la nieve recupera el agarre de suelo" % number)
	for slot in stage.level_keys.size():
		if not await _ice_key(number, slot):
			return
	check(stage.exit_door.is_open, "4-%d las tres llaves de las crestas abren la salida" % number)
	stage.respawn_player()
	await step(3)
	check(not run.sliding and hero.tuning == dry and stage.collected_keys.size() == 3,
		"4-%d reaparecer devuelve agarre normal sin borrar las llaves" % number)


func _ice_key(number: int, slot: int) -> bool:
	var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
	var key := stage.level_keys[slot]
	var lift := _lift_for_key(key.position)
	if not check(is_instance_valid(lift), "4-%d conserva el acceso a la ladera de la llave %d" % [number, slot + 1]):
		return false
	var stand_x := lift.definition.start_position.x
	hero.respawn(Vector2(stand_x, 600.0))
	await step(10)
	var boarded := false
	for frame in 640:
		if lift.carries(hero):
			boarded = true
			break
		if hero.is_on_floor() and lift.position.y >= 558.0:
			hero.controls.request_tap_jump()
		await step(1)
	var raised := false
	for frame in (460 if boarded else 0):
		if lift.carries(hero) and lift.position.y <= lift.definition.end_position.y + 6.0:
			raised = true
			break
		await step(1)
	var shelf := lift.definition.end_position.y - 39.0
	var landed := raised and await jump_to(stand_x + 205.0, shelf)
	if not check(landed, "4-%d sube físicamente y salta a la cresta %d" % [number, slot + 1]):
		return false
	hero.controls.set_virtual_axis(1.0)
	var gathered_sliding := false
	for frame in 160:
		if key.taken:
			gathered_sliding = run.sliding
			break
		await step(1)
	hero.controls.clear_virtual()
	return check(gathered_sliding and stage.collected_keys.has(slot) and stage.exit_door.is_open == (slot == 2),
		"4-%d llave %d recogida físicamente deslizándose; sin atajo para la puerta" % [number, slot + 1])


func _coast_distance() -> float:
	hero.controls.set_virtual_axis(1.0)
	await step(20)
	var at := hero.position.x
	hero.controls.clear_virtual()
	await step(14)
	return hero.position.x - at


func _lift_for_key(at: Vector2) -> ForestMovingPlatform:
	var best: ForestMovingPlatform
	var distance := INF
	for lift in stage.moving_platforms:
		var landing := lift.definition.end_position
		var dx := at.x - landing.x
		if dx <= 280.0 or dx > 875.0 or absf(at.y + 89.0 - landing.y) > 2.0:
			continue
		if dx < distance:
			best = lift
			distance = dx
	return best

extends "res://tools/tests/test_forest_route.gd"
## Escenas reales y acciones táctiles. Las recolocaciones solo preparan cada
## estación y fase de la prueba; no se usan al agarrar, lanzar, inclinar ni saltar.
const SWAMP := preload("res://game/features/levels/biomes/swamp_balance.gd")
const MOVE := Vector2(941, 335)
const JUMP := Vector2(328, 335)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-volcanic-%s" % Time.get_ticks_usec()
	for world in [6, 8]:
		for number in [1, 2, 3]:
			var id := "world_%02d_level_%02d" % [world, number]
			var route := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, number]
			main = (load(route) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			main.settings.classic_touch = true
			main.settings.legacy_touch_zones = true
			main.settings.left_handed = false
			main.settings.show_touch = true
			main.settings.gesture_scale = 1.0
			main.touch.refresh()
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await step(6)
			check(stage.level_keys.size() == 3 and not stage.exit_door.is_open
				and stage.checkpoint_positions().size() == 2 and is_instance_valid(stage.get("campaign_secret")),
				id + ": llaves, faroles y secreto original")
			var bounds: Rect2 = stage.get_meta(&"route_choice_bounds")
			check(await _ground_bypass(bounds), id + ": cruce en tierra con arrastre, sin salto ni espera")
			if world == 6:
				await _swamp(id, number)
			else:
				await _volcano(id, number)
			await preload("res://tools/tests/audio_cleanup.gd").flush(self)
			main.queue_free()
			await step(3)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("BALANCÍN Y PRESIÓN: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _ground_bypass(bounds: Rect2) -> bool:
	hero.respawn(Vector2(bounds.position.x - 22, 600))
	await step(6)
	axis(1)
	for i in 200:
		await step(1)
		if hero.position.x > bounds.end.x + 12.0:
			axis(0)
			return hero.is_on_floor() and absf(hero.position.y - 600.0) < 3.0
	axis(0)
	return false


func _swamp(id: String, number: int) -> void:
	var ramp := stage.get_node_or_null("MangroveBalance") as SWAMP
	if not check(ramp != null, id + ": balancín instalado en la escena"):
		return
	if number == 3:
		hero.respawn(ramp.position + Vector2(400, 600))
		await step(8)
		tap(7, MOVE)
		await step(27)
		check(hero.held_object == ramp.ammo and not ramp.locked,
			id + ": recoger el barril en la estera no abre el camino")
		tap(7, MOVE)
		await step(58)
		check(ramp.locked and ramp.ammo.get_parent() == ramp.socket and not ramp.upper_collider.disabled
			and ramp.angle > 0.32, id + ": el lanzamiento físico cae en el cesto, tensa el cabo y fija la pasarela")
		await _reach_counterweight_ledge(ramp, id)
		var state := ramp.angle
		paused = true
		await step(10)
		check(is_equal_approx(ramp.angle, state), id + ": pausa congela la rampa")
		paused = false
		stage.respawn_position = stage.checkpoint_positions()[-1]
		stage.respawn_player()
		await step(3)
		check(ramp.locked, id + ": un contrapeso anterior al farol no vuelve a vaciarse")
		stage.respawn_position = stage.DEFINITION.spawn
		stage.respawn_player()
		await step(3)
		check(not ramp.locked and ramp.upper_collider.disabled and ramp.ammo.can_be_picked_up(),
			id + ": recomenzar antes devuelve el barril y la pasarela")
		return
	var launch_x := ramp.position.x + ramp.lever_x + 91.0
	hero.respawn(Vector2(launch_x, 600))
	await step(6)
	tap(8, JUMP)
	for i in 75:
		await step(1)
		if ramp.angle > 0.18:
			break
	check(ramp.angle > 0.18 and ramp._on_lever(hero),
		"%s: salto táctil al extremo derecho inclina el tronco (%.2f rad)" % [id, ramp.angle])
	if number == 2:
		axis(-1)
		for i in 55:
			await step(1)
			if hero.position.x < ramp.position.x + ramp.lever_x - 90:
				break
		axis(0)
		check(ramp._on_lever(hero) and hero.position.y < ramp.LEVER_Y - 15.0,
			id + ": andar al otro extremo gana altura sin cambiar el salto")
	else:
		hero.respawn(Vector2(launch_x, 600.0))
		await step(30)
		check(absf(ramp.angle) < 0.02, id + ": al quitar el peso el gozne vuelve al neutro")


func _reach_counterweight_ledge(ramp: SWAMP, id: String) -> void:
	var start_x := ramp.position.x + ramp.lever_x + 91.0
	hero.respawn(Vector2(start_x, 600.0))
	await step(6)
	tap(8, JUMP)
	for i in 70:
		await step(1)
		if ramp._on_lever(hero):
			break
	check(ramp._on_lever(hero), id + ": el tronco cargado se aborda con un salto")
	axis(-1)
	for i in 58:
		await step(1)
		if hero.position.x < ramp.position.x + ramp.lever_x - 106:
			break
	axis(0)
	await step(2)
	var altitude := hero.position.y
	tap(8, JUMP)
	axis(-1)
	for i in 92:
		if i == 19:
			tap(8, JUMP)
		if hero.position.x < ramp.position.x + 212.0:
			axis(0)
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - ramp.upper.position.y) < 3.0:
			break
	axis(0)
	check(altitude < 457.0 and hero.is_on_floor() and absf(hero.position.y - ramp.upper.position.y) < 3.0,
		id + ": el cesto permite cruzar el tronco y saltar a la pasarela alta")


func _volcano(id: String, number: int) -> void:
	var plant := stage.get_node_or_null("ObsidianPressureWorkshop") as ObsidianVolcano
	if not check(plant != null and plant.pistons.size() == mini(2, number), id + ": cámaras jugables instaladas"):
		return
	var piston = plant.pistons[0]
	plant.seconds = 0.0
	hero.respawn(Vector2(piston.deck_home.x - 5, 600.0))
	await step(7)
	tap(8, JUMP)
	for i in 72:
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - piston.deck_home.y) < 5.0:
			break
	check(hero.is_on_floor() and absf(hero.position.y - piston.deck_home.y) < 5.0,
		id + ": Diego embarca con el salto táctil real")
	plant.seconds = plant.cold_seconds + 0.35
	await step(8)
	check(piston.lift < 0.01 and piston.gauge > 0.1 and plant.temperature(0) == ObsidianVolcano.WARNING,
		id + ": sale vapor y carga el manómetro sin levantar el pistón")
	for i in 100:
		await step(1)
		if piston.lift > 0.90:
			break
	check(piston.lift > 0.90 and piston.capped and plant.temperature(0) == ObsidianVolcano.HOT
		and hero.is_on_floor() and absf(hero.position.y - piston.position.y) < 6.0,
		"%s: al cortarse el vapor, el émbolo eleva físicamente a Diego (%.0f/%.0f)" % [id, hero.position.y, piston.position.y])
	if number > 1:
		var second = plant.pistons[1]
		check(second.lift < 0.1, id + ": la segunda cámara se anuncia antes de elevarse")
		# La segunda cámara comparte la misma fase pero con su retardo.
		for i in 70:
			await step(1)
			if second.lift > 0.88:
				break
		check(second.lift > 0.88 and second.capped and plant.temperature(1) == ObsidianVolcano.HOT,
			id + ": el segundo pistón alcanza su propia ventana de presión")
	if number == 3:
		await _ember_jump(plant, id)
	var clock := plant.seconds
	paused = true
	await step(11)
	check(is_equal_approx(plant.seconds, clock), id + ": la pausa congela manómetro y émbolo")
	paused = false
	stage.respawn_player()
	await step(3)
	check(piston.lift < 0.01 and plant.temperature(0) == ObsidianVolcano.COLD,
		id + ": el farol previo rearma el primer intervalo")


func _ember_jump(plant: ObsidianVolcano, id: String) -> void:
	var first = plant.pistons[0]
	var second = plant.pistons[1]
	plant.seconds = 0.0
	await step(4)
	# De pie sobre el primer pistón. Desde este punto se encadena ambas
	# cámaras con los mismos toques de la aventura, sin otro ajuste del reloj.
	hero.respawn(first.deck_home + Vector2(22, -4))
	await step(6)
	for i in 400:
		await step(1)
		if first.lift > 0.75:
			break
	tap(8, JUMP)
	axis(1)
	var aboard := false
	for i in 130:
		if i == 21:
			tap(8, JUMP)
		if hero.position.x > second.deck_home.x - 12.0:
			axis(0)
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - second.position.y) < 4.0 				and absf(hero.position.x - second.position.x) < 55.0:
			aboard = true
			break
	axis(0)
	check(aboard and second.lift > 0.70, id + ": salta de cámara a cámara durante la ventana alta")
	if not aboard:
		return
	tap(8, JUMP)
	var min_y := hero.position.y
	for i in 32:
		await step(1)
		min_y = minf(min_y, hero.position.y)
	check(min_y < 217.0, id + ": se alcanza la altura de las brasas desde el segundo pistón")


func tap(index: int, point: Vector2) -> void:
	touch(index, point, true)
	touch(index, point, false)


func axis(direction: float) -> void:
	touch(10, MOVE, false)
	if is_zero_approx(direction):
		return
	touch(10, MOVE, true)
	var event := InputEventScreenDrag.new()
	event.index = 10
	event.position = MOVE + Vector2(direction * 75, 0)
	root.push_input(event, true)


func touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)

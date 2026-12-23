extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Ruta geométrica continua con controles y lanzamientos reales.
## Se excluye la colisión con enemigos para aislar geometría; combate se prueba aparte.

var main: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func step(count: int) -> void:
	for frame in count:
		await physics_frame
		await process_frame


func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
	print("%s %s · posición %s" % ["OK" if ok else "FALLO", message, hero.position if is_instance_valid(hero) else Vector2.ZERO])
	return ok


func walk_to(x: float, max_frames: int = 2200) -> bool:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for frame in max_frames:
		if stage.completed:
			return true
		if hero.dead:
			return false
		var diff: float = x - hero.position.x
		if absf(diff) < 7.0:
			hero.controls.clear_virtual()
			await step(10)
			return true
		var direction: float = signf(diff)
		hero.controls.set_virtual_axis(direction)
		if hero.is_on_floor():
			hero.controls.set_virtual_action(&"jump", false)
			# La nueva raíz baja del prólogo se cruza con la misma pulsación
			# que emplea un jugador; no se desactiva el sólido ni se recoloca.
			for node in stage.get_meta(&"main_rhythm_sites", []):
				var sill := node as ForestPlatform
				if sill == null or not sill.is_ground:
					continue
				var edge := sill.position.x if direction > 0 else sill.position.x + sill.dimensions.x
				var ahead := (edge - hero.position.x) * direction
				if ahead > 0.0 and ahead < 62.0 and hero.position.y - sill.position.y > 14.0:
					hero.controls.set_virtual_action(&"jump", true)
			for section in stage.DEFINITION.ground_sections:
				var distance: float = (section.end.x - hero.position.x) if direction > 0 else (hero.position.x - section.position.x)
				if distance > 0 and distance < 58 and absf(hero.position.y - section.position.y) < 3:
					hero.controls.set_virtual_action(&"jump", true)
		await step(1)
	hero.controls.clear_virtual()
	return false


func rides_floor(body: Node2D) -> bool:
	if not is_instance_valid(body) or not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == body and contact.get_normal().dot(Vector2.UP) > 0.63:
			return true
	return false


func pull_natural_bridge(gate: ForestRootGate, bridge: RootBridge) -> bool:
	var vine: ForestSwingingVine = gate.get("counterweight")
	if not is_instance_valid(vine) or not await ground_to(vine.global_position.x - 26):
		return false
	hero.controls.set_virtual_action(&"climb_up", true)
	hero.controls.request_tap_jump()
	var seized := false
	for tick in 155:
		var dx := vine.grip_global_position().x - hero.position.x
		hero.controls.set_virtual_axis(clampf(dx / 28.0, -1.0, 1.0))
		await step(1)
		seized = seized or hero.attached_vine == vine
		if seized and bridge.state != RootBridge.State.CLOSED:
			break
	if not seized or bridge.state == RootBridge.State.CLOSED:
		hero.controls.clear_virtual()
		return false
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	for tick in 118:
		var target := vine.global_position.x + 113.0
		hero.controls.set_virtual_axis(clampf((target - hero.position.x) / 22.0, -1.0, 1.0))
		await step(1)
		if tick > 10 and hero.is_on_floor() and absf(hero.position.y - 600) < 3:
			break
	hero.controls.clear_virtual()
	return bridge.state == RootBridge.State.OPEN and stage.activated_mechanisms.has(bridge.definition.mechanism_id) and not hero.dead


func cross_natural_pass(gate: ForestRootGate) -> bool:
	var start_x: float = gate.get("approach_x")
	var exit_x: float = gate.get("leave_x")
	var kind := int(gate.get("passage"))
	if kind >= 3:
		return await walk_to(exit_x) and not hero.dead
	var obstacle: StaticBody2D = gate.get("obstacle")
	if not is_instance_valid(obstacle) or not await ground_to(start_x):
		return false
	var shape: Vector2 = obstacle.get_meta(&"extent")
	var at := obstacle.global_position
	var life := hero.health
	var contact := false
	match kind:
		0:
			if not await walk_to(at.x - 68):
				return false
			contact = await jump_to(at.x + shape.x * 0.47, at.y) and rides_floor(obstacle)
		1:
			if not await walk_to(at.x - 41):
				return false
			hero.controls.set_virtual_axis(1)
			hero.controls.set_virtual_action(&"crouch", true)
			for tick in 280:
				await step(1)
				if hero.crouching and hero.is_on_floor() and hero.position.x > at.x and hero.position.x < at.x + shape.x:
					contact = true
				if hero.position.x > at.x + shape.x + 37:
					break
			hero.controls.clear_virtual()
		2:
			var crossing: Node2D = stage.get_meta(&"forest_canopy_crossing", null)
			if crossing == null or not await walk_to(at.x - 82):
				return false
			hero.controls.request_tap_jump()
			for i in 115:
				var target_x := at.x + 74.0
				var stopping := hero.velocity.x * absf(hero.velocity.x) / 2200.0
				hero.controls.set_virtual_axis(clampf((target_x - hero.position.x - stopping) / 28.0, -1.0, 1.0))
				await step(1)
				if rides_floor(crossing.net):
					contact = true
					break
			hero.controls.clear_virtual()
	if not contact:
		return false
	var crossed := await walk_to(exit_x)
	return crossed and not hero.dead and hero.health == life


func jump_to(x: float, floor_y: float) -> bool:
	hero.controls.set_virtual_action(&"jump", false)
	await step(2)
	hero.controls.set_virtual_action(&"jump", true)
	for frame in 100:
		var diff: float = x - hero.position.x
		hero.controls.set_virtual_axis(signf(diff) if absf(diff) > 5 else 0.0)
		await step(1)
		if frame > 12 and hero.is_on_floor():
			hero.controls.clear_virtual()
			await step(3)
			return absf(hero.position.y - floor_y) < 4
	hero.controls.clear_virtual()
	return false


func reach_canopy_key(slot: int) -> bool:
	var routes: Array = stage.get_meta(&"canopy_key_routes", [])
	if routes.is_empty():
		return stage.level_keys[slot].taken
	if stage.level_keys[slot].taken:
		return true
	var route: Array = routes[slot]
	if not await walk_to(route[0].x):
		return false
	for at: Vector2 in route:
		if stage.level_keys[slot].taken:
			break
		if hero.is_on_floor() and absf(hero.position.y - at.y) < 20.0 and absf(hero.position.x - at.x) < 65.0:
			continue
		hero.controls.set_virtual_action(&"jump", false)
		await step(2)
		hero.controls.set_virtual_action(&"jump", true)
		var launched := false
		for i in 115:
			var diff := at.x - hero.position.x
			hero.controls.set_virtual_axis(signf(diff) if absf(diff) > 7.0 else 0.0)
			await step(1)
			if not hero.is_on_floor():
				launched = true
			if stage.level_keys[slot].taken or (launched and hero.is_on_floor() and absf(hero.position.y - at.y) < 20.0):
				break
			if i == 19 and hero.velocity.y > -170.0 and hero.position.y > at.y - 14.0:
				hero.controls.set_virtual_action(&"jump", false)
			if i == 21 and hero.velocity.y > -150.0 and hero.position.y > at.y - 14.0:
				hero.controls.set_virtual_action(&"jump", true)
		hero.controls.clear_virtual()
		await step(10)
	if not stage.level_keys[slot].taken:
		return false
	var key_x := stage.level_keys[slot].position.x
	var last_before_goal := stage.DEFINITION.goal.x - key_x < 400.0
	var exit_x := key_x + (-134.0 if last_before_goal else 348.0)
	if not await walk_to(exit_x):
		return false
	await step(48)
	return not hero.dead and hero.is_on_floor()


func ground_to(x: float) -> bool:
	if hero.position.y < 590 and hero.is_on_floor():
		for rect in stage.DEFINITION.raised_platforms:
			if absf(hero.position.y - rect.position.y) < 4 and hero.position.x >= rect.position.x - 30 and hero.position.x <= rect.end.x + 30:
				if not await walk_to(rect.end.x + 80):
					return false
				await step(65)
				break
	if not await walk_to(x):
		return false
	await step(50)
	return hero.is_on_floor() and absf(hero.position.y - 600) < 4


func reach_station(station: RootBridgeDefinition) -> bool:
	var floor_y: float = station.pine_position.y + 26
	if floor_y > 590:
		return await ground_to(station.pine_position.x)
	var crest := Rect2()
	for rect in stage.DEFINITION.raised_platforms:
		if absf(rect.position.y - floor_y) < 2 and station.pine_position.x > rect.position.x and station.pine_position.x < rect.end.x:
			crest = rect
			break
	if not crest.has_area():
		return false
	var chain: Array[Rect2] = [crest]
	while chain[0].position.y < 485:
		var previous := Rect2()
		for rect in stage.DEFINITION.raised_platforms:
			if absf(rect.position.y - chain[0].position.y - 85) < 2 and absf(rect.end.x - chain[0].position.x + 20) < 2:
				previous = rect
				break
		if not previous.has_area():
			break
		chain.push_front(previous)
	if chain[0].position.y >= 485:
		var reached_ground: bool = await ground_to(chain[0].position.x + 90)
		# El salto más alto sobre el hueco anterior puede aterrizar directamente en
		# la primera terraza. Ese acceso físico ya ha completado el primer ascenso.
		var on_first_step: bool = hero.is_on_floor() and absf(hero.position.y - chain[0].position.y) < 4 and hero.position.x >= chain[0].position.x and hero.position.x <= chain[0].end.x
		if not reached_ground and not on_first_step:
			return false
		if not on_first_step and not await jump_to(chain[0].position.x + 90, chain[0].position.y):
			return false
		for index in range(1, chain.size()):
			if not await walk_to(chain[index - 1].end.x - 25):
				return false
			if not await jump_to(chain[index].position.x + 85, chain[index].position.y):
				return false
	else:
		# Las copas altas solo tienen acceso por el tronco que llega a su orilla.
		var lift: ForestMovingPlatform
		for platform in stage.moving_platforms:
			if absf(platform.definition.end_position.x - crest.position.x + 170) < 2 and absf(platform.definition.end_position.y - crest.position.y - 35) < 2:
				lift = platform
				break
		if lift == null or not await ground_to(lift.definition.start_position.x):
			return false
		var boarded: bool = false
		for frame in 650:
			if lift.carries(hero):
				boarded = true
				break
			if hero.is_on_floor() and lift.position.y > 510:
				hero.controls.set_virtual_action(&"jump", false)
				await step(1)
				hero.controls.set_virtual_action(&"jump", true)
			await step(1)
		hero.controls.clear_virtual()
		if not boarded:
			return false
		for frame in 650:
			if lift.position.y <= lift.definition.end_position.y + 4:
				break
			await step(1)
		if not await walk_to(lift.position.x + 90):
			return false
		if not await jump_to(crest.position.x + 85, crest.position.y):
			return false
	return await walk_to(station.pine_position.x)


func throw_station(station: RootBridgeDefinition) -> bool:
	if not await reach_station(station):
		return false
	hero.controls.set_virtual_axis(1)
	await step(2)
	hero.controls.set_virtual_axis(0)
	await step(5)
	for action in 2:
		hero.controls.set_virtual_action(&"grab_throw", true)
		await step(1)
		hero.controls.set_virtual_action(&"grab_throw", false)
		await step(25)
	await step(60)
	return stage.activated_mechanisms.has(station.mechanism_id)


func _rope_intercept(current: ForestSwingingVine, following: ForestSwingingVine) -> bool:
	# La muestra incluye el primer frame físico sin gravedad de la suelta,
	# el avance de las cuerdas previo al salto y el impulso horizontal que
	# conserva el movimiento real de Diego. Las rutas nuevas llegan en otra
	# fase del péndulo: no se reinicia su reloj para hacer pasar un guion.
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var reach := current.length - hero.vine_climb_distance
	var a := current.angle_at(current.elapsed + dt)
	var knot_next := current.global_position + Vector2(sin(a), cos(a)) * reach
	var grip := (knot_next - current.grip_global_position(hero.vine_climb_distance)) / dt
	var v := Vector2(clampf(320.0 + grip.x * 0.75, -510.0, 510.0),
		-510.0 + minf(grip.y * 0.35, 0.0))
	var hand := knot_next
	for tick in range(1, 49):
		if tick > 1:
			v.x = move_toward(v.x, maxf(v.x, hero.tuning.run_speed), hero.tuning.air_acceleration * dt)
			v.y = minf(v.y + hero.tuning.gravity * dt, hero.tuning.maximum_fall_speed)
		hand += v * dt
		var tilt := following.angle_at(following.elapsed + tick * dt)
		var knot := following.global_position + Vector2(sin(tilt), cos(tilt)) * following.length
		if hand.distance_to(knot) < ForestSwingingVine.HAND_REACH * 0.74:
			return true
	return false


func cross_vine_ravine(crossing_index: int = 0, reposition: bool = true, protect_from_fauna: bool = true) -> bool:
	# La recuperación física del barranco permite reintentar sin que el guion
	# coloque a Diego en una cuerda ni altere la fase del balanceo.
	for attempt in (1 if reposition else 3):
		if await _cross_vine_once(crossing_index, reposition, protect_from_fauna):
			return true
		if hero.dead:
			break
		await step(48)
	return false


func _cross_vine_once(crossing_index: int, reposition: bool, protect_from_fauna: bool = true) -> bool:
	# Cada salto suelta una cuerda y engancha otra con una pulsación normal.
	var crossing: ForestVineCrossing = stage.vine_crossings[crossing_index]
	var first: ForestSwingingVine = crossing.vines[0]
	var approach: Vector2 = crossing.global_position + Vector2(ForestVineCrossing.FIRST_VINE_X - 85.0, 600)
	if reposition:
		hero.respawn(approach)
	elif not await ground_to(approach.x):
		return false
	if protect_from_fauna:
		hero.invulnerability = 100000.0
	hero.controls.set_virtual_axis(1.0)
	if reposition:
		hero.controls.set_virtual_action(&"jump", true)
	var grabbed: bool = false
	for frame in (125 if reposition else 360):
		if not reposition:
			# Aproximación física al nudo móvil, sin fijar artificialmente su fase.
			var target_x: float = minf(first.grip_global_position().x, crossing.position.x + 1800)
			var distance: float = target_x - hero.position.x
			hero.controls.set_virtual_axis(signf(distance) if absf(distance) > 10 else 0.0)
			if hero.is_on_floor() and frame % 15 == 0:
				hero.controls.request_tap_jump()
		await step(1)
		if hero.attached_vine == first:
			grabbed = true
			break
	hero.controls.set_virtual_action(&"jump", false)
	if not grabbed:
		print("LIANAS: no se alcanzó el primer agarre; nudo=", first.grip_global_position(), " héroe=", hero.position)
		hero.controls.clear_virtual()
		return false
	hero.controls.set_virtual_axis(1.0)

	for index in range(1, crossing.vines.size()):
		var current: ForestSwingingVine = crossing.vines[index - 1]
		var following: ForestSwingingVine = crossing.vines[index]
		var launched: bool = false
		# Tomar una oscilación en la que el arco y el siguiente nudo se
		# crucen, aun si el tiempo en las copas cambió la fase de llegada.
		for frame in 340:
			if hero.attached_vine != current:
				break
			if _rope_intercept(current, following):
				hero.controls.set_virtual_action(&"jump", true)
				await step(1)
				hero.controls.set_virtual_action(&"jump", false)
				launched = true
				break
			await step(1)
		if not launched:
			print("LIANAS: no se lanzó desde la cuerda ", index - 1)
			hero.controls.clear_virtual()
			return false
		var caught: bool = false
		for frame in 145:
			await step(1)
			if hero.attached_vine == following:
				caught = true
				break
			if hero.dead:
				break
		if not caught:
			print("LIANAS: no se alcanzó la cuerda ", index, " héroe=", hero.position, " nudo=", following.grip_global_position())
			hero.controls.clear_virtual()
			return false
		hero.controls.set_virtual_axis(1.0)
		await step(14)

	# Desde la última liana Diego salta hasta la orilla de enfrente.
	var final_vine: ForestSwingingVine = crossing.vines[crossing.vines.size() - 1]
	for frame in 340:
		if final_vine.grip_velocity.x > 60.0 and final_vine.angle > 0.14:
			break
		await step(1)
	hero.controls.set_virtual_action(&"jump", true)
	await step(1)
	hero.controls.set_virtual_action(&"jump", false)
	for frame in 200:
		await step(1)
		if hero.is_on_floor() and hero.global_position.x > crossing.global_position.x + ForestVineCrossing.RAVINE_RIGHT + 55:
			hero.controls.clear_virtual()
			return true
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false


func _run() -> void:
	main = load("res://game/boot/main.tscn").instantiate()
	main.collection_progress = CollectionProgress.new("user://collection-test_forest_route-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	root.add_child(main)
	stage = main.stage
	hero = main.player
	main.progress = LevelProgress.new("user://expanded-route-progress.json")
	await step(8)
	hero.invulnerability = 100000.0
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false
	for index in 2:
		if not check(await throw_station(stage.DEFINITION.bridges[index]), "prólogo: puente %d mediante entrada real" % index):
			_finish()
			return
	for gate in stage.root_gates:
		var index := int(str(gate.definition.gate_id).get_slice("_", 1))
		var natural := gate.has_meta(&"forest_rhythm_passage")
		if not natural and not check(await throw_station(gate.definition.stations[0]), "tramo %d: ascenso y primera diana" % index):
			_finish()
			return
		if index == 5:
			if not check(await cross_vine_ravine(0, false), "barranco: subir liana y rebotar por las dianas para alcanzar tierra firme"):
				_finish()
				return
		for bridge in stage.bridges:
			if bridge.state == RootBridge.State.CLOSED and bridge.definition.pine_position.x > gate.definition.stations[0].pine_position.x and bridge.definition.pine_position.x < gate.position.x:
				if not check(await throw_station(bridge.definition), "tramo %d: puente intermedio" % index):
					_finish()
					return
		if natural and not check(await cross_natural_pass(gate), "tramo %d: el nuevo paso se cruza por contacto" % index):
			_finish()
			return
		if not natural and gate.definition.stations.size() > 1 and not check(await throw_station(gate.definition.stations[1]), "tramo %d: segunda diana" % index):
			_finish()
			return
		if not check(gate.is_open and await walk_to(gate.position.x + 105), "tramo %d: cruzar las raíces abiertas" % index):
			_finish()
			return
		if index in [3, 6, 9]:
			if not check(await reach_canopy_key(index / 3 - 1) and stage.collected_keys.size() == index / 3,
					"llave de copa %d recogida físicamente al subir y regresar" % (index / 3)):
				_finish()
				return
	check(await walk_to(GATE_DRIVER.approach_x(stage)), "recorrido continuo hasta el cierre")
	check(await GATE_DRIVER.finish(self,stage,hero), "tres encajes voluntarios y cruce del portón")
	check(stage.completed and stage.collected_keys.size() == 3 and not hero.dead, "salida y resultado de las tres rutas")
	print("RUTA GEOMÉTRICA: %.1f s simulados con protección; no es una primera partida del público objetivo" % stage.seconds)
	_finish()


func _finish() -> void:
	main.queue_free()
	paused = false
	await step(3)
	DirAccess.remove_absolute("user://expanded-route-progress.json")
	print("RESULTADO RUTA AMPLIADA: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)



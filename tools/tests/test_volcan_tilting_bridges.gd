extends SceneTree
## Físicas reales en las escenas de aventura, no emulación del integrador.
## Las reposiciones inicializan sondas locales; el contacto y los saltos son reales.

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])


func _step(count: int) -> void:
	for frame in count:
		await physics_frame


func _contact(hero: CharacterBody2D, deck: AnimatableBody2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() == deck:
			return true
	return false


func _land(hero: DiegoPlayer, at: Vector2, deck: AnimatableBody2D) -> bool:
	hero.controls.clear_virtual()
	hero.respawn(at - Vector2(0, 27))
	for i in 35:
		await _step(1)
		if _contact(hero, deck):
			return true
	return false


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for phase in range(1, 4):
		var game: Node2D = (load("res://game/boot/campaign/world_08/level_%02d.tscn" % phase) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new("user://bridge-physics-%d-%d" % [Time.get_ticks_usec(), phase])
		root.add_child(game)
		current_scene = game
		await _step(6)
		var stage := game.stage as CampaignStage
		var hero := game.player as DiegoPlayer
		var bridges: Array = stage.get_meta(&"obsidian_tilting_bridges", [])
		_check(bridges.size() == [2, 1, 2][phase - 1], "8-%d: puentes en la escena real" % phase)
		if phase == 3 and not bridges.is_empty():
			var route: Node2D = bridges[0].get_meta(&"volcan_route")
			var crossing: Node2D = route.get("crossing")
			_check(_supports_visible(route, false),
				"8-3: el tramo cerrado no muestra apoyos sin colisión")
			var valve: Vector2 = crossing.call("valve_position", 1)
			hero.respawn(valve)
			await _step(6)
			hero.controls.set_virtual_action(&"crouch", true)
			await _step(64)
			hero.controls.clear_virtual()
			_check(int(crossing.get("mode")) == 1 and bool(crossing.call("settled")),
				"8-3: la válvula física habilita el par de puentes")
			_check(_supports_visible(route, true),
				"8-3: la vista y los sólidos vuelven al mismo tiempo")
			await _enemy_weight(hero, bridges[0], route)
		for bridge in bridges:
			await _probe(hero, bridge, phase)
		if phase == 2 and not bridges.is_empty():
			await _loose_shelf(hero, stage, bridges[0].get_meta(&"volcan_route"))
		game.queue_free()
		paused = false
		await _step(5)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("PUENTES DEL VOLCÁN: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))


func _probe(hero: DiegoPlayer, bridge: Node2D, phase: int) -> void:
	var deck: AnimatableBody2D = bridge.get("deck_body")
	var label := "8-%d · %s" % [phase, bridge.name]
	if not is_instance_valid(deck):
		_check(false, label + ": collider físico")
		return
	# El peso del enemigo está verificado aparte con IA activa; aquí se aísla
	# la respuesta de los dos extremos al peso de Diego para poder medirla.
	bridge.set("enemy_mass", 0.0)
	var foe: Variant = bridge.get("enemy")
	if is_instance_valid(foe):
		foe._contact.set_deferred("monitoring", false)
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	bridge.call("reset_bridge")
	await _step(3)
	var origin: Vector2 = bridge.call("surface_point", 0.0)
	_check(await _land(hero, origin, deck), label + ": contacto de Diego en el eje")
	await _step(5)
	var centered: float = bridge.call("angle_degrees")
	_check(absf(centered) < 6.0, label + ": carga centrada sin giro rápido")
	var before_jump := hero.position
	hero.controls.set_virtual_action(&"jump", true)
	await _step(8)
	_check(not _contact(hero, deck) and hero.position.y < before_jump.y - 20.0,
		label + ": despegue real sin arrastre")
	_check(hero.jumps_used == 1, label + ": mantener salto no consume el doble salto")
	hero.controls.clear_virtual()
	var half_span: float = float(bridge.get("span")) * 0.5
	for direction in [-1, 1]:
		hero.respawn(origin - Vector2(0, 155))
		bridge.call("reset_bridge")
		await _step(3)
		var edge: Vector2 = bridge.call("surface_point", direction * half_span * 0.70)
		_check(await _land(hero, edge, deck), label + ": contacto en extremo %d" % direction)
		await _step(10)
		var inclination: float = bridge.call("angle_degrees")
		var actual: float = rad_to_deg(deck.rotation)
		print("Ángulo centro %.2f°, extremo %d %.2f°, cuerpo %.2f°" % [centered, direction, inclination, actual])
		_check(inclination * direction > 0.50,
			label + ": el peso hunde el extremo cargado")
		_check(absf(inclination - actual) < 2.0, label + ": colisión y tablero rotan juntos")
		var before_pause: float = bridge.call("angle_degrees")
		paused = true
		await _step(8)
		_check(is_equal_approx(before_pause, float(bridge.call("angle_degrees"))), label + ": pausa congela el mecanismo")
		paused = false
	if phase in [1, 2]:
		await _neutral_slide(hero, bridge, deck, label)
	if bool(bridge.get("breakable")):
		await _stress_anchor(hero, bridge, deck, label)
	hero.respawn(origin - Vector2(0, 150))
	bridge.call("reset_bridge")
	_check(not bool(bridge.get("anchor_broken")) and float(bridge.get("warning_progress")) < 0.05,
		label + ": se restaura el anclaje y el aviso")


func _neutral_slide(hero: DiegoPlayer, bridge: Node2D, deck: AnimatableBody2D, label: String) -> void:
	bridge.call("reset_bridge")
	await _step(3)
	var at: Vector2 = bridge.call("surface_point", float(bridge.get("span")) * 0.39)
	if not await _land(hero, at, deck):
		_check(false, label + ": asiento de la prueba de deriva")
		return
	var from_local: float = deck.to_local(hero.global_position).x
	var downhill := 0.0
	var looked_at := -1
	var slipped_at := -1
	var hit_slope := false
	var lower: Rect2 = bridge.get_meta(&"recovery_surface")
	var rescue_test := int(bridge.get_meta(&"volcan_phase")) == 1
	var on_lower := false
	var hit_points := hero.health
	for frame in 100:
		await physics_frame
		var tilt: float = bridge.call("angle_degrees")
		hit_slope = hit_slope or tilt > 17.0
		if slipped_at < 0 and tilt >= rad_to_deg(float(bridge.get("SLIP"))):
			slipped_at = frame
		if looked_at < 0 and float(bridge.get("warning_progress")) >= 0.26:
			looked_at = frame
		if _contact(hero, deck):
			downhill = maxf(downhill, deck.to_local(hero.global_position).x - from_local)
		if rescue_test and hit_slope and hero.is_on_floor() and absf(hero.position.y - lower.position.y) < 3.0 \
				and hero.position.x > lower.position.x - 12.0 and hero.position.x < lower.end.x + 12.0:
			on_lower = true
			break
	_check(hit_slope and downhill > 9.0, label + ": deriva cuesta abajo sin pulsar (%.1f px)" % downhill)
	_check(looked_at >= 0 and slipped_at - looked_at >= 11,
		label + ": margen visible antes de resbalar (%.0f ms)" % ((slipped_at - looked_at) * 1000.0 / Engine.physics_ticks_per_second))
	if not rescue_test:
		return
	_check(on_lower and hero.health == hit_points, label + ": deslizamiento hasta la repisa inferior sin daño, " + str(hero.position))
	if not on_lower:
		return
	var route: Node2D = bridge.get_meta(&"volcan_route")
	var shelves: Array = route.get("fixed_decks")
	var upper: Rect2 = shelves[1]
	_check(await _exit_recovery(hero, upper) and hero.health == hit_points,
		label + ": salto desde el rescate a la salida alta sin daño, " + str(hero.position))


func _exit_recovery(hero: DiegoPlayer, upper: Rect2) -> bool:
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	hero.controls.set_virtual_action(&"jump", true)
	var recovered := false
	for tick in 105:
		var remaining := upper.get_center().x - hero.position.x
		hero.controls.set_virtual_axis(clampf(remaining / 35.0, -1.0, 1.0))
		await physics_frame
		if tick == 22 and hero.position.y > upper.position.y + 10.0:
			hero.controls.set_virtual_action(&"jump", false)
			await physics_frame
			hero.controls.set_virtual_action(&"jump", true)
		if hero.is_on_floor() and absf(hero.position.y - upper.position.y) < 3.0 \
				and hero.position.x > upper.position.x - 12.0 and hero.position.x < upper.end.x + 12.0:
			recovered = true
			break
	hero.controls.clear_virtual()
	return recovered


func _stress_anchor(hero: DiegoPlayer, bridge: Node2D, deck: AnimatableBody2D, label: String) -> void:
	bridge.call("reset_bridge")
	await _step(3)
	var target_x := float(bridge.get("span")) * 0.34
	var at: Vector2 = bridge.call("surface_point", target_x)
	if not await _land(hero, at, deck):
		_check(false, label + ": asiento de la prueba de anclaje")
		return
	var warning_observed := false
	var hit_points := hero.health
	for frame in 200:
		var here := deck.to_local(hero.global_position).x
		# Contrapeso con el mando normal, no toca carga, posición ni reloj internos.
		hero.controls.set_virtual_axis(clampf((target_x - here) * 0.070, -0.8, 0.8))
		await physics_frame
		if bool(bridge.get("anchor_broken")):
			break
		var warning: float = bridge.get("warning_progress")
		warning_observed = warning_observed or (warning >= 0.25 and warning <= 0.85)
	hero.controls.clear_virtual()
	_check(warning_observed, label + ": aviso progresivo antes de romper el anclaje")
	var broke := bool(bridge.get("anchor_broken"))
	_check(broke, label + ": el anclaje cede tras carga sostenida")
	if not broke:
		return
	var lower: Rect2 = bridge.get_meta(&"recovery_surface")
	var on_rescue := false
	for frame in 120:
		await physics_frame
		if hero.is_on_floor() and absf(hero.position.y - lower.position.y) < 3.0 \
				and hero.position.x > lower.position.x - 12.0 and hero.position.x < lower.end.x + 12.0:
			on_rescue = true
			break
	_check(on_rescue and hero.health == hit_points, label + ": repisa inferior accesible tras la rotura, " + str(hero.position))
	if not on_rescue:
		return
	var route: Node2D = bridge.get_meta(&"volcan_route")
	var exit: Rect2 = route.get("fixed_decks").back()
	_check(await _exit_recovery(hero, exit) and hero.health == hit_points,
		label + ": desde el apoyo inferior se vuelve a la ruta tras la rotura, " + str(hero.position))


func _supports_visible(route: Node2D, expected: bool) -> bool:
	var decks: Array = route.get("_decks").duplicate()
	for bridge: Node2D in route.get("bridges"):
		decks.append(bridge.get("deck_body"))
	for body: PhysicsBody2D in decks:
		if body.is_visible_in_tree() != expected or (body.collision_layer == 1) != expected:
			return false
	return not decks.is_empty()


func _enemy_weight(hero: DiegoPlayer, bridge: Node2D, route: Node2D) -> void:
	var shelves: Array = route.get("fixed_decks")
	var approach: Rect2 = shelves.front()
	var deck: AnimatableBody2D = bridge.get("deck_body")
	hero.respawn(Vector2(approach.get_center().x, approach.position.y))
	var deck_contact := false
	var tilt := 0.0
	for tick in 140:
		await physics_frame
		var foe := bridge.get("enemy") as CharacterBody2D
		if is_instance_valid(foe) and _contact(foe, deck) and not _contact(hero, deck):
			deck_contact = true
			tilt = maxf(tilt, absf(float(bridge.call("angle_degrees"))))
			if tilt >= 5.0:
				break
	_check(deck_contact and tilt >= 5.0, "8-3: el obsidionte cambia el equilibrio por contacto real (%.1f°), sin peso de Diego" % tilt)


func _loose_shelf(hero: DiegoPlayer, stage: CampaignStage, route: Node2D) -> void:
	var shelf := route.get("loose_deck") as AnimatableBody2D
	if not is_instance_valid(shelf):
		_check(false, "8-2: repisa inestable física")
		return
	var home: Vector2 = route.get("loose_home")
	var started := await _land(hero, home - Vector2(0.0, 9.0), shelf)
	var deepest := 0.0
	var largest_angle := 0.0
	for tick in 46:
		await physics_frame
		deepest = maxf(deepest, shelf.position.y - home.y)
		largest_angle = maxf(largest_angle, absf(shelf.rotation_degrees))
	_check(started and deepest > 12.0 and largest_angle > 2.0,
		"8-2: al pisar la repisa, el sólido baja %.1f px y gira %.1f°" % [deepest, largest_angle])
	stage.respawn_player()
	await _step(3)
	_check(shelf.position.distance_to(home) < 1.0 and absf(shelf.rotation_degrees) < 0.1,
		"8-2: el reintento devuelve la repisa inestable a origen")

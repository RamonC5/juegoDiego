extends "res://tools/tests/test_forest_route.gd"
## La cubierta nueva no encierra a Ramón. El patrullero se pisa físicamente
## y se vuelve a crear al reintentar desde antes de su tramo.

var pad: HeroTouchControls
var left_handed := false


func step(count: int = 1) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://bosque-ramon-tramo-%d" % OS.get_process_id()
	for mirror in [false, true]:
		left_handed = mirror
		for fruit_route in [false, true]:
			var id := "world_01_level_02"
			var scene := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch + ".progress"))
			main = (load(scene) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			pad = main.touch
			main.settings.show_touch = true
			main.settings.classic_touch = true
			main.settings.left_handed = left_handed
			main.settings.full_jump = false
			main.settings.automatic_run = true
			main._apply_settings()
			pad.refresh()
			var watcher := _activate_only_bananeco()
			var label := ("espejo" if mirror else "normal") + (" desde el fruto" if fruit_route else " desde el suelo")
			if check(is_instance_valid(watcher), label + ": Bananeco real en el tronco alto") and await _mount():
				if fruit_route:
					await _fruit(label)
				else:
					await _ground(label, watcher)
			main.queue_free()
			await process_frame
			await step(4)
	for suffix in [".progress", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RAMÓN EN EL TRONCO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _activate_only_bananeco() -> BiomeEnemy:
	var watcher: BiomeEnemy
	for foe in stage.enemies:
		if foe.kind == "bananeco" and absf(foe.position.x - 8040.0) < 70.0:
			watcher = foe as BiomeEnemy
		else:
			foe.collision_layer = 0
			foe.set_physics_process(false)
			foe._contact.monitoring = false
			foe._stomp.collision_layer = 0
	return watcher


func _mount() -> bool:
	var mount := stage.forest_ride_mount
	# Cada caso empieza junto a Ramón con una partida nueva, no se asigna
	# el rider ni se cambia el tamaño de la colisión del personaje.
	hero.respawn(mount.position - Vector2(26.0, 0.0))
	await step(8)
	_action()
	await step(8)
	return check(mount.rider == hero, "Se monta con Acción real antes de preparar el tramo")


func _put_mounted_near(at: Vector2) -> void:
	hero.global_position = at
	hero.velocity = Vector2.ZERO
	hero.health = 3
	hero.invulnerability = 0.0
	hero.controls.clear_virtual()
	hero.reset_physics_interpolation()
	await step(8)


func _tap(at: Vector2, index: int) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = index
		event.pressed = down
		event.position = at
		root.push_input(event, true)


func _jump() -> void:
	_tap(pad.control_rect(&"jump").get_center(), 1)


func _action() -> void:
	_tap(Vector2(335 if left_handed else 945, 420), 2)


func _guide(x: float, divisor := 26.0) -> void:
	var braking := hero.velocity.x * absf(hero.velocity.x) / 2200.0
	hero.controls.set_virtual_axis(clampf((x - hero.position.x - braking) / divisor, -1.0, 1.0))


func _ground(label: String, watcher: BiomeEnemy) -> void:
	var patrol_index := watcher.spawn_index
	var old_id := watcher.get_instance_id()
	var route: Node2D = stage.get_meta(&"forest_rhythm_passage")
	var roof: Node2D = route.get("obstacle")
	await _put_mounted_near(Vector2(7950.0, 600.0))
	_jump()
	var used_double := false
	var crossed_above := false
	for i in 155:
		_guide(8320.0 if crossed_above else 8110.0)
		await step()
		if not used_double and hero.jumps_used == 1 and not hero.is_on_floor() and hero.velocity.y > -120.0 and hero.position.y > 408.0:
			_jump()
			used_double = true
		crossed_above = crossed_above or (hero.is_on_floor() and hero.position.y <= roof.global_position.y + 3.0
			and hero.position.x > roof.global_position.x)
		if hero.position.x >= 8302.0 and hero.is_on_floor():
			break
	hero.controls.clear_virtual()
	check(crossed_above and hero.position.x >= 8302.0 and hero.health == 3 and stage.forest_ride_mount.rider == hero,
		label + ": el doble salto supera el tronco por una plataforma real sin desmontar")
	await step(45)
	if is_instance_valid(watcher) and watcher.active:
		# Si en esta variante se esquivó al enemigo, iniciar un descenso
		# dirigido para reproducir también la derrota; no se llama a _defeat.
		await _put_mounted_near(watcher.global_position - Vector2(0, 151.0))
		for tick in 78:
			if not is_instance_valid(watcher) or not watcher.active:
				break
			_guide(watcher.global_position.x)
			await step()
		hero.controls.clear_virtual()
		await step(50)
	if not check(stage.defeated_enemies > 0 and not is_instance_valid(watcher),
			label + ": el pisotón real libera a Bananeco mientras se sigue en el tramo"):
		return
	# El motor conserva la ranura del actor entre su derrota y la reposición.
	# Permanecer cerca unos pasos debe ser silencioso; CI además veta errores de script.
	await step(20)
	hero._die()
	main._resume()
	await step(9)
	var returned: ForestEnemy = stage.enemies[patrol_index]
	check(is_instance_valid(returned) and returned.get_instance_id() != old_id and returned.kind == "bananeco",
		label + ": reintentar desde antes vuelve a crear la plaza original")
	if not is_instance_valid(returned):
		return
	var choice: Node2D = stage.get_meta(&"ramon_canopy_choice")
	var deck: ForestCanopyBranch = choice.get("wait_deck")
	hero.respawn(deck.global_position + Vector2(80.0, -31.0))
	await step(37)
	check(rides_floor(deck) and choice.get("_patrol") == returned and returned._inside_sanctuary(hero.global_position),
		label + ": el refugio sigue dando apoyo y detecta a la patrulla repuesta")


func _fruit(label: String) -> void:
	var fruit: Node2D = stage.get_meta(&"ramon_high_fruit")
	var branch: RootBridge = stage.get_meta(&"ramon_fruit_branch")
	var choice: Node2D = stage.get_meta(&"ramon_canopy_choice")
	var launch: ForestSpringBranch = stage.get_node("ForestSpringRoute").branches[0]
	await _put_mounted_near(launch.global_position + Vector2(30, -38))
	await step(12)
	_jump()
	await step(4)
	hero.controls.set_virtual_axis(1)
	_action()
	await step(24)
	if not check(not fruit.get("active") and branch.state != RootBridge.State.CLOSED,
			label + ": la lengua suelta la rama real"):
		return
	_jump()
	var waited := false
	var rode_branch := false
	var deck: ForestCanopyBranch = choice.get("wait_deck")
	for tick in 255:
		rode_branch = rode_branch or rides_floor(branch)
		var x := deck.global_position.x + deck.dimensions.x * 0.50 if rode_branch else branch.global_position.x + 15.0
		_guide(x, 30)
		await step()
		if rides_floor(deck):
			waited = true
			break
	hero.controls.clear_virtual()
	if not check(rode_branch and waited, label + ": aterriza en la rama y espera en el refugio físico"):
		return
	await step(65)
	if not await _hop_to(Vector2(7823, 319), false):
		check(false, label + ": desde el refugio alcanza el apoyo anterior a la copa")
		return
	var upper := await _hop_to(Vector2(8240, 345), true)
	if upper:
		hero.controls.set_virtual_axis(1.0)
		for tick in 106:
			await step()
			if hero.position.x >= 8370.0 and hero.is_on_floor():
				break
	hero.controls.clear_virtual()
	check(upper and hero.position.x >= 8370.0 and hero.health == 3 and stage.forest_ride_mount.rider == hero,
		label + ": alcanza la copa y sale por arriba sin perder a Ramón ni recibir daño")


func _hop_to(at: Vector2, double_jump: bool) -> bool:
	_jump()
	var second := false
	for tick in 144:
		_guide(at.x)
		await step()
		if double_jump and not second and hero.jumps_used == 1 and not hero.is_on_floor() and hero.velocity.y > -92.0:
			_jump()
			second = true
		if tick > 7 and hero.is_on_floor() and absf(hero.position.y - at.y) < 4.0 and absf(hero.position.x - at.x) < 55.0:
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	return false

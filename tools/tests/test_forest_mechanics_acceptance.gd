extends "res://tools/tests/test_forest_mount_targets.gd"
## Escenarios acotados del Bosque real. Solo se coloca a Diego en el punto
## de preparación; los contactos, saltos y rearmes se hacen jugando.

const CANOPY := preload("res://game/features/levels/biomes/forest_canopy_crossing.gd")


func _step(count: int) -> void:
	for tick in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var profile := LevelProgress.new(scratch)
	for number in range(1, 4):
		var id := "world_01_level_%02d" % number
		var path := ForestAdventureCatalog.scene_for(id, profile)
		if not _check(ResourceLoader.exists(path, "PackedScene"), "1-%d se carga desde el selector real" % number):
			continue
		main = load(path).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		pad = main.touch
		main.settings.show_touch = true
		main.settings.classic_touch = false
		main.settings.left_handed = false
		main.settings.full_jump = true
		main._apply_settings()
		pad.refresh()
		for enemy: ForestEnemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false
		await _step(8)
		if number == 1:
			await _spring_lesson()
		elif number == 2:
			await _fruit_choice()
		else:
			await _canopy_choice()
		main.queue_free()
		paused = false
		await process_frame
		await _step(3)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("MECÁNICAS DE BOSQUE: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _on_floor_with(body: Node2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == body and hit.get_normal().dot(Vector2.UP) > 0.62:
			return true
	return false


func _spring_lesson() -> void:
	var route := stage.get_node("ForestSpringRoute")
	var spring := route.branches[0] as ForestSpringBranch
	var crown := stage.get_meta(&"forest_recovery_lesson_crown", null) as Node2D
	if not _check(spring.teaches_recovery and is_instance_valid(crown), "1-1: rama de ensayo y copa son parte de la escena"):
		return
	var boost_count := [0]
	hero.jumped.connect(func(): boost_count[0] += int(hero.velocity.y < -950.0))
	for trial in 4:
		spring.reset_motion()
		hero.respawn(spring.rest_position + Vector2(18, -38))
		hero.controls.full_jump = true
		boost_count[0] = 0
		for tick in 46:
			await _step(1)
			if spring.carries(hero):
				break
		if not _check(spring.carries(hero), "1-1 intento %d: carga real arquea la rama" % (trial + 1)):
			return
		var timed := trial in [1, 3]
		var lag := 1 if trial == 0 else (41 if trial == 2 else 13)
		await _step(lag)
		var dip := float(spring.get("_dip"))
		_check(spring.recovery_open() == timed and dip > 0.0, "1-1: el intervalo se distingue antes, durante y después (%d, %.1f px)" % [trial, dip])
		if trial == 1:
			var loaded_at: Vector2 = spring.position
			paused = true
			await _step(16)
			_check(spring.recovery_open() and spring.position.is_equal_approx(loaded_at), "1-1: la pausa congela la recuperación")
			paused = false
		hero.controls.request_tap_jump()
		var high := false
		var low := false
		for tick in 145:
			await _step(1)
			if _on_floor_with(crown):
				high = true
				break
			if tick > 5 and hero.is_on_floor():
				low = true
				break
		_check(high and boost_count[0] == 1 if timed else low and not high and boost_count[0] == 0,
			"1-1 %s lleva a %s, %d impulso(s) especial(es)" %
			["durante recuperación" if timed else "fuera de ventana", "copa" if high else "ruta baja", boost_count[0]])
		_check(hero.jumps_used <= 1 and not hero.dead and stage.collected_keys.is_empty(),
			"1-1: un toque no duplica el impulso ni salta llaves")
	_check(boost_count[0] == 1, "1-1: un intento repetido recupera su ventana sin reiniciar nivel")
	# Un segundo toque inmediato sigue siendo el doble salto normal:
	# el impulso de la rama solo pertenece a la primera salida apoyada.
	spring.reset_motion()
	hero.respawn(spring.rest_position + Vector2(18, -38))
	boost_count[0] = 0
	for tick in 60:
		await _step(1)
		if spring.carries(hero) and spring.recovery_open():
			break
	hero.controls.request_tap_jump()
	await _step(2)
	hero.controls.request_tap_jump()
	await _step(3)
	_check(boost_count[0] == 1 and hero.jumps_used == 2 and hero.velocity.y > -900.0,
		"1-1: pulsar dos veces solo obtiene un impulso de rama y el doble normal")


func _fruit_choice() -> void:
	mount = stage.forest_ride_mount
	var fruit := stage.get_meta(&"ramon_high_fruit", null) as Node2D
	var branch := stage.get_meta(&"ramon_fruit_branch", null) as RootBridge
	var choice := stage.get_meta(&"ramon_canopy_choice", null) as Node2D
	if not _check(is_instance_valid(mount) and is_instance_valid(fruit) and is_instance_valid(branch)
			and is_instance_valid(choice), "1-2: montura, fruta, rama y tronco están en la escena real"):
		return
	_button(0, &"right", true)
	await _step(27)
	_button(0, &"right", false)
	await _step(10)
	await _tap(&"action")
	if not _check(mount.rider == hero, "1-2: se monta con el toque de Acción normal"):
		return
	main.settings.classic_touch = true
	main.settings.left_handed = true
	main._apply_settings()
	pad.refresh()
	var start := fruit.global_position
	hero.global_position = Vector2(start.x - 117.0, 599.0)
	hero.facing = 1.0
	hero.velocity = Vector2.ZERO
	await _step(8)
	await _classic_action()
	_check(fruit.active and branch._shape.disabled, "1-2: fallar la lengua desde el suelo mantiene la rama cerrada")
	var launch := stage.get_node("ForestSpringRoute").branches[0] as ForestSpringBranch
	var life_before := hero.health
	await _jump_and_pluck(launch)
	_check(not fruit.active and mount.rider == hero, "1-2: lengua del salto real quita la fruta sin desmontar")
	for tick in 160:
		await _step(1)
		if fruit.active and branch.state == RootBridge.State.CLOSED:
			break
	_check(fruit.active and branch._shape.disabled and hero.is_on_floor() and hero.position.y > 490.0
		and hero.health == life_before and not hero.dead and mount.rider == hero,
		"1-2: un salto perdido vuelve al suelo y rearma la rama sin morir")
	await _jump_and_pluck(launch, true)
	_check(not fruit.active and branch.state != RootBridge.State.CLOSED, "1-2: el mismo salto se puede reintentar sin recargar")
	var deck := choice.get("wait_deck") as ForestCanopyBranch
	var goal_x := deck.global_position.x + deck.dimensions.x * 0.50
	var riding_branch := false
	var waiting := false
	# Un segundo toque en el ápice da margen al despliegue físico.
	hero.controls.request_tap_jump()
	for tick in 255:
		riding_branch = riding_branch or _on_floor_with(branch)
		var destination := goal_x if riding_branch else branch.global_position.x + 15.0
		var stopping := 0.0 if riding_branch else hero.velocity.x * absf(hero.velocity.x) / 2200.0
		var diff := destination - hero.global_position.x - stopping
		hero.controls.set_virtual_axis(clampf(diff / 30.0, -1.0, 1.0))
		await _step(1)
		if _on_floor_with(deck):
			waiting = true
			break
	hero.controls.clear_virtual()
	_check(riding_branch and waiting, "1-2: se pisan rama abierta y tronco por sus colisiones reales (%s)" % hero.position)
	if waiting:
		await _step(78)
		var patrol := choice.get("_patrol") as ForestEnemy
		_check(_on_floor_with(deck) and branch.state == RootBridge.State.OPEN and not fruit.active and mount.rider == hero,
			"1-2: el tronco permite esperar sin que se rearme el salto")
		_check(is_instance_valid(patrol) and patrol._inside_sanctuary(hero.global_position),
			"1-2: el refugio protege del patrullero existente")
		hero.controls.request_tap_jump()
		hero.controls.set_virtual_axis(1.0)
		for tick in 125:
			await _step(1)
			if bool(choice.get("_finished")):
				break
		hero.controls.clear_virtual()
		_check(bool(choice.get("_finished")) and mount.rider == hero and not fruit.active,
			"1-2: salir del tronco enlaza el atajo con Ramón, sin reiniciar fruta ni desmontar")
	_check(hero.health == life_before and stage.collected_keys.is_empty(), "1-2: la rama no causa daño ni sustituye las llaves")


func _jump_and_pluck(launch: ForestSpringBranch, advance := false) -> void:
	hero.global_position = launch.rest_position + Vector2(30, -38)
	hero.facing = 1.0
	hero.velocity = Vector2.ZERO
	await _step(20)
	_check(launch.carries(hero), "1-2: la rama cercana sostiene a Ramón antes del salto")
	var at := pad.control_rect(&"jump").get_center()
	_touch(1, at, true)
	await _step(4)
	_touch(1, at, false)
	if advance:
		hero.controls.automatic_run = true
		hero.controls.set_virtual_axis(1.0)
	# Dejar que la lengua haga su recorrido, conservando el arco del salto.
	var action := Vector2(335, 420)
	_touch(1, action, true)
	_touch(1, action, false)
	await _step(24)


func _canopy_choice() -> void:
	var crossing := stage.get_meta(&"forest_canopy_crossing", null) as Node2D
	_check(is_instance_valid(crossing), "1-3: cruce entre la rama, la liana y el dosel de la escena real")
	if not is_instance_valid(crossing):
		return
	var x := crossing.position.x
	var vine: ForestSwingingVine = crossing.vine
	var branch: ForestSpringBranch = stage.get_node("ForestSpringRoute").branches[1]
	hero.respawn(Vector2(x - 180.0, 600.0))
	hero.controls.full_jump = true
	var lower_hint := [false]
	stage.hint_requested.connect(func(text: String):
		if text.begins_with("La rama baja lleva"):
			lower_hint[0] = true)
	await _step(6)
	hero.controls.set_virtual_axis(1.0)
	for tick in 100:
		await _step(1)
		if hero.position.x >= x + 87.0:
			break
	hero.controls.set_virtual_axis(0.0)
	await _step(8)
	_check(lower_hint[0] and hero.is_on_floor(),
		"1-3: la bifurcación se anuncia con la cámara normal desde el sendero, sin atascarlo")
	await _guided_jump(Vector2(x + 106.0, 518.0))
	await _guided_jump(branch.rest_position)
	_check(_on_floor_with(branch), "1-3: dos saltos llevan a la rama del cruce por contacto real")
	# Cámara de juego real, no el encuadre forzado de una captura. El ahuecado
	# descolgaba la sombra al fondo pantalla; este apoyo es donde se decide.
	var seen := false
	for tick in 250:
		await _step(1)
		if crossing.state != CANOPY.State.WARNING:
			continue
		var t: float = crossing.elapsed / CANOPY.WARNING_TIME
		var point: Vector2 = crossing.warning_contact_points(t)[0]
		var screen_point: Vector2 = crossing.get_global_transform_with_canvas() * point
		var viewport := Rect2(Vector2.ZERO, Vector2(1280, 720)).grow(-32.0)
		var below := crossing.to_local(branch.global_position).y
		var net_offscreen: bool = not crossing._visible(Vector2(650, crossing.net_y(650)))
		if viewport.has_point(screen_point) and absf(point.y - below - 13.0) < 0.1 and net_offscreen:
			seen = true
			break
	_check(seen, "1-3: la sombra cae en la rama visible al llegar desde abajo, incluso con la red fuera de cámara")
	if seen:
		var frame_time: float = crossing.elapsed
		var perch: Vector2 = crossing._bird.position
		paused = true
		await _step(12)
		_check(crossing.elapsed == frame_time and crossing._bird.position == perch,
			"1-3: pausar congela el aviso y la pose del ave")
		paused = false

	await _grip(vine, false)
	_check(hero.attached_vine == vine, "1-3: llega al agarre real desde la rama usando Arriba")
	hero.controls.set_virtual_action(&"climb_up", false)
	hero.controls.set_virtual_axis(1.0)
	await _step(12)
	hero.controls.request_tap_jump()
	var caught := false
	for i in 115:
		var dx := x + 654.0 - hero.position.x
		hero.controls.set_virtual_axis(signf(dx) if absf(dx) >= 26.0 else 0.0)
		await _step(1)
		if _on_floor_with(crossing.net):
			caught = true
			break
	_check(caught and not hero.dead, "1-3: soltar demasiado pronto cae sobre la red física sin perder vida")
	if caught:
		hero.controls.set_virtual_axis(-1.0)
		for tick in 165:
			await _step(1)
			if hero.is_on_floor() and hero.position.y > 590.0 and hero.position.x < x + 386.0:
				break
		_check(hero.is_on_floor() and hero.position.y > 590.0 and hero.position.x < x + 386.0,
			"1-3: se baja de la red al pie del árbol")
	hero.controls.clear_virtual()
	hero.invulnerability = 10.0
	# Segunda aproximación desde abajo, sin rearme de la etapa ni teletransporte.
	if not branch.carries(hero):
		for next in [Vector2(x + 106.0, 518.0), branch.rest_position]:
			await _guided_jump(next)
	_check(branch.carries(hero), "1-3: se puede repetir la subida desde abajo sin reiniciar")
	await _grip(vine, true)
	_check(hero.attached_vine == vine and hero.vine_climb_distance >= 86.0,
		"1-3: trepa la liana hacia la copa")
	hero.controls.set_virtual_axis(1.0)
	hero.controls.set_virtual_action(&"climb_up", false)
	hero.controls.request_tap_jump()
	for tick in 100:
		var diff := x + 650.0 - hero.position.x
		hero.controls.set_virtual_axis(signf(diff) if absf(diff) >= 18.0 else 0.0)
		await _step(1)
		if tick == 17 and hero.position.y > 180.0:
			hero.controls.request_tap_jump()
		if tick > 14 and hero.is_on_floor():
			break
	_check(hero.is_on_floor() and absf(hero.position.y - 193.0) < 3.0 and stage.collected_keys.is_empty(),
		"1-3: la copa se alcanza tras trepar y soltar sin sustituir llaves (%s)" % hero.position)
	hero.controls.clear_virtual()
	await _bird_warning(crossing)


func _guided_jump(at: Vector2) -> void:
	hero.controls.request_tap_jump()
	for i in 95:
		var dx := at.x - hero.position.x
		hero.controls.set_virtual_axis(signf(dx) if absf(dx) > 20.0 else 0.0)
		await _step(1)
		if i > 8 and hero.is_on_floor() and absf(hero.position.y - at.y) < 17.0:
			break
	hero.controls.set_virtual_axis(0.0)


func _grip(vine: ForestSwingingVine, climb: bool) -> void:
	hero.controls.set_virtual_action(&"climb_up", true)
	hero.controls.request_tap_jump()
	for i in 150:
		var dx := vine.grip_global_position().x - hero.position.x
		hero.controls.set_virtual_axis(signf(dx) if absf(dx) >= 13.0 else 0.0)
		await _step(1)
		if hero.attached_vine == vine and (not climb or hero.vine_climb_distance >= 86.0):
			return


func _bird_warning(crossing: Node2D) -> void:
	var start := crossing.global_position
	hero.respawn(start + Vector2(351, 353))
	hero.invulnerability = 0.0
	stage.biome_respawned.emit(hero.position)
	var life := hero.health
	var warning_ticks := 0
	var saw_flight := false
	for tick in 220:
		await _step(1)
		if crossing.state == CANOPY.State.WARNING:
			warning_ticks += 1
		if crossing.state == CANOPY.State.CROSS:
			saw_flight = true
			break
	_check(saw_flight and warning_ticks >= 45 and hero.health == life,
		"1-3: el aviso dura %.2f s antes del cruce, sin daño en el apoyo" % (warning_ticks / 60.0))
	var camera := Camera2D.new()
	camera.position = start + Vector2(-1900, 0)
	main._camera.enabled = false
	root.add_child(camera)
	await _step(3)
	# Solapamiento controlado de la misma trayectoria de impacto para
	# aislar el requisito de encuadre del comportamiento de la IA.
	var hit: Vector2 = crossing.bird_at(0.50)
	hero.global_position = crossing.to_global(hit) + Vector2(0, 52)
	crossing._strike(hero, crossing.to_local(hero.global_position), crossing.bird_at(0.49), hit)
	_check(not crossing._visible(hit) and hero.health == life, "1-3: un solapamiento fuera de cámara no causa daño")
	camera.queue_free()
	main._camera.enabled = true
	stage.biome_respawned.emit(start + Vector2(106, 600))
	_check(crossing.state == CANOPY.State.WAIT and crossing._respawn_grace >= 0.99,
		"1-3: el farol deja el cruce en reposo y concede margen de reaparición")

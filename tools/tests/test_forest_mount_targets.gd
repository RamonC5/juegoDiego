extends "res://tools/tests/test_forest_ride_mount.gd"
## Dos dianas de un portón y una de un puente reales, con los mandos de juego.
## Se acerca al actor a las estaciones para que la prueba sea breve.

var _hits: Array[StringName] = []


func _step(count: int) -> void:
	# Los blancos son físicos: en 30 FPS un frame dibujado puede contener
	# dos ticks. El instante de la lengua usa los ticks reales de ambos.
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch)
	progress.record_completion("world_01_level_01", {})
	var menu: ForestAdventureMenu = (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await _step(5)
	var at := menu.level_buttons[1].get_global_rect().get_center()
	_touch(1, at, true)
	await _step(1)
	_touch(1, at, false)
	await _step(14)
	if current_scene.scene_file_path != "res://game/boot/forest_level_02.tscn":
		_check(false, "El toque abre Bosque 1-2")
		quit(1)
		return
	main = current_scene
	stage = main.stage
	hero = main.player
	pad = main.touch
	mount = stage.forest_ride_mount
	main.settings.show_touch = true
	main.settings.classic_touch = false
	main.settings.left_handed = false
	main._apply_settings()
	pad.refresh()
	# Las estaciones son las originales. Solo aislamos fauna para que no
	# intercepte la prueba y acercamos a Diego a tres puntos de la ruta.
	for enemy: ForestEnemy in stage.enemies:
		enemy.active = false
		enemy.set_physics_process(false)
		enemy._contact.monitoring = false
	_button(0, &"right", true)
	await _step(27)
	_button(0, &"right", false)
	await _step(10)
	await _tap(&"action")
	_check(mount.rider == hero, "Se monta en Ramón con el toque de Acción")
	var both: ForestRootGate
	for gate: ForestRootGate in stage.root_gates:
		if gate.definition.gate_id == &"copas_porton_02":
			both = gate
	var a := _target(&"copas02a")
	var b := _target(&"copas02b")
	var bridge := _target(&"copas_puente_01")
	if not is_instance_valid(both) or not is_instance_valid(a) or not is_instance_valid(b) or not is_instance_valid(bridge):
		_check(false, "Las estaciones están presentes en la aventura real")
		await _finish_target_test()
		return
	_check(a.active and b.active and not both.is_open, "Dos dianas originales bloquean el portón")
	a.activated.connect(func(id: StringName): _hits.append(id))
	b.activated.connect(func(id: StringName): _hits.append(id))
	bridge.activated.connect(func(id: StringName): _hits.append(id))
	var feeder: Node2D = mount.get_node("AlimentacionMontura")
	var keys_before := stage.collected_keys.size()
	await _near_target(a, 195.0, -1.0)
	await _try_tongue()
	_check(a.active and _hits.is_empty(), "No toca una diana detrás de Ramón")
	await _near_target(a, 324.0)
	await _try_tongue()
	_check(a.active and _hits.is_empty(), "No toca una diana fuera del alcance físico")
	await _near_target(a, 138.0)
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 176)
	collider.shape = shape
	wall.position = hero.position + Vector2(70.0, -86.0)
	wall.add_child(collider)
	stage.add_child(wall)
	await _step(3)
	await _try_tongue()
	_check(a.active and _hits.is_empty(), "La lengua no atraviesa un muro para romper la diana")
	wall.queue_free()
	await _step(3)
	await _tap(&"action")
	_check(a.active and not both.is_open, "Solo extender la lengua todavía no activa el portón")
	await _step(33)
	_check(not a.active and b.active and both.activated.size() == 1 and not both.is_open,
		"La primera diana se rompe y el portón aún necesita la segunda")
	_check(a._impact_direction.x > 0.1 and is_equal_approx(a._impact_power, 0.42),
		"La lengua transmite un impacto en su punto de contacto, no desde el centro")
	await _try_tongue()
	_check(_hits == [&"copas02a"], "Una diana rota no se activa de nuevo")
	await _near_target(b, 132.0)
	await _try_tongue()
	_check(not b.active and both.is_open, "La segunda diana suelta el último amarre del portón")
	var gate_shape := both._shape.shape as RectangleShape2D
	var gate_bottom := both._shape.position.y + gate_shape.size.y * 0.5
	_check(both._shape.disabled or (gate_bottom < -150.0 and is_equal_approx(gate_bottom, both._roots.position.y)),
		"Ya hay hueco físico visible suficiente para el jinete; la raíz no desaparece de golpe")
	await _near_target(bridge, 135.0)
	await _try_tongue()
	_check(not bridge.active and stage.activated_mechanisms.has(&"copas_puente_01"),
		"La lengua activa también el puente real de raíces")
	var opened: RootBridge
	for each: RootBridge in stage.bridges:
		if each.definition.mechanism_id == &"copas_puente_01":
			opened = each
	await _step(80)
	_check(is_instance_valid(opened) and opened.state == RootBridge.State.OPEN and not opened._shape.disabled,
		"El puente despliega su apoyo físico normal")
	# El tramo anterior de la fruta ya no tiene su doble diana; la
	# repisa de Brotes del amanecer conserva un ensayo elevado equivalente.
	var high := _target(&"copas04a")
	if not _check(is_instance_valid(high), "La siguiente diana elevada sigue existiendo"):
		await _finish_target_test()
		return
	main.settings.classic_touch = true
	main.settings.left_handed = true
	pad.refresh()
	hero.global_position = Vector2(high.global_position.x - 132.0, 599.0)
	hero.facing = 1.0
	await _step(6)
	await _classic_action()
	_check(high.active, "Desde el suelo no llega hasta la diana lejana de la repisa")
	await _near_target(high, 132.0)
	_check(hero.is_on_floor() and hero.global_position.y < 490.0, "La prueba alcanza un apoyo real de la repisa")
	await _classic_action()
	_check(not high.active, "La diana elevada se rompe con el toque clásico desde su repisa")
	_check(mount.rider == hero and feeder.eaten_count == 0 and stage.collected_keys.size() == keys_before,
		"Diego no baja, y las dianas no cuentan como comida ni dan llaves")
	var shortcut := _target(&"ramon_canopy_shortcut")
	var canopy_bridge := stage.get_meta(&"ramon_shortcut", null) as RootBridge
	if _check(is_instance_valid(shortcut) and is_instance_valid(canopy_bridge)
		and canopy_bridge._shape.disabled, "El atajo de la copa permanece físicamente cerrado"):
		await _near_target(shortcut, 128.0)
		await _classic_action()
		await _step(40)
		_check(not shortcut.active and canopy_bridge.state == RootBridge.State.OPEN
			and not canopy_bridge._shape.disabled and mount.rider == hero,
			"La lengua suelta la nueva pasarela de la copa sin desmontar")
		hero.global_position = canopy_bridge.global_position + Vector2(67.0, -52.0)
		hero.velocity = Vector2.ZERO
		await _step(29)
		_check(hero.is_on_floor() and absf(hero.position.y - canopy_bridge.position.y) < 4.0,
			"Diego aterriza en las raíces que liberó Ramón")
	await _verify_high_fruit(feeder)
	await _finish_target_test()


func _verify_high_fruit(feeder: Node2D) -> void:
	var fruit: Node2D = stage.get_meta(&"ramon_high_fruit", null)
	var branch := stage.get_meta(&"ramon_fruit_branch", null) as RootBridge
	if not _check(is_instance_valid(fruit) and is_instance_valid(branch)
			and fruit.active and branch._shape.disabled, "Fruto alto y rama plegada existen en Bosque 1-2"):
		return
	var before: Vector2 = fruit.global_position
	hero.global_position = Vector2(before.x - 117.0, 599.0)
	hero.facing = 1.0
	hero.velocity = Vector2.ZERO
	await _step(8)
	await _classic_action()
	_check(fruit.active and branch._shape.disabled, "El fruto no se recoge desde el suelo")
	var approach := stage.get_node("ForestSpringRoute").branches[0] as ForestSpringBranch
	hero.global_position = approach.rest_position + Vector2(30.0, -38.0)
	hero.facing = 1.0
	hero.velocity = Vector2.ZERO
	await _step(20)
	_check(approach.carries(hero) and mount.rider == hero, "Ramón aterriza en la rama que le acerca al fruto")
	var jump: Vector2 = pad.control_rect(&"jump").get_center()
	_touch(1, jump, true)
	await _step(4)
	_touch(1, jump, false)
	await _classic_action()
	_check(not fruit.active and mount.rider == hero and feeder.eaten_count == 0,
		"El toque clásico en el aire tira del fruto sin desmontar ni engordar")
	await _step(14)
	_check(branch.state == RootBridge.State.OPEN and not branch._shape.disabled,
		"La rama del fruto pasa de plegada a apoyo físico independiente")
	if branch.state == RootBridge.State.OPEN:
		for enemy: ForestEnemy in stage.enemies:
			enemy.collision_layer = 0
		hero.release_vine_on_failure()
		hero.global_position = branch.global_position + Vector2(157.0, -31.0)
		hero.velocity = Vector2.ZERO
		await _step(52)
		var on_rama := false
		for i in hero.get_slide_collision_count():
			on_rama = on_rama or hero.get_slide_collision(i).get_collider() == branch
		_check(on_rama and hero.is_on_floor() and absf(hero.position.y - branch.position.y) < 4.0,
			"Diego puede aterrizar sobre la rama del fruto con Ramón (%s; rama %s)" % [hero.position, branch.position])
		if on_rama:
			await _direct_crown(branch)
			# Volver al mismo punto de partida del segundo ensayo para
			# probar ambas decisiones contra la misma rama abierta.
			hero.global_position = branch.global_position + Vector2(157.0, -31.0)
			hero.velocity = Vector2.ZERO
			await _step(34)
			await _tree_choice(fruit, branch)
	stage.biome_respawned.emit(fruit.position - Vector2(320, 0))
	await _step(4)
	_check(fruit.active and branch._shape.disabled, "Un guardado anterior rearma fruto y rama")


func _direct_crown(branch: RootBridge) -> void:
	hero.controls.set_virtual_axis(1)
	for i in 25:
		await physics_frame
		if hero.position.x > branch.position.x + 201.0:
			break
	# La punta derecha aleja el impulso del nudo de la liana que queda atrás.
	var jump := pad.control_rect(&"jump").get_center()
	_touch(1, jump, true)
	await _step(5)
	_touch(1, jump, false)
	var crest := false
	var airborne := false
	for i in 100:
		if hero.position.x > branch.position.x + 305.0:
			hero.controls.set_virtual_axis(0)
		await physics_frame
		airborne = airborne or not hero.is_on_floor()
		if airborne and hero.is_on_floor():
			crest = absf(hero.position.y - 319.0) < 4.0
			break
	hero.controls.clear_virtual()
	hero.release_vine_on_failure()
	_check(crest and mount.rider == hero and branch.state == RootBridge.State.OPEN,
		"El salto directo desde la rama alcanza la copa física sin esperar (%s)" % hero.position)


func _tree_choice(fruit: Node2D, branch: RootBridge) -> void:
	var choice: Node2D = stage.get_meta(&"ramon_canopy_choice", null)
	if not _check(is_instance_valid(choice), "La rama lleva a un refugio y una salida arriba"):
		return
	var trunk: ForestCanopyBranch = choice.wait_deck
	# Desde la rama, caminar al tronco y dejar pasar más de un ciclo
	# de ataque sin cerrar el mecanismo ni perder la montura.
	hero.controls.set_virtual_axis(0.65)
	for i in 75:
		await physics_frame
		if hero.position.x >= trunk.global_position.x + 42:
			break
	hero.controls.set_virtual_axis(0)
	await _step(125)
	var sheltered := false
	for i in hero.get_slide_collision_count():
		sheltered = sheltered or hero.get_slide_collision(i).get_collider() == trunk
	_check(sheltered and branch.state == RootBridge.State.OPEN and mount.rider == hero,
		"El tronco soporta a Ramón mientras espera sin cerrar la rama (%s)" % hero.position)
	_check(is_instance_valid(choice._patrol) and choice._patrol._inside_sanctuary(hero.global_position)
		and not choice._patrol._inside_sanctuary(choice._patrol.global_position),
		"El reposo protege solo el tronco, fuera de la patrulla real")
	# Se deja caer a la repisa baja utilizando el mismo mando. La fruta
	# se regenera en esta partida, no por una emisión artificial de farol.
	var old_keys := stage.collected_keys.duplicate()
	hero.controls.set_virtual_axis(1)
	for i in 95:
		await physics_frame
		if hero.position.y >= 500:
			break
	hero.controls.clear_virtual()
	await _step(40)
	_check(fruit.active and branch.state == RootBridge.State.CLOSED and branch._shape.disabled
		and mount.rider == hero and old_keys == stage.collected_keys,
		"Caer al itinerario inferior rearma sin muerte ni nuevas llaves (%s)" % hero.position)


func _target(id: StringName) -> ForestThrowTarget:
	for item: ForestThrowTarget in stage.throw_targets:
		if item.definition.mechanism_id == id:
			return item
	return null


func _near_target(target: ForestThrowTarget, gap: float, toward := 1.0) -> void:
	hero.global_position = Vector2(target.global_position.x - gap, target.global_position.y + 69.0)
	hero.velocity = Vector2.ZERO
	hero.facing = toward
	await _step(5)


func _try_tongue() -> void:
	await _tap(&"action")
	await _step(31)


func _classic_action() -> void:
	var action := Vector2(335, 420)
	_touch(1, action, true)
	_touch(1, action, false)
	await _step(34)


func _finish_target_test() -> void:
	await CLEANUP.flush(self)
	main.queue_free()
	await _step(3)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("DIANAS CON RAMÓN: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))

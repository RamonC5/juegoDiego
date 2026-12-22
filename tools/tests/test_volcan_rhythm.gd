extends "res://tools/tests/test_world_08.gd"
## Sondas desde una de las orillas, con física y mandos reales. Complementan
## el recorrido completo; nunca trasladan a Diego para dar por cruzada la sala.

var _output_dir := ""
var _reduced := false


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	_reduced = "--reducido" in args
	for arg in args:
		if not arg.begins_with("--"):
			_output_dir = arg
			break
	if not _output_dir.is_empty():
		if DisplayServer.get_name() == "headless":
			push_error("Las capturas necesitan Compatibility con pantalla.")
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output_dir))
	seed(4526)
	var book := CollectionProgress.new("user://volcan-ritmo-%d" % OS.get_process_id())
	book.collected["world_01_level_01/leaf/310/551"] = {"level": "world_01_level_01", "kind": "leaf"}
	for i in ADVENTURES.size():
		main = ADVENTURES[i].instantiate()
		main.collection_progress = book
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.invulnerability = 0.0
		hero.health = 2
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		main.settings.menu_reduced_motion = _reduced
		main.settings.show_touch = true
		main._apply_settings()
		main.touch.refresh()
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		if not _output_dir.is_empty():
			var story := stage.get_node_or_null("TutiStoryTrail")
			if is_instance_valid(story):
				story.set_physics_process(false)
				story._banner.panel.hide()
		var crossings: Array = stage.get_meta(&"obsidian_pressure_crossings", [])
		var alternatives := crossings.filter(func(c: Node2D): return c.has_method("quiet_lava_vent") and bool(c.call("quiet_lava_vent")))
		if check(alternatives.size() == 1 and crossings.size() == [4, 6, 7][i], "8-%d: sustitución, no otro peaje" % (i + 1)):
			var crossing := alternatives.front() as ObsidianVolcano
			var pool: Dictionary = stage.volcano_lava.pools.filter(func(p): return p.cross == crossing).front()
			check(not stage.volcano_lava.vents_open(pool) and stage.volcano_lava.surface(pool) > 700.0,
				"8-%d: refugio sin géiser encima; la caída conserva el cauce y el daño" % (i + 1))
			check(crossing.valve_position(1) == Vector2.INF and crossing.valve_position(2, true) == Vector2.INF,
				"8-%d: ni rueda oculta ni palanca obligatoria en el tramo sustituido" % (i + 1))
			hero.respawn(Vector2(crossing.left_bank - 48.0, 600.0), 2)
			await step(9)
			await _shoot("8-%d-entrada" % (i + 1))
			match i:
				0:
					await _check_rescue(crossing)
				1:
					await _check_vapor(crossing)
					await _check_4_handles(crossings)
				2:
					await _check_arch(crossing)
					await _check_double_exhalation(crossings)
		main.queue_free()
		paused = false
		await step(5)
	print("RITMO VOLCÁN: %d comprobaciones, %d fallos." % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(int(failures > 0))


func _check_rescue(crossing: ObsidianVolcano) -> void:
	var left := crossing.left_bank
	var right := crossing.right_bank
	var low: Array[Rect2] = crossing.call("supports_for", 1)
	var high: Array[Rect2] = crossing.call("supports_for", 2)
	var landed := await _move_to(left + 325.0)
	check(landed and hero.is_on_floor() and absf(hero.position.y - low[1].position.y) < 3.0
		and hero.health == 2, "8-1: entrar andando toma el apoyo bajo, no exige calcular un salto")
	await _shoot("8-1-descenso")
	var moved := await _move_to(low[2].end.x - 26.0)
	check(moved and await _jump_landing(Vector2(right + 58.0, 600.0)),
		"8-1: salto desde la cota baja al suelo de salida")
	# Volver por arriba con saltos en la dirección contraria; ninguna roca
	# aparece/desaparece al llegar a la otra orilla.
	check(await _move_to(right + 28.0)
		and await _jump_landing(Vector2(high[1].end.x - 50.0, high[1].position.y))
		and await _move_to(high[1].position.x + 29.0)
		and await _jump_landing(Vector2(high[0].end.x - 51.0, high[0].position.y)),
		"8-1: vuelta real por los dos labios altos")
	await _shoot("8-1-vuelta-alta")
	check(await _move_to(high[0].position.x + 30.0)
		and await _jump_landing(Vector2(left - 48.0, 600.0)) and hero.health == 2,
		"8-1: se vuelve al banco anterior sin daño")


func _check_vapor(crossing: ObsidianVolcano) -> void:
	var right := crossing.right_bank
	var low: Array[Rect2] = crossing.call("supports_for", 1)
	var high: Array[Rect2] = crossing.call("supports_for", 2)
	var lift := crossing.get("lift_body") as AnimatableBody2D
	var dock: Vector2 = crossing.get("lift_dock")
	# Acercarse de verdad y dejar el mando quieto al borde. La cámara no
	# sube ni produce una ola; no existe un compás que obligue a esperar.
	if not check(await _move_to(low[0].end.x - 29.0), "8-2: repisa de embarque alcanzada"):
		return
	await step(90)
	check(is_equal_approx(lift.position.y, dock.y) and is_zero_approx(float(crossing.get("charge"))),
		"8-2: la bandeja espera al pasajero, incluso cerca del borde")
	await _shoot("8-2-embarque")
	if not check(await _jump_landing(dock, lift), "8-2: tocar físicamente la bandeja desde la repisa"):
		return
	await step(11)
	var charge := float(crossing.get("charge"))
	check(charge > 0.32 and charge < 0.99 and _floor_is(lift),
		"8-2: aviso de vapor y manómetro antes de subir")
	await process_frame
	paused = true
	var paused_charge := float(crossing.get("charge"))
	var held := lift.position
	await step(12)
	await process_frame
	var frozen := is_equal_approx(paused_charge, float(crossing.get("charge"))) and lift.position.distance_to(held) < 0.25
	paused = false
	check(frozen, "8-2: en pausa no se carga el pistón ni cambia su posición")
	await _shoot("8-2-vapor")
	for tick in 95:
		await physics_frame
		if _floor_is(lift) and hero.position.y <= high[0].position.y + 3.0:
			break
	check(_floor_is(lift) and hero.position.y <= high[0].position.y + 3.0,
		"8-2: el sólido sube con Diego encima tras avisar")
	await _shoot("8-2-elevado")
	var cap := Vector2(high[1].position.x + 58.0, high[1].position.y)
	check(await _jump_landing(cap) and await _move_to(high[1].end.x - 35.0)
		and await _jump_landing(Vector2(right + 58, 600.0)),
		"8-2: la cota alta sale por el labio superior")
	await step(72)
	check(lift.position.distance_to(dock) < 2.0 and is_zero_approx(float(crossing.get("charge"))),
		"8-2: al dejarla libre la bandeja vuelve al puesto inferior")
	check(await _move_to(low[1].position.x + 42.0)
		and await _jump_landing(Vector2(low[0].end.x - 38.0, low[0].position.y))
		and hero.health == 2,
		"8-2: la repisa baja permite volver sin esperar otra carga")
	stage.respawn_player()
	await step(4)
	check(lift.position.distance_to(dock) < 2.0 and is_zero_approx(float(crossing.get("charge"))),
		"8-2: el reintento devuelve el pistón a la posición inicial")


func _check_arch(crossing: ObsidianVolcano) -> void:
	var left := crossing.left_bank
	var right := crossing.right_bank
	var high: Array[Rect2] = crossing.call("supports_for", 2)
	var low: Array[Rect2] = crossing.call("supports_for", 1)
	var head := high[1]
	if not check(await _move_to(head.position.x - 42.0), "8-3: borde inferior de la boca alcanzado"):
		return
	hero.controls.set_virtual_axis(1.0)
	await step(34)
	hero.controls.clear_virtual()
	check(hero.position.x < head.position.x and hero.is_on_floor() and not hero.crouching,
		"8-3: el techo bloquea físicamente la postura alta")
	hero.controls.set_virtual_action(&"crouch", true)
	hero.controls.set_virtual_axis(1.0)
	for tick in 120:
		await physics_frame
		if hero.position.x > head.position.x + 96.0:
			break
	hero.controls.clear_virtual()
	await step(5)
	check(hero.position.x > head.position.x + 91.0 and hero.crouching and not hero.can_stand()
		and absf(hero.position.y - low[1].position.y) < 3.0,
		"8-3: soltando abajo bajo la roca no se atraviesa el techo ni se pierde la postura")
	await _shoot("8-3-techo-solido")
	# No hace falta mantener abajo una vez debajo: la colisión conserva
	# la postura hasta que haya espacio, también al dar la vuelta.
	hero.controls.set_virtual_axis(1.0)
	for tick in 210:
		await physics_frame
		if hero.position.x > head.end.x + 52.0:
			break
	hero.controls.clear_virtual()
	await step(6)
	check(hero.position.x > head.end.x + 49.0 and not hero.crouching and hero.can_stand()
		and hero.health == 2, "8-3: recupera la postura y sale por el cauce seco")
	check(await _move_to(low[2].end.x - 26.0) and await _jump_landing(Vector2(right + 46.0, 600.0)),
		"8-3: el ramal inferior reconecta con la salida")
	check(await _move_to(right + 24.0)
		and await _jump_landing(Vector2(high[2].end.x - 54.0, high[2].position.y))
		and await _move_to(high[2].position.x + 32.0)
		and await _jump_landing(Vector2(high[1].end.x - 58.0, high[1].position.y)),
		"8-3: regresar por arriba sigue disponible, sin cambiar una rueda")
	await step(12)
	await _shoot("8-3-cornisa")
	check(await _move_to(high[1].position.x + 31.0)
		and await _jump_landing(Vector2(high[0].end.x - 43.0, high[0].position.y))
		and await _move_to(high[0].position.x + 33.0)
		and await _jump_landing(Vector2(left - 42.0, 600.0)) and hero.health == 2,
		"8-3: salida de vuelta a la orilla anterior")
	# El mismo acceso con entradas reales del viewport; practicar ambas
	# mitades de movimiento sin sustituir el gesto por un eje virtual.
	for mirrored: bool in [false, true]:
		await _touch_arch(crossing, mirrored, -1.0 if mirrored else 1.0)


func _touch_arch(crossing: ObsidianVolcano, mirrored: bool, direction: float) -> void:
	var high: Array[Rect2] = crossing.call("supports_for", 2)
	var head := high[1]
	var before := head.position.x - 39.0 if direction > 0 else head.end.x + 43.0
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = mirrored
	main._apply_settings()
	main.touch.refresh()
	if not check(await _move_to(before), "8-3: entrada táctil " + ("espejo" if mirrored else "normal")):
		return
	var anchor := Vector2(944.0 if mirrored else 336.0, 340.0)
	var down := anchor + Vector2(0.0, 93.0)
	var next := down + Vector2(108.0 * direction, 0.0)
	_touch_at(anchor, true)
	_drag_touch(down, down - anchor)
	await step(5)
	var bent := hero.crouching
	_drag_touch(next, next - down)
	var between := false
	for tick in 240:
		await physics_frame
		if absf(hero.position.x - head.get_center().x) < 33.0:
			between = hero.crouching and hero.is_on_floor()
			break
	_touch_at(next, false)
	await step(4)
	check(bent and between and hero.crouching and not hero.can_stand(),
		"8-3: arrastre abajo y lateral con un dedo, incluso con lados invertidos")
	# Se puede continuar el arrastre lateral sin bajar el dedo otra vez:
	# la piedra (no un botón) conserva la postura mientras falte altura.
	_touch_at(anchor, true)
	var across := anchor + Vector2(108.0 * direction, 0.0)
	_drag_touch(across, across - anchor)
	var left_or_right := false
	for tick in 240:
		await physics_frame
		if direction * (hero.position.x - head.get_center().x) > head.size.x * 0.5 + 44.0:
			left_or_right = true
			break
	_touch_at(across, false)
	await step(6)
	check(left_or_right and not hero.crouching and hero.health == 2,
		"8-3: nuevo gesto horizontal sale de la boca y permite ponerse de pie")
	var end_x := crossing.right_bank + 49.0 if direction > 0 else crossing.left_bank - 49.0
	var launch := crossing.right_bank - 54.0 if direction > 0 else crossing.left_bank + 101.0
	check(await _move_to(launch) and await _jump_landing(Vector2(end_x, 600.0)) and hero.health == 2,
		"8-3: retorno completo tras atravesar la boca con entrada táctil")


func _touch_at(point: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 18
	touch.position = point
	touch.pressed = pressed
	root.push_input(touch, true)


func _drag_touch(point: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = 18
	drag.position = point
	drag.relative = relative
	root.push_input(drag, true)


func _check_4_handles(crossings: Array) -> void:
	var west: ObsidianVolcano
	var east: ObsidianVolcano
	for slot: ObsidianVolcano in crossings:
		if is_equal_approx(slot.right_bank, 6288.0):
			west = slot
		elif is_equal_approx(slot.left_bank, 6608.0):
			east = slot
	if not check(is_instance_valid(west) and is_instance_valid(east),
			"8-2: ambos cruces del banco intermedio se conservan"):
		return
	var locations: Array[Vector2] = [west.valve_position(2, true), west.valve_position(1, true),
		east.valve_position(1), east.valve_position(2)]
	var separate := (locations[0].x - west.right_bank >= 39.0
		and east.left_bank - locations[-1].x >= 39.0)
	for i in range(1, locations.size()):
		separate = separate and locations[i].x - locations[i - 1].x >= 78.0
	check(separate, "8-2: cuatro peanas con margen de banco y zonas disjuntas")
	for mirrored: bool in [false, true]:
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.left_handed = mirrored
		main._apply_settings()
		main.touch.refresh()
		await _turn_with_touch(locations[0], mirrored)
		await _turn_with_touch(locations[3], mirrored)
		if not check(west.mode == 2 and east.mode == 2 and west.settled() and east.settled(),
				"8-2: preparar los dos circuitos altos por separado"):
			return
		await _turn_with_touch(Vector2((locations[1].x + locations[2].x) * 0.5, 600.0), mirrored)
		check(west.mode == 2 and east.mode == 2, "8-2: el punto intermedio no activa cámaras")
		if not mirrored:
			await _shoot("8-2-mandos-separados")
		await _turn_with_touch(locations[1], mirrored)
		check(west.mode == 1 and east.mode == 2, "8-2: una rueda hacia la izquierda no abre la cámara de delante")
		await _turn_with_touch(locations[2], mirrored)
		check(west.mode == 1 and east.mode == 1, "8-2: la rueda de entrada enfría únicamente el canal de delante")
	hero.respawn(Vector2(east.right_bank + 66.0, 600.0), 2)
	await step(8)
	var returned := await _return_by_cold(east)
	if returned:
		returned = await _return_by_cold(west)
	check(returned and hero.health == 2 and hero.position.x < west.left_bank - 24.0,
		"8-2: regreso físico desde la otra orilla, atravesando completos los dos canales")


func _turn_with_touch(at: Vector2, mirrored: bool) -> void:
	# Inicialización local de la sonda. Ninguna de las cámaras recibe
	# llamadas directas de modo ni se simula la presión del aparato.
	hero.respawn(at, 2)
	await step(7)
	var anchor := Vector2(941.0 if mirrored else 335.0, 338.0)
	_touch_at(anchor, true)
	_drag_touch(anchor + Vector2(0, 93), Vector2(0, 93))
	await step(61)
	_touch_at(anchor + Vector2(0, 93), false)
	await step(4)


func _return_by_cold(crossing: ObsidianVolcano) -> bool:
	if not await _move_to(crossing.right_bank + 25.0):
		return false
	var supports: Array[Rect2] = crossing.call("supports_for", 1)
	supports = supports.duplicate()
	supports.reverse()
	var pool := _pool_for(crossing)
	for deck: Rect2 in supports:
		if not pool.is_empty():
			for i in 310:
				if _jet_window_clear(pool, 0, 0.0, 0.95):
					break
				await step(1)
		if not await _jump_landing(Vector2(deck.get_center().x, deck.position.y)):
			return false
	return await _jump_landing(Vector2(crossing.left_bank - 58.0, 600.0))


func _check_double_exhalation(crossings: Array) -> void:
	var interlude: ObsidianVolcano
	var previous: ObsidianVolcano
	for crossing: ObsidianVolcano in crossings:
		if is_equal_approx(crossing.left_bank, 4042.0):
			interlude = crossing
		elif is_equal_approx(crossing.right_bank, 3722.0):
			previous = crossing
	if not check(is_instance_valid(interlude) and is_instance_valid(previous),
			"8-3: se mantiene el canal precedente y el intervalo nuevo"):
		return
	check(previous.valve_position(1, true) == Vector2(3879.0, 600.0)
		and interlude.valve_position(1) == Vector2.INF and interlude.valve_position(2, true) == Vector2.INF,
		"8-3: la única rueda del banco es la de vuelta al canal anterior")
	check(interlude.call("retained_pickup_position") == Vector2(4419.5, 494.0),
		"8-3: la recogida histórica continúa sobre el refugio central")
	hero.respawn(Vector2(interlude.left_bank - 52.0, 600.0), 2)
	await step(8)
	await _shoot("8-3-doble-exhalacion-entrada")
	var over := await _cross_exhalation(interlude, false, false, true)
	check(over, "8-3: cadena prudente con detención segura en mitad")
	if not over:
		return
	check(await _cross_exhalation(interlude, true, true),
		"8-3: se puede volver en dos saltos seguidos, sin volver a activar otra válvula")
	stage.respawn_player()
	await step(2)
	hero.respawn(Vector2(interlude.left_bank - 52.0, 600.0), 2)
	await step(7)
	check(await _cross_exhalation(interlude, true, false, false, true),
		"8-3: acceso rápido desde el banco, cero espera inicial y sin detenerse en el refugio")
	hero.respawn(previous.valve_position(2, true), 2)
	await step(7)
	main.settings.left_handed = false
	main._apply_settings()
	main.touch.refresh()
	await _turn_with_touch(previous.valve_position(2, true), false)
	await _turn_with_touch(previous.valve_position(1, true), false)
	check(previous.mode == 1 and previous.settled()
		and is_equal_approx(interlude.lava_surface(), 724.0),
		"8-3: girar la rueda conservada baja solo el cauce anterior, no el de los dos respiraderos")


func _exercise_refuge(crossing: ObsidianVolcano) -> bool:
	var original: Vector2 = crossing.call("retained_pickup_position")
	var bonus: ForestCollectible
	for item: ForestCollectible in stage.collectibles:
		if item.position.distance_squared_to(original) < 0.1:
			bonus = item
			break
	if not check(is_instance_valid(bonus) and not bonus.persistent_id.is_empty() and not bonus.taken,
			"8-3: la brasa del refugio está presente y espera un salto"):
		return false
	await _move_to(original.x)
	if not check(not bonus.taken and hero.is_on_floor(),
			"8-3: caminar por debajo del bono no lo recoge"):
		return false
	hero.controls.set_virtual_action(&"jump", true)
	var picked_in_air := false
	for i in 45:
		await physics_frame
		if bonus.taken and not hero.is_on_floor():
			picked_in_air = true
			break
	hero.controls.clear_virtual()
	for i in 65:
		await physics_frame
		if hero.is_on_floor():
			break
	return check(picked_in_air and hero.is_on_floor() and hero.health == 2,
		"8-3: contacto real con la brasa de ID %s y vuelta a la repisa" % bonus.persistent_id)


func _observe_live_exhalation(nozzle_x: float, left_x: float) -> void:
	await _shoot("8-3-exhalacion-" + ("izquierda" if nozzle_x - left_x < 400.0 else "derecha"))


func _shoot(name: String) -> void:
	if _output_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_webp(_output_dir.path_join(name + ".webp"), true, 0.89) == OK,
		"Captura " + name)

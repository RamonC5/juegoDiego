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
		var alternatives := crossings.filter(func(c: Node2D): return c.has_method("quiet_lava_vent"))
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
				2:
					await _check_arch(crossing)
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


func _shoot(name: String) -> void:
	if _output_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_webp(_output_dir.path_join(name + ".webp"), true, 0.89) == OK,
		"Captura " + name)

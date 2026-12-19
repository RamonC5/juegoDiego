extends SceneTree
## Saltos y planeo físicamente en las tres escenas reales de Islas del Cielo.
## Se aísla fauna y se fija la parada final de la vela para repetir el despegue.

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://sky-kite-%d" % Time.get_ticks_usec()
	for n in range(1, 4):
		var main: Node2D = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % n) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _step(5)
		var course: Node = stage.get_node("SkyKiteCourse")
		var deck: ForestMovingPlatform = course.school
		var at: Vector2 = course.plume
		var perch: Rect2 = course.landing
		var original := deck.definition.end_position
		deck.set_physics_process(false)
		deck.position = original
		await _step(2)
		var prize: ForestCollectible
		for pickup in stage.collectibles:
			if pickup.position.distance_squared_to(at) < 1:
				prize = pickup
				break
		_check(prize != null and stage.total_leaves + stage.total_crystals + stage.fragments.size() <= 100,
			n, "pluma del planeo, sin ampliar el presupuesto")
		_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
			n, "llaves y guardados intactos")
		var movement := Vector2(955, 505) if n != 2 else Vector2(265, 505)
		var jump := Vector2(265, 505) if n != 2 else Vector2(955, 505)
		# La segunda fase comprueba también el esquema zurdo de controles.
		main.settings.classic_touch = true
		main.settings.left_handed = n == 2
		main.touch.refresh()
		var board := original + Vector2(0 if n == 3 else 32, -2)
		hero.respawn(board)
		await _step(8)
		_check(deck.carries(hero), n, "embarque sobre la aerolita real")
		_touch(1, movement, true)
		_drag(1, movement + Vector2(90, 0))
		_touch(2, jump, true)
		var released := false
		var opened := false
		var recovered_descent := false
		var highest := 600.0
		for i in 145:
			await _step(1)
			highest = minf(highest, hero.position.y)
			opened = opened or course.opened
			# Los dos dedos se liberan de verdad; el jugador conserva inercias
			# normales y desciende a la cornisa, no a una posición impuesta.
			if not released and hero.position.x >= perch.position.x + (26 if n == 2 else 35):
				released = true
				_touch(1, movement + Vector2(90, 0), false)
				_touch(2, jump, false)
				await _step(2)
				_check(not hero.controls.jump_hold() and not course.opened and hero.jumps_used == 1,
					n, "soltar pliega sin salto fantasma")
			if released and hero.velocity.y > 105.0:
				recovered_descent = true
			if i > 5 and hero.is_on_floor():
				break
		_check(opened and not hero.dead, n, "mantener abre la cometa en pleno vuelo")
		_check(released and recovered_descent, n, "soltar recupera la caída")
		_check(hero.is_on_floor() and absf(hero.position.y - perch.position.y) <= 3.0
			and hero.position.x >= perch.position.x - 12.0 and hero.position.x <= perch.end.x + 12.0,
			n, "aterriza en el apoyo elegido")
		_check(prize != null and prize.collected, n, "recoge la pluma por contacto físico")
		_check((n == 1 and course._visited == 0) or (n > 1 and course._visited == 3 and highest < 275.0),
			n, "el descenso sencillo y las dos ráfagas tienen efectos distintos")
		hero.respawn(board)
		await _step(7)
		_touch(2, jump, true)
		_touch(2, jump, false)
		await _step(18)
		_check(not course.opened and hero.jumps_used == 1 and not hero.controls.jump_hold(),
			n, "toque breve normal sin planeo, conserva el salto completo")
		hero.respawn(board)
		await _step(7)
		_touch(2, jump, true)
		await _step(18)
		_check(course.opened, n, "nuevo despegue tras reaparición")
		main.touch.release_all()
		await _step(2)
		_check(not course.opened and not hero.controls.jump_hold(), n, "limpiar contactos cancela el planeo")
		if n == 1:
			hero.respawn(board)
			await _step(7)
			_touch(2, jump, true)
			await _step(23)
			var age: float = course._age
			var position := hero.position
			paused = true
			await _step(10)
			_check(course._age == age and hero.position == position, n, "la pausa congela la posición y el vuelo")
			paused = false
			await _step(4)
			_check(not course.opened and not hero.controls.jump_hold() and hero.jumps_used == 1,
				n, "al continuar no arrastra el dedo ni repite el salto")
		main.queue_free()
		await _step(2)
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("COMETA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)


func _check(ok: bool, stage: int, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error("%d: %s" % [stage, label])

extends SceneTree
## Físicas reales: la caída toca el líquido, el surtidor viaja y el farol
## recibe a Diego con un solo corazón menos, sin tocar las tres llaves.

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])


func _step(count: int) -> void:
	# La simulación del cauce va a 60 pasos físicos por segundo incluso
	# si el render va a 30. Esperar una imagen en cada vuelta saltaría
	# uno de cada dos pasos y mediría otra ventana de la bola.
	for i in count:
		await physics_frame
	await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	for phase in range(1, 4):
		var route := "res://game/boot/campaign/world_08/level_%02d.tscn" % phase
		var game: Node2D = (load(route) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new("user://volcan-lava-local-%s-%d" % [Time.get_ticks_usec(), phase])
		root.add_child(game)
		current_scene = game
		var stage := game.stage as CampaignStage
		var hero := game.player as DiegoPlayer
		await _step(6)
		var field: Node2D = stage.volcano_lava
		_check(is_instance_valid(field) and field.pools.size() >= 4, "8-%d: cauces en nivel real" % phase)
		if not is_instance_valid(field) or field.pools.is_empty():
			game.queue_free()
			await _step(3)
			continue
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var controlled: Array = stage.get_meta(&"obsidian_pressure_crossings")
		var coverage := true
		for crossing in controlled:
			coverage = coverage and field.pools.any(func(p: Dictionary):
				return p.left == crossing.left_bank and p.right == crossing.right_bank and p.cross == crossing)
		_check_eruption_reach(field, phase)
		var well: Dictionary = field.pools.filter(func(p): return p.cross == controlled.front())[0]
		var y: float = field.surface(well)
		_check(coverage and field.vents_open(well) and y >= 700.0, "Cauce continuo debajo de todos los pasos principales")
		game.player.respawn(Vector2(well.vent, 577.0))
		await _step(9)
		_check(game._camera.position.y + root.size.y * 0.5 > y + 34.0, "El encuadre deja ver la superficie antes de caer")
		var left_bank: float = well.left
		var right_bank: float = well.right
		var fall_at := Vector2(lerpf(left_bank, right_bank, 0.5), y - 22.0)
		# La física del jugador, no una llamada a daño o derrota, cruza el nivel del líquido.
		stage.level_keys[0]._on_body_entered(hero)
		hero.respawn(fall_at)
		hero.maximum_health = 4
		hero.health = 4
		var pose := stage.checkpoint_positions()[0]
		hero.position = pose
		await _step(5)
		var farol: Vector2 = stage.respawn_position
		var hit_points: Array[int] = []
		var observe := func(hp: int): hit_points.append(hp)
		hero.health_changed.connect(observe)
		hero.position = fall_at
		hero.velocity.y = 90.0
		await _step(25)
		_check(hero.health == 3 and not hero.dead and hit_points == [3] and hero.position.distance_to(farol) < 6.0,
			"Caída real: resta uno, reaparece en su farol y no se cura ni duplica daño")
		_check(stage.collected_keys.has(0) and hero.maximum_health == 4 and stage.checkpoint_positions().size() == 2,
			"Conserva una llave, los dos faroles y el corazón máximo extra")
		hero.health_changed.disconnect(observe)
		hero.position = fall_at
		hero.health = 1
		hero.velocity.y = 240.0
		await _step(6)
		_check(hero.dead and hero.health == 0, "La última vida sigue agotando el intento")
		paused = false
		stage.respawn_player()
		await _step(2)
		_check(hero.health == 4 and not hero.dead and stage.collected_keys.has(0), "Reintento normal restaura energía, no borra llaves")

		# Verificar el aviso sin provocar daño ni cambiar tiempo en pausa.
		var period: float = well.period - well.offset
		hero.respawn(Vector2(well.left - 73.0, 600.0))
		well.clock = period - 0.55
		await _step(2)
		_check(not field.ball_at(well, well.clock).is_finite(), "Burbujeo durante el aviso; todavía no hay bola")
		var time: float = well.clock
		paused = true
		await _step(12)
		_check(is_equal_approx(time, well.clock), "La erupción se congela con la pausa")
		paused = false
		await _step(53)
		var flow: Vector2 = field.ball_at(well, well.clock)
		_check(flow.is_finite() and flow.y < y - 100.0 and hero.health == 4, "La bola sube desde la lava; el banco sigue seguro")
		var destination := OS.get_environment("SUPER_DIEGO_VOLCANO_CAPTURE")
		if not destination.is_empty() and DisplayServer.get_name() != "headless":
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if is_instance_valid(trail):
				trail._banner.panel.hide()
			# Solo se quita la notificación de prueba en la captura.
			if is_instance_valid(game._reward_toast):
				game._reward_toast.hide()
			await process_frame
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(destination.path_join("8-%d-lava.png" % phase)) == OK, "Captura del chorro activo")
		# La siguiente bola se acerca al torso en vuelo. No hay un golpe por
		# estar encima del géiser cuando aún no se ha disparado.
		hero.respawn(flow + Vector2(0, 47.0))
		hero.invulnerability = 0.0
		await _step(3)
		_check(hero.health == 3 and well.spent, "Impacto físico resta un corazón, no cambia el coste de los saltos")
		await _step(4)
		_check(hero.health == 3, "La misma bola no vuelve a dañar")

		if phase == 3:
			var crossing: Node2D = well.cross
			var valve: Vector2 = crossing.valve_position(1)
			hero.respawn(valve)
			hero.controls.set_virtual_action(&"crouch", true)
			await _step(78)
			hero.controls.clear_virtual()
			_check(field.surface(well) >= 888.0 and not field.vents_open(well)
				and crossing.supports_for(1).size() >= 3, "La derivación baja el líquido y deja tranquilos los apoyos")
		game.queue_free()
		paused = false
		await _step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAUCE VOLCÁNICO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_eruption_reach(field: Node2D, phase: int) -> void:
	for pool: Dictionary in field.pools:
		if not field.vents_open(pool):
			continue
		if pool.schedule.size() > 1:
			_check_alternating_reach(field, pool, phase)
			continue
		var launch: float = pool.period - pool.offset
		var apex: float = pool.velocity / field.GRAVITY
		var surface: float = field.surface(pool)
		var top: Vector2 = field.ball_at(pool, launch + apex)
		var at_launch: Vector2 = field.ball_at(pool, launch - 0.01)
		var at_return: Vector2 = field.ball_at(pool, launch + 2.0 * apex + 0.01)
		var highest := surface
		if is_instance_valid(pool.cross):
			for mode in [1, 2]:
				for deck: Rect2 in pool.cross.supports_for(mode):
					highest = minf(highest, deck.position.y)
		var raised_minimum: float = [240.0, 270.0, 305.0][phase - 1]
		_check(top.is_finite() and is_equal_approx(top.x, pool.vent)
			and top.y <= minf(surface - raised_minimum, highest - 105.0),
			"8-%d: el ápice del x=%.0f cruza la altura del salto sobre sus apoyos" % [phase, pool.vent])
		_check(not at_launch.is_finite() and not at_return.is_finite()
			and launch - field.WARNING >= 2.3 and 2.0 * apex < 1.55,
			"8-%d: aviso y más de dos segundos de paso libre en x=%.0f" % [phase, pool.vent])


func _check_alternating_reach(field: Node2D, pool: Dictionary, phase: int) -> void:
	var schedule: Array[Vector2] = pool.schedule
	var y: float = field.surface(pool)
	var apex: float = pool.velocity / field.GRAVITY
	var reset_ok := true
	for nozzle: Vector2 in schedule:
		var top: Vector2 = field.ball_at(pool, nozzle.y + apex)
		# La altura mínima corresponde a la fase real, como en la boca simple.
		# Además comprobar exactamente la subida configurada: no aceptar una trayectoria rebajada.
		var minimum: float = [240.0, 270.0, 305.0][phase - 1]
		_check(top.is_finite() and is_equal_approx(top.x, nozzle.x)
			and y - top.y >= minimum and absf(y - top.y - float(pool.lift)) < 0.1,
			"8-%d: la boca alterna en x=%.0f mantiene el alcance y nace en su propia garganta" % [phase, nozzle.x])
		reset_ok = reset_ok and not field.ball_at(pool, nozzle.y - 0.02).is_finite()
	_check(schedule.size() == 2 and reset_ok
		and schedule[0].y + 2.0 * apex < schedule[1].y - field.WARNING
		and schedule[1].y + 2.0 * apex < float(pool.cycle) + schedule[0].y - field.WARNING,
		"8-%d: las dos exhalaciones nunca solapan aviso, vuelo ni retorno" % phase)

extends SceneTree
## La cámara muestra anclajes y el final de la apertura en ventanas bajas.
## El disparo y la travesía real se comprueban en test_forest_mechanism_finish.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])

func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = down
	root.push_input(event,true)

func _run() -> void:
	var scratch := "user://bosque-encuadre-%d" % OS.get_process_id()
	for phase in range(1,4):
		var id := "world_01_level_%02d" % phase
		for screen in [Vector2i(1280,720),Vector2i(1200,540)]:
			root.size = screen
			root.content_scale_size = screen
			var path := ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch + ".p"))
			var game := (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".c")
			root.add_child(game)
			current_scene = game
			var hero: DiegoPlayer = game.player
			var stage: ForestStage = game.stage
			for enemy in stage.enemies:
				enemy.collision_layer = 0
				enemy.set_physics_process(false)
				enemy._contact.monitoring = false
			var bridge := stage.bridges[0]
			for mirror in [false,true]:
				var label := "%s %s %s" % [id, str(screen), "espejo" if mirror else "normal"]
				game.settings.show_touch = true
				game.settings.classic_touch = true
				game.settings.left_handed = mirror
				game.settings.menu_reduced_motion = mirror
				game._apply_settings()
				game.touch.refresh()
				bridge.reset_closed()
				hero.respawn(bridge.position - Vector2(125.0,0))
				await _step(27)
				var camera := root.get_camera_2d()
				var view := root.get_visible_rect()
				var low := root.get_canvas_transform() * (bridge.position + Vector2(24,103))
				var feet := root.get_canvas_transform() * hero.position
				var offset: float = game.get("_forest_bridge_framing")
				_check(view.has_point(low) and low.y <= view.end.y - 7 and
					feet.y <= view.end.y - 90 and camera.zoom == Vector2.ONE,
					label + ": raíces bajas y protagonista caben sin zoom")
				# El encuadre de aventura bajo ya muestra el suelo antes de
				# acercarse al puente. Medir el desplazamiento total real
				# respecto del ancla histórica, no solo el sumando local.
				var total_offset: float = camera.position.y - (hero.position.y - 240.0)
				_check((total_offset > 80.0 if screen.y < 680 else is_zero_approx(offset)) and
					not game.touch.control_rect(&"action").intersects(game.touch.control_rect(&"jump")),
					label + ": desplazamiento solo en ventana baja, mandos separados")
				var from := camera.position
				bridge.activate()
				await _step(7)
				paused = true
				await _step(9)
				_check(camera.position.is_equal_approx(from), label + ": pausa congela la cámara")
				paused = false
				await _step(46)
				_check(bridge.state == RootBridge.State.OPEN and absf(float(game.get("_forest_bridge_framing")) - offset) < 0.1,
					label + ": el encuadre no salta al desplegar el apoyo")
				var jump: Vector2 = game.touch.control_rect(&"jump").get_center()
				_touch(jump,true)
				_touch(jump,false)
				await _step(5)
				_check(hero.velocity.y < -100.0 and not hero.is_on_floor(), label + ": toque real de Salto durante la entrada")
				hero.respawn(stage.DEFINITION.spawn)
				await _step(29)
				_check(is_zero_approx(float(game.get("_forest_bridge_framing"))),
					label + ": recupera el encuadre normal lejos del puente")
			game.process_mode = Node.PROCESS_MODE_DISABLED
			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			await process_frame
			await _step(2)
	for suffix in [".p", ".p.new", ".c", ".c.bak", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ENCUADRE DEL BOSQUE: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures != 0))

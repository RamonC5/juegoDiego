extends SceneTree
## Capturas reales en Compatibility, no reconstrucciones del escenario.
## Se inicia al comienzo de cada muestra y después se usan las entradas y
## el contacto de Diego. --isolated es una alternativa de diagnóstico:
## conserva el dibujo de la fauna pero suspende sus contactos y actuación.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var output_dir := ""
var isolated := false
var failures := 0
var images := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var flight: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("Se necesita render Compatibility visible")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	output_dir = "user://sky-route-moments" if args.is_empty() else args[0]
	isolated = args.has("--isolated")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var scratch := "user://sky-route-moments-%d" % Time.get_ticks_usec()
	for phase in range(1, 4):
		var id := "world_07_level_%02d" % phase
		game = load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch), true)).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		game.settings.show_touch = true
		game.settings.menu_reduced_motion = false
		game._apply_settings()
		game.touch.refresh()
		stage = game.stage
		hero = game.player
		flight = stage.flight
		hero.controls.full_jump = true
		hero.controls.automatic_run = phase != 2
		if isolated:
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
		await _step(6)
		# La muestra no omite un relato a mitad de su aviso. Dispara la
		# señal inicial en su zona y deja que expire el tiempo normal.
		hero.respawn(stage.DEFINITION.spawn + Vector2(140, 0))
		await _step(2)
		hero.respawn(stage.DEFINITION.spawn)
		await _step(315)
		if phase == 1:
			await _sample_precision()
		elif phase == 2:
			await _sample_sail()
		else:
			await _sample_storm()
		hero.controls.clear_virtual()
		await AUDIO.flush(self)
		game.queue_free()
		paused = false
		await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("CAPTURAS CIELO: %d imágenes, %d fallos, fauna aislada=%s" % [images, failures, isolated])
	quit(0 if failures == 0 and images == 4 else 1)


func _sample_precision() -> void:
	var gap: Vector2 = flight.crossings[0]
	var shelf: Rect2 = flight.precision_shelves[0]
	var inlet_x := gap.y - 151.0
	hero.respawn(Vector2(gap.x - 57.0, flight.crossing_arrivals[0].x))
	await _step(7)
	hero.controls.request_tap_jump()
	for tick in 750:
		_guide(inlet_x)
		_hold(true)
		await _step(1)
		if hero.dead:
			break
		if flight.opened and absf(hero.position.x - inlet_x) < 38.0 				and hero.position.y < shelf.position.y - 30.0 and hero.velocity.y < -15.0:
			await _save("7-1-manga-balcon")
			return
	_fail("No se alcanzó la manga de precisión: %s" % hero.position)


func _sample_sail() -> void:
	var index: int = flight.relays.keys()[0]
	var relay: Node2D = flight.relays[index]
	hero.respawn(relay.position + Vector2(0, -75.0))
	await _step(3)
	var warned := false
	for tick in 260:
		if relay.launch_count > 0:
			_hold(true)
			hero.controls.set_virtual_axis(1.0)
			if not hero.is_on_floor() and flight.opened and hero.position.y < relay.position.y - 52.0:
				if not warned:
					_fail("El vuelo sucedió sin capturar aviso")
				await _save("7-2-rafaga-real")
				return
		elif relay.carries(hero):
			_hold(false)
			_guide(relay.position.x + 72.0)
			if not warned and relay.tension > 0.79 and relay.edge_choice > 0.0:
				warned = true
				await _save("7-2-vela-tensa")
		else:
			_hold(false)
			_guide(relay.position.x)
		await _step(1)
		if hero.dead:
			break
	_fail("No se logró captura de lanzamiento desde vela: %s" % hero.position)


func _sample_storm() -> void:
	var index: int = flight.fronts.keys()[0]
	var shelf: Rect2 = flight.rescue_sails[index]
	var direction: float = flight.front_direction(index)
	# Esperar al ciclo auténtico de tormenta, no editar su reloj.
	for tick in 480:
		await _step(1)
		if flight.storm_strength(index) > 0.86:
			break
	if flight.storm_strength(index) <= 0.86:
		_fail("No llegó el frente")
		return
	var x := shelf.get_center().x + direction * 92.0
	hero.respawn(Vector2(x, shelf.position.y - 190.0))
	_hold(true)
	await _step(11)
	_hold(false)
	for tick in 90:
		_guide(shelf.get_center().x + direction * 48.0)
		await _step(1)
		if hero.dead:
			break
		if not flight.opened and hero.velocity.y > 110.0 and hero.position.y < shelf.position.y - 32.0 				and hero.position.y > shelf.position.y - 115.0 and flight.storm_strength(index) > 0.62:
			await _save("7-3-descenso-rescate")
			return
	_fail("No quedó a tiempo la caída real hacia la vela: %s" % hero.position)


func _guide(x: float) -> void:
	var error := x - (hero.position.x + hero.velocity.x * 0.14)
	hero.controls.set_virtual_axis(clampf(error / 32.0, -1.0, 1.0))


func _hold(wanted: bool) -> void:
	if not wanted:
		hero.controls.set_virtual_action(&"jump", false)
	hero.controls.touch_jump_held = wanted


func _save(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var at := root.get_texture().get_image()
	if at == null or at.is_empty():
		_fail("Render vacío " + name)
		return
	at.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	var path := output_dir.path_join(name + ".webp")
	if at.save_webp(path, true, 0.78) != OK:
		_fail("No se pudo guardar " + name)
	else:
		images += 1
		print("CAPTURA %s, Diego %s" % [name, hero.position])


func _step(count: int) -> void:
	for _index in count:
		await physics_frame


func _fail(label: String) -> void:
	failures += 1
	push_error(label)

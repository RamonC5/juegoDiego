extends "res://tools/tests/test_forest_route.gd"
## Sondas reproducibles con la fauna local activa. La colocación se hace
## antes del encuentro; ningún salto, agarre ni ataque se simula a mano.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")

var _scratch: String
var _captures: String
var _captured_contact := false
var _paced_clock := false
var _last_tick_usec := 0

func step(count: int) -> void:
	for i in count:
		await physics_frame
		# La simulación conserva sus pasos fijos de física, pero no adelanta
		# al reloj real del mezclador cuando se comprueba el cierre nativo.
		if _paced_clock:
			var now := Time.get_ticks_usec()
			var wait_usec := _last_tick_usec + 16667 - now
			if wait_usec > 0:
				OS.delay_usec(wait_usec)
			_last_tick_usec = Time.get_ticks_usec()

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	_scratch = "user://bosque-presion-%d" % OS.get_process_id()
	var scenario := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas-contrapeso="):
			_captures = arg.trim_prefix("--capturas-contrapeso=")
		elif arg.begins_with("--escenario="):
			scenario = arg.trim_prefix("--escenario=")
		elif arg == "--reloj-acotado":
			_paced_clock = true
	const EXPECTED := {"": 24, "techo": 6, "liana": 12, "trompiz": 6}
	if not EXPECTED.has(scenario) or (not scenario.is_empty() and not _captures.is_empty()):
		push_error("Escenario de presión inválido: " + scenario)
		quit(1)
		return
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
		await _start(2)
		await _vine_pressure(false, 0)
		await _end()
		await CLEANUP.flush(self)
		_finish()
		return
	for running in [false, true]:
		if scenario in ["", "techo"]:
			for delay in [0, 29, 73]:
				await _start(2)
				await _roof_pressure(running, delay)
				await _end()
		if scenario in ["", "liana"]:
			for delay in [0, 33, 75]:
				await _start(2)
				await _vine_pressure(running, delay)
				await _end()
		if scenario in ["", "trompiz"]:
			for delay in [0, 57, 110]:
				await _start(3)
				await _trompiz(running, delay)
				await _end()
	if checks != EXPECTED[scenario]:
		failures += 1
		push_error("Se esperaban %d comprobaciones; se ejecutaron %d." % [EXPECTED[scenario], checks])
	await CLEANUP.flush(self)
	_finish()


func _finish() -> void:
	for suffix: String in [".p", ".c", ".c.bak", ".c.tmp"]:
		var path := _scratch + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("BOSQUE CON FAUNA ACTIVA: %d comprobaciones; %d fallos." % [checks,failures])
	quit(int(failures > 0))

func _capture(label: String) -> void:
	if _captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame != null and frame.save_jpg(_captures.path_join(label + ".jpg"), 0.88) == OK,
		"Captura del contrapeso real: " + label)


func _start(phase: int) -> void:
	var scene := ForestAdventureCatalog.scene_for("world_01_level_%02d" % phase, LevelProgress.new(_scratch + ".p"))
	main = load(scene).instantiate()
	main.collection_progress = CollectionProgress.new(_scratch + ".c")
	root.add_child(main)
	current_scene = main
	hero = main.player
	stage = main.stage
	await step(6)

func _end() -> void:
	var leaving := main
	# El mezclador puede conservar voces durante varios bloques. Detener
	# primero el mapa aún vivo; al terminar las 18 escenas ya es tarde.
	leaving.process_mode = Node.PROCESS_MODE_DISABLED
	paused = false
	_stop_positional_audio(leaving)
	await CLEANUP.flush(self)
	current_scene = null
	stage = null
	hero = null
	main = null
	leaving.queue_free()
	await process_frame
	await step(2)

func _stop_positional_audio(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional_audio(child)


func _isolate(foes: Array) -> void:
	for enemy in stage.enemies:
		if enemy in foes:
			continue
		enemy.collision_layer = 0
		enemy.set_physics_process(false)
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false

func _spawn_near(at: float, running: bool) -> void:
	hero.controls.automatic_run = running
	hero.controls.full_jump = true
	hero.respawn(Vector2(at,600))
	hero.health = 3
	hero.invulnerability = 0.0
	await step(6)

func _roof_pressure(running: bool, delay: int) -> void:
	var threats: Array = []
	for enemy: ForestEnemy in stage.enemies:
		if absf(enemy.position.x - 8030) <= 460.0:
			threats.append(enemy)
	var watcher: BiomeEnemy
	for e in threats:
		if e.kind == "bananeco":
			watcher = e as BiomeEnemy
			break
	_isolate(threats)
	await _spawn_near(7770, running)
	await step(delay)
	var crouched := false
	var seen_attack := false
	for i in 550:
		hero.controls.set_virtual_axis(1)
		hero.controls.set_virtual_action(&"crouch", hero.position.x > 7980 and hero.position.x < 8240)
		await step(1)
		if is_instance_valid(watcher):
			seen_attack = seen_attack or watcher.action in [BiomeEnemy.Action.TELL, BiomeEnemy.Action.STRIKE]
		if hero.is_on_floor() and hero.crouching and hero.position.x > 8048 and hero.position.x < 8185:
			crouched = true
		if hero.position.x >= 8420 or hero.dead:
			break
	hero.controls.clear_virtual()
	check(is_instance_valid(watcher) and watcher.active
		and crouched and hero.position.x > 8415 and hero.health == 3 and not hero.dead,
		"1-2 techo con fauna activa, %s retraso %d: hp=%d · avisa/lanza=%s · fauna=%s" %
		["carrera" if running else "marcha",delay,hero.health,seen_attack,threats.map(func(e): return e.kind)])

func _vine_pressure(running: bool, delay: int) -> void:
	var gate: ForestRootGate = stage.root_gates.filter(func(g): return g.definition.gate_id == &"copas_porton_07")[0]
	var bridge: RootBridge = gate.get("tension_bridge")
	var vine: ForestSwingingVine = gate.get("counterweight")
	var threats: Array = []
	for enemy: ForestEnemy in stage.enemies:
		if absf(enemy.position.x - vine.global_position.x) <= 560:
			threats.append(enemy)
	_isolate(threats)
	await _spawn_near(vine.global_position.x - 183, running)
	await step(delay)
	await _capture("1-2-contrapeso-reposo")
	var moments := []
	for trial in 3:
		if hero.dead or bridge.state != RootBridge.State.CLOSED:
			break
		var attempt_time := 0
		for i in 150:
			var diff := vine.grip_global_position().x - hero.position.x
			hero.controls.set_virtual_axis(clampf(diff/35.0,-1.0,1.0))
			if i % 30 == 0 and hero.is_on_floor() and absf(diff) < 70.0:
				hero.controls.set_virtual_action(&"climb_up",true)
				hero.controls.request_tap_jump()
			await step(1)
			attempt_time += 1
			if hero.attached_vine == vine or hero.dead:
				break
		if hero.attached_vine == vine:
			moments.append(attempt_time)
			hero.controls.set_virtual_axis(0)
			await _capture("1-2-contrapeso-agarrado")
			await step(18)
		else:
			hero.controls.clear_virtual()
	var opened := bridge.state != RootBridge.State.CLOSED
	check(not threats.is_empty() and opened and hero.health == 3 and not hero.dead,
		"1-2 liana con fauna activa, %s retraso %d: hp=%d · carga=%s · fauna=%s" %
		["carrera" if running else "marcha",delay,hero.health,moments,threats.map(func(e): return e.kind)])
	if not opened:
		return
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var other_side := bridge.definition.bridge_rect.end.x + 62.0
	var left_shore := bridge.definition.bridge_rect.position.x - 62.0
	var outward := await _ride_bridge_between(bridge, other_side, 1.0)
	var back := await _ride_bridge_between(bridge, left_shore, -1.0) if outward else false
	var original: ForestThrowTarget
	for target in stage.throw_targets:
		if target.definition.mechanism_id == bridge.definition.mechanism_id:
			original = target
	check(outward and back and bridge.state == RootBridge.State.OPEN and hero.health == 3
		and is_instance_valid(original) and not original.active,
		"1-2 puente de la liana: apoyo real en ambos sentidos, abierta y sin duplicar la diana")


func _ride_bridge_between(bridge: RootBridge, destination: float, direction: float) -> bool:
	var stepped := false
	for i in 445:
		var distance := (destination - hero.position.x) * direction
		hero.controls.set_virtual_axis(clampf(distance / 18.0, 0.0, 1.0) * direction)
		await step(1)
		stepped = stepped or rides_floor(bridge)
		if stepped and not _captured_contact and direction > 0 and hero.position.x > bridge.position.x + 98:
			_captured_contact = true
			await _capture("1-2-contrapeso-paso")
		if absf(hero.position.x - destination) < 8.0 and hero.is_on_floor():
			hero.controls.clear_virtual()
			return stepped and not hero.dead
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false

func _trompiz(running: bool, delay: int) -> void:
	var index: int = stage.get_meta(&"big_fauna_index",-1)
	var big: BiomeEnemy = stage.enemies[index]
	var home := big._home.x
	_isolate([big])
	await _spawn_near(32415,running)
	await step(delay)
	var told := false
	var jumped := false
	var after := false
	var max_high := 600.0
	for i in 455:
		var still := is_instance_valid(big) and big.active
		if not still:
			hero.controls.set_virtual_axis(1.0)
		else:
			var close_top := big.position.x - hero.position.x
			if big.action == BiomeEnemy.Action.TELL and big._turn < 0:
				told = true
			# La carrera ahora puede comenzar desde distancias distintas.
			# Saltar cuando el cuerpo anunciado esté cerca, no por el
			# reloj antiguo: el aleteo tardío no pisa accidentalmente al gigante.
			if not jumped and told and ((big.action == BiomeEnemy.Action.STRIKE and close_top <= 164.0) or (big.action == BiomeEnemy.Action.TELL and close_top <= 138.0 and big.remaining <= 0.125)):
				if hero.is_on_floor():
					jumped = true
					hero.controls.request_tap_jump()
			if jumped:
				hero.controls.set_virtual_axis(1.0)
			elif not told:
				hero.controls.set_virtual_axis(1.0 if close_top > 152 else 0.0)
			elif big.action == BiomeEnemy.Action.STRIKE:
				hero.controls.set_virtual_axis(1.0)
			else:
				hero.controls.set_virtual_axis(0.75 if close_top > 114 and big.remaining >= 0.08 else 0.0)
		await step(1)
		max_high = minf(max_high,hero.position.y)
		after = after or (is_instance_valid(big) and big.action == BiomeEnemy.Action.RECOVER)
		if hero.dead or hero.position.x > home + 169:
			break
	hero.controls.clear_virtual()
	var alive := is_instance_valid(big) and big.active
	check(told and jumped and after and alive and hero.health == 3 and hero.position.x > home + 169
		and max_high > 398.0 and absf(home - 32695) < 2,
		"1-3 suelo con Trompiz activo, %s retraso %d: hp=%d · mínimo y%.2f · avisa=%s · recuperación=%s · enemigo vivo=%s" %
		["carrera" if running else "marcha",delay,hero.health,max_high,told,after,alive])

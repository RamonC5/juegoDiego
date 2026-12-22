extends "res://tools/tests/test_swamp_journey_routes.gd"
## Evidencia Compatibility real. Cada demostración empieza en tierra firme,
## delante del tramo; a partir de ahí el agua, la fauna y los mandos actúan.
## No se desactivan enemigos, sensores, daño, ni se cambian relojes/colisiones.

var output_dir := ""
var images := 0


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Se necesita Compatibility con pantalla disponible")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	output_dir = "user://swamp-route-moments" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var scratch := "user://swamp-moments-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("PANTANO_CAPTURE_PHASE"))
	var phases := [requested] if requested in [1, 2, 3] else [1, 2, 3]
	for phase in phases:
		var id := "world_06_level_%02d" % phase
		main = load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(scratch)
		main.settings.show_touch = true
		main.settings.classic_touch = true
		main.settings.menu_reduced_motion = false
		main._apply_settings()
		main.touch.refresh()
		stage = main.stage
		hero = main.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		await step(7)
		# Consumir los avisos de entrada mediante el ciclo normal. La muestra
		# focal no representa una partida completa ni desbloqueo simulado.
		await step(285)
		match phase:
			1: await _sample_dock()
			2: await _sample_tide()
			3: await _sample_branch()
		hero.controls.clear_virtual()
		await CLEANUP.flush(self)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		current_scene = null
		main.queue_free()
		paused = false
		await process_frame
		await step(3)
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	var expected: int = 8 if phases.size() == 3 else [3, 2, 3][requested - 1]
	print("MOMENTOS PANTANO: %d capturas reales, %d fallos, fauna activa" % [images, failures])
	quit(0 if failures == 0 and images == expected else 1)


func _save(name: String, condition: bool) -> void:
	if not check(condition and not hero.dead and hero.health == hero.maximum_health and not paused and is_zero_approx(hero.invulnerability)
		and hero.collision_mask == 5 and hero.foot_sensor.collision_mask == 64, name + ": momento físico con controles y fauna activos"):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output_dir.path_join(name + ".png")) == OK:
		images += 1
		print("CAPTURA ", name, " pie=", hero.position, " salud=", hero.health)
	else:
		failures += 1


func _trim_on(raft: ForestMovingPlatform, relative: float) -> void:
	var dx := raft.global_position.x + relative - hero.position.x
	hero.controls.set_virtual_axis(clampf((dx - hero.velocity.x * 0.075) / 33.0, -0.85, 0.85))


func _sample_dock() -> void:
	var dock := stage.get_meta(&"swamp_key_dock", null) as RootSwamp
	if not is_instance_valid(dock):
		check(false, "6-1 amarre no existe")
		return
	hero.respawn(dock.near_bank + Vector2(-85.0, -15.0))
	await step(14)
	if not await _board_root(dock):
		check(false, "6-1 no puede embarcar en la orilla")
		return
	for tick in 550:
		_trim_on(dock.raft, 62.0)
		await step(1)
		if dock.travel >= 0.92 and dock.raft.carries(hero):
			break
		if hero.dead:
			break
	await _save("6-1-tronco-acelerado-al-amarre", dock.travel >= 0.90 and dock.raft.carries(hero) and dock.heading > 0.0)
	for tick in 160:
		_trim_on(dock.raft, 55.0)
		await step(1)
		if dock.travel >= 0.998:
			break
	hero.controls.clear_virtual()
	var tree := dock.landing_root_rect
	if not await _land_on(dock.position.x + tree.position.x + 26.0, dock.position.y + tree.position.y, 24.0):
		check(false, "6-1 no aterriza en la raíz")
		return
	await step(4)
	await _save("6-1-pie-en-raiz-antes-de-llave", rides_floor(dock.landing_root) and dock.travel >= 0.90 and not stage.collected_keys.has(1))
	if await _climb_key(1):
		await _save("6-1-segunda-llave-conquistada", stage.collected_keys.has(1) and not hero.dead)
	else:
		check(false, "6-1 segunda llave no recogida desde la raíz")


func _sample_tide() -> void:
	var tide := stage.get_meta(&"swamp_tide_route", null) as Node2D
	if not is_instance_valid(tide):
		check(false, "6-2 falta la marea")
		return
	var raft: ForestMovingPlatform = tide.get("raft")
	hero.respawn(tide.position + Vector2(-86.0, -10.0))
	await step(12)
	# Asegúrate la pleamar mediante el gesto permitido desde una orilla.
	if bool(tide.get("low_tide")):
		hero.controls.set_virtual_action(&"crouch", true)
		await step(8)
		hero.controls.clear_virtual()
	for tick in 360:
		if float(tide.get("water_level")) < 22.0 and float(tide.get("travel")) < 0.02:
			break
		await step(1)
	if not await _navigate(tide.position.x - 26.0):
		check(false, "6-2 no se acerca a la orilla")
		return
	hero.controls.request_tap_jump()
	for tick in 160:
		_guide(raft.global_position.x - 20.0, 0.85)
		await step(1)
		if raft.carries(hero):
			break
		if hero.dead:
			break
	if not check(raft.carries(hero), "6-2 embarca antes de la marea"):
		return
	var lowering := false
	for tick in 800:
		_trim_on(raft, 0.0)
		await step(1)
		if not lowering and float(tide.get("water_level")) > 48.0 and float(tide.get("water_level")) < 107.0 and raft.carries(hero):
			lowering = true
			await _save("6-2-la-marea-baja-balsa-real", bool(tide.get("low_tide")) and raft.carries(hero))
		if float(tide.get("water_level")) >= 94.0 and raft.carries(hero):
			break
		if hero.dead:
			break
	if not lowering:
		check(false, "6-2 no se observó el descenso natural")
		return
	var exit_x := raft.global_position.x + raft.definition.width * 0.5 + 65.0
	if not await _navigate(exit_x) or not await _settle():
		check(false, "6-2 no deja la balsa a pie")
		return
	var index := int(stage.get_meta(&"swamp_mud_ambush_index", -1))
	if index < 0 or index >= stage.enemies.size():
		check(false, "6-2 no existe la plaza de emboscada")
		return
	var predator := stage.enemies[index]
	for tick in 170:
		# Diego permanece quieto a distancia real de reacción; no se llama
		# _advance_mud ni se altera la aparición. Agua y amenaza siguen vivas.
		if int(predator.get("mud_state")) == 1 and float(predator.get("entrance_progress")) > 0.84 and float(predator.get("entrance_progress")) < 0.97:
			var on_mud := false
			for floor: StaticBody2D in tide.get("_mud_bodies"):
				on_mud = on_mud or rides_floor(floor)
			await _save("6-2-vado-burbujea-depredador-emerge", on_mud and not raft.carries(hero) and int(predator.get("mud_warning_count")) > 0)
			return
		await step(1)
		if hero.dead:
			break
	check(false, "6-2 no se vio aviso de depredador tras pisar vado")


func _sample_branch() -> void:
	var crossing := stage.get_meta(&"swamp_course_gate", null) as RootSwamp
	if not is_instance_valid(crossing):
		check(false, "6-3 falta el cauce")
		return
	hero.respawn(crossing.near_bank + Vector2(-88.0, -10.0))
	await step(14)
	if not await _board_root(crossing):
		check(false, "6-3 no embarca")
		return
	for tick in 220:
		hero.controls.set_virtual_action(&"crouch", true)
		_trim_on(crossing.raft, 0.0)
		await step(1)
		if crossing.diverted:
			break
	if not check(crossing.diverted and crossing.raft.carries(hero), "6-3 acciona contrapeso desde la cubierta"):
		return
	await _save("6-3-contrapeso-abre-compuerta", crossing.diverted and crossing.gate_pressure > 0.90
		and crossing.raft.carries(hero) and hero.crouching)
	for tick in 800:
		hero.controls.set_virtual_action(&"crouch", false)
		_trim_on(crossing.raft, 64.0)
		await step(1)
		var distance := crossing.position.x + crossing.low_branch.position.x - hero.position.x
		if crossing.active_diverted and crossing._branch_hint and absf(crossing.speed) < 38.0 and distance > 34.0 and distance < 99.0 and not hero.crouching:
			await _save("6-3-freno-frente-a-rama-baja", crossing.raft.carries(hero))
			break
		if hero.dead:
			break
	for tick in 620:
		hero.controls.set_virtual_action(&"crouch", true)
		_trim_on(crossing.raft, 64.0)
		await step(1)
		var local_x := hero.position.x - crossing.position.x
		if crossing.active_diverted and hero.crouching and local_x > crossing.low_branch.position.x + 50.0 and local_x < crossing.low_branch.end.x - 30.0:
			await _save("6-3-por-debajo-real-agachado", crossing.raft.carries(hero) and not hero.can_stand())
			return
		if hero.dead:
			break
	check(false, "6-3 no pasó bajo la rama con el gesto")

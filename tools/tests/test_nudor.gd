extends "res://tools/tests/test_forest_route.gd"
## Contratos, ciclo completo y lanzamientos reales desde la mano de Diego.

var arena: ForestBossStage
var boss: NudorBoss
var wins: int = 0


func pulse(action: StringName, after: int = 30) -> void:
	hero.controls.set_virtual_action(action, true)
	await step(1)
	hero.controls.set_virtual_action(action, false)
	await step(after)


func wait_state(target: NudorBoss.State, maximum: int = 1100, after_cycle: int = -1) -> bool:
	for frame in maximum:
		if boss.state == target and boss.cycles > after_cycle:
			return true
		await step(1)
	return false


func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	var storage: String = "user://nudor-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(storage + ".json")
	check(not ForestAdventureCatalog.scene_for("world_01_boss", progress).is_empty(), "Nudor disponible con perfil nuevo")
	progress.record_completion("world_01_level_03", {})
	check(progress.is_completed("world_01_level_03") and not progress.is_completed("world_01_level_01")
		and not progress.is_completed("world_01_boss"), "Tener acceso no inventa victorias en el perfil")
	progress.record_completion("world_01_level_01", {})
	progress.record_completion("world_01_level_02", {})
	progress = LevelProgress.new(storage + ".json")
	check(not ForestAdventureCatalog.scene_for("world_01_boss", progress).is_empty(), "El guardado v1 conserva el acceso al encuentro")
	check(ForestAdventureCatalog.next_after("world_01_level_02", progress).ends_with("forest_level_03.tscn"), "Continuar desde 1-2 abre 1-3")
	check(ForestAdventureCatalog.next_after("world_01_level_03", progress).ends_with("forest_boss.tscn"), "Continuar desde 1-3 abre Nudor")
	var menu := ForestAdventureMenu.new()
	menu.progress = progress
	root.add_child(menu)
	for view in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
		root.size = view
		root.content_scale_size = view
		await step(4)
		check(menu.level_buttons.size() == 4 and menu.level_buttons[3].has_focus(), "Selector con cuatro destinos y foco en Nudor %s" % view)
		check(menu._panel.get_global_rect().end.y <= view.y and menu._panel.position.y >= 0, "Selector y salida dentro de pantalla %s" % view)
	menu.queue_free()
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await step(2)
	main = load("res://game/boot/forest_boss.tscn").instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	main.progress = progress
	stage = main.stage
	arena = stage as ForestBossStage
	hero = main.player
	boss = arena.boss
	boss.defeated.connect(func(): wins += 1)
	await step(10)
	check(arena.checkpoint_positions().is_empty() and arena.level_keys.is_empty(), "El claro no añade un cuarto farol ni otras tres llaves")
	check(arena.pine_stations.size() == 2 and not main._keys_card.visible, "Dos fuentes renovables y HUD de jefe")
	check(not boss.has_method("receive_stomp"), "Nudor no admite daño por pisotón")
	for view in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
		root.size = view
		root.content_scale_size = view
		await step(3)
		check(main._boss_label.get_global_rect().end.x <= view.x and main._boss_label.size.x >= 160, "HUD del jefe dentro de pantalla %s" % view)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var clock: float = boss.state_seconds
	paused = true
	await step(30)
	check(is_equal_approx(clock, boss.state_seconds), "Pausa congela el reloj del ataque")
	paused = false
	for pine in arena.pine_stations:
		pine.global_position = Vector2(-500, 900)
	await step(10)
	check(arena.pine_stations[0].state == ThrowableObject.State.FREE and arena.pine_stations[1].state == ThrowableObject.State.FREE, "Ambas piñas perdidas vuelven al claro")
	check(await wait_state(NudorBoss.State.SWEEP_WARNING) and boss.cycles == 0, "Primera acción anunciada")
	hero._die()
	main._resume()
	await step(3)
	check(not hero.dead and boss.state == NudorBoss.State.INTRO and boss.health == 1, "Reintento limpio")
	if not await _first_root():
		_finish()
		return
	var object := arena.object_stations[0]
	boss.receive_thrown_hit(object)
	check(boss.health == 1, "Objeto libre no daña")
	await pulse(&"grab_throw")
	check(hero.held_object == object, "Recogida real de una piña en la derecha")
	boss.receive_thrown_hit(object)
	check(boss.health == 1, "Objeto sostenido no daña")
	await pulse(&"grab_throw", 40)
	boss.receive_thrown_hit(object)
	check(boss.health == 0 and wins == 0 and boss.state == NudorBoss.State.HURT, "Una piña rompe el cierre sin victoria")
	if not await wait_state(NudorBoss.State.LURE, 100):
		check(false, "Segunda fase")
		_finish()
		return
	await _move(372)
	check(await wait_state(NudorBoss.State.SLAM_WARNING, 60), "Segunda horquilla opuesta")
	await _move(586)
	if not check(await wait_state(NudorBoss.State.SWING, 200), "Liana habilitada con ambas raíces"):
		_finish()
		return
	await pulse(&"jump", 18)
	for tick in 80:
		if hero.attached_vine != null:
			break
		await step(1)
	check(hero.attached_vine == boss.vine, "Agarre por proximidad real")
	await step(270)
	check(wins == 0 and boss.state == NudorBoss.State.SWING, "Colgarse sin empujar no gana")
	hero.controls.set_virtual_axis(1)
	check(await wait_state(NudorBoss.State.RELEASE, 380), "Balancearse a la derecha cierra el nudo")
	hero.controls.clear_virtual()
	await step(130)
	boss.skip_sequence()
	check(arena.completed and wins == 1 and hero.celebrating and hero.held_object == null, "Victoria única, manos vacías")
	check(progress.is_completed("world_01_boss") and hero.health == hero.maximum_health, "Victoria sin daños guardada")
	print("Duración Nudor: ", arena.seconds)
	_finish()


func _move(x: float) -> void:
	for frame in 260:
		if absf(hero.position.x - x) <= 5.0:
			break
		hero.controls.set_virtual_axis(clampf((x - hero.position.x) / 24.0, -1.0, 1.0))
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	await step(4)


func _first_root() -> bool:
	hero.controls.full_jump = true
	await _move(756)
	if not check(await wait_state(NudorBoss.State.SWEEP_WARNING, 260), "Llega a la horquilla y espera el barrido"):
		return false
	while boss.state == NudorBoss.State.SWEEP_WARNING and boss.state_seconds < 1.48:
		await step(1)
	await pulse(&"jump", 20)
	if not check(await wait_state(NudorBoss.State.SLAM_WARNING, 230), "Salta el barrido y fija la grieta"):
		return false
	var target := boss.slam_x
	await _move(868)
	check(is_equal_approx(target, boss.slam_x), "La grieta no sigue a Diego")
	if not check(await wait_state(NudorBoss.State.OPEN, 180) and boss.root_jammed and not boss.attack_bounds().has_area(),
			"Raíz encajada sin daño"):
		return false
	return true

extends SceneTree
## Visual verification of the three Obsidian Volcano crossings in actual
## campaign scenes. Local placements hold the same camera across revisions.
## Valve, piston, warning and break happen with real physics and controls.
## Run with a visible Compatibility display, --fixed-fps 60 and -- <dir>.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var output_dir: String
var failed := 0
var _reduced := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("Se necesita render Compatibility visible")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	output_dir = "user://volcan-refinado" if args.is_empty() else args[0]
	_reduced = "--reducido" in args
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir)) != OK:
		_fail("Carpeta de salida")
		quit(2)
		return
	seed(4526)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var book := CollectionProgress.new("user://volcan-refinado-%d" % OS.get_process_id())
	book.collected["world_01_level_01/leaf/310/551"] = {"level": "world_01_level_01", "kind": "leaf"}
	for phase in range(1, 4):
		var main: Node2D = (load("res://game/boot/campaign/world_08/level_%02d.tscn" % phase) as PackedScene).instantiate()
		main.collection_progress = book
		root.add_child(main)
		current_scene = main
		main.settings.menu_reduced_motion = _reduced
		main.settings.show_touch = true
		main._apply_settings()
		main.touch.refresh()
		var stage := main.stage as ForestStage
		var hero := main.player as DiegoPlayer
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(5)
		var bridges: Array = stage.get_meta(&"obsidian_tilting_bridges", [])
		if bridges.is_empty():
			_fail("Puentes 8-%d" % phase)
		elif phase == 1:
			await _sample_training(hero, bridges.front())
		elif phase == 2:
			await _sample_piston(hero, bridges.front())
		else:
			await _sample_sluice(hero, bridges.back())
		main.queue_free()
		await _ticks(4)
	await CLEANUP.flush(self)
	print("CAPTURAS DE VOLCÁN: %d fallos." % failed)
	quit(int(failed > 0))


func _sample_training(hero: DiegoPlayer, bridge: Node2D) -> void:
	var local_x := float(bridge.get("span")) * 0.39
	var at: Vector2 = bridge.call("surface_point", local_x)
	hero.respawn(at - Vector2(0, 27))
	const ACTION := "8-1-ensayo"
	for tick in 46:
		await physics_frame
		var tilt: float = bridge.call("angle_degrees")
		if tilt >= 13.0:
			await _save(ACTION)
			return
	_fail(ACTION)


func _sample_piston(hero: DiegoPlayer, bridge: Node2D) -> void:
	var route: Node2D = bridge.get_meta(&"volcan_route")
	var piston: AnimatableBody2D = route.get("piston")
	var dock: Vector2 = route.get("piston_dock")
	var took_warning := false
	hero.respawn(dock - Vector2(0, 27))
	for tick in 200:
		await physics_frame
		var chamber := float(route.get("steam_clock"))
		if not took_warning and chamber >= 1.17:
			took_warning = true
			if _reduced and not bool(route.get("_reduced_motion")):
				_fail("8-2: no se aplicó movimiento reducido al escape")
			await _save("8-2-vapor-aviso")
		if took_warning and _on(hero, piston) and piston.position.y < dock.y - 143.0:
			await _save("8-2-vapor-arriba")
			return
	_fail("8-2-vapor: transporte físico en el pistón")


func _sample_sluice(hero: DiegoPlayer, bridge: Node2D) -> void:
	var route: Node2D = bridge.get_meta(&"volcan_route")
	var crossing: Node2D = route.get("crossing")
	var valve: Vector2 = crossing.call("valve_position", 1)
	hero.respawn(valve)
	await _ticks(12)
	await _save("8-3-valvula-cerrada")
	hero.controls.set_virtual_action(&"crouch", true)
	await _ticks(64)
	hero.controls.clear_virtual()
	if not bool(crossing.call("settled")):
		_fail("8-3-válvula: modo frío por mando real")
		return
	await _save("8-3-valvula-fria")
	bridge.call("reset_bridge")
	await _ticks(3)
	var local_x := float(bridge.get("span")) * 0.34
	var at: Vector2 = bridge.call("surface_point", local_x)
	var deck: AnimatableBody2D = bridge.get("deck_body")
	hero.respawn(at - Vector2(0, 27))
	for tick in 35:
		await physics_frame
		if _on(hero, deck):
			break
	if not _on(hero, deck):
		_fail("8-3: contacto físico con el segundo puente")
		return
	var was_warned := false
	for tick in 200:
		var here := deck.to_local(hero.global_position).x
		hero.controls.set_virtual_axis(clampf((local_x - here) * 0.070, -0.8, 0.8))
		await physics_frame
		if not was_warned and bridge.get("warning_progress") >= 0.44:
			was_warned = true
			await _save("8-3-anclaje-aviso")
			if _reduced:
				await _pause_with_warning(bridge, deck)
		if was_warned and bridge.get("anchor_broken"):
			await _ticks(3)
			await _save("8-3-anclaje-rotura")
			hero.controls.clear_virtual()
			return
	hero.controls.clear_virtual()
	_fail("8-3: aviso y rotura por carga mantenida")


func _pause_with_warning(bridge: Node2D, deck: AnimatableBody2D) -> void:
	if not bool(bridge.get("reduced_motion")):
		_fail("8-3: no se aplicó movimiento reducido al puente")
		return
	var angle := deck.rotation
	var warning := float(bridge.get("warning_progress"))
	paused = true
	await _ticks(9)
	# Soltar la pausa tras el paso de física, como una interacción de menú.
	await process_frame
	paused = false
	if not is_equal_approx(angle, deck.rotation) or not is_equal_approx(warning, float(bridge.get("warning_progress"))):
		_fail("8-3: se movió el tablero o el aviso durante pausa")
	else:
		print("PAUSA · tablero y aviso congelados con movimiento reducido; el anclaje continúa después")


func _on(hero: DiegoPlayer, body: PhysicsBody2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() == body:
			return true
	return false


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_webp(output_dir.path_join(name + ".webp"), true, 0.88) != OK:
		_fail(name)
	else:
		print("CAPTURA · %s" % name)


func _fail(label: String) -> void:
	failed += 1
	push_error(label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

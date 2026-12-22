extends SceneTree
## Illustrates near-camera effects in the real world scenes, not a full traversal.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var output_dir: String
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(640, 360) if args.has("--phone") else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	output_dir = "user://ice-gameplay" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	var collections := CollectionProgress.new("user://ice-gameplay-preview-%d" % OS.get_process_id())
	for phase in range(1, 4):
		var main: Node2D = (load("res://game/boot/campaign/world_04/level_%02d.tscn" % phase) as PackedScene).instantiate()
		main.collection_progress = collections
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		main.settings.menu_reduced_motion = false
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(5)
		var course := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
		if course == null:
			failed += 1
			main.queue_free()
			await _ticks(4)
			continue
		if phase == 1:
			await _run_trail(hero, course)
		elif phase == 2:
			await _run_icicles(hero, course)
		else:
			await _run_cornice(hero, course)
		main.queue_free()
		await _ticks(4)
	await CLEANUP.flush(self)
	print("CAPTURAS DE CUMBRES: %d fallos." % failed)
	quit(int(failed > 0))


func _run_trail(hero: DiegoPlayer, course: IcePeaksRuns) -> void:
	var bank := course.bank
	var art := course.get_node("IceSpeedArt")
	await _ticks(285)
	hero.respawn(bank.position - Vector2(220, 0))
	await _ticks(6)
	hero.controls.set_virtual_axis(1.0)
	var recorded := false
	var downhill := false
	for index in 200:
		await physics_frame
		# Capture a physical foot trail, not a manually drawn streak.
		if not recorded and hero.position.x > bank.position.x and float(art.get("_strength")) > 0.40 and art.get("_wake").size() >= 5:
			await _save("4-1-estela")
			recorded = true
		if not downhill and hero.is_on_floor() and hero.position.x > bank.position.x + 82.0 and hero.position.x < bank.position.x + 105.0:
			await _save("4-1-bajada")
			downhill = true
		if hero.is_on_floor() and hero.position.x > bank.position.x + bank.lip_x + 38.0:
			hero.controls.set_virtual_action(&"jump", true)
			await _ticks(12)
			hero.controls.set_virtual_action(&"jump", false)
			await _save("4-1-salto")
			break
	if not recorded:
		failed += 1
	hero.controls.clear_virtual()
	var main := current_scene
	main.settings.menu_reduced_motion = true
	hero.respawn(bank.position - Vector2(260, 0))
	await _ticks(6)
	hero.controls.set_virtual_axis(1.0)
	for i in 66:
		await physics_frame
		if hero.position.x > bank.position.x - 62.0 and not is_zero_approx(float(art.get("_compact_direction"))):
			await _save("4-1-estela-reducida")
			break
	hero.controls.clear_virtual()
	main.settings.menu_reduced_motion = false


func _run_icicles(hero: DiegoPlayer, course: IcePeaksRuns) -> void:
	var alcove: Node2D = course.alcoves[2]
	hero.respawn(alcove.position - Vector2(253, 0))
	await _ticks(6)
	var warned := false
	for index in 210:
		await physics_frame
		if not warned and alcove.state == 1 and alcove.elapsed >= 0.38:
			await _save("4-2-goteo")
			warned = true
		if alcove.state == 2 and alcove.elapsed >= 0.22:
			await _save("4-2-caida")
			hero.controls.clear_virtual()
			return
	failed += 1
	hero.controls.clear_virtual()


func _run_cornice(hero: DiegoPlayer, course: IcePeaksRuns) -> void:
	var edge := course.cornices[0]
	hero.respawn(edge.position + Vector2(edge.high.position.x + 82, edge.high.position.y - 3))
	await _ticks(5)
	hero.controls.set_virtual_axis(1.0)
	for index in 112:
		await physics_frame
		if edge.state == 2 and edge.elapsed > 0.88:
			await _save("4-3-fractura")
			hero.controls.clear_virtual()
			await _run_shuttle(hero, edge)
			return
	failed += 1
	hero.controls.clear_virtual()


func _run_shuttle(hero: DiegoPlayer, edge: Node2D) -> void:
	edge.reset_for_respawn(Vector2.ZERO)
	hero.controls.automatic_run = false
	hero.respawn(edge.position + Vector2(edge.high.end.x - 132.0, edge.high.position.y - 2.0))
	await _ticks(23)
	await _save("4-3-eleccion")
	# La muestra estática anterior consumió parte del aviso. Reiniciar
	# aquí reproduce un embarque con su ventana habitual.
	edge.reset_for_respawn(Vector2.ZERO)
	hero.respawn(edge.position + Vector2(edge.high.end.x - 132.0, edge.high.position.y - 2.0))
	hero.controls.full_jump = false
	await _ticks(10)
	var home: Vector2 = edge.shuttle_docks[0]
	var jumped := false
	for i in 310:
		var local: Vector2 = edge.to_local(hero.global_position)
		if not jumped:
			hero.controls.set_virtual_axis(1.0)
			if hero.is_on_floor() and local.x >= edge.high.end.x - 36.0:
				hero.controls.request_tap_jump()
				jumped = true
		elif edge.shuttle_at_home():
			hero.controls.set_virtual_axis(clampf((home.x - local.x) / 37.0 - hero.velocity.x / 390.0, -1.0, 1.0))
		else:
			hero.controls.clear_virtual()
		await physics_frame
		if edge.shuttle.position.x - home.x > 86.0 and hero.is_on_floor():
			await _save("4-3-transbordador")
			hero.controls.clear_virtual()
			return
	hero.controls.clear_virtual()
	failed += 1
	push_error("Diego no alcanzó el transbordador de la prueba visual")


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_jpg(output_dir.path_join(name + ".jpg"), 0.88) != OK:
		failed += 1
		push_error("No se guardó %s" % name)
	else:
		print("CAPTURA · %s" % name)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

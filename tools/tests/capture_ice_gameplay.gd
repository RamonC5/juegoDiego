extends SceneTree
## Illustrates near-camera effects in the real world scenes, not a full traversal.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var output_dir: String
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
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
	for index in 200:
		await physics_frame
		# Capture a physical foot trail, not a manually drawn streak.
		if not recorded and hero.position.x > bank.position.x and float(art.get("_strength")) > 0.40 and art.get("_wake").size() >= 5:
			await _save("4-1-estela")
			recorded = true
		if hero.is_on_floor() and hero.position.x > bank.position.x + bank.lip_x + 38.0:
			hero.controls.set_virtual_action(&"jump", true)
			await _ticks(12)
			hero.controls.set_virtual_action(&"jump", false)
			await _save("4-1-salto")
			break
	if not recorded:
		failed += 1
	hero.controls.clear_virtual()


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
			return
	failed += 1
	hero.controls.clear_virtual()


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

extends SceneTree
## Frames from the real scenes with local staging near each mechanic.
## These captures do not certify a complete traversal.

const STORY := preload("res://game/features/story/campaign_story.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var output_dir: String
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	output_dir = "user://forest-gameplay" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	# Se comparan los mecanismos en una sesión que ya vio el prólogo.
	STORY.introduction_seen = true
	var collections := CollectionProgress.new("user://forest-gameplay-preview-%d" % OS.get_process_id())
	var progress := LevelProgress.new("user://forest-gameplay-progress-%d" % OS.get_process_id())
	for phase in range(1, 4):
		var id := "world_01_level_%02d" % phase
		var path := ForestAdventureCatalog.scene_for(id, progress)
		var main: Node2D = (load(path) as PackedScene).instantiate()
		main.collection_progress = collections
		root.add_child(main)
		current_scene = main
		main.settings.show_touch = true
		main.settings.menu_reduced_motion = false
		main._apply_settings()
		main.touch.refresh()
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		hero.controls.full_jump = true
		for enemy: ForestEnemy in stage.enemies:
			if phase == 2 and enemy.kind == "bananeco":
				continue
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(7)
		var route: Node2D = stage.get_node_or_null("ForestSpringRoute")
		if route == null:
			_miss(id)
		elif phase == 1:
			await _branch(hero, route.branches[0])
		elif phase == 2:
			await _fruit(hero, stage, route.branches[0])
		else:
			await _bird(hero, stage, route.branches[1])
		main.queue_free()
		await _ticks(4)
	await CLEANUP.flush(self)
	print("CAPTURAS DE BOSQUE: %d fallos." % failed)
	quit(int(failed > 0))


func _branch(hero: DiegoPlayer, branch: ForestSpringBranch) -> void:
	# La cámara conserva sus parámetros de juego. Dejamos expirar la señal
	# de historia antes de encuadrar el ejercicio de timing.
	hero.respawn(Vector2(branch.rest_position.x - 143.0, 600.0))
	await _ticks(296)
	hero.respawn(Vector2(branch.rest_position.x, 600.0))
	await _ticks(7)
	await _press(hero, &"jump")
	for tick in 95:
		await physics_frame
		if branch.carries(hero) and branch.recovery_open():
			await _save("1-1-rama")
			await _press(hero, &"jump")
			if hero.velocity.y > -900:
				_miss("impulso 1-1")
				return
			await _ticks(14)
			await _save("1-1-impulso")
			return
	_miss("ventana de recuperación 1-1")


func _fruit(hero: DiegoPlayer, stage: ForestStage, approach: ForestSpringBranch) -> void:
	var mount := stage.forest_ride_mount
	var fruit: Node2D = stage.get_meta(&"ramon_high_fruit", null)
	if mount == null or fruit == null:
		_miss("montura y fruto 1-2")
		return
	hero.respawn(mount.position - Vector2(26.0, 0.0))
	await _ticks(8)
	await _press(hero, &"grab_throw")
	await _ticks(8)
	if mount.rider != hero:
		_miss("monta en Ramón")
		return
	hero.global_position = approach.rest_position + Vector2(30.0, -38.0)
	hero.facing = 1.0
	hero.velocity = Vector2.ZERO
	await _ticks(20)
	var main := stage.get_parent()
	main.settings.classic_touch = true
	main.settings.left_handed = true
	main.touch.refresh()
	_save("1-2-fruto-tensado")
	var jump: Vector2 = main.touch.control_rect(&"jump").get_center()
	_touch(jump, true)
	await _ticks(4)
	_touch(jump, false)
	_touch(Vector2(335, 420), true)
	_touch(Vector2(335, 420), false)
	for tick in 44:
		await physics_frame
		if not bool(fruit.get("active")):
			await _ticks(14)
			await _save("1-2-fruto")
			return
	_miss("lengua y rama 1-2")


func _bird(hero: DiegoPlayer, stage: ForestStage, branch: ForestSpringBranch) -> void:
	var cross: Node2D = stage.get_meta(&"forest_canopy_crossing", null)
	if cross == null:
		_miss("cruce 1-3")
		return
	hero.respawn(branch.rest_position - Vector2(0, 15))
	await _ticks(8)
	for i in 145:
		await physics_frame
		if int(cross.get("state")) == 1 and float(cross.get("elapsed")) > 0.45:
			await _save("1-3-sombra")
			break
		if i == 144:
			_miss("aviso 1-3")
			return
	for i in 78:
		await physics_frame
		if int(cross.get("state")) == 2 and float(cross.get("elapsed")) > 0.25:
			await _save("1-3-vuelo")
			await _net_landing(hero, cross)
			return
	_miss("vuelo 1-3")


func _net_landing(hero: DiegoPlayer, cross: Node2D) -> void:
	# Set up a short fall below the vine; only a real net contact saves the frame.
	hero.respawn(cross.position + Vector2(654, 453))
	for i in 45:
		await physics_frame
		for j in hero.get_slide_collision_count():
			if hero.get_slide_collision(j).get_collider() == cross.get("net"):
				await _save("1-3-red")
				return
	_miss("contacto con la red 1-3")


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 1
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _press(hero: DiegoPlayer, action: StringName) -> void:
	hero.controls.set_virtual_action(action, true)
	await _ticks(1)
	hero.controls.set_virtual_action(action, false)
	await _ticks(1)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_jpg(output_dir.path_join(name + ".jpg"), 0.86) != OK:
		_miss(name)
	else:
		print("CAPTURA · " + name)


func _miss(label: String) -> void:
	failed += 1
	push_error("No se confirmó " + label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

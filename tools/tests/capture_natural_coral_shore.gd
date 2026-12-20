extends SceneTree
## Captura de revisión del nado y de la playa real, no se usa como prueba física.
## DISPLAY=... godot --rendering-method gl_compatibility --audio-driver Dummy
##   --fixed-fps 60 --path . -s res://tools/tests/capture_natural_coral_shore.gd
## SUPER_DIEGO_CORAL_CAPTURE_DIR permite guardar fuera del proyecto.
const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const FINGER := 5
var hero: Node2D
var game: Node2D
var frame_index: int
var sample_tick: int
var destination: String
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://captura-mar-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	var selector: Control = load("res://game/boot/coral_adventures.tscn").instantiate()
	selector.progress = progress
	root.add_child(selector)
	current_scene = selector
	await _advance(4, false)
	var adventure := clampi(int(OS.get_environment("SUPER_DIEGO_CORAL_CAPTURE_LEVEL")), 1, 3)
	if adventure > 1:
		for i in range(1, adventure):
			progress.record_completion("world_02_level_%02d" % i, {})
		# La lista se construye al entrar, no cambia al preparar los guardados.
		selector.level_buttons[adventure - 1].disabled = false
	selector.level_buttons[adventure - 1].pressed.emit()
	await _advance(10, false)
	game = current_scene as Node2D
	if game == null:
		quit(1)
		return
	var stage: Node2D = game.stage
	hero = game.player
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	var ocean: CoralWater = stage.ocean_paths[0]
	var shore := ocean.position.x
	destination = OS.get_environment("SUPER_DIEGO_CORAL_CAPTURE_DIR")
	if destination.is_empty():
		destination = "res://art/levels/costa_de_coral/shore_preview"
	DirAccess.make_dir_recursive_absolute(destination)
	game._reward_toast.hide()
	# Oculta solamente el dibujo de la guía táctil en la captura.
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = true
	game.touch.refresh()
	game.touch.modulate.a = 0.0
	hero.respawn(Vector2(shore - 285, 600))
	var contact := Vector2(945, 350)
	await _advance(14)
	_touch(contact, true)
	var swum := false
	var waded := false
	for i in 350:
		_drag(contact + Vector2(58, 0))
		await _advance(1)
		waded = waded or (not hero.controls.swimming and hero._wade_depth > 0.1)
		if hero.swim_water == ocean and hero.position.x > shore + 628.0:
			swum = true
			break
	# Se filma un descenso voluntario y el ascenso continuo posterior.
	for i in 250:
		_steer(Vector2.DOWN)
		await _advance(1)
		if hero.position.y >= 1228.0:
			break
	for i in 165:
		_steer(Vector2.UP)
		await _advance(1)
		if hero.position.y <= 727.0:
			break
	var returned := false
	for i in 340:
		if hero.controls.swimming:
			_steer(Vector2.LEFT)
		else:
			_drag(contact + Vector2(-81, 0))
		await _advance(1)
		if hero.position.x < shore - 47.0 and not hero.controls.swimming and hero.is_on_floor():
			returned = true
			break
	_touch(contact + Vector2(-81, 0), false)
	await _advance(19)
	print("CAPTURA COSTA: vadeo=", waded, " nado=", swum, " regreso=", returned)
	game.queue_free()
	game = null
	await _advance(3, false)
	await AUDIO_CLEANUP.flush(self)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	quit(0 if not failed and waded and swum and returned else 1)


func _advance(count: int, record: bool = true) -> void:
	for i in count:
		await physics_frame
		await process_frame
		if not record:
			continue
		sample_tick += 1
		if sample_tick % 4 != 0:
			continue
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame != null:
			frame.resize(960, 540, Image.INTERPOLATE_BILINEAR)
		if frame == null or frame.save_png("%s/%05d.png" % [destination, frame_index]) != OK:
			failed = true
		frame_index += 1


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = FINGER
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _steer(direction: Vector2) -> void:
	var center: Vector2 = game.touch._pointers[FINGER].origin
	_drag(center + direction * float(game.touch._travel) * 0.96)


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = FINGER
	event.position = at
	root.push_input(event, true)

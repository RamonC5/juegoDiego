extends SceneTree
## Físicamente idénticos: cada traza nace en su propia aventura real,
## repite los mismos mandos, con el rig antiguo y el de vuelo de V8.
## Fauna desconectada aquí únicamente para aislar presentación/movimiento;
## las pruebas de recorrido y fauna se ejecutan por separado.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	_run.call_deferred()


func _run() -> void:
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	root.size = Vector2i(640, 360) if OS.get_environment("SUPER_DIEGO_FLIGHT_COMPACT") == "1" else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	for phase in range(1, 4):
		var id := "world_07_level_%02d" % phase
		for direction in [-1, 1]:
			var a := await _trace(id, float(direction), false)
			var b := await _trace(id, float(direction), true)
			var identical := a.size() == b.size()
			var error := 0.0
			var visible := 0
			var opened := 0
			var folded := 0
			var rising := 0
			for i in mini(a.size(), b.size()):
				var legacy: Dictionary = a[i]
				var modern: Dictionary = b[i]
				error = maxf(error, maxf(legacy.at.distance_to(modern.at), legacy.velocity.distance_to(modern.velocity)))
				identical = identical and legacy.state == modern.state and legacy.opened == modern.opened \
					and legacy.health == modern.health and legacy.jumps == modern.jumps \
					and legacy.capsule == modern.capsule and legacy.sensor == modern.sensor \
					and is_equal_approx(legacy.lift, modern.lift) and is_equal_approx(legacy.force, modern.force)
				opened += int(modern.opened)
				visible += int(modern.modern)
				folded += int(not modern.opened and i > 0)
				rising += int(modern.lift > 0.4 and modern.velocity.y < -34.0)
			var label := "%s signo %d" % [id, direction]
			_check(identical and error <= 0.001, label + ": mismos estados, colisiones y trayectorias (%d muestras; error %.4fpx)" % [b.size(), error])
			_check(visible > 12 and visible <= opened and folded > 5, label + ": despliegue y repliegue reales (%d/%d/%d; ascenso %d)" % [visible, opened, folded, rising])
	print("PARAPENTE V8 FÍSICA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures != 0))


func _trace(id: String, direction: float, modern: bool) -> Array[Dictionary]:
	var user_path := "user://flight-v8-physics-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(user_path)
	var scene := ForestAdventureCatalog.scene_for(id, progress, true)
	var main := (load(scene) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(user_path + ".collection")
	root.add_child(main)
	current_scene = main
	var stage: ForestStage = main.stage
	var hero: DiegoPlayer = main.player
	var course: Node = stage.get_node("SkyFlightCourse")
	course._adventure_flight_art = modern
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await _tick(3)
	var gap: Vector2 = course.crossings[0]
	var site := Vector2(gap.x - 55.0 if direction > 0.0 else gap.y + 55.0, 600.0)
	hero.respawn(site)
	await _tick(7)
	hero.controls.set_virtual_axis(direction)
	hero.controls.touch_jump_held = true
	hero.controls.request_tap_jump()
	var ticks := Engine.physics_ticks_per_second
	var samples: Array[Dictionary] = []
	for i in roundi(3.0 * ticks):
		if i == roundi(0.55 * ticks):
			hero.controls.set_virtual_axis(-direction)
		if i == roundi(0.86 * ticks):
			hero.controls.set_virtual_axis(direction)
		if i == roundi(1.13 * ticks):
			hero.controls.set_virtual_action(&"grab_throw", true)
		if i == roundi(1.23 * ticks):
			hero.controls.set_virtual_action(&"grab_throw", false)
		if i == roundi(1.7 * ticks):
			hero.controls.touch_jump_held = false
		if i == roundi(1.98 * ticks):
			hero.controls.touch_jump_held = true
		await _tick(1)
		samples.append({"at": hero.position, "velocity": hero.velocity, "health": hero.health,
			"jumps": hero.jumps_used, "state": hero.motion_state, "opened": course.opened,
			"lift": course.lift, "force": course.storm_force, "modern": hero.paraglider_realistic,
			"capsule": hero.body_collision.transform, "sensor": hero.foot_sensor.transform})
		if hero.dead:
			break
	await AUDIO.flush(self)
	main.queue_free()
	await _tick(3)
	for suffix in ["", ".bak", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(user_path + suffix)
	return samples


func _tick(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

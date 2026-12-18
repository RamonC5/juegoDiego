extends SceneTree
## Entradas/salidas del primer mar de cada aventura, en los dos sentidos.
## Sin combate para poder medir cada transición sin desviarse ni saltar.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var filename := "user://natural-shore-%d.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(filename)
	for part in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + part, {})
	for number in range(1, 4):
		var id := "world_02_level_%02d" % number
		var selector: Control = load("res://game/boot/coral_adventures.tscn").instantiate()
		selector.progress = progress
		root.add_child(selector)
		current_scene = selector
		await _step(3)
		selector.level_buttons[number - 1].pressed.emit()
		await _step(8)
		var game := current_scene as Node2D
		if not _check(game != null and game.stage.DEFINITION.level_id == id, id + ": selector de campaña real"):
			break
		var stage: Node2D = game.stage
		var hero: Node2D = game.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var water: CoralWater = stage.ocean_paths[0]
		# La configuración persistida de otras pruebas no debe decidir qué
		# modo se comprueba: la vuelta tiene que funcionar a ambas velocidades.
		for automatic: bool in [true, false]:
			hero.controls.automatic_run = automatic
			for direction: float in [1.0, -1.0]:
				await _shore_cross(hero, water, direction, id, automatic)
		var vents := 0
		var sluices := 0
		var nets := 0
		for pool: CoralWater in stage.ocean_paths:
			for vent in pool.vents:
				vents += 1
				var x := pool.position.x + vent.x
				var y := vent.y - 85.0
				pool._time = 3.5 - vent.w
				var quiet := pool.vertical_current_at(x, y)
				pool._time = 1.65 - vent.w
				var lift := pool.vertical_current_at(x, y)
				_check(lift < quiet - 43.0 and absf(pool.vertical_current_at(x, y - 245.0) - quiet) < 1.0,
					id + ": el respiradero solo eleva al burbujear, y solo junto a la roca")
			var shelters := pool.wake_shelters.duplicate()
			for shelter: Vector4 in shelters:
				nets += 1
				pool.wake_shelters.clear()
				var center := pool.position.x + shelter.x
				var direction := signf(pool.current_at(shelter.y, center))
				var leeward := center + 94.0 * direction
				var regular := pool.current_at(shelter.y, leeward)
				var upstream := pool.current_at(shelter.y, center - 94.0 * direction)
				pool.wake_shelters.assign(shelters)
				_check(absf(pool.current_at(shelter.y, leeward)) < absf(regular) * 0.42
					and is_equal_approx(pool.current_at(shelter.y, center - 94.0 * direction), upstream),
					id + ": la red calma la corriente solo a su abrigo")
			for outlet in pool.outlets:
				sluices += 1
				var x := pool.position.x + outlet.x + 45.0 * outlet.z
				pool._time = 3.5 - outlet.w
				var quiet := pool.current_at(outlet.y, x)
				var off_lane := pool.current_at(outlet.y + 105.0, x)
				pool._time = 1.65 - outlet.w
				_check((pool.current_at(outlet.y, x) - quiet) * outlet.z > 28.0
					and is_equal_approx(pool.current_at(outlet.y + 105.0, x), off_lane),
					id + ": la esclusa emite en un carril y deja otro sin empuje")
		var habitat: StringName = [&"anchor", &"nets", &"sluice"][number - 1]
		_check(stage.ocean_passages.any(func(pass_info: Dictionary): return pass_info.habitat == habitat)
			and vents > 0 and (number != 3 or sluices > 0) and (number != 2 or nets > 0), id + ": elementos de oficio y respiraderos en escena")
		_check(stage.get_children().any(func(node: Node): return String(node.name).begins_with("SandShelf")),
			id + ": los canales conservados incluyen una punta de arena con colisión")
		await AUDIO_CLEANUP.flush(self)
		game.queue_free()
		paused = false
		await _step(4)
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(filename + suffix):
			DirAccess.remove_absolute(filename + suffix)
	print("ORILLAS DE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _shore_cross(hero: Node2D, water: CoralWater, toward: float, id: String, automatic: bool) -> void:
	var shore := water.position.x + (water.width if toward < 0.0 else 0.0)
	var label := "%s %s (%s)" % [id, "oeste" if toward > 0.0 else "este",
		"correr" if automatic else "andar"]
	hero.respawn(Vector2(shore - 42.0 * toward, 600.0))
	await _step(5)
	var dry: bool = not hero.controls.swimming
	var wade_in := false
	for i in 145:
		hero.controls.set_virtual_axis(toward)
		await _step(1)
		wade_in = wade_in or (not hero.controls.swimming and hero._wade_depth > 0.11)
		if hero.swim_water == water and absf(hero.position.x - shore) > water.shore_width * 0.64:
			break
	_check(dry and wade_in and hero.swim_water == water, label + ": camina, vadea y nada sin saltar")
	var previous_y: float = hero.position.y
	var wade_out := false
	var stride := 0.0
	for i in 200:
		hero.controls.set_virtual_axis(-toward)
		await _step(1)
		wade_out = wade_out or (not hero.controls.swimming and hero._wade_depth > 0.07)
		stride = maxf(stride, absf(hero.position.y - previous_y))
		previous_y = hero.position.y
		if (hero.position.x - shore) * toward < -35.0:
			break
	_check(wade_out and not hero.controls.swimming and hero.is_on_floor()
		and (hero.position.x - shore) * toward < -35.0
		and absf(hero.position.y - 600.0) < 4.0 and stride < 12.0,
		label + ": vuelve a tierra por poca profundidad, sin salto ni teletransporte · %s" % hero.position)
	hero.controls.clear_virtual()


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok

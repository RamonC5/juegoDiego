extends SceneTree
## Usa el catálogo de aventuras, la geometría y los pasajeros de producción.
## Resitúa sobre el vehículo para aislar su manejo de los enemigos.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://highland-transport-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for unlocked in range(1, 8):
		var prefix := "world_%02d_" % unlocked
		progress.record_completion(prefix + "boss", {})
		for number in [1, 2, 3]:
			progress.record_completion(prefix + "level_%02d" % number, {})
	for world in [4, 7, 8]:
		for level in [1, 2, 3]:
			var id := "world_%02d_level_%02d" % [world, level]
			var selector: ForestAdventureMenu = (load("res://game/boot/campaign/world_%02d/menu.tscn" % world) as PackedScene).instantiate()
			selector.progress = progress
			root.add_child(selector)
			current_scene = selector
			await _step(5)
			if not _check(not selector.level_buttons[level - 1].disabled, id + ": el selector ofrece la escena"):
				selector.queue_free()
				await _step(4)
				continue
			selector.level_buttons[level - 1].pressed.emit()
			await _step(10)
			var main := current_scene as Node2D
			if not _check(is_instance_valid(main) and main.stage.DEFINITION.level_id == id,
					id + ": el selector abre la aventura real"):
				break
			var collection := CollectionProgress.new(scratch + ".collection")
			collection.register_level(id, main.stage.collection_progress._manifests.get(id, {}))
			main.stage.collection_progress = collection
			var stage: ForestStage = main.stage
			var hero: DiegoPlayer = main.player
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			hero.invulnerability = 10.0
			if world == 4:
				# El transbordador de cañón se retiró al convertirlo en pista.
				# test_ice_descents cubre saltos, colisiones y retorno con toques.
				var run := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
				_check(run != null and not run.descents.is_empty() and run.snow_bays.size() == 4,
					id + ": los descensos sustituyen los transbordadores de cañón")
				await AUDIO_CLEANUP.flush(self)
				main.queue_free()
				await _step(3)
				progress.record_completion(id, {})
				continue
			var active: Array[ForestMovingPlatform] = []
			for platform in stage.moving_platforms:
				if platform.visible and platform.get("profile") not in [null, &""]:
					active.append(platform)
			if _check(not active.is_empty(), id + ": el catálogo tiene transporte nativo jugable"):
				var transport := active[0]
				await _mechanic(hero, transport, world, id)
				var frozen := transport.position
				paused = true
				await _step(10)
				_check(transport.position.is_equal_approx(frozen), id + ": el vehículo se congela con la pausa")
				paused = false
				transport.reset_cycle()
				await _step(2)
				_check(transport.position.distance_to(transport.definition.start_position) < 1.0,
					id + ": el rearme deja libre el embarque original")
			await AUDIO_CLEANUP.flush(self)
			main.queue_free()
			await _step(3)
			progress.record_completion(id, {})
	for suffix in ["", ".bak", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PLATAFORMAS DEL HIELO, CIELO Y VOLCÁN: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _mechanic(hero: DiegoPlayer, transport: ForestMovingPlatform, world: int, id: String) -> void:
	transport.reset_cycle()
	if world == 4:
		var low := transport.definition.start_position
		await _step(85)
		_check(transport.position.is_equal_approx(low) and is_zero_approx(transport.get("charge")),
			id + ": el trineo espera sin peso")
		await _board(hero, transport, 0.0)
		var started := transport.position
		var carried := false
		for i in 95:
			await _step(1)
			carried = carried or (transport.carries(hero) and transport.position.distance_to(started) > 40.0)
			if carried:
				break
		_check(carried and transport.get("charge") > 0.95, id + ": aterrizar carga la placa y arranca el trineo")
	elif world == 7:
		var course := signf(transport.definition.end_position.x - transport.definition.start_position.x)
		await _board(hero, transport, 0.0)
		transport.elapsed = transport.definition.stop_seconds
		await _step(58)
		var lower := transport.position
		transport.reset_cycle()
		await _step(2)
		await _board(hero, transport, transport.definition.width * 0.36 * course)
		await _step(16)
		transport.elapsed = transport.definition.stop_seconds
		await _step(58)
		var higher := transport.position
		var carried := transport.carries(hero)
		_check(absf(lower.x - higher.x) < 3.0 and lower.y - higher.y > 32.0 and carried,
			"%s: templar la vela eleva el apoyo sin acelerar (%.0f → %.0f)" % [id, lower.y, higher.y])
		var arrived := false
		for i in 270:
			await _step(1)
			if transport.position.distance_to(transport.definition.end_position) < 2.0:
				arrived = true
				break
		_check(arrived, id + ": la vela se recoge a la cota del siguiente muelle")

	else:
		var slow := INF
		var fast := 0.0
		var moved := false
		var start := transport.position
		for i in 310:
			await _step(1)
			var drive: float = transport.get("drive")
			slow = minf(slow, drive)
			fast = maxf(fast, drive)
			moved = moved or transport.position.distance_to(start) > 40.0
			if slow < 0.55 and fast > 1.7 and moved:
				break
		_check(slow < 0.55 and fast > 1.7 and moved,
			"%s: el pistón alterna respiro y avance por presión (%.2f/%.2f)" % [id, slow, fast])
		transport.reset_cycle()
		await _step(2)
		await _board(hero, transport, 0.0)
		var hp := hero.health
		hero.controls.set_virtual_action(&"crouch", true)
		await _step(33)
		_check(hero.crouching and hero.health == hp and transport.get("charge") > 0.9 and transport.carries(hero),
			id + ": el peso al agacharse abre el regulador desde el apoyo seguro")
		hero.controls.clear_virtual()


func _board(hero: DiegoPlayer, transport: ForestMovingPlatform, offset: float) -> void:
	hero.respawn(transport.position + Vector2(offset, -13.0))
	hero.controls.clear_virtual()
	await _step(10)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok

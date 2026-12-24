extends SceneTree
## Ensayo focal de los campos vectoriales V9 en las escenas reales. Se
## aíslan los enemigos, no la física del piloto ni la geometría. Control
## táctil real, con arrastre clásico y pulgar de Salto; sin alterar la
## trayectoria después de colocar el punto de partida del ensayo.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const WIND := preload("res://game/features/levels/biomes/sky_vector_wind.gd")
var checks := 0
var failures := 0
var tick_rate := 60
var compact := false
var mirrored := false
var main: Node2D
var hero: DiegoPlayer
var course: Node
var move_origin := Vector2.ZERO
var thumb := Vector2.ZERO
var moving := false
var screenshot_prefix := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			tick_rate = int(arg.trim_prefix("--ticks="))
		elif arg == "--compact":
			compact = true
		elif arg == "--mirror":
			mirrored = true
		elif arg.begins_with("--capture="):
			screenshot_prefix = arg.trim_prefix("--capture=")
	Engine.physics_ticks_per_second = tick_rate
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var viewport := Vector2(root.size)
	move_origin = viewport * Vector2(0.26 if mirrored else 0.74, 0.65)
	thumb = viewport * Vector2(0.74 if mirrored else 0.26, 0.65)
	# El solape sintético sirve solamente para comprobar el selector puro:
	# nunca se reescriben los volúmenes del nivel que se recorre después.
	var one := WIND.make_lane(Rect2(10, 10, 200, 200), &"diagonal", Vector2(1, -1))
	var two := WIND.make_lane(Rect2(100, 10, 200, 200), &"descenso", Vector2(0.5, 1))
	var both := WIND.sample([one, two], Vector2(120, 110), 0.0)
	_check(both.kind == one.kind and is_equal_approx(float(both.strength), 1.0), "solape: solo la manga dominante, no suma")
	_check(WIND.sample([one, two], Vector2(0, 0), 0.0).is_empty(), "fuera de los volúmenes no existe viento")
	for phase in [1, 2, 3]:
		await _scene(phase)
		_inventory(phase)
		var candidates := _kinds()
		# Dos columnas contiguas de diferente dirección por fase, cada una
		# realmente recorrida. Para la clásica primera columna no se
		# sustituye la sustentación base; se verifican otros ensayos V8.
		for kind: StringName in candidates:
			var pair: Dictionary = candidates[kind]
			await _coast(pair.index, pair.lane, phase)
		# Contracorriente e inversión ante rumbo horizontal real.
		var key: StringName = &"lateral" if candidates.has(&"lateral") else (&"rafaga" if candidates.has(&"rafaga") else &"diagonal")
		if candidates.has(key):
			await _counter(candidates[key].index, candidates[key].lane, phase)
		await _leave()
	print("CIELO V9 VECTORES · %d Hz compacto=%s espejo=%s: %d comprobaciones, %d fallos" % [tick_rate, compact, mirrored, checks, failures])
	quit(int(failures > 0))


func _scene(phase: int) -> void:
	main = load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase).instantiate()
	main.collection_progress = CollectionProgress.new("user://sky-vector-test-%d-%d" % [Time.get_ticks_usec(), phase])
	root.add_child(main)
	current_scene = main
	hero = main.player
	course = main.stage.flight
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = mirrored
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.automatic_run = false
	hero.controls.full_jump = true
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in main.stage.enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
	await _ticks(4)


func _inventory(phase: int) -> void:
	var count := 0
	var valid := true
	var kinds := {}
	var both_signs := [false, false]
	for i in course.vector_lanes.size():
		var pair: Vector2 = course.crossings[i]
		var lanes: Array = course.vector_lanes[i]
		if lanes.is_empty():
			continue
		valid = valid and not course.relays.has(i) and not course.fronts.has(i) and not course.soaring_lanes.has(i) and course.obstructions[i].is_empty()
		valid = valid and i > 0 and lanes.size() == 2
		for lane in lanes:
			var box: Rect2 = lane.rect
			var direction: Vector2 = lane.force
			valid = valid and box.position.x > pair.x + 120.0 and box.end.x < pair.y - 120.0 and box.end.y <= 514.0 and direction.length() > 0.99
			kinds[lane.kind] = true
			both_signs[0] = both_signs[0] or direction.x < 0.0
			both_signs[1] = both_signs[1] or direction.x > 0.0
			var observed: Vector2 = course.wind_vector_at(box.get_center())
			valid = valid and observed.dot(direction) > 0.20 and observed.length() <= 1.01
			count += 1
		valid = valid and not (lanes[0].rect as Rect2).intersects(lanes[1].rect)
	_check(valid and count >= 6 and both_signs.all(func(b): return b), "7-%d %d campos separados, acotados, legibles en ambos rumbos" % [phase, count])
	var expect := [&"diagonal", &"lateral"] if phase == 1 else ([&"diagonal", &"descenso"] if phase == 2 else [&"rafaga", &"descenso"])
	_check(expect.all(func(kind): return kinds.has(kind)), "7-%d tipos progresivos presentes %s" % [phase, str(kinds.keys())])
	var forks_valid := true
	for fork: Dictionary in main.stage.get_meta(&"sky_route_forks_v9", []):
		var index := int(fork.index)
		forks_valid = forks_valid and course.vector_lanes[index].size() == 2
		for deck: Rect2 in fork.decks:
			forks_valid = forks_valid and course.sample_vector_current(index, deck.get_center()).is_empty()
	_check(forks_valid, "7-%d ramas aéreas con dos corrientes y ruta baja sin viento" % phase)


func _kinds() -> Dictionary:
	var result := {}
	for i in course.vector_lanes.size():
		for lane in course.vector_lanes[i]:
			if not result.has(lane.kind):
				result[lane.kind] = {"index": i, "lane": lane}
	return result


func _start_at(at: Vector2) -> void:
	main.touch.release_all()
	moving = false
	hero.respawn(at)
	# La primera muestra de CharacterBody puede conservar contacto del
	# apoyo anterior hasta move_and_slide. Dejar expirar coyote real
	# antes de mantener Salto: no medir la altura de otro salto.
	hero.jumps_used = 2
	await _ticks(ceili(0.16 * tick_rate))
	hero.jumps_used = 2
	var jumped := [false]
	var report := func(): jumped[0] = true
	hero.jumped.connect(report)
	_touch(1, thumb, true)
	await _ticks(ceili(0.18 * tick_rate))
	hero.jumped.disconnect(report)
	_check(not jumped[0] and hero.jumps_used >= 2, "despliegue en el aire con saltos agotados: no salto suplementario")


func _coast(index: int, lane: Dictionary, phase: int) -> void:
	var box: Rect2 = lane.rect
	var direction: Vector2 = lane.force
	var kind: StringName = lane.kind
	await _start_at(box.get_center() + Vector2(0, -36.0 if kind == &"descenso" else -24.0))
	# Régimen alto de una ráfaga sin alterar la fase durante la medida.
	# Se elige un tiempo de partida real del oscilador periódico.
	if kind == &"rafaga":
		course.storm_clock = fposmod((PI * 0.5 - float(lane.variation)) * 3.0 / TAU, course.STORM_PERIOD)
	var start := hero.position
	var sum := 0.0
	var opened_samples := 0
	var max_speed := 0.0
	for i in ceili(0.48 * tick_rate):
		await _ticks(1)
		if course.opened and course.vector_wind_kind == kind and course.active == index:
			opened_samples += 1
			sum += absf(course.wind_force.x)
		max_speed = maxf(max_speed, absf(hero.velocity.x))
	var travel := hero.position - start
	_check(opened_samples >= ceili(0.24 * tick_rate) and max_speed <= hero.tuning.run_speed + WIND.LATERAL_DRIFT + 1 and not hero.is_on_floor() and hero.health == 3 and not hero.dead,
		"7-%d %s: vela abierta, %d muestras, velocidad limitada %.1f" % [phase, kind, opened_samples, max_speed])
	_check(travel.x * signf(direction.x) >= 12.0 and sum > 0.0,
		"7-%d %s: deriva real sin eje horizontal dx %.1f dy %.1f" % [phase, kind, travel.x, travel.y])
	if kind == &"diagonal":
		_check(travel.y < -15.0, "7-%d ascenso real en diagonal %.1f px entrada %s comienzo %s final %s" % [phase, travel.y, box.get_center(), start, hero.position])
	if kind == &"descenso":
		_check(travel.y > 24.0, "7-%d descenso real con el ala ABIERTA %.1f px" % [phase, travel.y])
	if not screenshot_prefix.is_empty() and not DisplayServer.get_name() == "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_webp("%s-%d-%s.webp" % [screenshot_prefix, phase, kind])
		# Devolver el control a SceneTree después del callback de render.
		await process_frame
	var frozen := hero.position
	var old_clock: float = course.storm_clock
	paused = true
	await _ticks(4)
	_check(hero.position == frozen and is_equal_approx(old_clock, course.storm_clock), "pausa conserva viento y posición del piloto")
	paused = false
	await process_frame
	_touch(1, thumb, false)
	await _ticks(3)
	_check(not course.opened and course.wind_force == Vector2.ZERO and course.vector_wind_kind == &"", "soltar Salto elimina empuje")


func _counter(index: int, lane: Dictionary, phase: int) -> void:
	var direction: float = signf((lane.force as Vector2).x)
	var box: Rect2 = lane.rect
	await _start_at(box.get_center() + Vector2(direction * 30.0, 0))
	_set_axis(-direction)
	var start := hero.position
	var samples := 0
	var max_speed := 0.0
	for i in ceili(0.44 * tick_rate):
		await _ticks(1)
		if course.active == index and course.opened and not course.vector_wind_kind.is_empty():
			samples += 1
		max_speed = maxf(max_speed, -hero.velocity.x * direction)
	_check(-direction * hero.controls.horizontal() >= 0.85 and hero.controls.jump_hold() and samples >= ceili(0.20 * tick_rate), "7-%d mando simultáneo real en contracorriente" % phase)
	_check(-direction * (hero.position.x - start.x) > 24.0 and max_speed > 84.0 and hero.health == 3 and not hero.dead,
		"7-%d contra corriente: mando domina %.1f px, %.1f px/s" % [phase, -direction * (hero.position.x - start.x), max_speed])
	# Cambiar la dirección del pulgar sin soltar botón de planeo ni
	# introducir deslizamiento extra; la vela no controla sola el rumbo.
	_set_axis(direction)
	for i in ceili(0.36 * tick_rate):
		await _ticks(1)
	_check(direction * hero.controls.horizontal() >= 0.8 and direction * hero.velocity.x > 70.0 and not hero.dead,
		"7-%d invertir el rumbo con la misma manga y vela" % phase)
	_touch(1, thumb, false)
	_set_axis(0.0)
	await _ticks(3)
	var at: Vector2 = main.stage.DEFINITION.spawn
	hero.respawn(at)
	await _ticks(3)
	_check(not course.opened and course.wind_force == Vector2.ZERO and hero.health == 3, "reaparición limpia estado de manga")


func _set_axis(value: float) -> void:
	if is_zero_approx(value):
		if moving:
			_touch(2, move_origin, false)
		moving = false
		return
	if not moving:
		_touch(2, move_origin, true)
		moving = true
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = move_origin + Vector2(value * root.size.x * 0.10, 0)
	root.push_input(drag, true)


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _leave() -> void:
	main.touch.release_all()
	await AUDIO.flush(self)
	main.queue_free()
	await _ticks(4)


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

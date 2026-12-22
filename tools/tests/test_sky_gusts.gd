extends SceneTree
## Velas y frentes reales del catálogo. Los emplazamientos iniciales acercan
## cada caso a su mecanismo; el aterrizaje, rumbo, impulso y salida son físicos.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const DELAY := 1.15
var checks := 0
var failures := 0
var main: Node2D
var hero: DiegoPlayer
var course: Node
var move_origin := Vector2.ZERO
var thumb := Vector2.ZERO
var moving := false
var mirrored := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _scene(2)
	var index: int = course.relays.keys()[0]
	var relay: ForestMovingPlatform = course.relays[index]
	for direction in [-1.0, 1.0]:
		await _sail(index, relay, direction)
	await _missed_gust(index, relay)
	await _leave()
	await _scene(3)
	await _storm()
	await _storm_rescue()
	await _leave()
	await AUDIO.flush(self)
	print("RÁFAGAS, VELAS Y SOTAVENTO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _scene(number: int) -> void:
	main = load("res://game/boot/campaign/world_07/level_%02d.tscn" % number).instantiate()
	var scratch := "user://sky-gusts-%d-%d" % [Time.get_ticks_usec(), number]
	main.collection_progress = CollectionProgress.new(scratch)
	root.add_child(main)
	current_scene = main
	hero = main.player
	course = main.stage.flight
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in main.stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await _ticks(3)


func _leave() -> void:
	main.touch.release_all()
	await AUDIO.flush(self)
	main.queue_free()
	await _ticks(4)


func _sail(index: int, relay: ForestMovingPlatform, direction: float) -> void:
	mirrored = direction < 0.0
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = mirrored
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	move_origin = Vector2(335 if mirrored else 945, 350)
	thumb = Vector2(945 if mirrored else 335, 350)
	var gap: Vector2 = course.crossings[index]
	main.touch.release_all()
	course._reset_after_respawn(Vector2(gap.x - 100, 600))
	hero.respawn(relay.definition.start_position + Vector2(0, -68.0))
	var reports := [0, -1]
	var report := func():
		reports[0] += 1
		reports[1] = Engine.get_physics_frames()
	relay.gust_warned.connect(report)
	for _i in 80:
		await _ticks(1)
		if relay.carries(hero) and relay.linked:
			break
	_check(relay.carries(hero) and relay.linked and reports[0] >= 1,
		"7-2 %+.0f: desembarco real tensa la vela y anuncia la ráfaga" % direction)
	if not relay.carries(hero):
		relay.gust_warned.disconnect(report)
		return
	# Permanecer en el centro no dispara ningún salto.
	await _ticks(75)
	_check(relay.carries(hero) and relay.gust_count >= 1 and relay.launch_count == 0,
		"centro seguro durante una ráfaga completa: %s v%s" % [hero.position - relay.position, hero.velocity])
	var old_tension: float = relay.tension
	var old_at: Vector2 = hero.position
	var pause_start := Engine.get_physics_frames()
	paused = true
	await _ticks(12)
	var paused_frames := Engine.get_physics_frames() - pause_start
	_check(is_equal_approx(relay.tension, old_tension) and hero.position == old_at,
		"pausa congela carga, plataforma y pasajero")
	paused = false
	# Reparto físico de la carga hacia cualquiera de los extremos. Se suelta
	# el gesto antes del borde para esperar que la tela lance por sí sola.
	_set_axis(direction * 0.66)
	for i in 45:
		await _ticks(1)
		if direction * (hero.global_position.x - relay.global_position.x) >= 55.0:
			break
	_set_axis(0.0)
	await _ticks(5)
	_check(relay.carries(hero) and relay.edge_choice == direction and reports[0] >= 2,
		"borde físico %+.0f seleccionado tras el nuevo aviso, offset %.1f" %
		[direction, hero.global_position.x - relay.global_position.x])
	var airborne := false
	var max_step := 0.0
	var elapsed := 0.0
	var warning_elapsed := 0.0
	var upward := 0.0
	var lateral := 0.0
	for i in 100:
		var before: Vector2 = hero.global_position
		await _ticks(1)
		if relay.launch_count > 0:
			var delta: Vector2 = hero.global_position - before
			max_step = delta.length()
			upward = -hero.velocity.y
			lateral = direction * hero.velocity.x
			airborne = not hero.is_on_floor()
			elapsed = float(i + 1) / Engine.physics_ticks_per_second
			warning_elapsed = float(Engine.get_physics_frames() - reports[1] - paused_frames) / Engine.physics_ticks_per_second
			if not airborne:
				await _ticks(1)
				airborne = not hero.is_on_floor()
			break
	_check(relay.launch_count == 1 and relay.last_launch_direction == direction and airborne
		and max_step < 32.0 and upward > 450.0 and lateral > 175.0
		and absf(warning_elapsed - DELAY) <= 0.05,
		"impulso %+.0f real: espera %.3fs desde borde, aviso %.3fs, vx %.1f vy %.1f, paso %.1f px" %
		[direction, elapsed, warning_elapsed, lateral, -upward, max_step])
	if relay.launch_count == 1:
		# Retomar vuelo con el pulgar clásico y dirigirse a la orilla elegida.
		_set_axis(direction)
		_touch(2, thumb, true)
		var target: float = gap.y + 105.0 if direction > 0.0 else gap.x - 105.0
		var landed := false
		var flown := false
		for i in 1000:
			await _ticks(1)
			flown = flown or (course.opened and not hero.is_on_floor())
			if direction * (hero.position.x - target) >= -60.0:
				_touch(2, thumb, false)
				_set_axis(clampf((target - hero.position.x - hero.velocity.x * 0.18) / 35.0, -1.0, 1.0))
			if hero.dead:
				break
			if hero.is_on_floor() and absf(hero.position.x - target) < 120.0:
				landed = true
				break
		_check(landed and flown and not hero.dead,
			"vuelo y toma de tierra de la orilla %+.0f: %s, objetivo %.0f" % [direction, hero.position, target])
		_touch(2, thumb, false)
	_set_axis(0.0)
	relay.gust_warned.disconnect(report)
	course._reset_after_respawn(Vector2(gap.y + 100.0, 600.0))
	_check(relay.linked and relay.tension == 0.0 and not course.opened,
		"farol posterior conserva enlace pero no la tensión temporal")
	course._reset_after_respawn(Vector2(gap.x - 100.0, 600.0))
	_check(not relay.linked and relay.launch_count == 0 and relay.tension == 0.0,
		"farol anterior rearma la vela sin recompensa repetida")




## Dejar la cubierta antes de que llegue la ráfaga es una decisión
## recuperable. La plataforma inferior y el relanzamiento son físicos.
func _missed_gust(index: int, relay: ForestMovingPlatform) -> void:
	var deck: Rect2 = course.rescue_sails[index]
	var gap: Vector2 = course.crossings[index]
	main.touch.release_all()
	course._reset_after_respawn(Vector2(gap.x - 100, 600))
	hero.respawn(relay.definition.start_position + Vector2(0, -68.0))
	for i in 80:
		await _ticks(1)
		if relay.carries(hero) and relay.linked:
			break
	if not relay.carries(hero):
		_check(false, "preparar pérdida de ráfaga subido a la vela")
		return
	# Salir del borde de la plataforma, antes de que la tela esté tensa.
	_set_axis(1.0)
	for i in 68:
		await _ticks(1)
		if not relay.carries(hero):
			break
	_set_axis(0.0)
	var health: int = hero.health
	for i in 90:
		await _ticks(1)
		if hero.dead or (hero.is_on_floor() and absf(hero.position.y - deck.position.y) < 3.0):
			break
	_check(hero.is_on_floor() and absf(hero.position.y - deck.position.y) < 3.0
		and not hero.dead and hero.health == health and relay.launch_count == 0,
		"7-2 pierde ráfaga y cae a vela inferior: pies %s, cubierta %s" % [hero.position, deck])
	_check(is_zero_approx(course.lift) and not course.opened, "rescate inferior apaga corriente al tocar tela")
	await _relaunch_rescue(deck, deck.get_center().x)


func _storm_rescue() -> void:
	# Resguardo real de 7-3 a sotavento del techo. Soltar voluntariamente
	# la vela en el corredor y aterrizar sin vida perdida.
	var index: int = course.fronts.keys()[0]
	var deck: Rect2 = course.rescue_sails[index]
	var rock: Rect2 = course.obstructions[index][0]
	var side: float = course.front_direction(index)
	var x := rock.get_center().x + side * 177.0
	var y := rock.end.y + 69.0
	hero.respawn(Vector2(x, y))
	hero.jumps_used = 2
	await _ticks(2)
	var health: int = hero.health
	_touch(2, thumb, true)
	await _ticks(12)
	_check(course.opened and not hero.is_on_floor(), "7-3 venía planeando antes de soltar en sotavento")
	_touch(2, thumb, false)
	for i in 110:
		await _ticks(1)
		if hero.dead or hero.is_on_floor():
			break
	_check(hero.is_on_floor() and absf(hero.position.y - deck.position.y) < 3.0
		and hero.health == health and not hero.dead and not course.opened and is_zero_approx(course.storm_force),
		"7-3 aterrizaje en vela de rescate y viento apagado: pies %s cubierta %s" % [hero.position, deck])
	await _relaunch_rescue(deck, rock.get_center().x + side * 244.0)


func _relaunch_rescue(deck: Rect2, x: float) -> void:
	if not hero.is_on_floor():
		_check(false, "reintento físico desde vela de rescate")
		return
	# Recolocarse dentro de la cubierta, alcanzar el canal y mantener Salto.
	for i in 100:
		var remaining := x - hero.position.x
		_set_axis(clampf((remaining - hero.velocity.x * 0.18) / 40.0, -1.0, 1.0))
		await _ticks(1)
		if absf(hero.position.x - x) < 14.0 and absf(hero.velocity.x) < 70.0:
			break
	_set_axis(0.0)
	await _ticks(6)
	var climbed := false
	var height := 0.0
	_touch(2, thumb, true)
	for i in 90:
		await _ticks(1)
		height = maxf(height, deck.position.y - hero.position.y)
		climbed = climbed or (course.opened and course.lift > 0.45 and hero.velocity.y < -50.0)
		if hero.dead or (climbed and height > 116.0):
			break
	_touch(2, thumb, false)
	await _ticks(3)
	_check(climbed and height > 100.0 and not hero.dead,
		"rescate vuelve al vuelo mediante su térmica: %.1f px ascendidos" % height)


func _storm() -> void:
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = false
	main.settings.show_touch = true
	main.touch.refresh()
	move_origin = Vector2(945, 350)
	thumb = Vector2(335, 350)
	var index: int = course.fronts.keys()[0]
	var phase := float(course.crossing_ordinals[index]) * 0.77
	var front: Rect2 = course.fronts[index]
	# Una sola corriente efectiva, incluyendo dos entradas solapadas en la
	# definición. Probar contra un conducto real antes y después de duplicarlo.
	var vent: Rect2 = course.jets[index][0]
	var pos := vent.get_center()
	var power: Vector2 = course.sample_column(index, pos)
	course.jets[index].append(vent)
	var stacked: Vector2 = course.sample_column(index, pos)
	course.jets[index].pop_back()
	_check(power.x > 0.0 and power.is_equal_approx(stacked), "corrientes solapadas no suman fuerza ni altura")
	course.storm_clock = fposmod(1.0 - phase, 6.0)
	_check(course.storm_warning(index) and is_zero_approx(course.storm_strength(index)), "aviso con 0 fuerza lateral")
	course.storm_clock = fposmod(2.6 - phase, 6.0)
	_check(course.storm_strength(index) > 0.95 and not course.storm_warning(index), "ráfaga posterior al aviso")
	var held_clock: float = course.storm_clock
	paused = true
	await _ticks(15)
	_check(is_equal_approx(course.storm_clock, held_clock), "pausa conserva la fase de tormenta")
	paused = false
	course.storm_clock = fposmod(5.3 - phase, 6.0)
	_check(is_zero_approx(course.storm_strength(index)), "calma después del frente")
	var open_at := Vector2.INF
	var sheltered_at := Vector2.INF
	for y in range(int(front.position.y + 55.0), int(front.end.y - 15.0), 15):
		for x in range(int(front.position.x + 45.0), int(front.end.x - 45.0), 15):
			var point := Vector2(x, y)
			if course.obstructions[index].any(func(rock: Rect2): return rock.grow(65).has_point(point)):
				continue
			if course.wind_sheltered(index, point):
				sheltered_at = point
			elif not open_at.is_finite():
				open_at = point
	_check(open_at.is_finite(), "frente real contiene zona libre")
	_check(sheltered_at.is_finite(), "frente real contiene sotavento físico")
	for site in [open_at, sheltered_at]:
		if not site.is_finite():
			continue
		var sheltered: bool = course.wind_sheltered(index, site)
		hero.respawn(site)
		hero.jumps_used = 2
		await _ticks(2)
		course.storm_clock = fposmod(2.58 - phase, 6.0)
		_touch(2, thumb, true)
		var max_force := 0.0
		for i in 14:
			await _ticks(1)
			if front.has_point(hero.position) and course.wind_sheltered(index, hero.position) == sheltered:
				max_force = maxf(max_force, absf(course.storm_force))
		_touch(2, thumb, false)
		await _ticks(1)
		_check(max_force < 0.01 if sheltered else max_force > 0.1,
			"refugio=%s fuerza lateral %.3f por paso" % [sheltered, max_force])
		_check(is_zero_approx(course.storm_force) and not course.opened, "plegar elimina el viento lateral")
	# Un suelo en la orilla también debe apagar la corriente al apoyar.
	var gap: Vector2 = course.crossings[index]
	hero.respawn(Vector2(gap.x - 80.0, 600.0))
	await _ticks(8)
	course.storm_clock = fposmod(2.55 - phase, 6.0)
	_check(hero.is_on_floor() and not course.opened and is_zero_approx(course.storm_force) and is_zero_approx(course.lift),
		"suelo cancela viento, sustentación y vela")


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _set_axis(value: float) -> void:
	if absf(value) < 0.01:
		if moving:
			_touch(1, move_origin, false)
			moving = false
		return
	if not moving:
		_touch(1, move_origin, true)
		moving = true
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = move_origin + Vector2(clampf(value, -1.0, 1.0) * 112.0, 0)
	root.push_input(drag, true)


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

extends "res://tools/tests/test_ice_banked_routes.gd"
## Pruebas puntuales de colisión, señalización y recuperación con física real.
## Solo se recoloca en la preparación de cada prueba; los saltos y viajes son por controles.

const BANK := preload("res://game/features/levels/biomes/ice_banked_route.gd")
const ALCOVE := preload("res://game/features/levels/biomes/ice_icicle_alcove.gd")
const CORNICE := preload("res://game/features/levels/biomes/ice_cracking_cornice.gd")


func step(count: int) -> void:
	for frame in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		main = load("res://game/boot/campaign/world_04/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(_profile)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		if number == 1:
			await _speed_art(run)
			await _learning_snow(run)
			run.bank.launched.connect(_on_launch)
			await _try_route(run, 1, true, &"timed", false)
		elif number == 2:
			await _warning_and_camera(run.alcoves[1])
			await _protected_choice(run, run.alcoves[2])
		else:
			await _camera_cornice(run)
			await _crack_wave(run.cornices[0])
			await _shuttle_cycle(run.cornices[0])
		main.queue_free()
		paused = false
		await step(6)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("MECÁNICAS DE HIELO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _speed_art(run: IcePeaksRuns) -> void:
	var art := run.get_node_or_null("IceSpeedArt")
	if not check(art != null, "4-1: la estela se encuentra en la escena jugable"):
		return
	main.settings.menu_reduced_motion = false
	var strengths: Array[float] = []
	var velocities: Array[float] = []
	for attempt in 2:
		hero.respawn(Vector2(190.0, 600.0))
		art.call("_reset", hero.position)
		hero.controls.automatic_run = attempt == 1
		await step(8)
		hero.controls.set_virtual_axis(1.0 if attempt == 1 else 0.30)
		var peak := 0.0
		var fast := 0.0
		for tick in 78:
			await step(1)
			peak = maxf(peak, float(art.get("_strength")))
			if hero.ice_rink_active:
				fast = maxf(fast, absf(hero.velocity.x))
		strengths.append(peak)
		velocities.append(fast)
		hero.controls.clear_virtual()
	check(velocities[1] > velocities[0] * 1.4 and strengths[1] > strengths[0] + 0.15,
		"4-1: más velocidad real da más estela que la entrada lenta (%s px/s; %s)" % [str(velocities), str(strengths)])
	var grains: Array = art.get("_grains")
	if check(not grains.is_empty(), "4-1: la carrera emite partículas de contacto"):
		var age: float = grains[0].age
		paused = true
		await step(18)
		check(is_equal_approx(float(grains[0].age), age), "4-1: la estela no avanza durante pausa")
		paused = false
	stage.respawn_player()
	await step(2)
	check((art.get("_grains") as Array).is_empty() and is_zero_approx(float(art.get("_strength"))),
		"4-1: reaparecer no arrastra partículas del tramo anterior")
	main.settings.menu_reduced_motion = true
	hero.respawn(Vector2(190.0, 600.0))
	hero.controls.automatic_run = true
	await step(8)
	hero.controls.set_virtual_axis(1.0)
	await step(64)
	check(hero.ice_rink_active and hero.velocity.x > 300.0 and float(art.get("_compact_direction")) > 0.0
		and (art.get("_wake") as PackedVector2Array).is_empty() and (art.get("_grains") as Array).is_empty(),
		"4-1: el ajuste reducido deja una huella direccional de impulso sin estela acumulada ni partículas")
	var mark: Vector2 = art.get("_compact_wake")
	paused = true
	await step(12)
	check(art.get("_compact_wake") == mark, "4-1: la indicación reducida también congela su punto de contacto al pausar")
	paused = false
	main.settings.menu_reduced_motion = false
	hero.controls.clear_virtual()


func _learning_snow(run: IcePeaksRuns) -> void:
	var shelf := BANK.LEARNING_SNOW
	hero.respawn(Vector2(run.bank.position.x - 78.0, 600.0))
	hero.controls.automatic_run = false
	await step(8)
	var contact := false
	var arrival := 0.0
	var crest := 0.0
	var speed_down := 0.0
	hero.controls.set_virtual_axis(0.65)
	for tick in 160:
		await step(1)
		var x := hero.position.x - run.bank.position.x
		if x > 62.0 and x < 82.0 and hero.is_on_floor():
			crest = maxf(crest, hero.velocity.x)
		if x > 90.0 and x < 108.0 and hero.is_on_floor():
			speed_down = maxf(speed_down, hero.velocity.x)
		if hero.is_on_floor() and run.snow_at(hero.position) and shelf.grow(4.0).has_point(hero.position + Vector2(0, 2)):
			contact = true
			arrival = absf(hero.velocity.x)
			break
	hero.controls.clear_virtual()
	await step(32)
	check(crest > 100.0 and speed_down > crest + 5.0,
		"4-1: la bajada aporta inercia antes del banco de nieve con la misma entrada (%.1f→%.1f px/s)" % [crest, speed_down])
	check(contact and arrival > 48.0 and absf(hero.velocity.x) < 12.0 and
		hero.is_on_floor() and hero.position.x < shelf.end.x,
		"4-1: la entrada suave frena antes del borde al soltar en nieve (entra %.1f px/s)" % arrival)
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(1.0)
	var used_curve := false
	var cleared := false
	for tick in 190:
		await step(1)
		if hero.is_on_floor() and hero.position.x > run.bank.position.x + 396.0 \
				and hero.position.x < run.bank.position.x + 630.0 and hero.position.y < 591.0:
			used_curve = true
		if hero.is_on_floor() and hero.position.x > run.bank.position.x + 721.0:
			cleared = true
			break
	hero.controls.clear_virtual()
	check(used_curve and cleared and not hero.dead and not stage.exit_door.is_open,
		"4-1: la curva baja recoge la ruta sin coger altura ni omitir llaves")


func _protected_choice(run: IcePeaksRuns, alcove: ALCOVE) -> void:
	var zone := ALCOVE.DECISION_SNOW
	zone.position += alcove.position
	var left := zone.position.x
	check(stage.enemies.all(func(enemy: ForestEnemy):
		return enemy.patrol.y + 32.0 < left or enemy.patrol.x - 32.0 > zone.end.x),
		"4-2: el refugio de frenado no comparte la patrulla de ningún enemigo")
	for fast: bool in [false, true]:
		hero.respawn(Vector2(left - 85.0, 600.0))
		alcove.reset_for_respawn(Vector2.ZERO)
		hero.controls.automatic_run = fast
		await step(8)
		var hp := hero.health
		var reached_snow := false
		var waited := false
		var saw_fall := false
		var crossed := false
		var before_drop := false
		hero.controls.set_virtual_axis(1.0 if fast else 0.65)
		for tick in 250:
			await step(1)
			if not fast and not reached_snow and hero.is_on_floor() and run.snow_at(hero.position) \
					and hero.position.x >= left and hero.position.x < zone.end.x:
				reached_snow = true
				hero.controls.clear_virtual()
			if alcove.state in [ALCOVE.State.FALLING, ALCOVE.State.IMPACT, ALCOVE.State.REST]:
				saw_fall = true
				if reached_snow and hero.position.x < zone.end.x and absf(hero.velocity.x) < 20.0:
					waited = true
			if not fast and waited and alcove.state == ALCOVE.State.REST:
				hero.controls.set_virtual_axis(1.0)
			# 39 px de sombra + 13 px de la cápsula, con margen.
			if hero.position.x > alcove.position.x + 54.0 and alcove.state in [ALCOVE.State.HANGING, ALCOVE.State.WARNING, ALCOVE.State.FALLING]:
				before_drop = true
			if hero.is_on_floor() and hero.position.x > alcove.position.x + 94.0:
				crossed = true
				break
			if hero.dead or hero.health != hp:
				break
		hero.controls.clear_virtual()
		check(crossed and hero.health == hp and (before_drop if fast else reached_snow and waited and saw_fall),
			"4-2: %s (%s/%s/%s, %s)" % ["cruza con impulso antes del impacto" if fast else "se detiene protegido y cruza al terminar la caída",
				str(reached_snow), str(waited), str(crossed), str(alcove.state)])


func _warning_and_camera(alcove: ALCOVE) -> void:
	hero.respawn(alcove.position - Vector2(585, 0))
	hero.controls.automatic_run = true
	await step(8)
	hero.controls.set_virtual_axis(1.0)
	var warning_ticks := 0
	var warning_pos := Vector2.ZERO
	var camera := root.get_camera_2d()
	var old_offset := camera.offset
	var recovered_warning := false
	for tick in 200:
		await step(1)
		if alcove.state == ALCOVE.State.WARNING:
			warning_ticks += 1
			warning_pos = hero.position
			if warning_ticks == 13 and not recovered_warning:
				camera.offset = Vector2(2200.0, 0)
				camera.force_update_scroll()
				await step(8)
				recovered_warning = alcove.state == ALCOVE.State.WARNING and is_zero_approx(alcove.elapsed)
				check(recovered_warning, "4-2: ocultar la zona reinicia el tiempo visible; no reaparece a punto de caer")
				camera.offset = old_offset
				camera.force_update_scroll()
				warning_ticks = 0
		elif alcove.state == ALCOVE.State.FALLING:
			break
	check(warning_ticks >= 31 and alcove.state == ALCOVE.State.FALLING
		and warning_pos.x < alcove.position.x - 26.0,
		"4-2: aviso de al menos medio segundo antes de la caída (%d ticks)" % warning_ticks)
	hero.controls.clear_virtual()
	# Simular un encuadre desplazado mientras el collider de Diego sí
	# ocupa la zona del impacto. Si desaparece la guarda de cámara, pierde vida.
	camera.offset = Vector2(2200.0, 0)
	camera.force_update_scroll()
	hero.respawn(alcove.position)
	var health := hero.health
	await step(73)
	var visible_world := root.get_canvas_transform().affine_inverse() * root.get_visible_rect()
	check(not visible_world.has_point(alcove.global_position) and
		alcove.state == ALCOVE.State.REST and hero.health == health and not alcove._struck,
		"4-2: el área se solapa con Diego, pero la caída fuera de encuadre no causa daño")
	camera.offset = old_offset
	camera.force_update_scroll()
	# El mismo mecanismo sí resta una vida y solo una con contacto
	# visible y avisado. No basta con que las rutas seguras no pierdan vida.
	alcove.reset_for_respawn(hero.position)
	hero.respawn(alcove.position - Vector2(585, 0), 3)
	await step(8)
	hero.controls.set_virtual_axis(1.0)
	var released := false
	for i in 200:
		await step(1)
		if alcove.state == ALCOVE.State.FALLING:
			hero.controls.clear_virtual()
			hero.respawn(alcove.position, 3)
			released = true
			break
	await step(62)
	check(released and alcove._struck and hero.health == 2,
		"4-2: exponerse a la caída después de la alerta sí cuesta exactamente una vida")


func _camera_cornice(run: IcePeaksRuns) -> void:
	var cornice := run.cornices[0]
	var before := root.size
	var previous_scale := root.content_scale_size
	for dims: Vector2i in [Vector2i(1280, 720), Vector2i(1536, 720), Vector2i(960, 540)]:
		root.size = dims
		root.content_scale_size = Vector2i(mini(dims.x, 1280), dims.y)
		cornice.reset_for_respawn(Vector2.ZERO)
		hero.respawn(cornice.position + Vector2(cornice.high.end.x - 132.0, cornice.high.position.y - 2.0))
		await step(31)
		var lower := cornice.ledges[0].position + Vector2(35.0, 5.0)
		var lower_screen := cornice.get_global_transform_with_canvas() * lower
		var shuttle_screen := cornice.shuttle.get_global_transform_with_canvas().origin
		var roof := cornice.shuttle.get_node("CestaPintada") as Sprite2D
		var roof_screen := roof.get_global_transform_with_canvas().origin
		var bounds := root.get_visible_rect().grow(-9.0)
		check(bounds.has_point(lower_screen) and bounds.has_point(shuttle_screen) and bounds.has_point(roof_screen),
			"4-3: antes de saltar se ven la cesta y una primera repisa de rescate (lienzo %v; repisa Y %.0f, cesta Y %.0f)" %
				[root.get_visible_rect().size, lower_screen.y, shuttle_screen.y])
		check(is_inf(run.camera_floor(hero.position + Vector2(1000.0, 0.0))),
			"4-3: el encuadre del rescate no afecta al resto del recorrido")
	root.size = before
	root.content_scale_size = previous_scale


func _crack_wave(cornice: CORNICE) -> void:
	var slab_count := cornice.slabs.size()
	if not check(slab_count >= 4, "4-3: la cornisa usa losas físicas independientes"):
		return
	cornice.reset_for_respawn(Vector2.ZERO)
	hero.respawn(cornice.position + Vector2(cornice.high.position.x + cornice.high.size.x * 0.27, cornice.high.position.y - 2.0))
	await step(10)
	check(hero.is_on_floor() and cornice.state == CORNICE.State.CRACKING,
		"4-3: el apoyo físico, no la proximidad, inicia la fractura")
	var first_drop := -1
	var last_drop := -1
	for tick in 180:
		await step(1)
		if first_drop < 0 and cornice.slabs[0].position.y > 0.5:
			first_drop = tick
		if last_drop < 0 and cornice.slabs[-1].position.y > 0.5:
			last_drop = tick
	var health := hero.health
	check(first_drop >= 25 and last_drop - first_drop >= 12 and cornice.state == CORNICE.State.EMPTY,
		"4-3: aviso y caída progresiva, no derrumbe simultáneo (%d → %d ticks)" % [first_drop, last_drop])
	check(hero.is_on_floor() and cornice.supports(hero.global_position)
		and hero.position.y > cornice.position.y + 75.0 and not hero.dead,
		"4-3: la ruta inferior recibe a Diego tras una salida corta")
	stage.respawn_player()
	await step(3)
	check(cornice.state == CORNICE.State.FIRM and cornice.slabs.all(func(slab: AnimatableBody2D):
		return slab.collision_layer == 1 and slab.position.is_zero_approx()) and hero.health >= health,
		"4-3: reaparecer rearma geometría y colisiones en todas las losas")


func _shuttle_cycle(cornice: CORNICE) -> void:
	var shuttle := cornice.shuttle
	if not check(is_instance_valid(shuttle) and cornice.shuttle_at_home(), "4-3: transbordador físico preparado en el muelle"):
		return
	cornice.reset_for_respawn(Vector2.ZERO)
	var home := cornice.shuttle_docks[0]
	var far := cornice.shuttle_docks[1]
	var ready_at := cornice.position + Vector2(cornice.high.end.x - 132.0, cornice.high.position.y - 2.0)
	hero.respawn(ready_at)
	await step(10)
	var seen := root.get_visible_rect().has_point(shuttle.get_global_transform_with_canvas().origin)
	check(seen, "4-3: el primer muelle está en el encuadre antes de saltar")
	var boarded := false
	var jumped := false
	hero.controls.automatic_run = false
	for i in 145:
		var local := cornice.to_local(hero.global_position)
		if not jumped:
			hero.controls.set_virtual_axis(1.0)
			if hero.is_on_floor() and local.x >= cornice.high.end.x - 36.0:
				hero.controls.request_tap_jump()
				jumped = true
		else:
			var diff := home.x - local.x
			hero.controls.set_virtual_axis(clampf(diff / 37.0 - hero.velocity.x / 390.0, -1.0, 1.0))
		await step(1)
		if not cornice.shuttle_at_home():
			boarded = true
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not check(jumped and boarded, "4-3: salto desde cornisa aborda la plataforma, sin recolocar"):
		return
	var furthest := shuttle.position
	var rider_start := hero.position.x
	var rider_rightmost := rider_start
	var returned := false
	for i in 310:
		await step(1)
		rider_rightmost = maxf(rider_rightmost, hero.position.x)
		if shuttle.position.x > furthest.x:
			furthest = shuttle.position
		if furthest.distance_to(far) < 3.0 and cornice.shuttle_at_home():
			returned = true
			break
	check(rider_rightmost - rider_start > 0.6 * (far.x - home.x),
		"4-3: la colisión del transporte lleva a Diego %.1f px sin empujarlo con controles" % (rider_rightmost - rider_start))
	check(furthest.distance_to(far) < 3.0 and returned, "4-3: el transbordador llega al segundo muelle y vuelve solo")

extends "res://tools/tests/test_play_678.gd"
## Playable regressions for the two terrain revisions. The only isolated fixture
## places Diego over a physical void to exercise rescue; victories use touch or
## keyboard through the real level selector and never set lives or positions.
var rate := 60
var compact := false
var mirror := false
var reduced := false
var captures := ""


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--ticks="):
			rate = int(argument.trim_prefix("--ticks="))
		if argument.begins_with("--capture-dir="):
			captures = argument.trim_prefix("--capture-dir=")
	compact = "--compact" in OS.get_cmdline_user_args()
	mirror = "--mirror" in OS.get_cmdline_user_args()
	reduced = "--reduced" in OS.get_cmdline_user_args()
	Engine.physics_ticks_per_second = rate
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	keyboard = "--keys" in OS.get_cmdline_user_args()
	progress.record_completion("world_05_boss", {})
	await load_arena(6)
	_setup_touch()
	await _swamp_terrain()
	await _idle_tail()
	await unload_arena()
	await load_arena(6)
	_setup_touch()
	await _play(6)
	await unload_arena()
	await load_arena(7)
	_setup_touch()
	await _sky_terrain()
	await _fall_rescue()
	await unload_arena()
	await load_arena(7)
	_setup_touch()
	await _play(7)
	await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("GUARDIANES PANTANO/CIELO V2: %d comprobaciones, %d fallos · %d Hz compacto=%s espejo=%s" %
		[checks, failures, rate, compact, mirror])
	quit(int(failures > 0))


func _setup_touch() -> void:
	main.settings.left_handed = mirror
	main.settings.menu_reduced_motion = reduced
	main.touch.refresh()


func _terrain_hit(x: float, start: float, finish: float) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x,start), Vector2(x,finish), 1)
	return stage.get_world_2d().direct_space_state.intersect_ray(query)


func _swamp_terrain() -> void:
	var a := _terrain_hit(300, 580, 690)
	var b := _terrain_hit(340, 580, 690)
	var c := _terrain_hit(482, 580, 690)
	var d := _terrain_hit(627, 580, 690)
	check(not a.is_empty() and absf(a.position.y - 600.0) < 1.0, "Manglón · orilla física")
	check(not b.is_empty() and absf(b.position.y - 625.0) < 1.0, "Pendiente real a la entrada")
	check(not c.is_empty() and absf(c.position.y - 645.0) < 1.0, "Lecho 45 px más bajo")
	check(not d.is_empty() and absf(d.position.y - 623.0) < 1.0, "Pendiente real a la salida")
	await _capture("6-terreno")


func _idle_tail() -> void:
	# La cola se aproxima a Diego inmóvil. Debe poder golpearlo una vez
	# mediante la misma malla que se ve (ni caja falsa ni daño automático).
	boss.skip_sequence()
	var hp: int = hero.health
	var previous_position: Vector2 = boss.actor.position
	var maximum_step := 0.0
	var anchored := true
	var samples := 0
	var tip_near := false
	var mark: float = boss.focal_x
	var capture_once := false
	for i in roundi(5.5 * rate):
		await step(1)
		maximum_step = maxf(maximum_step, previous_position.distance_to(boss.actor.position))
		previous_position = boss.actor.position
		if boss.task == "strike" and boss.state == CampaignBoss.State.ATTACK and boss.elapsed >= 0.28 and boss.elapsed < 0.62:
			anchored = anchored and boss.actor.position.distance_to(boss._tail_stance) < 1.0
			samples += 1
			if boss._tail_current.size() >= 3:
				tip_near = tip_near or absf(boss._tail_current[-1].x - mark) < 27.0
			if not capture_once:
				capture_once = true
				await _capture("6-cola")
		if hero.health < hp and boss.task != "strike":
			break
	check(samples > 4 and anchored, "Masa anclada durante el arco de contacto")
	check(tip_near, "La punta articulada llega a la marca fija")
	check(hero.health == hp - 1, "Diego inmóvil pierde exactamente un corazón")
	# Se examina también la aproximación y vuelta, no solo el impacto.
	check(maximum_step < 65.0, "Sin salto de todo el sprite entre pasos (máximo %.1f px)" % maximum_step)


func _sky_terrain() -> void:
	for x in [320.0, 500.0, 850.0]:
		var surface := _terrain_hit(x, 584, 940)
		check(not surface.is_empty() and absf(surface.position.y - 600.0) < 1.1, "Alisol · roca pisable %.0f" % x)
	for x in [410.0, 633.0]:
		check(_terrain_hit(x, 610, 955).is_empty(), "Precipicio sin suelo invisible %.0f" % x)
	var count := 0
	for child in boss.terrain.get_children():
		if child is ForestPlatform and child.is_ground and child.get_child(0) is CollisionShape2D:
			count += int(child.get_child(0).shape is ConvexPolygonShape2D)
	check(count == 3, "Tres bancos de roca convexa raster con collider coincidente")
	var course: Node = stage.get_node("AlisolFlightCourse")
	var first: Dictionary = course.sample_vector_current(0,Vector2(470,350))
	var second: Dictionary = course.sample_vector_current(0,Vector2(653,285))
	check(not first.is_empty() and first.force.x > 0.0 and first.force.y < 0.0, "Manga diagonal a favor del aro")
	check(second.is_empty(), "La segunda manga espera al cierre de la primera fase")
	await _capture("7-islas")


func _fall_rescue() -> void:
	# Sonda de colisión, separada del recorrido de victoria.
	hero.respawn(Vector2(620,590))
	var hp: int = hero.health
	var phase: int = boss.phase
	var previous_position: Vector2 = hero.position
	var maximum_step := 0.0
	var engaged := false
	var landed := false
	var capture_once := false
	for i in roundi(5.0 * rate):
		await step(1)
		maximum_step = maxf(maximum_step, previous_position.distance_to(hero.position))
		previous_position = hero.position
		engaged = engaged or boss._sky_rescue
		if boss._sky_rescue and not capture_once:
			capture_once = true
			await _capture("7-rescate")
		if engaged and not boss._sky_rescue and hero.is_on_floor():
			landed = true
			break
	check(engaged and landed, "La nube rescata de un vacío por sustentación y recepción reales")
	check(hero.health == hp and boss.phase == phase, "Rescate conserva corazones y fase")
	check(maximum_step < 50.0, "Rescate sin teletransporte (máximo %.1f px/paso)" % maximum_step)


func _play(world: int) -> void:
	var hp := hero.health
	var passed_before_open := false
	var landing := false
	var attached := false
	var max_hand_error := 0.0
	var trapped := false
	var tail_anchored := false
	var hanging_error := 0.0
	var second_wind := false
	var captured := {}
	for i in rate * 100:
		if stage.completed or hero.dead:
			break
		await drive(world)
		if world == 6:
			trapped = trapped or boss.trapping
			if boss.trapping:
				var basket: Vector2 = boss.elements.lever.to_global(Vector2(119, -12))
				var anchor: Vector2 = boss.actor.to_global(boss._hanging_anchor_local())
				hanging_error = maxf(hanging_error, anchor.distance_to(basket))
			if boss.task == "tail" and boss.state == CampaignBoss.State.ATTACK and boss.elapsed >= 0.28 and boss.elapsed < 0.62:
				tail_anchored = tail_anchored or boss.actor.position.distance_to(boss._tail_stance) < 1.0
		else:
			if boss.phase == 2:
				var course: Node = stage.get_node("AlisolFlightCourse")
				var sampled: Dictionary = course.sample_vector_current(0,Vector2(653,285))
				second_wind = second_wind or (not sampled.is_empty() and sampled.force.x < 0.0)
			if boss.phase == 1 and boss.passed and boss.state != CampaignBoss.State.OPEN:
				passed_before_open = true
			if boss.phase == 1 and boss.state == CampaignBoss.State.OPEN:
				landing = landing or hero.is_on_floor()
			if boss.caught and not hero.is_on_floor():
				attached = true
				max_hand_error = maxf(max_hand_error, boss.ring_contact.distance_to(hero.hand.global_position))
		var event := "%d-fase%d-%s-%d" % [world,boss.phase,boss.task,boss.state]
		if not captured.has(event):
			captured[event] = true
			await _capture(event)
	if world == 6:
		check(trapped and tail_anchored, "La cesta recibe la cola en el arco físico; no por esperar")
		check(hanging_error < 2.0, "La pose suspendida termina en la cesta incluso al vencer (error %.2f px)" % hanging_error)
	else:
		check(second_wind, "El cierre libera la segunda corriente lateral opuesta")
		check(passed_before_open and landing, "Cruzar el aro sin aterrizar no abre el cierre")
		check(attached and max_hand_error < 25.0, "Anilla unida a la mano durante descenso (error máx %.1f px)" % max_hand_error)
	check(stage.completed and wins == 1, "%d · victoria mediante controles reales · %.2f s" % [world,stage.seconds])
	check(hero.health == hp and hero.held_object == null, "Conserva las vidas y manos vacías")
	check(shots == 1, "Un lanzamiento válido y final ambiental")
	check(progress.is_completed("world_%02d_boss" % world), "Perfil actualizado")


func _capture(name: String) -> void:
	if captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null:
		image.save_png(captures.path_join(name + ".png"))

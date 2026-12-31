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
			anchored = anchored and boss.actor.global_position.distance_to(boss._landing) < 1.0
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
	var anchored := false
	var grounded := false
	var second_wind := false
	var hit_count := 0
	var last_health: int = boss.health
	var observed_landing := false
	for i in rate*112:
		if stage.completed or hero.dead: break
		await drive(world)
		if boss.health != last_health:
			hit_count += 1
			last_health = boss.health
		if world==6 and boss.task in ["tail","strike"] and boss.state==CampaignBoss.State.ATTACK and boss.elapsed>0.28 and boss.elapsed<0.62:
			anchored = anchored or boss.actor.global_position.distance_to(boss._landing)<1.0 and boss._tail_current.size()>=3
		if world==7:
			if boss.phase>=2:
				var lane: Dictionary = stage.get_node("AlisolFlightCourse").sample_vector_current(0,Vector2(653,285))
				second_wind = second_wind or not lane.is_empty() and lane.force.x<0.0
			if boss.state == CampaignBoss.State.OPEN:
				var foot:Vector2=boss.actor.global_position
				var actual:=_terrain_hit(foot.x,foot.y-12.0,foot.y+15.0)
				grounded = grounded or not actual.is_empty() and absf(actual.position.y-foot.y)<2.0
				observed_landing = true
	if world==6:
		check(anchored,"Manglón articula la cola con los pies fijos en el terreno")
	else:
		check(second_wind,"La segunda corriente conserva su fuerza lateral")
		check(grounded and observed_landing,"El ave queda sobre una roca real; no hace falta seguir un itinerario de anillas")
	check(hit_count == boss.maximum_health,"Una colisión física por segmento")
	check(stage.completed and wins == 1, "%d · victoria mediante controles reales · %.2f s" % [world,stage.seconds])
	check(hero.health > 0 and hero.health<=hp and hero.held_object == null, "Manos vacías y al menos un corazón")
	check(shots == 0, "Los tiros son opcionales")
	check(progress.is_completed("world_%02d_boss" % world), "Perfil actualizado")


func _capture(name: String) -> void:
	if captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null:
		image.save_png(captures.path_join(name + ".png"))

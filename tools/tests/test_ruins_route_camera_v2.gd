extends "res://tools/tests/test_ruins_readability_v2.gd"
## Lectura antes de abandonar un apoyo real de las seis variantes nuevas
## y de los relés de salto históricos. No cambia geometría o victoria.
## Banco focal por farol; desde él, teclado o eventos reales de pantalla.
## El salto variable es el predeterminado (no el modo fácil de pulsación).

const SITES := {
	1: [
		{"id": &"vigia","start":Vector2(17470,370),"edge":Vector2(17576,370),"target":Vector2(17740,450),"clue":["agachado","pórtico"]},
		{"id": &"patio_hundido","start":Vector2(32908,600),"edge":Vector2(32998,600),"target":Vector2(33095,640),"recovery":Vector2(33150,688),"clue":["patio","orillas"]},
	],
	2: [
		{"id": &"cantera_doble","start":Vector2(17505,418),"edge":Vector2(17600,418),"target":Vector2(17850,500),"recovery":Vector2(17790,668),"clue":["repisas","losa"]},
		{"id": &"contrafuerte","start":Vector2(39790,508),"edge":Vector2(39888,508),"target":Vector2(40095,446),"clue":["salta","contrafuerte"],"jump":true},
	],
	3: [
		{"id": &"gradas_del_templo","start":Vector2(23810,355),"edge":Vector2(23955,355),"target":Vector2(24065,450),"clue":["grada","peldaño"]},
		{"id": &"losa_ascendente","moving":true,"target":Vector2(40080,440),"clue":["losa","frenar"]},
	]
}


func _surface_at(point: Vector2) -> Dictionary:
	var ray := PhysicsRayQueryParameters2D.create(stage.to_global(point - Vector2(0,7)),stage.to_global(point + Vector2(0,8)),1)
	return stage.get_world_2d().direct_space_state.intersect_ray(ray)


func _real_surface(point: Vector2) -> bool:
	var hit := _surface_at(point)
	return not hit.is_empty() and absf(stage.to_local(hit.position).y - point.y) < 3.0


func _landed_on(point: Vector2) -> bool:
	var hit := _surface_at(point)
	if hit.is_empty() or not hero.is_on_floor() or absf(hero.position.y - point.y) >= 6.0:
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == hit.collider and contact.get_normal().dot(Vector2.UP) > 0.6:
			return true
	return false


func _free_point(point: Vector2) -> bool:
	var at := _screen(point)
	return _visible(point) and (not pad.visible or (not pad.control_rect(&"jump").has_point(at) and not pad.control_rect(&"action").has_point(at)))


func _jump_read(target: Vector2, label: String, steer: bool, relay: Node2D = null) -> bool:
	var ground := hero.position.y
	var min_y := ground
	var airborne := false
	var sample := 0
	var hidden := 0
	var first_hidden := Vector2.INF
	var captured := false
	var double_sent := false
	var health := hero.health
	_jump(true)
	for i in 145:
		if steer:
			_axis(clampf((target.x - hero.position.x - hero.velocity.x * 0.10) / 55.0,-0.87,0.87))
		await _ticks(1)
		if i == 12:
			_jump(false)
		if i == 28 and steer and not hero.is_on_floor() and absf(target.x - hero.position.x) > 85.0:
			_jump(true)
			double_sent = true
		if i == 39 and double_sent:
			_jump(false)
		min_y = minf(min_y,hero.position.y)
		airborne = airborne or not hero.is_on_floor()
		if airborne and not hero.is_on_floor() and hero.position.y < ground - 20.0:
			sample += 1
			var readable := _free_point(target)
			if not readable:
				hidden += 1
				if not first_hidden.is_finite():
					first_hidden = _screen(target)
			if not captured and hero.position.y <= ground - 92.0:
				captured = true
				await _capture(label + "-salto")
		if airborne and hero.is_on_floor() and i > 5:
			break
		if hero.dead:
			break
	_jump(false)
	_axis(0.0)
	await _ticks(4)
	print("SALTO LECTURA ",_tag," ",label," destino=",target," pico=",ground-min_y," ocultos=",hidden,"/",sample," primer oculto=",first_hidden," pie final=",hero.position)
	_check(airborne and sample > 3 and hidden == 0,
		"%s: destino físico visible durante salto variable (%d/%d cuadros)" % [label,sample-hidden,sample])
	if is_instance_valid(relay):
		for i in 100:
			if not bool(relay.get("active")):
				break
			await _ticks(1)
		return hero.is_on_floor() and not bool(relay.get("active")) and hero.health == health and not hero.dead
	return _landed_on(target) and hero.health == health and not hero.dead


func _trap_before_optional_jump() -> bool:
	var trap := stage.get_node_or_null("SolarPendulumTrap") as Node2D
	if not is_instance_valid(trap):
		return true
	for i in 100:
		if bool(trap.call("warning_for_player")) or bool(trap.call("safe_to_cross")):
			break
		await _ticks(1)
	var cues: Array[Vector2] = trap.call("camera_preview_points")
	_check(game._ruins_camera_preview.hazard_reading and _points_visible(trap,cues),
		"eje y extremos de advertencia de pesa opcional fuera de HUD antes del salto")
	if bool(trap.call("warning_for_player")):
		await _capture("contrafuerte-pesa-aviso")
		await _pause_guide(["espera","pesa","abajo"],"pista de pesa durante aviso")
		await _pause_check(func():return [trap.get("state"),trap.get("elapsed"),trap.get("angle")])
	var health := hero.health
	for i in 200:
		if bool(trap.call("safe_to_cross")) or hero.dead:
			break
		await _ticks(1)
	return _check(bool(trap.call("safe_to_cross")) and not hero.dead and hero.health == health,
		"espera real en borde seguro hasta que pesa queda en reposo")


func _trap_low_route() -> void:
	var trap := stage.get_node_or_null("SolarPendulumTrap") as Node2D
	if not is_instance_valid(trap):
		return
	await _place(Vector2(39945,600))
	var health := hero.health
	_check(await _walk(40190.0,18.0) and hero.is_on_floor() and absf(hero.position.y-600.0) < 6.0
		and hero.health == health and not game._ruins_camera_preview.hazard_reading and not bool(trap.call("warning_for_player")),
		"alternativa inferior real no arma pesa ni fuerza su encuadre")


func _site_case(plan: Dictionary) -> void:
	var site := {}
	for entry: Dictionary in stage.get_meta(&"ruins_route_variation", []):
		if entry.id == plan.id:
			site = entry
			break
	if not _check(not site.is_empty(),"sitio de ritmo real "+str(plan.id)):
		return
	var target: Vector2 = plan.target
	if bool(plan.get("moving",false)):
		var mover: ForestMovingPlatform
		for body in stage.moving_platforms:
			if body.definition.platform_id == site.moving_id:
				mover = body
				break
		if not _check(is_instance_valid(mover),"losa física diagonal"):
			return
		await _place(mover.definition.start_position)
		var arrived := false
		for i in 650:
			await _ticks(1)
			if mover.carries(hero) and mover.position.distance_to(mover.definition.end_position) < 11.0:
				arrived = true
				break
		if not _check(arrived,"Diego embarca y alcanza cota alta con losa real"):
			return
		await _pause_guide(["losa","frenar"],"pista de la losa todavía a bordo")
		_axis(0.70)
		await _ticks(5)
		_check(_free_point(target) and _real_surface(target),"desembarco visible desde la losa antes de saltar")
		await _capture("losa-desembarco")
		_check(await _jump_read(target,"losa-desembarco",true),"desembarco físico sin daño")
		var crystal: ForestCollectible
		for pickup in stage.collectibles:
			if is_instance_valid(pickup) and pickup.crystal and pickup.position == site.get("crystal_reward", Vector2.INF):
				crystal = pickup
				break
		_check(is_instance_valid(crystal) and _free_point(crystal.position) and _free_point(Vector2(40190,235)),
			"cristal opcional real y su apoyo alto visibles desde el desembarco")
	else:
		var start: Vector2 = plan.start
		var edge: Vector2 = plan.edge
		await _place(start)
		if not _check(hero.is_on_floor() and absf(hero.position.y-start.y) < 6.0 and _real_surface(start),
			"banco sobre apoyo real de "+str(plan.id)):
			return
		var reached := await _walk(edge.x,15.0)
		var ground_ok := hero.is_on_floor() and absf(hero.position.y-edge.y) < 6.0
		var point := _screen(target)
		print("SITIO LECTURA ",_tag," ",plan.id," pies=",hero.position," siguiente=",point," cámara=",game._camera.get_screen_center_position())
		_check(reached and ground_ok and _real_surface(target) and _free_point(target),
			"%s: próximo apoyo visible antes del borde (%s)" % [plan.id,point])
		if plan.has("recovery"):
			var rescue: Vector2 = plan.recovery
			var screen := _screen(rescue)
			print("RESCATE LECTURA ",_tag," ",plan.id," ",screen)
			_check(_real_surface(rescue) and _free_point(rescue),"%s: también se ve el apoyo de rescate bajo la ruta" % plan.id)
		await _capture(str(plan.id)+"-borde")
		if bool(plan.get("jump",false)):
			var safe := await _trap_before_optional_jump()
			if safe:
				_check(await _jump_read(target,str(plan.id),true),"salto al contrafuerte y repisa real")
	var clue: Array[String] = []
	if bool(plan.get("moving",false)):
		clue.assign(["desembarco","repisa"])
	elif plan.id == &"contrafuerte" and hero.position.y <= 465.0:
		clue.assign(["repisa","contrafuerte"])
	else:
		clue.assign(plan.clue)
	await _pause_guide(clue,"pista "+str(plan.id))
	if plan.id == &"contrafuerte":
		await _trap_low_route()


func _perch_descents() -> void:
	var site := {}
	for entry: Dictionary in stage.get_meta(&"ruins_route_variation", []):
		if entry.id == &"losa_ascendente":
			site = entry
			break
	if not _check(not site.is_empty() and Rect2(40110,235,155,32) in site.raised,"percha opcional real de cristal"):
		return
	for side: int in [-1,1]:
		var start := Vector2(40190,235)
		await _place(start)
		var edge := Vector2(40127,235) if side < 0 else Vector2(40248,235)
		var target := Vector2(40033,440) if side < 0 else Vector2(40342,523)
		if not _check(_landed_on(start),"banco sobre la cara física de percha"):
			continue
		var reached := await _walk(edge.x,16.0)
		var readable := _real_surface(target) and _free_point(target)
		print("PERCHA LECTURA ",_tag," lado=",side," pies=",hero.position," destino=",_screen(target)," cámara=",game._camera.get_screen_center_position())
		_check(reached and _landed_on(start) and readable,
			"percha: destino de retorno visible antes de dejar borde (%s)" % _screen(target))
		await _capture("percha-" + ("izquierda" if side < 0 else "derecha"))
		await _pause_guide(["repisa","desembarco"],"pista del cristal opcional")
		var health := hero.health
		var arrived := await _walk(target.x,18.0)
		_check(arrived and _landed_on(target) and hero.health == health and not hero.dead,
			"descenso real desde percha hacia " + ("desembarco" if side < 0 else "peldaño de salida"))


func _relay_case(phase: int) -> void:
	var first := true
	var all_relays := OS.get_environment("RUINS_ROUTE_CAMERA_ALL") == "1"
	for relay: ForestThrowTarget in stage.throw_targets:
		if not relay.has_method("landing_target") or not relay.has_method("camera_preview_points"):
			continue
		var points: Array = relay.call("camera_preview_points")
		if points.is_empty():
			continue
		await _place(stage.to_local(relay.global_position))
		_check(relay.active and hero.is_on_floor() and hero.position.distance_to(stage.to_local(relay.global_position)) < 6.0,
			"pedal de salto activo sobre apoyo real")
		var here := _world(relay,relay.call("landing_target"))
		var cues: Array[Vector2] = []
		for p in points:
			cues.append(p)
		_check(_points_visible(relay,cues),"fuente, espejo, figura y pedal de heliostato caben antes de saltar")
		if first:
			await _pause_guide(["salta","aterriza"],"pista de heliostato")
		var name := "relé-%d-%s" % [phase,relay.definition.mechanism_id]
		_check(await _jump_read(here,name,false,relay),"el salto aterriza en su propia losa y activa el relé real")
		first = false
		if not all_relays:
			break


func _legacy_clues(phase: int) -> void:
	if phase > 1:
		var entry := stage.get_node("SunRuinsStation") as SunRuinsStation
		var control := _world(entry,entry.control_points()[0])
		await _place(control - Vector2(52.0,0.0))
		var cues: Array[Vector2] = [entry.relay_source(0),entry.relay_mirror(0),entry.relay_receiver(0),entry.control_points()[0]]
		_check(_points_visible(entry,cues),"fuente, espejo, receptor y disco reales del relevo de entrada")
		await _pause_guide(["disco","siguiente"],"entrada por relés")
	for room: Node2D in stage.get_meta(&"pyramid_sand_rooms", []):
		await _place(_world(room,Vector2(-30,600)))
		var expected: Array[String] = []
		if phase == 2:
			expected.assign(["derrame","paso bajo"] if int(room.get("variant")) == 0 else ["torno","paso bajo"])
		else:
			expected.assign(["mantén","dos losas"] if int(room.get("variant")) == 0 else ["mantén","primer torno"])
		await _pause_guide(expected,"pista de sala histórica "+room.name)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://ruins-v2-route-view-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var only_size := int(OS.get_environment("RUINS_ROUTE_VIEW_HEIGHT"))
	var only_phase := int(OS.get_environment("RUINS_ROUTE_VIEW_PHASE"))
	var only_mode := OS.get_environment("RUINS_ROUTE_VIEW_MODE")
	for size: Vector2i in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
		if only_size > 0 and size.y != only_size:
			continue
		root.size = size
		root.content_scale_size = size
		for mode: String in ["normal","espejo","teclado"]:
			if not only_mode.is_empty() and only_mode != mode:
				continue
			keyboard = mode == "teclado"
			for phase: int in [1,2,3]:
				if only_phase > 0 and only_phase != phase:
					continue
				_tag = "3-%d %dx%d %s" % [phase,size.x,size.y,mode]
				_take_capture = mode == "normal" and not keyboard
				game = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase,progress)) as PackedScene).instantiate()
				game.collection_progress = CollectionProgress.new(scratch + "-%d-%d-%s.collection" % [phase,size.y,mode])
				root.add_child(game)
				current_scene = game
				stage = game.stage
				hero = stage.player
				pad = game.touch
				game.settings.classic_touch = true
				game.settings.legacy_touch_zones = false
				game.settings.left_handed = mode == "espejo"
				game.settings.show_touch = true
				game.settings.menu_reduced_motion = mode == "espejo"
				game.settings.full_jump = false
				game._apply_settings()
				pad.refresh()
				hero.collision_mask = 1
				hero.foot_sensor.collision_mask = 0
				for e in stage.enemies:
					e.set_physics_process(false)
					e.collision_layer = 0
					e._contact.monitoring = false
				await _ticks(8)
				# La aproximación desde el exterior dura más que el aviso
				# inicial de colección; dejar que expire su reloj normal.
				for tick in 460:
					if game._toast_seconds <= 0.0 and not game._story_notice_visible:
						break
					await _ticks(1)
				await _relay_case(phase)
				await _legacy_clues(phase)
				for plan: Dictionary in SITES[phase]:
					await _site_case(plan)
				if phase == 3:
					await _perch_descents()
				_stop_input()
				await _ticks(5)
				var h := float(size.x) * 0.5
				_check(game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(size.y) and
					absf(game._camera.position.x - clampf(hero.position.x + game._look_ahead,h,maxf(h,stage.DEFINITION.width-h))) <= 1.0,
					"zoom fijo y cámara X compartida")
				game.process_mode = Node.PROCESS_MODE_DISABLED
				_stop_positional_audio(game)
				await CLEANUP.flush(self)
				current_scene = null
				game.queue_free()
				await physics_frame
				await physics_frame
	for phase in [1,2,3]:
		for height in [720,540,360]:
			for mode in ["normal","espejo","teclado"]:
				for suffix in [".collection",".collection.bak",".collection.tmp"]:
					var path: String = scratch + "-%d-%d-%s" % [phase,height,mode] + suffix
					if FileAccess.file_exists(path):
						DirAccess.remove_absolute(path)
	await CLEANUP.flush(self)
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphan_start,"sin huérfanos")
	print("RUINAS CAMARA RUTAS V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)

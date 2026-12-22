extends "res://tools/tests/test_ruins_route_camera_v2.gd"
## Salto real frente a la doble onda del gigante de Ruinas. Ver su
## suelo firme es distinto de seguir a Diego al ápice. También se
## entra a un hueco auténtico para verificar que no se fabrica apoyo.
## Controles clásicos, espejo y teclado; física/daño del gigante real.

func _wait_warning(actor: BiomeEnemy) -> bool:
	for i in 270:
		await _ticks(1)
		if actor.action == BiomeEnemy.Action.TELL:
			return true
		if hero.dead or hero.health < 3:
			break
	return false


func _isolated_giant() -> void:
	var actor := stage.enemies[3] as BiomeEnemy
	if not _check(is_instance_valid(actor) and actor.kind == "pilastron" and actor.design.get("ruins_tactic",&"") == &"ground_pulse",
		"gigante histórico en escena real"):
		return
	stage.respawn_player()
	await _ticks(4)
	for other in stage.enemies:
		if other != actor:
			other.set_physics_process(false)
			other.collision_layer = 0
			other._contact.monitoring = false
			other._stomp.enabled = false
	hero.respawn(Vector2(actor._home.x+95.0,actor._home.y),3)
	hero.invulnerability = 0.0
	hero.controls.clear_virtual()
	await _ticks(8)
	if not _check(await _wait_warning(actor),"doble onda se anuncia físicamente"):
		return
	var ground := Vector2(hero.position.x, hero.position.y)
	_check(hero.is_on_floor() and _real_surface(ground) and actor.is_on_floor(),
		"el banco firme bajo ambos protagonistas existe")
	while actor.action == BiomeEnemy.Action.TELL and actor.remaining > 0.19:
		await _ticks(1)
	var before := hero.position
	var health := hero.health
	var ground_hidden := 0
	var giant_hidden := 0
	var samples := 0
	var camera_x_error := 0.0
	var min_y := before.y
	var airborne := false
	var captured := false
	_jump(true)
	for i in 130:
		await _ticks(1)
		if i >= 32:
			_jump(false)
		airborne = airborne or not hero.is_on_floor()
		min_y = minf(min_y,hero.position.y)
		if airborne and not hero.is_on_floor() and hero.position.y < before.y - 20.0:
			samples += 1
			var foot := Vector2(hero.position.x,ground.y)
			var enemy_ground := stage.to_local(actor.global_position)
			ground_hidden += int(not _free_point(foot))
			giant_hidden += int(not _free_point(enemy_ground))
			var h := root.get_visible_rect().size.x * 0.5
			camera_x_error = maxf(camera_x_error,absf(game._camera.position.x - clampf(hero.position.x + game._look_ahead,h,maxf(h,stage.DEFINITION.width-h))))
			if not captured and hero.position.y < before.y - 96.0:
				captured = true
				await _capture("gigante-salto-firme")
		if airborne and hero.is_on_floor() and i > 5:
			break
		if hero.dead:
			break
	_jump(false)
	await _ticks(6)
	_check(samples >= 10 and airborne and hero.is_on_floor() and hero.health == health and not hero.dead and actor.action == BiomeEnemy.Action.RECOVER,
		"salto real evita onda bilateral y vuelve al banco sin daño")
	print("SUELO GIGANTE ",_tag," ápice=",before.y-min_y," ocultos suelo=",ground_hidden," gigante=",giant_hidden,"/",samples," Xerror=",camera_x_error)
	_check(ground_hidden == 0 and giant_hidden == 0,
		"suelo firme y pie del gigante visibles durante el salto (%d/%d y %d/%d)" % [samples-ground_hidden,samples,samples-giant_hidden,samples])
	_check(camera_x_error < 1.0 and game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(root.get_visible_rect().size.y),
		"salto de combate no altera cámara X ni zoom")


func _gap_and_reversal() -> void:
	# La primera interrupción del terreno de 3-1 está entre x23340 y
	# 24160. Buscar la interrupción de la definición actual, no crearla.
	var sections := stage.DEFINITION.ground_sections.duplicate()
	sections.sort_custom(func(a:Rect2,b:Rect2):return a.position.x<b.position.x)
	var lip := -1.0
	for i in range(sections.size()-1):
		if sections[i+1].position.x-sections[i].end.x > 300.0:
			lip = sections[i].end.x
			break
	if not _check(lip > 0.0,"hay hueco real en la ruta"):
		return
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	await _place(Vector2(lip-130.0,600.0))
	# Giro real durante un salto sobre banco continuo. El suelo sigue
	# bajo Diego; la cámara horizontal no cambia de regla.
	_axis(0.7)
	await _ticks(5)
	_jump(true)
	var start := hero.position
	var seen_turn := false
	var x_error := 0.0
	for i in 65:
		await _ticks(1)
		if i == 8:
			_axis(-0.74)
		if i == 20:
			_jump(false)
		seen_turn = seen_turn or hero.velocity.x < -35.0
		var h := root.get_visible_rect().size.x * 0.5
		x_error = maxf(x_error,absf(game._camera.position.x-clampf(hero.position.x+game._look_ahead,h,maxf(h,stage.DEFINITION.width-h))))
		if i > 15 and hero.is_on_floor():
			break
	_stop_input()
	await _ticks(8)
	var half := root.get_visible_rect().size.x * 0.5
	var settled := absf(game._camera.position.x-clampf(hero.position.x+game._look_ahead,half,maxf(half,stage.DEFINITION.width-half)))
	print("GIRO SUELO ",_tag," inversión=",seen_turn," error de fase=",x_error," reposo=",settled," pie=",hero.position)
	_check(seen_turn and settled < 1.0 and not hero.dead and game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(root.get_visible_rect().size.y),
		"giro físico en salto no bloquea la X ni pulsa el zoom")
	# Volver al banco de observación por el sistema de recuperación.
	await _place(Vector2(lip-84.0,600.0))
	if not _check(await _walk(lip-18.0,14.0) and hero.is_on_floor(),"borde de hueco sobre apoyo real"):
		return
	_axis(0.92)
	_jump(true)
	var empty_samples := 0
	var false_landing := 0
	for i in 120:
		await _ticks(1)
		if i == 18:
			_jump(false)
		if hero.position.x > lip + 45.0 and not hero.is_on_floor():
			var query := PhysicsRayQueryParameters2D.create(hero.global_position, stage.to_global(Vector2(hero.position.x,760.0)),1)
			var hit := stage.get_world_2d().direct_space_state.intersect_ray(query)
			if hit.is_empty():
				empty_samples += 1
				var preview: RefCounted = game._ruins_camera_preview
				var target: Vector2 = preview.get("ground_landing_point") if "ground_landing_point" in preview else Vector2.INF
				if target.is_finite():
					false_landing += 1
			if empty_samples >= 4:
				break
		if hero.dead:
			break
	_stop_input()
	_check(empty_samples > 0 and false_landing == 0,
		"salto sobre hueco auténtico: no se fabrica suelo en %d/%d cuadros vacíos" % [empty_samples-false_landing,empty_samples])
	await _place(Vector2(lip-130,600))
	_check(hero.is_on_floor() and _hero_visible() and game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(root.get_visible_rect().size.y),
		"recuperación desde apoyo real devuelve encuadre sin bloqueo")


func _same_deck_jump(deck: ForestMovingPlatform, motion: int) -> void:
	var start := hero.position
	var base_y := deck.global_position.y
	var travel := 0.0
	var previous_y := deck.position.y
	var airborne := false
	var seen := 0
	var hidden := 0
	var wrong_height := 0
	var preview: RefCounted = game._ruins_camera_preview
	_jump(true)
	for i in 150:
		await _ticks(1)
		# process_frame llega antes de los _process. Un timer cero
		# se resuelve al terminar los nodos: mide la cámara dibujada,
		# no la memoria todavía perteneciente al fotograma anterior.
		await create_timer(0.0).timeout
		if i >= 32:
			_jump(false)
		airborne = airborne or not hero.is_on_floor()
		travel = maxf(travel,(base_y-deck.global_position.y)*motion)
		if airborne and not hero.is_on_floor() and hero.position.y < deck.position.y - 20.0:
			seen += 1
			hidden += int(not _free_point(stage.to_local(deck.global_position)))
			var target: Vector2 = preview.get("ground_landing_point") if "ground_landing_point" in preview else Vector2.INF
			# El controlador se actualiza al procesar; esta sonda
			# puede leer justo antes del siguiente _process. La cota
			# debe coincidir con una de las muestras físicas adyacentes,
			# no una posición prevista o congelada.
			wrong_height += int(not target.is_finite() or target.y<minf(previous_y,deck.position.y)-1.0 or target.y>maxf(previous_y,deck.position.y)+1.0)
		previous_y=deck.position.y
		if airborne and hero.is_on_floor() and i>5:
			break
		if hero.dead:
			break
	_jump(false)
	await _ticks(4)
	print("LOSA REAL ",_tag," movimiento=",motion," visible=",seen-hidden,"/",seen," cota correcta=",seen-wrong_height,"/",seen," desplazamiento=",travel," pie=",hero.position)
	_check(airborne and deck.carries(hero) and not hero.dead and hero.health==3,
		"salto real retorna sobre el mismo cuerpo de la losa")
	_check(seen>=10 and hidden==0 and wrong_height==0,
		"cara superior actual visible durante salto en losa (%d/%d)" % [seen-hidden,seen])
	_check(motion == 0 or travel>20.0,"la losa se desplaza físicamente durante salto en el sentido de su ciclo")


func _ordinary_moving_platform() -> void:
	var deck: ForestMovingPlatform
	for mover in stage.moving_platforms:
		if mover.definition.platform_id==&"ruinas_01_08_0":
			deck=mover
			break
	if not _check(is_instance_valid(deck),"losa ascensora histórica existe"):
		return
	await _place(deck.definition.start_position)
	if not _check(deck.carries(hero),"Diego se apoya de verdad en inicio de la losa"):
		return
	await _same_deck_jump(deck,0)
	# Dejar que el ciclo original haga subir la losa. No modificar
	# elapsed, velocidad, transformada ni los tiempos del mecanismo.
	for i in 300:
		await _ticks(1)
		if deck.position.y < deck.definition.start_position.y-35.0:
			break
	if not _check(deck.carries(hero) and deck.position.y<deck.definition.start_position.y-30.0,
		"pasajero asciende por ciclo físico, no por colocación artificial"):
		return
	await _same_deck_jump(deck,1)
	if not deck.carries(hero):
		return
	# El retorno descendente se practica en los tres mandos a 1200
	# (el lienzo que reprodujo el defecto). No reiniciar su reloj.
	if root.get_visible_rect().size.y == 540:
		var half_cycle:=deck.definition.stop_seconds+deck.definition.travel_seconds
		for i in 900:
			await _ticks(1)
			if deck.elapsed>half_cycle+deck.definition.stop_seconds and deck.position.y>deck.definition.end_position.y+36.0:
				break
		if not _check(deck.carries(hero) and deck.elapsed>half_cycle+deck.definition.stop_seconds and deck.position.y>deck.definition.end_position.y+30.0,
			"pasajero vuelve por el ciclo descendente original"):
			return
		await _same_deck_jump(deck,-1)
		if not deck.carries(hero):
			return
	# La columna de llegada está a la derecha. Salir hacia la izquierda
	# prueba que no persigue un apoyo que ya no existe bajo sus pies.
	_axis(-0.88)
	_jump(true)
	var empty := 0
	var false_landing := 0
	var preview: RefCounted = game._ruins_camera_preview
	for i in 130:
		await _ticks(1)
		if i==36:
			_jump(false)
		if not hero.is_on_floor() and hero.position.x < deck.position.x-deck.definition.width*0.5-6.0:
			empty+=1
			var target: Vector2 = preview.get("ground_landing_point") if "ground_landing_point" in preview else Vector2.INF
			false_landing+=int(target.is_finite())
		if empty>=4 or hero.dead:
			break
	_stop_input()
	_check(empty>=4 and false_landing==0,"salida lateral de losa: no persigue cara superior fuera del apoyo")
	await _place(deck.definition.start_position)
	_check(deck.carries(hero) and _hero_visible(),"recuperación real vuelve a la losa y encuadre")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures=arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://ruins-ground-jump-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var only_size := int(OS.get_environment("RUINS_GROUND_VIEW_HEIGHT"))
	var only_mode := OS.get_environment("RUINS_GROUND_VIEW_MODE")
	var only_case := OS.get_environment("RUINS_GROUND_VIEW_CASE")
	for size: Vector2i in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
		if only_size > 0 and only_size != size.y:
			continue
		root.size=size
		root.content_scale_size=size
		for mode: String in ["normal","espejo","teclado"]:
			if not only_mode.is_empty() and mode != only_mode:
				continue
			keyboard = mode == "teclado"
			for phase: int in [2,1]:
				if only_case == "gigante" and phase != 2 or only_case == "hueco" and phase != 1:
					continue
				_tag = "3-%d %dx%d %s" % [phase,size.x,size.y,mode]
				_take_capture=phase==2 and mode=="normal"
				game=(load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase,progress)) as PackedScene).instantiate()
				game.collection_progress=CollectionProgress.new(scratch+"-%d-%d-%s.collection" % [phase,size.y,mode])
				root.add_child(game)
				current_scene=game
				stage=game.stage
				hero=stage.player
				pad=game.touch
				game.settings.classic_touch=true
				game.settings.legacy_touch_zones=false
				game.settings.left_handed=mode=="espejo"
				game.settings.show_touch=true
				game.settings.menu_reduced_motion=mode=="espejo"
				game.settings.full_jump=false
				game._apply_settings()
				pad.refresh()
				await _ticks(8)
				if phase==2:
					await _isolated_giant()
				else:
					await _gap_and_reversal()
					await _ordinary_moving_platform()
				_stop_input()
				game.process_mode=Node.PROCESS_MODE_DISABLED
				_stop_positional_audio(game)
				await CLEANUP.flush(self)
				current_scene=null
				game.queue_free()
				await physics_frame
				await physics_frame
	for phase in [1,2]:
		for height in [720,540,360]:
			for mode in ["normal","espejo","teclado"]:
				for suffix in [".collection",".collection.bak",".collection.tmp"]:
					var path: String=scratch+"-%d-%d-%s" % [phase,height,mode]+suffix
					if FileAccess.file_exists(path):
						DirAccess.remove_absolute(path)
	await CLEANUP.flush(self)
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphan_start,"sin huérfanos")
	print("RUINAS CAMARA SALTO FIRME V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures==0 else 1)

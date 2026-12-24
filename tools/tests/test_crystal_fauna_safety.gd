extends SceneTree
## Bancos focales de las tres escenas reales de Cuevas de Cristal.
## Las pruebas de ruta completa se hacen por separado. Aquí se observa
## el daño, el aviso y la geometría con la física que usa el jugador.
const BIRD := &"crystal_echo_bird"
const MOVED := &"crystal_fauna_relocated"
const MEDIUM := &"crystal_fauna_medium"
const BODY := "res://game/features/enemies/fauna/crystal_enemy.gd"
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var scratch := "user://crystal-fauna-%d" % Time.get_ticks_usec()
var _watched_bird: BiomeEnemy
var _watched_bridge: RootBridge
var _reverse_path := PackedVector2Array()
var _reverse_end := Vector2.ZERO
var _screen_enabled := OS.has_environment("CRYSTAL_FAUNA_TOUCH")
var _screen_observe := false
var _only_screen := true
var _touch_events := 0
var _move_at := Vector2.ZERO
var _jump_at := Vector2.ZERO
var _finger := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", message])
	return ok


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		if _screen_observe and is_instance_valid(hero):
			_only_screen = _only_screen and is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty()
		if is_instance_valid(_watched_bird) and is_instance_valid(_watched_bridge) and int(_watched_bridge.get("wave_direction")) < 0:
			if _watched_bird.action == BiomeEnemy.Action.STRIKE and _reverse_path.is_empty():
				_reverse_path = (_watched_bird.get("_body_path") as PackedVector2Array).duplicate()
			if _watched_bird.action == BiomeEnemy.Action.RECOVER and _watched_bird.strike_count >= 2 and _reverse_end == Vector2.ZERO:
				_reverse_end = _watched_bird.global_position


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	root.size = Vector2i(640, 360) if OS.has_environment("CRYSTAL_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1, 2, 3]:
		await _open(phase)
		await _layout(phase)
		if phase == 1:
			await _charge()
			await _dive()
			await _ring()
		elif phase == 2:
			await _volley()
			await _echo_crossing()
		else:
			await _claw()
		await CLEAN.retire_scene(self, main)
		main = null
		stage = null
		hero = null
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("CRISTAL · FAUNA SEGURA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open(phase: int) -> void:
	var path := "res://game/boot/campaign/world_05/level_%02d.tscn" % phase
	main = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = stage.player
	if OS.has_environment("CRYSTAL_FAUNA_REDUCED"):
		main.settings.menu_reduced_motion = true
		main._apply_settings()
	if _screen_enabled:
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.left_handed = OS.has_environment("CRYSTAL_FAUNA_MIRROR")
		main.settings.show_touch = true
		main.settings.gesture_scale = 1.0
		main.settings.full_jump = true
		main.settings.automatic_run = true
		main._apply_settings()
		main.touch.refresh()
		await process_frame
		var area: Rect2 = main.touch._play_area
		_move_at = area.position + area.size * Vector2(0.74 if main.settings.left_handed else 0.26, 0.65)
		_jump_at = main.touch.control_rect(&"jump").get_center()
		_finger = false
	await _step(6)


func _layout(phase: int) -> void:
	var layout := stage.DEFINITION
	# Cargar los compositores en ejecución, no retener sus clases y
	# cachés estáticas en el script de SceneTree hasta cerrar Godot.
	var fauna: Script = load("res://game/features/enemies/fauna/biome_fauna.gd")
	var encounters: Script = load("res://game/features/levels/enemy_encounters.gd")
	var pacing: Variant = stage.get("route_pacing")
	var baseline: Variant = fauna.populate(encounters.populate(pacing.compact(stage.original_definition), pacing), pacing)
	var roster := {}
	var moved: Dictionary = stage.get_meta(MOVED, {})
	for i in stage.enemies.size():
		var enemy := stage.enemies[i] as BiomeEnemy
		var spec: Vector4 = layout.enemy_spawns[i]
		roster[enemy.kind] = 1 + int(roster.get(enemy.kind, 0))
		_check(enemy.spawn_index == i and enemy.kind == layout.enemy_kinds[i] and enemy.has_visible_art() \
				and enemy.get_script().resource_path == BODY and enemy._home == Vector2(spec.x, spec.y),
			"5-%d #%d: índice y raster original en clase nativa aislada" % [phase, i])
		if enemy.is_flyer():
			var clear := true
			for sample in 31:
				var tr := enemy.global_transform
				tr.origin = stage.to_global(enemy.flight_position(float(sample) * 0.43))
				clear = clear and not enemy.test_move(tr, Vector2.ZERO, null, 0.02, true)
			_check(clear, "5-%d #%d: cuerpo de vuelo despejado durante 31 puntos de patrulla" % [phase, i])
		else:
			var support := true
			for x in [enemy.patrol.x, spec.x, enemy.patrol.y]:
				var at := stage.to_global(Vector2(x, spec.y))
				var ray := PhysicsRayQueryParameters2D.create(at - Vector2(0, 7), at + Vector2(0, 9), 1)
				support = support and not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
			_check(support, "5-%d #%d: ambos bordes/centro sobre apoyo real" % [phase, i])
	var historical:int=baseline.enemy_kinds.size()
	var branches:=stage.has_meta(&"campaign_fork_routes_v2")
	var added:int=3 if branches else 0
	var expansion:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var historical_end:=historical+added
	var new_nodes:=stage.enemies.slice(historical_end)
	var extension_valid:=new_nodes.is_empty() if expansion.is_empty() else (int(expansion.old_enemy_count)==historical_end and new_nodes.size()>=4 and new_nodes.all(func(e):return e.has_meta(&"campaign_expansion_v4") and e._home.x>=float(expansion.start)))
	_check(layout.enemy_kinds.slice(0,historical) == baseline.enemy_kinds and layout.enemy_spawns.size() == historical_end+new_nodes.size() \
			and roster.size() == phase+2 and stage.enemies.size()==[11,14,15][phase-1]+added+new_nodes.size() \
			and (not branches or stage.enemies.slice(historical,historical_end).all(func(e):return not String(e.fork_route_id).is_empty())) and extension_valid,
		"5-%d: índices históricos, 3/4/5 especies y refuerzos sólo en galería o ampliación" % phase)
	if phase == 2:
		var idx := int(stage.get_meta(BIRD, -1))
		_check(idx == 4 and moved.size() == 1 and moved.get(idx) == baseline.enemy_spawns[idx] \
				and layout.enemy_kinds[idx] == "prismaleta", "5-2: sólo se reubica la plaza histórica del murciélago")
		var medium := stage.enemies[int(stage.get_meta(&"big_fauna_index", -1))] as BiomeEnemy
		_check(medium._height == 104.0 and str(medium.design.tactical_size) == "faceta", "5-2: conserva Geodín gigante físico")
	else:
		var idx := int(stage.get_meta(MEDIUM, -1))
		if _check(idx >= 0, "5-%d: un ejemplar mediano colocado en apoyo abierto" % phase):
			var medium := stage.enemies[idx] as BiomeEnemy
			var body := medium.get_child(0) as CollisionShape2D
			var native: Dictionary = fauna.profile(medium.kind)
			_check(medium._height > float(native.height) and medium._height < 75.0 and medium._half_width > float(native.half_width) \
					and is_equal_approx(body.shape.size.x, medium._half_width * 2.0) and medium._stomp.half_width > float(native.half_width),
				"5-%d: escala, sensor de pisotón y ancho físico de mediano coinciden" % phase)


func _start_at(at: Vector2) -> void:
	stage.respawn_player()
	await _step(4)
	hero.respawn(at, 3)
	hero.invulnerability = 0.0
	hero.controls.clear_virtual()
	await _step(8)


func _wait_tell(enemy: BiomeEnemy) -> bool:
	for i in 200:
		if enemy.action == BiomeEnemy.Action.TELL:
			return true
		if hero.health != 3 or hero.dead:
			break
		await _step(1)
	return false


func _wait_recover(enemy: BiomeEnemy) -> bool:
	for i in 180:
		if enemy.action == BiomeEnemy.Action.RECOVER:
			return true
		await _step(1)
	return false


func _wait_strike(actor: BiomeEnemy) -> bool:
	for i in 200:
		if actor.action == BiomeEnemy.Action.STRIKE:
			return true
		if hero.dead or not actor.active:
			break
		await _step(1)
	return false


func _charge() -> void:
	var actor := stage.enemies[2] as BiomeEnemy
	await _start_at(actor._home + Vector2(-105, 0))
	if not _check(actor.kind == "geodin" and await _wait_tell(actor), "5-1: Geodín prepara embestida ante Diego en suelo firme"):
		return
	var time := actor.remaining
	_check(actor.get("_body_path").is_empty() and actor.duration >= 0.624 and actor.duration <= 0.912 and hero.health == 3 and bool(actor.call("_natural_tell")),
		"sin carril futuro, preparación anatómica y daño cero")
	paused = true
	await _step(20)
	_check(actor.remaining == time and actor.get("_body_path").is_empty(), "pausa conserva gesto y cronómetro")
	paused = false
	if not _check(await _wait_strike(actor), "Geodín compromete embestida al salir"):
		return
	var plan: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
	var actual_contact := false
	var error := 0.0
	var samples := 0
	var stable := true
	_check(plan.size() >= 3 and absf(plan[-1].x - plan[0].x) > 40.0, "trayectoria física calculada en el instante de salir")
	for i in 180:
		if actor.action == BiomeEnemy.Action.RECOVER:
			break
		if actor.action == BiomeEnemy.Action.STRIKE:
			var fraction := smoothstep(0.0, 1.0, 1.0 - actor.remaining / actor.duration)
			var expected := actor.call("_path_point", fraction) as Vector2
			error = maxf(error, absf(actor.global_position.x - expected.x))
			stable = stable and actor.get("_body_path") == plan
			samples += 1
			actual_contact = actual_contact or actor._struck
		await _step(1)
	_check(stable and samples > 12 and error < 14.0, "embestida ejecutada en carril fijo (%d muestras, error %.2fpx)" % [samples, error])
	_check(actual_contact and hero.health == 2, "permanecer junto al cuerpo cuesta un corazón por contacto real")
	await _start_at(actor._home + Vector2(-105, 0))
	if _check(await _wait_tell(actor), "5-1: reintentar desde su plaza"):
		var strikes := actor.strike_count
		main.set_process(false)
		main._camera.position = actor.position + Vector2(1700, 0)
		main._camera.force_update_scroll()
		await _step(100)
		_check(actor.strike_count == strikes and hero.health == 3, "no hay daño ni inicio de golpe fuera de cámara")
		main.set_process(true)


func _dive() -> void:
	var actor := stage.enemies[1] as BiomeEnemy
	await _start_at(actor._home + Vector2(-120, 115))
	if not _check(actor.kind == "prismaleta" and await _wait_tell(actor), "5-1: Prismaleta anticipa con alas"):
		return
	_check(actor.get("_body_path").is_empty() and hero.health == 3, "sin carril anunciado ni daño previo")
	if not _check(await _wait_strike(actor), "Prismaleta se compromete al picar"):
		return
	var path: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
	var aim := actor.aimed_at
	var stable := path.size() >= 3
	hero.controls.set_virtual_axis(-1.0)
	for i in 100:
		if actor.action != BiomeEnemy.Action.STRIKE:
			break
		stable = stable and actor.get("_body_path") == path and actor.aimed_at == aim
		await _step(1)
	hero.controls.clear_virtual()
	_check(stable, "cambiar de dirección tras salir no reorienta el picado")
	_check(hero.health >= 2, "como máximo un corazón por el vuelo")
	await _start_at(actor._home + Vector2(-120, 115))
	if _check(await _wait_tell(actor) and await _wait_strike(actor), "picado físico si Diego se queda"):
		await _wait_recover(actor)
		_check(hero.health == 2 and actor._struck, "el picado real puede quitar un corazón, no el gesto")


func _ring() -> void:
	var actor := stage.enemies[4] as BiomeEnemy
	await _start_at(Vector2(actor._home.x - 24, 600))
	if not _check(actor.kind == "pulsarra" and await _wait_tell(actor), "5-1: Pulsarra tensa lengüetas"):
		return
	_check(actor.get("_pulse_contour").is_empty() and hero.health == 3, "no aparece círculo futuro")
	if not _check(await _wait_strike(actor), "Pulsarra emite físicamente la onda"):
		return
	var center: Vector2 = actor.get("_pulse_origin")
	await _step(4)
	var circle: PackedVector2Array = (actor.get("_pulse_contour") as PackedVector2Array).duplicate()
	_check(circle.size() == 21 and circle[0].distance_to(center) <= float(actor.design.reach) + 0.1,
		"contorno de la onda emitida mide radio real")
	_check(actor.get("_pulse_origin") == center, "onda no sigue a Diego")
	var samples_before := actor.remaining
	var draws := [0]
	var counter := func(): draws[0] += 1
	actor.draw.connect(counter)
	main.set_process(false)
	main._camera.position = actor.position + Vector2(1650, 0)
	main._camera.force_update_scroll()
	await _step(5)
	var cleared := int(draws[0])
	await _step(5)
	var invisible_draws := int(draws[0]) - cleared
	actor.draw.disconnect(counter)
	_check(actor.remaining < samples_before and actor.get("_pulse_contour").is_empty() and not actor._attack_drawing_live
		and invisible_draws == 0, "onda fuera de cámara sigue su tiempo sin dibujos ocultos")
	await _wait_recover(actor)
	main.set_process(true)
	await _start_at(Vector2(actor._home.x - 24, 600))
	if _check(await _wait_tell(actor) and await _wait_strike(actor), "la onda vuelve a ser evitable desde la salida real"):
		var mark := hero.position.x
		var emitted: Vector2 = actor.get("_pulse_origin")
		hero.controls.automatic_run = true
		hero.controls.set_virtual_axis(-1.0)
		await _wait_recover(actor)
		# La retirada continúa tras expandirse la onda física.
		await _step(ceili(0.35*Engine.physics_ticks_per_second))
		hero.controls.clear_virtual()
		_check(hero.health == 3 and hero.position.x < mark - 110.0 and actor.get("_pulse_origin") == emitted,
			"huir de la onda ya emitida conserva tres corazones y supera 110px")
	await _start_at(Vector2(actor._home.x - 24, 600))
	if _check(await _wait_tell(actor) and await _wait_strike(actor), "onda real si Diego se queda"):
		await _wait_recover(actor)
		_check(hero.health == 2 and actor._struck, "permanecer dentro de la onda emitida cuesta un corazón")


func _volley() -> void:
	var actor := stage.enemies[6] as BiomeEnemy
	await _start_at(actor._home + Vector2(-120, 0))
	if not _check(actor.kind == "resonajo" and await _wait_tell(actor), "5-2: Resonajo prepara dos esquirlas"):
		return
	_check(actor.get("_volley_paths").is_empty() and hero.health == 3, "sin arcos de predicción")
	if not _check(await _wait_strike(actor), "Resonajo inicia la serie"):
		return
	var paths: Array[PackedVector2Array] = actor.get("_volley_paths")
	var origin: Vector2 = actor.get("_volley_origin")
	var high := INF
	var low := INF
	if paths.size() == 2:
		for p in paths[0]: low = minf(low, p.y)
		for p in paths[1]: high = minf(high, p.y)
	_check(paths.size() == 2 and paths[0][0] == origin and paths[1][0] == origin and high < low - 25.0,
		"dos lanzamientos físicos, uno bajo y otro alto")
	hero.controls.set_virtual_axis(-1.0)
	var first_age := -1.0
	var second_age := -1.0
	var stable := true
	for i in 180:
		if actor.action == BiomeEnemy.Action.STRIKE:
			var age := actor.duration - actor.remaining
			if first_age < 0 and int(actor.get("_volley_emitted")) == 1: first_age = age
			if second_age < 0 and int(actor.get("_volley_emitted")) == 2: second_age = age
			stable = stable and actor.get("_volley_paths") == paths
		if actor.action == BiomeEnemy.Action.RECOVER: break
		await _step(1)
	hero.controls.clear_virtual()
	_check(stable and first_age >= 0.0 and second_age - first_age >= 0.25 and second_age - first_age <= 0.36,
		"trayectorias comprometidas, emisiones separadas %.3fs" % (second_age-first_age))
	await _step(100)
	_check(actor._attacks.is_empty(), "esquirlas caducan; no quedan proyectiles al volver")
	await _start_at(actor._home + Vector2(-85, 0))
	if _check(await _wait_tell(actor) and await _wait_strike(actor), "esquirlas físicas si Diego se queda"):
		await _wait_recover(actor)
		await _step(ceili(0.55 * Engine.physics_ticks_per_second))
		_check(hero.health == 2, "la esquirla real puede quitar un corazón, no la preparación")


func _echo_crossing() -> void:
	var idx := int(stage.get_meta(BIRD, -1))
	if not _check(idx >= 0, "5-2: se encuentra el enlace histórico al primer puente"):
		return
	var actor := stage.enemies[idx] as BiomeEnemy
	var bridge := stage.bridges[0]
	var heard: Array[int] = []
	_check(actor.get("echo_bridge") == bridge and actor.entrance_ready and actor.design.echo_crossing,
		"5-2: Prismaleta visible desde la orilla enlaza el pulso del mecanismo real")
	if not _check(bridge.has_signal(&"resonance_pulsed"), "5-2: el puente emite la señal física del eco"):
		return
	bridge.connect(&"resonance_pulsed", func(note: int): heard.append(note))
	# Preparar una sala ya desbloqueada sin emitir la señal ni fijar
	# estados del enemigo: el propio contacto envía el pulso inferior.
	await _start_at(bridge.to_global(bridge.call("shore_point", 1)))
	bridge.restore_open()
	await _step(8)
	if not _check(await _wait_tell(actor), "5-2: la placa baja activa el cruce al pisarla de verdad"):
		return
	_check(actor.get("_body_path").is_empty() and actor.duration >= 0.696 and actor.duration <= 1.008 and bool(actor.call("_natural_tell")),
		"el eco anticipa con alas, sin carril táctico ni ruta fijada antes de la salida")
	var seconds := actor.remaining
	paused = true
	await _step(20)
	_check(actor.remaining == seconds and actor.get("_body_path").is_empty(), "pausa congela el gesto del murciélago")
	paused = false
	if not _check(await _wait_strike(actor), "la salida de Prismaleta se compromete físicamente"):
		return
	var path: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
	var ceiling := bridge.position.y - 145.0
	_check(path.size() >= 10 and path[-1].x - path[0].x > 205.0 and Array(path).all(func(p: Vector2): return p.y < ceiling),
		"el vuelo recorre más de 205px sobre las terrazas, sin invadir las recepciones")
	_check(path.size() >= 2 and Array(path).all(func(p: Vector2): return p.y >= path[0].y - 0.1),
		"el eco cruza sin ganar altura ni escapar de un salto")
	await _wait_recover(actor)
	_check(actor.strike_count > 0 and hero.health == 3 and actor.global_position.distance_to(path[-1]) < 8.0,
		"la onda produce un vuelo físico y deja libre la recepción sin castigar a quien espera abajo")
	var right_perch: Vector2 = actor.get("_echo_perch")
	await _step(25)
	_check(right_perch.x > bridge.position.x + bridge.definition.bridge_rect.size.x * 0.64 and actor.position.distance_to(right_perch) < 30.0,
		"el murciélago descansa al otro lado; no regresa por la recepción inmediatamente")
	var pieces: Array = bridge.get("piece_rects")
	var decks: Array = bridge.get("decks")
	_screen_observe = _screen_enabled
	_only_screen = true
	_touch_events = 0
	var first_x := bridge.to_global((pieces[0] as Rect2).get_center()).x
	var receiver := int(bridge.call("reception_index"))
	var receive_x := bridge.to_global((pieces[receiver] as Rect2).get_center()).x
	_check(await _walk_to(first_x) and await _jump_to_deck(receive_x, decks[receiver], bridge) and hero.health == 3
		and bool(bridge.get("pinned")) and int(bridge.get("pulse_count")) == 2,
		"esperar el vuelo permite alcanzar y fijar físicamente la placa elevada con toda la fauna activa")
	_check(heard == [0,1] and int(actor.get("echo_crossings")) == 1 and int(actor.get("echo_warnings")) == 1,
		"dos recepciones emiten exactamente dos notas y un vuelo, sin acumulación al mantener el pie")
	# Observar la primera onda inversa durante los contactos, aunque el
	# tiempo de vuelo concluya antes de que terminemos de frenar.
	_watched_bird = actor
	_watched_bridge = bridge
	_reverse_path.clear()
	_reverse_end = Vector2.ZERO
	var farther := true
	for piece in range(receiver + 1, pieces.size()):
		var x := bridge.to_global((pieces[piece] as Rect2).get_center()).x
		farther = farther and await _jump_to_deck(x, decks[piece], bridge)
		if not farther:
			break
		if piece == 2:
			var full_jump_reach := hero.tuning.jump_speed * hero.tuning.jump_speed / (2.0 * hero.tuning.gravity)
			_check(hero.global_position.y - actor._stomp.global_position.y <= full_jump_reach + actor._stomp.top_tolerance,
				"la cota real de la percha queda al alcance vertical desde la terraza superior")
	var right := bridge.to_global(bridge.call("shore_point", -1))
	if _check(farther and await _walk_to(right.x + 82.0) and hero.health == 3,
		"travesía completa hacia la otra orilla, fauna y colisiones activas, tres corazones intactos"):
		for wait in 210:
			if _reverse_end != Vector2.ZERO:
				break
			await _step(1)
		if _check(_reverse_path.size() >= 3 and heard == [0,1,0] and int(bridge.get("wave_direction")) == -1,
			"la primera pisada de la orilla opuesta emite el retorno y anuncia otro vuelo"):
			_check(_reverse_path[-1].x < _reverse_path[0].x - 190.0,
				"al volver, el murciélago vuela de su nueva percha en sentido contrario")
			_check(Array(_reverse_path).all(func(p: Vector2): return p.y >= _reverse_path[0].y - 0.1),
				"el eco de regreso tampoco gana altura")
			_check(hero.health == 3 and _reverse_end.distance_to(_reverse_path[-1]) < 8.0 and actor.strike_count == 2,
				"la vuelta queda libre sin exigir esquiva ciega ni volver a disparar el eco")
			var reverse_receiver := int(bridge.call("reception_index"))
			var first_reverse := bridge.to_global((pieces[-1] as Rect2).get_center()).x
			var receiver_reverse := bridge.to_global((pieces[reverse_receiver] as Rect2).get_center()).x
			var back := await _walk_to(right.x) and await _walk_to(first_reverse) and await _jump_to_deck(receiver_reverse, decks[reverse_receiver], bridge)
			for piece in range(reverse_receiver - 1, -1, -1):
				var x := bridge.to_global((pieces[piece] as Rect2).get_center()).x
				back = back and await _jump_to_deck(x, decks[piece], bridge)
				if not back:
					break
			var left := bridge.to_global(bridge.call("shore_point", 1)).x
			_check(back and await _walk_to(left - 82.0) and hero.health == 3,
				"recorre también los cinco apoyos reales hacia la orilla inicial, con el murciélago vivo y sin daño")
	_watched_bird = null
	_watched_bridge = null
	# La recepción no está enganchada a la vida ni a la fase de ataque.
	# Preparar una arena focal con el animal ya derrotado; los pasos
	# siguientes siguen usando el cuerpo y el pulso del puente real.
	stage.respawn_player()
	await _step(5)
	_check(actor.get("_echo_pending") == 0.0 and actor.get("_body_path").is_empty() and actor.action == BiomeEnemy.Action.ROAM
		and actor.get("_echo_perch") == actor._home,
		"reintento normal limpia el vuelo pendiente y restaura la percha, sin duplicar la plaza")
	actor.defeat(false)
	await _step(3)
	hero.respawn(bridge.to_global(bridge.call("shore_point", 1)), 3)
	hero.invulnerability = 0.0
	bridge.restore_open()
	await _step(40)
	_check(int(bridge.get("pulse_count")) == 1 and await _walk_to(first_x) and await _jump_to_deck(receive_x, decks[receiver], bridge)
		and bool(bridge.get("pinned")) and hero.health == 3,
		"puente independiente: con Prismaleta derrotado, los contactos reales completan ambos pulsos")
	if _screen_enabled:
		_check(_only_screen and _touch_events > 200,
			"placa/recepción/travesía con contactos reales de pantalla, sin eje virtual ni acciones virtuales (%d eventos del arnés; espejo=%s)" % [_touch_events, str(main.settings.left_handed)])
	_screen_observe = false


func _screen_touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	root.push_input(event, true)
	_touch_events += 1


func _input_axis(value: float) -> void:
	if not _screen_enabled:
		hero.controls.set_virtual_axis(value)
		return
	if _finger:
		_screen_touch(10, _move_at, false)
		_finger = false
	if absf(value) < 0.13:
		return
	_screen_touch(10, _move_at, true)
	_finger = true
	var event := InputEventScreenDrag.new()
	event.index = 10
	# Convertir el eje pedido a la distancia actual del mando táctil.
	# En tableta el umbral inicial crece: un arrastre de 15px sería
	# un toque todavía pendiente, no movimiento (el arnés se detenía
	# 13px antes del centro sin que Diego tuviera un fallo físico).
	var travel: float = main.touch._travel
	var dead: float = main.touch._dead_zone
	var threshold: float = main.touch._tap_slop + 1.4
	var pixels := signf(value) * maxf(threshold, dead + pow(absf(value), 1.0 / 0.82) * (travel - dead))
	event.position = _move_at + Vector2(pixels, 0)
	root.push_input(event, true)
	_touch_events += 1


func _input_stop() -> void:
	_input_axis(0.0)
	hero.controls.clear_virtual()


func _input_jump() -> void:
	if not _screen_enabled:
		hero.controls.request_tap_jump()
		return
	_screen_touch(11, _jump_at, true)
	_screen_touch(11, _jump_at, false)


func _walk_to(x: float) -> bool:
	for tick in 145:
		var difference := x - hero.position.x
		var error := difference - hero.velocity.x * 0.11
		_input_axis(clampf(error / 41.0, -0.91, 0.91) if absf(error) > 4.0 else 0.0)
		await _step(1)
		if hero.dead:
			break
		if absf(difference) < 10.0 and absf(hero.velocity.x) < 18.0 and hero.is_on_floor():
			_input_stop()
			return true
	_input_stop()
	return false


func _jump_to_deck(x: float, collider: CollisionShape2D, bridge: RootBridge) -> bool:
	_input_jump()
	for tick in 100:
		var difference := x - hero.position.x - hero.velocity.x * 0.11
		_input_axis(clampf(difference / 41.0, -0.91, 0.91) if absf(difference) > 4.0 else 0.0)
		await _step(1)
		if hero.dead:
			break
		if tick > 12 and hero.is_on_floor():
			for i in hero.get_slide_collision_count():
				if hero.get_slide_collision(i).get_collider() == collider.get_parent():
					_input_stop()
					for wait in 35:
						if int(bridge.get("pulse_count")) == 2:
							return true
						await _step(1)
					return false
	_input_stop()
	return false


func _claw() -> void:
	var actor := stage.enemies[4] as BiomeEnemy
	await _start_at(actor._home + Vector2(-65, 0))
	if not _check(actor.kind == "esquirlin" and await _wait_tell(actor), "5-3: Esquirlín levanta su pinza"):
		return
	_check(bool(actor.call("_natural_tell")) and actor._trace.is_empty() and hero.health == 3, "pinza anticipa con gesto, no línea")
	if not _check(await _wait_strike(actor), "Esquirlín compromete lado y alcance"):
		return
	var origin := actor._locked_lateral_origin
	var tip := actor._locked_lateral_tip
	var stable := tip.x < origin.x and absf(tip.y-origin.y) < 1.0 and absf(tip.x-origin.x) <= float(actor.design.reach)+0.1
	hero.controls.set_virtual_axis(-1.0)
	for i in 100:
		if actor.action != BiomeEnemy.Action.STRIKE: break
		stable = stable and actor._locked_lateral_origin == origin and actor._locked_lateral_tip == tip
		await _step(1)
	hero.controls.clear_virtual()
	_check(stable and hero.health >= 2, "pinza conserva lado y alcance durante el golpe; máximo un corazón")
	await _start_at(actor._home + Vector2(-65, 0))
	if _check(await _wait_tell(actor) and await _wait_strike(actor), "pinza física si Diego se queda"):
		await _wait_recover(actor)
		_check(hero.health == 2 and actor._struck, "permanecer ante la pinza cuesta un corazón, no el gesto")

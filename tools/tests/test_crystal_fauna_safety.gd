extends SceneTree
## Bancos focales de las tres escenas reales de Cuevas de Cristal.
## Las pruebas de ruta completa se hacen por separado. Aquí se observa
## el daño, el aviso y la geometría con la física que usa el jugador.
const PLAN := preload("res://game/features/enemies/fauna/crystal_fauna_plan.gd")
const BODY := "res://game/features/enemies/fauna/crystal_enemy.gd"
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var scratch := "user://crystal-fauna-%d" % Time.get_ticks_usec()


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


func _run() -> void:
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
	await _step(6)


func _layout(phase: int) -> void:
	var layout := stage.DEFINITION
	var baseline := BiomeFauna.populate(EnemyEncounters.populate(stage.route_pacing.compact(stage.original_definition), stage.route_pacing), stage.route_pacing)
	var roster := {}
	var moved: Dictionary = stage.get_meta(PLAN.MOVED, {})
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
	_check(layout.enemy_kinds == baseline.enemy_kinds and layout.enemy_spawns.size() == baseline.enemy_spawns.size() \
			and roster.size() == phase + 2 and stage.enemies.size() == [11,14,15][phase - 1],
		"5-%d: roster, índice, densidad y progresión 3/4/5 intactos" % phase)
	if phase == 2:
		var idx := int(stage.get_meta(PLAN.BIRD, -1))
		_check(idx == 4 and moved.size() == 1 and moved.get(idx) == baseline.enemy_spawns[idx] \
				and layout.enemy_kinds[idx] == "prismaleta", "5-2: sólo se reubica la plaza histórica del murciélago")
		var medium := stage.enemies[int(stage.get_meta(&"big_fauna_index", -1))] as BiomeEnemy
		_check(medium._height == 104.0 and str(medium.design.tactical_size) == "faceta", "5-2: conserva Geodín gigante físico")
	else:
		var idx := int(stage.get_meta(PLAN.MEDIUM, -1))
		if _check(idx >= 0, "5-%d: un ejemplar mediano colocado en apoyo abierto" % phase):
			var medium := stage.enemies[idx] as BiomeEnemy
			var body := medium.get_child(0) as CollisionShape2D
			var native := BiomeFauna.profile(medium.kind)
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


func _charge() -> void:
	var actor := stage.enemies[2] as BiomeEnemy
	await _start_at(actor._home + Vector2(-105, 0))
	if not _check(actor.kind == "geodin" and await _wait_tell(actor), "5-1: Geodín avisa de su embestida ante Diego en suelo firme"):
		return
	var plan: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
	var time := actor.remaining
	_check(plan.size() >= 3 and absf(plan[-1].x - plan[0].x) > 85.0 and actor.duration >= 0.98 and hero.health == 3,
		"carril físico %.1fpx, preparación %.2fs, daño cero durante el aviso" % [absf(plan[-1].x - plan[0].x), actor.duration])
	paused = true
	await _step(20)
	_check(actor.remaining == time and actor.get("_body_path") == plan, "pausa conserva dirección y cronómetro")
	paused = false
	var error := 0.0
	var samples := 0
	var max_x := plan[0].x
	var min_x := plan[0].x
	var actual_contact := false
	for i in 180:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			var fraction := smoothstep(0.0, 1.0, 1.0 - actor.remaining / actor.duration)
			var expected := actor.call("_path_point", fraction) as Vector2
			error = maxf(error, absf(actor.global_position.x - expected.x))
			max_x = maxf(max_x, actor.global_position.x)
			min_x = minf(min_x, actor.global_position.x)
			samples += 1
			actual_contact = actual_contact or actor._struck
		if actor.action == BiomeEnemy.Action.RECOVER:
			break
	_check(samples > 15 and error < 9.0 and absf(actor.global_position.x - plan[-1].x) < 9.0, "embestida ejecutada en carril fijo con %d muestras, error %.2fpx, x %.1f..%.1f" % [samples, error, min_x, max_x])
	_check(actual_contact and hero.health == 2, "permanecer en la línea cuesta exactamente un corazón por contacto real")
	await _start_at(actor._home + Vector2(-105, 0))
	if _check(await _wait_tell(actor), "5-1: avisa también al reintentar desde su plaza"):
		var fixed: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
		var x := hero.position.x
		hero.controls.set_virtual_axis(-0.88)
		for i in 100:
			await _step(1)
			if actor.action == BiomeEnemy.Action.STRIKE:
				_check(actor.get("_body_path") == fixed, "Geodín no gira al cambiar de dirección Diego")
				break
		hero.controls.clear_virtual()
		await _wait_recover(actor)
		_check(hero.health == 3 and hero.position.x < x - 115.0 and hero.is_on_floor(), "se esquiva con marcha real por el mismo patio, sin daño ni inmunidad")
	await _start_at(actor._home + Vector2(-105, 0))
	if _check(await _wait_tell(actor), "tercer aviso para probar salida de cámara"):
		var strikes := actor.strike_count
		main.set_process(false)
		main._camera.position = actor.position + Vector2(1700, 0)
		main._camera.force_update_scroll()
		await _step(100)
		_check(actor.strike_count == strikes and actor.action != BiomeEnemy.Action.TELL and hero.health == 3,
			"un aviso retirado de pantalla no termina en daño invisible")
		main.set_process(true)


func _dive() -> void:
	var actor := stage.enemies[1] as BiomeEnemy
	await _start_at(actor._home + Vector2(-120, 115))
	if not _check(actor.kind == "prismaleta" and await _wait_tell(actor), "5-1: Prismaleta asoma y anuncia el picado antes de dañar"):
		return
	var path: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
	_check(path.size() >= 3 and path[-1].y > path[0].y + 55.0 and hero.health == 3, "el aviso sigue un arco descendente real, no una diagonal falsa")
	var aim := actor.aimed_at
	var first := hero.position.x
	hero.controls.set_virtual_axis(-1.0)
	for i in 100:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			_check(actor.get("_body_path") == path and actor.aimed_at == aim, "cambio de dirección durante aviso no cambia carril del picado")
			break
	hero.controls.clear_virtual()
	await _wait_recover(actor)
	_check(hero.health == 3 and hero.position.x < first - 110.0, "contrajuego real de retirada sin daño de alas")


func _ring() -> void:
	var actor := stage.enemies[4] as BiomeEnemy
	await _start_at(Vector2(actor._home.x - 24, 600))
	if not _check(actor.kind == "pulsarra" and await _wait_tell(actor), "5-1: Pulsarra abre un anillo de aviso antes de la resonancia"):
		return
	var center: Vector2 = actor.get("_pulse_origin")
	var circle: PackedVector2Array = (actor.get("_pulse_contour") as PackedVector2Array).duplicate()
	_check(circle.size() == 21 and circle[0].distance_to(center) <= float(actor.design.reach) + 0.1 and hero.health == 3,
		"contorno del aviso mide el radio de daño real y corta la piedra")
	var left := hero.position.x
	hero.controls.set_virtual_axis(-0.85)
	for i in 75:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			_check(actor.get("_pulse_origin") == center, "onda de Pulsarra no sigue a Diego al alejarse")
			break
	hero.controls.clear_virtual()
	await _wait_recover(actor)
	_check(hero.health == 3 and hero.position.x < left - 100, "salir de la circunferencia es un contrajuego suficiente")


func _volley() -> void:
	var actor := stage.enemies[6] as BiomeEnemy
	await _start_at(actor._home + Vector2(-120, 0))
	if not _check(actor.kind == "resonajo" and await _wait_tell(actor), "5-2: Resonajo prepara dos esquirlas sobre terreno firme"):
		return
	var paths: Array[PackedVector2Array] = actor.get("_volley_paths")
	var origin: Vector2 = actor.get("_volley_origin")
	var high := INF
	var low := INF
	for p in paths[0]: low = minf(low, p.y)
	for p in paths[1]: high = minf(high, p.y)
	_check(paths.size() == 2 and paths[0][0] == origin and paths[1][0] == origin and high < low - 25.0 and hero.health == 3,
		"dos arcos predecibles, uno bajo y otro alto (ápices %.1f / %.1f)" % [low, high])
	var mark := hero.position.x
	hero.controls.set_virtual_axis(-0.85)
	var first_age := -1.0
	var second_age := -1.0
	for i in 180:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			var age := actor.duration - actor.remaining
			if first_age < 0.0 and int(actor.get("_volley_emitted")) == 1:
				first_age = age
				_check(actor.get("_volley_paths") == paths, "la trayectoria anunciada no se recalcula al huir")
			if second_age < 0.0 and int(actor.get("_volley_emitted")) == 2:
				second_age = age
		if actor.action == BiomeEnemy.Action.RECOVER:
			break
	hero.controls.clear_virtual()
	_check(first_age >= 0.0 and second_age - first_age >= 0.28 and second_age - first_age <= 0.35,
		"emisiones separadas %.3fs, no una nube de proyectiles instantánea" % (second_age - first_age))
	_check(hero.health == 3 and hero.position.x < mark - 125.0, "retroceso real evita las dos esquirlas")
	await _step(100)
	_check(actor._attacks.is_empty(), "las dos esquirlas caducan; no quedan proyectiles al volver")


func _echo_crossing() -> void:
	var idx := int(stage.get_meta(PLAN.BIRD, -1))
	if not _check(idx >= 0, "5-2: se encuentra el enlace histórico al primer puente"):
		return
	var actor := stage.enemies[idx] as BiomeEnemy
	var bridge := stage.bridges[0]
	_check(actor.get("echo_bridge") == bridge and actor.entrance_ready and actor.design.echo_crossing,
		"5-2: Prismaleta visible desde la orilla enlaza el pulso del mecanismo real")
	if not bridge.has_signal(&"resonance_pulsed"):
		# Banco provisional del agente: el test definitivo exige la señal
		# real del core integrado. No simularla ni aprobar si falta.
		_check(false, "5-2: falta señal física del eco, pendiente de integrar core")
		return
	# Preparar una sala ya desbloqueada sin emitir la señal ni fijar
	# estados del enemigo: el propio contacto envía el pulso inferior.
	await _start_at(bridge.position + Vector2(-80.0, 0))
	bridge.restore_open()
	await _step(8)
	if not _check(await _wait_tell(actor), "5-2: la placa baja activa el cruce al pisarla de verdad"):
		return
	var path: PackedVector2Array = (actor.get("_body_path") as PackedVector2Array).duplicate()
	var ceiling := bridge.position.y - 145.0
	_check(path.size() >= 10 and path[-1].x - path[0].x > 205.0 and Array(path).all(func(p: Vector2): return p.y < ceiling) and actor.duration >= 1.14,
		"el vuelo recorre más de 205px sobre las terrazas, sin invadir las recepciones")
	var seconds := actor.remaining
	paused = true
	await _step(20)
	_check(actor.remaining == seconds and actor.get("_body_path") == path, "pausa congela el aviso del murciélago y su carril")
	paused = false
	await _wait_recover(actor)
	_check(actor.strike_count > 0 and hero.health == 3 and actor.global_position.distance_to(path[-1]) < 8.0,
		"la onda produce un vuelo físico y deja libre la recepción sin castigar a quien espera abajo")
	stage.respawn_player()
	await _step(5)
	_check(actor.get("_echo_pending") == 0.0 and actor.get("_body_path").is_empty() and actor.action == BiomeEnemy.Action.ROAM,
		"reintento normal limpia el vuelo pendiente sin duplicar la plaza")


func _claw() -> void:
	var actor := stage.enemies[4] as BiomeEnemy
	await _start_at(actor._home + Vector2(-65, 0))
	if not _check(actor.kind == "esquirlin" and await _wait_tell(actor), "5-3: Esquirlín levanta una pinza sólo hacia el lado anunciado"):
		return
	var origin := actor._locked_lateral_origin
	var tip := actor._locked_lateral_tip
	_check(tip.x < origin.x and absf(tip.y - origin.y) < 1.0 and absf(tip.x - origin.x) <= float(actor.design.reach) + 0.1,
		"aviso rasante de alcance físico, no un círculo bilateral")
	var mark := hero.position.x
	hero.controls.set_virtual_axis(-0.9)
	for i in 100:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			_check(actor._locked_lateral_origin == origin and actor._locked_lateral_tip == tip, "la pinza conserva lado y alcance durante el golpe")
			break
	hero.controls.clear_virtual()
	await _wait_recover(actor)
	_check(hero.health == 3 and hero.position.x < mark - 100.0, "retirada real esquiva el golpe lateral sin daño")

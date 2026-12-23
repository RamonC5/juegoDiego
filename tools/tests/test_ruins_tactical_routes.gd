extends "res://tools/tests/test_ruins_fauna.gd"
## Nueva variedad táctica: arco de vasija, onda viajera, rueda con retorno.
## Situaciones focales cargan escenas del selector y aíslan sólo otros
## enemigos distantes para medir una colisión cada vez. Nunca se cambia
## el temporizador, el destino, la máscara de Diego ni su invulnerabilidad
## de prueba. Los recorridos completos con fauna activa se prueban aparte.

const PATH_HELPER := preload("res://game/features/enemies/fauna/ruins_attack_path.gd")


func _run() -> void:
	root.size = Vector2i(1200, 540) if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-tactical-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	await _open(progress, scratch, 1)
	await _puff_pair()
	await _close_room()
	await _open(progress, scratch, 2)
	await _wave()
	await _close_room()
	await _open(progress, scratch, 3)
	await _roll()
	await _close_room()
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("RUINAS · TÁCTICAS FÍSICAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open(progress: LevelProgress, scratch: String, phase: int) -> void:
	main = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase, progress)) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = stage.player
	await _step(6)


func _close_room() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEAN.flush(self)
	current_scene = null
	main.queue_free()
	await _step(4)


func _isolated_start(actor: BiomeEnemy, offset: float) -> void:
	stage.respawn_player()
	await _step(4)
	for other in stage.enemies:
		if not is_instance_valid(other):
			continue
		if other != actor:
			other.set_physics_process(false)
			other.collision_layer = 0
			other._contact.monitoring = false
			other._stomp.enabled = false
		else:
			other.set_physics_process(true)
			other.collision_layer = 4 if other.entrance_ready else 0
			other._contact.monitoring = true
			other._stomp.enabled = other.entrance_ready
	hero.respawn(Vector2(actor._home.x + offset, actor._home.y),3)
	hero.invulnerability = 0.0
	hero.controls.clear_virtual()
	await _step(8)


func _wait_tell(actor: BiomeEnemy) -> bool:
	for i in 270:
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			return true
		if hero.dead or hero.health < 3:
			break
	return false


func _poly_distance(point: Vector2, path: PackedVector2Array) -> float:
	var best := INF
	for i in range(1, path.size()):
		best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, path[i - 1], path[i])))
	return best


func _puff_pair() -> void:
	# La práctica alta es la vasija histórica, y la tercera vasija del
	# corredor realiza el soplo raso — dos plazas sin añadir enemigos.
	var high := stage.enemies[2] as BiomeEnemy
	var low := stage.enemies[3] as BiomeEnemy
	_check(high.design.ruins_tactic == &"sand_loft" and low.design.ruins_tactic == &"sand_skim" 		and stage.enemies[1].design.movement == "anchor" and high.patrol.x > stage.enemies[1]._home.x + 100.0,
		"3-1: la entrada alterna vasija asentada, arco alto y soplo raso; la práctica conserva índice")
	var rise: Array[float] = []
	for actor: BiomeEnemy in [high, low]:
		await _isolated_start(actor, 100.0)
		if not _check(await _wait_tell(actor), "3-1: %s avisa desde suelo antes de soplar" % actor.design.ruins_tactic):
			continue
		var path: PackedVector2Array = actor.get("_puff_path")
		var origin: Vector2 = actor.get("_puff_origin")
		var aim: Vector2 = actor.aimed_at
		var peak := origin.y
		for point in path:
			peak = minf(peak, point.y)
		rise.append(origin.y - peak)
		_check(path.size() > 25 and _valid_tell_duration(actor) and hero.health == 3 			and path[0] == origin and actor.call("_point_visible", path[-1]),
			"3-1: candidato físico privado del soplo, lectura de %.1f px de subida" % (origin.y-peak))
		var remaining := actor.remaining
		paused = true
		await _step(25)
		_check(is_equal_approx(remaining, actor.remaining) and actor.get("_puff_path") == path,
			"3-1: la pausa congela el gesto y candidato físico")
		paused = false
		var deviation := 0.0
		var samples := 0
		var seen := false
		for tick in 230:
			await _step(1)
			for shot in actor._attacks:
				if not seen:
					path = actor.get("_puff_path") # del socket y lanzamiento reales
				seen = true
				var actual: Vector2 = shot.point
				deviation = maxf(deviation, _poly_distance(actual, path))
				samples += 1
			if seen and actor._attacks.is_empty():
				break
		_check(seen and hero.health == 2 and not hero.dead and actor.aimed_at == aim,
			"3-1: quedarse en el arco cuesta exactamente un corazón real")
		_check(samples >= 10 and deviation < 2.0 and actor.get("_puff_path") == path,
			"3-1: trayectoria comprometida al emitir y vuelo coinciden (%d muestras; %.2fpx)" % [samples,deviation])
		await _isolated_start(actor,100.0)
		if not _check(await _wait_tell(actor), "3-1: otro intento rearma el mismo índice"):
			continue
		var before_strike := actor.strike_count
		# Esquiva tras el compromiso real, no el candidato interno de TELL.
		while actor.action == BiomeEnemy.Action.TELL:
			await _step(1)
		if not _check(actor.action == BiomeEnemy.Action.STRIKE, "3-1: la suelta se compromete físicamente"):
			continue
		if actor == low:
			# Saltar el raso después de leerlo, no saltar a ciegas.
			hero.controls.set_virtual_action(&"jump",true)
			hero.controls.set_virtual_axis(0.35)
			await _step(1)
			path = actor.get("_puff_path")
			await _step(29)
			hero.controls.clear_virtual()
		else:
			# Alejarse del lugar de caída del arco alto. El proyectil
			# no vuelve a calcular dónde está Diego.
			hero.controls.set_virtual_axis(0.80)
			await _step(1)
			path = actor.get("_puff_path")
			await _step(54)
			hero.controls.clear_virtual()
		for tick in 200:
			await _step(1)
			if actor.action == BiomeEnemy.Action.RECOVER and actor._attacks.is_empty():
				break
		_check(hero.health == 3 and not hero.dead and actor.get("_puff_path") == path and actor.strike_count > before_strike,
			"3-1: el contrajuego corresponde a la parábola fija, conserva tres vidas")
	_check(rise.size() == 2 and rise[0] > rise[1] + 30.0 and rise[1] < 30.0,
		"3-1: dos arcos físicamente distintos, no sólo otro color (%s)" % str(rise))


func _wave() -> void:
	var actor := stage.enemies[11] as BiomeEnemy
	var giant := stage.enemies[3] as BiomeEnemy
	var body := actor.get_child(0) as CollisionShape2D
	var foot := actor._stomp.get_child(0) as CollisionShape2D
	var atlas := actor._visual.texture as AtlasTexture
	_check(actor.kind == "pilastron" and actor.design.ruins_tactic == &"front_wave" and actor._height == 82.0
		and body.shape.size == Vector2(60.0,74.0) and actor._stomp.half_width == 32.0
		and foot.shape.size.x == 66.0 and actor._stomp.position.y == -75.0
		and is_equal_approx(actor._scale * atlas.region.size.y,90.0)
		and giant._height == 116.0 and giant._big_tactic == &"columna",
		"3-2: onda frontal mediana con malla, cuerpo y pisotón coherentes; gigante original preservado")
	await _isolated_start(actor,115.0)
	if not _check(await _wait_tell(actor), "3-2: el puño y carril fijo anuncian la onda"):
		return
	var initial: Vector2 = actor.get("_wave_start")
	var end: Vector2 = actor.get("_wave_end")
	_check(_valid_tell_duration(actor) and hero.health == 3 and absf(end.y-initial.y)<0.1 		and absf(end.x-initial.x) >= 110.0 and actor.call("_point_visible",end),
		"3-2: onda horizontal acotada al suelo y aviso real visible")
	var hit_seen := false
	var deviation := 0.0
	var samples := 0
	for tick in 230:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			var u := clampf(1.0 - actor.remaining/actor.duration,0,1)
			var expected := initial.lerp(end, smoothstep(0.0,0.95,u))
			var actual: Vector2 = actor.get("_wave_front")
			deviation = maxf(deviation, actual.distance_to(expected))
			samples += 1
		hit_seen = hit_seen or hero.health == 2
		if actor.action == BiomeEnemy.Action.RECOVER:
			break
	_check(hit_seen and hero.health == 2 and not hero.dead, "3-2: el frente que pasa cuesta un corazón, no golpe continuo")
	_check(samples >= 35 and deviation < 3.0 and actor.get("_wave_end") == end,
		"3-2: frente real coincide con aviso (%d muestras; %.2fpx)" % [samples,deviation])
	await _isolated_start(actor,135.0)
	if not _check(await _wait_tell(actor), "3-2: reintento conserva la maniobra"):
		return
	var current_start: Vector2 = actor.get("_wave_start")
	var current_end: Vector2 = actor.get("_wave_end")
	var direction := signf(current_end.x - current_start.x)
	var landing_x := current_start.x + direction * 92.0
	while actor.action == BiomeEnemy.Action.TELL:
		await _step(1)
	if not _check(actor.action == BiomeEnemy.Action.STRIKE, "3-2: onda comprometida por contacto con suelo"):
		return
	current_start = actor.get("_wave_start")
	current_end = actor.get("_wave_end")
	direction = signf(current_end.x - current_start.x)
	landing_x = current_start.x + direction * 92.0
	var cleared := false
	hero.controls.set_virtual_action(&"jump",true)
	# Dejar el pie por detrás del frente, pero lejos del lomo de la
	# columna. Un pisotón válido también vencería al enemigo, aunque
	# impediría observar la onda que sigue al propio jugador.
	for tick in 32:
		hero.controls.set_virtual_axis(clampf((landing_x - hero.position.x) / 42.0, -0.65, 0.65))
		await _step(1)
		cleared = cleared or (Vector2(actor.get("_wave_front")).x - hero.position.x) * direction > 28.0
	hero.controls.clear_virtual()
	for i in 180:
		await _step(1)
		if not is_instance_valid(actor):
			break
		if actor.action == BiomeEnemy.Action.STRIKE:
			cleared = cleared or (Vector2(actor.get("_wave_front")).x - hero.position.x) * direction > 28.0
		if actor.action == BiomeEnemy.Action.RECOVER:
			break
	print("ONDA EVASIÓN vida=", hero.health, " héroe=", hero.position, " actor válido=", is_instance_valid(actor),
		" estado=", actor.action if is_instance_valid(actor) else -1, " inicio=", current_start, " fin=", current_end,
		" cleared=", cleared, " frente=", actor.get("_wave_front") if is_instance_valid(actor) else Vector2.ZERO)
	_check(hero.health == 3 and not hero.dead and cleared and is_instance_valid(actor),
		"3-2: saltar y quedar detrás del frente evita el golpe; no daña todo el carril")


func _roll() -> void:
	var actor := stage.enemies[11] as BiomeEnemy
	_check(actor.kind == "solrueda" and actor.design.ruins_tactic == &"return_roll" and actor._height == 72.0,
		"3-3: el mediano histórico conserva cuerpo y propone retorno anunciado")
	await _isolated_start(actor,132.0)
	if not _check(await _wait_tell(actor), "3-3: el disco emerge y avisa por carril fijo"):
		return
	var first_start: Vector2 = actor.get("_roll_start")
	var first_end: Vector2 = actor.get("_roll_end")
	_check(_valid_tell_duration(actor) and hero.health == 3 and first_end.distance_to(first_start)>130.0 		and absf(first_end.y-first_start.y)<1.0,
		"3-3: el primer carril es horizontal, recorrido físico y aviso visible")
	var deviation := 0.0
	var sample := 0
	for tick in 260:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			if sample==0:
				first_start=actor.get("_roll_start")
				first_end=actor.get("_roll_end")
			var u := clampf(1.0-actor.remaining/actor.duration,0,1)
			var expected := first_start.lerp(first_end,smoothstep(0.0,1.0,u))
			deviation = maxf(deviation, actor.global_position.distance_to(expected))
			sample += 1
		if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_roll_returning")):
			break
	_check(hero.health == 2 and not hero.dead, "3-3: ignorar la ida cuesta exactamente una vida")
	_check(sample >= 35 and deviation < 5.0, "3-3: carril anunciado coincide con la rueda (%d muestras %.2fpx)" % [sample,deviation])
	# La vuelta ofensiva no es automática: Diego puede no estar en su lado.
	_check(not bool(actor.get("_roll_returning")) or _valid_tell_duration(actor,true),
		"3-3: si hay retorno, necesita una preparación física nueva")
	await _isolated_start(actor,132.0)
	if not _check(await _wait_tell(actor), "3-3: reintento real rearma retorno sin daño del anterior"):
		return
	# Pasar de verdad por encima del disco después de arrancar: quedarse
	# detrás de su ida da motivo a la vuelta, sin fabricar posiciones.
	while actor.action == BiomeEnemy.Action.TELL:
		await _step(1)
	if not _check(actor.action == BiomeEnemy.Action.STRIKE, "3-3: ida comprometida al tomar impulso"):
		return
	var start: Vector2 = actor.get("_roll_start")
	var end: Vector2 = actor.get("_roll_end")
	var d := signf(end.x - start.x)
	hero.controls.set_virtual_action(&"jump",true)
	hero.controls.set_virtual_axis(-d * 0.48)
	for tick in 50:
		await _step(1)
		if (hero.position.x - start.x) * d < 24.0:
			break
	hero.controls.clear_virtual()
	var returned := false
	for tick in 170:
		await _step(1)
		if not is_instance_valid(actor) or hero.health < 3:
			break
		if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_roll_returning")):
			returned = true
			break
	if _check(hero.health == 3 and is_instance_valid(actor), "3-3: salto/retirada de ida deja tres vidas"):
		_check(returned and _valid_tell_duration(actor,true) and Vector2(actor.get("_roll_start")).distance_to(end) < 6.0
			and Vector2(actor.get("_roll_end")).distance_to(start) < 6.0,
			"3-3: Diego detrás, regreso por calle propia, nueva preparación")
	if returned:
		# Repetir paso físico tras suelte; el retorno no actualiza rumbo
		# aunque Diego invierta. Permanecer fuera de la calle es seguro.
		while actor.action == BiomeEnemy.Action.TELL:
			await _step(1)
		hero.controls.set_virtual_axis(-d * 0.80)
		var return_start: Vector2 = actor.get("_roll_start")
		var return_end: Vector2 = actor.get("_roll_end")
		var return_deviation := 0.0
		var return_samples := 0
		for tick in 240:
			await _step(1)
			if not is_instance_valid(actor):
				break
			if actor.action == BiomeEnemy.Action.STRIKE:
				if return_samples==0:
					return_start=actor.get("_roll_start")
					return_end=actor.get("_roll_end")
				var u := clampf(1.0 - actor.remaining / actor.duration,0,1)
				return_deviation = maxf(return_deviation, actor.global_position.distance_to(return_start.lerp(return_end,smoothstep(0.0,1.0,u))))
				return_samples += 1
			if actor.action == BiomeEnemy.Action.RECOVER:
				break
		hero.controls.clear_virtual()
		_check(hero.health == 3 and not hero.dead and return_samples >= 35 and return_deviation < 5.0,
			"3-3: esperar fuera del carril esquiva ambas trayectorias reales (%d muestras de vuelta, %.2fpx)" %
			[return_samples,return_deviation])
	else:
		_check(false,"3-3: no se ensayó la física del retorno")
	# El salto sigue siendo otra respuesta. Si cae sobre el lomo, la
	# derrota por pisotón es un final legítimo e inmediato del combate.
	await _isolated_start(actor,132.0)
	if not _check(await _wait_tell(actor), "3-3: tercer intento para ensayar el salto"):
		return
	while actor.action == BiomeEnemy.Action.TELL:
		await _step(1)
	hero.controls.set_virtual_action(&"jump",true)
	await _step(34)
	hero.controls.clear_virtual()
	for tick in 170:
		await _step(1)
		if not is_instance_valid(actor) or actor.action == BiomeEnemy.Action.RECOVER:
			break
	_check(hero.health == 3 and not hero.dead, "3-3: saltar sobre la rueda conserva tres vidas, también puede pisarla")

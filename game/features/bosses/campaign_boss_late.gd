extends CampaignBoss
## Una sola amenaza. Las tareas posteriores conservan la solución hasta acertar.
const ELEMENTS := preload("res://game/features/bosses/late_boss_elements.gd")
const FX := preload("res://game/features/bosses/late_boss_effects.gd")
const TERRAIN := preload("res://game/features/bosses/late_boss_terrain.gd")
const SKY_VECTOR := preload("res://game/features/levels/biomes/sky_vector_wind.gd")
const CROSSING := Vector2(448, 336)
const RING := Vector2(653, 171)
var elements: ELEMENTS
var task := ""
var struck := false
var avoided := false
var trapping := false
var lift_started := false
var passed := false
var caught := false
var second := false
var grab_y := 171.0
var _airborne := false
var _charged := false
var _baited := false
var terrain: Node2D
var _tail_from := Vector2.ZERO
var _tail_stance := Vector2.ZERO
var _tail_previous := PackedVector2Array()
var _tail_current := PackedVector2Array()
var _tail_target := Vector2.ZERO
var _tail_in_basket := false
var _sky_rescue := false
var _sky_rescue_goal := 0.0
var _sky_rescue_risen := false
var _sky_wind_used := false
var ring_contact := RING


func prepare_arena(arena: CampaignStage) -> void:
	process_physics_priority = -5
	elements = ELEMENTS.new()
	elements.boss = self
	elements.kind = _art_id
	arena.add_child(elements)
	if _art_id in ["manglon", "alisol"]:
		if _art_id == "alisol":
			# Las dimensiones de autoría siguen en el recurso. Sustituimos
			# exclusivamente sus cuerpos rectangulares visibles por la misma
			# roca convexa pintada de las aventuras del séptimo mundo.
			for node in arena.get_children():
				var tile := node as ForestPlatform
				if tile != null and tile.visible and tile.is_ground and Rect2(tile.position, tile.dimensions) in arena.DEFINITION.ground_sections:
					arena.remove_child(tile)
					tile.queue_free()
		terrain = TERRAIN.new()
		terrain.name = "TerrenoDelGuardián"
		terrain.kind = _art_id
		terrain.boss = self
		arena.add_child(terrain)
		# Los objetos opcionales conservan X e identidad. En Pantano el
		# fango ha bajado de cota, pero siguen siendo alcanzables a pie.
		if _art_id == "manglon":
			for item: ThrowableObject in arena.object_stations:
				if item.position.x > 315.0 and item.position.x < 650.0:
					item._spawn_position.y = TERRAIN.swamp_floor_at(item.position.x) - 27.0
					item.reset_to_spawn()


func _reset_arena() -> void:
	task = ""
	struck = false
	avoided = false
	trapping = false
	_charged = false
	_baited = false
	_airborne = false
	_reset_lift()
	if _art_id == "manglon":
		actor.scale.x = 1.0
		actor.rotation = 0.0
		_tail_current.clear()
		_tail_previous.clear()
	if is_instance_valid(terrain):
		terrain.rescue_active = false
	if _art_id == "alisol":
		configure_sky_winds(1)
	if is_instance_valid(elements):
		elements.reset_elements()


func _reset_lift() -> void:
	passed = false
	lift_started = false
	second = false
	caught = false
	grab_y = RING.y
	ring_contact = RING
	_sky_rescue = false
	_sky_rescue_risen = false
	_sky_wind_used = false


func _phase_start() -> void:
	_reset_lift()
	if _art_id == "manglon":
		if phase == 1:
			_notice("strike", "Sal de la sombra de la cola")
		else:
			_work("bait", "Atrae la cola a la cesta derecha del tronco")
	else:
		if _art_id == "alisol":
			configure_sky_winds(phase)
		if phase == 1:
			_notice("dive", "Esquiva el picado hacia la roca izquierda")
		else:
			_work("wave", "Sube por la corriente izquierda y cruza el aro")


func configure_sky_winds(stage_phase: int) -> void:
	# La segunda manga no existe físicamente antes de liberar el arnés;
	# sus límites y su dirección coinciden con la animación de la escena.
	var course := get_parent().get_node_or_null("AlisolFlightCourse")
	if not is_instance_valid(course):
		return
	var jets: Array[Rect2] = [Rect2(278, 356, 112, 256)]
	var fields: Array[Dictionary] = [
		SKY_VECTOR.make_lane(Rect2(382, 286, 172, 136), &"diagonal", Vector2(0.80, -0.36)),
	]
	if stage_phase >= 2:
		jets.append(Rect2(596, 350, 118, 262))
		fields.append(SKY_VECTOR.make_lane(Rect2(588, 208, 122, 152), &"lateral", Vector2(-1, -0.12)))
	course.jets.assign([jets])
	course.vector_lanes.assign([fields])


func _notice(pattern: String, message: String) -> void:
	task = pattern
	attack = pattern
	hint = message
	secondary = pattern in ["wave", "pillars", "steam"]
	focal_x = clampf(hero.position.x, 100, 1160)
	if _art_id == "manglon" and pattern in ["strike", "tail", "retry"]:
		if pattern == "tail":
			focal_x = 594.0
		_swamp_prepare_tail(pattern)
	traveling_x = 926.0
	struck = false
	avoided = false
	_enter(State.WARNING)


func _work(action: String, message: String) -> void:
	task = action
	attack = action
	hint = message
	struck = false
	_enter(State.ATTACK)


func _retry_shot() -> void:
	_notice("retry", "Esquiva la marca para volver a lanzar")


func _opening_time() -> float:
	# La recepción inicial está junto a las piñas. Tras un tiro fallido
	# puede haber quedado Diego en otra isla: se concede el cruce real.
	return super._opening_time() + (3.5 if _art_id == "alisol" and _shot_retry else 0.0)


func actor_cue() -> String:
	if _art_id == "manglon" and task == "latch" and trapping and state == State.ATTACK:
		return "trapped"
	if state == State.ATTACK and (task in ["bait", "weight", "shield", "corridor", "return", "cool", "lever", "latch"]
			or (task == "wave" and _art_id == "alisol" and (phase == 2 or traveling_x <= 405))):
		return "idle"
	return super.actor_cue()


func _step(delta: float) -> void:
	elements.tick(delta)
	if is_instance_valid(terrain):
		terrain.advance(delta)
	if _art_id == "alisol" and _recover_sky_fall(delta):
		return
	if state == State.DEFEATED and _art_id == "manglon":
		_position_hanging(0.0)
	if state not in [State.WARNING, State.ATTACK]:
		return
	if state == State.WARNING:
		if task == "tail" and hero.position.x < 468 and elements.is_on_trunk():
			_baited = true
		var duration := warning_seconds()
		if _art_id == "manglon" and task in ["strike", "tail", "retry"]:
			# La cola no se teletransporta al objetivo. Se acerca primero
			# caminando/avanzando por el fango y termina con los pies fijos.
			duration = _swamp_warning_duration()
			_swamp_approach(duration)
		if elapsed >= duration:
			_enter(State.ATTACK)
		return
	match task:
		"retry", "strike", "dive", "tail":
			_strike()
		"wave":
			if _art_id == "alisol":
				_flight(delta)
			else:
				_wave()
		"weight", "bait", "latch":
			_trap()
		_:
			_forge(delta)


func _forge(_delta: float) -> void:
	pass


func _strike() -> void:
	if _art_id == "manglon":
		_swamp_strike()
		return
	var t := clampf(elapsed / 0.3, 0.0, 1.0)
	actor.position = Vector2((focal_x - position.x) * t, -sin(PI * t) * 145)
	if elapsed >= 0.3 and elapsed < 0.58:
		_damage()
	if elapsed >= 0.58 and elapsed < 0.87 and task != "tail":
		var retreat := smoothstep(0.58, 0.87, elapsed)
		actor.position = Vector2((focal_x - position.x) * (1.0 - retreat), -sin(retreat * PI) * 90)
		return
	if elapsed < 0.58:
		return
	if task == "tail" and _baited and not struck:
		trapping = true
		_success()
		_work("latch", "Salta al pestillo de la izquierda antes de que se suelte")
		return
	actor.position = Vector2.ZERO
	if struck:
		_miss()
		if task == "tail":
			_work("bait", "Vuelve a la cesta derecha")
		else:
			_notice(task, "Sal de la sombra")
	elif task == "retry":
		_solve()
	elif task == "tail":
		_miss()
		_work("bait", "Atrae la cola y cruza el pivote")
	elif task == "strike":
		_notice("wave", "Salta la cresta de barro")
	else:
		_notice("wave", "Salta dentro de la corriente izquierda y atraviesa el aro")


func _swamp_prepare_tail(pattern: String) -> void:
	_tail_from = actor.position
	var direction := 1.0 if focal_x <= 1090.0 else -1.0
	actor.scale.x = -direction
	# El atlas tiene la cola a ~54 px del eje. El cuerpo termina su
	# aproximación junto a la marca antes de iniciar la descarga.
	var x := clampf(focal_x + direction * 52.0, 88.0, 1192.0)
	var floor_y: float = TERRAIN.swamp_floor_at(x)
	if pattern == "tail":
		x = 648.0
		floor_y = TERRAIN.SWAMP_APPROACH.position.y
	_tail_stance = Vector2(x, floor_y) - position
	_tail_target = Vector2(focal_x, floor_y - 41.0)
	if pattern == "tail":
		_tail_target = Vector2(focal_x, TERRAIN.SWAMP_APPROACH.position.y - 41.0)
	_tail_current.clear()
	_tail_previous.clear()
	_tail_in_basket = false


func warning_seconds() -> float:
	if _art_id == "manglon" and task in ["strike", "tail", "retry"]:
		return _swamp_warning_duration()
	return super.warning_seconds()


func _swamp_warning_duration() -> float:
	# La anticipación mínima se conserva aunque ya esté junto al objetivo.
	# La aproximación añade distancia real, no una espera artificial.
	return maxf(super.warning_seconds(), absf(_tail_stance.x - _tail_from.x) / 370.0 + 0.34)


func _swamp_approach(duration: float) -> void:
	var progress := smoothstep(0.0, maxf(0.3, duration - 0.27), elapsed)
	var target_x := position.x + lerpf(_tail_from.x, _tail_stance.x, progress)
	var target_y: float = TERRAIN.swamp_floor_at(target_x)
	if task == "tail":
		# La subida termina sobre una raíz física anclada a la orilla.
		var climb := 1.0 - smoothstep(TERRAIN.SWAMP_APPROACH.end.x - 18.0, 765.0, target_x)
		target_y = lerpf(target_y, TERRAIN.SWAMP_APPROACH.position.y, clampf(climb, 0.0, 1.0))
	actor.position = Vector2(target_x, target_y) - position
	if elapsed >= duration - 0.27:
		actor.position = _tail_stance


func _swamp_sample_tail() -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in actor.tail_contact_points():
		result.append(actor.to_global(point))
	return result


func _swamp_tail_hit() -> bool:
	var body := _capsule_lines()
	var radius := (hero.body_collision.shape as CapsuleShape2D).radius + 10.0
	# Los tres nudos siguen la malla articulada pintada. El barrido entre
	# pasos impide atravesar a Diego si cambia la tasa física de 60 a 30 Hz.
	for i in range(1, _tail_current.size()):
		var pair := Geometry2D.get_closest_points_between_segments(body[0], body[1],
			_tail_current[i - 1], _tail_current[i])
		if pair[0].distance_to(pair[1]) <= radius:
			return true
	if _tail_previous.size() == _tail_current.size():
		for i in _tail_current.size():
			var pair := Geometry2D.get_closest_points_between_segments(body[0], body[1], _tail_previous[i], _tail_current[i])
			if pair[0].distance_to(pair[1]) <= radius:
				return true
	return false


func _swamp_strike() -> void:
	actor.position = _tail_stance
	# La muestra corresponde a la pose que se presenta este mismo paso.
	actor.perform("attack", phase, elapsed, reduced_motion, secondary, attack, _swamp_warning_duration())
	_tail_previous = _tail_current
	_tail_current = _swamp_sample_tail()
	if elapsed >= 0.28 and elapsed < 0.62:
		if not struck and _swamp_tail_hit():
			struck = true
			hero.take_damage(_tail_current[-1])
		if task == "tail" and _tail_current.size() >= 3:
			# La cesta se mueve con el cuerpo del tronco. La prueba usa su
			# sistema local, el tamaño del raster y la punta real del animal.
			var tip := elements.lever.to_local(_tail_current[-1])
			var basket := Rect2(119 - 37.5, -12 - 22.5, 75.0, 45.0).grow(10.0)
			_tail_in_basket = _tail_in_basket or basket.has_point(tip)
	if elapsed < 0.68:
		return
	if task == "tail" and _baited and _tail_in_basket and not struck:
		# No basta que termine el cronómetro: hubo punta dentro de la cesta
		# durante el arco activo, y Diego cruzó el pivote antes del contacto.
		trapping = true
		_success()
		_work("latch", "Salta al pestillo de la izquierda antes de que se suelte")
		_position_hanging(-0.25)
		return
	# Regreso del cuerpo por la orilla, sin salto de todo el sprite.
	var retreat := smoothstep(0.68, 1.75, elapsed)
	var x := position.x + lerpf(_tail_stance.x, 0.0, retreat)
	var floor_y: float = TERRAIN.swamp_floor_at(x)
	if task == "tail" and x < TERRAIN.SWAMP_APPROACH.end.x:
		floor_y = TERRAIN.SWAMP_APPROACH.position.y
	actor.position = Vector2(x, floor_y) - position
	if elapsed < 1.75:
		return
	actor.position = Vector2.ZERO
	actor.scale.x = 1.0
	_tail_current.clear()
	_tail_previous.clear()
	if struck:
		_miss()
		if task == "tail":
			_work("bait", "Vuelve a la cesta derecha")
		else:
			_notice(task, "Sal de la sombra de la cola")
	elif task == "retry":
		_solve()
	elif task == "tail":
		_miss()
		_work("bait", "Atrae la cola y cruza el pivote")
	else:
		_notice("wave", "Salta la cresta de barro")


func _damage() -> void:
	if struck:
		return
	# Calderón conserva su contrato de vapor agachado; estos dos guardianes
	# emplean la cápsula que usa Diego, también en el aire y agachado.
	var shape := hero.body_collision.shape as CapsuleShape2D
	var height := shape.height - 4.0
	var body := Rect2(hero.position - Vector2(17, height), Vector2(34, height))
	if _art_id in ["manglon", "alisol"]:
		body = Rect2(hero.body_collision.global_position - Vector2(shape.radius, shape.height * 0.5),
				Vector2(shape.radius * 2.0, shape.height))
	for box in attack_boxes():
		var hit := box.intersects(body)
		if _art_id in ["manglon", "alisol"]:
			hit = hit and _capsule_hits_box(box)
		if hit:
			struck = true
			hero.take_damage(box.get_center())
			break


func _capsule_lines() -> PackedVector2Array:
	var shape := hero.body_collision.shape as CapsuleShape2D
	var center := hero.body_collision.global_position
	var segment := Vector2(0, maxf(0.0, shape.height * 0.5 - shape.radius))
	return PackedVector2Array([center - segment, center + segment])


func _capsule_hits_box(box: Rect2) -> bool:
	var line := _capsule_lines()
	var radius := (hero.body_collision.shape as CapsuleShape2D).radius
	var y := clampf((line[0].y + line[1].y) * 0.5, box.position.y, box.end.y)
	var x := clampf(line[0].x, box.position.x, box.end.x)
	var closest := Geometry2D.get_closest_point_to_segment(Vector2(x, y), line[0], line[1])
	return closest.distance_squared_to(Vector2(x, y)) <= radius * radius


func _wave() -> void:
	traveling_x = 926.0 - elapsed * 395.0
	if absf(hero.position.x - traveling_x) < 54 and not hero.is_on_floor():
		avoided = true
	_damage()
	if traveling_x > 55:
		return
	if struck or not avoided:
		_miss()
		_notice("wave", "Salta al pasar la cresta bajo tus pies")
	elif _art_id == "manglon":
		_success()
		_work("weight", "Mantén tu peso a la izquierda del tronco")
	else:
		_work("shield", "Sube al extremo izquierdo del puente")


func _hanging_anchor_local() -> Vector2:
	# Punto de la cola de la celda cuatro, medido en el raster original
	# (el rizo superior se fija a la cesta, no el centro del cuerpo).
	return (Vector2(127, 17) - Vector2(128, 250)) * actor.sprite.scale.x


func _position_hanging(swing: float) -> void:
	actor.scale.x = 1.0
	actor.rotation = swing
	var basket := elements.lever.to_global(Vector2(119, -12))
	actor.position = to_local(basket) - _hanging_anchor_local().rotated(swing)


func _solve() -> void:
	super._solve()
	if state == State.DEFEATED and _art_id == "manglon":
		# Desde el primer fotograma de victoria queda suspendido; la clase
		# base suele colocar el actor de vuelta en su puesto de lanzamiento.
		_position_hanging(0.0)


func _trap() -> void:
	var on_log := elements.is_on_trunk()
	match task:
		"weight":
			if on_log and hero.position.x < 427 and elements.loaded_charge >= 0.7 and elements.tilt <= -0.10:
				_charged = true
				_solve()
		"bait":
			if on_log and hero.position.x >= 551:
				_baited = false
				_notice("tail", "Cruza el pivote hasta la izquierda")
		"latch":
			if not hero.is_on_floor():
				_airborne = true
			var sway := -0.25 * (1.0 - smoothstep(0.0, 0.55, elapsed))
			if not reduced_motion and elapsed >= 3.3 * assistance():
				sway = sin(elapsed * 12.0) * 0.045
			_position_hanging(sway if not reduced_motion else 0.0)
			if _airborne and trapping and hero.is_on_floor() and absf(hero.position.y - 404) < 8 and absf(hero.position.x - 236) < 74:
				_solve()
			elif elapsed >= 4.5 * assistance():
				trapping = false
				_airborne = false
				actor.position = Vector2.ZERO
				actor.scale.x = 1.0
				actor.rotation = 0.0
				_tail_current.clear()
				_tail_previous.clear()
				_miss()
				_work("bait", "Otra vez · pisa la cesta derecha")
			elif elapsed >= 3.3 * assistance():
				hint = "¡La cola se suelta pronto!"


func _flight(delta: float) -> void:
	var p := hero.position
	if caught:
		# Anilla y cuerda siguen la mano física, no una x fija bajo Diego.
		ring_contact = hero.hand.global_position
		grab_y = ring_contact.y
		hero.velocity.y = minf(hero.velocity.y, 205.0 - hero.tuning.gravity * delta)
		if hero.is_on_floor() and p.x >= 556.0 and p.y >= 470.0:
			_solve()
		elif hero.is_on_floor() and p.x < 556.0:
			# El anclaje se conserva incluso tras una recepción equivocada;
			# se puede volver a despegar sin volver a romper el cierre.
			caught = false
			_reset_lift()
			_miss()
			hint = "Cruza el aro y baja a la isla de la derecha"
		return
	if phase == 1:
		traveling_x = 926 - elapsed * 356
		if traveling_x > 405:
			_damage()
		if struck:
			_reset_lift()
			_miss()
			_notice("wave", "Salta desde la roca y entra en el viento")
			return
	if hero.is_on_floor():
		if phase == 1 and passed and p.x >= 556.0 and p.y >= 470.0:
			# Cruzar el aro solo registra el trayecto. La victoria parcial
			# ocurre al alcanzar físicamente la terraza de recepción.
			_solve()
			return
		if lift_started:
			_miss()
			_reset_lift()
			hint = "Vuelve a saltar en la corriente izquierda"
		return
	if absf(p.x - 320) < 79 and p.y >= 408 and hero.velocity.y < 0:
		lift_started = true
	if lift_started and absf(p.x - 320) < 79:
		_lift(332, delta)
		hint = "Sal a la derecha por el aro"
		_sky_wind_used = true
	# La puerta es el hueco visible del aro, no toda su caja exterior.
	if lift_started and not passed and _sky_wind_used and hero.velocity.x > 0 and absf(p.x - CROSSING.x) < 53 and absf(p.y - 47 - CROSSING.y) < 63:
		passed = true
		_success()
		hint = "Aterriza en la terraza de la derecha" if phase == 1 else "Entra en la segunda corriente, a la derecha"
	if passed and p.x >= 396 and p.x < RING.x - 95:
		hero.velocity.y = minf(hero.velocity.y, 65 - hero.tuning.gravity * delta)
	if phase == 2 and passed and absf(p.x - RING.x) < 95 and p.y < 476:
		second = true
		_lift(235, delta)
		if absf(p.y - 70 - RING.y) < 54 and absf(p.x - RING.x) < 60:
			hint = "Acerca la mano · Acción para agarrar"
			if hero.hand.global_position.distance_to(RING) <= 48.0 and hero.controls.consume(&"grab_throw"):
				caught = true
				hero._drop_object()
				hero.set_paraglider_pose(false)
				ring_contact = hero.hand.global_position
				grab_y = ring_contact.y
				_success()
				hint = "Desciende con la anilla"
				attack = "sail"


func _recover_sky_fall(delta: float) -> bool:
	if not is_instance_valid(terrain) or hero.dead or hero.celebrating:
		return false
	var p := hero.position
	# Solo actúa bajo un precipicio verdadero. Primero se eleva en el aire
	# libre; después devuelve lateralmente a la roca. No atraviesa su canto.
	if not _sky_rescue and p.y > 632.0 and TERRAIN.in_sky_gap(p.x):
		_sky_rescue = true
		_sky_rescue_risen = false
		_sky_rescue_goal = 365.0 if p.x < 430.0 else 520.0
		if caught or (p.x > 640.0 and hero.controls.horizontal() >= 0.0):
			_sky_rescue_goal = 748.0
		if task == "wave" and not caught:
			# Se repite únicamente el enlace aéreo, no la fase ni los cierres.
			lift_started = false
			passed = false
			second = false
			_sky_wind_used = false
			_miss()
		hint = "La nube te devuelve a un lugar seguro"
		terrain.rescue_active = true
	if not _sky_rescue:
		return false
	if hero.is_on_floor() and _sky_rescue_risen:
		_sky_rescue = false
		terrain.rescue_active = false
		if task == "wave" and not caught:
			hint = "Vuelve a la primera corriente para continuar"
		return false
	if not _sky_rescue_risen:
		hero.velocity.y = move_toward(hero.velocity.y, -395.0 - hero.tuning.gravity * delta, 5100.0 * delta)
		hero.velocity.x = move_toward(hero.velocity.x, 0.0, 4200.0 * delta)
		if p.y <= 538.0:
			_sky_rescue_risen = true
	else:
		var difference := _sky_rescue_goal - p.x
		var speed := clampf(difference * 8.0, -180.0, 180.0)
		# El recorrido asistido usa la velocidad, nunca escribe posición.
		hero.velocity.x = speed - hero.controls.horizontal() * hero.tuning.air_acceleration * delta
		hero.velocity.y = move_toward(hero.velocity.y, 120.0 - hero.tuning.gravity * delta, 3100.0 * delta)
		if absf(difference) > 24.0:
			hero.velocity.y = minf(hero.velocity.y, -hero.tuning.gravity * delta)
	return true


func _lift(top: float, delta: float) -> void:
	var speed := clampf((top - hero.position.y) * 8, -320, 95)
	hero.velocity.y = speed - hero.tuning.gravity * delta


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state not in [State.WARNING, State.ATTACK]:
		return result
	match task:
		"retry", "dive", "strike", "tail":
			if _art_id == "manglon":
				if state == State.WARNING:
					result.append(Rect2(_tail_target - Vector2(47, 49), Vector2(94, 92)))
				elif elapsed >= 0.28 and elapsed < 0.62 and _tail_current.size() >= 2:
					var bound := Rect2(_tail_current[0], Vector2.ZERO)
					for point in _tail_current:
						bound = bound.expand(point)
					result.append(bound.grow(10.0))
			elif state == State.WARNING or (elapsed >= 0.3 and elapsed < 0.58):
				result.append(Rect2(focal_x - 61, 425, 122, 175))
		"wave":
			var limit := 405 if _art_id == "alisol" else 55
			if state == State.WARNING:
				result.append(Rect2(limit, 553, 926 - limit, 47))
			elif traveling_x > limit and not caught and phase == 1:
				var crest_floor := 600.0
				if _art_id == "manglon":
					crest_floor = minf(float(TERRAIN.swamp_floor_at(traveling_x)), TERRAIN.SWAMP_WATER_Y + 4.0)
				result.append(Rect2(traveling_x - 50, crest_floor - 47, 100, 47))
	return result


func _draw() -> void:
	if state == State.WARNING:
		var duration := _swamp_warning_duration() if _art_id == "manglon" and task in ["strike","tail","retry"] else warning_seconds()
		FX.warnings(self, attack_boxes(), clampf(elapsed / duration, 0.0, 1.0))
	elif state == State.ATTACK:
		if _art_id == "manglon" and task in ["strike","tail","retry"]:
			FX.tail_contact(self, _tail_current, elapsed)
		else:
			FX.active(self, attack_boxes())

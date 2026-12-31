extends CampaignBoss
## Cada ronda avisa una sola amenaza, termina en un error visible y admite
## un salto sin objetos. La cesta y las corrientes ofrecen atajos opcionales.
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
var _charged := false
var terrain: Node2D
var _tail_previous := PackedVector2Array()
var _tail_current := PackedVector2Array()
var _tail_target := Vector2.ZERO
var _tail_in_basket := false
var _sky_rescue := false
var _sky_rescue_goal := 0.0
var _sky_rescue_risen := false
var ring_contact := RING
# Transporte horizontal real: desplazamiento por contacto con aire, no un
# empujón de daño. El retorno exterior solo nace al saltar de UNA repisa.
var _return_side := 0.0
var _return_time := 0.0
var _gust_crossed := 0.0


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
				if tile != null and tile.visible and tile.is_ground and (Rect2(tile.position, tile.dimensions) in arena.DEFINITION.ground_sections or Rect2(tile.position, tile.dimensions) in TERRAIN.SKY_DECKS):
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
	_reset_lift()
	actor.rotation = 0.0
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
	_return_side = 0.0
	_return_time = 0.0
	_gust_crossed = 0.0
	_sky_rescue = false
	_sky_rescue_risen = false


# El blanco se cierra al comenzar el aviso, nunca corrige la trayectoria
# detrás de Diego. El cuerpo termina donde aterriza, también en OPEN.
var _launch := Vector2.ZERO
var _landing := Vector2.ZERO
var _swing_handed := 1.0
var _lead_in := false
var _basket_catch := false

func _phase_start() -> void:
	_start_child_round(false)


func _start_child_round(retry: bool) -> void:
	trapping = false
	struck = false
	avoided = false
	_gust_crossed = 0.0
	_basket_catch = false
	_tail_in_basket = false
	_charged = false
	actor.rotation = 0.0
	_tail_previous.clear()
	_tail_current.clear()
	_launch = actor.global_position
	if _art_id == "manglon":
		# La cola, y no un rectángulo invisible, hace contacto. Quien suba
		# al tronco puede cebar voluntariamente el golpe contra la cesta.
		task = "tail" if phase % 2 == 0 else "strike"
		attack = task
		focal_x = clampf(hero.position.x, 70.0, 1205.0)
		_basket_catch = elements.is_on_trunk() and hero.position.x > ELEMENTS.PIVOT.x - 12.0
		if _basket_catch:
			focal_x = elements.lever.to_global(Vector2(119, -12)).x
		_swing_handed = -1.0 if focal_x <= 1090.0 else 1.0
		var foot_x := clampf(focal_x - _swing_handed * 53.0,72.0,1207.0)
		_landing = Vector2(foot_x, TERRAIN.SWAMP_APPROACH.position.y if _basket_catch else TERRAIN.swamp_floor_at(foot_x))
		_tail_target = elements.lever.to_global(Vector2(119,-12)) if _basket_catch else Vector2(focal_x, _landing.y - 41.0)
		actor.scale.x = _swing_handed
		hint = "Esquiva la cola; ataca cuando pierda el equilibrio."
	else:
		task = "dive"
		attack = "dive"
		configure_sky_winds(phase)
		_landing = _sky_landing(hero.position.x)
		focal_x = _landing.x
		_swing_handed = -1.0 if _landing.x > _launch.x else 1.0
		actor.scale.x = _swing_handed
		hint = "Apártate de la sombra. Al aterrizar se le atasca el pico."
	_lead_in = not retry and phase > 1 and phase % 2 == 0 and adventure_tier >= 2 and assistance() < 1.30
	if _lead_in and _art_id == "manglon" and not _basket_catch:
		# Variación de barro: un chapoteo bajo antes de la cola, con aviso propio.
		task = "mud_wave"
		attack = "wave"
		_wave_origin_x = clampf(_launch.x,80.0,1210.0)
		_wave_dir = -1.0 if _wave_origin_x >= hero.position.x else 1.0
		traveling_x = _wave_origin_x
	elif _lead_in and _art_id == "alisol":
		# La ráfaga hace de techo móvil: a pie se puede pasar por debajo,
		# al planear hay que cederle paso. Después el picado tiene otro aviso.
		task = "gust"
		attack = "wave"
		_wave_dir = -1.0 if _landing.x < 665.0 else 1.0
		_wave_origin_x = clampf(_landing.x-_wave_dir*310.0,96.0,1184.0)
		traveling_x = _wave_origin_x
	secondary = attack == "wave"
	_enter(State.WARNING)


var _wave_origin_x := 0.0
var _wave_dir := -1.0


func _sky_landing(x: float) -> Vector2:
	# Los bordes se retraen 34 px: las garras tocan una superficie real,
	# aunque Diego sobrevuele el vacío al fijar la marca.
	var nearest := Vector2(120,600)
	var best := INF
	for deck: Rect2 in TERRAIN.SKY_DECKS:
		var candidate := Vector2(clampf(x,deck.position.x+34,deck.end.x-34),deck.position.y)
		var d := absf(candidate.x-x)
		if d < best-0.1 or (absf(d-best) < 0.1 and candidate.y < nearest.y):
			best = d
			nearest = candidate
	return nearest


func can_ride_wind() -> bool:
	return _art_id == "alisol" and state not in [State.WAITING,State.DEFEATED]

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


func _opening_time() -> float:
	# La cesta mordida es un premio al riesgo, no la entrada obligatoria.
	return super._opening_time() + (1.0 if trapping else 0.0)


func _retry_shot() -> void:
	_start_child_round(true)


func warning_seconds() -> float:
	var minimum := super.warning_seconds()
	if _art_id == "manglon" and task in ["tail","strike"]:
		return maxf(minimum,absf(_landing.x-_launch.x)/400.0+0.28)
	return minimum


func _step(delta: float) -> void:
	if not is_instance_valid(elements):
		return
	elements.tick(delta)
	if is_instance_valid(terrain):
		terrain.advance(delta)
	if _art_id == "alisol":
		if _recover_sky_fall(delta):
			return
		_edge_return_wind(delta)
	if _art_id=="alisol" and can_ride_wind():
		var hand:Vector2 = hero.hand.global_position
		if not passed and hand.distance_to(CROSSING)<67.0:
			passed=true
		# La anilla cede a la mano y vuelve al mástil al soltarla. No
		# consume Acción ni puede bloquear un lanzamiento o la victoria.
		if not caught and not hero.is_on_floor() and hand.distance_to(RING)<36.0:
			caught=true
		elif caught and (hero.is_on_floor() or hand.distance_to(RING)>69.0):
			caught=false
		if not caught:
			ring_contact=ring_contact.lerp(RING,1.0-exp(-9.0*delta))
	if state == State.HURT:
		if not reduced_motion:
			actor.rotation = sin(minf(elapsed/0.75,1.0)*TAU)*(0.16 if _art_id=="manglon" else -0.21)
		return
	if state == State.DEFEATED:
		var t:=smoothstep(0.10,1.38,elapsed)
		if _art_id=="manglon":
			actor.rotation=0.15*_swing_handed*t
		elif _art_id=="alisol":
			# Dos saltitos de celebración; no despega huyendo de Diego.
			actor.global_position=_landing+Vector2(12.0*t,-absf(sin(t*TAU))*23.0*(1.0-t)) if not reduced_motion else _landing
		return
	if state not in [State.WARNING,State.ATTACK]:
		return
	if state == State.WARNING:
		var t := smoothstep(0.0,maxf(0.2,warning_seconds()-0.25),elapsed)
		if _art_id == "manglon" and task != "mud_wave":
			var x := lerpf(_launch.x,_landing.x,t)
			var floor_y: float = TERRAIN.swamp_floor_at(x)
			if _basket_catch:
				floor_y = lerpf(floor_y,_landing.y,smoothstep(0.60,1.0,t))
			actor.global_position = Vector2(x, floor_y)
		elif _art_id == "alisol":
			var altitude := 158.0 if _lead_in else 202.0
			var height := minf(_landing.y-242.0,altitude)
			var above := Vector2(_landing.x + _swing_handed * (114.0 if _lead_in else 70.0), height)
			if task=="gust":
				above = Vector2(_wave_origin_x, _landing.y-85.0)
			actor.global_position = _launch.lerp(above,t) + Vector2.UP * (45.0*sin(PI*t))
			actor.rotation = (0.12*_swing_handed*t if not reduced_motion else 0.0)
		if elapsed >= warning_seconds():
			_launch = actor.global_position
			_enter(State.ATTACK)
		return
	if task == "gust":
		traveling_x = _wave_origin_x + elapsed*_wave_dir*245.0/assistance()
		if adventure_tier >= 3:
			_crosswind(delta)
		else:
			_damage()
		if elapsed >= 2.45*assistance():
			_start_child_round(true)
	elif task == "mud_wave":
		_swamp_wave()
	elif _art_id == "manglon":
		_swamp_strike()
	elif _art_id == "alisol":
		_dive()


func _crosswind(delta: float) -> void:
	# La ráfaga no roba salud: el desafío es conservar la trayectoria.
	# move_and_collide respeta roca, techo y cuerpo de verdad en ambos Hz.
	if hero.is_on_floor() or hero.dead or hero.celebrating or _sky_rescue:
		return
	if hero.position.x < 104.0 or hero.position.x > 1176.0:
		return # tramo de frenado y aterrizaje exterior siempre libres
	var regions := attack_boxes()
	if regions.is_empty() or not _capsule_hits_box(regions[0]):
		return
	var before := hero.position.x
	var opposed := maxf(0.0, -hero.controls.horizontal() * _wave_dir)
	var drift := _wave_dir * lerpf(124.0, 40.0, opposed) / assistance()
	hero.move_and_collide(Vector2(drift * delta, 0.0))
	_gust_crossed += absf(hero.position.x - before)


func _edge_return_wind(delta: float) -> void:
	# Se activa únicamente tras apoyar los pies en una isla inferior Y
	# saltar hacia dentro. Soltar/invertir el mando corta la corriente.
	if state in [State.INTRO, State.WAITING, State.DEFEATED] or hero.dead or hero.celebrating:
		_return_side = 0.0
		_return_time = 0.0
		return
	var p := hero.position
	if hero.is_on_floor():
		_return_side = 0.0
		if absf(p.y - 684.0) < 4.0:
			if p.x >= -108 and p.x <= 4: _return_side = 1.0
			elif p.x >= 1276 and p.x <= 1388: _return_side = -1.0
		_return_time = 0.34 if _return_side != 0.0 else 0.0
		return
	if is_zero_approx(_return_side) or _return_time <= 0.0:
		return
	if hero.velocity.y > -20.0 or hero.controls.horizontal() * _return_side < 0.18 or p.y > 684.0:
		_return_time = 0.0
		return
	var exposure := _return_time / 0.34
	hero.move_and_collide(Vector2(_return_side * 95.0 * exposure * delta, 0.0))
	_return_time = maxf(0.0, _return_time - delta)


func _swamp_wave() -> void:
	var speed := 282.0/assistance()
	traveling_x = _wave_origin_x + _wave_dir*speed*elapsed
	_damage()
	if traveling_x < 44.0 or traveling_x > 1236.0 or elapsed >= 2.85*assistance():
		# Una segunda amenaza nunca comienza sin un aviso nuevo.
		_start_child_round(true)


func _dive() -> void:
	var duration := (0.98 if _lead_in else 0.81)*assistance()
	var t := clampf(elapsed / duration,0.0,1.0)
	var path := t*t*(2.0-t)
	actor.global_position = _launch.lerp(_landing,path)
	if not reduced_motion:
		actor.rotation = _swing_handed*0.26*sin(t*PI)
	if t >= 0.60 and elapsed <= duration + 0.14:
		_damage()
	if elapsed >= duration + 0.30:
		actor.rotation = 0.0
		_open_at(_landing)


func _open_at(foot: Vector2) -> void:
	_solve()
	if state == State.OPEN:
		actor.global_position = foot
		_weak.position = actor.transform * actor.weak_point_local()
		trapping = _art_id == "manglon" and _basket_catch and _tail_in_basket
		_charged = trapping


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
	actor.global_position = _landing
	actor.perform("attack",phase,elapsed,reduced_motion,secondary,attack,warning_seconds())
	_tail_previous = _tail_current
	_tail_current = _swamp_sample_tail()
	if _basket_catch and not _tail_current.is_empty() and elapsed>=0.23 and elapsed<0.63:
		for knot in _tail_current:
			if Rect2(77,-43,84,54).has_point(elements.lever.to_local(knot)):
				_tail_in_basket = true
	if elapsed >= 0.23 and elapsed < 0.63 and not struck and _swamp_tail_hit():
		struck = true
		hero.take_damage(_tail_current[-1])
	# El mismo error del monstruo ocurre incluso si alcanza a Diego.
	# La invulnerabilidad de recuperación no exige repetir la ronda.
	if elapsed >= 0.63 and not reduced_motion:
		actor.rotation = sin(smoothstep(0.63,1.12,elapsed)*TAU) * 0.12*_swing_handed
	if elapsed >= 1.12:
		actor.rotation = 0.0
		_open_at(_landing)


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
		_miss()
		hint = "La nube te devuelve a un lugar seguro"
		terrain.rescue_active = true
	if not _sky_rescue:
		return false
	if hero.is_on_floor() and _sky_rescue_risen:
		_sky_rescue = false
		terrain.rescue_active = false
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


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state not in [State.WARNING, State.ATTACK]:
		return result
	match task:
		"tail","strike":
			if state == State.WARNING:
				result.append(Rect2(_tail_target-Vector2(45,34),Vector2(90,74)))
			elif elapsed >= 0.23 and elapsed < 0.63 and _tail_current.size() >= 2:
				var bound := Rect2(_tail_current[0],Vector2.ZERO)
				for point in _tail_current:
					bound = bound.expand(point)
				result.append(bound.grow(10.0))
		"mud_wave":
			if state == State.WARNING:
				result.append(Rect2(minf(_wave_origin_x,hero.position.x),TERRAIN.SWAMP_WATER_Y-53.0,maxf(65.0,absf(_wave_origin_x-hero.position.x)),44.0))
			else:
				var floor_y: float = minf(TERRAIN.swamp_floor_at(traveling_x),TERRAIN.SWAMP_WATER_Y+4)
				result.append(Rect2(traveling_x-34.0,floor_y-38.0,68.0,38.0))
		"gust":
			var x := _wave_origin_x if state==State.WARNING else traveling_x
			result.append(Rect2(x-43.0,_landing.y-152.0,86.0,32.0))
		"dive":
			if state == State.WARNING:
				result.append(Rect2(_landing-Vector2(52.0,112.0),Vector2(104.0,112.0)))
			else:
				var duration := (0.98 if _lead_in else 0.81)*assistance()
				if elapsed>=duration*0.6 and elapsed<=duration+0.14:
					# Patas y pecho del ave, no toda la columna hasta el cielo.
					result.append(Rect2(actor.global_position-Vector2(49.0,76.0),Vector2(98.0,78.0)))
	return result


func _draw() -> void:
	if state == State.WARNING:
		# La señal de ráfaga es la manga de tela que cambia de sentido
		# sobre los mástiles reales; no una marca flotante de aterrizaje.
		if task != "gust":
			FX.child_footprints(self,attack_boxes(),clampf(elapsed/warning_seconds(),0.0,1.0))
	elif state == State.ATTACK:
		if _art_id == "manglon" and task != "mud_wave":
			FX.tail_contact(self,_tail_current,elapsed)
		elif task in ["mud_wave","gust"]:
			FX.active(self,attack_boxes())
		elif task == "dive" and elapsed > (0.98 if _lead_in else 0.81)*assistance():
			FX.child_landing(self,_landing,"alisol",elapsed)
	elif state == State.OPEN:
		FX.child_open(self,actor,_art_id,elapsed,phase == 1 or assistance() > 1.0)

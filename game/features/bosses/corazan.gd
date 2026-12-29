class_name CorazanBoss
extends StaticBody2D
## La pinza y las olas alternan superficie y profundidad. La bomba sumergida
## abre el cerrojo de fase; sólo un objeto lanzado desde seco daña la perla.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated
signal cue_played(kind: String)

const PAINT := preload("res://game/core/components/painted_fx.gd")
enum State { WAITING, INTRO, CLAW_WARNING, CLAW, BELL_WARNING, WAVE, OPEN, HURT, DEFEATED, VALVE, RETURN, SUCTION, RELEASE }
const CUES := ["idle","intro","warn","attack","warn","attack","open","hurt","defeated","idle","idle","attack","defeated"]

const LANE_LEFT := 58.0
const LANE_RIGHT := 1222.0
const CHARGE_END_X := 183.0
const CHARGE_HALF_HEIGHT := 52.0
const WAVE_HALF_HEIGHT := 38.0
const WAVE_HALF_WIDTH := 32.0
# Un movimiento real de al menos media zancada: no basta cambiar la pose.
const EVADE_DISPLACEMENT := 24.0
const BODY_CENTER_OFFSET := Vector2(0.0, -76.0)
const HERO_CENTER_OFFSET := Vector2(0.0, -60.0)
const SWIM_HALF_LENGTH := 36.0
const SWIM_HALF_WIDTH := 18.0
const CHARGE_RETURN := 0.68
const WAKE_BONUS := 1.0
const WAKE_LEFT := 564.0
const WAKE_RIGHT := 936.0

var maximum_health := 1
@export var warning_seconds: float = 1.65
@export var opening_seconds: float = 7.5
var surface_y := 410.0
var pool: CoralWater
var valve_positions: Array[Vector2] = []
var firing_deck := Rect2()
var valve_latched := false
var _surface_attack := true
var minimum_lane_y: float = 475.0
var maximum_lane_y: float = 520.0
var health: int
var state: State = State.WAITING
var elapsed: float = 0.0
var hero: DiegoPlayer
var cycle: int
var lane_y: float
var wave_x: float
var bell_beats: int
var breakwaters: Array[Rect2] = []
var actor := preload("res://game/features/bosses/guardian_actor.gd").new()
var _weak := CollisionShape2D.new()
var reduced_motion := false
var phase := 1
var misses := 0
var passed := 0
var _intake: Texture2D
var _rotor: Texture2D
const ROUTE := [Vector2(440, 562), Vector2(586, 530), Vector2(823, 455)]
var rhythm := BossRhythm.new()
var _dock: Vector2
var _alarm_start: Vector2
var _wave_from_right: bool
var _attack_hit: bool
var _bell_audio: AudioStreamPlayer
var flanked := false
var _wake_distance := 0.0
var _previous_swim_center := Vector2.ZERO
var _wave_origin := Vector2.ZERO
var _wave_contact := false
var _wave_intent := false
var _wave_countered := false
var _wave_crossed := false
var _wave_failed := false
var _wave_failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -2
	_dock = global_position
	collision_layer = 64
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(68, 68)
	_weak.shape = shape
	add_child(_weak)
	add_child(actor)
	actor.setup("corazan")
	# El cierre físico sigue la joya visible del atlas, independiente de
	# la franja de presión (BODY_CENTER_OFFSET sigue siendo la pinza).
	_weak.position = actor.position + actor.weak_point_local()
	_intake = load("res://game/assets/textures/guardians/intake.png")
	_rotor = load("res://game/assets/textures/guardians/rotor.png")
	_bell_audio = AudioStreamPlayer.new()
	_bell_audio.stream = preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")
	_bell_audio.volume_db = -12.0
	_bell_audio.bus = &"Music"
	add_child(_bell_audio)
	reset_encounter()


func reset_encounter() -> void:
	cycle = 0
	valve_latched = false
	_surface_attack = true
	flanked = false
	_wake_distance = 0.0
	health = maximum_health
	bell_beats = 0
	lane_y = _dock.y + BODY_CENTER_OFFSET.y
	global_position = _dock
	_attack_hit = false
	_wave_contact = false
	_wave_intent = false
	_wave_countered = false
	_wave_crossed = false
	_wave_failed = false
	_wave_failures = 0
	rhythm.reset()
	_wave_from_right = true
	_bell_audio.stop()
	phase = 1
	misses = 0
	passed = 0
	actor.perform("idle", phase, 0.0, reduced_motion)
	_enter(State.WAITING)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	if state in [State.CLAW_WARNING, State.BELL_WARNING]:
		cue_played.emit("warn")
		# Señal fija: si Diego está sobre las plataformas o vadeando, se
		# anuncia un golpe bajo que puede saltar. Si bucea, la pinza
		# o presión recorre el carril del agua, no una altura imposible.
		_surface_attack = not is_instance_valid(hero) or not is_instance_valid(hero.swim_water) \
			or hero.global_position.y < surface_y + 112.0
		var target := (hero.global_position + HERO_CENTER_OFFSET).y if is_instance_valid(hero) else lane_y
		if _surface_attack:
			lane_y = surface_y - (36.0 if state == State.CLAW_WARNING else 19.0)
		else:
			lane_y = clampf(target, minimum_lane_y, maximum_lane_y)
			if state == State.BELL_WARNING and combat_phase() == 2:
				lane_y = minimum_lane_y + 8.0 if target < (minimum_lane_y + maximum_lane_y) * 0.5 else maximum_lane_y - 8.0
		_alarm_start = global_position
		_attack_hit = false
	if state == State.BELL_WARNING:
		bell_beats = 0
		_wave_origin = hero.global_position if is_instance_valid(hero) else Vector2.ZERO
		_wave_contact = false
		_wave_intent = false
		_wave_countered = false
		_wave_crossed = false
		# En la segunda fase puede venir de ambos lados: nace en el
		# extremo más lejano para dar margen de reacción. Un reintento
		# conserva el sentido anunciado, sin sorprender al jugador.
		if not _wave_failed:
			_wave_from_right = combat_phase() == 1 or not is_instance_valid(hero) \
				or hero.global_position.x < (LANE_LEFT + LANE_RIGHT) * 0.5
		wave_x = LANE_RIGHT if _wave_from_right else LANE_LEFT
	if state == State.CLAW:
		_wake_distance = 0.0
		_previous_swim_center = hero.global_position + HERO_CENTER_OFFSET
	if state == State.OPEN:
		rhythm.begin_opening()
	state_changed.emit(next)
	queue_redraw()


func combat_phase() -> int:
	return phase


func opening_hit_limit() -> int:
	return 1


func pearl_position() -> Vector2:
	return _weak.global_position


func _warning_time() -> float:
	return warning_seconds * (1.3 if maxi(misses, _wave_failures) >= 2 else 1.0)


func _charge_time() -> float:
	return 0.92 if combat_phase() == 2 else 1.12


func _next_attack() -> void:
	flanked = false
	_enter(State.BELL_WARNING if valve_latched else State.CLAW_WARNING)


func _finish_attack() -> void:
	if state == State.CLAW:
		_enter(State.BELL_WARNING)
	elif _wave_crossed and _wave_countered and not _wave_contact:
		_wave_failed = false
		_wave_failures = 0
		cue_played.emit("success")
		_enter(State.RETURN if valve_latched else State.VALVE)
	else:
		# La rueda sigue bloqueada: si el frente tocó la cápsula, la
		# invulnerabilidad de un golpe anterior no sustituye la maniobra.
		# Se repite sólo la ola (no la pinza, ni la rueda ya accionada).
		_wave_failures += 1
		_wave_failed = true
		cue_played.emit("error")
		_enter(State.BELL_WARNING)


func skip_sequence() -> void:
	if state == State.INTRO:
		_next_attack()
	elif state == State.RELEASE:
		_enter(State.DEFEATED)
		defeated.emit()


func objective_hint() -> String:
	match state:
		State.INTRO: return "Bucea hasta la bomba y vuelve a la roca de tiro"
		State.CLAW_WARNING, State.CLAW: return "¡Salta la pinza!" if _surface_attack else "Cambia de profundidad"
		State.BELL_WARNING, State.WAVE:
			if _wave_failed:
				return "Otra ola · salta o bucea" if _surface_attack else "Otra ola · cambia de profundidad o usa la roca"
			return "¡Salta la ola o bucea!" if _surface_attack else "Cambia de profundidad o usa el remanso"
		State.VALVE: return "Bucea y usa Acción en la bomba %d" % phase
		State.RETURN: return "Emerge con un salto en la roca de la derecha"
		State.OPEN: return "Lanza a la perla desde la roca"
		State.HURT: return "¡Bomba liberada!"
		State.SUCTION: return ["Nada a la izquierda por la toma baja", "Cruza el remanso central", "Sube por las burbujas hasta la toma derecha"][passed]
	return "¡El faro vuelve a brillar!"


func _swim_route() -> void:
	if hero.swim_water != pool:
		return
	var center := hero.global_position + HERO_CENTER_OFFSET
	var dist := center.distance_to(ROUTE[passed])
	if passed == 0 and dist < 38.0 and hero.velocity.x < -5.0:
		passed += 1
		cue_played.emit("success")
	elif passed == 1 and dist < 41.0 and hero.velocity.x > 5.0:
		passed += 1
		cue_played.emit("success")
	elif passed == 2 and dist < 40.0 and hero.velocity.y < -3.0 and hero.velocity.x > 5.0:
		_enter(State.RELEASE)
		hero.celebrate()
		cue_played.emit("victory")


func valve_position() -> Vector2:
	if valve_positions.is_empty():
		return Vector2.INF
	return valve_positions[mini(combat_phase() - 1, valve_positions.size() - 1)]


func try_activate_valve(at: Vector2) -> bool:
	# La acción normal la entrega CoralWater sólo cuando el jugador está
	# nadando y tiene ambas manos libres. No basta pasar cerca del icono.
	if state != State.VALVE or valve_latched or not is_instance_valid(hero) \
			or not is_instance_valid(pool) or hero.swim_water != pool or is_instance_valid(hero.held_object):
		return false
	var center := hero.body_collision.global_position
	if center.distance_to(at) > 5.0 or hero.global_position.y < surface_y + 118.0:
		return false
	var position_of_wheel := valve_position()
	if at.distance_to(position_of_wheel) > 69.0:
		return false
	if not at.is_equal_approx(position_of_wheel):
		var ray := PhysicsRayQueryParameters2D.create(at, position_of_wheel, 1)
		ray.hit_from_inside = true
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	valve_latched = true
	cue_played.emit("success")
	_enter(State.RETURN if phase == 1 else State.SUCTION)
	return true


func ready_to_fire() -> bool:
	# El reloj de la perla empieza al alcanzar el puesto de tiro en aire,
	# no durante el regreso desde la bomba ni en una caída bajo el agua.
	if not is_instance_valid(hero) or hero.swim_water != null or not hero.is_on_floor():
		return false
	var feet := hero.global_position
	return feet.x >= firing_deck.position.x + 14.0 and feet.x <= firing_deck.end.x - 14.0 \
		and absf(feet.y - firing_deck.position.y) <= 6.0


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not valve_latched or not is_instance_valid(object) \
			or not object.can_cause_thrown_damage() or object._thrown_wet:
		return
	if not is_instance_valid(hero) or hero.dead or phase != 1:
		return
	# El contacto válido es el volumen físico de la perla. Medir a la
	# esquina real de su rectángulo, no a otro círculo más pequeño que
	# rechazaba piñas que ya habían contactado con el cierre visible.
	var half := (_weak.shape as RectangleShape2D).size * 0.5
	var separation := ((object.global_position-pearl_position()).abs()-half).max(Vector2.ZERO)
	if separation.length() > object.definition.collision_radius + 1.5:
		return
	if not rhythm.accept_throw(object, 1):
		return
	health = 0
	valve_latched = false
	_enter(State.HURT)
	cue_played.emit("success")
	health_changed.emit(health, maximum_health)
	for other in get_parent().get_children():
		if other != object and other is ThrowableObject and other.state == ThrowableObject.State.THROWN:
			other.reset_to_spawn()


func warning_bounds() -> Rect2:
	if state == State.CLAW_WARNING:
		return Rect2(CHARGE_END_X - 66.0, lane_y - CHARGE_HALF_HEIGHT,
			_dock.x + 56.0 - (CHARGE_END_X - 66.0), 2.0 * CHARGE_HALF_HEIGHT)
	if state == State.BELL_WARNING:
		return Rect2(LANE_LEFT, lane_y - WAVE_HALF_HEIGHT, LANE_RIGHT - LANE_LEFT, 2.0 * WAVE_HALF_HEIGHT)
	return Rect2()


func attack_bounds() -> Rect2:
	if state == State.CLAW and elapsed < _charge_time():
		return Rect2(global_position.x - 66.0, lane_y - CHARGE_HALF_HEIGHT, 122.0, 2.0 * CHARGE_HALF_HEIGHT)
	if state == State.WAVE:
		return Rect2(wave_x - WAVE_HALF_WIDTH, lane_y - WAVE_HALF_HEIGHT,
			2.0 * WAVE_HALF_WIDTH, 2.0 * WAVE_HALF_HEIGHT)
	return Rect2()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	elapsed += delta
	match state:
		State.INTRO:
			if elapsed >= 2.6:
				_next_attack()
		State.CLAW_WARNING:
			var lane_start := Vector2(_dock.x, lane_y - BODY_CENTER_OFFSET.y)
			global_position = _alarm_start.lerp(lane_start, smoothstep(0.0, _warning_time() * 0.83, elapsed))
			if elapsed >= _warning_time():
				_enter(State.CLAW)
		State.CLAW:
			var active := _charge_time()
			var lane_start := Vector2(_dock.x, lane_y - BODY_CENTER_OFFSET.y)
			var lane_end := Vector2(CHARGE_END_X, lane_start.y)
			if elapsed < active:
				global_position = lane_start.lerp(lane_end, smoothstep(0.0, active, elapsed))
				_tick_wake()
			else:
				# Regreso del cangrejo sin daño; la franja desaparece antes de subir o bajar.
				global_position = lane_end.lerp(_dock, smoothstep(active, active + CHARGE_RETURN, elapsed))
				if elapsed >= active + CHARGE_RETURN:
					_finish_attack()
		State.BELL_WARNING:
			_observe_wave_intent()
			var count: int = 0 if elapsed < 0.24 else (1 if elapsed < 0.90 else 2)
			if count > bell_beats:
				bell_beats = count
				_bell_audio.play()
			if elapsed >= _warning_time() + 0.42:
				_enter(State.WAVE)
		State.WAVE:
			_observe_wave_intent()
			var end := LANE_LEFT if _wave_from_right else LANE_RIGHT
			var previous := wave_x
			wave_x = move_toward(wave_x, end, delta * wave_speed())
			# El último paso de la cresta también es físico; evaluar el
			# barrido antes de cambiar de estado.
			_observe_wave(previous)
			if is_equal_approx(wave_x, end):
				_finish_attack()
		State.VALVE:
			# Cadena superada. El agua queda libre para actuar sobre la
			# rueda; no hay un ataque simultáneo cuando se aprende el mecanismo.
			pass
		State.RETURN:
			if ready_to_fire():
				_enter(State.OPEN)
		State.HURT:
			if elapsed >= 0.95:
				phase = 2
				misses = 0
				cycle += 1
				_next_attack()
		State.OPEN:
			if elapsed >= opening_time():
				misses += 1
				cue_played.emit("error")
				_next_attack()
		State.SUCTION:
			_swim_route()
		State.RELEASE:
			if elapsed >= 2.0:
				skip_sequence()
	var threat := attack_bounds()
	if state == State.CLAW and threat.has_area() and not _attack_hit:
		if _touches_hero(threat):
			_attack_hit = hero.take_damage(threat.get_center())
	var pattern := ""
	match state:
		State.CLAW_WARNING, State.CLAW: pattern = "claw"
		State.BELL_WARNING, State.WAVE: pattern = "wave"
		State.SUCTION: pattern = "suction"
	actor.perform(CUES[state], phase, elapsed, reduced_motion,
		state in [State.BELL_WARNING, State.WAVE, State.SUCTION], pattern, _warning_time())
	queue_redraw()


func wave_speed() -> float:
	return 478.0 if combat_phase() == 2 else 422.0


# La misma cápsula orientada gobierna ambos ataques. Una caja envolvente
# acelera el descarte lateral; sólo la distancia al segmento con su radio
# puede causar daño (esquinas transparentes de la caja no impactan).
func _hero_hurt_center() -> Vector2:
	if hero.swim_water == pool and hero.swim_rig.visible:
		return hero.global_position + HERO_CENTER_OFFSET
	return hero.body_collision.global_position


func _hero_hurt_axis() -> Vector2:
	var capsule := hero.body_collision.shape as CapsuleShape2D
	if hero.swim_water == pool and hero.swim_rig.visible:
		return hero.facing_node.transform.basis_xform(Vector2.UP).normalized() * (SWIM_HALF_LENGTH-SWIM_HALF_WIDTH)
	return Vector2.UP * (capsule.height*0.5-capsule.radius)


func _hero_hurt_radius() -> float:
	var capsule := hero.body_collision.shape as CapsuleShape2D
	return SWIM_HALF_WIDTH if hero.swim_water == pool and hero.swim_rig.visible else capsule.radius


func _hero_hurtbox() -> Rect2:
	var half := _hero_hurt_axis().abs() + Vector2.ONE*_hero_hurt_radius()
	return Rect2(_hero_hurt_center()-half, 2.0*half)


func _touches_hero(threat: Rect2) -> bool:
	if not threat.intersects(_hero_hurtbox()):
		return false
	var center := _hero_hurt_center()
	var arm := _hero_hurt_axis()
	var a := center-arm
	var b := center+arm
	if threat.has_point(a) or threat.has_point(b):
		return true
	var radius := _hero_hurt_radius()
	var corners: Array[Vector2] = [threat.position, Vector2(threat.end.x,threat.position.y),
		threat.end, Vector2(threat.position.x,threat.end.y)]
	for i in corners.size():
		var pair := Geometry2D.get_closest_points_between_segments(a,b,corners[i],corners[(i+1)%4])
		if pair[0].distance_squared_to(pair[1]) <= radius*radius:
			return true
	return false


func _observe_wave_intent() -> void:
	# La flotabilidad, la caída desde una cornisa o el retroceso de un
	# golpe previo no sustituyen por sí solos un movimiento voluntario.
	# No consumir entradas: también cuentan el toque corto ya ejecutado,
	# el impulso de brazada y la inercia después de soltar el mando.
	if _wave_intent:
		return
	if hero.swim_water == pool:
		_wave_intent = hero.controls.swim_direction().length() > 0.14 \
			or hero.controls.jump_hold() or hero._swim_kick_seconds > 0.0
	else:
		_wave_intent = absf(hero.controls.horizontal()) > 0.2 or hero.controls.jump_hold() \
			or (hero.jumps_used > 0 and hero.velocity.y < -35.0 and hero._action != &"hurt")


func _observe_wave(previous_x: float) -> void:
	var box := _hero_hurtbox()
	var center := box.get_center()
	var edge := minf(previous_x, wave_x) - WAVE_HALF_WIDTH
	var end := maxf(previous_x, wave_x) + WAVE_HALF_WIDTH
	if box.end.x <= edge or box.position.x >= end:
		return
	var crosses_lane := center.x >= LANE_LEFT and center.x <= LANE_RIGHT
	_wave_crossed = _wave_crossed or crosses_lane
	var front := Rect2(edge, lane_y-WAVE_HALF_HEIGHT,
		end-edge, 2.0*WAVE_HALF_HEIGHT)
	var covered := not _surface_attack and hero.swim_water == pool and is_in_breakwater_lee(center)
	if not covered and _touches_hero(front):
		# Una evasión se juzga por colisión real, aunque el daño esté
		# temporalmente bloqueado por los fotogramas de invulnerabilidad.
		_wave_contact = true
		if not _attack_hit:
			_attack_hit = hero.take_damage(front.get_center())
		return
	var displaced := absf(hero.global_position.y-_wave_origin.y) >= EVADE_DISPLACEMENT
	# La protección del sotavento es una alternativa física completa, no
	# requiere saltar en agua ni sea necesario abandonar un refugio seguro.
	# Ni salir por un extremo ni esperar fuera de la franja horizontal
	# demuestra la maniobra, aunque todavía pueda rozarla el frente.
	if crosses_lane and (covered or (displaced and _wave_intent)):
		_wave_countered = true


func opening_time() -> float:
	return (opening_seconds + (WAKE_BONUS if flanked else 0.0)) * (1.3 if misses >= 2 else 1.0)


func flank_route() -> Rect2:
	# La cámara mixta tiene menos calado. Elegir la estela de verdad
	# navegable, a >=74 píxeles de la pinza, nunca "por encima del mar".
	var floor_center := pool.floor_y() - 60.0 if is_instance_valid(pool) else 578.0
	var below := lane_y + CHARGE_HALF_HEIGHT + 22.0
	var above := lane_y - CHARGE_HALF_HEIGHT - 22.0
	var preferred := below if below <= floor_center - 7.0 else above
	var y := clampf(preferred, surface_y + 24.0, floor_center - 4.0)
	return Rect2(WAKE_LEFT, y - 10.0, WAKE_RIGHT - WAKE_LEFT, 20.0)


func _tick_wake() -> void:
	var center := hero.global_position + HERO_CENTER_OFFSET
	var advanced := minf(12.0, center.x - _previous_swim_center.x)
	var wake := flank_route()
	# La punta junto a la pinza no cuenta. Hay que nadar a la derecha
	# por el agua ya cruzada por Corazán, en sentido opuesto a la pinza.
	if not _surface_attack and is_instance_valid(hero.swim_water) and wake.has_point(center) and center.x >= global_position.x + 66.0:
		_wake_distance = maxf(0.0, _wake_distance + advanced)
		if _wake_distance >= 64.0:
			flanked = true
	else:
		_wake_distance = 0.0
	_previous_swim_center = center


func is_in_breakwater_lee(center: Vector2) -> bool:
	# La repisa frena el frente por el lado que queda detrás de ella. La
	# pinza nunca usa este atajo: se esquiva cambiando de capa de agua.
	if center.y < lane_y - WAVE_HALF_HEIGHT or center.y > lane_y + WAVE_HALF_HEIGHT:
		return false
	for rock in breakwaters:
		if lane_y + WAVE_HALF_HEIGHT < rock.position.y + 12.0 or center.y < rock.position.y - 7.0 or center.y > rock.end.y - 7.0:
			continue
		var distance := rock.position.x - center.x if _wave_from_right else center.x - rock.end.x
		if distance >= 20.0 and distance <= 105.0:
			return true
	return false


func _draw() -> void:
	if state in [State.SUCTION, State.RELEASE, State.DEFEATED, State.INTRO] and valve_positions.size() == 2:
		var progress := passed if state == State.SUCTION else (0 if state == State.INTRO else 3)
		for index in [0, 2]:
			var center := to_local(ROUTE[index])
			if _intake != null:
				draw_texture_rect(_intake, Rect2(center - Vector2(55, 43), Vector2(110, 86)), false)
			if _rotor != null and progress <= index:
				draw_set_transform(center, 0.0 if reduced_motion else elapsed * (2 if index == progress else 0.3))
				draw_texture_rect(_rotor, Rect2(-20, -20, 40, 40), false)
				draw_set_transform(Vector2.ZERO)
		if progress < 3:
			var start := to_local(valve_positions[1] if progress == 0 else ROUTE[progress - 1])
			var end := to_local(ROUTE[progress])
			for i in 9:
				var u := fposmod((i + (0.0 if reduced_motion else elapsed * 3.0)) / 9.0, 1.0)
				var at := start.lerp(end, u)
				PAINT.stamp(self, PAINT.BUBBLE, at, 9.0 + 19.0 * u, Color("cefbff"))
				if i % 3 == 0:
					var v := (end - start).normalized()
					draw_polyline(PackedVector2Array([at - v.rotated(0.65) * 10, at, at - v.rotated(-0.65) * 10]), Color("ffffff"), 2.5, true)
	var guide := warning_bounds()
	if guide.has_area():
		_draw_warning_lane(guide, -1.0 if state == State.CLAW_WARNING or _wave_from_right else 1.0)
		if state == State.BELL_WARNING:
			_draw_shelter_marks()
	if not _surface_attack and (state == State.CLAW_WARNING or (state == State.CLAW and elapsed < _charge_time())):
		_draw_flank_route()
	var active := attack_bounds()
	if active.has_area():
		var at := to_local(active.get_center())
		if state == State.WAVE:
			_draw_shelter_marks()
			_draw_pressure(at, -1.0 if _wave_from_right else 1.0)
		elif state == State.CLAW and not reduced_motion:
			_draw_swim_trail(at)


func _draw_shelter_marks() -> void:
	for rock in breakwaters:
		if lane_y + WAVE_HALF_HEIGHT < rock.position.y + 12.0:
			continue
		var lo := rock.position.x - 101.0 if _wave_from_right else rock.end.x + 24.0
		var l := to_local(Vector2(lo, maxf(lane_y, rock.position.y)))
		var r := l + Vector2(77.0, 0.0)
		# Forma de agua remansada, nunca depende del color o de la campana.
		draw_polyline(PackedVector2Array([l - Vector2(0, 13), l, r, r - Vector2(0, 13)]), Color("e4f6df"), 3, true)
		for i in 3:
			draw_arc(l + Vector2(16.0 + 21.0 * i, -11.0), 6.0, PI * 0.15, PI * 0.90, 8, Color("c0e0ca"), 1.8, true)


func _draw_warning_lane(bounds: Rect2, heading: float) -> void:
	# Forma y dirección visibles incluso sin sonido, destellos o cambio de color.
	var local := Rect2(to_local(bounds.position), bounds.size)
	var y0 := local.position.y
	var yc := local.get_center().y
	var y1 := local.end.y
	var left := local.position.x
	var right := local.end.x
	var border := Color(0.94, 0.63, 0.29, 0.25)
	var middle := Color(0.97, 0.72, 0.43, 0.075)
	draw_polygon(PackedVector2Array([Vector2(left, y0), Vector2(right, y0), Vector2(right, yc), Vector2(left, yc)]),
		PackedColorArray([border, border, middle, middle]))
	draw_polygon(PackedVector2Array([Vector2(left, yc), Vector2(right, yc), Vector2(right, y1), Vector2(left, y1)]),
		PackedColorArray([middle, middle, border, border]))
	var edge := Color("ffe6bb")
	for x in range(int(local.position.x) + 10, int(local.end.x) - 13, 30):
		draw_line(Vector2(x, local.position.y), Vector2(x + 15, local.position.y), edge, 2.5, true)
		draw_line(Vector2(x, local.end.y), Vector2(x + 15, local.end.y), edge, 2.5, true)
	for x in range(int(local.position.x) + 58, int(local.end.x) - 40, 124):
		var center := Vector2(x, local.get_center().y)
		var arrow := PackedVector2Array([center + Vector2(-heading * 10.0, -12.0),
			center + Vector2(heading * 7.0, 0.0), center + Vector2(-heading * 10.0, 12.0)])
		draw_polyline(arrow, edge, 3.5, true)


func _draw_pressure(at: Vector2, heading: float) -> void:
	# Cruza el mismo carril. Si encuentra la rompiente, el tramo bajo
	# de la espuma se corta en su corona, mientras arriba sigue visible.
	# La estela coincide con el sotavento físico, no un muro invisible.
	var bottom := 37.0
	if not _surface_attack:
		for rock in breakwaters:
			var upstream := rock.end.x if _wave_from_right else rock.position.x
			var downstream := rock.position.x if _wave_from_right else rock.end.x
			var wake_distance := (wave_x-downstream)*heading
			if absf(wave_x-upstream) < 36.0 and lane_y+WAVE_HALF_HEIGHT >= rock.position.y+12.0:
				PAINT.stamp(self, PAINT.SPLASH, to_local(Vector2(upstream, rock.position.y)), 43.0, Color("c6eee2"))
			var above_rock := (wave_x-upstream)*heading >= 0.0 and wake_distance <= 0.0
			var in_lee := wake_distance >= 20.0 and wake_distance <= 105.0
			if above_rock or in_lee:
				# Mantener visible y peligrosa la parte por encima del
				# remanso; la tolerancia de siete píxeles es la misma que
				# is_in_breakwater_lee, no ocultar una franja dañina.
				bottom = minf(bottom, rock.position.y-lane_y-(7.0 if in_lee else 0.0))
	var fraction := clampf((bottom+37.0)/74.0, 0.0, 1.0)
	if fraction <= 0.01:
		return
	var front := PackedVector2Array()
	for i in 15:
		var ratio := float(i) / 14.0 * fraction
		var bulge := sin(ratio * PI)
		var turbulence := 0.0 if reduced_motion else sin(ratio * 11.8 + elapsed * 8.0) * bulge * 2.4
		front.append(at + Vector2(heading * (-23.0 + bulge * 49.0 + turbulence), lerpf(-37.0, 37.0, ratio)))
	var polygon := front.duplicate()
	polygon.append(at + Vector2(-heading * 26.0, bottom))
	polygon.append(at + Vector2(-heading * 31.0, (bottom-37.0)*0.5))
	polygon.append(at + Vector2(-heading * 26.0, -37.0))
	var tints := PackedColorArray()
	for i in front.size():
		var crest := sin(float(i) / 14.0 * PI)
		tints.append(Color(0.32 + crest * 0.35, 0.78 + crest * 0.13, 0.78 + crest * 0.18, 0.42 + crest * 0.16))
	for i in 3:
		tints.append(Color(0.30, 0.77, 0.81, 0.07))
	draw_polygon(polygon, tints)
	draw_polyline(front, Color(0.74, 0.97, 0.92, 0.76), 3.2, true)
	for i in [3, 6, 9, 12]:
		var origin := front[i] - Vector2(heading * 7.0, 0.0)
		var curve := PackedVector2Array([
			origin - Vector2(heading * 57.0, 1.5 + float(i % 3) * 2.5),
			origin - Vector2(heading * 21.0, -4.0),
			origin])
		draw_polyline(curve, Color(0.70, 0.96, 0.92, 0.39), 1.65, true)


func _draw_flank_route() -> void:
	var wake := flank_route()
	var start := wake.position.x if state == State.CLAW_WARNING else maxf(wake.position.x, global_position.x + 66.0)
	var tint := Color("e6ffec") if flanked else Color("aad7ddd0")
	for x in range(int(start + 10), int(wake.end.x - 12), 32):
		var at := to_local(Vector2(x, wake.get_center().y))
		draw_polyline(PackedVector2Array([at + Vector2(-7, -6), at + Vector2(3, 0), at + Vector2(-7, 6)]),
			tint, 2.6, true)
		if state == State.CLAW:
			draw_arc(at + Vector2(-11, 0), 12, PI * 0.56, PI * 1.44, 9, tint, 1.6, true)


func _draw_swim_trail(at: Vector2) -> void:
	for i in 5:
		var x := 92.0 + i * 19.0
		var point := at + Vector2(x, sin(elapsed * 4.2 + i * 1.9) * 31.0)
		PAINT.stamp(self, PAINT.BUBBLE, point, 18.0 + 2.0 * i, Color(0.85, 0.95, 1.0, 0.85 - i * 0.11))

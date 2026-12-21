class_name CorazanBoss
extends StaticBody2D
## Ataques en carriles de profundidad, fijados al avisar. Solo la perla abierta recibe lanzamientos.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated

const PAINT := preload("res://game/core/components/painted_fx.gd")
enum State { WAITING, INTRO, CLAW_WARNING, CLAW, BELL_WARNING, WAVE, OPEN, HURT, DEFEATED }

const LANE_LEFT := 58.0
const LANE_RIGHT := 1222.0
const CHARGE_END_X := 183.0
const CHARGE_HALF_HEIGHT := 52.0
const WAVE_HALF_HEIGHT := 38.0
const BODY_CENTER_OFFSET := Vector2(0.0, -117.0)
const HERO_CENTER_OFFSET := Vector2(0.0, -60.0)
const HERO_HALF_SIZE := Vector2(20.0, 23.0)
const CHARGE_RETURN := 0.68
const WAKE_BONUS := 1.0
const WAKE_LEFT := 564.0
const WAKE_RIGHT := 936.0

@export var maximum_health: int = BossRhythm.HEALTH["corazan"]
@export var warning_seconds: float = 1.65
@export var opening_seconds: float = 4.8
var minimum_lane_y: float = 313.0
var maximum_lane_y: float = 534.0
var health: int
var state: State = State.WAITING
var elapsed: float = 0.0
var hero: DiegoPlayer
var cycle: int
var lane_y: float
var wave_x: float
var bell_beats: int
var breakwaters: Array[Rect2] = []
var visual: CorazanVisual
var rhythm := BossRhythm.new()
var _dock: Vector2
var _alarm_start: Vector2
var _wave_from_right: bool
var _open_recoil: float
var _attack_hit: bool
var _bell_audio: AudioStreamPlayer
var flanked := false
var _wake_distance := 0.0
var _previous_swim_center := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_dock = global_position
	collision_layer = 64
	collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(157, 170)
	collider.shape = shape
	collider.position = Vector2(4, -105)
	add_child(collider)
	visual = CorazanVisual.new()
	add_child(visual)
	_bell_audio = AudioStreamPlayer.new()
	_bell_audio.stream = preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")
	_bell_audio.volume_db = -12.0
	_bell_audio.bus = &"Music"
	add_child(_bell_audio)
	reset_encounter()


func reset_encounter() -> void:
	cycle = 0
	flanked = false
	_wake_distance = 0.0
	health = maximum_health
	bell_beats = 0
	lane_y = _dock.y + BODY_CENTER_OFFSET.y
	global_position = _dock
	_attack_hit = false
	rhythm.reset()
	_wave_from_right = true
	_open_recoil = 0.0
	_bell_audio.stop()
	visual.reset_pose()
	_enter(State.WAITING)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	if state in [State.CLAW_WARNING, State.BELL_WARNING]:
		# La banda se fija en la profundidad del pecho al anunciarla, no lo sigue.
		var target := (hero.global_position + HERO_CENTER_OFFSET).y if is_instance_valid(hero) else lane_y
		lane_y = clampf(target, minimum_lane_y, maximum_lane_y)
		if state == State.BELL_WARNING and combat_phase() == 2:
			# Dos bandas reconocibles (no teletransporte ni puntería tardía).
			lane_y = minimum_lane_y + 19.0 if target < (minimum_lane_y + maximum_lane_y) * 0.5 else maximum_lane_y - 19.0
		_alarm_start = global_position
		_attack_hit = false
	if state == State.BELL_WARNING:
		bell_beats = 0
		_wave_from_right = combat_phase() == 1 or (cycle + int(rhythm.warning_index() == 2)) % 2 == 0
		wave_x = LANE_RIGHT if _wave_from_right else LANE_LEFT
	if state == State.CLAW:
		_wake_distance = 0.0
		_previous_swim_center = hero.global_position + HERO_CENTER_OFFSET
	if state == State.OPEN:
		rhythm.begin_opening()
		_open_recoil = 0.0
	state_changed.emit(next)
	queue_redraw()


func combat_phase() -> int:
	return BossRhythm.phase_for("corazan", health, maximum_health)


func opening_hit_limit() -> int:
	return 2


func pearl_position() -> Vector2:
	return global_position + BODY_CENTER_OFFSET


func _warning_time() -> float:
	return maxf(1.43, warning_seconds - 0.10 * rhythm.warning_index())


func _charge_time() -> float:
	return 0.92 if combat_phase() == 2 else 1.12


func _next_attack() -> void:
	flanked = false
	_warn(rhythm.start("corazan", ["claw", "wave"], cycle, combat_phase()))


func _warn(pattern: String) -> void:
	_enter(State.CLAW_WARNING if pattern == "claw" else State.BELL_WARNING)


func _finish_attack() -> void:
	var pattern := rhythm.following()
	if pattern.is_empty():
		_enter(State.OPEN)
	else:
		_warn(pattern)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not object.can_cause_thrown_damage():
		return
	var point := to_local(object.global_position)
	if absf(point.x) > 110.0 or point.y < -163.0 or point.y > -66.0:
		return
	if not rhythm.accept_throw(object, opening_hit_limit()):
		return
	var before := combat_phase()
	health = maxi(0, health - 1)
	health_changed.emit(health, maximum_health)
	if health == 0:
		_enter(State.DEFEATED)
		defeated.emit()
	elif rhythm.opening_full(opening_hit_limit()) or combat_phase() != before:
		_enter(State.HURT)
	else:
		_open_recoil = 0.32


func warning_bounds() -> Rect2:
	if state == State.CLAW_WARNING:
		return Rect2(CHARGE_END_X - 123.0, lane_y - CHARGE_HALF_HEIGHT,
			_dock.x + 89.0 - (CHARGE_END_X - 123.0), 2.0 * CHARGE_HALF_HEIGHT)
	if state == State.BELL_WARNING:
		return Rect2(LANE_LEFT, lane_y - WAVE_HALF_HEIGHT, LANE_RIGHT - LANE_LEFT, 2.0 * WAVE_HALF_HEIGHT)
	return Rect2()


func attack_bounds() -> Rect2:
	if state == State.CLAW and elapsed < _charge_time():
		return Rect2(global_position.x - 123.0, lane_y - CHARGE_HALF_HEIGHT, 212.0, 2.0 * CHARGE_HALF_HEIGHT)
	if state == State.WAVE:
		return Rect2(wave_x - 32.0, lane_y - WAVE_HALF_HEIGHT, 64.0, 2.0 * WAVE_HALF_HEIGHT)
	return Rect2()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	elapsed += delta
	match state:
		State.INTRO:
			if elapsed >= 1.85:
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
			var count: int = 0 if elapsed < 0.24 else (1 if elapsed < 0.90 else 2)
			if count > bell_beats:
				bell_beats = count
				_bell_audio.play()
			if elapsed >= _warning_time() + 0.42:
				_enter(State.WAVE)
		State.WAVE:
			var end := LANE_LEFT if _wave_from_right else LANE_RIGHT
			wave_x = move_toward(wave_x, end, delta * (478.0 if combat_phase() == 2 else 422.0))
			if is_equal_approx(wave_x, end):
				_finish_attack()
		State.OPEN, State.HURT:
			if elapsed >= (opening_time() if state == State.OPEN else 0.9):
				cycle += 1
				_next_attack()
	var threat := attack_bounds()
	if threat.has_area() and not _attack_hit and is_instance_valid(hero.swim_water):
		var center := hero.global_position + HERO_CENTER_OFFSET
		var covered := state == State.WAVE and is_in_breakwater_lee(center)
		if not covered and threat.intersects(Rect2(center - HERO_HALF_SIZE, HERO_HALF_SIZE * 2.0)):
			_attack_hit = hero.take_damage(threat.get_center())
	_open_recoil = maxf(0.0, _open_recoil - delta)
	var showing_hit := state == State.OPEN and _open_recoil > 0.0
	visual.advance_pose(delta, State.HURT if showing_hit else state,
		0.32 - _open_recoil if showing_hit else elapsed, _warning_time(), bell_beats, combat_phase())
	queue_redraw()


func opening_time() -> float:
	return opening_seconds + (WAKE_BONUS if flanked else 0.0)


func flank_route() -> Rect2:
	# La estela va por fuera del volumen de daño que ve el jugador.
	# Siempre hay una banda en profundidad navegable.
	var offset_y := -101.0 if lane_y > 390.0 else 101.0
	var y := lane_y + offset_y
	return Rect2(WAKE_LEFT, y - (59.0 if offset_y < 0.0 else 20.0), WAKE_RIGHT - WAKE_LEFT, 79.0)


func _tick_wake() -> void:
	var center := hero.global_position + HERO_CENTER_OFFSET
	var advanced := minf(12.0, center.x - _previous_swim_center.x)
	var wake := flank_route()
	# La punta junto a la pinza no cuenta. Hay que nadar a la derecha
	# por el agua ya cruzada por Corazán, en sentido opuesto a la pinza.
	if is_instance_valid(hero.swim_water) and wake.has_point(center) and center.x >= global_position.x + 123.0:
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
	var guide := warning_bounds()
	if guide.has_area():
		_draw_warning_lane(guide, -1.0 if state == State.CLAW_WARNING or _wave_from_right else 1.0)
		if state == State.BELL_WARNING:
			_draw_shelter_marks()
	if state == State.CLAW_WARNING or (state == State.CLAW and elapsed < _charge_time()):
		_draw_flank_route()
	var active := attack_bounds()
	if active.has_area():
		var at := to_local(active.get_center())
		if state == State.WAVE:
			_draw_pressure(at, -1.0 if _wave_from_right else 1.0)
		elif state == State.CLAW and (visual == null or not visual.reduced_motion):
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
	# Cruza el mismo carril; las venas de espuma deforman solo el dibujo.
	var front := PackedVector2Array()
	for i in 15:
		var ratio := float(i) / 14.0
		var bulge := sin(ratio * PI)
		var turbulence := sin(ratio * 11.8 + elapsed * 8.0) * bulge * 2.4
		front.append(at + Vector2(heading * (-23.0 + bulge * 49.0 + turbulence), lerpf(-37.0, 37.0, ratio)))
	var polygon := front.duplicate()
	polygon.append(at + Vector2(-heading * 26.0, 31.0))
	polygon.append(at + Vector2(-heading * 31.0, 0.0))
	polygon.append(at + Vector2(-heading * 26.0, -31.0))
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
	var start := wake.position.x if state == State.CLAW_WARNING else maxf(wake.position.x, global_position.x + 123.0)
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

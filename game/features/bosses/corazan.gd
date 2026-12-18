class_name CorazanBoss
extends StaticBody2D
## Ataques avisados, sin daño de contacto. Solo los lanzamientos abren paso.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated

enum State { WAITING, INTRO, CLAW_WARNING, CLAW, BELL_WARNING, WAVE, OPEN, HURT, DEFEATED }

@export var maximum_health: int = BossRhythm.HEALTH["corazan"]
@export var warning_seconds: float = 1.65
@export var opening_seconds: float = 4.8
var health: int
var state: State = State.WAITING
var elapsed: float = 0.0
var hero: DiegoPlayer
var cycle: int
var claw_x: float
var wave_x: float
var bell_beats: int
var visual: CorazanVisual
var rhythm := BossRhythm.new()
var _wave_from_right: bool
var _open_recoil: float
var _attack_hit: bool
var _bell_audio: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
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
	health = maximum_health
	bell_beats = 0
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
	if state == State.CLAW_WARNING:
		# La sombra no persigue una vez marcado el sitio; quedan orillas seguras.
		claw_x = clampf(hero.global_position.x, 170.0, 1150.0) if is_instance_valid(hero) else 510.0
	if state in [State.CLAW_WARNING, State.BELL_WARNING]:
		_attack_hit = false
	if state == State.BELL_WARNING:
		bell_beats = 0
		_wave_from_right = combat_phase() == 1 or (cycle + int(rhythm.warning_index() == 2)) % 2 == 0
		wave_x = global_position.x - 70.0 if _wave_from_right else 145.0
	if state == State.OPEN:
		rhythm.begin_opening()
		_open_recoil = 0.0
	state_changed.emit(next)
	queue_redraw()


func combat_phase() -> int:
	return BossRhythm.phase_for("corazan", health, maximum_health)


func opening_hit_limit() -> int:
	return 2


func _warning_time() -> float:
	return maxf(1.43, warning_seconds - 0.10 * rhythm.warning_index())


func _next_attack() -> void:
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


func attack_bounds() -> Rect2:
	if state in [State.CLAW_WARNING, State.CLAW]:
		return Rect2(claw_x - 74.0, global_position.y - 108.0, 148.0, 108.0)
	if state == State.WAVE:
		return Rect2(wave_x - 62.0, global_position.y - 39.0, 124.0, 39.0)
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
			if elapsed >= _warning_time():
				_enter(State.CLAW)
		State.CLAW:
			if elapsed >= 0.42:
				_finish_attack()
		State.BELL_WARNING:
			var count: int = 0 if elapsed < 0.24 else (1 if elapsed < 0.90 else 2)
			if count > bell_beats:
				bell_beats = count
				_bell_audio.play()
			if elapsed >= _warning_time() + 0.42:
				_enter(State.WAVE)
		State.WAVE:
			var end := 145.0 if _wave_from_right else 1190.0
			wave_x = move_toward(wave_x, end, delta * (425.0 if combat_phase() == 2 else 375.0))
			if is_equal_approx(wave_x, end):
				_finish_attack()
		State.OPEN, State.HURT:
			if elapsed >= (opening_seconds if state == State.OPEN else 0.9):
				cycle += 1
				_next_attack()
	if state in [State.CLAW, State.WAVE] and not _attack_hit:
		var body := Rect2(hero.global_position - Vector2(20, 82), Vector2(40, 82))
		if attack_bounds().intersects(body):
			_attack_hit = true
			hero.take_damage(Vector2(attack_bounds().get_center().x, global_position.y))
	_open_recoil = maxf(0.0, _open_recoil - delta)
	var showing_hit := state == State.OPEN and _open_recoil > 0.0
	visual.advance_pose(delta, State.HURT if showing_hit else state,
		0.32 - _open_recoil if showing_hit else elapsed, _warning_time(), bell_beats)
	queue_redraw()


func _draw() -> void:
	# Sombra con forma y borde: el aviso no depende del color ni de destellos.
	if state in [State.CLAW_WARNING, State.CLAW]:
		var local_x := claw_x - global_position.x
		var shadow := PackedVector2Array([Vector2(local_x - 74, -1), Vector2(local_x - 62, -17),
			Vector2(local_x + 62, -17), Vector2(local_x + 74, -1)])
		draw_colored_polygon(shadow, Color("182e43cc"))
		draw_line(shadow[1], shadow[2], Color("ffe6bb"), 4.0, true)
		if state == State.CLAW and visual != null and visual.claw_texture != null:
			draw_texture_rect(visual.claw_texture, Rect2(local_x - 69, -108, 138, 108), false)
	elif state == State.BELL_WARNING:
		var at := Vector2(wave_x - global_position.x, -4.0)
		var heading := -1.0 if _wave_from_right else 1.0
		var arrow := PackedVector2Array([at + Vector2(heading * 27.0, -26.0),
			at + Vector2(heading * 63.0, -14.0), at + Vector2(heading * 27.0, -2.0)])
		draw_polyline(arrow, Color("dcfff4"), 5.0, true)
	elif state == State.WAVE:
		var x := wave_x - global_position.x
		var f := 1.0 if _wave_from_right else -1.0
		var crest := PackedVector2Array([Vector2(x - 62 * f, 0), Vector2(x - 47 * f, -24),
			Vector2(x - 28 * f, -38), Vector2(x + 2 * f, -39), Vector2(x + 34 * f, -16), Vector2(x + 62 * f, 0)])
		draw_colored_polygon(crest, Color("4cc1c6"))
		draw_polyline(crest, Color("dcfff4"), 5.0, true)

class_name CorazanBoss
extends StaticBody2D
## Ataques avisados, sin daño de contacto. Solo los lanzamientos abren paso.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated

enum State { WAITING, INTRO, CLAW_WARNING, CLAW, BELL_WARNING, WAVE, OPEN, HURT, DEFEATED }

@export var maximum_health: int = 4
@export var warning_seconds: float = 1.65
@export var opening_seconds: float = 4.3
var health: int
var state: State = State.WAITING
var elapsed: float = 0.0
var hero: DiegoPlayer
var cycle: int
var claw_x: float
var wave_x: float
var bell_beats: int
var visual: CorazanVisual
var _accepted_launches: Dictionary = {}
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
	_accepted_launches.clear()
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
		claw_x = clampf(hero.global_position.x, 215.0, 1040.0)
	if state in [State.CLAW_WARNING, State.BELL_WARNING]:
		_attack_hit = false
	if state == State.BELL_WARNING:
		bell_beats = 0
	if state == State.WAVE:
		wave_x = global_position.x - 70.0
	state_changed.emit(next)
	queue_redraw()


func _next_attack() -> void:
	_enter(State.CLAW_WARNING if cycle % 2 == 0 else State.BELL_WARNING)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not object.can_cause_thrown_damage():
		return
	var point: Vector2 = to_local(object.global_position)
	if absf(point.x) > 110.0 or point.y < -163.0 or point.y > -66.0:
		return
	var id := "%d:%d" % [object.get_instance_id(), object.launch_serial]
	if _accepted_launches.has(id):
		return
	_accepted_launches[id] = true
	health -= 1
	health_changed.emit(health, maximum_health)
	_enter(State.DEFEATED if health == 0 else State.HURT)
	if state == State.DEFEATED:
		defeated.emit()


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
			if elapsed >= warning_seconds:
				_enter(State.CLAW)
		State.CLAW:
			if elapsed >= 0.42:
				_enter(State.OPEN)
		State.BELL_WARNING:
			var count: int = 0 if elapsed < 0.24 else (1 if elapsed < 0.90 else 2)
			if count > bell_beats:
				bell_beats = count
				_bell_audio.play()
			if elapsed >= warning_seconds + 0.42:
				_enter(State.WAVE)
		State.WAVE:
			wave_x = move_toward(wave_x, 195.0, delta * 375.0)
			if wave_x <= 195.0:
				_enter(State.OPEN)
		State.OPEN, State.HURT:
			if elapsed >= (opening_seconds if state == State.OPEN else 0.9):
				cycle += 1
				_next_attack()
	if state in [State.CLAW, State.WAVE] and not _attack_hit:
		var body := Rect2(hero.global_position - Vector2(20, 82), Vector2(40, 82))
		if attack_bounds().intersects(body):
			_attack_hit = true
			hero.take_damage(Vector2(attack_bounds().get_center().x, global_position.y))
	visual.advance_pose(delta, state, elapsed, warning_seconds, bell_beats)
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
	elif state == State.WAVE:
		var x := wave_x - global_position.x
		var crest := PackedVector2Array([Vector2(x - 62, 0), Vector2(x - 47, -24),
			Vector2(x - 28, -38), Vector2(x + 2, -39), Vector2(x + 34, -16), Vector2(x + 62, 0)])
		draw_colored_polygon(crest, Color("4cc1c6"))
		draw_polyline(crest, Color("dcfff4"), 5.0, true)

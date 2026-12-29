class_name CampaignBoss
extends StaticBody2D
## Mecánica de combate independiente del raster y compartida por los seis guardianes.

signal health_changed(remaining: int, maximum: int)
signal warning_started(text: String)
signal defeated

enum State { WAITING, INTRO, WARNING, ATTACK, OPEN, HURT, DEFEATED }
signal cue_played(kind: String)
const CUES := ["idle","intro","warn","attack","open","hurt","defeated"]
var config: Dictionary
var hero: DiegoPlayer
var state := State.WAITING
var maximum_health: int
var health: int
var attack := ""
var cycle := 0
var elapsed := 0.0
var focal_x: float
var traveling_x: float
var reduced_motion := false
var rhythm := BossRhythm.new()
var _color := Color("78ced0")
var _tracks: Array[float] = []
var _art_id: String
var actor := preload("res://game/features/bosses/guardian_actor.gd").new()
var secondary := false
var hint := ""
var phase := 1
var misses := 0
var attempt := 0
var _victory_sent := false
var _shot_retry := false
var _weak := CollisionShape2D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_mask = 0
	_color = Color.html(str(config.get("color","78ced0")))
	_art_id = str(config.art).get_base_dir().get_file()
	maximum_health = 2 if _art_id == "calderon" else 1
	var shape := CircleShape2D.new()
	shape.radius = 29.0
	_weak.shape = shape
	_weak.position = Vector2(0,-57)
	add_child(_weak)
	add_child(actor)
	actor.setup(_art_id)
	reset_encounter()


func reset_encounter() -> void:
	attempt += 1
	phase = 1
	health = maximum_health
	cycle = 0
	misses = 0
	secondary = false
	_shot_retry = false
	_victory_sent = false
	actor.position = Vector2.ZERO
	rhythm.reset()
	attack = ""
	hint = ""
	_enter(State.WAITING)
	_reset_arena()
	actor.perform("idle", phase, 0.0, reduced_motion)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func combat_phase() -> int:
	return phase


func warning_seconds() -> float:
	return 1.4 * assistance()


func opening_hit_limit() -> int:
	return 1


func _opening_time() -> float:
	return 6.0 * assistance()


func assistance() -> float:
	return 1.3 if misses >= 2 else 1.0


func _miss() -> void:
	misses += 1
	cycle += 1
	cue_played.emit("error")


func _success() -> void:
	misses = 0
	cue_played.emit("success")


func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	if state == State.WARNING:
		cue_played.emit("warn")
	if state == State.OPEN:
		actor.position = Vector2.ZERO
		# La diana de la colisión sigue al cierre real del atlas abierto,
		# incluido el espejo horizontal del patinador. La tolerancia no crece.
		_weak.position = actor.transform * actor.weak_point_local()
		rhythm.begin_opening()
	collision_layer = 64 if state == State.OPEN else 0
	queue_redraw()


func _solve() -> void:
	if state not in [State.WARNING, State.ATTACK] or not is_instance_valid(hero) or hero.dead:
		return
	actor.position = Vector2.ZERO
	if not _shot_retry:
		_success()
	if phase <= maximum_health:
		_enter(State.OPEN)
	else:
		_enter(State.DEFEATED)
		cue_played.emit("victory")
		hero.celebrate()


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not is_instance_valid(hero) or hero.dead:
		return
	if object.global_position.distance_to(_weak.global_position) > 31.0 + object.definition.collision_radius:
		return
	if not rhythm.accept_throw(object, 1):
		return
	_enter(State.HURT)
	health -= 1
	_shot_retry = false
	_success()
	health_changed.emit(health, maximum_health)
	for item in get_parent().get_children():
		if item is ThrowableObject and item != object and item.state == ThrowableObject.State.THROWN:
			item.reset_to_spawn()


func skip_sequence() -> void:
	if state == State.INTRO:
		_phase_start()
	elif state == State.DEFEATED and not _victory_sent:
		_victory_sent = true
		defeated.emit()


func actor_cue() -> String:
	return CUES[state]


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or state == State.WAITING or _victory_sent:
		return
	elapsed += delta
	_step(delta)
	match state:
		State.INTRO:
			if elapsed >= 3.0:
				skip_sequence()
		State.OPEN:
			if elapsed >= _opening_time():
				_miss()
				_shot_retry = true
				_retry_shot()
		State.HURT:
			if elapsed >= 1.0:
				phase += 1
				_phase_start()
		State.DEFEATED:
			if elapsed >= 2.0:
				skip_sequence()
	actor.perform(actor_cue(), phase, elapsed, reduced_motion, secondary, attack, warning_seconds())
	queue_redraw()


func objective_hint() -> String:
	match state:
		State.INTRO: return str(config.warning[0])
		State.OPEN: return "Lanza al cierre brillante · %d s" % ceili(_opening_time() - elapsed)
		State.HURT: return "¡Cierre liberado!"
		State.DEFEATED: return "¡Mecanismo resuelto!"
	return hint


func prepare_arena(_stage: CampaignStage) -> void:
	pass


func prepare_hero(_player: DiegoPlayer) -> void:
	pass


func _reset_arena() -> void:
	pass


func _phase_start() -> void:
	pass


func _step(_delta: float) -> void:
	pass


func _retry_shot() -> void:
	pass


func attack_boxes() -> Array[Rect2]:
	return []


func travel_end_x() -> float:
	return 154.0

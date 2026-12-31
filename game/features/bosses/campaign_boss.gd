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
var adventure_tier: int = 3
var _stomp := StompTarget.new()
var _stomp_shape := CollisionShape2D.new()
var _victory_sent := false
var _shot_retry := false
var _weak := CollisionShape2D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_mask = 0
	_color = Color.html(str(config.get("color","78ced0")))
	_art_id = str(config.art).get_base_dir().get_file()
	maximum_health = adventure_tier + 2
	var shape := CircleShape2D.new()
	shape.radius = 29.0
	_weak.shape = shape
	_weak.position = Vector2(0,-57)
	add_child(_weak)
	add_child(actor)
	actor.setup(_art_id)
	_setup_stomp()
	reset_encounter()


## Se selecciona en el mapa sin alterar IDs ni progreso.
func configure_tier(tier: int) -> void:
	adventure_tier = clampi(tier, 1, 3)
	maximum_health = adventure_tier + 2
	attempt = 0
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
	return [1.8, 1.5, 1.2][adventure_tier - 1] * assistance()


func opening_hit_limit() -> int:
	return 1


func _opening_time() -> float:
	return [4.0, 3.5, 3.0][adventure_tier - 1] * assistance()


func assistance() -> float:
	return 1.0 + minf(0.65, 0.13 * maxi(attempt - 1, 0) + 0.10 * misses)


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
	_stomp.enabled = false
	if state == State.OPEN:
		actor.position = Vector2.ZERO
		actor.perform("open", phase, 0.0, reduced_motion, secondary, attack, warning_seconds())
		# La diana de la colisión sigue al cierre real del atlas abierto,
		# incluido el espejo horizontal del patinador. La tolerancia no crece.
		_weak.position = actor.transform * actor.weak_point_local()
		rhythm.begin_opening()
		_try_vulnerable_contact()
		cue_played.emit("success")
	collision_layer = 64 if state == State.OPEN else 0
	queue_redraw()


func _solve() -> void:
	if state not in [State.WARNING, State.ATTACK] or not is_instance_valid(hero) or hero.dead:
		return
	# La posición de raíz se establece con la trayectoria real del bioma.
	# Cada error visible abre una oportunidad; nunca da la victoria por sí solo.
	if health > 0:
		_enter(State.OPEN)


func _setup_stomp() -> void:
	_stomp.name = "V2VulnerableFeet"
	_stomp.collision_layer = 64
	_stomp.collision_mask = 0
	_stomp.monitoring = false
	_stomp.monitorable = true
	_stomp.enabled = false
	_stomp.top_tolerance = 9.0
	var top := RectangleShape2D.new()
	top.size = Vector2(70, 18)
	_stomp_shape.shape = top
	_stomp.add_child(_stomp_shape)
	add_child(_stomp)
	_stomp.stomped.connect(func(who: Node2D):
		if who == hero and state == State.OPEN and not hero.dead:
			_register_hit()
	)


## El sensor de pies del jugador y StompTarget comparten el rebote real.
## Solo existe una oportunidad por apertura y por superficie superior.
func _try_vulnerable_contact() -> bool:
	if state != State.OPEN:
		_stomp.enabled = false
		return false
	var painted: Rect2 = actor.visual_bounds_local()
	var top := actor.transform * Vector2(painted.get_center().x, painted.position.y + 14.0)
	_stomp.position = top
	_stomp.half_width = clampf(painted.size.x * 0.28, 24.0, 49.0)
	(_stomp_shape.shape as RectangleShape2D).size.x = _stomp.half_width * 2.0
	_stomp.enabled = true
	return true


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not is_instance_valid(hero) or hero.dead:
		return
	if object.global_position.distance_to(_weak.global_position) > 31.0 + object.definition.collision_radius:
		return
	if not rhythm.accept_throw(object, 1):
		return
	_register_hit()
	for item in get_parent().get_children():
		if item is ThrowableObject and item != object and item.state == ThrowableObject.State.THROWN:
			item.reset_to_spawn()


func _register_hit() -> void:
	if state != State.OPEN or health <= 0:
		return
	_enter(State.HURT)
	health -= 1
	_shot_retry = false
	_success()
	health_changed.emit(health, maximum_health)


func _begin_defeat() -> void:
	_enter(State.DEFEATED)
	cue_played.emit("victory")
	hero.celebrate()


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
			if elapsed >= (1.1 if attempt <= 1 else 0.35):
				skip_sequence()
		State.OPEN:
			if elapsed >= _opening_time():
				_miss()
				_shot_retry = true
				_retry_shot()
		State.HURT:
			if elapsed >= 0.85 and not has_meta(&"guardian_summoning_v3"):
				if health <= 0:
					_begin_defeat()
				else:
					phase = maximum_health - health + 1
					_phase_start()
		State.DEFEATED:
			if elapsed >= 2.0:
				skip_sequence()
	actor.perform(actor_cue(), phase, elapsed, reduced_motion, secondary, attack, warning_seconds())
	if state == State.OPEN:
		_weak.position = actor.transform * actor.weak_point_local()
		_try_vulnerable_contact()
	queue_redraw()


func objective_hint() -> String:
	match state:
		State.INTRO: return str(config.warning[0])
		State.OPEN: return "¡Ahora! Salta sobre la cabeza mareada o lanza al cierre brillante."
		State.HURT: return "¡Buen golpe!"
		State.DEFEATED: return "¡Guardián vencido!"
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



## Una caída lateral no borra los segmentos ya ganados; la próxima
## amenaza empieza con un aviso completo desde una posición estable.
func v3_resume_after_fall() -> void:
	if health <= 0 or state in [State.WAITING,State.INTRO,State.DEFEATED]:
		return
	if state == State.HURT:
		phase = maximum_health - health + 1
	_miss()
	_retry_shot()

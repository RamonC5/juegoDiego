class_name NudorBoss
extends StaticBody2D
## La física decide las ventanas; el raster articulado solo presenta el estado.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated
signal cue_played(kind: String)

const PAINT := preload("res://game/core/components/painted_fx.gd")
enum State { WAITING, INTRO, SLAM_WARNING, SLAM, SWEEP_WARNING, SWEEP, OPEN, HURT, DEFEATED, LURE, SWING, RELEASE }
const CUES := ["idle","intro","warn","attack","warn","attack","open","hurt","defeated","idle","idle","defeated"]

var maximum_health := 1
@export var warning_seconds: float = 1.6
@export var opening_seconds: float = 4.7
var health: int
var state: State = State.WAITING
var hero: DiegoPlayer
var arena_left: float = 100.0
var arena_right: float = 1180.0
var state_seconds: float = 0.0
var cycles: int = 0
var slam_x: float = 0.0
var sweep_x: float = 0.0
var actor := preload("res://game/features/bosses/guardian_actor.gd").new()
var reduced_motion := false
var phase := 1
var misses := 0
var _jumped := false
var _previous_x := 0.0
var _pulled := 0.0
var vine := ForestSwingingVine.new()
const FORKS := [756.0, 372.0]
const NOTCH := 686.0
var _fork: Texture2D
var _knot: Texture2D
var _acorn: Texture2D
var rhythm := BossRhythm.new()
var _attack_hit: bool

var _attack_art: Sprite2D
var root_jammed := false
var bound_by_seam := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Capa receptora de arrojadizos: no es suelo ni un StompTarget.
	collision_layer = 64
	collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(56, 56)
	collider.shape = shape
	collider.position = Vector2(0, -70)
	add_child(collider)
	add_child(actor)
	actor.setup("nudor")
	_fork = load("res://game/assets/textures/guardians/fork.png")
	_knot = load("res://game/assets/textures/guardians/knot.png")
	_acorn = load("res://game/assets/textures/guardians/acorn.png")
	vine.position = Vector2(586, 152) - position
	vine.length = 230.0
	vine.swing_amplitude = 0.32
	add_child(vine)
	_attack_art = Sprite2D.new()
	var root_texture := AtlasTexture.new()
	root_texture.atlas = RootBridge.TEXTURE
	root_texture.region = Rect2(RootBridge.TEXTURE.get_size() * Vector2(0.007, 0.26), RootBridge.TEXTURE.get_size() * Vector2(0.987, 0.52))
	_attack_art.texture = root_texture
	var root_material := ShaderMaterial.new()
	root_material.shader = preload("res://game/features/player/sprite_alpha.gdshader")
	_attack_art.material = root_material
	_attack_art.hide()
	add_child(_attack_art)
	reset_encounter()


func reset_encounter() -> void:
	health = maximum_health
	cycles = 0
	bound_by_seam = false
	rhythm.reset()
	_attack_hit = false
	phase = 1
	misses = 0
	root_jammed = false
	_jumped = false
	_pulled = 0.0
	if is_instance_valid(hero):
		hero.swinging_vines.erase(vine)
	vine.reset_cycle()
	vine.hide()
	vine.set_physics_process(false)
	_attack_art.hide()
	actor.perform("idle", phase, 0.0, reduced_motion)
	_enter(State.WAITING)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func _enter(next: State) -> void:
	state = next
	state_seconds = 0.0
	if next == State.SLAM_WARNING:
		slam_x = clampf(hero.global_position.x, arena_left + 105, arena_right - 170)
	if next == State.SWEEP:
		sweep_x = global_position.x - 100.0
		_jumped = false
	if next in [State.SLAM_WARNING, State.SWEEP_WARNING]:
		_attack_hit = false
		cue_played.emit("warn")
	if next == State.OPEN:
		root_jammed = bound_by_seam
		rhythm.begin_opening()
	if next == State.SWING:
		vine.show()
		vine.set_physics_process(true)
		hero.swinging_vines.append(vine)
	if next == State.RELEASE:
		hero.celebrate()
		hero.swinging_vines.erase(vine)
		vine.set_physics_process(false)
		vine.hide()
		cue_played.emit("victory")
	state_changed.emit(next)


func objective_hint() -> String:
	match state:
		State.INTRO: return "Haz que la raíz golpee la horquilla"
		State.SWEEP_WARNING, State.SWEEP: return "Salta el barrido bajo"
		State.LURE: return "Pisa la horquilla derecha" if phase == 1 else "Pisa la horquilla izquierda"
		State.SLAM_WARNING, State.SLAM: return "¡Sal por un lado de la grieta!"
		State.OPEN: return "Lanza una piña a la bellota"
		State.HURT: return "¡La primera raíz ya está atrapada!"
		State.SWING: return "Salta a la liana y empuja a la derecha"
	return "¡Nudo completo!"


func skip_sequence() -> void:
	if state == State.INTRO:
		_enter(State.SWEEP_WARNING)
	elif state == State.RELEASE:
		_enter(State.DEFEATED)
		defeated.emit()


func combat_phase() -> int:
	return phase


func opening_hit_limit() -> int:
	return 1


func _warning_time() -> float:
	return warning_seconds * (1.3 if misses >= 2 else 1.0)


func _fail(next: State) -> void:
	cycles += 1
	misses += 1
	cue_played.emit("error")
	_enter(next)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not root_jammed or phase != 1 or not is_instance_valid(hero) or hero.dead or not is_instance_valid(object):
		return
	var offset := to_local(object.global_position) + Vector2(0, 70)
	if offset.length() > 37.0 + object.definition.collision_radius or not rhythm.accept_throw(object, 1):
		return
	health = 0
	misses = 0
	_enter(State.HURT)
	cue_played.emit("success")
	health_changed.emit(health, maximum_health)
	for other in get_parent().get_children():
		if other != object and other is ThrowableObject and other.state == ThrowableObject.State.THROWN:
			other.reset_to_spawn()


func attack_bounds() -> Rect2:
	if state == State.SLAM or state == State.SLAM_WARNING:
		var raised := _root_extension()
		return Rect2(slam_x - 85.0, global_position.y - raised, 170.0, raised)
	if state in [State.SWEEP_WARNING, State.SWEEP]:
		var x := sweep_x if state == State.SWEEP else global_position.x - 100.0
		return Rect2(x - 80.0, global_position.y - 55.0, 160.0, 55.0)
	return Rect2()


func _root_extension() -> float:
	if state != State.SLAM:
		return 120.0
	# El mismo perfil que se dibuja sube de la tierra; no hay un muro invisible.
	return lerpf(12.0, 120.0, smoothstep(0.0, 0.19, state_seconds))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	state_seconds += delta
	match state:
		State.INTRO:
			if state_seconds >= 3.0:
				skip_sequence()
		State.SLAM_WARNING, State.SWEEP_WARNING:
			if state_seconds >= _warning_time():
				_enter(State.SLAM if state == State.SLAM_WARNING else State.SWEEP)
		State.SLAM:
			if state_seconds >= 0.60:
				if _attack_hit or absf(hero.position.x - slam_x) < 105.0:
					_fail(State.LURE)
				else:
					root_jammed = true
					bound_by_seam = true
					cue_played.emit("success")
					misses = 0
					_enter(State.OPEN if phase == 1 else State.SWING)
		State.SWEEP:
			sweep_x = move_toward(sweep_x, arena_left + 80.0, delta * 440.0)
			if absf(hero.position.x - sweep_x) < 83.0 and hero.position.y < 540.0:
				_jumped = true
			if sweep_x <= arena_left + 80.0:
				if _attack_hit or not _jumped:
					_fail(State.SWEEP_WARNING)
				else:
					_enter(State.OPEN if bound_by_seam else State.LURE)
		State.LURE:
			if hero.is_on_floor() and absf(hero.position.x - FORKS[phase - 1]) <= 53.0:
				_enter(State.SLAM_WARNING)
		State.OPEN:
			if state_seconds >= opening_time():
				root_jammed = false
				_fail(State.SWEEP_WARNING)
		State.HURT:
			if state_seconds >= 1.0:
				root_jammed = false
				phase = 2
				_enter(State.LURE)
		State.SWING:
			if is_instance_valid(hero.held_object) and absf(hero.position.x - vine.global_position.x) < 145.0:
				hero._drop_object()
			if hero.attached_vine == vine:
				if hero.controls.horizontal() > 0.2:
					_pulled += delta
				else:
					_pulled = 0.0
				if _pulled > 0.13 and _previous_x < NOTCH and hero.position.x >= NOTCH:
					_enter(State.RELEASE)
			else:
				_pulled = 0.0
			_previous_x = hero.position.x
		State.RELEASE:
			if state_seconds >= 1.9:
				skip_sequence()
	actor.perform(CUES[state], phase, state_seconds, reduced_motion, state in [State.SLAM_WARNING, State.SLAM])
	var bounds := attack_bounds()
	var warning := state in [State.SLAM_WARNING, State.SWEEP_WARNING]
	_attack_art.visible = bounds.has_area() or root_jammed
	if _attack_art.visible:
		var art_height: float = 18.0 if warning else (72.0 if root_jammed else bounds.size.y)
		var art_width := 142.0 if root_jammed else bounds.size.x
		var art_x := slam_x if root_jammed else bounds.get_center().x
		_attack_art.global_position = Vector2(art_x, global_position.y - art_height / 2.0)
		_attack_art.scale = Vector2(art_width / _attack_art.texture.get_width(), art_height / _attack_art.texture.get_height())
		_attack_art.modulate.a = 0.52 if warning else (0.82 if root_jammed else 1.0)
	queue_redraw()
	# Solo un ataque activo puede dañar. La amenaza se retira antes del aviso siguiente.
	if state in [State.SLAM, State.SWEEP] and not _attack_hit:
		var body := Rect2(hero.global_position - Vector2(20, 82), Vector2(40, 82))
		if bounds.intersects(body):
			_attack_hit = true
			hero.take_damage(Vector2(bounds.get_center().x, global_position.y))


func opening_time() -> float:
	return (opening_seconds + (0.9 if bound_by_seam else 0.0)) * (1.3 if misses >= 2 else 1.0)


func _draw() -> void:
	var tied := state in [State.RELEASE, State.DEFEATED]
	for i in 2:
		var at := to_local(Vector2(FORKS[i], 600))
		if _fork != null:
			draw_texture_rect(_fork, Rect2(at - Vector2(56, 69), Vector2(112, 69)), false)
		if _knot != null and (tied or (bound_by_seam and i == 0) or (i == 1 and state == State.SWING)):
			draw_texture_rect(_knot, Rect2(at - Vector2(32, 77), Vector2(64, 64)), false)
		elif i == phase - 1 and state in [State.INTRO, State.LURE]:
			var height := 42.0 if reduced_motion else 36.0 + sin(state_seconds * 4.0) * 9.0
			PAINT.stamp(self, PAINT.LEAF, at - Vector2(0, height + 49), 36, Color("ffe6a4"))
			if misses >= 2:
				for n in range(1, 6):
					PAINT.stamp(self, PAINT.LEAF, to_local(hero.position).lerp(at, n / 6.0) - Vector2(0, 10), 18, Color("ffe6a4"))
	if state == State.SWING:
		draw_texture_rect(_fork, Rect2(vine.position - Vector2(63, 54), Vector2(126, 84)), false)
		draw_texture_rect(_knot, Rect2(vine.position - Vector2(24, 21), Vector2(48, 42)), false)
		PAINT.stamp(self, PAINT.LEAF, to_local(Vector2(NOTCH, 383)), 47, Color("ffcb58"))
	if state == State.SWING or tied or state == State.INTRO:
		var pull := clampf((hero.position.x - 585.0) / 100.0, 0.0, 1.0) if state == State.SWING and hero.attached_vine == vine else 0.0
		if tied:
			pull = 1.0
		elif state == State.INTRO and not reduced_motion:
			pull = sin(state_seconds * PI / 3.0)
		var cord := PackedVector2Array()
		for n in 33:
			var u := n / 32.0
			cord.append(to_local(Vector2(lerpf(372, 756, u), 550 + (1.0 - pull) * sin(PI * u) * 38)))
		draw_polyline(cord, Color("402115"), 10, true)
		draw_polyline(cord, Color("ecbd65"), 5, true)
	if state == State.RELEASE and not reduced_motion:
		for i in 6:
			var age := clampf(state_seconds - i * 0.12, 0.0, 1.0)
			if age > 0.0 and age < 1.0:
				var fall := Vector2(-90 + 32 * i, -205 + age * age * 190)
				draw_set_transform(fall, age * 4.0)
				draw_texture_rect(_acorn, Rect2(-10, -12, 20, 24), false)
				draw_set_transform(Vector2.ZERO)
	if state == State.SLAM_WARNING:
		var x := slam_x - global_position.x
		# El contorno marca todo el ancho, incluso sin color ni vibración.
		var crack := PackedVector2Array([Vector2(x - 84, -8), Vector2(x - 58, -14),
			Vector2(x - 36, -6), Vector2(x - 14, -15), Vector2(x + 13, -5),
			Vector2(x + 44, -15), Vector2(x + 83, -8)])
		draw_line(Vector2(x - 85, -8), Vector2(x - 85, -31), Color("ffedbe"), 3, true)
		draw_line(Vector2(x + 85, -8), Vector2(x + 85, -31), Color("ffedbe"), 3, true)
		draw_polyline(crack, Color("442a15"), 7, true)
		draw_polyline(crack, Color("ffd093"), 2, true)
		if not reduced_motion:
			for i in 4:
				var age := fposmod(state_seconds * 1.8 + i * 0.235, 1.0)
				var at := Vector2(x + i * 32 - 51, -11.0 - age * 32.0)
				PAINT.stamp(self, PAINT.DUST if i % 2 == 0 else PAINT.LEAF, at, 21.0 + age * 10,
					Color(1, 1, 1, 0.84 * (1.0 - age)))
	elif state == State.SWEEP_WARNING:
		var left := arena_left + 40.0 - global_position.x
		for i in 6:
			var x := lerpf(left, -100.0, float(i) / 5.0)
			draw_polyline(PackedVector2Array([Vector2(x + 12, -30), Vector2(x, -18), Vector2(x + 12, -8)]), Color("ffdfaa"), 3, true)
